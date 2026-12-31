-- the clicker's orb clicks the portal: the key, the mouse button and the game's settings, on and back
local S = dofile("warmo/smoke.lua")
local H, check = S.H, S.check
H.KNOWN_EVENTS.PLAYER_SOFT_TARGET_INTERACTION = true -- (in the game's own list, not in theirs)
local w = H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST"), S.client(w, "Ivy Click", "ROGUE")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
for _, c in ipairs(w.clients) do c.W.Kit.Char().learned = true end
-- what the fake game lacks
local e, soft, down, ov, pass, late = h1.env, nil, false, {}, {}, {}
local function no(what) if h1.player.combat then late[#late + 1] = what end end
local clear = e.ClearOverrideBindings
e.ClearOverrideBindings = function(o) no("clear") ov[o] = nil clear(o) end
e.SetOverrideBinding = function(o, _, k, a) no("bind") ov[o] = ov[o] or {} ov[o][k] = a end
e.IsMouseButtonDown = function() return down end
local guid = e.UnitGUID
e.UnitGUID = function(u) if u == "softinteract" then return soft end return guid(u) end
for k, v in pairs({ SoftTargetInteract = "1", SoftTargetInteractRange = "10", SoftTargetInteractArc = "0", SoftTargetIconInteract = "0", SoftTargetIconGameObject = "0" }) do w.cvars[k] = v h1.cvars[k] = v end
local function bound(k) for _, t in pairs(ov) do if t[k] then return t[k] end end end
local function mine() return h1.cvars.SoftTargetInteract == "1" and h1.cvars.SoftTargetInteractRange == "10" and h1.W.db.softCVars == nil end
local orb, DR = h1.W.Drive.button, h1.W.Drive
local function spy(f, n) f.SetPassThroughButtons = function(_, b) no("pass") pass[n] = b end end
h1.W.Kit.Open("Crew") spy(orb, "orb") spy(h1.W.Kit.win, "win") spy(h1.W.Kit.header, "header")
local PORTAL, NPC = "GameObject-0-1-1-2-36727-0000AA", "Creature-0-1-1-2-1234-0000AA"

for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
for _, h in ipairs({ h1, h2 }) do d.env.C_PartyInfo.InviteUnit(h.W.myName) w:advance(3) end
d.W.Kit.Open("Drive") d.W.Kit.SetFare("Ratchet", 15000) d.W.Kit.SetOnline(true) w:advance(20)
r.W.Kit.Open("Ride") w:advance(25) r.W.RequestRide(d.W.myKey) w:advance(15)
DR.SetKey("F5")
h1.mouseOver = orb w:advance(1)
check(bound("F5") == nil and not bound("BUTTON1") and mine(), "no portal: nothing touched, also with the pointer on the orb")
for _ = 1, 3 do if r.W.ride.state == "ingroup" then d:click(d.W.Drive.button, "LeftButton") w:advance(1.2) end end
w:advance(4)
local function say() return h1.W.Kit.words.title .. " / " .. h1.W.Kit.words.sub end
print(say())
check(bound("F5") == "INTERACTMOUSEOVER" and h1.cvars.SoftTargetInteract == "3", "a portal is up: the key interacts, the reach is widened")
check(not bound("BUTTON1") and not pass.orb, "out of reach: the mouse button is left alone")
soft = NPC w:advance(.3) check(not bound("BUTTON1") and bound("F5") == "INTERACTMOUSEOVER", "somebody in front: not talked to")
down = true soft = PORTAL w:advance(.3) check(not bound("BUTTON1"), "button held: its binding waits")
down = false w:advance(.3) print(say())
check(bound("F5") == "INTERACTTARGET" and bound("BUTTON1") == "INTERACTTARGET", "in front of the portal: key and mouse button click it")
check(pass.orb == "LeftButton" and pass.win == "LeftButton" and pass.header == "LeftButton", "the click goes through the orb and the window")
h1.mouseOver = nil w:advance(.3) check(not bound("BUTTON1") and not pass.orb and not pass.win, "pointer off the orb: the mouse is as before")
h1.mouseOver = orb w:advance(.3) check(bound("BUTTON1") ~= nil, "and on it again")
h1:fire("GLOBAL_MOUSE_UP", "LeftButton") w:advance(.3) check(not bound("BUTTON1"), "after a click: no second one at once")
-- the click with no channel to see, as Wuber's notes have it
check(orb.look == "portal", "clicked, no answer yet: still purple")
w:advance(1) check(orb.look == "held", "no error from the game: green")
h1.env.IsPlayerMoving = function() return true end w:advance(.3) check(orb.look == "portal", "moved: purple again")
h1.env.IsPlayerMoving = function() return false end
h1:fire("PLAYER_SOFT_TARGET_INTERACTION") h1:fire("UI_ERROR_MESSAGE", 1, "Too far away") w:advance(1) check(orb.look == "portal", "the key, too far away: stays purple")
h1:fire("PLAYER_SOFT_TARGET_INTERACTION") w:advance(1) check(orb.look == "held", "the key, taken: green")
h1.env.IsPlayerMoving = function() return true end w:advance(.3) h1.env.IsPlayerMoving = function() return false end
w:clickPortal(h1) w:advance(2) print(say()) check(orb.look == "held", "a channel to see: green")
check(not bound("BUTTON1") and h1.W.Kit.words.title == "Holding the portal", "holding it: a click can't let go of it")
print(DR.Portal.Facts())
w:clickPortal(h2) w:advance(3)
check(bound("F5") == nil and not bound("BUTTON1") and mine(), "summon out: key, mouse and settings are back")
check(orb.look ~= "held", "and the orb is no longer green")
-- a fight in the middle
DR.Portal.Sync(true) w:advance(.3) check(bound("BUTTON1") ~= nil or bound("F5") ~= nil, "on once more")
h1:fire("PLAYER_REGEN_DISABLED") h1.player.combat = true w:advance(1)
check(not bound("F5") and not bound("BUTTON1") and not pass.orb and mine() and #late == 0, "a fight starts: everything is back before the game locks it " .. table.concat(late, ","))
h1.player.combat = false h1:fire("PLAYER_REGEN_ENABLED") w:advance(1)
h1.W.Kit.DB().orbPortal = false DR.Portal.Sync(true) w:advance(.3) check(not bound("F5") and mine(), "switched off: nothing touched")
S.errors(w, "portal")
S.done()
