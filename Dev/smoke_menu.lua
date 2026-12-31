-- one whole ride between two players in the fake game, by the orb and the windows of both
local S = dofile("warmo/smoke.lua")
local H, check = S.H, S.check
local w = H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST"), S.client(w, "Ivy Click", "ROGUE")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
local r2 = S.client(w, "Cal Brown", "HUNTER", "Orgrimmar")
w:advance(15)
for _, c in ipairs(w.clients) do c.W.Kit.Char().learned = true end
local DK, RK = d.W.Kit, r.W.Kit
local function say(c) local x = c.W.Kit.words or {} return tostring(x.title) .. " / " .. tostring(x.sub) end
-- the crew
DK.Open("Crew")
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName or h.name) end
w:advance(5)
check(h1.W.Kit.HasCard("offer"), "the crew offer comes up as a card")
S.dump(h1, "offer")
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
DK.crewView = "mine" DK.Open("Crew") w:advance(1.5)
S.dump(d, "crew1")
for _, h in ipairs({ h1, h2 }) do d.env.C_PartyInfo.InviteUnit(h.W.myName) w:advance(3) end
w:advance(5)
S.dump(d, "crew2") h1.W.Kit.Open("Crew") w:advance(1.2) S.dump(h1, "helping")
print("crew here", d.W.Drive.CrewHere())
-- online
DK.Open("Drive") w:advance(1.2)
DK.SetFare("Ratchet", 15000)
check(DK.SetOnline(true), "goes online")
w:advance(20)
print("driver:", say(d))
RK.Open("Ride") w:advance(25) S.dump(r, "ride1")
local key = d.W.myKey
check(r.W.drivers[key] ~= nil, "the rider sees the driver")
RK.ShowDriver(key) w:advance(1.2) S.dump(r, "ride2")
local rd = r.W.RequestRide(key)
check(rd ~= nil, "booked")
r2.W.Kit.Open("Ride") w:advance(4)
r2.W.RequestRide(key)
for i = 1, 10 do
	w:advance(1.5)
	print(i, r.W.ride and r.W.ride.state, "| rider:", say(r), "| driver:", say(d))
end
do -- a rider's row opens
	for _, b in ipairs(d.frames) do if type(b.key) == "string" and b.key:sub(1, 5) == "rider" and b.fn and b:IsVisible() then b.fn() break end end
	w:advance(1.2) S.dump(d, "rowmenu")
	local n = 0
	for _, b in ipairs(d.frames) do if type(b.key) == "string" and b.key:sub(1, 4) == "more" and b:IsVisible() then n = n + 1 if b.key:find("^moreNot a rider") then b.fn() end end end
	check(n >= 4, "a rider's row has its extra buttons (" .. n .. ")")
	w:advance(1) check(#DK.Riders() == 1, "not a rider: off the list")
	r.W.Drive.RaidHere()
end
S.dump(d, "drive2") S.dump(r, "ride3")
S.errors(w,"menu") S.done()
