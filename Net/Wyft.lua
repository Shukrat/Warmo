-- Module: Net.Wyft
-- Purpose: Wyft's own channels, beside Wuber's. Wyft (github.com/tidewarden/Wyft) speaks the same language as Wuber (prefix, protocol), but
--   since 1.0.6 its players meet on names of their own: WyftRideH, WyftLiftH... the words of Wuber's walk with another start. Warmo is on
--   one of them at a time, hears who drives there, and says there once more what it says on its own channel.
--   * Which one: an open driver takes the first that works, as Wyft's drivers do; a rider goes where VOICES or more of them say they speak.
--     A name that refuses, does not answer or gives nothing back is passed over, longer each time.
--   * Nothing that goes wrong there touches the network's own channels, and the other way round: with ours down, this one goes on alone
--     (a rider asks there too, W.WyftTick).
--   * Polite: in only while Warmo is on its own channel or wants to be, never into the player's last free chat channels (ROOM), and what is
--     said there counts in the same minute's budget as ours, ours first (Net.Channels mayTransmit). A driver's word that found no room is
--     said a little later (W.WyftUnsent).
--   * Off while Wuber or Wyft itself runs too: they look after it.
-- API: W.WyftChannel, W.IsWyftChannel, W.OnWyft, W.WyftDriver, W.WyftNamed, W.WyftHeard, W.WyftAlive, W.WyftSent, W.WyftNotice, W.WyftCopyOn, W.WyftUnsent,
--   W.WyftTick; W.CopyToWyft is in Net.Transport
-- Uses: Core.Base, Core.Runtime, Net.Base (joinReady, leaveShut)
-- Later: Net.Channels (CHK.WORDS), Net.ChannelSlots (on, inUse, tester)
-- Events: On CHANNEL_PASSWORD_REQUEST; Listen NETWORK; login, every 10 s. The channel notices come from Net.Inbox
-- Check: Dev/smoke_wyft.lua
-- From: Wyft 1.0.10's Net/Listen.lua (GPL-3.0), which does the same the other way round; new in Warmo 1.0.1
local _, W = ...
W.Module("Net.Wyft", { "Core.Base", "Core.Runtime", "Net.Base" })
local BaseMod = W.Mod("Net.Base")

local VERSION = "2.9.31"  -- what every Wyft says it is (the Wuber it was made from)
local PLACES = 36         -- names of the list looked at (it never ends: three rounds of the words)
local ROOM = 17           -- of the game's 20 chat channels, joined with this many taken at most
local JOIN_WAIT = 9       -- s a join has to be answered in
local SILENT, SILENT_SENDS = 15, 2 -- s for anything to be heard there after a send of ours, and how many sends, before the name is left
local SKIP, SKIP_MAX = 300, 1800   -- s a name that failed is passed over, doubling up to the second
local VOICE_KEEP, VOICES = 600, 2  -- s a driver's word on where they speak counts; drivers who have to name a place
local ASK_GAP, ASKS = 20, 3 -- s between a rider's questions there while our own channel is down, and how many a visit
local OURS_FIRST = 45     -- s our own channel is given to get in before this one takes a place in the chat list
local WAIT = 90           -- s a message may wait for the join, or for room in the budget

local place, askedAt = 1, nil        -- the place of the name in use; when its join was asked (nil: not, or in it)
local unheard, firstUnheard = 0, nil -- our messages there since anybody was heard
local skip = {}    -- lower name -> { untilT, wait }
local voices = {}  -- driver key -> { place, at }
local waiting = {} -- "D" (or X) and other kinds -> { at, kind, args }
local heardAt = -1e9 -- when anything was last heard on the name in use, ours too
local asks, askAt = 0, -1e9 -- a rider's questions there since the name was joined, and the last one
local wantedAt     -- since when Warmo wants to be there
local said = {}    -- the same -> the last { kind, args } handed over

local function now() return GetTime() end
local function words() return (W.Mod("Net.Channels").CHK or {}).WORDS or {} end

local function nameAt(i)
	local f = W.Str(W.Faction and W.Faction() or "")
	f = f and f:sub(1, 1):upper()
	local w = words()
	if f ~= "H" and f ~= "A" or #w == 0 then return nil end
	local round = math.floor((i - 1) / #w)
	return "Wyft" .. w[(i - 1) % #w + 1] .. f .. (round > 0 and round + 1 or "")
end

local function bare(name)
	name = W.Str(name)
	return name and (name:lower():gsub("^%d+%.%s*", "")) or nil
end

-- The name in use, and its place in Wyft's list.
function W.WyftChannel() return nameAt(place), place end

-- Any name of Wyft's list, this faction's: one just left still has messages on the way.
function W.IsWyftChannel(name)
	name = bare(name)
	if not name or name:sub(1, 4) ~= "wyft" then return false end
	for i = 1, PLACES do
		local n = nameAt(i)
		if n and n:lower() == name then return true end
	end
	return false
end

local function current(name)
	local mine = nameAt(place)
	return mine ~= nil and bare(name) == mine:lower()
end

local function listed(name)
	local ok, id = pcall(GetChannelName, name)
	return ok and type(id) == "number" and id > 0
end

local function channels()
	if type(GetChannelList) ~= "function" then return {}, 0 end
	local res = { pcall(GetChannelList) }
	if not res[1] then return {}, 0 end
	return res, math.floor((table.maxn(res) - 1) / 3)
end

-- In it, not only listed: a name that refused the player can stay in the game's list, marked there (its third value).
local function joined(name)
	if not listed(name) then return false end
	local res = channels()
	for i = 2, table.maxn(res), 3 do
		if bare(res[i + 1]) == name:lower() then return res[i + 2] ~= true end
	end
	return true
end

local function wyftToo()
	local on = type(C_AddOns) == "table" and C_AddOns.IsAddOnLoaded or nil
	local ok, is = pcall(on or error, "Wyft")
	return ok and is and true or false
end

-- (in a fight or an instance the next look does it)
local function leave(name)
	if not listed(name) or not LeaveChannelByName or wyftToo() or W.InCombat() or BaseMod.leaveShut() then return end
	pcall(LeaveChannelByName, name)
end

local function skipped(i)
	local n = nameAt(i)
	local s = n and skip[n:lower()]
	return s ~= nil and now() < s.untilT
end

local function wanted()
	local slots = W.Mod("Net.ChannelSlots")
	if not (slots.tester and slots.tester()) then
		local count, best = {}, nil
		for key, v in pairs(voices) do
			if now() - v.at > VOICE_KEEP then voices[key] = nil
			elseif not skipped(v.place) then count[v.place] = (count[v.place] or 0) + 1 end
		end
		for i = 1, PLACES do
			local n = count[i] or 0
			if n >= VOICES and (not best or n > count[best] or n == count[best] and i == place) then best = i end
		end
		if best then return best end
	end
	for i = 1, PLACES do if not skipped(i) then return i end end
	return place
end

local function use(i)
	if i ~= place then place, askedAt, unheard, firstUnheard, asks, heardAt = i, nil, 0, nil, 0, -1e9 end
end

local function failed()
	local n = nameAt(place)
	if not n then return end
	local s = skip[n:lower()]
	local again = s ~= nil and now() - s.untilT < SKIP_MAX -- (one that failed long ago starts over)
	local wait = again and math.min(s.wait * 2, SKIP_MAX) or SKIP
	skip[n:lower()] = { untilT = now() + wait, wait = wait }
	askedAt, unheard, firstUnheard = nil, 0, nil
	leave(n)
	use(wanted())
end

local function refused(name)
	if not current(name) then return false end
	failed()
	W.After(1, W.WyftTick)
	return true
end

-- Net.Inbox: a channel notice about one of these names.
function W.WyftNotice(kind, name)
	kind = W.Str(kind)
	if kind == "NOT_ALLOWED_IN_CHANNEL" or kind == "BANNED" or kind == "WRONG_PASSWORD" then return refused(name) end
	name = bare(name)
	if name and W.HideChannel then W.HideChannel(name) end
end

-- Net.Base: a message of ours went there (accepted), or came back.
function W.WyftSent(name, accepted)
	if not current(name) then return end
	if accepted then
		unheard, firstUnheard = unheard + 1, firstUnheard or now()
	elseif not (askedAt and now() - askedAt < JOIN_WAIT) then -- (else sent before the join was answered)
		refused(name)
	end
end

-- Net.Inbox: something was heard there, ours or another player's: the name works.
function W.WyftHeard(name)
	if not current(name) then return end
	unheard, firstUnheard, heardAt = 0, nil, now()
	skip[bare(name)] = nil
end
-- Whether it carries our words: something came back there in the last 10 minutes (Kit.Reach).
function W.WyftAlive() return W.OnWyft() and now() - heardAt < 660 end

-- Whether this is what a Wyft driver says of themselves: the place they name is on Wyft's list then, not on Wuber's.
-- (An old Wuber 2.9.31 says the same. Two of them can send a rider to a Wyft name with nobody on it, beside the rider's own channel.)
function W.WyftDriver(ver) return ver == VERSION end
function W.WyftNamed(key, i)
	i = tonumber(i)
	if key and i and i >= 1 and i <= PLACES and i == math.floor(i) then voices[key] = { place = i, at = now() } end
end

-- Whether Warmo wants to be there now: it is on its own channel, or would be if that let it in.
local function inUse()
	if W.WuberToo() or wyftToo() then return false end
	if W.OnNetwork() then return true end
	local slots = W.Mod("Net.ChannelSlots")
	return slots.on ~= nil and slots.on() == true and slots.inUse ~= nil and slots.inUse() == true
end

function W.OnWyft()
	local name = nameAt(place)
	return name ~= nil and joined(name) and inUse()
end

local function keyOf(kind) return kind == "X" and "D" or kind end

-- Net.Transport: the name a message goes on too, else nil. With the join still to come it is kept a while.
function W.WyftCopyOn(kind, args)
	local name, k = nameAt(place), keyOf(kind)
	if not name or not inUse() then return nil end
	waiting[k] = nil -- (a newer one of its kind)
	said[k] = { kind = kind, args = args }
	if joined(name) then return name end
	waiting[k] = { at = now(), kind = kind, args = args }
	return nil
end

-- Net.Transport: one found no room in the minute's budget. A driver's is said later: else Wyft's riders read an old one for minutes.
function W.WyftUnsent(kind)
	local s = keyOf(kind) == "D" and said.D
	if s and not waiting.D then waiting.D = { at = now(), kind = s.kind, args = s.args } end
end

-- "Who drives?", by a rider with the window open who lists nobody. With our own channel up its question is copied here
-- (Net.ChannelSlots coldAsk); with ours down that one never goes, and this is the only place to ask.
local function ask()
	local slots, B = W.Mod("Net.ChannelSlots"), W.Mod("Net.Beacons")
	if W.OnNetwork() or asks >= ASKS or now() - askAt < ASK_GAP or next(W.drivers) or not (W.UI and W.UI.IsShown and W.UI.IsShown()) then return end
	if not (slots.role and slots.role() == "rider" and slots.coldId and B.qArgs) then return end
	local args = B.qArgs("")
	for i = #args + 1, 7 do args[i] = "" end
	args[8] = slots.coldId()
	asks, askAt = asks + 1, now()
	W.CopyToWyft("Q", unpack(args, 1, math.max(8, #args)))
end

function W.WyftTick()
	if not nameAt(place) then return end
	if not inUse() then
		wantedAt = nil
		waiting, said, voices, askedAt, unheard, firstUnheard, asks = {}, {}, {}, nil, 0, nil, 0
		for i = 1, PLACES do leave(nameAt(i)) end
		return
	end
	if W.InBattleground() then return end
	local t = now()
	wantedAt = wantedAt or t
	local _, taken = channels()
	if askedAt and t - askedAt >= JOIN_WAIT and not joined(nameAt(place)) then
		failed()
	elseif unheard >= SILENT_SENDS and t - firstUnheard >= SILENT then
		failed()
	else
		use(wanted())
	end
	local name = nameAt(place)
	for i = 1, PLACES do if i ~= place then leave(nameAt(i)) end end -- (a join answered after it was given up, too)
	if joined(name) then
		askedAt = nil
		local due = waiting
		waiting = {}
		for _, m in pairs(due) do
			if t - m.at <= WAIT then
				W.CopyToWyft(m.kind, unpack(m.args, 1, m.args.n))
				local again = waiting[keyOf(m.kind)]
				if again then again.at = m.at end -- (no room again: its time runs from the first try)
			end
		end
		return ask()
	end
	-- (ours first: a rider or driver whose own channel is on its way does not wait behind this one)
	if askedAt or skipped(place) or taken > ROOM or not BaseMod.joinReady() then return end
	-- (names that refuse stay in the game's list until a logout: a place taken here meanwhile could be the one our own channel needed)
	local slots = W.Mod("Net.ChannelSlots")
	if not W.OnNetwork() and t - wantedAt < OURS_FIRST and not (slots.shutOut and slots.shutOut()) then return end
	local join = JoinTemporaryChannel or JoinChannelByName
	if not join then return end
	askedAt = t
	pcall(join, name)
	W.After(0.5, function() if W.HideChannel then W.HideChannel(name) end end)
	W.After(2, W.WyftTick) -- (then what waited goes)
end

-- (a password was set on one of these names: the game's box that asks for it is closed)
W.On("CHANNEL_PASSWORD_REQUEST", function(name)
	if not W.IsWyftChannel(name) then return end
	refused(name)
	if not StaticPopup_Hide then return end
	local function close()
		if W.InCombat() then W.AfterCombat(close) return end
		pcall(StaticPopup_Hide, "CHAT_CHANNEL_PASSWORD", name)
	end
	close()
	W.After(0, close)
end)

W.Listen("NETWORK", function(on) if on then W.After(1, W.WyftTick) end end)
W.OnLogin(function() W.Every(10, W.WyftTick) end)
