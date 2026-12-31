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
S.dump(d, "drive2") S.dump(r, "ride3")
DK.Shrink() w:advance(1.2) S.dump(d, "small2") DK.Open("Drive")
local rows = DK.Riders()
for _, x in ipairs(rows) do print("row", x.name, x.stage, x.state, x.word, tostring(x.send), x.fare) end
-- (their fake game lets only two files of theirs whisper: a rule of that project, not of the game)
local said = {}
d.env.C_ChatInfo.SendChatMessage = function(...) said[#said + 1] = { ... } end
if rows[1] and type(rows[1].send) == "string" then DK.Whisper(rows[1].c, rows[1].send) w:advance(1.2) check(DK.Riders()[1].sent, "the row says Sent after the press") end
print("said:", said[1] and said[1][1], said[1] and said[1][2], said[1] and said[1][4])
-- one who only looks
local r3 = S.client(w, "Dee Looks", "PRIEST", "Orgrimmar")
w:advance(12) r3.W.Kit.Open("Ride") w:advance(40)
S.dump(d, "reach1")
do local n = DK.Looking() print("reach", DK.Reach() and DK.Reach().line, "looking", n) check(DK.Reach() ~= nil and n > 0, "says whether riders see me, and that some looked") end
for _, b in ipairs(d.frames) do if b.key == "reach" and b.fn then b.fn() break end end
w:advance(1.2) S.dump(d, "reach2")
for _, part in ipairs({ "fare", "place", "gift" }) do
	for _, b in ipairs(d.frames) do if b.key == "slot" .. part and b.fn then b.fn() break end end
	w:advance(1.2) S.dump(d, "part_" .. part)
end

-- the rest of the ride by the orb: summon, portal, landing, gold
local DR, orb, rorb = d.W.Drive, d.W.Drive.button, r.W.Drive.button
for i = 1, 3 do
	if r.W.ride.state ~= "ingroup" then break end
	d:click(orb, "LeftButton") w:advance(1.2)
	print("click", i, r.W.ride.state, "|", say(d), "|", orb.look, "| helper:", say(h1), h1.W.Drive.button.look)
end
S.dump(d, "drive_cast")
w:clickPortal(h1.W.myName) w:clickPortal(h2.W.myName) w:advance(2)
print("portal", r.W.ride.state, "| rider:", say(r), rorb.look)
check(rorb.look == "portal" or r.W.ride.summonAccepted, "the rider's orb glows purple for the summon")
RK.Shrink() w:advance(1.2) S.dump(r, "small_ride")
if not r.W.ride.summonAccepted then r:click(rorb, "LeftButton") end
w:advance(8)
print("landed", r.W.ride.state, "| rider:", say(r), rorb.look, "| driver:", say(d))
RK.Open("Ride") w:advance(1.2) S.dump(r, "ride_pay")
if not d.W.tradeOpen then r:click(rorb, "LeftButton") w:advance(1.5) end
check(d.W.tradeOpen, "a trade is open")
w:tradeMoney(r, 15000) w:advance(1.2)
print("trading | driver:", say(d), orb.plan and orb.plan.type)
check(not (orb.plan and orb.plan.type == "click"), "the orb never presses Trade")
S.dump(d, "drive_trade")
w:tradeAccept(d.player or d) w:tradeAccept(r.player or r) w:advance(3)
print("paid", r.W.ride.state, "| rider:", say(r), "| driver:", say(d))
for _, x in ipairs(DK.Riders()) do print("row", x.name, x.stage, x.state, x.word) end
S.dump(d, "drive_paid") S.dump(r, "ride_done")
-- stars from the rider, a note from the driver
local function press(c, key)
	for _, b in ipairs(c.frames) do if b.key == key and b.fn and b:IsVisible() then b.fn() c.W.Kit.Soon() w:advance(1.2) return true end end
	return false
end
check(press(r, "star4"), "the rider can give stars") w:advance(2) S.dump(r, "ride_stars")
do local avg, n = d.W.Drive.RatingSummary() check(avg == 4 and n == 1, "the driver gets them: " .. tostring(avg) .. " from " .. n) end
check(not press(r, "star5"), "once a ride")
DK.Open("Gold") w:advance(1.2) S.dump(d, "gold1")
d.W.Drive.SetNote(r.W.myName or "Bea Jones", "tips well | always")
check(DK.Note(r.W.myName) == "tips well always", "a note on a rider is kept: " .. tostring(DK.Note(r.W.myName)))
for _, b in ipairs(d.frames) do if type(b.key) == "string" and b.key:sub(1, 3) == "who" and b.fn and b:IsVisible() then b.fn() break end end
w:advance(1.2) S.dump(d, "gold2")
RK.Open("Gold") w:advance(1.2)
DK.Open("Drive")
S.errors(w, "ride")
S.done()
