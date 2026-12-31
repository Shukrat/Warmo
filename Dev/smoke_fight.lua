-- the orb in a fight: dimmed but there in the window, also when the window is opened in the fight (then a stand-in, since the game won't show the orb)
local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
w:advance(8)
local W = d.W
local K, B, orb = W.Kit, W.Drive.Button, W.Drive.button
K.Char().learned = true
local function up() return B.stand ~= nil and B.stand:IsShown() == true end
for _, tab in ipairs({ "Ride", "Drive" }) do
	K.Open(tab) w:advance(1.2)
	w:enterCombat(d) w:advance(1.2)
	S.check(orb:IsShown() and not up() and orb.swirl:GetAlpha() >= 0.4, tab .. ", then a fight: the orb stays, " .. tostring(orb.swirl:GetAlpha()))
	S.check(K.words.title == W.L["Paused during combat"], "and says it's paused")
	w:leaveCombat(d) w:advance(1.2)
	S.check(orb.swirl:GetAlpha() ~= 0.45 and orb:IsShown(), "after it: as before")
	K.Close() w:advance(1.2)
	S.check(not orb:IsShown(), "closed: no orb")
	w:enterCombat(d) w:advance(1.2)
	S.check(not orb:IsShown() and not up(), "a fight with the window closed: nothing shows")
	K.Open(tab) w:advance(1.2)
	S.check(not orb:IsShown() and up(), tab .. " opened in the fight: the stand-in")
	local x, y = B.stand:GetCenter()
	local ox, oy = orb:GetCenter()
	S.check(math.abs(x - ox) < 0.1 and math.abs(y - oy) < 0.1 and B.stand:GetWidth() == K.OrbSize(), "in the orb's place, " .. B.stand:GetWidth())
	S.check(B.stand.swirl:GetAlpha() >= 0.4 and B.stand.count:GetText() == orb.count:GetText(), "with its portal and shards")
	K.Close() w:advance(0.2) S.check(not B.stand:IsVisible(), "closed again: gone")
	K.Open(tab) w:advance(1.2)
	w:leaveCombat(d) S.check(orb:IsShown() and not up(), "the fight's over: the orb itself, at once")
	K.Close() w:advance(1.2)
end
for _, v in ipairs(w.violations or {}) do if tostring(v):find("combat", 1, true) then S.check(false, tostring(v):sub(1, 200)) end end
S.errors(w, "fight") S.done()
