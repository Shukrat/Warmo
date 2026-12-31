-- Module: Net.Members
-- Purpose: (Warmo) somebody who knows no driver finds one through the member list of our hidden channel. Only people who use the
--   network right now are in it (open drivers, and riders who look), so it takes the place of a built-in list of names, and
--   nobody on it is preferred: a few are picked at random. It works too where the game drops the channel's messages, since
--   the questions go by whisper.
-- API: Mod.look, Mod.members, Mod.due, Mod.stat
-- Uses: Net.Base, Net.Channels, Net.Discovery
-- Later: UI.Kit (is the window open)
-- Events: login, On CHANNEL_ROSTER_UPDATE; fires (none)
--
-- Nothing new is sent. The names go where names from another player go (Net.Discovery heardGossip): at most eight wait, each is
-- asked by whisper inside the usual limits (NETK.ROUND_MAX, NETK.Q_CAP, two tries), and a driver is listed only by their own answer.
-- It only looks while the window is open (or a place is watched), nobody is listed, and the usual ways had NETK.MEMBERS_WAIT s.
local _, W = ...
local Mod = W.Module("Net.Members", { "Net.Base", "Net.Channels", "Net.Discovery" })
local BaseMod, ChannelsMod, DiscoveryMod = W.Mod("Net.Base"), W.Mod("Net.Channels"), W.Mod("Net.Discovery")
local NETK, now, myKey = BaseMod.NETK, BaseMod.now, BaseMod.myKey

NETK.MEMBERS_WAIT = 20   -- s with nobody listed before the first look
NETK.MEMBERS_EVERY = 120 -- s between two looks
NETK.MEMBERS_ASK = 8     -- names taken from one look
NETK.MEMBERS_READ = 200  -- rows of the list read at most

local stat = { looks = 0, seen = 0, taken = 0 }
Mod.stat = stat
local emptySince, lastLook, waiting
local tried = {} -- key -> when it was taken: the others come first

local function global(name) return rawget(_G, name) end

-- our channel's rows in the game's channel window: { its place there, how many are in it }
local function ours()
	local count, info = global("GetNumDisplayChannels"), global("GetChannelDisplayInfo")
	if type(count) ~= "function" or type(info) ~= "function" then return {} end
	local out = {}
	for i = 1, W.Num(count()) or 0 do
		local name, header, _, _, n = info(i)
		name = W.Str(name)
		if name and not W.Plain(header) and ChannelsMod.isName(name) then out[#out + 1] = { i, W.Num(n) or 0 } end
	end
	return out
end

-- The names in the list at place i of the channel window.
function Mod.members(i, n)
	local read = type(C_ChatInfo) == "table" and C_ChatInfo.GetChannelRosterInfo
	local out = {}
	if type(read) ~= "function" then return out end
	for k = 1, math.min(n > 0 and n or NETK.MEMBERS_READ, NETK.MEMBERS_READ) do
		local ok, name = pcall(read, i, k)
		if not ok then break end
		name = W.Str(name)
		if not name and n <= 0 then break end
		name = name and DiscoveryMod.goodName(name)
		if name and W.Key(name) ~= myKey() then out[#out + 1] = name end
	end
	return out
end

local function take(names)
	stat.seen = #names
	-- everybody has the same chance; whoever was asked before comes after the others
	local order = {}
	for i, name in ipairs(names) do order[i] = { name = name, at = tried[W.Key(name)] or -1, r = math.random() } end
	table.sort(order, function(a, b)
		if a.at ~= b.at then return a.at < b.at end
		return a.r < b.r
	end)
	local picked = {}
	for i = 1, math.min(#order, NETK.MEMBERS_ASK) do
		picked[i] = order[i].name
		tried[W.Key(order[i].name)] = now()
	end
	stat.taken = stat.taken + #picked
	if #picked > 0 then DiscoveryMod.heardGossip("#members", picked, false, "members") end
	W.Log("find.members", #picked .. " of " .. #names)
end

local function read()
	if not waiting then return end
	local w = waiting
	waiting = nil
	local n = w.count
	for _, o in ipairs(ours()) do if o[1] == w.at then n = o[2] end end
	take(Mod.members(w.at, n))
	-- the channel window shows what it showed before
	local pick = global("SetSelectedDisplayChannel")
	if w.was and w.was ~= w.at and w.was > 0 and type(pick) == "function" then pcall(pick, w.was) end
end

-- Asks the game for the list; it comes with CHANNEL_ROSTER_UPDATE, or is read after two seconds as it is.
function Mod.look()
	if waiting then return false end
	local list = ours()
	local pick, picked = global("SetSelectedDisplayChannel"), global("GetSelectedDisplayChannel")
	if #list == 0 or type(pick) ~= "function" then return false end
	-- the player has the channel window open: it stays as they left it
	local frame = global("ChannelFrame")
	if type(frame) == "table" and type(frame.IsShown) == "function" and W.Plain(frame:IsShown()) == true then return false end
	lastLook = now()
	stat.looks = stat.looks + 1
	local at = list[(stat.looks - 1) % #list + 1]
	local ok, was = pcall(picked or function() end)
	waiting = { at = at[1], count = at[2], was = ok and W.Num(was) or nil }
	if not W.Try("channel-members", pick, at[1]) then
		waiting = nil
		return false
	end
	local mine = waiting
	W.After(2, function() if waiting == mine then read() end end)
	return true
end

function Mod.due()
	if not W.db or W.net.cantSend or W.InCombat() or W.InInstance() or W.Restricted() then return false end
	if W.RideActive() or W.DriverBeacon and W.DriverBeacon() then return false end
	local shown = type(W.UI) == "table" and type(W.UI.IsShown) == "function" and W.UI.IsShown() == true
	return (shown or W.AnyWatch() == true) and next(W.drivers) == nil
end

local function tick()
	local t = now()
	if not Mod.due() then
		emptySince = nil
		return
	end
	emptySince = emptySince or t
	if t - emptySince < NETK.MEMBERS_WAIT or lastLook and t - lastLook < NETK.MEMBERS_EVERY then return end
	Mod.look()
end

W.On("CHANNEL_ROSTER_UPDATE", function(at)
	at = W.Num(at)
	if waiting and (at == nil or at == waiting.at) then W.After(0, function() W.Safe("channel members", read) end) end
end)
W.OnLogin(function() W.Every(5, function() W.Safe("channel members", tick) end) end)
