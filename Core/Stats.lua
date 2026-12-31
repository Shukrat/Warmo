-- Module: Core.Stats
-- Purpose: trips, lifetime totals, W.Stats, rider tiers (data only).
-- API: W.DayInfo, W.PlaceKey, W.RebuildTotals, W.AddTrip, W.Stats, W.TIERS, W.Tier, W.TierName,
--   W.TierProgress, W.RiderLabel, W.RANKS, W.RankOf, W.TOP_RANK_RUNG, W.IsTopRank, W.RodeWith
-- Internals: (none)
-- Uses: (none)
-- Later: (none)
-- Events: listens (none); fires (none)
-- Standalone: no
-- Test: tests/core/stats_test.lua
-- From: Core.lua 275-529 (Wuber 2.2.1)
--
local _, W = ...
local Mod = W.Module("Core.Stats", {})

---------------------------------------------------------------------------
-- Trips, lifetime totals, stats, rider levels (data only)
---------------------------------------------------------------------------
-- W.db.rides keeps the last 100 trips; W.db.totals keeps lifetime counts so levels
-- survive the cap:
--   { rides, spent, saved, savedValue, places = { [placeKey] = true }, placeCount,
--     drivers = { [driverKey] = { name, n } }, firstAt, lastAt }

-- A local calendar day number, the hour and the weekday (1 Sunday .. 7 Saturday) of a
-- time() value. Without date(): UTC days, no hour or weekday.
local function dayInfo(at)
	at = tonumber(at)
	if not at then return nil end
	if type(date) == "function" then
		local ok, t = pcall(date, "*t", at)
		if ok and type(t) == "table" and t.year then
			local noon
			if type(time) == "function" then
				local ok2, v = pcall(time, { year = t.year, month = t.month, day = t.day, hour = 12 })
				if ok2 and type(v) == "number" then noon = v end
			end
			return math.floor((noon or at) / 86400), t.hour, t.wday
		end
	end
	return math.floor(at / 86400), nil, nil
end
W.DayInfo = dayInfo

local function placeKey(dest)
	dest = tostring(dest or "")
	if W.ExactPlace then
		local p = W.ExactPlace(dest)
		if p then dest = p.name end
	end
	if W.NormPlace then return W.NormPlace(dest) end
	return dest:lower()
end
W.PlaceKey = placeKey

local function newTotals()
	return { paidOnly = true, rides = 0, spent = 0, saved = 0, savedValue = 0, places = {}, placeCount = 0, drivers = {} }
end

-- Adds one trip to the lifetime totals.
local function countTrip(t, trip)
	if type(trip) ~= "table" then return end
	-- a ride ended without paying (End ride, or ended by itself) counts for nothing: no ride,
	-- place, level or time saved
	if trip.unpaid then return end
	t.rides = t.rides + 1
	t.spent = t.spent + math.max(0, tonumber(trip.price) or 0)
	t.saved = t.saved + math.max(0, tonumber(trip.saved) or 0)
	t.savedValue = t.savedValue + math.max(0, tonumber(trip.savedValue) or 0)
	-- the flight costs a summon spared: only what a flight master showed (exact); a cost
	-- from before that rule is left out (review 2.2 #10: never a number we can't back)
	local fc = tonumber(trip.flightCost)
	if fc and fc > 0 and tonumber(trip.flightExact) == 1 then
		t.flightSaved = (t.flightSaved or 0) + fc
		t.flightRides = (t.flightRides or 0) + 1
	end
	local pk = placeKey(trip.dest)
	if pk ~= "" and not t.places[pk] then
		t.places[pk] = true
		t.placeCount = t.placeCount + 1
	end
	local dk = trip.driverKey or (W.Key and W.Key(trip.driver))
	if dk then
		local e = t.drivers[dk] or { name = trip.driver, n = 0 }
		e.n = e.n + 1
		e.name = trip.driver or e.name
		t.drivers[dk] = e
	end
	local at = tonumber(trip.at)
	if at then
		if not t.firstAt or at < t.firstAt then t.firstAt = at end
		if not t.lastAt or at > t.lastAt then t.lastAt = at end
	end
end

-- Builds W.db.totals again from the saved trips (first load after the update).
function W.RebuildTotals()
	local db = W.db or W.InitDB()
	local t = newTotals()
	for _, trip in ipairs(db.rides) do countTrip(t, trip) end
	db.totals = t
	return t
end

local function totals()
	local db = W.db or W.InitDB()
	if type(db.totals) ~= "table" then return W.RebuildTotals() end
	return db.totals
end

-- (2.6.2) How many paid rides the rider has taken with this driver (key = W.Key(name)), or 0.
function W.RodeWith(key)
	if not key then return 0 end
	local drivers = totals().drivers
	if type(drivers) ~= "table" then return 0 end
	local e = drivers[key]
	if type(e) ~= "table" then return 0 end
	local n = tonumber(e.n) or 0
	if n < 1 then return 0 end
	return math.floor(n)
end

-- Saves a finished trip: { at = time(), driver, driverKey, dest, price, stars, saved
-- (seconds of flying saved, or nil), savedValue (copper, at the rate then), fromZone,
-- service }. Keeps the last 100 trips; the lifetime totals count every one.
function W.AddTrip(trip)
	local list = (W.db or W.InitDB()).rides
	local t = totals() -- built (from the trips so far) before this one is added: counted once
	trip.ruleset = trip.ruleset or W.Ruleset() -- whose drivers it may suggest later (W.SeenHere); stats count all
	if not trip.ruleset then trip.heardOn = W.ServerId() end
	list[#list + 1] = trip
	while #list > 100 do table.remove(list, 1) end
	countTrip(t, trip)
end

-- (3.0.0) A trip kept as unpaid is paid after all: it counts from now on, once. Whether it did.
function W.CountLateTrip(trip)
	if type(trip) ~= "table" or not trip.unpaid then return false end
	local t = totals() -- (built, if need be, while this trip still counts for nothing)
	trip.unpaid = nil
	countTrip(t, trip)
	return true
end

-- The rider's stats: { rides, places (distinct destinations), spent (copper), saved
-- (seconds), savedValue (copper), favouriteDriver (name), favouriteKey, favouriteCount,
-- firstAt, lastAt }.
function W.Stats()
	local t = totals()
	local favKey, fav
	for k, e in pairs(t.drivers) do
		if not fav or e.n > fav.n or (e.n == fav.n and tostring(k) < tostring(favKey)) then favKey, fav = k, e end
	end
	return {
		rides = t.rides, places = t.placeCount, spent = t.spent, saved = t.saved,
		savedValue = t.savedValue, favouriteDriver = fav and fav.name or nil, favouriteKey = favKey,
		favouriteCount = fav and fav.n or 0, firstAt = t.firstAt, lastAt = t.lastAt,
		flightSaved = t.flightSaved or 0, flightRides = t.flightRides or 0, flightAbout = false,
	}
end

-- Rider levels: Bronze from 3 rides, Silver from 10, Gold from 25.
W.TIERS = W.LWords(function() return { { name = W.L["Bronze"], at = 3 }, { name = W.L["Silver"], at = 10 }, { name = W.L["Gold"], at = 25 } } end)

-- The rider's level 0..3 (0: none yet), from `rides` or the lifetime total.
function W.Tier(rides)
	rides = tonumber(rides) or totals().rides
	local tier = 0
	for i, t in ipairs(W.TIERS) do
		if rides >= t.at then tier = i end
	end
	return tier
end

-- "Bronze", "Silver", "Gold"; "New rider" for 0.
function W.TierName(t)
	t = tonumber(t) or 0
	local e = W.TIERS[t]
	return e and e.name or W.L["New rider"]
end

-- For the level bar: tier, rides, rides where this level began, rides for the next (nil at Gold).
function W.TierProgress()
	local rides = totals().rides
	local tier = W.Tier(rides)
	local from = tier > 0 and W.TIERS[tier].at or 0
	local nextT = W.TIERS[tier + 1]
	return tier, rides, from, nextT and nextT.at or nil
end

-- What a driver sees about a rider: "Gold rider · 31 rides", "3 rides", or "" (round-one
-- riders send neither).
function W.RiderLabel(tier, rides)
	tier, rides = tonumber(tier) or 0, tonumber(rides)
	local parts = {}
	if tier >= 1 and tier <= 3 then parts[#parts + 1] = W.Lf("%s rider", W.TierName(tier)) end
	if rides and rides > 0 then parts[#parts + 1] = W.Plural(rides, "%s ride", "%s rides") end
	return table.concat(parts, " \194\183 ")
end

-- Driver ranks (from verified summons): rung 1..16, title, nextAt (nil on the top rung).
-- (2.9.2) Eleven new tiers (rungs 6..16, 2,000..99,999) above Has The Knowledge; gold starts at rung 9 (5,000, Knows a Shortcut).
-- Stays within beacon field 22's 1..99999 cap; >= 99999 stays on rung 16 (Literally Uber) with nextAt = nil.
W.TOP_RANK_RUNG = 9
W.RANKS = W.LWords(function() return {
	{ at = 0, title = "Learner", label = W.L["Learner"] },
	{ at = 10, title = "Cabbie", label = W.L["Cabbie"] },
	{ at = 50, title = "Black Cab", label = W.L["Black Cab"] },
	{ at = 250, title = "Chauffeur", label = W.L["Chauffeur"] },
	{ at = 1000, title = "Has The Knowledge", label = W.L["Has The Knowledge"] },
	{ at = 2000, title = "Been Busy, Mate?", label = W.L["Been Busy, Mate?"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 3000, title = "2 Mins Away", label = W.L["2 Mins Away"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 4000, title = "Free Mints", label = W.L["Free Mints"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 5000, title = "Knows a Shortcut", label = W.L["Knows a Shortcut"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 10000, title = "Card Machine's Broken", label = W.L["Card Machine's Broken"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 20000, title = "High Mileage", label = W.L["High Mileage"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 30000, title = "Epic Wuber Driver", label = W.L["Epic Wuber Driver"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 40000, title = "The Dispatcher", label = W.L["The Dispatcher"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 50000, title = "Lord of the Rift", label = W.L["Lord of the Rift"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 75000, title = "Cosmic Cabbie", label = W.L["Cosmic Cabbie"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
	{ at = 99999, title = "Literally Uber", label = W.L["Literally Uber"] }, -- the shelf draws it as a row that wraps (Shelf.lua T.ParaFit)
} end)

function W.RankOf(count)
	if type(count) ~= "number" or count ~= count or count < 0 then return nil end
	local rung = 1
	for i = 2, #W.RANKS do
		if count >= W.RANKS[i].at then rung = i end
	end
	local nxt = W.RANKS[rung + 1]
	return rung, W.RANKS[rung].title, nxt and nxt.at or nil
end

function W.IsTopRank(count)
	local rung = W.RankOf(count)
	return rung ~= nil and rung >= W.TOP_RANK_RUNG
end
