-- after the landing nothing of Warmo stays on the rider's screen: whole rides in the fake game, each ended another way
local S = dofile("warmo/smoke.lua")
local H, check = S.H, S.check

local function ride(fare, before)
	local w = H.NewWorld()
	local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
	local h1, h2 = S.client(w, "Hal Click", "PRIEST"), S.client(w, "Ivy Click", "ROGUE")
	local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
	w:advance(15)
	for _, c in ipairs(w.clients) do c.W.Kit.Char().learned = true end
	for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end w:advance(5)
	for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end w:advance(4)
	for _, h in ipairs({ h1, h2 }) do d.env.C_PartyInfo.InviteUnit(h.W.myName) w:advance(3) end
	w:advance(5)
	local DK, K = d.W.Kit, r.W.Kit
	DK.Open("Drive") w:advance(1.2) DK.SetFare("Ratchet", fare) DK.SetOnline(true) w:advance(20)
	K.Open("Ride") w:advance(25)
	check(r.W.RequestRide(d.W.myKey) ~= nil, "booked") w:advance(15)
	for _ = 1, 4 do if r.W.ride.state ~= "ingroup" then break end d:click(d.W.Drive.button, "LeftButton") w:advance(1.2) end
	w:clickPortal(h1.W.myName) w:clickPortal(h2.W.myName) w:advance(2)
	check(r.W.ride.state == "portal" and K.IsShown(), "the summon is there, the window still open: " .. r.W.ride.state)
	if before then before(K) end
	if not r.W.ride.summonAccepted then r.env.C_SummonInfo.ConfirmSummon() end
	w:advance(10)
	return w, d, r, K, r.W.Drive.button
end
local function pay(w, d, r)
	if not d.W.tradeOpen then r:click(r.W.Drive.button, "LeftButton") w:advance(1.5) end
	w:tradeMoney(r, 15000) w:advance(1.2)
	w:tradeAccept(d.player or d) w:tradeAccept(r.player or r) w:advance(3)
end
local function press(w, c, key)
	for _, b in ipairs(c.frames) do if b.key == key and b.fn and b:IsVisible() then b.fn() c.W.Kit.Soon() w:advance(1) return true end end
	return false
end

-- paid, and nothing more done
local w, d, r, K, orb = ride(15000)
check(not K.IsShown() and orb:IsShown() and orb.plan.title:find("Pay") ~= nil, "landed: the window is gone, the orb asks for the fare: " .. tostring(orb.plan.title))
pay(w, d, r)
check(r.W.ride.state == "done" and orb:IsShown() and orb.plan.step == "rate" and not K.IsShown(), "paid: the welcome, and a click to rate")
w:advance(12)
check(not orb:IsShown() and not K.IsShown() and K.View() == "off" and K.rideEnd == nil, "ten seconds later nothing is left")
check(d.W.Kit.IsShown() and d.W.Drive.button:IsShown(), "the driver keeps theirs")
K.Open() w:advance(1) check(K.IsShown() and not K.Riding(), "and it opens as ever, to find a ride") w:advance(60) check(K.IsShown(), "and stays")
S.errors(w, "paid")

-- shrunk on the way, rated at the end
w, d, r, K, orb = ride(15000, function(k) k.Shrink() end)
pay(w, d, r)
r:click(orb, "LeftButton") w:advance(1)
check(K.IsShown() and K.rideEnd ~= nil, "the click opens the page with the stars") w:advance(12) check(K.IsShown(), "which waits a little longer")
K.win.IsMouseOver = function() return true end
check(press(w, r, "star5") and r.W.ride.rated, "rated") w:advance(6) check(K.IsShown(), "not under the mouse")
K.win.IsMouseOver = nil w:advance(3)
check(not K.IsShown() and not orb:IsShown(), "then it goes, shrunk before or not")
S.errors(w, "rated")

-- Done, and another tab
w, d, r, K, orb = ride(15000)
pay(w, d, r)
K.Open("Ride") w:advance(1) check(K.rideEnd ~= nil and press(w, r, "done"), "Done is there") check(not K.IsShown() and not orb:IsShown(), "and puts it all away at once")
S.errors(w, "done")

-- the window on another page when the ride is over: left alone
w, d, r, K, orb = ride(15000)
pay(w, d, r) K.Open("Gold") w:advance(15)
check(K.IsShown() and K.tab == "Gold" and K.rideEnd == nil, "somebody who looks at Gold keeps it")
S.errors(w, "gold")

-- not paid, and the group is gone: the engine ends the ride, and the orb goes with it, without a welcome
w, d, r, K, orb = ride(15000)
if r.W.tradeOpen then r.env.CloseTrade() w:advance(1) end
r.W.LeaveGroup() w:advance(75)
check(not orb:IsShown() and not K.IsShown() and not r.W.RideActive(), "out of the group, not paid: gone too")
S.errors(w, "not paid")

-- the X under the shrunk orb: put away while riding and while driving, back when there is something to click
w = H.NewWorld()
d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST"), S.client(w, "Ivy Click", "ROGUE")
r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
for _, c in ipairs(w.clients) do c.W.Kit.Char().learned = true end
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end w:advance(4)
for _, h in ipairs({ h1, h2 }) do d.env.C_PartyInfo.InviteUnit(h.W.myName) w:advance(3) end w:advance(5)
local DK, dorb = d.W.Kit, d.W.Drive.button
K, orb = r.W.Kit, r.W.Drive.button
DK.Open("Drive") w:advance(1.2) DK.SetFare("Ratchet", 15000) DK.SetOnline(true) w:advance(20)
DK.Shrink() w:advance(1.2) S.dump(d, "small_x")
check(dorb:IsShown() and press(w, d, "away"), "a driver's orb has the X") w:advance(20)
check(not dorb:IsShown() and d.W.Drive.IsOpen() and not d.W.Drive.IsPaused(), "put away, and still driving")
K.Open("Ride") w:advance(25) check(r.W.RequestRide(d.W.myKey) ~= nil, "a rider books") K.Shrink() w:advance(0.5)
check(orb:IsShown() and press(w, r, "away") and not orb:IsShown() and r.W.RideActive(), "the rider puts theirs away, the ride goes on")
w:advance(14) check(dorb:IsShown() and DK.words.look == "click", "the driver's is back for the summon: " .. tostring(DK.words.title))
for _ = 1, 4 do if r.W.ride.state ~= "ingroup" then break end d:click(dorb, "LeftButton") w:advance(1.2) end
w:clickPortal(h1.W.myName) w:clickPortal(h2.W.myName) w:advance(2)
check(orb:IsShown() and orb.look == "portal", "the rider's is back to accept it")
check(press(w, r, "away") and not orb:IsShown(), "away again") w:advance(5) check(not orb:IsShown(), "the same thing to click doesn't bring it back")
r.env.C_SummonInfo.ConfirmSummon() w:advance(10)
if not d.W.tradeOpen then check(orb:IsShown(), "the fare does: " .. tostring(K.words.title)) end
K.Hide() w:advance(1) check(not orb:IsShown(), "and can be put away too") K.Open() w:advance(1) check(orb:IsShown() and K.RideDue() ~= nil, "the window has it still")
K.Close() w:advance(1) check(orb:IsShown(), "closing the window leaves the orb, as before")
DK.Hide() w:advance(1) DK.Toggle() w:advance(1) check(DK.IsShown() and dorb:IsShown(), "the minimap button brings a driver's back")
S.errors(w, "put away")

-- a summon nobody booked here
w = H.NewWorld()
d = S.client(w, "Otto Other", "WARLOCK", "Ratchet", {})
r = S.client(w, "Pim Pepper", "MAGE", "Orgrimmar", {})
w:advance(8) K, orb = r.W.Kit, r.W.Drive.button
for _, how in ipairs({ "Open", "Shrink" }) do
	K.Open("Ride") K[how]() w:advance(1) check(orb:IsShown(), how .. ": there")
	r.env.C_SummonInfo.ConfirmSummon() w:advance(5)
	check(not orb:IsShown() and not K.IsShown(), how .. ": a summon taken puts it away")
end
S.errors(w, "another's") S.done()
