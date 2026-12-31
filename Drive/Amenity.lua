-- Module: Drive.Amenity
-- Purpose: amenities: a small gift the driver hands a rider with the fare (a poultice for the Plaguelands). One item for each place and one
--   for everywhere else; one of it goes into the trade when a rider opens it to pay, once a ride, and the driver's note says so to riders.
-- API: DR.Amenity (Get, Set, Many, SetMany, Now, Name, Note, Words, Heard, IsGift, Give)
-- Internals: bag, stock, emptySlot, freeSlot, inTrade, put
-- Uses: Drive.Trade, Net.DriverList
-- Later: UI.Settings.Pages (its row)
-- Events: listens On TRADE_SHOW, Listen DRIVE_PAID; fires SETTINGS ("amenity")
-- Standalone: no
-- Test: tests/fork/amenity_test.lua
-- From: new in the fork
--
-- Saved for each character: W.Char().amenity = { any = item id, places = { [place] = item id }, many = { [place or "*"] = how many a rider gets, nil = 1 } }.
-- A trade slot takes a whole bag slot, never a part of one: so many are split off into an empty bag slot first, and that small stack goes in.
-- The gift goes out twice. D field 36 is Warmo's own: the item's id ("255718", or "255718x3" for three), so a rider on Warmo reads the
-- driver's note and the gift, each whole and the item in their own language. The note, D field 23, is all that Wuber and Wyft show (ASCII,
-- 32 bytes): the gift goes behind the driver's own words there as far as it fits, and never in their place. Drive.Trade does not count a gift as something sold
-- (IsGift): the rider's gold is still the fare.

local _, W = ...
local Mod = W.Module("Drive.Amenity", { "Drive.Trade", "Net.DriverList" })
local DR = W.Drive
local DL = W.DriverList

local A = {}
DR.Amenity = A
A.WAIT = 0.4  -- s after the window opens before the gift goes in, and between two looks
A.TRIES = 15   -- (a split has to come back from the server before it can go in)
A.MOST = 20    -- of an item for one rider

local function fn(name)
	local f = W.Plain(rawget(_G, name))
	return type(f) == "function" and f or nil
end
local function bag(name)
	local t = W.Plain(rawget(_G, "C_Container"))
	local f = type(t) == "table" and W.Plain(t[name]) or nil
	return type(f) == "function" and f or nil
end
local function saved(write)
	local c = W.Char()
	if type(c) ~= "table" then return {} end
	if type(c.amenity) ~= "table" then
		if not write then return {} end
		c.amenity = {}
	end
	if type(c.amenity.places) ~= "table" then c.amenity.places = {} end
	return c.amenity
end
local function place()
	local ok, at = pcall(DR.Dest)
	return ok and type(at) == "string" and at ~= "" and at ~= "our spot" and at or nil
end

-- the item picked for a place (nil: for everywhere else)
function A.Get(at)
	local s = saved()
	if not at then return tonumber(s.any) end
	return type(s.places) == "table" and tonumber(s.places[at]) or nil
end
function A.Set(at, id)
	local s = saved(true)
	id = tonumber(id)
	if at then s.places[at] = id else s.any = id end
	W.Fire("SETTINGS", "amenity")
end
A.Place = place
-- how many of it one rider gets
function A.Many(at)
	local s = saved()
	local n = type(s.many) == "table" and tonumber(s.many[at or "*"]) or 1
	return math.max(1, math.min(A.MOST, math.floor(n)))
end
function A.SetMany(at, n)
	local s = saved(true)
	if type(s.many) ~= "table" then s.many = {} end
	n = math.max(1, math.min(A.MOST, math.floor(tonumber(n) or 1)))
	s.many[at or "*"] = n > 1 and n or nil
	W.Fire("SETTINGS", "amenity")
end

-- every bag slot: each(bag, slot, info or nil) until it gives something back
local function eachSlot(each)
	local slots, info = bag("GetContainerNumSlots"), bag("GetContainerItemInfo")
	if not (slots and info) then return nil end
	for b = 0, W.Num(rawget(_G, "NUM_BAG_SLOTS")) or 4 do
		local ok, n = pcall(slots, b)
		for i = 1, ok and W.Num(n) or 0 do
			local fine, it = pcall(info, b, i)
			if fine then
				local out = each(b, i, W.Plain(it))
				if out then return out end
			end
		end
	end
end
-- the stack to give from: one of exactly so many, else the smallest that holds more, else the biggest there is. { bag, slot, count }
local function stock(id, want)
	want = want or 1
	local more, less
	local exact = eachSlot(function(b, i, it)
		if type(it) ~= "table" or W.Num(it.itemID) ~= id or W.Plain(it.isBound) == true or W.Plain(it.isLocked) == true then return end
		local s = { bag = b, slot = i, count = W.Num(it.stackCount) or 1 }
		if s.count == want then return s end
		if s.count > want then
			if not more or s.count < more.count then more = s end
		elseif not less or s.count > less.count then less = s end
	end)
	return exact or more or less
end
-- an empty slot in a bag that takes anything (no quiver, no shard bag)
local function emptySlot()
	local free = bag("GetContainerNumFreeSlots")
	return eachSlot(function(b, i, it)
		if it ~= nil then return end
		if b > 0 then
			local ok, _, family = pcall(free or error, b)
			if not ok or (W.Num(family) or 0) ~= 0 then return end
		end
		return { bag = b, slot = i }
	end)
end
-- the gift a rider would get here now, and how many: this place's, or the one for everywhere, whichever the bags hold. nil: none
function A.Now()
	local here = place()
	local id = here and A.Get(here)
	if id and stock(id) then return id, A.Many(here) end
	id = A.Get()
	if id and stock(id) then return id, A.Many() end
end
local asked = {}
function A.Name(id)
	local api = W.Plain(rawget(_G, "C_Item"))
	local get = type(api) == "table" and W.Plain(api.GetItemNameByID) or nil
	local ok, name = pcall(get or error, id)
	name = ok and W.Str(name) or nil
	if name and name ~= "" then return name end
	if type(api) == "table" and type(api.RequestLoadItemDataByID) == "function" then
		pcall(api.RequestLoadItemDataByID, id)
		if not asked[id] then asked[id] = true W.After(1, function() if W.Kit and W.Kit.Soon then W.Kit.Soon() end end) end -- (it's here by then: draw it)
	end
end

-- The one line that Wuber and Wyft show: the driver's own words, then " - Gift: Powerful Poultice", or " - Gift" when the name does not
-- fit, or the words alone when that does not either. Without words of their own: the gift, and "Gift with your ride" for a name that
-- cannot go in a note (letters it does not take, or too long).
function A.Note(own)
	local id, many = A.Now()
	if not id then return own end
	local name = A.Name(id)
	if name and many > 1 then name = many .. "x " .. name end
	local gift = name and not name:find("[\128-\255]") and "Gift: " .. name or nil
	if not gift or #gift > DL.NOTE_MAX or DL.CleanNote(gift) ~= gift then gift = "Gift with your ride" end
	if not own then return gift end
	for _, tail in ipairs({ " - " .. gift, " - Gift" }) do
		local both = own .. tail
		if #both <= DL.NOTE_MAX and DL.CleanNote(both) == both then return both end
	end
	return own
end
-- a gift in words, for a rider on Warmo and for the driver's own preview
function A.Words(id, many)
	local name = A.Name(id)
	if not name then return W.L["Gift with your ride"] end
	return W.L["Gift"] .. ": " .. ((many or 1) > 1 and many .. "x " or "") .. name
end
-- D field 36 of my beacon, or nil
local function giftWire()
	if W.Char().giftNote == false then return nil end
	local id, many = A.Now()
	return id and id .. (many > 1 and "x" .. many or "") or nil
end
W.Mod("Net.Beacons").giftWire = giftWire
-- Reads field 36 of a heard D onto d.gift and d.giftMany (nil: none, or garbled), and takes the gift out of the note, which says it
-- for the others. After the note is read (DL.Heard).
function A.Heard(d, f)
	local id, many = (W.Str(f and f[36]) or ""):match("^(%d+)x?(%d*)$")
	id, many = id and #id <= 7 and tonumber(id) or nil, tonumber(many) or 1
	if not id or id < 1 or many < 1 or many > A.MOST then d.gift, d.giftMany = nil, nil return end
	d.gift, d.giftMany = id, many
	local note = d.note
	if not note then return end
	if note:find("^Gift: ") or note == "Gift with your ride" then d.note = nil return end
	d.note = note:gsub(" %- Gift: .*$", ""):gsub(" %- Gift with your ride$", ""):gsub(" %- Gift$", "")
end
W.Mod("Net.Beacons").giftHeard = A.Heard
local ownNote = DL.NoteWire
function DL.NoteWire() if W.Char().giftNote == false then return ownNote() end return A.Note(ownNote()) end
W.Mod("Net.Beacons").noteWire = DL.NoteWire

-- the item in one of my slots of the trade window: its id, false (empty), nil (cannot be read)
local function inTrade(i)
	local info, link = fn("GetTradePlayerItemInfo"), fn("GetTradePlayerItemLink")
	local ok, name = pcall(info or error, i)
	if not ok then return nil end
	if name == nil then return false end
	local fine, l = pcall(link or error, i)
	l = fine and W.Str(l) or nil
	return l and tonumber(l:match("item:(%d+)")) or nil
end
-- whether what lies in my slot i is a gift of mine and no sale
function A.IsGift(i)
	local id = inTrade(i)
	if not id then return false end
	local s = saved()
	if id == tonumber(s.any) then return true end
	for _, one in pairs(s.places or {}) do if id == tonumber(one) then return true end end
	return false
end
local function freeSlot()
	local free
	for i = 1, W.Num(rawget(_G, "MAX_TRADABLE_ITEMS")) or 6 do
		local id = inTrade(i)
		if id == false then free = free or i elseif A.IsGift(i) then return nil end -- (it is there already)
	end
	return free
end

local function hand()
	local ok, kind, id = pcall(fn("GetCursorInfo") or error)
	if not ok then return "?" end
	return W.Plain(kind), W.Num(id)
end
-- the gift into the window. true: over, whichever way; false: look again. A.taken: what is on its way to the cursor, "gift" or "split"
local function put(t)
	local id = t.gift
	local kind, held = hand()
	if kind == "item" and held == id and A.taken then
		if A.taken == "split" then
			local to = emptySlot()
			if to then W.Try("trade-item", function() bag("PickupContainerItem")(to.bag, to.slot) end) end
		else
			local slot = freeSlot()
			if slot then W.Try("trade-item", function() fn("ClickTradeButton")(slot) end) end
		end
		local over = A.taken == "gift"
		if hand() then pcall(fn("ClearCursor") or error) over = true end
		A.taken = nil
		return over
	end
	if kind or A.taken then return false end -- (the player holds something: theirs to put down; or it is on its way to the cursor)
	if not freeSlot() then return true end
	local s = stock(id, t.many)
	if not s then return not t.split end -- (split: the stack is locked until the server has answered)
	if s.count > t.many then
		if t.split then return false end -- (once a trade; the small stack is not there yet)
		if not (emptySlot() and bag("SplitContainerItem")) then
			W.Print(W.L["No gift for this rider: your bags need one empty slot to split it off the stack."])
			return true
		end
		t.split, A.taken = true, "split"
	elseif t.split and s.count < t.many then return false
	else A.taken = "gift" end
	local ran = W.Try("trade-item", function()
		if A.taken == "split" then bag("SplitContainerItem")(s.bag, s.slot, t.many) else bag("PickupContainerItem")(s.bag, s.slot) end
	end)
	if not ran then A.taken = nil return true end
	return hand() == "item" and put(t)
end

local function due(t)
	local c = t and t.key and type(DR.customers) == "table" and DR.customers[t.key] or nil
	if not c or c.amenity or DR.Rank(c.state) < DR.Rank("joined") then return nil end
	return c
end
-- the gift for the rider whose trade is open; tries: so many looks are left
function A.Give(t, tries)
	if DR.trade ~= t or not due(t) or t.mine == 1 or W.InCombat() or W.IsBlocked("trade-item") then
		local _, held = hand()
		if A.taken and held == t.gift then pcall(fn("ClearCursor") or error) end
		A.taken = nil
		return
	end
	if not t.gift then t.gift, t.many = A.Now() end
	if not t.gift or put(t) then return end
	if tries > 1 then W.After(A.WAIT, function() A.Give(t, tries - 1) end)
	elseif A.taken then
		local _, held = hand()
		if held == t.gift then pcall(fn("ClearCursor") or error) end
		A.taken = nil
	end
end

W.On("TRADE_SHOW", function()
	W.After(A.WAIT, function()
		if DR.trade then A.Give(DR.trade, A.TRIES) end
	end)
end)
-- one a ride: the next trade with this rider (a tip) brings no second one
W.Listen("DRIVE_PAID", function(_, _, _, _, _, _, _, c)
	if type(c) == "table" then c.amenity = true end
end)
