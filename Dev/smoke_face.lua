-- the picture a driver picks and their rank: picked in Settings, sent in the beacon, drawn in the rider's list
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K, D = r.W, r.W.Kit, d.W.Kit
local function pics(k)
	k.trace = {} k.Draw()
	local o = {}
	for _, t in ipairs(k.trace) do if t[1] == "pic" then o[t[7]] = true end end
	k.trace = nil
	return o
end
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
D.Char().learned = true
D.Open("Drive") check(D.SetOnline(true), "the driver is online")
K.Open("Ride") w:advance(150)
local _, row = next(W.drivers)
check(row ~= nil and K.Badge(row.badge) == nil, "listed, no picture picked")
local p = pics(K) check(not p.badge_bolt and p.slot, "a letter for who picked none")

D.OpenSettings() D.SettingsState.page = 1 w:advance(1.2)
local hit
for _, b in ipairs(d.frames) do if b.key == "faceskull" and b.fn and b:IsVisible() then hit = b end end
check(hit ~= nil, "the picker is there")
if hit then hit.fn() end
w:advance(1.2)
check(d.W.Char().badge == "skull", "picked") S.dump(d, "f_settings")
d.W.Char().rank = { n = 60, seen = {}, good = { n = 60 } }
w:advance(150)
row = select(2, next(W.drivers))
check(row and row.badge == "skull", "the rider hears of it")
check(pics(K).badge_skull, "and sees it in the list")
row.rank = 60 -- (the count itself is Wuber's own business: Net.Counts)
p = pics(K) check(p.rank_3, "with the medal for 60 summons") S.dump(r, "f_ride")
check(select(2, K.Rank(60)) == "Black Cab, 60 summons", "in words") check(K.Rank(3) == nil and K.Rank(nil) == nil, "no medal for a Learner")
row.badge = "nonsense" check(not pics(K).badge_nonsense, "an unknown picture is a letter")
-- art for every id
for _, b in ipairs(W.BADGES) do local f = io.open("Wuber/Media/kit/badge_" .. b.id .. ".tga") check(f ~= nil, "art: " .. b.id) if f then f:close() end end
for i = 2, #W.RANKS do local f = io.open("Wuber/Media/kit/rank_" .. i .. ".tga") if not f then check(false, "art: rank " .. i) else f:close() end end
row.badge = "skull"
W.RequestRide(row.key) w:advance(6) S.dump(r, "f_booked")
S.errors(w, "face") S.done()
