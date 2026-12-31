-- drivers with the same fare and wait: each rider has their own steady order, and no name is first for everybody
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet")
local riders = {}
for _, n in ipairs({ "Bea Jones", "Cole Marsh", "Dot Finch", "Egon Pike", "Fay Lund", "Gus Reed" }) do riders[#riders + 1] = S.client(w, n, "MAGE", "Orgrimmar") end
w:advance(15)
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
d.W.Kit.Char().learned = true
d.W.Kit.Open("Drive") check(d.W.Kit.SetOnline(true), "the driver is online")
for _, r in ipairs(riders) do r.W.Kit.Open("Ride") end
w:advance(150)
local NAMES = { "Aaron Abel", "Mona Mist", "Zed Zyx", "Zora Zz" }
local function order(r)
	local K, at, out = r.W.Kit, {}, {}
	K.trace = {} K.Draw()
	for i, t in ipairs(K.trace) do for _, v in ipairs(t) do for _, n in ipairs(NAMES) do if v == n and not at[n] then at[n] = i out[#out + 1] = n end end end end
	K.trace = nil
	return out
end
local function fill(r, cheap)
	local real = r.W.drivers[d.W.myKey]
	for _, n in ipairs(NAMES) do
		local c = {} for k, v in pairs(real) do c[k] = v end
		c.key, c.name, c.service, c.price, c.queue, c.note = r.W.Key(n), n, n, n == cheap and 10000 or 20000, 0, nil
		r.W.drivers[c.key] = c
	end
end
local first, seen, kinds = {}, {}, 0
for _, r in ipairs(riders) do
	check(r.W.drivers[d.W.myKey] ~= nil, r.W.myName .. " has the driver")
	fill(r)
	local a = order(r) local one = table.concat(a, ", ")
	check(#a == #NAMES, "all listed: " .. one)
	check(one == table.concat(order(r), ", "), "the same at the next look")
	first[a[1]] = true
	if not seen[one] then seen[one], kinds = true, kinds + 1 end
	fill(r, "Zora Zz")
	check(order(r)[1] == "Zora Zz", "a lower fare still goes first")
end
local n = 0 for _ in pairs(first) do n = n + 1 end
check(n > 1 and kinds > 1, n .. " different drivers come first, " .. kinds .. " different orders among " .. #riders .. " riders")
-- spread over many riders
local E, count = riders[1].W.EvenNumber, {}
for i = 1, 4000 do
	local best, who
	for _, x in ipairs(NAMES) do local v = E("rider" .. i .. "|" .. riders[1].W.Key(x)) if not best or v < best then best, who = v, x end end
	count[who] = (count[who] or 0) + 1
end
for _, x in ipairs(NAMES) do check(count[x] > 850 and count[x] < 1150, x .. " is first for " .. count[x] .. " of 4000 riders") end
S.errors(w, "order")
S.done()
