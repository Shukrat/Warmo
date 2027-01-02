-- two characters of one account: each has its own place for the orb with the window, and for the minimap button
local S = dofile("warmo/smoke.lua")
local H, check = S.H, S.check
local db = { minimapAngle = 150 } -- (an account from before 1.0.6, which kept one angle for all)
local function play(name, x, y, mx, my)
	local w = H.NewWorld()
	local d = S.client(w, name, "WARLOCK", "Ratchet", { prepare = function(env) rawset(env, "WarmoDB", db) end })
	w:advance(8)
	local K, B, b, mini = d.W.Kit, d.W.Drive.Button, d.W.Drive.button, d.env.WuberMinimapButton
	K.Open("Drive") w:advance(1)
	local function at() local ox, oy = b:GetCenter() local px, py = mini:GetCenter() return ("%d %d, %d %d"):format(ox, oy, px, py) end
	local was = at()
	if x then
		B.StartDrag() b:ClearAllPoints() b:SetPoint("CENTER", d.env.UIParent, "BOTTOMLEFT", x, y) B.StopDrag() w:advance(1)
		local cx, cy = d.env.Minimap:GetCenter()
		local s = d.env.Minimap:GetEffectiveScale()
		d.env.GetCursorPosition = function() return (cx + mx) * s, (cy + my) * s end
		mini:GetScript("OnDragStart")(mini) mini:GetScript("OnUpdate")(mini, 0.1) mini:GetScript("OnDragStop")(mini) w:advance(1)
	end
	S.errors(w, name)
	return was, at()
end
local first, ann = play("Ann One", 300, 600, 50, 0)
check(first ~= ann, "Ann moves both: " .. first .. " to " .. ann)
local fresh, bob = play("Bob Two", 800, 650, 0, 50)
check(fresh == first, "Bob has neither of hers: " .. fresh)
check(play("Ann One") == ann, "Ann finds hers again") check(play("Bob Two") == bob and bob ~= ann, "and Bob his: " .. bob)
check(play("Cy Three") == first, "somebody new: as the account had it") check(db.minimapAngle == 150, "which stays")
S.done()
