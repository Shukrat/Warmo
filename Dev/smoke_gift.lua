-- the gift beside the driver's note: both in full for a rider on Warmo (field 36), as much as 32 letters hold in the note for the others
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K, D = r.W, r.W.Kit, d.W.Kit
local A, RA = d.W.Drive.Amenity, W.Drive.Amenity
local NAMES = { [255718] = "Superior Poultice", [5] = "Cake" }
local id, many = 255718, 1
A.Now = function() if id then return id, many end end
A.Name = function(i) return NAMES[i] end
RA.Name = function(i) return NAMES[i] end
local wire = d.W.DriverList.NoteWire
local OWN = "Human here! Enjoy the ride :)"

-- the line for Wuber and Wyft
d.W.Char().driverNote = OWN
check(wire() == OWN, "a long note stays: " .. tostring(wire()))
d.W.Char().driverNote = "Enjoy the ride"
check(wire() == "Enjoy the ride - Gift", "a shorter one says there is a gift: " .. tostring(wire()))
id = 5 check(wire() == "Enjoy the ride - Gift: Cake", "and which, if it fits") id = 255718
d.W.Char().driverNote = nil
check(wire() == "Gift: Superior Poultice", "the gift alone without a note")
-- read back
local function heard(note, f36)
	local x, f = { note = note, gift = 1 }, {}
	f[36] = f36 RA.Heard(x, f) return x.note, x.gift, x.giftMany
end
for _, c in ipairs({ { "Hi - Gift: Cake", "5", "Hi", 5, 1 }, { "Hi - Gift", "5x3", "Hi", 5, 3 }, { "Gift: Cake", "5", nil, 5, 1 }, { "Hi - Gift: Cake", nil, "Hi - Gift: Cake" },
	{ "Hi", "5x99", "Hi" }, { "Hi", "x", "Hi" }, { "Hi", "99999999999", "Hi" }, { nil, "0", nil } }) do
	local n, g, m = heard(c[1], c[2])
	check(n == c[3] and g == c[4] and m == c[5], "read: " .. tostring(c[1]) .. " / " .. tostring(c[2]))
end

-- over the network
d.W.Char().driverNote = OWN
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
D.Char().learned = true
D.Open("Drive") check(D.SetOnline(true), "the driver is online")
K.Open("Ride") w:advance(150)
local function row() return select(2, next(W.drivers)) or {} end
local function drawn(k, what)
	k.trace = {} k.Draw()
	local n = 0
	for _, t in ipairs(k.trace) do for _, v in ipairs(t) do if v == what then n = n + 1 break end end end
	k.trace = nil
	return n
end
check(row().note == OWN and row().gift == 255718, "the rider hears both")
check(drawn(K, OWN) == 1 and drawn(K, "Gift: Superior Poultice") == 1, "and sees both") S.dump(r, "g_ride")
D.OpenSettings() D.SettingsState.page = 1 w:advance(1.2)
check(drawn(D, OWN) >= 1 and drawn(D, "Gift: Superior Poultice") == 1, "the driver's preview too")
check(drawn(D, "Riders on Wuber or Wyft see 32 letters at most: " .. OWN) == 1, "and what the others see") S.dump(d, "g_settings")
many = 3 w:advance(150)
check(row().giftMany == 3 and drawn(K, "Gift: 3x Superior Poultice") == 1, "how many")
d.W.Char().giftNote = false w:advance(150)
check(row().note == OWN and row().gift == nil, "switched off: the note alone")
d.W.Char().giftNote, id = nil, nil w:advance(150)
check(row().gift == nil, "no gift, none told")
-- 250 bytes hold, and what is there without the gift stays as it is
id, many = 255718, 20
local B = d.W.Mod("Net.Beacons")
local longest = 0
for _, on in ipairs({ false, (d.W.CHANNEL or ""):lower() }) do
	for n = 0, 200, 5 do
		local b = B.beaconFor(nil) b.summoner = ("S"):rep(n)
		local text = d.W.Encode("D", B.beaconArgs(b, "", on or nil))
		if n < 100 then longest = math.max(longest, #text) end
		if n == 0 then check(d.W.Split(text)[38] == "255718x20", "field 36 is the 36th") end
		if #text > 250 and n < 100 then check(false, "too long: " .. #text) end
	end
end
check(longest <= 250, "never past 250 bytes: " .. longest)
K.Open("Ride") W.RequestRide(row().key) w:advance(6) S.dump(r, "g_booked")
S.errors(w, "gift") S.done()
