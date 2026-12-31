-- a driver sees their own row on Ride: only once their beacon came back, as riders have it, and not when riders can't see them
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
w.channelCycle, w.channelSlots, w.channelLimit = true, true, 20
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K = d.W, d.W.Kit
for _, h in ipairs({ h1, h2 }) do W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
K.Char().learned = true
local function said(k)
	k.trace = {} k.Draw()
	local o = {}
	for _, t in ipairs(k.trace) do for i = 1, 14 do if type(t[i]) == "string" then o[#o + 1] = t[i] end end end
	k.trace = nil
	return "\n" .. table.concat(o, "\n") .. "\n"
end
local function me() return said(K):find("\nYou\n", 1, true) ~= nil end
K.Open("Ride") w:advance(2)
check(not me() and W.OwnRow() == nil, "not driving: not in the list")
W.Char().driverNote = "Fast and friendly"
K.Open("Drive") check(K.SetOnline(true), "the driver is online")
K.Open("Ride") r.W.Kit.Open("Ride")
check(not me(), "nothing came back yet: not in the list")
w:advance(120)
check(me(), "came back: in the list")
print("      says: " .. tostring(K.Reach().line)) S.dump(d, "o_seen")
check(said(K):find("Riders can see you", 1, true) ~= nil, "a rider asked: riders can see you")
local reach = K.Reach
K.Reach = function() return { level = "check", key = "noproof", line = "x" } end
check(me() and said(K):find("On the list, nobody else heard lately", 1, true) ~= nil, "nobody else heard: says that") K.Reach = reach
local own, row = W.OwnRow(), r.W.drivers[W.myKey]
check(row ~= nil and own ~= nil, "the rider has the row too")
for _, k in ipairs({ "dest", "price", "state", "note", "service", "badge", "queue" }) do check(own[k] == row[k], "same as the rider's: " .. k .. " = " .. tostring(own[k])) end
check(said(K):find("Fast and friendly", 1, true) ~= nil and said(K):find("\nBook\n", 1, true) == nil, "note shown, nothing to book")
check(said(r.W.Kit):find("\nYou\n", 1, true) == nil and said(r.W.Kit):find("\nBook\n", 1, true) ~= nil, "a rider sees no \"You\", and can book")
K.DB().hideAbove = 1 K.SetFare("Ratchet", 45000)
w:advance(90)
check(W.OwnRow().price == 45000 and me(), "a new fare comes back; my own filter doesn't hide me")
K.Search("ratchet") w:advance(1) K.ride.q, K.ride.place = "", "Ratchet" check(me(), "on the place's page") K.ride.place = nil
K.Search("barrens") check(me(), "in a search for the zone") S.dump(d, "o_zone") K.Search("")
W.Drive.SetPaused(true) w:advance(20)
check(me() and said(K):find("Riders see you as paused", 1, true) ~= nil, "paused: says so") S.dump(d, "o_paused")
W.Drive.SetPaused(false) w:advance(20)
K.Reach = function() return { level = "bad", key = "echo", line = "x" } end check(not me(), "riders can't see me: gone") K.Reach = reach
local hit
K.Draw() for _, b in ipairs(d.frames) do if b.key == "row" .. W.myKey and b.fn and b:IsVisible() then hit = b end end
check(hit ~= nil, "the row can be clicked") if hit then hit.fn() check(K.tab == "Drive", "and leads to Drive") end
K.Open("Ride") K.SetOnline(false) w:advance(3)
check(not me() and W.OwnRow() == nil, "stopped: gone")
S.errors(w, "own") S.done()
