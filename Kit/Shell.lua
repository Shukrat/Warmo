-- Module: Kit.Shell
-- Purpose: Warmo's window, hung on the orb: four tabs, the shrunk view with the riders round it, the small cards beside it, the minimap
--   button and /warmo. Also W.UI and W.Driver: the few things the engine asks of whatever window there is.
-- API: K.Open, K.Shrink, K.Toggle, K.Card, K.Drop, K.Toast, K.Page, K.Draw, K.GoOnline, K.OrbWanted, K.OrbSize, K.OrbRoom, K.OrbPlan, K.TurnOn, K.MinimapMenu
-- Uses: Kit.Look
-- Later: Kit.Ride, Kit.Drive, Kit.Crew, Kit.Gold, Kit.Settings (each adds its page), Drive.*, Net.*
-- Events: login, Listen DRIVE, DRIVE_CREW, DRIVE_CUT, DRIVE_STATIONS, DRIVERS, RIDE, SETTINGS, CLICKERS, BOUNTY, WATCH_HIT, FAV_ONLINE,
--   DRIVE_ALERT, DRIVE_BLOCKED, DRIVE_OFFER, DRIVE_REQUEST, DRIVE_PAID, On GLOBAL_MOUSE_DOWN, TRADE_SHOW, TRADE_CLOSED; fires -
local _, W = ...
W.Module("Kit.Shell", { "Kit.Look" })
local K = W.Kit
local C, L = K.C, W.L

local WIDE, TALL, HEAD, IN = 424, 540, 32, 14 -- the window; how far the orb's middle is below its top edge
K.WIDE, K.TALL, K.HEAD, K.IN = WIDE, TALL, HEAD, IN
-- The bottom row of every page: the gear at its left end, and the page's own buttons beside it. The same spot on all of them
K.ROW, K.ROWH = TALL - HEAD - 40, 28                 -- its top on the page, how high it is
K.ROWX, K.ROWW = 14 + 28 + 6, WIDE - 14 - 48         -- the buttons: from where, and how wide together
K.ROWHALF = (K.ROWW - 6) / 2                         -- one of two
K.ROWUP = TALL - HEAD - K.ROW + 6                    -- a list that runs down to the row ends this far above the bottom
local TABS = { "Ride", "Drive", "Crew", "Gold" }

local win, small, header, foot
K.tab = "Ride"
K.view = "off" -- "open", "small" or "off" (what the player chose: a ride or driving shows the orb whatever it says)
K.pages = {}

local function DR() return W.Drive end
local function driving()
	local d = DR()
	if not (d and d.on and d.Active()) then return false end
	if d.IsOpen() or next(d.customers or {}) ~= nil then return true end
	return d.OnlyClicks() and W.InGroupWith(d.CaptainKey()) == true
end
K.Driving = driving
local function riding() return W.RideActive() == true or K.rideEnd ~= nil or K.nobody ~= nil end
K.Riding = riding

-- The orb put away while driving or riding (the X under it): what it said then. The driving and the ride go on. It is back with the next thing to
-- click (K.OrbPainted), with the window, or with the next ride
local away
function K.View()
	if K.view == "open" then return "open" end
	local busy = driving() or riding()
	if not busy then away = nil end
	if K.view == "small" or busy and not away then return "small" end
	return "off"
end
function K.Hide()
	away = K.words and K.words.title or ""
	K.Close()
end

---------------------------------------------------------------------------
-- What the orb asks
---------------------------------------------------------------------------

function K.OrbWanted() return K.View() ~= "off" end
function K.OrbSize()
	local db = K.DB()
	-- shrunk: as large as it last was in the window, so shrinking doesn't change it (the setting is a share of that)
	if K.View() ~= "open" then return math.floor((W.Num(db.orbWas) or 84) * math.max(50, math.min(150, db.orbSize or 100)) / 100 + 0.5) end
	db.orbWas = (K.tab == "Drive" or K.tab == "Ride" and riding()) and 140 or 84
	return db.orbWas
end
-- how much room what hangs on it takes: left, right, up, down of its middle
function K.OrbRoom(size)
	if K.View() == "open" then return WIDE / 2, WIDE / 2, math.max(size / 2, IN), TALL - IN end
	local n = driving() and next(DR().customers or {}) ~= nil
	return math.max(size / 2, 75), n and size / 2 + 110 or 75, size / 2, size / 2 + 62
end

-- a rider's step, the practice ride, or nothing special; nil: the driver's own plan (Drive.Plan)
function K.OrbPlan()
	if K.LearnPlan then
		local p = K.LearnPlan()
		if p then return p end
	end
	if riding() and K.RidePlan then return K.RidePlan() end
	if driving() or K.view == "open" and K.tab == "Drive" and DR().Active() then return nil end
	if K.view == "open" then return { marks = {}, color = "idle", look = "wait", title = "Warmo", sub = "" } end
	return { marks = {}, color = "idle", look = "wait", title = "Warmo", sub = L["Click to open"], run = function() K.Open() end, step = "open" }
end

local calling
function K.OrbPainted(w)
	-- somebody else's portal is up and I click: called once, wherever the window is
	local portal = w.look == "portal" and not riding() and not K.LearnPlan()
	if portal and not calling then
		if K.On("callClick") then
			W.Sound("alert")
			if K.view ~= "open" then K.Card({ key = "portal", title = w.title, text = w.sub, time = 40 }) end
		end
	elseif calling and not portal then K.Drop("portal") end
	calling = portal
	K.words = w
	if away then
		if w.look ~= "click" and w.look ~= "portal" then away = "" elseif w.title ~= away then away = nil end
	end
	K.Soon()
end

function K.OPEN_WHY(why)
	return ({ summoner = L["You need a Warlock"], class = L["Only warlocks can summon"], rr = L["Your old summoning addon is still on"],
		provider = L["Another addon drives for you right now"], lead = L["You need lead or assist in your raid"],
		member = L["Your driver starts and stops the raid summons."] })[why]
end

-- Going online, or not and why, with the button that helps
function K.SetOnline(on)
	local d = DR()
	if not on then
		local ok, sum = pcall(d.ShiftSummary)
		d.SetOpen(false)
		local rides = ok and type(sum) == "table" and (sum.rides or 0) + (sum.crewRides or 0) or 0
		if rides > 0 then
			local gold, open = (sum.copper or 0) + (sum.crewCopper or 0), W.Num(sum.open) or 0
			K.Card({ key = "shift", title = L["That's it for now"], text = W.Plural(rides, "%d ride", "%d rides") .. ", " .. K.Money(gold)
				.. (open >= 600 and ", " .. W.Lf("%s an hour", K.Money(math.floor(gold / open * 36) * 100)) or "") .. (d.UnfinishedCount() > 0 and "\n" .. L["Riders who are already in your group still get their summon."] or ""),
				time = 20, buttons = { { L["Gold"], function() K.Open("Gold") end } } })
		end
		return true
	end
	away = nil
	local ok, why, btns = d.SetOpen(true)
	if ok ~= false then
		W.Sound("open")
		return true
	end
	if why == "crew" then
		local b, list = btns and btns[1], {}
		if b then list[1] = { b.label, b.run } end
		if not (b and b.label == L["Crew"]) then list[#list + 1] = { L["Crew"], function() K.Open("Crew") end } end
		K.Card({ key = "open", text = d.CrewLine(), kind = "warn", buttons = list, time = 12 })
	else
		K.Toast(K.OPEN_WHY(why) or tostring(why), "warn")
	end
	return false
end

function K.TurnOn(what)
	if what == "resume" then return DR().SetPaused(false) end
	if what == "open" then return K.SetOnline(true) end
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

function K.Page(name, build)
	K.pages[name] = { build = build }
end

local function drawHeader()
	local c = header.c
	c:Begin()
	c:Rect(1, HEAD - 1, WIDE - 2, 1, C.faint, 2)
	local x = 6
	for i, name in ipairs(TABS) do
		if i == 3 then x = WIDE - 46 - 2 * 44 end
		local on = K.tab == name
		c:Button(x, 1, 44, HEAD - 2, L[name], function() K.Open(name) end, { key = "tab" .. name, bare = true, ink = on and C.gold or C.grey, size = 13 })
		if on then c:Rect(x + 4, HEAD - 3, 36, 2, C.bright, 3) end
		x = x + 44
	end
	c:Button(WIDE - 46, 4, 22, 24, nil, function() K.Shrink() end, { icon = "shrink", bare = true, ink = C.slot, iconSize = 16, tip = L["Shrink to the orb"] })
	-- (a ride or driving keeps the orb, whatever is closed: K.View)
	c:Button(WIDE - 24, 4, 22, 24, nil, function() K.Close() end, { icon = "x", bare = true, ink = C.slot, iconSize = 14, key = "close", tip = L["Close"],
		tipText = (driving() or riding()) and L["The orb stays while you're driving or riding."] or nil })
	c:End()
end

-- the gear: in the bar above it would push the tabs under the big orb
local function drawFoot()
	local c = foot.c
	c:Begin()
	c:Button(0, 0, K.ROWH, K.ROWH, nil, function() if K.SettingsShown() then K.HideSettings() else K.OpenSettings() end end,
		{ icon = "gear", ink = C.slot, iconSize = 15, key = "gear", tip = L["Settings"] })
	c:End()
end

local function build()
	if win then return win end
	win = CreateFrame("Frame", "WuberFrame", UIParent)
	win:SetSize(WIDE, TALL)
	win:SetFrameStrata("HIGH")
	win:SetFrameLevel(20)
	win:EnableMouse(true)
	K.Panel(win)
	win:Hide()
	win:SetScript("OnHide", function()
		if K.view == "open" and not K.hiding then K.view = "off" end -- (Esc, or another addon's hand)
		W.After(0, function() DR().Button.Refresh() K.Soon() end)
	end)
	if type(UISpecialFrames) == "table" then UISpecialFrames[#UISpecialFrames + 1] = "WuberFrame" end
	header = CreateFrame("Frame", nil, win)
	header:SetPoint("TOPLEFT")
	header:SetPoint("TOPRIGHT")
	header:SetHeight(HEAD)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function() DR().Button.StartDrag() end)
	header:SetScript("OnDragStop", function() DR().Button.StopDrag() end)
	header.c = K.Canvas(header)
	header.c.name = "header"
	foot = CreateFrame("Frame", nil, win)
	foot:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -(HEAD + K.ROW))
	foot:SetSize(K.ROWH, K.ROWH)
	foot.c = K.Canvas(foot)
	foot.c.name = "foot"
	K.win, K.header = win, header
	return win
end

local function hang(f, point, dy)
	f:ClearAllPoints()
	local b = DR().button
	if b then f:SetPoint(point, b, "CENTER", 0, dy) else f:SetPoint("TOP", UIParent, "TOP", 0, -90) end
end

local function page(name)
	local p = K.pages[name]
	if not p then return nil end
	if not p.frame then
		p.frame = CreateFrame("Frame", nil, win)
		p.frame:SetPoint("TOPLEFT", win, "TOPLEFT", 0, -HEAD)
		p.frame:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 0, 0)
		p.c = K.Canvas(p.frame)
		p.c.name = name
		p.draw = p.build(p.frame, p.c)
	end
	return p
end

function K.Open(tab)
	build()
	if tab == "Settings" then return K.OpenSettings() end
	if tab and K.pages[tab] then K.tab = tab elseif not tab and K.view ~= "open" then K.tab = driving() and "Drive" or "Ride" end
	K.view, away = "open", nil
	DR().Button.Refresh()
	win:SetScale(DR().Scale())
	hang(win, "TOP", IN)
	win:Show()
	K.Draw()
end
function K.Shrink()
	K.view, away = "small", nil
	K.hiding = true
	if win then win:Hide() end
	K.hiding = nil
	DR().Button.Refresh()
	K.Draw()
end
function K.Close()
	K.view = "off"
	if win then win:Hide() end
	DR().Button.Refresh()
	K.Draw()
end
-- The rider has landed: nothing of Warmo is left on the screen, but the orb while there is something to pay (K.View). Not while driving: that
-- window is for the next rider. page: only if that page is up
function K.PutAway(page)
	if K.view == "off" or driving() and (K.view == "small" or K.tab ~= "Ride") or page and K.view == "open" and K.tab ~= page then return end
	K.Close()
end
function K.Toggle(on)
	if on == true or on == nil and K.view ~= "open" then K.Open() elseif on ~= true then K.Close() end
end
function K.IsShown() return win ~= nil and win:IsShown() == true end

---------------------------------------------------------------------------
-- Shrunk: the orb alone, what it says under it, the riders round it
---------------------------------------------------------------------------

local function drawSmall()
	local up = K.View() == "small" and DR().button ~= nil and DR().button:IsShown()
	if not small then
		if not up then return end
		small = CreateFrame("Frame", nil, UIParent)
		small:SetSize(320, 280)
		small:SetFrameStrata("HIGH")
		small.c = K.Canvas(small)
		small.c.name = "small"
	end
	small:SetShown(up and true or false)
	if not up then return end
	local size = K.OrbSize()
	small:SetScale(DR().Scale())
	small:ClearAllPoints()
	small:SetPoint("TOPLEFT", DR().button, "CENTER", -100, 100)
	local c, w = small.c, K.words or {}
	c:Begin()
	local y = 100 + size / 2 + 5
	c:Text(0, y, 200, w.title or "", 15, C.gold, "CENTER")
	-- open and riders can't see you: said here too, in place of the small words
	local r = driving() and w.look ~= "click" and K.Reach and K.Reach()
	local wrong = r and r.level == "bad"
	-- the shards are on the orb already, and there is no room for them here
	local sub, tail = w.sub or "", w.shards and " · " .. W.Lf("%s shards", w.shards) or nil
	if tail and #sub > #tail and sub:sub(-#tail) == tail then sub = sub:sub(1, -#tail - 1) end
	c:Text(-40, y + 18, 280, wrong and r.line or sub, 11, wrong and C.bad or C.body, "CENTER")
	local pause, busy = driving() and DR().Role() == "driver" and DR().IsOpen(), driving() or riding()
	local x = pause and 60 or 74
	c:Button(x, y + 36, 24, 22, nil, function() K.Open() end, { icon = "open", iconSize = 12, tip = L["Open the window"] })
	if pause then
		local p = DR().IsPaused()
		c:Button(x + 28, y + 36, 24, 22, nil, function() DR().SetPaused(not p) end, { key = p and "go" or "pause", icon = p and "play" or "pause", iconSize = 12, tip = p and L["Go on"] or L["Pause"] })
	end
	c:Button(x + (pause and 56 or 28), y + 36, 24, 22, nil, K.Hide, { key = "away", icon = "x", iconSize = 12, tip = L["Put away"],
		tipText = busy and (driving() and L["You keep driving. The orb comes back when there's something to click."] or L["Your ride goes on. The orb comes back when there's something to click."]) or nil })
	if driving() and K.Riders then
		local list, f = K.Riders(), size / 112
		local at = { { 63, -47 }, { 81, 0 }, { 63, 47 } }
		for i = 1, math.min(3, #list) do
			local r, p = list[i], at[#list == 1 and 2 or i]
			local x, yy = 100 + p[1] * f - 16, 100 + p[2] * f - 16
			c:Slot(x, yy, 32, K.Letter(r.name), r.color)
			c:Text(x + 37, yy + 2, 100, r.name, 12, r.color)
			local more = i == 3 and #list > 3 and "  +" .. (#list - 3) or ""
			c:Text(x + 37, yy + 17, 100, r.stage .. more, 10, C.body)
		end
	end
	c:End()
end

function K.Draw()
	K.dirty = false
	K.drawnAt = GetTime()
	if win and win:IsShown() then
		W.Safe("header", drawHeader)
		W.Safe("foot", drawFoot)
		local cur = page(K.tab)
		for _, p in pairs(K.pages) do if p.frame then p.frame:SetShown(p == cur) end end
		if cur then W.Safe("page " .. K.tab, cur.draw) end
	end
	W.Safe("orb stand-in", DR().Button.StandIn)
	W.Safe("small", drawSmall)
	if K.DrawSettings then W.Safe("settings", K.DrawSettings) end
	W.Safe("cards", K.PlaceCards)
end

local clock = CreateFrame("Frame")
local waited = 0
clock:SetScript("OnUpdate", function(_, dt)
	waited = waited + dt
	if waited < 0.08 or not K.ready then return end
	waited = 0
	local t = GetTime()
	if (K.dirty or t - (K.drawnAt or 0) >= 1) and not K.Held() and K.View() ~= "off" or K.dirty and K.SettingsShown and K.SettingsShown() and not K.Held() then K.Draw() end
end)

---------------------------------------------------------------------------
-- Cards: a few words beside the orb, some with a button. They go by themselves, or wait for their answer.
---------------------------------------------------------------------------

local CW = 262
local cards, spare = {}, {}
local INK = { warn = C.warn, trouble = C.bad, paid = C.bright, gold = C.bright }

local function newCard()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetFrameStrata("DIALOG")
	f:EnableMouse(true)
	K.Panel(f)
	f.c = K.Canvas(f)
	f.c.name = "card"
	return f
end

-- o: { key, title, text, kind, buttons = { { words, fn, lit }, ... }, time (nil: until it is dropped), fn (a click on the words) }
function K.Card(o)
	if o.key then K.Drop(o.key) end
	for _, c in ipairs(cards) do if not o.key and c.o.text == o.text then return c end end
	while #cards >= 4 do K.Drop(nil, cards[1]) end
	local f = table.remove(spare) or newCard()
	f.o, f.till = o, o.time and GetTime() + o.time or nil
	f.message = o.text
	cards[#cards + 1] = f
	local c, y = f.c, 11
	c:Begin()
	if o.title then
		local _, h = c:Text(12, y, CW - 40, o.title, 14, C.gold, "LEFT", true)
		y = y + h + 4
	end
	if o.text and o.text ~= "" then
		local _, h = c:Text(12, y, CW - (o.title and 24 or 40), o.text, 12, INK[o.kind] or C.body, "LEFT", true)
		y = y + h + 8
	end
	if o.fn then c:Hit(1, 1, CW - 2, y, function() K.Drop(nil, f) o.fn() end, { key = "card" }) end
	if o.buttons and #o.buttons > 0 then
		local w = (CW - 24 - 6 * (#o.buttons - 1)) / #o.buttons
		for i, b in ipairs(o.buttons) do
			c:Button(12 + (i - 1) * (w + 6), y, w, 26, b[1], function() K.Drop(nil, f) if b[2] then b[2]() end end, { on = b[3] })
		end
		y = y + 34
	end
	c:Button(CW - 23, 4, 20, 20, nil, function() K.Drop(nil, f) if o.shut then o.shut() end end, { icon = "x", iconSize = 11, bare = true, ink = C.muted, key = "shut" })
	c:End()
	f:SetSize(CW, y + 4)
	f:Show()
	K.PlaceCards()
	if o.time then W.After(o.time + 0.05, function() if f.o == o then K.Drop(nil, f) end end) end
	return f
end

function K.Drop(key, card)
	for i = #cards, 1, -1 do
		local f = cards[i]
		if f == card or key and f.o.key == key then
			table.remove(cards, i)
			f:Hide()
			f.o = {}
			spare[#spare + 1] = f
		end
	end
	K.PlaceCards()
end
function K.HasCard(key)
	for _, f in ipairs(cards) do if f.o.key == key then return true end end
	return false
end

function K.PlaceCards()
	if #cards == 0 then return end
	local b, s = DR().button, DR().Scale()
	local tall = 0
	for _, f in ipairs(cards) do tall = tall + f:GetHeight() + 6 end
	local from, to, dy, up = UIParent, "TOP", -150, false
	if b and b:IsShown() then
		local k = (W.Num(b:GetEffectiveScale()) or 1) / (W.Num(UIParent:GetEffectiveScale()) or 1)
		local room = (W.Num(UIParent:GetHeight()) or 768) / k * k - (W.Num(b:GetTop()) or 0) * k
		if room > tall * s + 10 then from, to, dy, up = b, "TOP", 8, true
		elseif K.view == "open" and win:IsShown() then from, to, dy = win, "TOP", -(K.OrbSize() / 2 + IN + 26)
		else from, to, dy = b, "BOTTOM", -72 end
	end
	for i, f in ipairs(cards) do
		f:SetScale(s)
		f:ClearAllPoints()
		if up then f:SetPoint("BOTTOM", from, to, 0, dy) else f:SetPoint("TOP", from, to, 0, dy) end
		f:SetFrameLevel(100 + i * 10)
		dy = dy + (up and 1 or -1) * (f:GetHeight() + 6)
	end
end

function K.Toast(text, kind, fn, _, button)
	text = W.Str(text)
	if not text or text == "" then return nil end
	return K.Card({ text = text, kind = kind, fn = fn, time = kind == "warn" and 7 or 6, buttons = type(button) == "table" and button.label and { { button.label, button.fn } } or nil })
end

---------------------------------------------------------------------------
-- What the engine asks of a window
---------------------------------------------------------------------------

local SUB = { crew = "Crew", earnings = "Gold", customers = "Gold", messages = "Settings", settings = "Settings" }
W.UI = {
	state = { screens = {} }, settings = {},
	Toast = function(...) return K.Toast(...) end,
	Toggle = function(on) K.Toggle(on) end,
	IsShown = function() return K.IsShown() end,
	ToastShowing = function() return #cards > 0 end,
	Refresh = function() K.Soon() end,
	Show = function(what, key)
		if what == "confirm" and key and K.ShowDriver then return K.ShowDriver(key) end
		K.Open(what == "drive" and "Drive" or "Ride")
	end,
	ShowDrive = function(sub) K.Open(SUB[sub or ""] or "Drive") end,
	WhenMayOpen = function(_, fn) W.AfterCombat(fn) end,
	-- which places the rider is looking at: the network asks for their drivers first
	RiderPlaces = function() return K.RiderPlaces and K.RiderPlaces() or {} end,
}
W.Driver = { SetOnline = function(on) return K.SetOnline(on) end, Toggle = function() K.Open("Drive") end, OPEN_WHY = setmetatable({}, { __index = function(_, w) return K.OPEN_WHY(w) end }) }

local RANKED = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
function K.StrataRank(s) return RANKED[s or ""] or 0 end

---------------------------------------------------------------------------
-- News
---------------------------------------------------------------------------

local function sound(name) if K.On("sounds") then W.Sound(name) end end

for _, e in ipairs({ "DRIVE", "DRIVE_CREW", "DRIVE_CUT", "DRIVE_STATIONS", "DRIVERS", "RIDE", "SETTINGS", "CLICKERS", "BOUNTY", "DRIVE_STATE", "DRIVE_REMOVED", "FLIGHTS", "WUBER_HOUR_CHANGED", "RATING" }) do
	W.Listen(e, function() K.Soon() end)
end

W.Listen("DRIVE_ALERT", function(text, kind)
	K.Toast(text, kind == "warn" and "warn" or kind)
	sound("alert")
end)

W.Listen("DRIVE_BLOCKED", function(name, reason, auto)
	name = W.Str(name)
	if not name then return end
	K.Card({ key = "blocked", text = auto and W.Lf("%s left without paying: blocked.", K.Short(name)) or W.Lf("%s is blocked (%s).", K.Short(name), W.Str(reason) or L["by hand"]),
		time = 10, buttons = { { L["Undo"], function() DR().Unblacklist(name) end } } })
end)

local function offered()
	for k, p in pairs(DR().pendingOffers or {}) do return k, p end
end
local function showOffer()
	local k, p = offered()
	if not k then return K.Drop("offer") end
	if K.HasCard("offer") then return end
	local who = K.Short(p.name, "driver")
	sound("invite")
	K.Card({ key = "offer", title = p.service == "raid" and W.Lf("Summon for %s's raid?", who) or W.Lf("Join %s's crew?", who),
		text = W.Lf("%s's group invites are accepted for you, and Warmo calls you when there is a portal to click. You can leave any time.", who),
		buttons = { { L["Join"], function() DR().AnswerOffer(p.name, true) K.Open("Crew") end, true }, { L["No thanks"], function() DR().AnswerOffer(p.name, false) end } },
		shut = function() DR().AnswerOffer(p.name, false) end })
end
W.Listen("DRIVE_OFFER", function() W.AfterCombat(showOffer) end)
W.Listen("DRIVE_CREW", function() if K.HasCard("offer") and not offered() then K.Drop("offer") end end)

W.Listen("DRIVE_REQUEST", function(c)
	if type(c) ~= "table" or not K.On("waiting") then return end
	sound("request")
	if K.view ~= "open" then K.Card({ key = "req" .. tostring(c.key), text = W.Lf("%s wants a summon", K.Short(c.name)) .. (c.price and "  " .. K.Hex(C.bright) .. K.Money(c.price) .. "|r" or ""), time = 5 }) end
end)

W.Listen("DRIVE_PAID", function(name, copper, _, _, mine, how)
	copper = W.Num(copper) or 0
	if not mine or how ~= "t" or copper <= 0 then return end
	sound("coin")
	K.Card({ key = "paid", text = W.Lf("+%s from %s", K.Money(copper), K.Short(name)), kind = "paid", time = 5 })
	DR().FareTold()
end)

local function cameOn(d, count, key)
	if type(d) ~= "table" or not W.RideActive then return end
	if W.RideActive() or DR().Selling() then return end
	sound("found")
	local who, n = K.Short(d.name, "driver"), W.Num(count) or 1
	local text = W.Lf("%s summons to %s for %s", who, W.PlaceLabel(d.dest), K.Money(d.price)) .. (n > 1 and "\n" .. W.Lf("and %d more", n - 1) or "")
	K.Card({ key = key, text = text, time = 15, buttons = { { L["Look"], function() K.ShowDriver(d.key) end, true }, { L["Not now"] } } })
end
W.Listen("FAV_ONLINE", function(d, n) if K.On("favOnline") then cameOn(d, n, "fav") end end)
W.Listen("WATCH_HIT", function(d, n)
	local most = tonumber(K.DB().watchMost)
	if most and type(d) == "table" and (W.Num(d.price) or 0) > most * 10000 then return end
	cameOn(d, n, "watch")
end)
W.Listen("BOUNTY", function(kind, b, why, who, place)
	if kind == "mine" and not b and why == "served" and W.Str(place) then
		K.Toast(W.Lf("%s now summons to %s.", W.Str(who) and K.Short(who, "driver") or L["A driver"], W.PlaceLabel(place)), "info", function() K.Open("Ride") end)
	end
end)

---------------------------------------------------------------------------
-- The game's own Trade button lights up when the right gold (and the gift) is in
---------------------------------------------------------------------------

local band
local function lightTrade()
	local t, tb = DR().trade, rawget(_G, "TradeFrameTradeButton")
	local tf = rawget(_G, "TradeFrame")
	if not (tf and tb) then return end
	local c = t and t.key and DR().customers[t.key]
	local pay = K.RideDue and K.RideDue()
	local on = (c ~= nil or pay ~= nil) and tf:IsShown()
	if not band then
		if not on then return end
		band = CreateFrame("Frame", nil, tf)
		band:SetFrameStrata("DIALOG")
		band:SetPoint("TOP", tf, "BOTTOM", 0, -6)
		K.Panel(band)
		band.fs = K.NewText(band, 13, C.good, "CENTER")
		band.fs:SetPoint("CENTER")
		band.glow = CreateFrame("Frame", nil, tf)
		band.glow:SetPoint("TOPLEFT", tb, "TOPLEFT", -3, 3)
		band.glow:SetPoint("BOTTOMRIGHT", tb, "BOTTOMRIGHT", 3, -3)
		band.glow:SetFrameLevel((W.Num(tb:GetFrameLevel()) or 1) + 3)
		band.glow:EnableMouse(false)
		local e = K.Edge(band.glow)
		e:Paint(C.gold)
		local a = band.glow:CreateTexture(nil, "OVERLAY")
		a:SetAllPoints()
		a:SetColorTexture(1, 0.82, 0.35, 0.28)
		a:SetBlendMode("ADD")
	end
	band:SetShown(on)
	if not on then band.glow:Hide() return end
	-- a rider paying: what to type, and a word when it is somebody else's trade
	if pay then
		local mineOK = W.TradePartnerOK() ~= false
		band.fs:SetText(not mineOK and L["This is not your driver. Don't pay here."] or pay > 0 and W.FareSteps(pay) or L["This ride is free"])
		local k = mineOK and C.bright or C.bad
		band.fs:SetTextColor(k[1], k[2], k[3], 1)
		band:SetSize((W.Num(band.fs:GetStringWidth()) or 200) + 26, 26)
		band.glow:Hide()
		return
	end
	local due, money = W.Num(t.due) or 0, W.Num(t.money) or 0
	local gift, A = nil, DR().Amenity
	if A and A.Now() then
		for i = 1, 6 do if A.IsGift(i) then gift = true end end
	end
	local words, ink, light
	if t.mine == 1 then words, ink = W.Lf("Waiting for %s", K.Short(c.name)), C.body
	elseif money <= 0 then words, ink = W.Lf("Waiting for %s", K.Money(due)), C.body
	elseif money < due then words, ink = W.Lf("%s short of %s", K.Money(due - money), K.Money(due)), C.bad
	else words, ink, light = gift and L["Right fare, gift is in"] or money > due and due > 0 and W.Lf("Right fare and %s more", K.Money(money - due)) or L["Right fare"], C.good, true end
	band.fs:SetText(words)
	band.fs:SetTextColor(ink[1], ink[2], ink[3], 1)
	band:SetSize((W.Num(band.fs:GetStringWidth()) or 120) + 26, 26)
	band.glow:SetShown(light == true)
end
local function soonTrade() W.After(0.1, function() W.Safe("trade light", lightTrade) end) end
W.On("TRADE_SHOW", soonTrade)
W.On("TRADE_CLOSED", soonTrade)
W.On("TRADE_MONEY_CHANGED", soonTrade)
W.On("TRADE_ACCEPT_UPDATE", soonTrade)
W.On("TRADE_PLAYER_ITEM_CHANGED", soonTrade)
W.Listen("DRIVE", function() if rawget(_G, "TradeFrame") and TradeFrame:IsShown() then soonTrade() end end)

---------------------------------------------------------------------------
-- The minimap button, and /warmo
---------------------------------------------------------------------------

local mini, menu
local MENU = { "Ride", "Drive", "Settings" }
-- the right-click menu: under the button, gone with a pick, a click anywhere else or Esc
function K.MinimapMenu(on)
	if on == nil then on = not (menu and menu:IsShown()) end
	if not on then
		if menu then menu:Hide() end
		return
	end
	if not menu then
		menu = CreateFrame("Frame", "WarmoMinimapMenu", UIParent)
		menu:SetSize(120, 8 + 24 * #MENU)
		menu:SetFrameStrata("FULLSCREEN_DIALOG")
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		K.Panel(menu)
		menu:Hide()
		if type(UISpecialFrames) == "table" then UISpecialFrames[#UISpecialFrames + 1] = "WarmoMinimapMenu" end
		menu.c = K.Canvas(menu)
		menu.c.name = "menu"
	end
	local c = menu.c
	c:Begin()
	for i, name in ipairs(MENU) do
		c:Button(4, 4 + (i - 1) * 24, 112, 24, L[name], function() menu:Hide() K.Open(name) end, { key = "menu" .. name, bare = true, size = 13 })
	end
	c:End()
	menu:SetScale(DR().Scale())
	menu:ClearAllPoints()
	menu:SetPoint("TOPRIGHT", mini, "BOTTOM", 0, -2)
	GameTooltip:Hide()
	menu:Show()
end
W.On("GLOBAL_MOUSE_DOWN", function()
	if menu and menu:IsShown() and W.Plain(menu:IsMouseOver()) ~= true and W.Plain(mini:IsMouseOver()) ~= true then menu:Hide() end
end)

function K.SyncMinimap()
	if not Minimap then return end
	if not mini then
		mini = CreateFrame("Button", "WuberMinimapButton", Minimap)
		mini:SetSize(28, 28) -- its rim is then as wide as the game's own minimap buttons'
		mini:SetFrameStrata("MEDIUM")
		mini:SetFrameLevel(8)
		local t = mini:CreateTexture(nil, "ARTWORK")
		t:SetAllPoints()
		t:SetTexture("Interface\\AddOns\\Warmo\\Media\\icon")
		local hi = mini:CreateTexture(nil, "HIGHLIGHT")
		hi:SetPoint("CENTER")
		hi:SetSize(42, 42) -- the light starts at the rim
		hi:SetTexture(K.MEDIA .. "glow")
		hi:SetBlendMode("ADD")
		hi:SetVertexColor(1, 0.85, 0.4, 0.7)
		mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		mini:RegisterForDrag("LeftButton")
		mini:SetScript("OnClick", function(_, btn)
			if btn == "RightButton" then return K.MinimapMenu() end
			K.MinimapMenu(false)
			K.Toggle()
		end)
		mini:SetScript("OnEnter", function(self) K.Tip(self, "Warmo", L["Click to open or close. Right-click for the menu."]) end)
		mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
		-- each character's own; one who never moved it has it where the account last had it, before 1.0.6
		function mini.Place(a)
			a = a or W.Num(K.Char().minimapAngle) or W.Num(W.db.minimapAngle) or 215
			local r = (W.Num(Minimap:GetWidth()) or 140) / 2 + 8
			mini:ClearAllPoints()
			mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(math.rad(a)) * r, math.sin(math.rad(a)) * r)
		end
		mini:SetScript("OnDragStart", function(self)
			K.MinimapMenu(false)
			self:SetScript("OnUpdate", function()
				local mx, my = Minimap:GetCenter()
				local px, py = GetCursorPosition()
				local s = Minimap:GetEffectiveScale()
				local a = math.deg(math.atan2(py / s - my, px / s - mx))
				K.Char().minimapAngle = a
				mini.Place(a)
			end)
		end)
		mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	end
	mini.Place()
	mini:SetShown(W.db.minimapHidden ~= true)
	if W.db.minimapHidden == true then K.MinimapMenu(false) end
end

function K.VersionLine()
	local have, new = W.WarmoVersion() or "?", W.NewerVersion()
	return new and W.Lf("You have Warmo %s. Warmo %s is out, get it on CurseForge.", have, new) or W.Lf("You have Warmo %s. Nobody here has said there is a newer one.", have)
end
-- /warmo version: mine, the newest there is, and who else runs Warmo, as far as they say so
local function version()
	W.Print(K.VersionLine())
	local n, by = W.WarmoPeople()
	local o = {}
	for i = 1, math.min(#by, 6) do o[i] = by[i][1] .. ": " .. by[i][2] end
	W.Print(W.Lf("Players on Warmo heard since you logged in: %d%s. Copies before 1.0.4 don't say so.", n, #o > 0 and " (" .. table.concat(o, ", ") .. ")" or ""))
end

local function run(msg)
	msg = (W.Str(msg) or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local word, rest = msg:match("^(%S*)%s*(.*)$")
	word = (word or ""):lower()
	if word == "" then return K.Toggle() end
	if word == "reset" then
		DR().ResetPosition()
		return K.Open()
	end
	if word == "settings" or word == "config" or word == "options" then return K.OpenSettings() end
	if word == "version" and rest == "" then return version() end
	if word == "drive" then
		if rest == "" then return K.Open("Drive") end
		return DR().Command(rest)
	end
	K.Open("Ride")
	if K.Search then K.Search(msg) end
end
if not W.GamepadUI() then
	SLASH_WARMO1 = "/warmo"
	SLASH_WARMO2 = "/ride"
	if not W.WuberToo() then SLASH_WARMO3 = "/wuber" end
end
BINDING_HEADER_WARMO = "Warmo"
W.LWords(function()
	BINDING_NAME_WARMO_TOGGLE = L["Open or close Warmo"]
	_G["BINDING_NAME_CLICK WuberDriveButton:LeftButton"] = L["Click the orb"]
end)
if type(SlashCmdList) == "table" then SlashCmdList["WARMO"] = function(msg) W.Safe("/warmo", run, msg) end end

W.OnLogin(function()
	K.ready = true
	K.SyncMinimap()
	W.After(0.5, function() K.SyncMinimap() DR().Button.Refresh() K.Draw() showOffer() end)
	-- the orb comes and goes with driving and riding
	W.Every(1, function()
		local b = DR().button
		if b and not W.InCombat() and not b.moving and K.OrbWanted() ~= (b:IsShown() == true) then DR().Button.Refresh() K.Draw() end
	end)
end)
