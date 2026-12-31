-- the first riders' channels refuse (full), and refused names stay in the game's list until a logout: a driver gets into a later one, or is told to
-- log out, and that helps even while the same names still refuse
local S = dofile("warmo/smoke.lua")
local check = S.check
local WORDS = { "Ride", "Lift", "Road", "Trip", "Fare", "Route", "Wheel", "Lane", "Mile", "Path", "Hop", "Way" }
local function run(refuse, own) -- refuse: how many names refuse; own: how many channels of the player's
	local w = S.H.NewWorld()
	w.channelCycle, w.channelSlots, w.channelLimit, w.refusedStays = true, true, 20, true
	for i = 1, refuse do w:disableChannel("Wuber" .. WORDS[i] .. "H") end
	local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
	local h = { S.client(w, "Hal Click", "PRIEST", "Ratchet"), S.client(w, "Ivy Click", "ROGUE", "Ratchet") }
	local t = { w = w, d = d }
	local function mine() while #d.player.channels < own do d.env.JoinTemporaryChannel("Mine" .. #d.player.channels) end end
	mine() w:advance(15)
	for _, c in ipairs(h) do d.W.Drive.OfferCrew(c.W.myName) end w:advance(5)
	for _, c in ipairs(h) do c.W.Drive.AnswerOffer("Anita Lift", true) end w:advance(4)
	d.W.Kit.Char().learned = true
	local function online() d.W.Kit.Open("Drive") d.W.Kit.SetOnline(true) end
	online()
	function t.relog()
		local saved = w:logout(d) saved.Wuber = d.env.WarmoDB w:advance(20) -- (the fake game only knows WuberDB; Warmo copies that)
		d.player.channels = {}
		d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14, saved = saved }) t.d = d
		mine() w:advance(20) online()
	end
	function t.on() return d.W.OnNetwork() and d.W.CHANNEL or nil end
	function t.say()
		local s, o = d.W.Kit.Reach() or {}, {}
		for _, c in ipairs(d.player.channels) do if c.name:find("^W[uy]") then o[#o + 1] = c.name .. (c.deaf and "(x)" or "") end end
		return tostring(s.line) .. " / " .. tostring(s.todo) .. " [" .. #d.player.channels .. ": " .. table.concat(o, " ") .. "]"
	end
	return t
end
for own = 5, 8 do
	local t = run(4, own) t.w:advance(120)
	check(t.on() == "WuberFareH", "four names refuse, " .. #t.d.player.channels .. " channels in all: in the fifth (" .. tostring(t.on()) .. ") " .. t.say())
	S.errors(t.w, "four refuse")
end
do
	local t = run(6, 5) t.w:advance(120)
	local s = t.d.W.Kit.Reach()
	check(t.on() == nil and s.key == "wyft" and s.todo:find("Log out to the character screen", 1, true) ~= nil, "six refuse: " .. t.say())
	t.relog() t.w:advance(150)
	check(t.on() ~= nil, "logged out and in, the same six still refuse: " .. tostring(t.on()) .. " " .. t.say())
	S.errors(t.w, "six refuse")
	t = run(6, 5) t.w:advance(120)
	t.w.disabledChannels = {} t.relog() t.w:advance(400)
	check(t.on() == "WuberRideH", "logged out and in, and they let players in again: back on the first (" .. tostring(t.on()) .. ") " .. t.say())
	S.errors(t.w, "opened again")
end
S.done()
