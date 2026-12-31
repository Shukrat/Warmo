-- Module: Drive.Button
-- Purpose: the orb: the secure WuberDriveButton. It does the next step of a ride (Drive.Plan) at a click, and it is what Warmo hangs on:
--   the window, the shrunk view and the small cards are anchored to it, and pulling it moves everything.
-- API: DR.Scale, DR.SetScale, DR.ResetPosition, DR.ApplyBinding, DR.SetKey, B.Place, B.StartDrag, B.StopDrag, B.Refresh, B.Clicked,
--   DR.BuildButton, DR.SkipTarget, DR.SkipList, DR.CanSkip, DR.Skip
-- Uses: Drive.Cast, Drive.Plan, Drive.Portal
-- Later: Kit.Shell (W.Kit.OrbWanted, OrbSize, OrbRoom, OrbPlan, OrbPainted: when it shows, how large, what a rider's step is)
-- Events: On PLAYER_REGEN_DISABLED, On PLAYER_REGEN_ENABLED, login, Listen DRIVE, DRIVE_CREW, PROVIDER, RIDE,
--   On DISPLAY_SIZE_CHANGED, On UI_SCALE_CHANGED, On GLOBAL_MOUSE_DOWN, On GLOBAL_MOUSE_UP
-- The game's rules: a secure button is not moved, sized, shown or given another step in a fight; what hangs on it may be. No click on it
-- ever takes a trade: the player clicks Trade in the game's own window.
local _, W = ...
local Mod = W.Module("Drive.Button", { "Drive.Cast", "Drive.Plan", "Drive.Portal", "Kit.Look" })
local CastMod = W.Mod("Drive.Cast")
local PlanMod = W.Mod("Drive.Plan")
local btnDB = CastMod.btnDB
local call, calls, isLeader, mode = CastMod.call, CastMod.calls, CastMod.isLeader, CastMod.mode
local now, raidTold, sorted, state = CastMod.now, CastMod.raidTold, CastMod.sorted, CastMod.state
local units = CastMod.units
local hook = PlanMod.hook
local DR = W.Drive
local K = W.Kit

local plain, num, str = W.Plain, W.Num, W.Str
local N = num
local B = DR.Button

---------------------------------------------------------------------------
-- Size and place
---------------------------------------------------------------------------

function DR.Scale() return math.max(0.6, math.min(1.6, tonumber(K.DB().scale) or 1)) end
function DR.AutoScale() return 1 end
function DR.SetScale(n)
	n = tonumber(n)
	K.DB().scale = n and math.max(0.6, math.min(1.6, n)) or nil
	state.sig = nil
	B.Place()
	K.Soon()
	return DR.Scale()
end

-- where the orb's middle is, in UIParent's own units from the bottom left; per character
local function saved()
	local c = W.myKey and W.myKey ~= "?" and W.Char() or nil
	local p = c and c.orbPos
	if type(p) == "table" and num(p[1]) and num(p[2]) then return p[1], p[2] end
	return nil
end
function DR.PlacedPosition()
	local x, y = saved()
	return x and { x, y } or nil
end
function DR.ResetPosition()
	if W.myKey then W.Char().orbPos = nil end
	state.sig = nil
	W.AfterCombat(function() B.Place() end)
end

local function screen()
	return num(UIParent:GetWidth()) or 1024, num(UIParent:GetHeight()) or 768
end

function B.Place()
	local b = DR.button
	if not b or W.InCombat() or b.moving then return end
	local want = K.OrbWanted ~= nil and K.OrbWanted() == true
	local s = DR.Scale()
	local size = K.OrbSize and K.OrbSize() or 84
	local sw, sh = screen()
	local x, y = saved()
	if not x then x, y = sw / 2, sh * 0.80 end
	-- what hangs on it has to be on the screen as well: moved for as long as that is open, the saved place stays
	local l, r, t, bt = size / 2, size / 2, size / 2, size / 2
	if K.OrbRoom then l, r, t, bt = K.OrbRoom(size) end
	x = math.max(l * s, math.min(math.max(l * s, sw - r * s), x))
	y = math.min(sh - t * s, math.max(math.min(sh - t * s, bt * s), y))
	local sig = ("%.1f:%.1f:%.2f:%.1f"):format(x, y, s, size)
	if state.sig ~= sig then
		state.sig = sig
		b:SetScale(s)
		b:SetSize(size, size)
		b:ClearAllPoints()
		b:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, y / s)
		b:SetFrameLevel(60)
		B.Sized(b, size)
	end
	if want ~= (b:IsShown() == true) then b:SetShown(want) end
end

function B.CanMove() return DR.button ~= nil and not W.InCombat() end
function B.StartDrag()
	local b = DR.button
	if not B.CanMove() then return false end
	state.press = nil -- (a pull is no click)
	b:StartMoving()
	b.moving = true
	return true
end
function B.StopDrag()
	local b = DR.button
	if not (b and b.moving) then return false end
	b.moving = nil
	W.AfterCombat(function()
		b:StopMovingOrSizing()
		b:SetUserPlaced(false)
		local x, y = b:GetCenter()
		local k = (num(b:GetEffectiveScale()) or 1) / (num(UIParent:GetEffectiveScale()) or 1)
		if num(x) and num(y) and W.myKey then W.Char().orbPos = { x * k, y * k } end
		state.sig = nil
		B.Place()
	end)
	return true
end
-- (typed commands of old: the orb is there whenever Warmo is, and always moves)
function B.SetShown() B.Place() end
function B.SetLocked() end
function B.Locked() return false end
function B.Docked() return false end
function B.Floating() return DR.button ~= nil and DR.button:IsShown() == true end

---------------------------------------------------------------------------
-- The key
---------------------------------------------------------------------------

function DR.ApplyBinding()
	W.AfterCombat(function()
		local b = DR.button
		if not b or type(ClearOverrideBindings) ~= "function" then return end
		ClearOverrideBindings(b)
		local active = call("Lock") == nil and call("Active") == true
		state.bindActive = active
		if not active then return end
		local key = btnDB().key
		if type(key) == "string" and key ~= "" and type(SetOverrideBindingClick) == "function" then
			SetOverrideBindingClick(b, true, key, "WuberDriveButton", "LeftButton")
		end
		-- (a portal to click: every key of the orb clicks that instead, Drive.Portal)
		local act = DR.Portal.KeyAction()
		if act and type(SetOverrideBinding) == "function" then
			if type(key) == "string" and key ~= "" then SetOverrideBinding(b, true, key, act) end
			if type(GetBindingKey) == "function" then
				for _, k in ipairs({ GetBindingKey("CLICK WuberDriveButton:LeftButton") }) do
					if k ~= key then SetOverrideBinding(b, true, k, act) end
				end
			end
		end
	end)
end

function DR.SetKey(key)
	key = str(key)
	if key then
		key = key:upper():gsub("%s+", "")
		if key == "" or key == "NONE" or key == "ESCAPE" then key = nil end
	end
	btnDB().key = key
	DR.ApplyBinding()
	call("Changed")
	return key
end

---------------------------------------------------------------------------
-- Its look
---------------------------------------------------------------------------

-- [light round it] = { colour, how bright the portal is, seconds for one turn }
local LOOK = {
	click = { { 1, 0.80, 0.35 }, 0.95, 11 }, portal = { { 0.66, 0.36, 0.94 }, 1, 4 },
	held = { { 0.35, 0.95, 0.40 }, 1, 4, true }, -- (true: the portal itself takes the colour)
	wait = { nil, 0.55, 28 }, off = { nil, 0.18, 44 },
	fight = { nil, 0.45, 44 }, -- (paused by a fight: dimmer than waiting, but there)
}

local function art(b, file, layer, sub)
	local t = b:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(K.MEDIA .. file)
	return t
end

local function build(b)
	b.glow = art(b, "glow", "BACKGROUND", -3)
	b.glow:SetPoint("CENTER")
	b.glow:SetBlendMode("ADD")
	b.glow:Hide()
	b.stone = art(b, "stone", "BACKGROUND", 0)
	b.stone:SetAllPoints(b)
	b.swirl = art(b, "portal", "BORDER", 0)
	b.swirl:SetPoint("CENTER")
	b.ring = art(b, "ring", "ARTWORK", 0)
	b.ring:SetAllPoints(b)
	b.tips = art(b, "tips", "ARTWORK", 1) -- the ends of the portal's arms, over the ring; turns with it
	b.tips:SetPoint("CENTER")
	b.mid = K.NewText(b, 18, K.C.white, "CENTER")
	b.mid:SetPoint("CENTER", b, "CENTER", 0, 2)
	b.badge = CreateFrame("Frame", nil, b)
	K.Panel(b.badge, K.C.bg, K.C.edge)
	b.badge:SetPoint("BOTTOM", b, "BOTTOM", 0, 1)
	b.count = K.NewText(b.badge, 12, K.C.white, "CENTER")
	b.count:SetPoint("CENTER")
	local turn, beat = 0, 0
	b:SetScript("OnUpdate", function(self, dt)
		local look = LOOK[self.look or "off"]
		if W.db and W.db.reduceMotion then return end
		turn = (turn - dt / look[3] * 6.2832) % 6.2832
		self.swirl:SetRotation(turn)
		self.tips:SetRotation(turn)
		if look[1] then
			beat = (beat + dt * 2.4) % 6.2832
			self.glow:SetAlpha(0.72 + 0.28 * math.sin(beat))
		end
	end)
end

function B.Sized(b, size)
	b.glow:SetSize(size * 1.5, size * 1.5)
	b.swirl:SetSize(size * 1.036, size * 1.036)
	b.tips:SetSize(size * 1.036, size * 1.036)
	K.SetFont(b.mid, math.floor(size * 0.145 + 0.5))
	K.SetFont(b.count, size >= 100 and 12 or 10)
	b.badge:SetHeight(size >= 100 and 19 or 16)
	b:SetHitRectInsets(size * 0.08, size * 0.08, size * 0.08, size * 0.08)
end

-- what lights it: a click that does something, a portal to click, or nothing
local function lookOf(plan)
	if plan.look then return plan.look end
	if plan.paused then return "fight" end
	if plan.type or plan.lead or plan.box or plan.turnOn or plan.run then return "click" end
	if plan.busyName and plan.busyCaster ~= W.myKey then return "portal" end
	if plan.color == "off" then return "off" end
	return "wait"
end

-- the pictures and numbers of a face: the orb itself, or its stand-in
local function dress(b, look, mid, shards, combat)
	b.look = look
	local l = LOOK[look]
	for _, t in ipairs({ b.swirl, b.tips }) do
		t:SetDesaturated(l[4] == true)
		if l[4] then t:SetVertexColor(l[1][1], l[1][2], l[1][3]) else t:SetVertexColor(1, 1, 1) end
	end
	b.swirl:SetAlpha(l[2])
	b.tips:SetAlpha(l[2])
	b.glow:SetShown(l[1] ~= nil and not combat)
	if l[1] then b.glow:SetVertexColor(l[1][1], l[1][2], l[1][3], 1) end
	b.mid:SetText(mid)
	b.badge:SetShown(shards ~= nil)
	if shards then
		b.count:SetText(shards)
		b.badge:SetWidth(math.max(20, (num(b.count:GetStringWidth()) or 8) + 12))
	end
end

-- The game refuses to show the orb in a fight. A window opened then, with the orb put away, gets a picture of it in its place:
-- no button, nothing to click, gone as soon as the orb itself is back.
local stand
function B.StandIn()
	local b, win = DR.button, K.win
	local on = b ~= nil and win ~= nil and win:IsShown() == true and b:IsShown() ~= true and W.InCombat() and b.words ~= nil
	if not on then
		if stand then stand:Hide() end
		return
	end
	if not stand then
		stand = CreateFrame("Frame", nil, win)
		build(stand)
		stand:SetPoint("CENTER", win, "TOP", 0, -K.IN) -- (where the orb's middle is; not hung on the orb, which is protected)
	end
	local size = K.OrbSize()
	stand:SetFrameLevel(60)
	stand:SetSize(size, size)
	B.Sized(stand, size)
	dress(stand, b.words.look, b.words.mid, b.words.shards, true)
	stand:Show()
	B.stand = stand
end

local function paint(b, plan, combat)
	local look = lookOf(plan)
	DR.Portal.Sync(look == "portal" and not plan.look and not combat)
	if look == "portal" and not plan.look and DR.Portal.Holding() then look = "held" end
	local mid = plan.pays and K.Money(plan.pays) or plan.mid or ""
	local shards = DR.IsWarlock() and call("Shards") or nil
	dress(b, look, mid, shards, combat)
	local title, sub = plan.title or "", plan.sub or ""
	if sub == DR.CREW_LINE then sub = DR.CrewLine() or sub end
	if plan.busyName and not plan.type and not plan.rider then
		local who = K.Short(plan.busyName)
		if plan.busyCaster == W.myKey then title, sub = W.Lf("Summoning %s", who), W.L["your two clickers click the portal"]
		else
			title, sub = DR.Portal.Words(who)
			if not title then title, sub = W.L["Click the portal"], W.Lf("%s is being summoned", who) end
		end
	end
	if combat and not plan.paused then sub = "|cffff8080" .. W.L["in combat"] .. "|r  " .. sub end
	b.words = { title = title, sub = sub, look = look, shards = shards, mid = mid }
	if K.OrbPainted then W.Safe("orb words", K.OrbPainted, b.words) end
end

local function theplan()
	return K.OrbPlan and K.OrbPlan() or DR.Plan()
end

---------------------------------------------------------------------------
-- Its step
---------------------------------------------------------------------------

local function planWord(plan)
	local m = plan.marks and plan.marks[1]
	if m then return "click-" .. tostring(m.kind), type(m.c) == "table" and (m.c.key or W.Key(m.c.name)) or nil end
	return plan.turnOn and "click-to-" .. plan.turnOn or plan.lead and "click-gives-the-lead" or plan.type == "click" and "click-takes-the-trade" or plan.paused and "a-fight"
		or plan.why or plan.color == "off" and "closed" or "nothing-to-do", plan.whom
end

local function apply(b, plan)
	local was = b.applied or {}
	local word, whom = planWord(plan)
	W.LogState("button.shows", word, whom, nil, "button")
	if was.type ~= plan.type or was.macrotext ~= plan.macrotext or was.clickbutton ~= plan.clickbutton then W.Crumb("secure attribute") end
	if was.type ~= plan.type then b:SetAttribute("type", plan.type) end
	if was.macrotext ~= plan.macrotext then b:SetAttribute("macrotext", plan.macrotext) end
	if was.clickbutton ~= plan.clickbutton then b:SetAttribute("clickbutton", plan.clickbutton) end
	b.applied = { type = plan.type, macrotext = plan.macrotext, clickbutton = plan.clickbutton }
	b.plan = plan
end

local READ, REST = 0.45, 0.6 -- s: the words stood that long before a click counts; a second click so soon after does nothing

-- (3.0.0) What a plan's click does and to whom, as its title says it: the summon before all else, then what is named first.
-- first: that step; all: every step the words name; nil: a click does nothing. turn: "Closed" opens, "Paused" resumes (plan.turnOn).
-- gold: "Accept 1g from Dan", the gold in that trade.
local function stepsOf(plan)
	local first, all = nil, {}
	local function names(kind, who, more)
		if type(who) ~= "string" then return end
		local id = kind .. " " .. (W.Key(who) or who) .. (more and (" " .. tostring(more)) or "")
		all[id] = true
		if kind == "cast" or not first then first = id end
	end
	if plan.lead then
		names("lead", plan.lead.name or "")
	elseif plan.run then
		first = "run " .. tostring(plan.step)
		all[first] = true
	else
		for _, m in ipairs(plan.marks or {}) do
			if m.c then names(m.kind, m.c.name, m.summoner) end
		end
		if plan.box and plan.box.c then names(plan.box.kind, plan.box.c.name) end
		-- ("Summon Dan · a moment": the words name the summon before it can go)
		local held = plan.turnHold or plan.raidHold
		if held and not first then names("cast", held.name) end
	end
	return { first = first, all = all, turn = plan.turnOn }
end

-- Is what the click would do now what the words on show said? A summon on show is that summon or nothing; of several whispers or
-- removals on show, those that are left. A click that does nothing is always right.
local function asShown(shown, plan)
	if not (plan.type or plan.lead or plan.box or plan.run) then return true end
	local was, step = shown and shown.first, stepsOf(plan).first
	if step == was then return true end
	return step ~= nil and was ~= nil and was:sub(1, 5) ~= "cast " and shown.all[step] == true
end

function B.Refresh()
	local b = DR.button
	if not b then return end
	local plan = theplan()
	if W.InCombat() then
		paint(b, b.plan or plan, true)
		return
	end
	apply(b, plan)
	local was = b.shown or {}
	b.shown = stepsOf(plan)
	if b.shown.turn ~= was.turn then state.turnAt = now() end
	paint(b, plan, false)
	B.Place()
	B.StandIn()
	local t = plan.acceptTrade -- (the right gold lies in their trade: heard once)
	if t and t == DR.trade and not t.acceptSoundPlayed and t.money >= (plan.acceptMin or 0) then
		t.acceptSoundPlayed = true
		if K.On("sounds") then W.Sound("trade") end
	end
end

W.On("PLAYER_REGEN_DISABLED", function()
	local b = DR.button
	state.fight = true
	if not b or W.InCombat() then return end
	if b.moving then B.StopDrag() end -- (let go now: in the fight the game refuses that)
	local paused = { marks = {}, paused = true, color = "off", title = W.L["Paused during combat"], sub = W.L["the button works again after the fight"] }
	apply(b, paused)
	b.shown = nil
	paint(b, paused, true)
end)
W.On("PLAYER_REGEN_ENABLED", function()
	state.fight = nil
	state.sig = nil
	B.Refresh()
end)

-- Where the last press of the mouse began: a click that opens or resumes counts only when it began on the orb, for a key never does that.
local PRESS = 5
W.On("GLOBAL_MOUSE_DOWN", function(button)
	local b = DR.button
	state.press = button == "LeftButton" and b and b:IsVisible() and W.Plain(b:IsMouseOver()) == true and now() or nil
end)
W.On("GLOBAL_MOUSE_UP", function()
	local was = state.press
	if was then W.After(0.05, function() if state.press == was then state.press = nil end end) end
end)

function B.Clicked()
	local b = DR.button
	local plan = b and b.plan
	if not plan then return end
	local t = now()
	if plan.type or plan.box then W.Log("button.clicked", planWord(plan)) end
	if plan.type == "macro" then
		for _, m in ipairs(plan.marks or {}) do
			if m.kind == "cast" then
				-- noted before the click (PreClick); the game's own events tell the rest (in
				-- the test addon's test mode its hook stands in for the cast the macro left out)
				if m.sim then hook("cast", m.c.name, m.c) end
			elseif m.kind == "kick" then
				m.c.kickedAt = t
				m.c.kicks = (m.c.kicks or 0) + 1
				if m.c.entry then
					m.c.entry.kickedAt = t
					m.c.entry.kicks = (m.c.entry.kicks or 0) + 1
				end
				if m.crew and DR.RemoveCrew then DR.RemoveCrew(m.c.name) end
			elseif m.kind == "oops" then
				call("Remove", m.c, "oops")
			elseif m.kind == "callsum" then
				-- the summoner was asked; in a raid the ask is their claim on the raider
				m.c.calledAt = t
				calls[m.summoner] = { name = m.c.name, at = t }
				if mode() == "raid" then call("Do", "CAST", m.c.name, m.summoner) end
			elseif m.kind == "raidsum" then
				raidTold[m.c.key or W.Key(m.c.name) or "?"] = t
			elseif m.kind == "callout" then
				call("MarkSummonCallout", m.c and m.c.name, t)
			elseif DR.MarkSent then
				DR.MarkSent(m.c, m.kind)
			end
		end
	end
	if plan.box and DR.OpenBox then DR.OpenBox(plan.box.c, plan.box.kind) end
	-- what was noted is not noted twice, should a second click come before the next plan
	b.plan = { marks = {}, color = plan.color, title = plan.title, sub = plan.sub, type = plan.type, paused = plan.paused }
	call("Changed")
end

local function preClick(self)
	call("ClosedClick")
	if not W.InCombat() then
		local shown, t = self.shown, now()
		local meant = state.press and t - state.press < PRESS and t - (state.turnAt or -100) >= READ
		state.press = nil
		call("SummonLook")
		B.Refresh()
		if not asShown(shown, self.plan) or t < (state.restTill or 0) then
			-- the words had only just changed under the click: it does nothing
			local p = self.plan
			apply(self, { marks = {}, color = p.color, title = p.title, sub = p.sub })
			state.emptyClick = true
			W.Log("button.clicked", "it-had-just-changed-so-nothing")
			return
		end
		if self.plan.turnOn then
			state.turning = meant and shown and shown.turn == self.plan.turnOn and self.plan.turnOn or nil
			return
		end
	end
	local plan = self.plan
	local run = plan and (plan.run or plan.lead and plan.lead.run)
	if type(run) == "function" then
		self.plan = { marks = {}, color = plan.color, title = plan.title, sub = plan.sub }
		local ok, err = pcall(run)
		if not ok then W.Error("orb step", err) end
		state.restTill = now() + (plan.run and 0.3 or 0)
		return
	end
	if not plan or plan.type ~= "macro" then return end
	local told = {}
	for _, m in ipairs(plan.marks or {}) do
		if m.kind == "cast" then
			DR.castIntent = { name = m.c.name, at = now() }
		elseif m.kind ~= "kick" and m.kind ~= "callsum" and m.kind ~= "callout" then
			told[#told + 1] = m.c -- a whisper: its echo is watched (a party/raid line has none)
		end
	end
	if #told > 0 and DR.WatchEcho then DR.WatchEcho(told) end
end

local function turnOn(what)
	state.restTill = now() + REST
	if K.TurnOn then K.TurnOn(what) end
	B.Refresh()
end

local function tooltip(self)
	local plan = self.plan or {}
	local w = self.words or {}
	local text = w.sub or ""
	if plan.say then text = text .. "\n" .. W.Lf("A click %s.", plan.say) end
	local key = not plan.turnOn and btnDB().key or nil
	if key then text = text .. "\n" .. W.Lf("Your key %s clicks it too.", key) end
	K.Tip(self, w.title ~= "" and w.title or "Warmo", text .. "\n|cffa89f8e" .. W.L["Drag to move."] .. "|r")
end

---------------------------------------------------------------------------
-- Made once, at login
---------------------------------------------------------------------------

function DR.BuildButton()
	if DR.button then return DR.button end
	if W.InCombat() then
		W.AfterCombat(DR.BuildButton)
		return nil
	end
	local b = CreateFrame("Button", "WuberDriveButton", UIParent, "SecureActionButtonTemplate")
	DR.button = b
	b:SetSize(84, 84)
	b:SetFrameStrata("HIGH")
	b:SetClampedToScreen(true)
	b:SetMovable(true)
	b:EnableMouse(true)
	b:RegisterForClicks("LeftButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetAttribute("useOnKeyDown", false)
	build(b)
	b:SetScript("OnDragStart", function() B.StartDrag() end)
	b:SetScript("OnDragStop", function() B.StopDrag() end)
	b:SetScript("PreClick", function(self, _, down)
		if down then return end -- the action is on the way up (useOnKeyDown false)
		W.Sound("click")
		local ok, err = pcall(preClick, self)
		if not ok then W.Error("drive click", err) end
	end)
	b:SetScript("PostClick", function(_, _, down)
		if down then return end
		local empty, turn = state.emptyClick, state.turning
		state.emptyClick, state.turning = nil, nil
		local ok, err = pcall(turn and turnOn or empty and B.Refresh or B.Clicked, turn)
		if not ok then W.Error("drive click", err) end
		K.Soon()
	end)
	b:SetScript("OnEnter", function(self) W.Safe("orb tip", tooltip, self) end)
	b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	b:Hide()
	B.Refresh()
	DR.ApplyBinding()
	return b
end

-- (3.0.0) With nobody left to summon: the ride that is under way, the one summoned last. "Gift ride" is promised at any point
-- of a ride, and went away with the summon.
local UNDER_WAY = { summoning = true, waiting = true, arrived = true }
local function underWay()
	local best
	for _, c in ipairs(sorted()) do
		if UNDER_WAY[c.state] and not (best and (N(c.castAt) or 0) <= (N(best.castAt) or 0)) then best = c end
	end
	return best
end

-- who waits for their summon (or for an answer), and can be skipped
local function waits(c)
	local s = c.state
	return s == "queued" or s == "invited" or s == "joined" or (s == "lead" and (c.wantsPrice or c.busy)) or false
end

-- The customer the next click is about, and what it would do to them. The third answer is true for a ride under way that the
-- next click is not about: Gift ride takes it, Skip only where nothing is lost (DR.CanSkip).
function DR.SkipTarget()
	local b = DR.button
	local plan = (b and b.plan) or DR.Plan()
	for _, m in ipairs(plan and plan.marks or {}) do
		if m.c and m.kind ~= "kick" then return m.c, m.kind end
	end
	if plan and plan.box and plan.box.c then return plan.box.c, plan.box.kind end
	-- otherwise the next one waiting who has not been summoned yet (AUD-93: sell mode only; a raid
	-- console has its own queue, and a leftover sell customer is not on it)
	if mode() == "raid" then return nil end
	for _, c in ipairs(sorted()) do
		if waits(c) then return c, c.state end
	end
	local c = underWay()
	if c then return c, c.state, true end
	return nil
end

-- (3.0.0) Everybody Skip can be about, for the driver to name one: the rides under way, the one summoned last on top, then the one the next
-- click is about, then the others who wait, as they stand on the list. Raid summons have a list of their own: there only the next
-- one. The same table every time, filled again.
local skipList = {}
function DR.SkipList()
	local list = skipList
	for i = #list, 1, -1 do list[i] = nil end
	local first = DR.SkipTarget()
	if not first then return list end
	if mode() == "raid" then
		list[1] = first
		return list
	end
	local all, there = sorted(), false
	for _, c in ipairs(all) do
		if UNDER_WAY[c.state] then
			local at = #list + 1
			while at > 1 and (N(list[at - 1].castAt) or 0) < (N(c.castAt) or 0) do
				list[at] = list[at - 1]
				at = at - 1
			end
			list[at], there = c, there or c == first
		end
	end
	if not there then list[#list + 1] = first end
	for _, c in ipairs(all) do
		if c ~= first and waits(c) then list[#list + 1] = c end
	end
	return list
end

-- Whether Skip would take the target off the list now. A ride under way is never dropped while its portal is up or its fare is
-- owed, nor by the second click of a double one that skipped the rider before.
local skippedAt
function DR.CanSkip()
	local c, _, under = DR.SkipTarget()
	if not c then return false end
	local free = c.crewRide == true or (N(call("Due", c)) or 1) <= 0
	-- (3.0.0) the next whisper is for a ride under way ("please pay"): its fare stays owed. Who is off the list is only not answered
	local listed = DR.customers[c.key] == c
	if c.state == "summoning" and (listed or mode() == "raid") then return false end
	if not under and not (listed and UNDER_WAY[c.state]) then return true end
	if skippedAt and now() - skippedAt < 2 then return false end
	return free
end

-- who (3.0.0): the rider the driver picked by name from DR.SkipList: they go as they do by a right click on their row, also while their
-- ride is under way. Without it: the one the next click is about, where DR.CanSkip lets them go.
function DR.Skip(block, who)
	local c, kind = DR.SkipTarget()
	if who and who ~= c then
		local there = false
		for _, x in ipairs(DR.SkipList()) do there = there or x == who end
		c, kind = there and who or nil, who.state
	end
	if not c or not who and not DR.CanSkip() then return nil end
	W.Log("ride.skipped", block and "by-me-and-blocked" or "by-me", c.key)
	skippedAt = now()
	if kind == "refuse" or kind == "moved" or kind == "mailpay" or (type(DR.refusals) == "table" and DR.refusals[c.key] == c)
		or (type(DR.moved) == "table" and DR.moved[c.key] == c) then
		c.told = true -- a blocked player (or one dropped for a place we left; or a rider who left owing, Drive.Mail): just not answered
		call("Changed")
		return c
	end
	if mode() == "raid" then
		-- a raider: off the raid queue (raids have no blocklist)
		call("RaidDrop", c.name, "skip")
		W.Print(W.Lf("%s is off the raid's summon list.", W.ShowName(c.name, "rider", "as")))
		call("Changed")
		return c
	end
	if block then
		call("Blacklist", c.name, "skipped and blocked by hand")
		W.Print(W.Lf("%s is skipped and blocked.", W.ShowName(c.name, "rider", "as")))
	else
		call("Do", "DROP", c.name)
		if units()[c.key] and isLeader() then W.Print(W.Lf("%s is skipped. They are still in the group: right-click their portrait to remove them.", W.ShowName(c.name, "rider", "as")))
		else W.Print(W.Lf("%s is skipped.", W.ShowName(c.name, "rider", "as"))) end
	end
	call("Changed")
	return c
end

---------------------------------------------------------------------------
-- The watch: a floating button that is wanted is always seen
---------------------------------------------------------------------------
-- the author (20 Nov): "it randomly disappears; I can only see it if I wiggle the main menu". Only
-- a new window box re-placed the floating button, so whatever left it hidden, faded, off the
-- screen or under the window stayed so. The ticker now checks it; what holds for a tick is
-- put right (out of combat; the same fault at most every 2 s).

local function crewChanged()
	state.sig = nil
	B.Refresh()
	if DR.button and state.bindActive ~= (call("Lock") == nil and call("Active") == true) then DR.ApplyBinding() end
end
W.OnLogin(function() DR.BuildButton() end)
W.Listen("DRIVE", function() B.Refresh() end)
W.Listen("RIDE", function() B.Refresh() end)
W.Listen("DRIVE_CREW", crewChanged)
W.Listen("PROVIDER", crewChanged)
W.On("DISPLAY_SIZE_CHANGED", function() state.sig = nil B.Place() end)
W.On("UI_SCALE_CHANGED", function() state.sig = nil B.Place() end)
W.On("BAG_UPDATE_DELAYED", function() if DR.button and DR.IsWarlock() then B.Refresh() end end)
