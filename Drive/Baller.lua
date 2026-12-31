-- Module: Drive.Baller
-- Purpose: who wears Wuber's BALLER shades (heard from other players, and this player's own). Data only.
-- API: W.BallerMark, W.BallerMarked, W.BallerMarkLeft, W.BallerAny, W.BallerRestore, W.BALLER_OLD_SECS
-- Internals: shades, saveHeard
-- Events: listens login; fires BALLER_MARK (key, true | false)
-- Standalone: no
-- From: the second half of Wuber's Drive/Glow.lua; its GLOW UP (tip streaks) is gone in Warmo 0.2.6
local _, W = ...
W.Module("Drive.Baller", {})

-- real time (time()): the same after a /reload or a restart
local function wallNow() return type(W.WallNow) == "function" and W.WallNow() or W.Now() end

---------------------------------------------------------------------------
-- BALLER MODE: who wears the Gold Aviator Shades (2.8.1; 2.8.2: 3 days). Heard from other players' "U" and set for this player by
-- Net.Rides; FX.Nameplates draws them. The ends are time() values: a heard "2"/"4" is saved (W.db.ballerHeard) so a /reload
-- keeps showing them.
---------------------------------------------------------------------------

local BALLER_RIDE_TTL = 1200 -- s: a BALLER ride under way ("1") counts at most this long without news
W.BALLER_OLD_SECS = 600       -- s: a 2.8.1 sender's "2" carries no time left: its own 10 minutes
local BALLER_HEARD_MAX = 200 -- heard shades kept over a /reload, at most
local shades = {}            -- [key] = { untilAt = wallNow() value, ride = bool }

local function myKeyNow() return W.myKey or (W.Me and W.Key(W.Me())) end

-- W.BallerMarked(name or key) -> true while that player wears the shades
function W.BallerMarked(nameOrKey)
	local key = W.Key(W.Str(nameOrKey))
	local e = key and shades[key]
	return e ~= nil and wallNow() < (e.untilAt or 0)
end

-- seconds left on a key's shades (any key), or nil
function W.BallerMarkLeft(nameOrKey)
	local key = W.Key(W.Str(nameOrKey))
	local e = key and shades[key]
	if not e or not W.BallerMarked(key) then return nil end
	return math.max(0, (e.untilAt or 0) - wallNow())
end

-- W.BallerAny(but) -> true while anybody (but this key) wears them
function W.BallerAny(but)
	local t = wallNow()
	for k, e in pairs(shades) do
		if k ~= but and t < (e.untilAt or 0) then return true end
	end
	return false
end

-- the heard shades kept for a /reload: W.db.ballerHeard[key] = end (time()); never my own (Net.Rides keeps those)
local function saveHeard(key, untilAt)
	local db = W.db
	if type(db) ~= "table" or not key or key == myKeyNow() then return end
	if type(db.ballerHeard) ~= "table" then
		if not untilAt then return end
		db.ballerHeard = {}
	end
	local list = db.ballerHeard
	if not untilAt then list[key] = nil return end
	if list[key] == nil then
		local n, t = 0, wallNow()
		for k, v in pairs(list) do
			if (tonumber(v) or 0) <= t then list[k] = nil else n = n + 1 end
		end
		if n >= BALLER_HEARD_MAX then return end
	end
	list[key] = untilAt
end

-- Marks a key's shades. flag "1": a BALLER ride under way (at most BALLER_RIDE_TTL); "2" (paid) and "4" (still wearing
-- them): until expiresAt (a time() value; "2" without one: W.BALLER_SHADES_SECS from now); "0" (undone) and "3"
-- (hidden by their owner): gone. Says BALLER_MARK (key, true | false).
function W.BallerMark(nameOrKey, flag, expiresAt)
	local key = W.Key(W.Str(nameOrKey))
	if not key or key == "" then return false end
	if flag == "0" or flag == "3" or flag == false or flag == nil then
		shades[key] = nil
		saveHeard(key, nil)
		W.Fire("BALLER_MARK", key, false)
		return true
	end
	local t = wallNow()
	for k, e in pairs(shades) do -- (what has run out goes here: asking about it changes nothing)
		if t >= (e.untilAt or 0) then shades[k] = nil end
	end
	expiresAt = W.Num(expiresAt)
	if flag == "2" or flag == "4" then
		local untilAt = expiresAt or (t + (W.BALLER_SHADES_SECS or 259200))
		shades[key] = { untilAt = untilAt, ride = false }
		saveHeard(key, untilAt)
	else
		shades[key] = { untilAt = expiresAt or (t + BALLER_RIDE_TTL), ride = true }
	end
	W.Fire("BALLER_MARK", key, true)
	return true
end

-- W.BallerRestore() -> how many heard shades came back after a /reload or a login: those that have not ended yet
function W.BallerRestore()
	local db = W.db
	local list = type(db) == "table" and type(db.ballerHeard) == "table" and db.ballerHeard or nil
	if not list then return 0 end
	local t, n = wallNow(), 0
	for k, v in pairs(list) do
		local untilAt = tonumber(v)
		if type(k) ~= "string" or not untilAt or untilAt <= t or k == myKeyNow() then
			list[k] = nil
		elseif not shades[k] then
			shades[k] = { untilAt = untilAt, ride = false }
			n = n + 1
		end
	end
	return n
end
W.OnLogin(function() W.Safe("baller restore", W.BallerRestore) end)
