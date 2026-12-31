-- the smaller ways through: a no from the driver, sellers in chat, another class running the rides, a rider who left owing, stopping
local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K, D = r.W, r.W.Kit, d.W.Kit
D.Char().learned = true
K.Open("Ride") w:advance(1)
W.ride = { id = "x1", state = "requesting", driver = "Anita Lift", driverKey = d.W.myKey, dest = "Ratchet", price = 10000 }
W.Fire("RIDE", W.ride) w:advance(0.5)
W.ride.state, W.ride.reason = "declined", "full" W.Fire("RIDE", W.ride) w:advance(1)
S.check(K.HasCard("ride"), "a no from the driver comes with a way on")
W.ride = nil
for _, line in ipairs({ "WTS summons to Ratchet 1g pst", "Selling summon to Ratchet, 1g whisper me" }) do pcall(W.Heard.Line, line, "Zed Seller", "Player-1-00000009", "Trade - City", "trade") end
w:advance(2) print("heard", #W.Heard.List()) S.dump(r, "heard")
W.Drive.SetRunner(true) K.Open("Drive") w:advance(1.2) S.dump(r, "runner")
S.check(K.SetOnline(true) == false, "a runner without a warlock is told so")
W.Drive.SetRunner(false)
local DR = d.W.Drive
DR.leftUnpaid["cal brown"] = { key = "cal brown", name = "Cal Brown", due = 15000, at = 1 }
D.Open("Drive") w:advance(1.2) S.dump(d, "left")
D.SetOnline(false)
D.OpenSettings("Look") w:advance(1) S.dump(d, "look") print("type", d.W.Ruleset())
S.errors(w, "more") S.done()
