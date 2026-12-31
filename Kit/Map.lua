-- Module: Kit.Map
-- Purpose: where people offer summons, on the game's two maps: a portal with the fare on every such place of the world map, and a fare
--   beside every such flight point of the flight master's map. Both show what the Ride tab lists, with its filters. Point at one for
--   who is there; a click opens the place on Ride. After Wuber's UI/Map and UI/FlightPins.lua, one pin a place.
-- API: W.Map.OpenFor (the engine looks for drivers while the world map stays open: Net.Discovery), W.Map.Refresh, W.Map.pins, W.Map.tags
-- Uses: Kit.Ride
-- Later: OpenMap's API (optional)
-- Events: Listen DRIVERS, OWN_ROW, SETTINGS; On ADDON_LOADED, GLOBAL_MOUSE_DOWN, GLOBAL_MOUSE_UP, login; fires -
-- What keeps the game's map working in a fight: nothing here hooks it or calls its methods that change it. Frames on it are made without
-- a parent and put there after, and carry no mouse script (the pointer and the clicks are asked for instead). The card is under UIParent.
local _, W = ...
W.Module("Kit.Map", { "Kit.Ride" })
local K = W.Kit
local C, L = K.C, W.L
local M = { pins = {}, tags = {} }
W.Map = M

local PIN, FOOT = 26, 22          -- a pin, and the room under it: the fare, clear of the glow of the next pin
local EVERY = 0.5                 -- s: a change among the drivers shows after this at the latest
local ICON = "Interface\\AddOns\\Warmo\\Media\\icon"
local GLOW = { 0.72, 0.42, 1, 0.9 }
local ROWS = 8                    -- drivers a card names

local function get(f, how, ...)
	if type(f) ~= "table" or type(f[how]) ~= "function" then return nil end
	local ok, v = pcall(f[how], f, ...)
	return ok and W.Plain(v) or nil
end
local function num(f, how) return W.Num(get(f, how)) end

local function fareOf(d) return not d.me and W.GuildRideWith(d) and 0 or W.Num(d.price) or 0 end

-- The places somebody summons to: { place, list, low = the lowest fare, open = somebody there has room, fav }
local function offers()
	local out = K.OpenPlaces()
	for _, g in ipairs(out) do
		g.low, g.open, g.fav = nil, false, false
		for _, d in ipairs(g.list) do
			if d.state == "open" then g.open = true end
			if not d.me and W.IsFav(d.key) then g.fav = true end
		end
		for _, d in ipairs(g.list) do
			if d.state == "open" or not g.open then
				local p = fareOf(d)
				if not g.low or p < g.low then g.low = p end
			end
		end
	end
	return out
end
local function fareWords(g) return g.low == 0 and L["free"] or K.Money(g.low) end

---------------------------------------------------------------------------
-- The card beside a pin or a fare
---------------------------------------------------------------------------

local card
local function hideCard(owner)
	if card and (owner == nil or card.owner == owner) then card.owner = nil card:Hide() end
end
local function showCard(owner, g, extra)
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
	local foot = L["Click to see them in Warmo"]
	if #g.list > n then foot = W.Lf("and %d more", #g.list - n) .. "\n" .. foot end
	if extra then foot = extra .. "\n" .. foot end
	card.foot:SetText(foot)
	wide = math.max(wide, W.Num(card.foot:GetStringWidth()) or 0)
	card:SetSize(math.ceil(wide) + 20, 30 + 16 * n + 16 + (W.Num(card.foot:GetStringHeight()) or 10))
	card:ClearAllPoints()
	card:SetPoint("BOTTOMLEFT", owner, "TOPRIGHT", 4, 2)
	card.owner = owner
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

local function pic(f, file, size, layer, sub, c)
	local t = f:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(file)
	t:SetSize(size, size)
	t:SetPoint("CENTER", f, "CENTER", 0, 0)
	if c then t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
	return t
end
local function plate(f, fs) -- dark under words that lie on the map
	local t = f:CreateTexture(nil, "ARTWORK", nil, 1)
	t:SetColorTexture(0.043, 0.031, 0.055, 0.8)
	t:SetPoint("TOPLEFT", fs, "TOPLEFT", -4, 2)
	t:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 4, -2)
	return t
end

local function pinAt(i, child)
	local p = M.pins[i]
	if not p then
		p = CreateFrame("Frame")
		p:SetParent(child)
		p:SetSize(PIN, PIN)
		p:EnableMouse(true) -- (so that a click on it isn't one on the map)
		p.glow = pic(p, K.MEDIA .. "glow", PIN * 1.75, "BACKGROUND", 0, GLOW)
		p.icon = pic(p, ICON, PIN, "ARTWORK", 0)
		p.fare = K.NewText(p, 11, C.bright, "CENTER")
		p.fare:SetPoint("TOP", p, "BOTTOM", 0, -1)
		plate(p, p.fare)
		p.disc = pic(p, K.MEDIA .. "dot", 15, "OVERLAY", 1, { 0.043, 0.031, 0.055, 1 })
		p.count = K.NewText(p, 10, C.white, "CENTER")
		p.heart = pic(p, K.MEDIA .. "heart", 11, "OVERLAY", 2, C.gold)
		p.disc:ClearAllPoints() p.disc:SetPoint("CENTER", p, "TOPRIGHT", -2, -3)
		p.count:SetDrawLayer("OVERLAY", 3) p.count:SetPoint("CENTER", p.disc, "CENTER", 0, 0)
		p.heart:ClearAllPoints() p.heart:SetPoint("CENTER", p, "TOPLEFT", 2, -3)
		isPin[p], M.pins[i] = true, p
	end
	return p
end

local function canvas()
	local map = rawget(_G, "WorldMapFrame")
	local sc = type(map) == "table" and map.ScrollContainer
	return map, type(sc) == "table" and type(sc.Child) == "table" and sc.Child or nil, sc
end

-- Pins of near places are pushed apart, each half of the overlap, the way that needs less: every one can be read and clicked.
local function spread(n, size)
	local dx, dy = size + 20, size + FOOT -- (two fares side by side)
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

-- the pins in their places, the same size on the screen at any zoom, smaller on a small map
local function place(child, w, h, s, fit)
	for i = 1, used do
		local p = M.pins[i]
		p.px, p.py = p.nx * w * s / fit, p.ny * h * s / fit
	end
	spread(used, PIN)
	for i = 1, used do
		local p = M.pins[i]
		p:SetScale(fit / s)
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

function M.Refresh()
	was.at = GetTime()
	was.due = nil
	local map, child, sc = canvas()
	if not (child and ticker and get(map, "IsShown") == true) then return clear() end
	local shown = num(map, "GetMapID")
	was.map = shown
	if not shown or W.db.mapPins == false then return clear() end
	local n, over = 0, card and card.owner and isPin[card.owner] and card.owner.group and card.owner.group.place
	local level = (num(child, "GetFrameLevel") or 1) + 500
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
			p.nx, p.ny, p.group = x, y, g
			p:SetFrameLevel(math.min(9000, level + n))
			p.fare:SetText(fareWords(g))
			local ink = g.open and C.bright or C.muted
			p.fare:SetTextColor(ink[1], ink[2], ink[3], 1)
			p.icon:SetDesaturated(not g.open)
			p.glow:SetShown(g.open)
			p.count:SetText(#g.list > 1 and tostring(math.min(99, #g.list)) or "")
			p.disc:SetShown(#g.list > 1)
			p.heart:SetShown(g.fav)
			p:Show()
		end
	end
	for i = n + 1, used do M.pins[i]:Hide() M.pins[i].group = nil end
	used, was.w = n, nil -- (put in place again)
	M.Layout(child, sc)
	hideCard(over and card.owner or false)
	local p = over and under()
	if p then showCard(p, p.group) end
end

function M.Layout(child, sc)
	if used == 0 then return end
	local w, h, s = num(child, "GetWidth"), num(child, "GetHeight"), num(child, "GetScale")
	if not (w and h and s and w > 0 and h > 0 and s > 0) then return end
	local tall = num(sc, "GetHeight") or 600
	local fit = math.max(0.75, math.min(1, tall / 600))
	if w == was.w and h == was.h and s == was.s and fit == was.fit then return end
	was.w, was.h, was.s, was.fit = w, h, s, fit
	place(child, w, h, s, fit)
end

local function tick(_, dt)
	local map, child, sc = canvas()
	if not child then return end
	if num(map, "GetMapID") ~= was.map then return M.Refresh() end
	if was.due and GetTime() - (was.at or 0) >= EVERY then return M.Refresh() end
	M.Layout(child, sc)
	was.mouse = (was.mouse or 0) + (W.Num(dt) or 0)
	if was.mouse < 0.05 then return end
	was.mouse = 0
	local p = under()
	if p then
		if card == nil or card.owner ~= p then showCard(p, p.group) end
	elseif card and card.owner and isPin[card.owner] then hideCard() end
end

-- For how many seconds the world map has been open with the pins on, or nil
function M.OpenFor()
	local map = canvas()
	if not (ticker and shownAt) or W.db.mapPins == false or get(map, "IsShown") ~= true then return nil end
	return math.max(0, GetTime() - shownAt)
end

local pressed
W.On("GLOBAL_MOUSE_DOWN", function(button) pressed = W.Plain(button) == "LeftButton" and under() or nil end)
W.On("GLOBAL_MOUSE_UP", function(button)
	local p = pressed
	pressed = nil
	if p and W.Plain(button) == "LeftButton" and under() == p and p.group then W.Safe("map pin", open, p.group.place, (canvas())) end
end)

---------------------------------------------------------------------------
-- The flight master's map: a fare beside every flight point somebody summons to
---------------------------------------------------------------------------

local holder
local TAG = 20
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
	t:SetHeight(TAG)
	K.Panel(t)
	t.icon = pic(t, ICON, 15, "ARTWORK", 0)
	t.icon:ClearAllPoints() t.icon:SetPoint("LEFT", t, "LEFT", 3, 0)
	t.words = K.NewText(t, 11, C.bright)
	t.words:SetPoint("LEFT", t.icon, "RIGHT", 4, 0)
	t.ring = holder:CreateTexture(nil, "ARTWORK")
	t.ring:SetTexture(K.MEDIA .. "glow")
	t.ring:SetVertexColor(GLOW[1], GLOW[2], GLOW[3], 1)
	t.ring:SetSize(36, 36)
	t:RegisterForClicks("LeftButtonUp")
	t:SetScript("OnEnter", function(self) W.Safe("flight fare", showCard, self, self.group, self.extra) end)
	t:SetScript("OnLeave", function(self) hideCard(self) end)
	t:SetScript("OnClick", function(self) W.Safe("flight fare", open, self.group.place, self.map) end)
	M.tags[i] = t
	return t
end
local function putAway(from)
	for i = from, #M.tags do local t = M.tags[i] t:Hide() t.ring:Hide() hideCard(t) end
	if from == 1 and holder then holder:Hide() end
end

local function placeKey(name)
	local head = name:match("^([^,]+)") or name
	local p = W.FindPlace(head) or W.FindPlace(name)
	return W.NormPlace(p and p.name or head)
end

local function flight(map)
	local mr = rect(map)
	local count = type(NumTaxiNodes) == "function" and W.Num(NumTaxiNodes()) or 0
	if not mr or count < 1 or W.db.flightOffers == false then return putAway(1) end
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
				by[key] = nil -- (a place with two flight points: one fare)
				local cx, cy = (r[1] + r[2]) / 2, (r[3] + r[4]) / 2 -- (its ring is kept free as well)
				r[1], r[2], r[3], r[4] = math.min(r[1], cx - 14), math.max(r[2], cx + 14), math.min(r[3], cy - 14), math.max(r[4], cy + 14)
			end
			full[#full + 1] = r
		end
	end
	if #hits == 0 then return putAway(1) end
	if not holder then
		holder = CreateFrame("Frame", "WarmoFlightFares", UIParent)
		holder:SetAllPoints(UIParent)
		holder:EnableMouse(false)
	end
	holder:SetFrameStrata(UP[W.Str(get(map, "GetFrameStrata")) or ""] or "HIGH")
	holder:Show()
	full[#full + 1] = rect(K.win) -- (never over Warmo's own window)
	local n = 0
	for _, e in ipairs(hits) do
		local t = tagAt(n + 1)
		t.words:SetText(fareWords(e.g) .. (#e.g.list > 1 and K.Hex(C.muted) .. "  x" .. #e.g.list .. "|r" or ""))
		local w = math.ceil(W.Num(t.words:GetStringWidth()) or 30) + 29
		local r, cx, cy = e.r, (e.r[1] + e.r[2]) / 2, (e.r[3] + e.r[4]) / 2
		local at
		for step = 0, 3 do
			local d = 2 + step * 10
			for _, c in ipairs({ { r[2] + d, cy - TAG / 2 }, { r[1] - d - w, cy - TAG / 2 }, { cx - w / 2, r[4] + d }, { cx - w / 2, r[3] - d - TAG },
				{ r[2] + d, r[4] }, { r[2] + d, r[3] - TAG }, { r[1] - d - w, r[4] }, { r[1] - d - w, r[3] - TAG } }) do
				local box = { c[1], c[1] + w, c[2], c[2] + TAG }
				if not at and box[1] >= art[1] and box[2] <= art[2] and box[3] >= art[3] and box[4] <= art[4] and not meets(box, full) then at = box end
			end
		end
		if at then
			n = n + 1
			full[#full + 1] = at
			t:SetWidth(w)
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", at[1], at[3])
			t.ring:ClearAllPoints()
			t.ring:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
			local secs = not e.far and W.Num((W.FlightTime(nil, e.g.place))) or nil
			t.group, t.map = e.g, map
			t.extra = e.far and L["You can't fly there from here."] or secs and secs > 0 and W.Lf("Flying takes about %d min", math.max(1, math.floor(secs / 60 + 0.5))) or nil
			t:Show()
			t.ring:SetShown(not meets({ cx - 14, cx + 14, cy - 14, cy + 14 }, { rect(K.win) }))
			if card and card.owner == t then showCard(t, t.group, t.extra) end
		end
	end
	putAway(n + 1)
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
		ticker:SetScript("OnHide", function() shownAt = nil clear() lower() end)
		ticker:SetScript("OnUpdate", function(self, dt) W.Safe("map pins", tick, self, dt) end)
		ticker:SetParent(map)
		if get(map, "IsVisible") == true then shownAt = GetTime() M.Refresh() end
	end
	for _, name in ipairs({ "TaxiFrame", "FlightMapFrame" }) do
		local f = rawget(_G, name)
		if type(f) == "table" and type(f.IsShown) == "function" and not onFlight[f] then
			onFlight[f] = true
			local t = CreateFrame("Frame")
			local left, age = 0, 0
			t:SetScript("OnShow", function() left, age = 0, 0 end) -- (the game puts its flight points in place a moment later)
			t:SetScript("OnHide", function() putAway(1) lower() end)
			t:SetScript("OnUpdate", function(_, dt)
				dt = W.Num(dt) or 0
				left, age = left - dt, age + dt
				if left > 0 then return end
				left = age < 1 and 0.1 or EVERY
				W.Safe("flight fares", flight, f)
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
