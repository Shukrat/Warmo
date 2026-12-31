-- summons on the world map and on the flight master's map: where they stand, what they say, what a click does
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K, M, map = r.W, r.W.Kit, r.W.Map, r.env.WorldMapFrame
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
d.W.Kit.Char().learned = true
d.W.Kit.Open("Drive") check(d.W.Kit.SetOnline(true), "the driver is online")
w:openMap(r, 1413) w:advance(1) check(M.OpenFor() == nil, "off until turned on: the engine isn't told") map:Hide()
K.DB().maps = true
check(M.OpenFor() == nil, "map shut: nobody is looked for")
local function pins() local o = {} for _, p in ipairs(M.pins) do if p:IsShown() and p:IsVisible() then o[#o + 1] = p end end return o end
w:openMap(r, 1413) w:advance(1)
check((M.OpenFor() or 0) > 0, "map open: the engine is told")
w:advance(90)
local on = pins()
check(#on == 1 and on[1].group.place == "Ratchet", "only the map open: the driver is found, one pin (" .. #on .. ")")
local p = on[1]
check(math.abs(p.nx - 0.627) < 0.001 and math.abs(p.ny - 0.370) < 0.001, "at Ratchet on the Barrens map (its flight master)")
local row = select(2, next(W.drivers))
map:SetMapID(1414) w:advance(0.3) check(#pins() == 1, "on Kalimdor too: " .. (pins()[1] and ("%.3f %.3f"):format(pins()[1].nx, pins()[1].ny) or "-"))
map:SetMapID(1415) w:advance(0.3) check(#pins() == 0, "not on the Eastern Kingdoms")
-- more of them, made up: two at Ratchet, one next door, one full
local function more(key, dest, price, state)
	local e = {} for k, v in pairs(row) do e[k] = v end
	e.key, e.name, e.dest, e.price, e.state, e.service, e.mapID, e.x, e.y = key, key, dest, price, state or "open", nil, nil, nil, nil
	W.drivers[key] = e
	W.Fire("DRIVERS")
end
map:SetMapID(1414)
more("zed-one", "Ratchet", 12000) more("zed-two", "Crossroads", 30000) w:advance(0.7)
on = pins()
local a, b = on[1], on[2]
check(#on == 2, "two places, two pins")
if a and b then
	check(math.abs(a.px - b.px) >= 16.4 or math.abs(a.py - b.py) >= 16.4, "Ratchet and the Crossroads don't lie on each other")
	if a.group.place ~= "Ratchet" then a, b = b, a end
	check(#a.group.list == 2 and a:GetWidth() == 16, "Ratchet: 2 drivers, one small pin")
end
local s0 = a:GetScale()
map.ScrollContainer.Child:SetScale(2) w:advance(0.2)
check(math.abs(a:GetScale() * 2 - s0) < 0.001, "zoomed in: as large on the screen")
map.ScrollContainer.Child:SetScale(1) w:advance(0.2)
-- the button on the map
local eye = M.eye
check(eye ~= nil and eye:IsVisible(), "a button on the map")
r.mouseOver = eye w:advance(0.2)
r:fire("GLOBAL_MOUSE_DOWN", "LeftButton") r:fire("GLOBAL_MOUSE_UP", "LeftButton") w:advance(0.7)
check(#pins() == 0 and eye:IsVisible() and M.OpenFor() == nil, "a click hides the portals, the button stays")
W.Fire("DRIVERS") w:advance(0.7) check(#pins() == 0, "they stay hidden when the list changes")
map:Hide() w:advance(0.2) w:openMap(r, 1414) w:advance(0.7) check(#pins() == 0, "and when the map is opened again")
r:fire("GLOBAL_MOUSE_DOWN", "LeftButton") r:fire("GLOBAL_MOUSE_UP", "LeftButton") w:advance(0.3)
check(#pins() == 2, "another click brings them back") r.mouseOver = nil w:advance(0.2)
on = pins() a, b = on[1], on[2]
-- the game's own icon at Stratholme: our card under its tooltip, and our pin beside it
map:SetMapID(1423) more("zed-three", "Stratholme", 15000) w:advance(0.7)
local strat = pins()[1]
check(strat ~= nil and strat.group.place == "Stratholme", "a pin for Stratholme")
if strat then
	local env, child = r.env, map.ScrollContainer.Child
	local icon = env.CreateFrame("Frame", nil, child)
	icon:SetSize(24, 24) icon:SetPoint("CENTER", child, "TOPLEFT", strat.nx * child:GetWidth(), -strat.ny * child:GetHeight()) icon:EnableMouse(true)
	local k = child:GetEffectiveScale()
	local cx, cy = (child:GetLeft() + strat.nx * child:GetWidth()) * k, (child:GetTop() - strat.ny * child:GetHeight()) * k
	check(strat.px - strat.nx * child:GetWidth() >= 12.9, "it stands beside the game's icon, not on it")
	env.GetCursorPosition = function() return cx, cy end
	local function shownCard() for _, f in ipairs(r.frames) do if f.rows and f.foot and f:IsShown() then return f end end end
	r.mouseOver = icon w:advance(0.2) check(shownCard() == nil, "no tooltip of the game: no card")
	env.GameTooltip:SetOwner(icon, "ANCHOR_RIGHT") env.GameTooltip:SetText("Stratholme") env.GameTooltip:Show() w:advance(0.2)
	local c = shownCard()
	local _, to = nil, nil if c then _, to = c:GetPoint(1) end
	check(c ~= nil and c.hang and c.title:GetText() == "Summons to Stratholme" and to == env.GameTooltip, "the game's tooltip is up: the card hangs on it")
	check(c ~= nil and c.foot:GetText():find("|T", 1, true) ~= nil, "it shows which icon to click")
	r:fire("GLOBAL_MOUSE_DOWN", "LeftButton") r:fire("GLOBAL_MOUSE_UP", "LeftButton") w:advance(0.2) check(not K.IsShown(), "a click on the dungeon's icon isn't ours")
	check(env.GameTooltip:NumLines() == 1, "nothing is written in the game's tooltip")
	W.Fire("DRIVERS") w:advance(0.7) check(shownCard() == c and c.hang == r.env.GameTooltip, "it stays when the list changes")
	cx = cx + 60 w:advance(0.2) check(shownCard() == nil, "somewhere else on the map: gone") cx = cx - 60
	r.mouseOver = K.win or env.UIParent w:advance(0.2) check(shownCard() == nil, "something else in front of the map: none")
	r.mouseOver = icon w:advance(0.2) check(shownCard() ~= nil, "and back") env.GameTooltip:Hide() w:advance(0.2) check(shownCard() == nil, "the game's tooltip shuts: so does the card")
	-- Leatrix Maps' own tooltip
	local lea = env.CreateFrame("GameTooltip", "LeaMapsPOITooltip", env.UIParent, "GameTooltipTemplate")
	lea:SetOwner(icon, "ANCHOR_RIGHT") lea:SetText("Stratholme (Main Gate)") lea:Show() w:advance(0.2)
	c = shownCard() check(c ~= nil and c.hang == lea and select(2, c:GetPoint(1)) == lea, "Leatrix Maps' tooltip: the card hangs on that") lea:Hide() w:advance(0.2)
	check(strat:GetFrameLevel() >= 2100, "over the pictures other addons lay on the map (level " .. strat:GetFrameLevel() .. ")")
	r.mouseOver = nil icon:Hide()
end
W.drivers["zed-three"] = nil W.Fire("DRIVERS") map:SetMapID(1414) w:advance(0.7) on = pins() a, b = on[1], on[2] if a.group.place ~= "Ratchet" then a, b = b, a end
-- the card and the click
r.mouseOver = a w:advance(0.2)
local card
for _, f in ipairs(r.frames) do if f.rows and f.foot and f.owner == a and f:IsShown() then card = f end end
check(card ~= nil and card.title:GetText() == "Summons to Ratchet" and card.rows[2][2]:GetText() ~= nil, "pointed at: a card with both")
if card then print("      " .. card.title:GetText() .. " | " .. card.rows[1][1]:GetText() .. " " .. card.rows[1][2]:GetText() .. " | " .. card.foot:GetText()) end
local fight = r.env.InCombatLockdown
r.env.InCombatLockdown = function() return true end
local calm = W.InCombat W.InCombat = function() return true end
r:fire("GLOBAL_MOUSE_DOWN", "LeftButton") r:fire("GLOBAL_MOUSE_UP", "LeftButton") w:advance(0.3)
check(not K.IsShown() and #pins() == 2, "in a fight: the pins stay, a click opens nothing")
r.env.InCombatLockdown, W.InCombat = fight, calm
r:fire("GLOBAL_MOUSE_DOWN", "LeftButton") r:fire("GLOBAL_MOUSE_UP", "LeftButton") r.mouseOver = nil w:advance(0.3)
check(K.IsShown() and K.tab == "Ride" and K.ride.place == "Ratchet", "a click opens Ratchet on Ride")
check(card and not card:IsShown() or false, "and puts the card away")
check(K.StrataRank(K.win:GetFrameStrata()) > K.StrataRank(map:GetFrameStrata()), "the window lies over the map")
r.mouseOver = nil map:Hide() w:advance(0.5)
check(K.win:GetFrameStrata() == "HIGH" and W.Drive.button:GetFrameStrata() == "HIGH", "map shut: the window is back where it was")
check(M.OpenFor() == nil and #pins() == 0, "map shut: nothing left")
K.Close()
K.DB().maps = false W.Fire("SETTINGS", "maps") w:openMap(r, 1414) w:advance(0.7)
check(#pins() == 0 and M.OpenFor() == nil and not eye:IsShown(), "switched off: none, and no button") K.DB().maps = true W.Fire("SETTINGS", "maps") w:advance(0.7) check(#pins() == 2, "switched on: back")
K.DB().hideAbove = 2 W.Fire("DRIVERS") w:advance(0.7) check(#pins() == 1, "\"Hide fares above\" counts here too") K.DB().hideAbove = nil
map:Hide()
-- the flight map
local taxi = r.env.TaxiFrame
local at = { { 0.60, 0.50 }, { 0.55, 0.47 }, { 0.5, 0.2 } }
r.env.TaxiNodePosition = function(i) return at[i][1], at[i][2] end
if not taxi:GetLeft() then taxi:SetSize(400, 400) taxi:SetPoint("CENTER") end
if taxi:GetWidth() < 100 then taxi:SetSize(400, 400) end
w:openTaxi(r, { { name = "Ratchet, The Barrens", type = "REACHABLE" }, { name = "Crossroads, The Barrens", type = "DISTANT" }, { name = "Orgrimmar, Durotar", type = "CURRENT" } }, taxi)
w:advance(1)
local tags = {}
for _, t in ipairs(M.tags) do if t:IsVisible() then tags[#tags + 1] = t end end
check(#tags == 2, "flight map: a fare at Ratchet and at the Crossroads (" .. #tags .. ")")
for _, t in ipairs(tags) do print("      " .. t.group.place .. ": " .. #t.group.list .. " | " .. tostring(t.extra)) end
if #tags == 2 then
	local l1, l2 = tags[1]:GetLeft(), tags[2]:GetLeft()
	check(l1 + tags[1]:GetWidth() <= l2 or l2 + tags[2]:GetWidth() <= l1 or math.abs(tags[1]:GetTop() - tags[2]:GetTop()) >= 16, "they don't lie on each other")
	local env, q = r.env, tags[1].point
	local u = env.UIParent:GetEffectiveScale()
	env.GetCursorPosition = function() return (q[1] + q[2]) / 2 * u, (q[3] + q[4]) / 2 * u end
	r.mouseOver = taxi env.GameTooltip:SetOwner(taxi, "ANCHOR_RIGHT") env.GameTooltip:SetText("Ratchet") env.GameTooltip:Show() w:advance(0.2)
	local c for _, f in ipairs(r.frames) do if f.rows and f.foot and f:IsShown() then c = f end end
	check(c ~= nil and c.hang and c.owner == tags[1], "the game's own flight point: the card hangs on its tooltip")
	env.GameTooltip:Hide() w:advance(0.2) check(c and not c:IsShown(), "and goes with it")
	r:click(tags[1]) w:advance(0.3)
	check(K.IsShown() and K.ride.place == tags[1].group.place, "a click opens the place")
end
K.DB().maps = false w:advance(0.7)
local off = 0 for _, t in ipairs(M.tags) do if t:IsVisible() then off = off + 1 end end check(off == 0, "switched off: none on the flight map") K.DB().maps = true w:advance(0.7)
taxi:Hide() w:advance(0.3)
local left = 0 for _, t in ipairs(M.tags) do if t:IsVisible() then left = left + 1 end end
check(left == 0, "flight map shut: none left")
local bad = 0
for _, v in ipairs(w.violations or {}) do if tostring(v):find("map", 1, true) then bad = bad + 1 print("      " .. tostring(v):sub(1, 300)) end end
check(bad == 0, "nothing that taints the game's map (" .. bad .. ")")
-- OpenMap's map of the whole world
local o = S.client(w, "Cal Smith", "MAGE", "Orgrimmar", { openMap = { stitched = true } })
w:advance(10) o.W.Kit.DB().maps = true w:openMap(o, 1413) w:advance(90)
local n = 0 for _, q in ipairs(o.W.Map.pins) do if q:IsVisible() then n = n + 1 end end
check(n == 1, "with OpenMap: one pin (" .. n .. ")")
S.errors(w, "map") S.done()
