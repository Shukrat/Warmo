-- Module: Drive.Portal
-- Purpose: a clicker's click on the orb, or the orb's key, clicks the summoning portal of another Warlock.
--   No addon may interact with the world, and neither may a secure button: only the game's own key binding INTERACTTARGET does. So while
--   there is a portal to click the orb's key is that binding. For the mouse, the orb lets the left button through to the world for as long
--   as the pointer is on it, and that button is the same binding for just as long. What it interacts with is what the game's soft target
--   has picked, so its reach is widened for the time being and the player's own settings come back after.
-- API: DR.Portal: P.Sync (Drive.Button: is there a portal to click), P.Holding, P.Words, P.KeyAction, P.Facts, P.Off
-- Uses: Drive.Core
-- Later: Drive.Button (DR.button, DR.ApplyBinding, B.Refresh), Kit.Shell (K.win, K.header: they lie under the orb)
-- Events: login, On PLAYER_REGEN_DISABLED, On PLAYER_REGEN_ENABLED, On PLAYER_LOGOUT, On GLOBAL_MOUSE_UP,
--   On PLAYER_SOFT_TARGET_INTERACTION, On UI_ERROR_MESSAGE
-- The game's rules: bindings, these settings and SetPassThroughButtons are all refused in a fight, so everything is put back as one starts.
--   A mouse button's binding is never changed while that button is down: the release would go to another action than the press.
local _, W = ...
W.Module("Drive.Portal", { "Drive.Core" })
local DR, K = W.Drive, W.Kit
local P = {}
DR.Portal = P

local CVARS = { SoftTargetInteract = "3", SoftTargetInteractRange = "20", SoftTargetInteractArc = "2", SoftTargetIconInteract = "1", SoftTargetIconGameObject = "1" }
local LINGER = 0.4 -- s: the key keeps its action this long after, so letting go of it does not click the orb
local REST = 1.5   -- s after a click on the orb: a second click could let go of the portal again

local wanted, on, over, reach, holding = false, false, false, "no", false
local offAt, restTill = nil, 0
local sentAt, clicked = nil, false -- a click went to the portal, when; it has stood ANSWER seconds with no word against it
local ANSWER = 0.5
local mouse = CreateFrame("Frame") -- owns the mouse button's binding; the key's belongs to the orb
local tick = CreateFrame("Frame")
tick:Hide()

local function now() return GetTime() end
local function held() return type(IsMouseButtonDown) == "function" and W.Plain(IsMouseButtonDown("LeftButton")) == true end

---------------------------------------------------------------------------
-- The player's own settings
---------------------------------------------------------------------------

local function cvarsBack()
	local old = W.db and W.db.softCVars
	if type(old) ~= "table" or W.InCombat() then return end
	for k, v in pairs(old) do pcall(SetCVar, k, v) end
	W.db.softCVars = nil
end
local function cvarsOurs()
	if not W.db or W.db.softCVars then return end
	local old = {}
	for k in pairs(CVARS) do
		local ok, v = pcall(GetCVar, k)
		v = ok and W.Str(v) or nil
		if v then old[k] = v end -- (one this client does not have is left alone)
	end
	W.db.softCVars = old -- (kept before the first change: a crash gives them back at the next login)
	for k in pairs(old) do pcall(SetCVar, k, CVARS[k]) end
end

---------------------------------------------------------------------------
-- What the game would interact with
---------------------------------------------------------------------------

-- "yes": an object; "hidden": the game does not say what; "no": nothing, or somebody
local function look()
	local ok, guid = pcall(UnitGUID, "softinteract")
	if not ok or type(guid) == "nil" then return "no" end
	guid = W.Str(guid)
	if not guid then return "hidden" end
	return guid:find("^GameObject%-") and "yes" or "no", tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end
local function channels()
	local ok, name = pcall(UnitChannelInfo, "player")
	return ok and type(name) ~= "nil"
end

-- Wuber's notes say a click on a portal shows as no cast at all in the clicker's own window. So where the channel does not show, a click
-- that the game had no error for counts as taken, until the player moves (that lets go of a portal) or the portal is gone.
local function moves()
	return type(IsPlayerMoving) == "function" and W.Plain(IsPlayerMoving()) == true
end
local function sent()
	if on and wanted and reach ~= "no" and not holding then sentAt = now() end
end
local function taken()
	if moves() then sentAt, clicked = nil, false
	elseif sentAt and now() - sentAt >= ANSWER then sentAt, clicked = nil, true end
	return clicked
end

---------------------------------------------------------------------------
-- On and off
---------------------------------------------------------------------------

local function through(yes)
	if over == yes then return end
	over = yes
	-- (the window lies under the orb: it would take the click)
	for _, f in ipairs({ DR.button or false, K.win or false, K.header or false }) do
		if f and f.SetPassThroughButtons then
			if yes then f:SetPassThroughButtons("LeftButton") else f:SetPassThroughButtons() end
		end
	end
	ClearOverrideBindings(mouse)
	if yes then SetOverrideBinding(mouse, true, "BUTTON1", "INTERACTTARGET") end
end

function P.Off()
	offAt = nil
	tick:Hide()
	if not on or W.InCombat() then return end
	through(false)
	on, reach, holding = false, "no", false
	sentAt, clicked = nil, false
	cvarsBack()
	DR.ApplyBinding()
end

local function step()
	if W.InCombat() then return end
	if not wanted then
		if offAt and now() >= offAt and not held() then P.Off() end
		if on and not held() then through(false) end
		return
	end
	local r, h = look(), taken()
	h = channels() or h
	if r ~= reach or h ~= holding then
		local key = r ~= reach
		reach, holding = r, h
		if key then DR.ApplyBinding() end
		DR.Button.Refresh()
		if not on then return end
	end
	if held() then return end
	local b = DR.button
	through(reach ~= "no" and not holding and now() >= restTill and b ~= nil and not b.moving and b:IsVisible() == true and W.Plain(b:IsMouseOver()) == true)
end
tick:SetScript("OnUpdate", function() W.Safe("orb portal", step) end)

-- Told at every paint of the orb: is there a portal of another Warlock to click?
function P.Sync(yes)
	yes = yes and K.On("orbPortal") and not W.InCombat() and type(SetOverrideBinding) == "function" or false
	if yes == wanted then return end
	wanted = yes
	if not yes then
		offAt = on and now() + LINGER or nil
		return
	end
	offAt = nil
	sentAt, clicked, holding = nil, false, false -- (the next portal)
	if on then return end
	on = true
	cvarsOurs()
	DR.ApplyBinding()
	tick:Show()
end

-- What the orb's key does now; nil: it clicks the orb. INTERACTMOUSEOVER takes what is under the pointer first, so with no portal
-- picked the key still works when the player points at it.
function P.KeyAction()
	if not on then return nil end
	return reach == "yes" and "INTERACTTARGET" or "INTERACTMOUSEOVER"
end

-- This player's click has reached the portal: the orb turns green (Drive.Button)
function P.Holding() return on and wanted and holding end

-- The orb's words for a clicker; nil: its own
function P.Words(who)
	if not (on and wanted) then return nil end
	if holding then return W.L["Holding the portal"], W.L["stay still until the summon is out"] end
	if reach == "no" then return W.L["Click the portal"], W.Lf("face it and stand close, for %s", who) end
	return W.L["Click the portal"], W.Lf("click here, for %s", who)
end

-- /warmo drive portal
function P.Facts()
	local r, id = look()
	local c = {}
	for k in pairs(CVARS) do
		local ok, v = pcall(GetCVar, k)
		c[#c + 1] = k .. "=" .. tostring(ok and W.Str(v))
	end
	table.sort(c)
	return ("portal to click %s, in reach %s, object %s, holding %s (channel %s), pointer on the orb %s, key %s; %s"):format(tostring(wanted), r, tostring(id),
		tostring(holding), tostring(channels()), tostring(over), tostring(P.KeyAction()), table.concat(c, " "))
end

W.OnLogin(cvarsBack)
W.On("PLAYER_REGEN_DISABLED", function()
	wanted = false
	P.Off()
end)
W.On("PLAYER_REGEN_ENABLED", function()
	if on then P.Off() end
	cvarsBack()
end)
W.On("PLAYER_LOGOUT", cvarsBack)
W.On("GLOBAL_MOUSE_UP", function(button)
	if over and button == "LeftButton" then
		restTill = now() + REST
		sent()
	end
end)
W.On("PLAYER_SOFT_TARGET_INTERACTION", sent) -- (the key)
W.On("UI_ERROR_MESSAGE", function() sentAt = nil end) -- ("too far away")
