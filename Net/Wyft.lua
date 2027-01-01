-- Module: Net.Wyft
-- Purpose: Wyft's channels (WyftRideH, WyftLiftH...: the words of Wuber's walk with another start), held, asked and spoken on the way
--   Wuber does it on its own. Wyft's players speak the same language (prefix, protocol) and meet there. The times and limits are not
--   written here: they are read from Net.ChannelSlots (K), Net.Channels (CHK) and Net.ChannelScale (K).
--   * Who is in: an open driver holds LIVE and NEXT, a rider one name while the window is open, both K.AFTER s longer (Slots.inUse).
--   * Which: a driver takes the lowest name that works; a rider the one most drivers say they speak on (mostNamed), else the lowest.
--   * A name that refuses, does not answer or gives nothing back is passed over by Wuber's ladder (CHK.SKIP). The first name is looked at
--     again beside the one in use (CHK.LOOK_BACK, CHK.LOOK_DOWN), and is LIVE again once something came back there.
--   * A message that does not come back goes once more (CHK.RETRIES); without the second one's echo the name is silent.
--     CHK.SILENT_RUN silent names in a row are an outage: back to the first name, and nothing is judged for CHK.REST s.
--   * What is said there has an allowance of its own, as Wuber's second name has (CHK.COPY_MAX in CHK.COPY_WINDOW s, Net.Channels
--     mayTransmit), and a D waits while the name is busy (Net.ChannelScale decide). NEXT gets a copy only while somebody is there.
--   * A rider asks there as on Wuber's: once on a new name with fewer than K.FEW drivers listed; with our own channel down K.COLD_TRIES
--     times, K.COLD_GAP s apart, then after K.COLD_COOL s.
--   * A rider whom nobody answered looks at the next K.STEP_MAX names, one at a time with one question each, once in K.LOOK_REST s: a driver
--     whom the first name refused is on one of those.
--   * Ours first: see mayJoin. Names that refused stay in the game's list until a logout: no more than Wuber leaves there (K.LOOSE_MAX).
--   * Nothing that goes wrong there touches the network's own channels, and the other way round: with ours down this goes on alone.
--   Not done: Wyft's backup channels (WyftStop). Wyft's drivers stand on Wuber's too, where Net.ChannelSpread looks.
-- API: W.WyftChannel, W.IsWyftChannel, W.OnWyft, W.WyftDriver, W.InWyft, W.WyftNamed, W.WyftHeard, W.WyftCount, W.WyftAnswer, W.WyftAlive, W.WyftSent, W.WyftNotice,
--   W.CopyToWyft, W.WyftUnsent, W.WyftTick
-- Uses: Core.Base, Core.Runtime, Net.Base (joinReady, leaveShut), Net.Channels (CHK, limit), Net.ChannelSlots (K, inUse, tester, role),
--   Net.ChannelScale (K, decide)
-- Later: Net.Transport (W.SendOnWyft), Net.Beacons (qArgs)
-- Events: On CHANNEL_PASSWORD_REQUEST; Listen NETWORK; login, every K.TICK s. The channel notices come from Net.Inbox
-- Check: Dev/smoke_wyft.lua, Dev/smoke_wyft_rules.lua
-- From: new in Warmo 1.0.1 after Wyft 1.0.10's Net/Listen.lua (GPL-3.0); since 1.0.4 on Wuber's own rules
local _, W = ...
W.Module("Net.Wyft", { "Core.Base", "Core.Runtime", "Net.Base", "Net.Channels", "Net.ChannelSlots", "Net.ChannelScale" })
local BaseMod, ChanMod, SlotsMod, ScaleMod = W.Mod("Net.Base"), W.Mod("Net.Channels"), W.Mod("Net.ChannelSlots"), W.Mod("Net.ChannelScale")
local K, CHK, SK = SlotsMod.K, ChanMod.CHK, ScaleMod.K

local VERSION = "2.9.31"  -- what every Wyft says it is (the Wuber it was made from)
local PLACES = 36         -- names of the list looked at (it never ends: three rounds of the words)
local VOICES = 2          -- drivers who have to name a place by whisper (an old Wuber 2.9.31 looks the same); one heard there is enough
local OURS_FIRST = 45     -- s our own channel is given to get in, when the chat list is too full for both to look for a name (OURS_ROOM)
local OURS_ROOM = 8       -- places our own channels may need meanwhile: names that refuse, LIVE and NEXT
local NEXT_FREE = 4       -- places that stay free for the player when NEXT is joined (as Net.ChannelSpread's FREE)
local WAIT = 90           -- s a question may wait for the join

local place = 1    -- LIVE's place in Wyft's list
local seats = {}   -- lower name -> { name, i, role, askedAt, inAt, unheard, firstUnheard, heardAt, saidD, qAt, tries }
local skip = {}    -- lower name -> { untilT, level, look }
local looks = 0    -- looks back at the first name since it last worked
local voices = {}  -- driver key -> { place, at, sure: heard there }
local waiting = { live = {}, next = {} } -- "D" (or X), "Q" -> { at, kind, args, due, tries }
local said = {}    -- the same -> the last { kind, args } handed over
local heard = {}   -- lower name -> { at = { times of D and X }, who = { driver key -> last }, from = { key -> times }, askedAt }
local leftAt, lastJoin, wantedAt = {}, -1e9, nil
local round, roundAt = nil, -1e9 -- a rider's look at the next names: { i, left, since }
local silentRun, outage = 0, -1e9 -- names in a row that gave nothing back; until when that is taken for the game's doing, not theirs

local function now() return GetTime() end
local names, namesOf = {}, nil -- (this faction's)
local function nameAt(i)
	local f = W.Str(W.Faction and W.Faction() or "")
	f = f and f:sub(1, 1):upper()
	if f ~= "H" and f ~= "A" then return nil end
	if namesOf ~= f then
		names, namesOf = { at = {} }, f
		for k = 1, PLACES do
			local round = math.floor((k - 1) / #CHK.WORDS)
			names[k] = "Wyft" .. CHK.WORDS[(k - 1) % #CHK.WORDS + 1] .. f .. (round > 0 and round + 1 or "")
			names.at[names[k]:lower()] = k
		end
	end
	return names[i]
end

local function bare(name)
	name = W.Str(name)
	return name and (name:lower():gsub("^%d+%.%s*", "")) or nil
end
local function placeOf(name)
	name = bare(name)
	if not name or name:sub(1, 4) ~= "wyft" or not nameAt(1) then return nil end
	return names.at[name]
end

-- LIVE there, and its place in Wyft's list.
function W.WyftChannel() return nameAt(place), place end
-- Any name of Wyft's list, this faction's: one just left still has messages on the way.
function W.IsWyftChannel(name) return placeOf(name) ~= nil end

-- Wyft's names in the game's list (lower name -> true: in it; false: listed, but it refused the player), and how many channels there are.
local function listed()
	local out, n = {}, 0
	if type(GetChannelList) ~= "function" then return out, n end
	local res = { pcall(GetChannelList) }
	if not res[1] then return out, n end
	for i = 2, table.maxn(res), 3 do
		n = n + 1
		if placeOf(res[i + 1]) then out[bare(res[i + 1])] = res[i + 2] ~= true end
	end
	return out, n
end

-- (in a fight or an instance a later look does it; a leave can do nothing for minutes: not again before CHK.STUCK_RETRY s)
local function leave(l)
	if not LeaveChannelByName or W.InCombat() or BaseMod.leaveShut() or now() - (leftAt[l] or -1e9) < CHK.STUCK_RETRY then return end
	leftAt[l] = now()
	pcall(LeaveChannelByName, nameAt(placeOf(l)))
end

local function driving() return SlotsMod.tester() == true end
local function inUse() return not W.WuberToo() and SlotsMod.on() and SlotsMod.inUse() end

local function skipped(i)
	local n = nameAt(i)
	local s = n and skip[n:lower()]
	return s ~= nil and now() < s.untilT
end
local function usableFrom(i)
	for k = i, PLACES do if not skipped(k) then return k end end
end

-- A rider's place: the one most drivers name (a tie: the freshest word, then the lower place), as Net.ChannelSlots' mostNamed.
local function mostNamed()
	local count, best = {}, nil
	for key, v in pairs(voices) do
		local d = W.drivers[key]
		if not d or d.told or d.state ~= "open" or now() - v.at > SK.THERE_KEEP then voices[key] = nil
		elseif not skipped(v.place) then
			local c = count[v.place] or { n = 0, at = -1e9 }
			c.n, c.at, c.sure = c.n + 1, math.max(c.at, v.at), c.sure or v.sure
			count[v.place] = c
		end
	end
	for i = 1, PLACES do
		local c, b = count[i], best and count[best]
		if c and (c.sure or c.n >= VOICES) and (not b or c.n > b.n or c.n == b.n and c.at > b.at) then best = i end
	end
	return best
end
local function wanted() return not driving() and mostNamed() or usableFrom(1) end

-- Whether the first name, passed over, is due to be looked at again.
local function lookDue()
	if now() < outage then return false end
	local n = nameAt(1)
	local s = n and skip[n:lower()]
	return s ~= nil and now() < s.untilT and now() >= s.look
end

local function seatOf(name)
	local l = bare(name)
	return l and seats[l] or nil, l
end

local function failed(l, silent)
	silentRun = silent and silentRun + 1 or silentRun
	if silentRun >= CHK.SILENT_RUN then -- (an outage, as in Net.Channels: back to the first name, where everybody is, and quiet for a while)
		silentRun, outage, looks, round = 0, now() + CHK.REST * (1 + math.random() * CHK.REST_JITTER), 0, nil
		for n, s in pairs(skip) do if s.silent then skip[n] = nil end end
		for _, s in pairs(seats) do s.unheard, s.firstUnheard = 0, nil end
		if placeOf(l) ~= 1 then seats[l] = nil leave(l) end
		return
	end
	local i = placeOf(l)
	local s = skip[l] or { level = 0 }
	s.level = s.level + 1
	s.untilT = now() + CHK.SKIP[i == 1 and 1 or math.min(s.level, #CHK.SKIP)]
	if i == 1 then
		s.look = now() + (CHK.LOOK_BACK[looks + 1] or CHK.LOOK_DOWN)
		looks = looks + 1
	else s.look = 1e18 end
	s.silent = silent
	skip[l], seats[l] = s, nil
	leave(l)
end
local function refused(name)
	local s, l = seatOf(name)
	if not s then return false end
	failed(l)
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

-- Net.Base: a message of ours went there (accepted), or the game says that we are not in it.
function W.WyftSent(name, accepted)
	local s = seatOf(name)
	if not s then return end
	if accepted then s.unheard, s.firstUnheard = s.unheard + 1, s.firstUnheard or now()
	elseif now() - s.askedAt >= K.JOIN_NONE then refused(name) end -- (else sent before the join was answered)
end

-- Net.Inbox: something was heard there, ours or another player's: the name works.
function W.WyftHeard(name)
	local s, l = seatOf(name)
	if not s then return end
	s.unheard, s.firstUnheard, s.heardAt = 0, nil, now()
	silentRun, outage = 0, -1e9
	if s.role == "look" or skip[l] then
		skip[l] = nil
		if s.i == 1 then looks = 0 end
		W.After(0, W.WyftTick)
	end
end
-- Whether it carries our words: something came over it lately (Kit.Reach).
function W.WyftAlive()
	local s = seatOf(nameAt(place))
	return W.OnWyft() and s ~= nil and now() - s.heardAt < SK.THERE_KEEP
end

-- Whether this is what a Wyft driver says of themselves: the place they name is on Wyft's list then, not on Wuber's. Only Wyft and Warmo speak
-- on Wyft's channels, and Warmo says who it is (D field 37; before 1.0.4 it said only W.VERSION). So whoever else is heard there is a Wyft,
-- whatever version it says by then, and a version two of them say is Wyft's.
local theirs, saidBy = {}, {} -- driver key -> version; version -> how many of them
local function plainVer(ver) return ((W.Str(ver) or ""):gsub("%-.*$", ""):gsub("[^%d%.]", "")) end
local function noteDriver(key, f)
	local ver = plainVer(f and f[11])
	if (W.Str(f and f[37]) or "") ~= "" or ver == "" or ver == plainVer(W.VERSION) then ver = nil end
	local was = theirs[key]
	if was == ver then return end
	if was then saidBy[was] = saidBy[was] - 1 end
	theirs[key] = ver
	if ver then saidBy[ver] = (saidBy[ver] or 0) + 1 end
end
function W.WyftDriver(ver, key)
	ver = plainVer(ver)
	return ver == VERSION or ver ~= "" and (key ~= nil and theirs[key] == ver or (saidBy[ver] or 0) >= 2)
end
-- Whether I am in this one of Wyft's channels (Net.Members).
function W.InWyft(name)
	local s = seatOf(name)
	return s ~= nil and s.inAt ~= nil and inUse()
end

-- Net.ChannelSlots and Net.Inbox: what was heard there (key nil: our own). D and X make the name busy, SK.PER_SENDER of one player at most.
local function bookOf(l)
	heard[l] = heard[l] or { at = {}, who = {}, from = {}, askedAt = -1e9 }
	return heard[l]
end
local function fresh(list, span)
	local keep = {}
	for _, at in ipairs(list or {}) do if now() - at < span then keep[#keep + 1] = at end end
	return keep
end
function W.WyftCount(name, kind, key, f)
	local i, l, t = placeOf(name), bare(name), now()
	if not i then return end
	local b = bookOf(l)
	if kind == "Q" and key then b.askedAt = t end
	if kind ~= "D" and kind ~= "X" then return end
	local from = fresh(b.from[key or ""], SK.RATE_WINDOW)
	if #from < SK.PER_SENDER or not key then
		from[#from + 1] = t
		b.at = fresh(b.at, SK.RATE_WINDOW)
		b.at[#b.at + 1] = t
	end
	b.from[key or ""] = from
	if not key then return end
	if kind == "X" then voices[key], b.who[key] = nil, nil return end
	b.who[key] = t
	noteDriver(key, f)
	-- (a copy on NEXT names the place its driver speaks on. Only a Wyft's or a Warmo's D is heard here, so the number is one of this list)
	local own = tonumber((W.Str(f and f[27]) or ""):match("^%d+$"))
	voices[key] = { place = own and own >= 1 and own <= PLACES and own or i, at = t, sure = true }
end

function W.WyftNamed(key, i)
	i = tonumber(i)
	if not (key and i and i >= 1 and i <= PLACES and i == math.floor(i)) then return end
	local was = voices[key]
	voices[key] = { place = i, at = now(), sure = was ~= nil and was.sure and was.place == i or nil }
end

function W.OnWyft()
	local name = nameAt(place)
	return name ~= nil and seats[name:lower()] ~= nil and seats[name:lower()].inAt ~= nil and inUse()
end

---------------------------------------------------------------------------
-- Saying things there
---------------------------------------------------------------------------

local function keyOf(kind) return kind == "X" and "D" or kind end
local function roleSeat(role)
	for l, s in pairs(seats) do if s.role == role then return s, l end end
end

-- Whether anybody is on NEXT: a driver who speaks there, or a rider who asked there lately.
local function livesThere(s, l)
	if now() - bookOf(l).askedAt < SK.ASKED_KEEP then return true end
	for _, v in pairs(voices) do if v.sure and v.place == s.i and now() - v.at < SK.THERE_KEEP then return true end end
	return false
end

-- How long a D waits for the name to be less busy, by Wuber's own rule (0: it goes). The first one on a name never waits.
local function hold(s, l, tries)
	if not s.saidD then return 0 end
	local b, n = bookOf(l), 1
	b.at = fresh(b.at, SK.RATE_WINDOW)
	for key, at in pairs(b.who) do if now() - at > SK.DRIVERS_WINDOW then b.who[key], b.from[key] = nil, nil else n = n + 1 end end
	return ScaleMod.decide(#b.at, true, nil, n, nil, tries)
end

local function give(s, kind, args)
	if kind == "D" then -- (the place in Wyft's list, not in ours; none before something came back there, as Slots.place)
		local a = { n = math.max(args.n, 27), unpack(args, 1, args.n) }
		for i = 1, a.n do if a[i] == nil then a[i] = "" end end
		a[27] = W.WyftAlive() and tostring(place) or ""
		args = a
	end
	if not W.SendOnWyft(s.name, kind, args) then return false end
	if kind == "D" then s.saidD = true elseif kind == "X" then s.saidD = nil end
	if kind == "Q" then s.qAt = now() end
	return true
end

local flush
local function put(role, m)
	local s, l = roleSeat(role)
	local k = keyOf(m.kind)
	waiting[role][k] = nil
	if role == "next" and not (s and s.inAt and (m.kind == "X" and s.saidD or m.kind == "D" and livesThere(s, l))) then return false end
	if not (s and s.inAt) then waiting[role][k] = m return false end -- (the join is still to come)
	local wait = m.kind == "D" and hold(s, l, m.tries) or 0
	if wait > 0 then
		m.tries, m.due = (m.tries or 0) + 1, now() + wait
		waiting[role][k] = m
		W.After(wait + 0.05, flush)
		return false
	end
	return give(s, m.kind, m.args)
end
function flush()
	if not inUse() then return end
	for role, box in pairs(waiting) do
		local s = roleSeat(role)
		for k, m in pairs(box) do
			if k ~= "D" and now() - m.at > WAIT then box[k] = nil
			elseif s and s.inAt and now() >= (m.due or 0) then put(role, m) break end -- (one a look: put writes into the box)
		end
	end
end

-- Net.Transport: the same message on Wyft's channels. Returns whether one is on its way on LIVE there.
function W.CopyToWyft(kind, ...)
	if not nameAt(1) or not inUse() then return false end
	local args = { n = select("#", ...), ... }
	said[keyOf(kind)] = { kind = kind, args = args }
	if kind == "D" or kind == "X" then put("next", { at = now(), kind = kind, args = args }) end
	return put("live", { at = now(), kind = kind, args = args })
end

-- Net.Transport: one found no room in the allowance. A driver's is said as soon as there is some: else the riders there read an old one.
function W.WyftUnsent(kind, name)
	local s, m = seatOf(name), keyOf(kind) == "D" and said.D
	if s and kind == "Q" then s.qAt, s.tries = nil, math.max(0, s.tries - 1) end -- (not asked yet)
	if s and m and waiting[s.role] and not waiting[s.role].D then waiting[s.role].D = { at = now(), kind = m.kind, args = m.args } end
end

-- "Who drives?", by a rider with the window open. Wuber's own question is copied here when it goes (Net.ChannelSlots coldAsk).
local function ask(s)
	local B, t = W.Mod("Net.Beacons"), now()
	if s.role == "next" or t - s.inAt < K.COLD_LISTEN or not (W.UI and W.UI.IsShown and W.UI.IsShown()) then return end
	if SlotsMod.role() ~= "rider" or driving() or not B.qArgs or W.RideActive and W.RideActive() then return end
	local n = 0
	for _, d in pairs(W.drivers) do if not d.told and d.state == "open" then n = n + 1 end end
	if n >= K.FEW then return end
	if s.qAt and t - s.qAt < SK.ASKED_LIVE then -- (asked here already: again only as the cold ask does, when our own channel can't)
		if n > 0 or W.OnNetwork() then return end
		if t - s.qAt >= K.COLD_COOL then s.tries = 0 elseif s.tries >= K.COLD_TRIES or t - s.qAt < K.COLD_GAP then return end
	end
	local args = B.qArgs("")
	for i = #args + 1, 7 do args[i] = "" end
	args[8] = SlotsMod.coldId()
	args.n = math.max(8, #args)
	s.tries = s.tries + 1
	said.Q = { kind = "Q", args = args }
	waiting.live.Q = nil
	give(s, "Q", args)
end

-- Net.ChannelScale: a driver's own D by whisper. With our own channel down it answers my question on the name I look at: they are on that one.
function W.WyftAnswer(key)
	local s = roleSeat("look")
	if key and s and s.qAt and now() - s.qAt < K.COLD_KEEP and not W.OnNetwork() then voices[key] = { place = s.i, at = now(), sure = true } end
end

---------------------------------------------------------------------------
-- The names held
---------------------------------------------------------------------------

local function roundTick(t)
	if driving() or next(W.drivers) or not (W.UI and W.UI.IsShown and W.UI.IsShown()) then round = nil return end
	local s = roleSeat("live")
	if not round then
		if not (s and s.qAt) or t - s.qAt < K.COLD_GAP + K.COLD_NOD or t - roundAt < K.LOOK_REST then return end
		round, roundAt = { i = usableFrom(s.i + 1), left = K.STEP_MAX, since = t }, t
	else
		local n = nameAt(round.i)
		local r = seats[n:lower()]
		if not (skipped(round.i) or r and r.qAt and t - r.qAt >= K.LOOK_WAIT or t - round.since >= K.TRIAL_MAX) then return end
		round = { i = usableFrom(round.i + 1), left = round.left - 1, since = t }
	end
	if not round.i or round.left < 1 then round = nil end
end

local function clear()
	seats, voices, said, heard, wantedAt, round = {}, {}, {}, {}, nil, nil
	waiting = { live = {}, next = {} }
end

-- { role, place } in the order they are joined.
local function plan(taken)
	local out, live = {}, wanted()
	if not live then return out end
	out[1] = { "live", live }
	if round and round.i ~= live then out[2] = { "look", round.i }
	elseif lookDue() and live ~= 1 then out[2] = { "look", 1 }
	elseif driving() then
		local nx = usableFrom(live + 1)
		if nx then out[2] = { "next", nx } end
	end
	local nx = out[2] and nameAt(out[2][2]):lower()
	if nx and not (seats[nx] and seats[nx].inAt) and (not W.OnNetwork() and taken + OURS_ROOM > ChanMod.limit() or taken + 1 > ChanMod.limit() + 2 - NEXT_FREE) then out[2] = nil end
	return out
end

-- Ours first. Names that refuse stay in the game's list until a logout, so a place taken here could be the one our own channel needs: with
-- room for both nobody waits, else Wuber's gets OURS_FIRST s, or until it is in or has nowhere left to go.
local function mayJoin(taken, list)
	if now() - lastJoin < K.JOIN_GAP or taken >= ChanMod.limit() or not BaseMod.joinReady() then return false end
	local loose = 0
	for _, isIn in pairs(list) do if not isIn then loose = loose + 1 end end
	if loose >= K.LOOSE_MAX + (ChanMod.limit() + 2 - taken > K.LOOSE_FREE + OURS_ROOM and K.LOOSE_MORE or 0) then return false end
	if W.OnNetwork() or SlotsMod.shutOut() or now() - wantedAt >= OURS_FIRST then return true end
	return taken + OURS_ROOM <= ChanMod.limit() and now() - wantedAt >= K.JOIN_GAP
end

local function join(role, i)
	local fn, name = JoinTemporaryChannel or JoinChannelByName, nameAt(i)
	if not fn then return end
	lastJoin = now()
	leftAt[name:lower()] = nil
	seats[name:lower()] = { name = name, i = i, role = role, askedAt = now(), unheard = 0, heardAt = -1e9, tries = 0 }
	pcall(fn, name)
	W.After(0.5, function() if W.HideChannel then W.HideChannel(name) end end)
	W.After(K.COLD_LISTEN + 1, W.WyftTick) -- (then what waited goes)
end

function W.WyftTick()
	if not W.loggedIn or not nameAt(1) then return end
	if W.WuberToo() then return clear() end -- (theirs to hold or leave)
	local list, taken = listed()
	if not inUse() then
		clear()
		for l in pairs(list) do leave(l) end
		return
	end
	if W.InBattleground() then return end
	local t = now()
	if not wantedAt then wantedAt = t W.After(K.JOIN_GAP + 0.05, W.WyftTick) end
	for l, s in pairs(seats) do
		if list[l] then
			if not s.inAt then s.inAt = t W.After(K.COLD_LISTEN + 0.05, W.WyftTick) end
			if t < outage then s.unheard, s.firstUnheard = 0, nil -- (nothing is judged, and nothing tried for its own sake)
			elseif s.unheard >= 2 and t - s.firstUnheard >= CHK.RETRIES[1] + CHK.ECHO_WAIT then failed(l, true)
			elseif s.unheard == 1 and t - s.firstUnheard >= CHK.RETRIES[1] then
				local m = said[driving() and "D" or "Q"]
				if m and not (m.kind == "D" and s.role == "next") then give(s, m.kind, m.args) end
			elseif s.role == "look" and s.i == 1 and t - s.inAt >= CHK.RETRIES[1] + CHK.ECHO_WAIT then failed(l, true) end -- (nothing came over it)
		elseif list[l] == false or s.inAt or t - s.askedAt >= K.JOIN_NONE then failed(l) end -- (refused, put out, or never answered)
	end
	roundTick(t)
	list, taken = listed()
	local want, live = plan(taken), nil
	for _, p in ipairs(want) do
		local l = nameAt(p[2]):lower()
		want[l] = p[1]
		if p[1] == "live" then live = p[2] end
	end
	-- (the name in use stays LIVE until the better one is in, if it still works)
	local cur, new = nameAt(place):lower(), live and nameAt(live):lower()
	if live and live ~= place and seats[cur] and seats[cur].inAt and not (seats[new] and seats[new].inAt) then
		want[cur] = "live"
		want[new] = "next"
		for l, role in pairs(want) do if type(l) == "string" and role ~= "live" and l ~= new then want[l] = nil end end
	elseif live then place = live end
	for l, s in pairs(seats) do
		if want[l] then s.role = want[l] else seats[l] = nil end
	end
	for l in pairs(list) do if not seats[l] then leave(l) end end
	flush()
	for _, s in pairs(seats) do
		if s.inAt then
			if s.role == "look" and not s.saidD and not s.qAt then -- (one word there: does it come back?)
				if driving() and said.D and said.D.kind == "D" then give(s, "D", said.D.args) end
			end
			ask(s)
		end
	end
	if not mayJoin(taken, list) then return end
	for _, p in ipairs(want) do
		local l = nameAt(p[2]):lower()
		if want[l] and not seats[l] then
			if list[l] ~= nil then -- (still in the game's list: a join does nothing until it is gone)
				if p[1] == "look" and skip[l] then skip[l].look = t + CHK.LOOK_DOWN elseif list[l] == false then failed(l) end
				return
			end
			return join(want[l], p[2])
		end
	end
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
W.OnLogin(function() W.Every(K.TICK, W.WyftTick) end)
