-- a zone on Ride: drivers under their place, a search for the zone, the bell and the asking price for a whole zone
local S = dofile("warmo/smoke.lua")
local check = S.check
S.H.SPOTS["Light's Hope Chapel"] = { mapID = 1423, x = 0.711, y = 0.486, zone = "Eastern Plaguelands", sub = "Light's Hope Chapel" }
S.H.MAPS[1423] = S.H.MAPS[1423] or { "Eastern Plaguelands", 3, 1415, { 3000, 1000, 4000, 2700 } }
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Light's Hope Chapel", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Light's Hope Chapel"), S.client(w, "Ivy Click", "ROGUE", "Light's Hope Chapel")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
w:advance(15)
local W, K = r.W, r.W.Kit
local hits, served = {}, 0
W.Listen("WATCH_HIT", function(x, n) hits[#hits + 1] = tostring(x.dest) .. " " .. tostring(n) end)
W.Listen("BOUNTY", function(kind, b, why) if kind == "mine" and not b and why == "served" then served = served + 1 end end)
local function said()
	K.trace = {} K.Draw()
	local o = {}
	for _, t in ipairs(K.trace) do for i = 1, 12 do if type(t[i]) == "string" then o[#o + 1] = t[i] end end end
	K.trace = nil
	return table.concat(o, "\n")
end
local function has(text, what) check(said():find(text, 1, true) ~= nil, what) end
local function hasnt(text, what) check(said():find(text, 1, true) == nil, what) end
local function show(t) K.ride.q, K.ride.place, K.ride.zone, K.ride.mode = t.q or "", t.place, t.zone, t.mode or "open" K.Open("Ride") w:advance(1.2) end

show({ q = "epl" }) S.dump(r, "z_empty")
has("Nobody summons in Eastern Plaguelands right now", "an empty zone says so")
hasnt("Stratholme", "and lists no places")
show({ q = "durotar" })
has("Nobody summons in Durotar right now", "a zone that is no place itself is found")
show({ q = "blasted" }) hasnt("Ask drivers", "a zone with no town or dungeon can't be asked for")
show({ place = "Eastern Plaguelands" })
check(K.ride.zone == "Eastern Plaguelands" and not K.ride.place, "a zone picked as a place is the zone's page")
w:advance(1)
for _, b in ipairs(r.frames) do if b.key == "ask" and b.fn and b:IsVisible() then b.fn() break end end
check(W.Bounty.Mine() and W.Bounty.Mine().place == "Light's Hope Chapel", "asking for the zone goes out as its town")
check(W.IsWatched("Eastern Plaguelands") and not W.IsWatched("Light's Hope Chapel") and W.IsWatchedAt("Light's Hope Chapel"), "the bell is the zone's")
W.ToggleWatch("Stratholme")

for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
d.W.Kit.Char().learned = true
d.W.Kit.Open("Drive") check(d.W.Kit.SetOnline(true), "the driver is online")
w:advance(150)
check(next(W.drivers) ~= nil, "the rider has the driver")
check(#hits == 1 and hits[1]:find("Light's Hope Chapel", 1, true) ~= nil, "the zone's bell rang once, for the place: " .. table.concat(hits, ", "))
check(served == 1 and not W.Bounty.Mine(), "the ask is served")
check(W.IsWatched("Stratholme"), "a place's own bell keeps waiting")

show({ q = "epl" }) S.dump(r, "z_search")
has("1 warlock, from", "the search counts them") has("Light's Hope Chapel", "and says where")
show({}) S.dump(r, "z_open")
has("Eastern Plaguelands", "Open now: the zone") has("Light's Hope Chapel", "and the place under it")
show({ zone = "Eastern Plaguelands" }) S.dump(r, "z_zone") has("Light's Hope Chapel", "the zone's page")
show({ mode = "all" }) has("1 warlock, from", "All places")
-- folding
local function press(key)
	for _, b in ipairs(r.frames) do if b.key == key and b.fn and b:IsVisible() then b.fn() w:advance(1.2) return end end
	check(false, "no heading " .. key)
end
show({}) press("fold" .. "open/Eastern Plaguelands/Light's Hope Chapel") S.dump(r, "z_fold_place")
has("Light's Hope Chapel", "a folded place keeps its heading") hasnt("Book", "and hides its drivers")
press("fold" .. "open/Eastern Plaguelands") S.dump(r, "z_fold_zone")
has("Eastern Plaguelands", "a folded zone keeps its heading") has("1 warlock, from", "and its count") hasnt("Light's Hope Chapel", "and hides its places")
check(not K.ride.zone and not K.ride.place, "a click on a heading opens no page")
show({ q = "epl" }) has("Book", "a search shows them, folded or not")
show({ mode = "all" }) has("Stratholme", "All places keeps its own")
press("fold" .. "all/Eastern Plaguelands") S.dump(r, "z_fold_all") hasnt("Stratholme", "the zone folds there") has("Eastern Plaguelands", "and keeps its heading")
press("fold" .. "all/Eastern Plaguelands") has("Stratholme", "and opens again")
show({}) press("fold" .. "open/Eastern Plaguelands") press("fold" .. "open/Eastern Plaguelands/Light's Hope Chapel") has("Book", "open again")
check(next(K.DB().folded) == nil, "nothing is left behind in the settings")
show({ q = "stratholme" }) has("nobody now", "Stratholme does not count them")
S.errors(w, "zone") S.done()
