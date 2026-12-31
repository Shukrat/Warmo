-- the line under a driver's name: only for a note they wrote (or a gift), never their own name
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K, D = r.W, r.W.Kit, d.W.Kit
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
D.Char().learned = true
D.Open("Drive") check(D.SetOnline(true), "the driver is online")
K.Open("Ride") w:advance(150)
local row = select(2, next(W.drivers))
check(row ~= nil, "listed")
local function drawn(what)
	local k = K k.trace = {} k.Draw()
	local n = 0
	for _, t in ipairs(k.trace) do for _, v in ipairs(t) do if v == what then n = n + 1 break end end end
	k.trace = nil
	return n
end
local short = K.Short(row.name, "driver")
row.service, row.note = "Speedy Portals", nil
check(drawn("Speedy Portals") == 1 and drawn(short) == 0, "no note: the name they picked, and nothing under it")
S.dump(r, "n_none")
local tip
for _, b in ipairs(r.frames) do if b.key == "row" .. row.key and b:IsVisible() then tip = b end end
check(tip ~= nil, "the row can be hovered")
for _, same in ipairs({ short, row.name, "speedy portals", " Speedy Portals ", "" }) do
	row.note = same
	check(K.DriverNote(row) == nil, "only a name: '" .. same .. "'")
end
row.note = "Fast and friendly"
check(drawn("Fast and friendly") == 1, "a note is shown") S.dump(r, "n_note")
row.note = short .. " at your service"
check(K.DriverNote(row) == row.note, "a note with the name in it stays")
S.errors(w, "note") S.done()
