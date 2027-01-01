-- Module: Kit.Look
-- Purpose: how Warmo looks: colours, words, buttons, round slots, sliders, boxes to type in and lists that scroll. Every page draws
--   itself afresh on a canvas (K.Canvas): what it asks for is taken from a pool, and what it did not ask for is hidden.
-- API: W.Kit (K.C, K.Canvas, K.Scroll, K.Soon, K.Money, K.Short, K.Color, K.Face, K.Rank, K.Tip, K.TextPlus, K.SetTextPlus)
local _, W = ...
W.Module("Kit.Look", { "Core.Runtime" })

local K = {}
W.Kit = K
local L = W.L
K.MEDIA = "Interface\\AddOns\\Warmo\\Media\\kit\\"

K.C = {
	bg = { 0.043, 0.031, 0.055, 0.95 }, well = { 0, 0, 0, 0.55 }, black = { 0, 0, 0, 1 }, box = { 0.09, 0.067, 0.11, 1 },
	edge = { 0.78, 0.64, 0.30, 1 }, soft = { 0.78, 0.64, 0.30, 0.6 }, faint = { 0.78, 0.64, 0.30, 0.3 }, dimEdge = { 0.78, 0.64, 0.30, 0.2 },
	gold = { 1, 0.824, 0.353, 1 }, bright = { 1, 0.878, 0.604, 1 }, white = { 1, 1, 1, 1 }, body = { 0.925, 0.902, 0.855, 1 },
	muted = { 0.66, 0.62, 0.557, 1 }, grey = { 0.725, 0.69, 0.627, 1 }, note = { 0.788, 0.635, 0.949, 1 }, lock = { 0.663, 0.667, 0.969, 1 },
	good = { 0.557, 0.82, 0.647, 1 }, warn = { 0.549, 0.788, 0.941, 1 }, bad = { 1, 0.612, 0.478, 1 },
	row = { 0.78, 0.64, 0.30, 0.13 }, on = { 1, 0.824, 0, 0.16 }, slot = { 0.66, 0.54, 0.35, 1 }, off = { 0.35, 0.325, 0.28, 1 }, pip = { 0.227, 0.2, 0.25, 1 },
}
local C = K.C

---------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------

function K.Money(copper)
	copper = math.max(0, math.floor((W.Num(copper) or 0) + 0.5))
	if copper == 0 then return "0g" end
	local g, s, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. "g" end
	if s > 0 then out[#out + 1] = s .. "s" end
	if c > 0 and g == 0 then out[#out + 1] = c .. "c" end
	return table.concat(out, " ")
end

function K.Short(name, role)
	name = W.Str(name)
	if not name then return "?" end
	return W.ShowName(name, role or "rider") or name
end

function K.Letter(name)
	name = W.Str(name) or "?"
	return (name:match("^[%z\1-\127\194-\244][\128-\191]*") or "?"):upper()
end

-- A player's colour: their class when the game knows it, a warlock's for who is said to be one, else a soft white.
function K.Color(key, lock)
	local unit = key and W.Drive and W.Drive.units and W.Drive.units[key]
	if key and key == W.myKey then unit = "player" end
	if unit and type(UnitClass) == "function" then
		local ok, _, class = pcall(UnitClass, unit)
		class = ok and W.Str(class)
		local rc = class and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[class]
		if class == "WARLOCK" then return C.lock end
		if rc then return { rc.r, rc.g, rc.b, 1 } end
	end
	return lock and C.lock or C.body
end

function K.Hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255) end

---------------------------------------------------------------------------
-- Drawing is asked for, never done at once: K.Soon()
---------------------------------------------------------------------------

function K.Soon() K.dirty = true end

local function held()
	return type(IsMouseButtonDown) == "function" and W.Plain(IsMouseButtonDown("LeftButton")) == true
end
K.Held = held

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------

-- The player's text size (Settings, Look): 0, or how much bigger the window's words are. Titles are big enough as they are, and words
-- that would not fit their place any more stay as they were (fit).
local sized = setmetatable({}, { __mode = "k" }) -- what has a size of the window's own -> that size
function K.TextPlus() return math.max(0, math.min(2, W.Num(K.DB().textPlus) or 0)) end
local function grown(size) return size < 16 and size + K.TextPlus() or size end

local function putFont(fs, size)
	if fs.kitSize == size then return end
	local path = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	fs:SetFont(path, size, "")
	fs.kitSize = size
end
local function setFont(fs, size)
	sized[fs] = size
	putFont(fs, grown(size))
end
function K.SetFont(fs, size) -- as it is, whatever the text size: the orb's
	sized[fs] = nil
	putFont(fs, size)
end
function K.SetTextPlus(v)
	K.DB().textPlus = v > 0 and v or nil
	for fs, size in pairs(sized) do putFont(fs, grown(size)) end
	K.Soon()
end
-- a size smaller, and smaller again, until the words are no wider than room
local function fit(fs, size, room)
	if K.TextPlus() == 0 or room <= 0 then return end
	local wide = fs.GetUnboundedStringWidth or fs.GetStringWidth
	for s = grown(size), size, -1 do
		putFont(fs, s)
		if (W.Num(wide(fs)) or 0) <= room then return end
	end
end

function K.NewText(parent, size, color, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	setFont(fs, size or 12)
	color = color or C.body
	fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
	fs:SetJustifyH(justify or "LEFT")
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 0.9)
	return fs
end

-- four thin lines round a frame
function K.Edge(f)
	local e = {}
	for i = 1, 4 do e[i] = f:CreateTexture(nil, "BORDER") end
	e[1]:SetPoint("TOPLEFT") e[1]:SetPoint("TOPRIGHT") e[1]:SetHeight(1)
	e[2]:SetPoint("BOTTOMLEFT") e[2]:SetPoint("BOTTOMRIGHT") e[2]:SetHeight(1)
	e[3]:SetPoint("TOPLEFT") e[3]:SetPoint("BOTTOMLEFT") e[3]:SetWidth(1)
	e[4]:SetPoint("TOPRIGHT") e[4]:SetPoint("BOTTOMRIGHT") e[4]:SetWidth(1)
	function e:Paint(c)
		for i = 1, 4 do
			if c then self[i]:SetColorTexture(c[1], c[2], c[3], c[4] or 1) end
			self[i]:SetShown(c ~= nil and c ~= false)
		end
	end
	return e
end

-- a panel as the kits have it: near black, one gold line round it
function K.Panel(f, bg, edge)
	local t = f:CreateTexture(nil, "BACKGROUND")
	t:SetAllPoints(f)
	bg = bg or C.bg
	t:SetColorTexture(bg[1], bg[2], bg[3], bg[4])
	f.kitEdge = K.Edge(f)
	f.kitEdge:Paint(edge or C.edge)
	return t
end

function K.Tip(owner, title, text)
	if not (GameTooltip and title) then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetText(title, C.gold[1], C.gold[2], C.gold[3], 1, true)
	if text then GameTooltip:AddLine(text, C.body[1], C.body[2], C.body[3], true) end
	GameTooltip:Show()
end
local function tipOff(owner)
	if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

local FRESH = 0.2 -- s: a button that has just become another one takes no click
local function newButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints(b)
	b.edges = K.Edge(b)
	b.hi = b:CreateTexture(nil, "HIGHLIGHT")
	b.hi:SetAllPoints(b)
	b.hi:SetColorTexture(C.edge[1], C.edge[2], C.edge[3], 0.16)
	b.fs = K.NewText(b, 12, C.gold, "CENTER")
	b.fs:SetPoint("LEFT", b, "LEFT", 3, 0)
	b.fs:SetPoint("RIGHT", b, "RIGHT", -3, 0)
	b.fs:SetWordWrap(false)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("CENTER")
	b:RegisterForClicks("LeftButtonUp")
	b:SetScript("OnClick", function(self)
		if not self.fn or GetTime() - (self.freshAt or 0) < FRESH then return end
		W.Sound("click")
		W.Safe("button", self.fn)
		K.Soon()
	end)
	b:SetScript("OnEnter", function(self) if self.tip then K.Tip(self, self.tip, self.tipText) end end)
	b:SetScript("OnLeave", tipOff)
	return b
end

-- o: { key, on (lit), off (nothing to click), ink, size, edge (false: none), bg, icon, iconSize, tip, tipText, justify, level }
local function dressButton(b, label, fn, o)
	o = o or {}
	local key = o.key or label or o.icon or ""
	if b.key ~= key then b.key, b.freshAt = key, GetTime() end
	b.fn = not o.off and fn or nil
	local ink = o.ink or (o.off and C.muted or C.gold)
	local bg = o.bg or (o.on and C.on or C.well)
	b.bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
	b.bg:SetShown(o.bare ~= true)
	b.edges:Paint(o.bare ~= true and o.edge ~= false and (type(o.edge) == "table" and o.edge or o.off and C.dimEdge or C.soft) or nil)
	setFont(b.fs, o.size or 12)
	b.fs:SetTextColor(ink[1], ink[2], ink[3], 1)
	b.fs:SetJustifyH(o.justify or "CENTER")
	b.fs:SetText(label or "")
	if o.room and label then fit(b.fs, o.size or 12, o.room) end
	b.icon:SetShown(o.icon ~= nil)
	if o.icon then
		b.icon:SetTexture(K.MEDIA .. o.icon)
		local s = o.iconSize or 14
		b.icon:SetSize(s, s)
		b.icon:SetVertexColor(ink[1], ink[2], ink[3], 1)
	end
	b.tip, b.tipText = o.tip, o.tipText
	b:EnableMouse(b.fn ~= nil or b.tip ~= nil)
	b.hi:SetShown(b.fn ~= nil)
	return b
end
K.NewButton, K.DressButton = newButton, dressButton

---------------------------------------------------------------------------
-- The canvas
---------------------------------------------------------------------------

local Canvas = {}
Canvas.__index = Canvas

function K.Canvas(frame)
	return setmetatable({ f = frame, pools = {}, n = {}, boxes = {} }, Canvas)
end

local function take(self, kind, make)
	local p = self.pools[kind]
	if not p then
		p = {}
		self.pools[kind] = p
	end
	local i = (self.n[kind] or 0) + 1
	self.n[kind] = i
	local w = p[i]
	if not w then
		w = make(self.f)
		p[i] = w
	end
	w:ClearAllPoints()
	w:Show()
	return w
end

function Canvas:Begin()
	for k in pairs(self.n) do self.n[k] = 0 end
	for _, b in pairs(self.boxes) do b.used = false end
end

function Canvas:End()
	for kind, p in pairs(self.pools) do
		for i = (self.n[kind] or 0) + 1, #p do p[i]:Hide() end
	end
	for _, b in pairs(self.boxes) do
		if not b.used and b:IsShown() then
			if b.ClearFocus then b:ClearFocus() end
			b:Hide()
			if b.well then b.well:Hide() end
		end
	end
end

-- (warmo/draw.py) what was drawn, and on which canvas
local function log(self, ...)
	local t = K.trace
	if not t then return end
	if t.on ~= self then
		t.on = self
		local f, clip = self.f, self.f:GetParent()
		if not (clip and clip.GetVerticalScroll) then clip = f end
		t[#t + 1] = { "canvas", self.name or "?", f:GetLeft(), f:GetTop(), clip:GetLeft(), clip:GetTop(), clip:GetWidth(), clip:GetHeight() }
	end
	t[#t + 1] = { ... }
end

local function newTex(f) return f:CreateTexture(nil, "ARTWORK") end
function Canvas:Rect(x, y, w, h, c, sub)
	log(self, "rect", x, y, w, h, c)
	local t = take(self, "tex", newTex)
	t:SetDrawLayer("BACKGROUND", sub or 1)
	t:SetTexCoord(0, 1, 0, 1)
	t:SetVertexColor(1, 1, 1, 1)
	t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
	t:SetPoint("TOPLEFT", self.f, "TOPLEFT", x, -y)
	t:SetSize(w, h)
	return t
end

function Canvas:Pic(x, y, w, h, file, c, sub)
	log(self, "pic", x, y, w, h, c or C.white, file)
	local t = take(self, "tex", newTex)
	t:SetDrawLayer("ARTWORK", sub or 0)
	t:SetTexture(type(file) == "string" and not file:find("\\", 1, true) and K.MEDIA .. file or file)
	if type(file) == "string" then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
	c = c or C.white
	t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
	t:SetPoint("TOPLEFT", self.f, "TOPLEFT", x, -y)
	t:SetSize(w, h)
	return t
end

function Canvas:Box(x, y, w, h, bg, edge)
	if bg then self:Rect(x, y, w, h, bg, 0) end
	edge = edge or C.faint
	self:Rect(x, y, w, 1, edge, 2)
	self:Rect(x, y + h - 1, w, 1, edge, 2)
	self:Rect(x, y, 1, h, edge, 2)
	self:Rect(x + w - 1, y, 1, h, edge, 2)
end

-- Words from the left edge x (or centred / to the right inside x..x+w). wrap: as many lines as they need. -> the font string, its height, its width
local function newText(f) return K.NewText(f) end
function Canvas:Text(x, y, w, text, size, c, justify, wrap, asIs)
	size, c = size or 12, c or C.body
	local fs = take(self, "text", newText);
	(asIs and K.SetFont or setFont)(fs, size)
	fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
	fs:SetJustifyH(justify or "LEFT")
	fs:SetWordWrap(wrap and true or false)
	fs:SetWidth(w or 0)
	fs:SetPoint("TOPLEFT", self.f, "TOPLEFT", x, -y)
	fs:SetText(text or "")
	if not wrap and not asIs and (w or 0) > 0 then fit(fs, size, w) end
	size = fs.kitSize
	local h = wrap and W.Num(fs:GetStringHeight()) or size + 3
	local wide = W.Num(fs:GetStringWidth()) or 0
	log(self, "text", x, y, w or 0, size, c, text or "", justify or "LEFT", wrap and true or false)
	return fs, math.max(size + 2, h or 0), wide
end

-- A button. See dressButton for o.
function Canvas:Button(x, y, w, h, label, fn, o)
	o = o or {}
	o.room = w - 6
	local b = dressButton(take(self, "button", newButton), label, fn, o)
	b:SetPoint("TOPLEFT", self.f, "TOPLEFT", x, -y)
	b:SetSize(w, h)
	b:SetFrameLevel((W.Num(self.f:GetFrameLevel()) or 1) + (o.level or 5))
	log(self, "button", x, y, w, h, o.ink or (o.off and C.muted or C.gold), label or "", o.icon, o.on and true or false, o.bare and true or false, b.fs.kitSize, o.justify)
	return b
end

-- a whole row that can be clicked: nothing to see but the light under the mouse
function Canvas:Hit(x, y, w, h, fn, o)
	o = o or {}
	o.bare, o.level = true, o.level or 2
	return self:Button(x, y, w, h, "", fn, o)
end

-- a row of choices, one lit. list: { { value, words } } -> the x after it
function Canvas:Seg(x, y, h, list, cur, fn, size)
	for _, it in ipairs(list) do
		local v, words = it[1], it[2]
		local w = it[3] or math.ceil(#words * grown(size or 11) * 0.58) + 14
		local on = v == cur
		self:Button(x, y, w, h, words, function() fn(v) end, { key = "seg" .. tostring(v), on = on, ink = on and C.gold or C.body, bg = on and C.on or C.black, size = size or 11, edge = C.faint })
		x = x + w - 1
	end
	return x + 1
end

-- What a driver wrote about themselves, or nil when there's nothing to read: no note, or only their own name again. A list shows no
-- line then, so the notes people did write stand out. d: { note, service, name }
function K.DriverNote(d)
	local note = W.Str(d.note)
	note = note and strtrim(note)
	if not note or note == "" then return nil end
	local low = note:lower()
	for _, name in ipairs({ W.Str(d.service) or "", W.Str(d.name) or "", W.Str(d.name) and W.Short(d.name) or "" }) do
		if low == strtrim(name):lower() then return nil end
	end
	return note
end

-- What stands in a driver's slot: the picture they picked (W.BADGES, field 12 of their beacon; Wuber and Wyft send the same six), else
-- the first letter of their name.
function K.Badge(badge) -- its id, or nil for none (the network says "" for none)
	badge = W.ValidBadge(badge)
	return badge ~= "" and badge or nil
end
function K.Face(badge, name)
	badge = K.Badge(badge)
	return badge and { face = "badge_" .. badge } or K.Letter(name)
end

-- A driver's rank, from the summons riders confirmed (field 22): the medal's picture and words for it. Nothing for a Learner.
function K.Rank(count)
	count = W.Num(count)
	local rung = count and count >= 1 and W.RankOf(count)
	if not rung or rung < 2 then return nil end
	return "rank_" .. rung, W.Lf("%s, %d summons", W.RANKS[rung].label, count)
end

-- a round slot with a letter or a picture
function Canvas:Slot(x, y, s, what, rim, ink)
	local face = type(what) == "table" and what.face -- (K.Face: it fills the slot)
	self:Pic(x, y, s, s, face or "slot", nil, 1)
	if face then return self:Pic(x, y, s, s, "rim", rim or C.slot, 2) end
	self:Pic(x, y, s, s, "rim", rim or C.slot, 2)
	if type(what) == "table" then -- { icon = file or number }
		local i = what.item and s * 0.62 or s * 0.52
		self:Pic(x + (s - i) / 2, y + (s - i) / 2, i, i, what.item or what.icon, what.item and C.white or ink or C.gold, 3)
	elseif what and what ~= "" then
		local size = math.floor(s * 0.42)
		self:Text(x, y + (s - size) / 2 - 1, s, what, size, ink or rim or C.body, "CENTER", nil, true)
	end
end

-- a tick box with its words; the whole width can be clicked. right: the box stands at the right end
function Canvas:Check(x, y, w, h, label, on, fn, o)
	o = o or {}
	local bx = o.right and x + w - 18 or x
	self:Box(bx, y + (h - 15) / 2, 15, 15, C.black, on and C.edge or C.soft)
	if on then self:Pic(bx + 1, y + (h - 13) / 2, 13, 13, "check", C.gold, 2) end
	self:Text(o.right and x or x + 22, y + (h - 14) / 2, w - 26, label, o.size or 12, C.body)
	self:Hit(x - 4, y, w + 6, h, function() fn(not on) end, { key = "check" .. label, tip = o.tip and label, tipText = o.tip })
end

---------------------------------------------------------------------------
-- What the player types into or drags: one for each key, never shared
---------------------------------------------------------------------------

-- The game makes a box of several lines as high as its text, anew at every letter. So the frame that is seen (the well) is another one,
-- which keeps its size, and the box scrolls inside it.
local function newWell(parent, b)
	local well = CreateFrame("ScrollFrame", nil, parent)
	K.Panel(well, C.black, C.soft)
	b:SetParent(well)
	well:SetScrollChild(b)
	b.well, well.at = well, 0
	well:EnableMouse(true)
	well:SetScript("OnMouseDown", function() b:SetFocus() end) -- (under the last line there is no box to click)
	function well:To(v)
		self.at = math.max(0, math.min(v, (W.Num(b:GetHeight()) or 0) - (W.Num(self:GetHeight()) or 0)))
		self:SetVerticalScroll(self.at)
	end
	b:SetScript("OnCursorChanged", function(_, _, y, _, high)
		local top, view = -(W.Num(y) or 0), W.Num(well:GetHeight()) or 0
		local low = top + (W.Num(high) or 0) + 5
		if top - 5 < well.at then well:To(top - 5) elseif low > well.at + view then well:To(low - view) end
	end)
end

-- o: { hint, max, lines, text, change(text), enter(text), size, number, undo() -> text, tab() }
function Canvas:Edit(key, x, y, w, h, o)
	local b = self.boxes[key]
	log(self, "edit", x, y, w, h, C.white, o.text or "", o.hint or "")
	if not b then
		b = CreateFrame("EditBox", nil, self.f)
		self.boxes[key] = b
		if o.lines then newWell(self.f, b) else K.Panel(b, C.black, C.soft) end
		setFont(b, o.size or 12)
		b:SetTextColor(1, 1, 1, 1)
		b:SetAutoFocus(false)
		b:SetMultiLine(o.lines ~= nil)
		b:SetTextInsets(7, 7, o.lines and 5 or 0, o.lines and 5 or 0)
		b.hint = K.NewText(b, o.size or 12, C.muted, "LEFT")
		b.hint:SetPoint("TOPLEFT", b, "TOPLEFT", 8, o.lines and -6 or 0)
		if not o.lines then b.hint:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -6, 0) end
		b:SetScript("OnTextChanged", function(self, user)
			self.hint:SetShown((self:GetText() or "") == "")
			if user and self.o.change then
				W.Safe("typed", self.o.change, self:GetText() or "")
				K.Soon()
			end
		end)
		b:SetScript("OnEnterPressed", function(self)
			if self.o.enter then
				W.Safe("typed", self.o.enter, self:GetText() or "")
				K.Soon()
			end
			self:ClearFocus()
		end)
		b:SetScript("OnEscapePressed", function(self)
			if self.o.undo then self:SetText(self.o.undo()) end
			self:ClearFocus()
		end)
		if o.number then
			b:SetNumeric(true)
			b:SetTextInsets(5, 5, 0, 0)
			b:SetJustifyH("RIGHT")
			b:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
			b:SetScript("OnTabPressed", function(self) if self.o.tab then self.o.tab() end end)
		end
		b:SetScript("OnEditFocusLost", function(self)
			if self.o.number then self:HighlightText(0, 0) end
			if self.o.done then W.Safe("typed", self.o.done, self:GetText() or "") end
			K.Soon()
		end)
	end
	b.o, b.used = o, true
	b.hint:SetText(o.hint or "")
	-- (every letter typed draws the page again: a box that stays where it was is left alone)
	local spot = x .. " " .. y .. " " .. w .. " " .. h .. " " .. (o.max or 0)
	local seen = b.well or b
	if b.spot ~= spot then
		b.spot = spot
		b:SetMaxLetters(o.max or 0)
		seen:ClearAllPoints()
		seen:SetPoint("TOPLEFT", self.f, "TOPLEFT", x, -y)
		seen:SetSize(w, h)
		if b.well then b:SetWidth(w) end
	end
	local level = (W.Num(self.f:GetFrameLevel()) or 1) + 6
	if seen:GetFrameLevel() ~= level then seen:SetFrameLevel(level) end
	if b.well then b.well:To(b.well.at) end
	if o.text and not b:HasFocus() and b:GetText() ~= o.text then b:SetText(o.text) end
	b.hint:SetShown((b:GetText() or "") == "")
	seen:Show()
	b:Show()
	return b
end

-- An amount to type: a box for gold and one for silver, K.COINS wide. What is typed counts a second after the last letter, or when both
-- boxes are left (a click on a button leaves the focus in the box). set(copper, left): left = the boxes were left, so a
-- sum below the lowest may be raised and said; while still typing, one below 1g is not sent on. dim: a sum nobody set here.
K.COINS = 108
function Canvas:Coins(key, x, y, h, copper, set, dim)
	self.drafts, self.coins = self.drafts or {}, self.coins or {}
	local drafts, gKey, sKey = self.drafts, key .. "/g", key .. "/s"
	copper = math.max(0, math.floor((W.Num(copper) or 0) / 100)) * 100
	local gold, silver = tostring(math.floor(copper / 10000)), tostring(copper % 10000 / 100)
	local function commit(left)
		local d = drafts[key]
		if not d then return end
		local sum = (tonumber(d.g) or 0) * 10000 + (tonumber(d.s) or 0) * 100
		if not left and sum < W.MIN_PRICE then return end
		if left then drafts[key] = nil end
		-- (both empty: nothing was said, the old one stands)
		if (d.g ~= "" or d.s ~= "") and sum ~= d.was then
			d.was = sum
			W.Safe("coins", set, sum, left)
		end
		K.Soon()
	end
	self.coins[key] = commit
	local ink = dim and C.muted or C.white
	local function box(which, k, other, bx, w, max, text)
		local b = self:Edit(k, bx, y, w, h, { number = true, max = max, size = 12, text = drafts[key] and drafts[key][which] or text,
			change = function(t)
				local d = drafts[key] or { g = gold, s = silver, was = copper, n = 0 }
				drafts[key] = d
				d[which], d.n = t, d.n + 1
				local n = d.n
				W.After(1, function() if drafts[key] == d and d.n == n then commit(false) end end)
			end,
			done = function()
				W.After(0.05, function()
					local a, b = self.boxes[gKey], self.boxes[sKey]
					if not (a and a:HasFocus() or b and b:HasFocus()) then commit(true) end
				end)
			end,
			undo = function() drafts[key] = nil return text end,
			tab = function() local b = self.boxes[other] if b then b:SetFocus() end end })
		b:SetTextColor(ink[1], ink[2], ink[3], 1)
	end
	box("g", gKey, sKey, x, 46, 4, gold)
	self:Text(x + 48, y + h / 2 - 6, 10, "g", 12, C.gold)
	box("s", sKey, gKey, x + 60, 38, 2, silver)
	self:Text(x + 100, y + h / 2 - 6, 10, "s", 12, C.grey)
end

-- what stands in the boxes counts now (for a button that uses it)
function Canvas:CoinsNow(key)
	if self.coins and self.coins[key] then self.coins[key](true) end
end

-- a thin gold slider; the words beside it follow the hand, the value counts when it is let go
function Canvas:Slider(key, x, y, w, min, max, step, value, fmt, fn, wordsW)
	wordsW = wordsW or 52
	log(self, "slider", x, y, w, 16, C.gold, (value - min) / math.max(1e-6, max - min), fmt(value), wordsW)
	local s = self.boxes[key]
	if not s then
		s = CreateFrame("Slider", nil, self.f)
		self.boxes[key] = s
		s:SetOrientation("HORIZONTAL")
		s.line = s:CreateTexture(nil, "BACKGROUND")
		s.line:SetPoint("LEFT")
		s.line:SetPoint("RIGHT")
		s.line:SetHeight(4)
		s.line:SetColorTexture(C.edge[1], C.edge[2], C.edge[3], 0.35)
		local th = s:CreateTexture(nil, "OVERLAY")
		th:SetTexture(K.MEDIA .. "dot")
		th:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
		th:SetSize(14, 14)
		s:SetThumbTexture(th)
		s.words = K.NewText(s, 12, C.white, "RIGHT")
		s.words:SetPoint("LEFT", s, "RIGHT", 4, 0)
		s:EnableMouse(true)
		s:SetScript("OnValueChanged", function(self, v)
			v = math.floor(v / self.step + 0.5) * self.step
			self.words:SetText(self.fmt(v))
			if not self.setting then self.now = v end
		end)
		s:SetScript("OnMouseUp", function(self)
			if self.now ~= nil then
				local v = self.now
				self.now = nil
				W.Safe("slider", self.fn, v)
				K.Soon()
			end
		end)
	end
	s.used, s.fmt, s.fn, s.step = true, fmt, fn, step
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", self.f, "TOPLEFT", x, -y)
	s:SetSize(w - wordsW, 16)
	s.words:SetWidth(wordsW - 6)
	s:SetFrameLevel((W.Num(self.f:GetFrameLevel()) or 1) + 6)
	s.setting = true
	s:SetMinMaxValues(min, max)
	s:SetValueStep(step)
	s:SetValue(value)
	s.words:SetText(fmt(value))
	s.setting = nil
	s:Show()
	return s
end

---------------------------------------------------------------------------
-- A list that scrolls: by the wheel, and by its gold bar (hold it and pull, or click above or below it)
---------------------------------------------------------------------------

function K.Scroll(parent, name)
	local s = CreateFrame("ScrollFrame", nil, parent)
	local child = CreateFrame("Frame", nil, s)
	child:SetSize(10, 10)
	s:SetScrollChild(child)
	s.c = K.Canvas(child)
	s.c.name = name
	s.at, s.high = 0, 0
	local rail = CreateFrame("Button", nil, s)
	rail:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, 0)
	rail:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, 0)
	rail:SetWidth(12)
	rail:SetFrameLevel((W.Num(s:GetFrameLevel()) or 1) + 12)
	local thumb = rail:CreateTexture(nil, "ARTWORK")
	thumb:SetColorTexture(C.edge[1], C.edge[2], C.edge[3], 0.7)
	thumb:SetWidth(3)
	s.rail, s.thumb = rail, thumb
	local function view() return W.Num(s:GetHeight()) or 0 end
	local function most() return math.max(0, s.high - view()) end
	local function thumbH() return math.max(24, view() * math.min(1, view() / math.max(1, s.high))) end
	function s:To(v)
		local m = most()
		self.at = math.max(0, math.min(m, v or self.at))
		self:SetVerticalScroll(self.at)
		rail:SetShown(m > 0.5)
		if m > 0.5 then
			local th = thumbH()
			thumb:ClearAllPoints()
			thumb:SetHeight(th)
			thumb:SetPoint("TOPRIGHT", rail, "TOPRIGHT", -3, -(view() - th) * self.at / m)
		end
	end
	function s:Fit(w, h)
		self.high = h
		child:SetSize(w, math.max(1, h))
		self:To(self.at)
	end
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(self, d) self:To(self.at - d * 46) end)
	local function mouseY()
		local _, y = GetCursorPosition()
		return (W.Num(y) or 0) / (W.Num(rail:GetEffectiveScale()) or 1)
	end
	rail:SetScript("OnMouseDown", function()
		local top, th, m = W.Num(rail:GetTop()) or 0, thumbH(), most()
		local on = top - mouseY()                       -- how far down the rail the hand is
		local tt = (view() - th) * s.at / math.max(1, m) -- where the thumb begins
		if on < tt or on > tt + th then
			s:To((on - th / 2) / math.max(1, view() - th) * m)
			tt = (view() - th) * s.at / math.max(1, m)
		end
		local grip = on - tt
		thumb:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		thumb:SetWidth(5)
		rail:SetScript("OnUpdate", function()
			if not held() then
				rail:SetScript("OnUpdate", nil)
				thumb:SetColorTexture(C.edge[1], C.edge[2], C.edge[3], 0.7)
				thumb:SetWidth(3)
				return
			end
			s:To(((W.Num(rail:GetTop()) or 0) - mouseY() - grip) / math.max(1, view() - th) * most())
		end)
	end)
	rail:SetScript("OnEnter", function() thumb:SetWidth(5) end)
	rail:SetScript("OnLeave", function() if not rail:GetScript("OnUpdate") then thumb:SetWidth(3) end end)
	return s
end

---------------------------------------------------------------------------
-- What stays between sessions, for this window alone
---------------------------------------------------------------------------

function K.DB()
	local db = W.db
	if type(db) ~= "table" then return {} end
	if type(db.warmo) ~= "table" then db.warmo = {} end
	return db.warmo
end
-- a switch that is on until it is switched off
function K.On(key) return K.DB()[key] ~= false end
function K.Char()
	local c = W.Char()
	if type(c.warmo) ~= "table" then c.warmo = {} end
	return c.warmo
end
K.L = L
