-- Net.Wyft: Warmo and the real Wyft find each other on Wyft's channels while Wuber's let nobody in, and use both when both work.
-- WYFT=<folder> is a clone of github.com/tidewarden/Wyft (looked for in ../tidewarden_Wyft). NO_WYFT=1: the same without Net.Wyft (nobody is found).
local S = dofile("warmo/smoke.lua")
local H, check = S.H, S.check
local DIR = os.getenv("WYFT") or "../tidewarden_Wyft"
local WITH = os.getenv("NO_WYFT") == nil
local WORDS = { "Ride", "Lift", "Road", "Trip", "Fare", "Route", "Wheel", "Lane", "Mile", "Path", "Hop", "Way" }

local function world(wuberShut)
	local w = H.NewWorld()
	w.channelCycle, w.channelSlots, w.channelLimit = true, true, 20
	if wuberShut then
		w:disableChannel("WuberNet")
		for _, x in ipairs(WORDS) do for _, r in ipairs({ "", "2", "3", "4" }) do w:disableChannel("Wuber" .. x .. "H" .. r) end end
		local join = w.joinChannel -- (and the backup channels, WuberStopH123, or those carry it)
		function w.joinChannel(me, c, name, ...)
			if type(name) == "string" and name:find("^WuberStop") or type(name) == "string" and name:find("^WyftStop") then me:disableChannel(name) end
			return join(me, c, name, ...)
		end
	end
	return w
end
local function warmo(w, name, class, spot)
	return S.client(w, name, class, spot, { shards = 14, rewrite = not WITH and function(_, file, text) return file:find("Wyft") and "" or text end or nil })
end
local function wyft(w, name, class, spot)
	local c = S.client(w, name, class, spot, { shards = 14, addons = { "Wyft" }, addonDirs = { Wyft = DIR } })
	c.Y = c.ns.Wyft
	return c
end
local function names(c, what)
	local o = {}
	for _, x in ipairs(c.player.channels) do if x.name:find("^" .. what) and not x.name:find("Stop") and not x.deaf then o[#o + 1] = x.name end end
	return table.concat(o, " ")
end
local function crewOf(w, d, make)
	local h = { make(w, "Hal Click", "PRIEST", "Ratchet"), make(w, "Ivy Click", "ROGUE", "Ratchet") }
	w:advance(15)
	local D = (d.W or d.Y).Drive
	for _, c in ipairs(h) do D.OfferCrew((c.W or c.Y).myName) end
	w:advance(5)
	for _, c in ipairs(h) do (c.W or c.Y).Drive.AnswerOffer("Anita Lift", true) end
	w:advance(4)
	for _, c in ipairs(h) do d.env.C_PartyInfo.InviteUnit((c.W or c.Y).myName) w:advance(3) end
end
local function found(w, r, key, most)
	local W = r.W or r.Y
	for i = 1, most do
		w:advance(1)
		if W.drivers[key] then return i end
	end
end
local function online(d)
	d.W.Kit.Char().learned = true
	d.W.Kit.Open("Drive")
	return d.W.Kit.SetOnline(true)
end

do -- a driver on Warmo, a rider on Wyft
	local w = world(true)
	local d = warmo(w, "Anita Lift", "WARLOCK", "Ratchet")
	crewOf(w, d, warmo)
	check(online(d), "Wuber's channels shut: the Warmo driver is online")
	w:advance(90)
	w:advance(90)
	local see = d.W.Kit.Reach()
	check(see ~= nil and (see.key == "wyft") == WITH, "the Drive tab says: " .. tostring(see and see.line))
	check((d.W.OwnRow() ~= nil) == WITH, "their own row came back over Wyft's channel")
	print("      driver in:", names(d, "Wuber"), "/", names(d, "Wyft"))
	local r = wyft(w, "Wy Rider", "MAGE", "Orgrimmar")
	w:advance(15) r.Y.UI.Show("home")
	local at = found(w, r, d.W.myKey, 120)
	print("      rider in:", names(r, "Wuber"), "/", names(r, "Wyft"))
	check((at ~= nil) == WITH, "a Wyft rider finds the Warmo driver: " .. tostring(at) .. " s")
	if at then
		check(r.Y.RequestRide(d.W.myKey) ~= nil, "and books")
		w:advance(8)
		check(next(d.W.Drive.customers) ~= nil and r.Y.ride ~= nil and r.Y.ride.state ~= "requesting", "the driver took it: " .. tostring(r.Y.ride and r.Y.ride.state))
	end
	S.errors(w, "Warmo drives")
end
do -- a driver on Wyft, a rider on Warmo
	local w = world(true)
	local d = wyft(w, "Anita Lift", "WARLOCK", "Ratchet")
	crewOf(w, d, wyft)
	d.Y.Drive.SetPrice(15000)
	d.Y.Drive.SetOpen(true)
	w:advance(90)
	check(d.Y.Drive.IsOpen(), "the Wyft driver is open, in: " .. names(d, "Wuber") .. " / " .. names(d, "Wyft"))
	local r = warmo(w, "Wa Rider", "MAGE", "Orgrimmar")
	w:advance(15) r.W.Kit.Open("Ride")
	local at = found(w, r, d.Y.myKey, 120)
	print("      rider in:", names(r, "Wuber"), "/", names(r, "Wyft"))
	check((at ~= nil) == WITH, "a Warmo rider finds the Wyft driver: " .. tostring(at) .. " s")
	if at then
		check(r.W.RequestRide(d.Y.myKey) ~= nil, "and books")
		w:advance(8)
		check(r.W.ride ~= nil and r.W.ride.state ~= "requesting", "the driver took it: " .. tostring(r.W.ride and r.W.ride.state))
	end
	S.errors(w, "Wyft drives")
end
if WITH then -- everything works: both at once; a locked name; leaving
	local w = world(false)
	w:disableChannel("WyftRideH")
	local d = warmo(w, "Anita Lift", "WARLOCK", "Ratchet")
	crewOf(w, d, warmo)
	online(d)
	w:advance(90)
	check(names(d, "Wuber"):find("WuberRideH") ~= nil, "both work: on Wuber's first name")
	check(names(d, "Wyft") == "WyftLiftH", "WyftRideH refuses: on the next one (" .. names(d, "Wyft") .. ")")
	local C = d.W.Mod("Net.Channels")
	check(d.W.CHANNEL == "WuberRideH" and C.aliveFor("WuberRideH"), "its own channel is none the worse")
	local wu, r = warmo(w, "Wa Rider", "MAGE", "Orgrimmar"), wyft(w, "Wy Rider", "MAGE", "Orgrimmar")
	w:advance(15) wu.W.Kit.Open("Ride") r.Y.UI.Show("home")
	check(found(w, wu, d.W.myKey, 60) ~= nil and found(w, r, d.W.myKey, 60) ~= nil, "riders of both find the driver")
	-- (what goes out in a minute, both channels together)
	local send, n, most, log = d.env.C_ChatInfo.SendAddonMessage, 0, 0, {}
	d.env.C_ChatInfo.SendAddonMessage = function(p, t, chan, ...)
		if chan == "CHANNEL" then log[#log + 1] = w.time end
		return send(p, t, chan, ...)
	end
	for i = 1, 40 do d.W.Kit.SetFare("Ratchet", 15000 + i * 100) w:advance(3) end
	for i = 1, #log do n = 0 for j = i, #log do if log[j] - log[i] < 60 then n = n + 1 end end most = math.max(most, n) end
	check(most <= 10, "a driver who changes the fare all the time: " .. most .. " channel messages a minute at most, copies and tests included")
	w:advance(100)
	local fare = d.W.drivers and r.Y.drivers[d.W.myKey] and r.Y.drivers[d.W.myKey].price
	check(fare == 19000, "and the Wyft rider ends with the last fare: " .. tostring(fare))
	d.W.Kit.SetOnline(false) w:advance(5)
	check(r.Y.drivers[d.W.myKey] == nil, "closed: gone from the Wyft rider's list")
	d.W.Kit.Close() w:advance(400)
	check(names(d, "Wyft") == "", "window closed: Wyft's channel is left (" .. names(d, "Wyft") .. ")")
	S.errors(w, "both")
end
S.done()
