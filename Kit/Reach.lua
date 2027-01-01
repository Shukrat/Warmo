-- Module: Kit.Reach
-- Purpose: "Can riders see you?" and "is anybody looking?": one line on the Drive tab while you are open, and the box it opens. Says yes
--   only with proof: my own messages come back on the riders' channel, and another Warmo or Wuber was heard there or a rider asked me.
--   The rule and what it reads are Wuber's (UI/Driver/Reach.lua 3.0.3). Nothing is sent for it.
-- API: K.Reach(), K.Looking()
-- Uses: Kit.Shell
-- Later: Net.Channels, Net.ChannelSlots, Net.ChannelScale, Net.Base, Net.BusyZones, Net.Bounty, Drive.*
-- Events: listens -; fires -
local _, W = ...
W.Module("Kit.Reach", { "Kit.Shell" })
local K = W.Kit
local DR = W.Drive
local N, S = W.Num, W.Str
local function now() return W.Now() end
local function dr(name, ...)
	local fn = DR[name]
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
end
local function leadLine()
	if not dr("LedByOther") then return nil end
	local _, name = dr("LeaderOf")
	if not S(name) then return nil end
	local who = K.Short(name, "driver")
	return W.Lf("%s leads the group: only the leader can invite. Ask %s to make you leader.", who, who)
end

local PROOF = { echo = 600, others = 300, rider = 900, joining = 90, pendingFor = 120 } -- s

local open0 -- when Open was first seen

---------------------------------------------------------------------------
-- The pure rule
---------------------------------------------------------------------------

-- "3 min", "40 sec", "2 h": a span in seconds
local function span(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	if sec < 60 then return W.Lf("%d sec", math.max(1, sec)) end
	if sec < 3600 then return W.Lf("%d min", math.floor(sec / 60)) end
	return W.Lf("%d h", math.floor(sec / 3600))
end
local function ago(sec) return W.Lf("%s ago", span(sec)) end
K.Ago = ago

-- the words of a pause reason (the beacon says "paused")
local function pausedWhy(f)
	if f.auto == "away" then return W.L["You're away. Move or type, and riders see you open again."] end
	if f.auto == "flight" then return W.L["You're on a flight. Riders see you open again when you land."] end
	if f.auto == "instance" then return W.L["You're in an instance. Leave it so riders can book you."] end
	if f.auto == "shards" then return not DR.IsWarlock() and W.L["Paused: not enough Soul Shards"] or W.L["You don't have enough Soul Shards. Riders see you open again when you get more."] end
	if f.auto == "crew" or f.crew then return f.guests or W.L["Your crew isn't complete. Invite your clickers to the group."] end
	if f.auto == "dead" then return dr("AutoPauseLine") end
	if f.canInvite == false then return f.leads or W.L["Nobody in your group can invite. Make yourself group leader."] end
	return nil
end

-- (3.0.0) the words for a driver who is not listed for one of the other reasons
local function whyOff(f)
	if f.alone == "crew" then return W.Lf("You're in %s's crew", f.captain or "?") end
	if f.off == "no-place-to-summon-to" or f.off == "nobody-to-summon" then
		return DR.IsWarlock() and W.L["Riders are summoned to the place you're standing in (it follows you)."] or W.L["Invite a Warlock to your group."]
	end
	return nil
end

-- the six rows of the sheet: { key, label, value, level }
local function rowsOf(f, s)
	local L = W.L
	local rows = {}
	local function row(key, label, value, level) rows[#rows + 1] = { key = key, label = label, value = value, level = level } end
	-- 1 listed
	if not f.listed then row("listed", L["Listed for riders"], L["Not listed"], "bad")
	elseif f.bstate == "paused" then row("listed", L["Listed for riders"], L["Paused"], "warn")
	elseif f.bstate == "busy" then row("listed", L["Listed for riders"], L["Busy"], "warn")
	else row("listed", L["Listed for riders"], L["Open"], "ok") end
	-- 2 seats
	if not f.listed or f.seats == nil then row("seats", L["Seats riders see"], "-", "check")
	elseif f.seats <= 0 then row("seats", L["Seats riders see"], W.Lf("%d (%s)", 0, L["Group full"]), "bad")
	else row("seats", L["Seats riders see"], tostring(f.seats), "ok") end
	-- 3 the riders' channel
	if not f.live then row("channel", L["Riders' channel"], "-", "check")
	elseif f.joinedLive then row("channel", L["Riders' channel"], f.live, (f.resting or f.paused24) and "warn" or "ok")
	elseif f.paused24 or f.resting then row("channel", L["Riders' channel"], W.Lf("not on %s", f.live), "warn")
	elseif f.limit or f.shutOut then row("channel", L["Riders' channel"], W.Lf("not on %s", f.live), "bad")
	elseif f.pending or f.combat then row("channel", L["Riders' channel"], W.Lf("not on %s", f.live), "check")
	else row("channel", L["Riders' channel"], W.Lf("not on %s", f.live), "bad") end
	-- 4 the driver's messages come back
	if f.echoLive and f.live then row("echo", L["Your messages come back"], W.Lf("on %s", f.live), "ok")
	elseif f.echoOn then row("echo", L["Your messages come back"], W.Lf("on %s only", f.echoOn), "ok")
	else row("echo", L["Your messages come back"], L["no answer"], f.doubt and "bad" or "check") end
	-- 5 another Wuber heard
	if f.othersLive then
		row("others", L["Others on the network heard"], W.Lf("%s ago, on %s", span(f.othersLive), f.othersOn or f.live or "?"), f.othersLive <= PROOF.others and "ok" or "check")
	elseif f.others then
		row("others", L["Others on the network heard"], W.Lf("%s ago, on %s", span(f.others.age), f.others.name or "?"), "check")
	else row("others", L["Others on the network heard"], L["not yet this shift"], "check") end
	-- 6 a rider asked
	if f.rider then row("rider", L["A rider asked you"], ago(f.rider), f.rider <= PROOF.rider and "ok" or "check")
	else row("rider", L["A rider asked you"], L["not yet this shift"], "check") end
	return rows
end

-- facts -> { level, key, line, todo, more, then_, rows } or nil (closed, or riders see the crew through another window: no row)
local function decide(f)
	if type(f) ~= "table" or not f.open then return nil end
	local L = W.L
	local cands = {}
	local function add(key, level, line, todo) cands[#cands + 1] = { key = key, level = level, line = line, todo = todo } end
	local live = f.live
	local joining = L["Wuber is joining its channel. This takes about 30 s."]
	-- 0 (3.0.0) a crew is one driver on the riders' lists: through another window of it riders do see the crew, and that window says how
	-- it stands. Here only what is wrong for all of us: too few clickers, nobody who can invite. After a /reload I wait for its first word
	if not f.listed and f.through and not f.crew then
		if f.throughHeard then
			if f.canInvite ~= false then return nil end
		elseif (f.age or 0) < PROOF.joining then return nil end
	end
	-- 1 not listed at all; 2 paused; 3 Group full; 4 busy
	if not f.listed and f.alone == "asking" then
		add("nolist", "check", L["Checking if riders can see you…"])
	elseif not f.listed then
		add("nolist", "bad", L["Riders can't see you"], f.crew and (f.guests or L["Your crew isn't complete. Invite your clickers to the group."])
			or f.canInvite == false and (f.leads or L["Nobody in your group can invite. Make yourself group leader."]) or whyOff(f))
	else
		if f.bstate == "paused" then add("paused", "warn", L["Riders see you as paused"], pausedWhy(f)) end
		if f.seats ~= nil and f.seats <= 0 then
			add("full", "bad", L['Riders see "Group full"'], W.Lf("Your group has %d of %d places taken. Remove finished riders, or raise Group size in Settings.", f.groupSize or 0, f.maxGroup or 0))
		end
		if f.bstate == "busy" and (f.parked or f.lastRide or (f.seats or 1) > 0) then
			add("busy", "warn", L["Riders see you as busy"], f.parked and L["Log in your clickers to take new riders."] or nil)
		end
	end
	-- 10 rest and the 24 h pause: channels are off on purpose, so no channel problem is added on top
	local off = false
	if f.paused24 then
		off = true
		add("pause", "warn", W.Lf("Wuber's channel is resting here for %d h", math.max(1, f.pauseHours or 1)), L["Riders who already know you can still book you by whisper."])
	elseif f.resting then
		off = true
		add("rest", "warn", L["Wuber's channel isn't answering"], W.Lf("Trying again in %d s. Riders who already know you can still book you.", math.max(1, math.floor(f.restLeft or 1))))
	end
	if not off then
		-- 5-8 the riders' channel
		if not live then
			add("nolive", "check", L["Checking if riders can see you…"], joining)
		elseif not f.joinedLive then
			if f.shutOut then -- (3.0.0: /join would not help: the game refused every name. Before the limit: leaving a channel doesn't help either)
				add("refused", "bad", L["You're not on the riders' channel"], L["The game won't let you into Wuber's channels. Log out to the character screen and back in."])
			elseif f.limit then
				add("limit", "bad", L["You're not on the riders' channel"], W.Lf("Your chat has too many channels. Leave one, and Wuber joins %s by itself.", live))
			elseif f.combat then
				add("fight", "check", L["You're not on the riders' channel yet"], W.Lf("Wuber joins %s when this fight ends.", live))
			elseif f.pending then
				add("pending", "check", L["You're not on the riders' channel yet"], W.Lf("Wuber is rejoining %s: wait 30 s.", live))
			else
				add("notjoined", "bad", L["You're not on the riders' channel"], W.Lf("Type %s", "/join " .. live))
			end
		elseif not f.echoLive and f.doubt then
			-- 9 the driver's own message does not come back
			add("echo", "bad", L["Your messages aren't getting through"], L["Wuber is trying the next channel name: wait about 1 min."])
		end
	end
	-- (Net.Wyft: our own channel fails and Wyft's works: its riders do see us)
	local last = cands[#cands]
	if f.wyft and last and (last.key == "rest" or last.key == "limit" or last.key == "refused" or last.key == "notjoined" or last.key == "echo") then
		-- (shut out or no room: nothing more is tried until the player does something, so their own advice stays)
		if last.key ~= "refused" and last.key ~= "limit" then last.todo = "Wyft's channel works. Warmo keeps trying the main one." end
		last.key, last.level, last.line = "wyft", "warn", "Only riders on Wyft can see you"
	end
	-- 13 (2.9.8) others on this server say another realm type than the driver picked: the last one, riders do see the driver (the
	-- beacon leaves the pick out, Net.Beacons)
	if f.saidType then
		add("type", "warn", W.Lf("Server type: %s", f.myType or "?"), W.Lf("Other players here say %s. ", f.saidType))
	end
	local out = { more = math.max(0, #cands - 1) }
	if #cands == 0 then
		-- 14/15 checking, then ok: green only with proof
		local age = f.age or 0
		local proof = f.echoLive and live and f.joinedLive
			and ((f.othersLive and f.othersLive <= PROOF.others) or (f.rider and f.rider <= PROOF.rider))
		if age < PROOF.joining then
			add("joining", "check", L["Checking if riders can see you…"], joining)
		elseif proof then
			add("ok", "ok", L["Riders can see you"], W.Lf("Riders see: %s · %d seats · %s", L["Open"], f.seats or 0, W.Money(f.price or 0)))
		elseif f.echoLive and live and f.joinedLive then
			local mins = math.max(1, math.floor((f.othersLive or age) / 60))
			add("noproof", "check", W.Lf("Can't tell yet: nobody else heard for %d min", mins), L["Your channel works. Quiet times are normal: riders who come online will see you."])
		else
			add("noecho", "check", L["Checking if riders can see you…"], joining)
		end
	end
	local first = cands[1]
	out.level, out.key, out.line, out.todo = first.level, first.key, first.line, first.todo
	out.then_ = cands[2] and cands[2].todo or nil
	out.rows = rowsOf(f, out)
	return out
end

---------------------------------------------------------------------------
-- Reading the game (only reads)
---------------------------------------------------------------------------

local function mod(name)
	if type(W.modules) ~= "table" or not W.modules[name] then return {} end
	local ok, m = pcall(W.Mod, name)
	return (ok and type(m) == "table") and m or {}
end
local function try(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end
local function lower(s) return type(s) == "string" and s:lower() or nil end

-- a realm type as Settings words it ("US PvP")
local TYPE_WORD = { RPPvP = "RP-PvP", HC = "Hardcore" }
local function typeWords(rs)
	local region, rule = (S(rs) or ""):match("^(%u%u)%-(%a+)$")
	return region and W.Lf("%s %s", W.L[region], W.L[TYPE_WORD[rule] or rule]) or nil
end

local function joined(name)
	if type(name) ~= "string" or type(GetChannelName) ~= "function" then return false end
	local ok, id = pcall(GetChannelName, name)
	id = ok and tonumber(W.Plain(id)) or 0
	return id > 0
end

-- a channel name as players know it: WuberNet, or the walk's own spelling
local function shown(C, name)
	local n = lower(name)
	if not n then return nil end
	if n == "wubernet" then return "WuberNet" end
	local i = try(C.indexOf, n)
	return (i and try(C.Name, i)) or name
end

local function readFacts(t)
	local f = { open = false }
	if dr("IsOpen") ~= true or dr("Mode") == "raid" then
		open0 = nil
		return f
	end
	f.open = true
	open0 = open0 or t
	f.age = t - open0
	local b = dr("NetBeacon")
	f.listed = type(b) == "table"
	if f.listed then f.bstate, f.seats, f.price = b.state, N(b.seats), N(b.price) else f.through, f.throughHeard = dr("SeenThrough") end
	f.manual, f.auto, f.crew = dr("IsPaused") == true, dr("AutoPauseReason"), dr("CrewStops") == true
	if not f.listed then
		f.alone = dr("AloneWhy")
		f.captain = f.alone and W.ShowName(W.Char().captain, "driver", "full")
		local _, off = dr("RidersSee")
		f.off = off
	end
	local g = f.crew and dr("CrewGuests") or nil -- (people here who are not in the crew yet)
	f.guests = g and g.line or nil
	local lead = dr("LeaderOf") -- (3.0.0: a leader who is offline invites nobody)
	lead = lead and type(DR.units) == "table" and DR.units[lead]
	f.canInvite, f.parked, f.lastRide = dr("CanInvite") ~= false and not (lead and dr("Online", lead) == false), dr("CrewParked") == true, dr("LastRide") == true
	f.leads = f.canInvite == false and leadLine() or nil
	f.maxGroup, f.groupSize = N(dr("MaxGroup")), N(dr("GroupSize"))
	f.saidType = typeWords(try(W.RulesetDoubt))
	f.myType = f.saidType and typeWords(try(W.Ruleset))
	-- the channel
	local C, B, Sl = mod("Net.Channels"), mod("Net.Base"), mod("Net.ChannelSlots")
	local st = try(W.ChannelStatus, true)
	st = type(st) == "table" and st or {}
	local live = (W.CHANNEL_CYCLE_ON and S(st.live)) or nil
	if live and (lower(live) == "wubernet" or try(C.isName, live) ~= true) then live = nil end
	f.live, f.speaking = live, S(W.CHANNEL)
	f.joinedLive = live ~= nil and joined(live)
	f.joinedAny = joined(f.speaking) or joined("WuberNet")
	f.echoLive = live ~= nil and try(C.aliveFor, live) == true
	-- (WuberNet: only while Wuber still speaks there. What came back there before the update is no answer of today's)
	if f.echoLive then f.echoOn = live elseif W.CHANNEL_OLD_ON and try(C.aliveFor, "WuberNet") == true then f.echoOn = "WuberNet" end
	f.limit = try(C.atLimit) == true
	f.shutOut = try(Sl.shutOut) == true
	f.wyft = try(W.WyftAlive) == true
	f.combat = try(W.InCombat) == true
	f.doubt = (N(st.inDoubt) or 0) > 0
	f.resting, f.paused24 = st.resting == true, st.paused == true
	if f.paused24 then
		local c = try(B.clock) or 0
		f.pauseHours = math.max(1, math.ceil(((N(st.pausedUntil) or c) - c) / 3600))
	end
	f.lookIn = N(st.lookIn)
	if f.resting then f.restLeft = N(st.restLeft) end -- (the true time left of a rest of two to three minutes)
	local joinFails = type(W.net) == "table" and N(W.net.joinFails) or 0
	f.pending = live ~= nil and not f.joinedLive and not f.limit and try(B.barred) ~= true and joinFails < 2 and f.age < PROOF.pendingFor
	-- who else was heard, and where (the rows of the drivers' list know the name they were heard on). also: another name of the
	-- walk where the riders hear this driver as well (2.9.11): whoever is there counts as here
	local liveL, bestLive, bestAny = lower(live), nil, nil
	local also = live and try(mod("Net.ChannelScale").heardThere) or nil
	local function hear(rows)
		for key, d in pairs(type(rows) == "table" and rows or {}) do
			if type(d) == "table" and key ~= W.myKey and not d.told and N(d.chanAt) and d.chanName then -- (a told row is hearsay, not a voice)
				local age = t - d.chanAt
				if age >= 0 then
					local nm = lower(d.chanName)
					if not bestAny or age < bestAny.age then bestAny = { age = age, name = shown(C, nm) } end
					if liveL and (nm == liveL or nm == also) and (not bestLive or age < bestLive) then bestLive, f.othersOn = age, shown(C, nm) end
				end
			end
		end
	end
	hear(W.drivers)
	hear(W.hiddenDrivers) -- (2.9.6: one not offered to me is still another Wuber on the channel)
	f.othersLive, f.others = bestLive, bestAny
	local ask = type(W.net) == "table" and N(W.net.riderAskAt) or nil
	f.rider = ask and math.max(0, t - ask) or nil
	-- two voices or more name another place of the walk (a fact only, like lookIn: since 2.9.16 the page draws nothing from them)
	local counts, total, fresh = try(Sl.named)
	local mine = live and try(Sl.placeOf, live)
	if type(counts) == "table" and (N(total) or 0) >= 2 and mine then
		local best
		for place, n in pairs(counts) do
			if not best or n > counts[best] or (n == counts[best] and ((fresh and fresh[place] or 0) > (fresh and fresh[best] or 0))) then best = place end
		end
		if best and best ~= mine and counts[best] > (counts[mine] or 0) and (not also or lower(try(C.Name, best)) ~= also) then
			f.most = { place = best, name = try(C.Name, best) }
		end
	end
	return f
end

-- { level = "ok" | "check" | "warn" | "bad", line, todo, rows = { { label, value, level } } }, or nil: closed, or a raid
local kept, keptAt
function K.Reach()
	local t = now()
	if not keptAt or t - keptAt >= 1 or t < keptAt then
		local ok, s = pcall(function() return decide(readFacts(t)) end)
		if not ok then W.Error("reach", s) end
		kept, keptAt = ok and s or nil, t
	end
	return kept
end

-- Riders looking now: how many in the last ten minutes; what places were asked for in the last hour { { place, n } }, most first; and who
-- asks for a place nobody serves, with what they'd pay { { place, riders, low, high } }.
local count, countAt = { n = 0, asked = 0 }, nil
function K.Looking()
	local BZ, B = W.BusyZones, W.Bounty
	local t = now()
	if not countAt or t - countAt >= 2 or t < countAt then -- (a busy evening has hundreds: not counted at every drawing)
		local ok, s = pcall(BZ.Summary)
		s = ok and type(s) == "table" and s or {}
		count.n, count.asked, count.more, countAt = N(s.riders) or 0, N(s.asking) or 0, s.capped == true, t
	end
	local list = {}
	for place, k in pairs(BZ.HourByPlace()) do list[#list + 1] = { place = place, n = k } end
	table.sort(list, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		return a.place < b.place
	end)
	return count.n, list, B and B.Demand() or {}, count.asked, count.more
end
