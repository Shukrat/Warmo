-- Module: Net.Community
-- Purpose: The WoW Community named "Wuber", when the player is in it: finding it, so its online members can be asked by
--   whisper who drives (W.CommunityOnline, Net.Discovery).
-- API: CX.api, CX.call, CX.club
-- Internals: CX (the table Net.Rides and Net.Flights keep a few functions in as well)
-- Uses: Net.Base
-- Events: listens (none); fires (none)
-- Test: Dev/smoke_community.lua
-- (1.0.5) Wuber's second channel over the community's chat is gone: the game takes addon messages there and delivers none.

local _, W = ...
local Mod = W.Module("Net.Community", { "Net.Base" })
local plain, str = W.Plain, W.Str

local CX = {
	ONLINE_MAX = 10, -- online members asked who drives, Warlocks first
	KEEP = 60,       -- the list of them is read again after this many seconds
	LOOK = 15,       -- ... and not being in the community is looked at again after this many
}

function CX.api(name)
	local C = C_Club
	if type(C) ~= "table" then return nil end
	local fn = C[name]
	return type(fn) == "function" and fn or nil
end

-- C_Club.<name>(...) under pcall: ok, first, second (ok false when missing or it raised).
function CX.call(name, ...)
	local fn = CX.api(name)
	if not fn then return false end
	local res = { pcall(fn, ...) }
	if not res[1] then return false end
	return true, res[2], res[3]
end

-- The id of the community "Wuber" (any case) the player is in, else nil.
function CX.club()
	local okc, list = CX.call("GetSubscribedClubs")
	if not okc or type(list) ~= "table" then return nil end
	-- a guild is a club too (and one may be called Wuber): communities only
	local guildType = (type(Enum) == "table" and type(Enum.ClubType) == "table" and Enum.ClubType.Guild) or 2
	for _, info in ipairs(list) do
		local name = type(info) == "table" and plain(info.clubType) ~= guildType and str(info.name) or nil
		if name and name:lower():match("^%s*(.-)%s*$") == "wuber" then
			local id = plain(info.clubId)
			if id ~= nil and id ~= "" then return id end
		end
	end
	return nil
end

-- for the Net modules that load after this one
Mod.CX = CX
