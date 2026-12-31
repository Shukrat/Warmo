-- Module: Kit.Map
-- Purpose: where people offer summons, on the game's two maps: a small portal on every such place of the world map, and one
--   beside every such flight point of the flight master's map. Both show what the Ride tab lists, with its filters. Point at one for
--   who is there and the fares; a click opens the place on Ride. Off until the player turns it on (Settings > Booking, K.DB().maps).
--   After Wuber's UI/Map and UI/FlightPins.lua, one pin a place.
-- API: W.Map.OpenFor (the engine looks for drivers while the world map stays open: Net.Discovery), W.Map.Refresh, W.Map.pins, W.Map.tags
-- Uses: Kit.Ride
-- Later: OpenMap's API (optional)
-- Events: Listen DRIVERS, OWN_ROW, SETTINGS; On ADDON_LOADED, GLOBAL_MOUSE_DOWN, GLOBAL_MOUSE_UP, login; fires -
-- What keeps the game's map working in a fight: nothing here hooks it or calls its methods that change it. Frames on it are made without
-- a parent and put there after, and carry no mouse script (the pointer and the clicks are asked for instead). The card is under UIParent.
-- Point at something of the game's own there (a dungeon's icon) and the card hangs on the game's tooltip. Never write in that tooltip:
-- what an addon adds taints it, and the map's tooltips then stop with errors about secret values.
local _, W = ...
W.Module("Kit.Map", { "Kit.Ride" })
local K = W.Kit
local C, L = K.C, W.L
local M = { pins = {}, tags = {} }
W.Map = M

local PIN = 16                    -- a pin, on either map
local ASIDE = { 13, 10 }           -- how far right and up of a town or dungeon: at the corner of the icon that marks it, whose click isn't ours
local NEAR = 18                   -- so near a place, what has a tooltip there is that place (or 1.5% of the map, zoomed in)
local EVERY = 0.5                 -- s: a change among the drivers shows after this at the latest
local ICON = "Interface\\AddOns\\Warmo\\Media\\icon"
local ROWS = 8                    -- drivers a card names

local function enabled() return K.DB().maps == true end
local function on() return enabled() and not K.DB().mapsHidden end -- (the world map: its own button hides them there)

local function get(f, how, ...)
	if type(f) ~= "table" or type(f[how]) ~= "function" then return nil end
	local ok, v = pcall(f[how], f, ...)
	return ok and W.Plain(v) or nil
end
local function num(f, how) return W.Num(get(f, how)) end

local function fareOf(d) return not d.me and W.GuildRideWith(d) and 0 or W.Num(d.price) or 0 end

-- The places somebody summons to: { place, list, open = somebody there has room }
local function offers()
	local out = K.OpenPlaces()
	for _, g in ipairs(out) do
		g.open = false
		for _, d in ipairs(g.list) do if d.state == "open" then g.open = true end end
	end
	return out
end

---------------------------------------------------------------------------
-- The card beside a pin
---------------------------------------------------------------------------

local card
local function hideCard(owner)
	if card and (owner == nil or card.owner == owner) then card.owner = nil card:Hide() end
end
-- extra: one more line; hang: the tooltip to hang under (over it, low on the screen), as if it were a part of that
local function showCard(owner, g, extra, hang)
	if not card then
		card = CreateFrame("Frame", nil, UIParent)
		card:SetFrameStrata("TOOLTIP")
		card:SetClampedToScreen(true)
		card:EnableMouse(false)
		K.Panel(card)
		card.title, card.foot, card.rows = K.NewText(card, 13, C.gold), K.NewText(card, 10, C.muted), {}
		card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -9)
		card.foot:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 10, 9)
	end
	card.title:SetText(W.Lf("Summons to %s", W.PlaceLabel(g.place)))
	local wide, n = W.Num(card.title:GetStringWidth()) or 0, math.min(#g.list, ROWS)
	for i = 1, math.max(n, #card.rows) do
		local r, d = card.rows[i], i <= n and g.list[i] or nil
		if not r then
			r = { K.NewText(card, 11, C.white), K.NewText(card, 11, C.bright, "RIGHT") }
			r[1]:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -14 - 16 * i)
			r[2]:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -14 - 16 * i)
			card.rows[i] = r
		end
		if d then
			local fare = fareOf(d)
			r[1]:SetText((d.me and L["You"] or W.Str(d.service) or K.Short(d.name, "driver")) .. "  " .. K.Hex(C.muted) .. K.WaitWords(d) .. "|r")
			r[2]:SetText(fare == 0 and L["free"] or K.Money(fare))
			wide = math.max(wide, (W.Num(r[1]:GetStringWidth()) or 0) + (W.Num(r[2]:GetStringWidth()) or 0) + 18)
		end
		r[1]:SetShown(d ~= nil)
		r[2]:SetShown(d ~= nil)
	end
	local foot = hang and W.Lf("Book: click %s", "|T" .. ICON .. ":14:14|t") or L["Click to see them in Warmo"]
	if #g.list > n then foot = W.Lf("and %d more", #g.list - n) .. "\n" .. foot end
	if extra then foot = extra .. "\n" .. foot end
	card.foot:SetText(foot)
	wide = math.max(wide, W.Num(card.foot:GetStringWidth()) or 0)
	card:SetSize(math.ceil(wide) + 20, 30 + 16 * n + 16 + (W.Num(card.foot:GetStringHeight()) or 10))
	card:ClearAllPoints()
	if hang then
		local _, y = GetCursorPosition()
		local low = (W.Num(y) or 0) < (num(UIParent, "GetHeight") or 0) * (num(UIParent, "GetEffectiveScale") or 1) * 0.35
		if low then card:SetPoint("BOTTOMLEFT", hang, "TOPLEFT", 0, 1) else card:SetPoint("TOPLEFT", hang, "BOTTOMLEFT", 0, -1) end
	else
		card:SetPoint("BOTTOMLEFT", owner, "TOPRIGHT", 4, 2)
	end
	card.owner, card.hang = owner, hang
	card:Show()
end

---------------------------------------------------------------------------
-- A click: the place on Ride, with the window over the map until that shuts
---------------------------------------------------------------------------

local lifted
local UP = { HIGH = "DIALOG", DIALOG = "FULLSCREEN", FULLSCREEN = "FULLSCREEN_DIALOG", FULLSCREEN_DIALOG = "TOOLTIP" }
local function strata(s)
	if K.win then K.win:SetFrameStrata(s) end
	if W.Drive.button then W.Drive.button:SetFrameStrata(s) end -- (a secure button: never in a fight)
end
local function lower()
	if not lifted then return end
	lifted = nil
	W.AfterCombat(function() if not lifted then strata("HIGH") end end)
end
local function open(place, map)
	if W.InCombat() then return K.Toast(L["Leave combat first"], "warn") end
	hideCard()
	K.ShowPlace(place)
	local over = UP[W.Str(get(map, "GetFrameStrata")) or ""]
	if over then
		lifted = true
		strata(over)
	end
end

---------------------------------------------------------------------------
-- The world map: where a place is on the map shown
---------------------------------------------------------------------------

local function xy(v)
	v = W.Plain(v)
	if type(v) ~= "table" or type(v.GetXY) ~= "function" then return nil end
	local ok, x, y = pcall(v.GetXY, v)
	x, y = ok and W.Num(x), ok and W.Num(y)
	if x and y then return x, y end
end
local function fromWorld(cont, wx, wy, map)
	if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
	local ok, a, b = pcall(function() return C_Map.GetMapPosFromWorldPos(cont, CreateVector2D(wx, wy), map) end)
	if not ok then return nil end
	local x, y = xy(b)
	if not x then x, y = xy(a) end
	return x, y, W.Num(a)
end

-- The spots Core.Places has wrong for a pin: Dire Maul's is amid its three doors, Blackrock Mountain's is its way in.
local SPOT = { ["Dire Maul"] = { 1444, 0.626, 0.284 }, ["Blackrock Mountain"] = { 1428, 0.294, 0.383 } }
-- A town's flight master, in world yards: right on any size of map (the towns' percentages are from an older game's maps).
local function master(p)
	local T = p.kind == "town" and type(W.TAXI) == "table" and W.TAXI.nodes
	if not T then return nil end
	local mine, any = UnitFactionGroup("player") == "Alliance" and "A" or "H", nil
	local name = p.name == "Feathermoon Stronghold" and "Feathermoon" or p.name
	for _, n in pairs(T) do
		if n[1] == name then
			if n[5]:find(mine, 1, true) then return n[2], n[3], n[4] end
			any = n
		end
	end
	if any then return any[2], any[3], any[4] end
end

-- Where a group stands: its place's own spot; for a whole zone, or a place that isn't known, where the first driver is who says so.
local function standing(g)
	local p = W.ExactPlace(g.place)
	if not p or p.kind == "zone" then
		for _, d in ipairs(g.list) do
			local m, x, y = W.Num(d.mapID), W.Num(d.x), W.Num(d.y)
			if m and m > 0 and x and y then return m, x, y end
		end
	end
	if not p then return nil end
	if SPOT[p.name] then return unpack(SPOT[p.name]) end
	local mc, mx, my = master(p)
	if mc then
		local x, y, id = fromWorld(mc, mx, my, p.mapID)
		if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return p.mapID or id, x, y end
	end
	if p.mapID and p.x and p.y then return p.mapID, p.x, p.y end
	if p.at then return p.at[1], p.at[2], p.at[3] end
	local cont, wx, wy = W.PlaceWorld(p) -- (a town of which only the flight master is known)
	if not cont then return nil end
	local x, y, id = fromWorld(cont, wx, wy)
	if x and id then return id, x, y end
end

local contOf = {}
local function spot(shown, mapID, x, y)
	local api = rawget(_G, "OpenMapAPI") -- OpenMap's map of the whole world draws past the edges of the zone
	if type(api) == "table" and api.major == 1 and api.IsStitched and api.WorldFromMap and api.MapFromWorld then
		local ok, on = pcall(api.IsStitched)
		if ok and W.Plain(on) == true then
			local oku, u, v = pcall(api.WorldFromMap, mapID, x, y)
			u, v = oku and W.Num(u), oku and W.Num(v)
			if not (u and v) then return nil end
			local okm, cx, cy = pcall(api.MapFromWorld, shown, u, v)
			return okm and W.Num(cx) or nil, okm and W.Num(cy) or nil
		end
	end
	if mapID ~= shown then
		local cont, wx, wy = W.WorldPos(mapID, x, y)
		if not cont then return nil end
		if contOf[shown] == nil then contOf[shown] = W.WorldPos(shown, 0.5, 0.5) or false end
		if contOf[shown] and contOf[shown] ~= cont then return nil end
		x, y = fromWorld(cont, wx, wy, shown)
	end
	if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end

---------------------------------------------------------------------------
-- The pins
---------------------------------------------------------------------------

local ticker, shownAt, used = nil, nil, 0
local was = {}
local isPin = {}

local function pinAt(i, child)
	local p = M.pins[i]
	if not p then
		p = CreateFrame("Frame")
		p:SetParent(child)
		p:SetSize(PIN, PIN)
		p:EnableMouse(true) -- (so that a click on it isn't one on the map)
		p.icon = p:CreateTexture(nil, "ARTWORK")
		p.icon:SetTexture(ICON)
		p.icon:SetAllPoints(p)
		isPin[p], M.pins[i] = true, p
	end
	return p
end

local function canvas()
	local map = rawget(_G, "WorldMapFrame")
	local sc = type(map) == "table" and map.ScrollContainer
	return map, type(sc) == "table" and type(sc.Child) == "table" and sc.Child or nil
end

-- Pins of near places are pushed apart, each half of the overlap, the way that needs less: every one can be read and clicked.
local function spread(n, size)
	local dx, dy = size + 1, size + 1
	for _ = 1, 16 do
		local moved = false
		for i = 1, n - 1 do
			local a = M.pins[i]
			for j = i + 1, n do
				local b = M.pins[j]
				local x, y = b.px - a.px, b.py - a.py
				local ox, oy = dx - math.abs(x), dy - math.abs(y)
				if ox > 0.5 and oy > 0.5 then
					moved = true
					if ox <= oy then
						local s = (x < 0 and -1 or 1) * ox / 2
						a.px, b.px = a.px - s, b.px + s
					else
						local s = (y < 0 and -1 or 1) * oy / 2
						a.py, b.py = a.py - s, b.py + s
					end
				end
			end
		end
		if not moved then return end
	end
end

-- the pins in their places, the same size on the screen at any zoom
local function place(child, w, h, s)
	for i = 1, used do
		local p = M.pins[i]
		p.px, p.py = p.nx * w * s, p.ny * h * s
		if p.aside then p.px, p.py = p.px + ASIDE[1], p.py - ASIDE[2] end
	end
	spread(used, PIN)
	for i = 1, used do
		local p = M.pins[i]
		p:SetScale(1 / s)
		p:ClearAllPoints()
		p:SetPoint("CENTER", child, "TOPLEFT", p.px, -p.py)
	end
end

local function clear()
	for i = 1, used do M.pins[i]:Hide() hideCard(M.pins[i]) M.pins[i].group = nil end
	used = 0
end

local function under()
	if used == 0 then return nil end
	if type(GetMouseFoci) == "function" then
		local ok, list = pcall(GetMouseFoci)
		local f = ok and type(list) == "table" and list[1]
		return f and isPin[f] and f:IsShown() and f or nil
	end
	for i = 1, used do if get(M.pins[i], "IsMouseOver") == true then return M.pins[i] end end
end

-- where the pointer is, in UIParent's units
local function pointer()
	local ok, x, y = pcall(GetCursorPosition)
	local k = num(UIParent, "GetEffectiveScale") or 1
	x, y = ok and W.Num(x), ok and W.Num(y)
	if x and y then return x / k, y / k end
end
-- the tooltip shown on a map now: Leatrix Maps has one of its own for its dungeons and flight points
local TIPS = { "LeaMapsPOITooltip", "GameTooltip" }
local function gameTip()
	for _, name in ipairs(TIPS) do
		local t = rawget(_G, name)
		if get(t, "IsShown") == true then return t end
	end
end
-- is the pointer on something that is part of this map (not on a window over it)?
local function onMap(map)
	local ok, list = pcall(GetMouseFoci)
	local f, n = ok and type(list) == "table" and list[1] or nil, 0
	while f and n < 40 do
		if f == map then return true end
		f, n = type(f.GetParent) == "function" and f:GetParent() or nil, n + 1
	end
	return false
end
-- the pin of the place where the game shows a tooltip of its own now
local function near()
	local tip = used > 0 and gameTip()
	if not tip then return nil end
	local map, child = canvas()
	if not onMap(map) then return nil end
	local x, y = pointer()
	local l, t, w, h = num(child, "GetLeft"), num(child, "GetTop"), num(child, "GetWidth"), num(child, "GetHeight")
	local k = (num(child, "GetEffectiveScale") or 1) / (num(UIParent, "GetEffectiveScale") or 1)
	if not (x and l and t and w and h) then return nil end
	local best, least = nil, math.max(NEAR, 0.015 * w * k) ^ 2
	for i = 1, used do
		local p = M.pins[i]
		local d = ((l + p.nx * w) * k - x) ^ 2 + ((t - p.ny * h) * k - y) ^ 2
		if d <= least then best, least = p, d end
	end
	return best, tip
end
-- the card for what the pointer is on: a pin of ours, or the game's tooltip beside one
function M.Point()
	local p, hang = under(), nil
	if p then
		hang = gameTip() -- (Leatrix Maps goes by where the pointer is, so its tooltip can be up as well)
		if hang and get(hang, "GetName") ~= TIPS[1] then hang = nil end
	else
		p, hang = near()
	end
	if p then
		if card == nil or card.owner ~= p or card.hang ~= hang then showCard(p, p.group, nil, hang) end
	elseif card and card.owner and isPin[card.owner] then hideCard() end
end

-- The game numbers its pins from 2000 up, whatever the map's own level is, and other addons lay whole pictures of the land in among
-- them (Leatrix Maps: about 2003), so lower than that a pin is faded or gone. The top of the game's pins, and no higher: what covers the
-- whole map (a dungeon's map) is over that. Only read.
local function pinLevel(map)
	local ok, v = pcall(function() return map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_TOPMOST") end)
	return ok and W.Num(v) or 2500
end

-- The button in the world map's top left corner: hides the portals and brings them back. Only there while the setting is on.
-- It has no mouse script either: what the pointer is on, and the clicks, are asked for as with the pins.
local eye, says
local function overEye()
	if not (eye and eye:IsShown()) then return false end
	if type(GetMouseFoci) ~= "function" then return get(eye, "IsMouseOver") == true end
	local ok, list = pcall(GetMouseFoci)
	return ok and type(list) == "table" and list[1] == eye
end
local function eyeWords()
	local over = overEye()
	if over then
		if not says then
			says = CreateFrame("Frame", nil, UIParent)
			says:SetFrameStrata("TOOLTIP")
			says:EnableMouse(false)
			K.Panel(says)
			says.words = K.NewText(says, 11, C.white)
			says.words:SetPoint("CENTER", says, "CENTER", 0, 0)
			says:SetPoint("TOPLEFT", eye, "BOTTOMLEFT", 0, -3)
		end
		says.words:SetText(on() and L["Hide summons"] or L["Show summons"])
		says:SetSize(math.ceil(W.Num(says.words:GetStringWidth()) or 80) + 16, 24)
	end
	if says then says:SetShown(over) end
end
local function placeEye(map)
	if not enabled() then
		if eye then eye:Hide() eyeWords() end
		return
	end
	if not eye then
		local sc = map.ScrollContainer
		eye = CreateFrame("Frame")
		eye:SetParent(sc)
		eye:SetSize(22, 22)
		eye:SetPoint("TOPLEFT", sc, "TOPLEFT", 6, -6)
		eye:EnableMouse(true)
		eye.icon = eye:CreateTexture(nil, "ARTWORK")
		eye.icon:SetTexture(ICON)
		eye.icon:SetAllPoints(eye)
		M.eye = eye
	end
	eye:SetFrameLevel(math.min(9000, pinLevel(map) + 10))
	eye.icon:SetDesaturated(not on())
	eye.icon:SetVertexColor(1, 1, 1, on() and 1 or 0.6)
	eye:Show()
end

function M.Refresh()
	was.at = GetTime()
	was.due = nil
	local map, child = canvas()
	if not (child and ticker and get(map, "IsShown") == true) then return clear() end
	local shown = num(map, "GetMapID")
	was.map = shown
	placeEye(map)
	if not shown or not on() then return clear() end
	local n = 0
	local level = pinLevel(map)
	local api = rawget(_G, "OpenMapAPI")
	if type(api) == "table" and api.major == 1 and api.ArtTopLevel then
		local ok, top = pcall(api.ArtTopLevel)
		level = math.max(level, (ok and W.Num(top) or 0) + 10)
	end
	for _, g in ipairs(offers()) do
		local m, x, y = standing(g)
		if m then x, y = spot(shown, m, x, y) end
		if m and x and y then
			n = n + 1
			local p = pinAt(n, child)
			local known = W.ExactPlace(g.place)
			p.nx, p.ny, p.group, p.aside = x, y, g, known ~= nil and (known.kind == "dungeon" or known.kind == "town")
			p:SetFrameLevel(math.min(9000, level))
			p.icon:SetDesaturated(not g.open)
			p:Show()
		end
	end
	for i = n + 1, used do M.pins[i]:Hide() M.pins[i].group = nil end
	used, was.w = n, nil -- (put in place again)
	M.Layout(child)
	if card and isPin[card.owner or false] then card.hang = 0 end -- (drawn again, or put away)
	M.Point()
end

function M.Layout(child)
	if used == 0 then return end
	local w, h, s = num(child, "GetWidth"), num(child, "GetHeight"), num(child, "GetScale")
	if not (w and h and s and w > 0 and h > 0 and s > 0) then return end
	if w == was.w and h == was.h and s == was.s then return end
	was.w, was.h, was.s = w, h, s
	place(child, w, h, s)
end

local function tick(_, dt)
	if not enabled() and used == 0 and not was.due then return end
	local map, child = canvas()
	if not child then return end
	if num(map, "GetMapID") ~= was.map then return M.Refresh() end
	if was.due and GetTime() - (was.at or 0) >= EVERY then return M.Refresh() end
	M.Layout(child)
	was.mouse = (was.mouse or 0) + (W.Num(dt) or 0)
	if was.mouse < 0.05 then return end
	was.mouse = 0
	eyeWords()
	M.Point()
end

-- For how many seconds the world map has been open with the pins on, or nil
function M.OpenFor()
	local map = canvas()
	if not (ticker and shownAt) or not on() or get(map, "IsShown") ~= true then return nil end
	return math.max(0, GetTime() - shownAt)
end

local pressed
W.On("GLOBAL_MOUSE_DOWN", function(button) pressed = W.Plain(button) == "LeftButton" and (under() or overEye() and eye) or nil end)
W.On("GLOBAL_MOUSE_UP", function(button)
	local p = pressed
	pressed = nil
	if p and p == eye then
		if W.Plain(button) == "LeftButton" and overEye() then
			K.DB().mapsHidden = not K.DB().mapsHidden or nil
			W.Safe("map button", M.Refresh)
			eyeWords()
		end
		return
	end
	if p and W.Plain(button) == "LeftButton" and under() == p and p.group then W.Safe("map pin", open, p.group.place, (canvas())) end
end)

---------------------------------------------------------------------------
-- The flight master's map: the same portal beside every flight point somebody summons to
---------------------------------------------------------------------------

local holder
local function rect(f)
	if get(f, "IsVisible") ~= true then return nil end
	local l, r, t, b = num(f, "GetLeft"), num(f, "GetRight"), num(f, "GetTop"), num(f, "GetBottom")
	local k = (num(f, "GetEffectiveScale") or 1) / (num(UIParent, "GetEffectiveScale") or 1)
	if l and r and t and b and r > l and t > b then return { l * k, r * k, b * k, t * k } end
end
local function meets(a, list)
	for _, b in ipairs(list) do if a[1] < b[2] and b[1] < a[2] and a[3] < b[4] and b[3] < a[4] then return true end end
	return false
end

local function tagAt(i)
	local t = M.tags[i]
	if t then return t end
	t = CreateFrame("Button", nil, holder)
	t:SetSize(PIN, PIN)
	t.icon = t:CreateTexture(nil, "ARTWORK")
	t.icon:SetTexture(ICON)
	t.icon:SetAllPoints(t)
	t:RegisterForClicks("LeftButtonUp")
	t:SetScript("OnEnter", function(self) W.Safe("flight pin", showCard, self, self.group, self.extra) end)
	t:SetScript("OnLeave", function(self) hideCard(self) end)
	t:SetScript("OnClick", function(self) W.Safe("flight pin", open, self.group.place, self.map) end)
	M.tags[i] = t
	return t
end
local function putAway(from)
	for i = from, #M.tags do local t = M.tags[i] t:Hide() hideCard(t) end
	if from == 1 and holder then holder:Hide() end
end

local function placeKey(name)
	local head = name:match("^([^,]+)") or name
	local p = W.FindPlace(head) or W.FindPlace(name)
	return W.NormPlace(p and p.name or head)
end

local function flight(map)
	if not enabled() then return putAway(1) end
	local mr = rect(map)
	local count = type(NumTaxiNodes) == "function" and W.Num(NumTaxiNodes()) or 0
	if not mr or count < 1 then return putAway(1) end
	local by = {}
	for _, g in ipairs(offers()) do by[W.NormPlace(g.place)] = g end
	if next(by) == nil then return putAway(1) end
	local art = rect(map.ScrollContainer) or rect(rawget(_G, "TaxiRouteMap")) or rect(map.InsetBg) or mr
	local full, hits = {}, {}
	for i = 1, math.min(count, 200) do
		local r = rect(rawget(_G, "TaxiButton" .. i))
		if not r and type(TaxiNodePosition) == "function" then
			local ok, x, y = pcall(TaxiNodePosition, i)
			x, y = ok and W.Num(x), ok and W.Num(y)
			if x and y and x > 0 and x <= 1 and y > 0 and y <= 1 then
				local cx, cy = art[1] + x * (art[2] - art[1]), art[4] - y * (art[4] - art[3])
				r = { cx - 9, cx + 9, cy - 9, cy + 9 }
			end
		end
		if r then
			local name = W.Str(TaxiNodeName and TaxiNodeName(i))
			local key = name and placeKey(name)
			if key and by[key] then
				local kind = TaxiNodeGetType and W.Str(TaxiNodeGetType(i)) or ""
				hits[#hits + 1] = { r = r, g = by[key], far = kind == "DISTANT" or kind == "NONE" }
				by[key] = nil -- (a place with two flight points: one portal)
			end
			full[#full + 1] = r
		end
	end
	if #hits == 0 then return putAway(1) end
	if not holder then
		holder = CreateFrame("Frame", "WarmoFlightPins", UIParent)
		holder:SetAllPoints(UIParent)
		holder:EnableMouse(false)
	end
	holder:SetFrameStrata(UP[W.Str(get(map, "GetFrameStrata")) or ""] or "HIGH")
	holder:Show()
	full[#full + 1] = rect(K.win) -- (never over Warmo's own window)
	local n = 0
	for _, e in ipairs(hits) do
		local t = tagAt(n + 1)
		local r, cx, cy = e.r, (e.r[1] + e.r[2]) / 2, (e.r[3] + e.r[4]) / 2
		local at
		for step = 0, 3 do
			local d, half = 1 + step * 8, PIN / 2
			for _, c in ipairs({ { r[2] + d, cy - half }, { r[1] - d - PIN, cy - half }, { cx - half, r[4] + d }, { cx - half, r[3] - d - PIN },
				{ r[2] + d, r[4] }, { r[2] + d, r[3] - PIN }, { r[1] - d - PIN, r[4] }, { r[1] - d - PIN, r[3] - PIN } }) do
				local box = { c[1], c[1] + PIN, c[2], c[2] + PIN }
				if not at and box[1] >= art[1] and box[2] <= art[2] and box[3] >= art[3] and box[4] <= art[4] and not meets(box, full) then at = box end
			end
		end
		if at then
			n = n + 1
			full[#full + 1] = at
			t.icon:SetDesaturated(not e.g.open)
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at[1], at[3])
			local secs = not e.far and W.Num((W.FlightTime(nil, e.g.place))) or nil
			t.group, t.map, t.point = e.g, map, e.r
			t.extra = e.far and L["You can't fly there from here."] or secs and secs > 0 and W.Lf("Flying takes about %d min", math.max(1, math.floor(secs / 60 + 0.5))) or nil
			t:Show()
			if card and card.owner == t then showCard(t, t.group, t.extra, card.hang) end
		end
	end
	putAway(n + 1)
end

-- the pointer on the game's own flight point: the card hangs on its tooltip
function M.PointFlight(map)
	if not holder or not holder:IsShown() then return end
	local x, y, hit = nil, nil, nil
	local tip = gameTip()
	if tip and onMap(map) then x, y = pointer() end
	for _, t in ipairs(M.tags) do
		local r = t.point
		if x and t:IsShown() and x >= r[1] and x <= r[2] and y >= r[3] and y <= r[4] then hit = t end
	end
	if hit then
		if card == nil or card.owner ~= hit or card.hang ~= tip then showCard(hit, hit.group, hit.extra, tip) end
	elseif card and card.hang and card.owner and not isPin[card.owner] then hideCard() end
end

---------------------------------------------------------------------------
-- A frame of ours on each map says when that opens and shuts
---------------------------------------------------------------------------

local onFlight = {}
local function attach()
	local map, child = canvas()
	if child and not ticker then
		ticker = CreateFrame("Frame")
		ticker:SetScript("OnShow", function() shownAt = GetTime() W.Safe("map pins", M.Refresh) end)
		ticker:SetScript("OnHide", function() shownAt = nil clear() if says then says:Hide() end lower() end)
		ticker:SetScript("OnUpdate", function(self, dt) W.Safe("map pins", tick, self, dt) end)
		ticker:SetParent(map)
		if get(map, "IsVisible") == true then shownAt = GetTime() M.Refresh() end
	end
	for _, name in ipairs({ "TaxiFrame", "FlightMapFrame" }) do
		local f = rawget(_G, name)
		if type(f) == "table" and type(f.IsShown) == "function" and not onFlight[f] then
			onFlight[f] = true
			local t = CreateFrame("Frame")
			local left, age, mouse = 0, 0, 0
			t:SetScript("OnShow", function() left, age = 0, 0 end) -- (the game puts its flight points in place a moment later)
			t:SetScript("OnHide", function() putAway(1) lower() end)
			t:SetScript("OnUpdate", function(_, dt)
				dt = W.Num(dt) or 0
				left, age, mouse = left - dt, age + dt, mouse + dt
				if mouse >= 0.05 then mouse = 0 W.Safe("flight pins", M.PointFlight, f) end
				if left > 0 then return end
				left = age < 1 and 0.1 or EVERY
				W.Safe("flight pins", flight, f)
			end)
			t:SetParent(f)
		end
	end
end
W.OnLogin(attach)
W.On("ADDON_LOADED", function(name)
	name = W.Plain(name)
	if name == "Blizzard_WorldMap" or name == "Blizzard_FlightMap" or name == "OpenMap" then W.Safe("map", attach) end
end)

local function soon() was.due = true end
W.Listen("DRIVERS", soon)
W.Listen("OWN_ROW", soon)
W.Listen("SETTINGS", function() soon() was.at = 0 end)
