-- the end of a ride with the window put away: a click on the orb clears the welcome, and the orb stays
local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Pim Pepper", "MAGE", "Ratchet", {})
w:advance(8)
local K, W, orb = d.W.Kit, d.W, d.W.Drive.button
for _, how in ipairs({ "Shrink", "Close" }) do
	K.Open("Ride") w:advance(1)
	-- a ride just paid, as the RIDE event leaves it (Kit/Ride.lua)
	K.rideEnd = { id = "x" .. how, dest = "Ratchet", driver = "Anita Lift", state = "done", paid = true }
	K[how]() w:advance(1)
	S.check(orb:IsShown() and orb.plan.step == "end", how .. ": the orb says welcome")
	d:click(orb, "LeftButton") w:advance(1)
	S.check(K.rideEnd == nil, how .. ": a click clears it")
	S.check(orb:IsShown(), how .. ": the orb is still there")
	S.check(orb.plan.step == "open", how .. ": and the next click opens the window")
	d:click(orb, "LeftButton") w:advance(1)
	S.check(K.IsShown(), how .. ": the window is open")
	K.Close() w:advance(1)
	S.check(not orb:IsShown(), how .. ": closed with no ride, the orb goes")
end
S.errors(w, "end") S.done()
