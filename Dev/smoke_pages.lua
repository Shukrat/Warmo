local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local r = S.client(w, "Bea Jones", "MAGE")
w:advance(8)
for _, c in ipairs({ d, r }) do
	local K, p = c.W.Kit, c == d and "d_" or "r_"
	K.Char().learned = true
	local function look(name) w:advance(1.2) S.dump(c, p .. name) end
	for _, tab in ipairs({ "Ride", "Drive", "Crew", "Gold" }) do K.Open(tab) look(tab) S.check(K.IsShown(), p .. tab) end
	K.ride.mode = "all" K.Open("Ride") look("RideAll")
	K.ride.place = "Everlook" look("RideNobody")
	K.ride.place, K.ride.mode = nil, "open"
	for _, v in ipairs({ "add", "find" }) do K.crewView = v K.Open("Crew") look("Crew_" .. v) end
	K.OpenSettings()
	for i in ipairs(K.SettingsPages) do
		K.SettingsState.page, K.SettingsState.msg = i, "greet"
		K.SettingsState.fold = setmetatable({}, { __index = function() return true end })
		look("set_" .. i)
	end
	K.HideSettings()
	K.Shrink() look("small")
	S.check(not K.IsShown() and c.W.Drive.button:IsShown(), p .. "shrunk to the orb")
	K.Close() w:advance(1.2)
	S.check(not c.W.Drive.button:IsShown(), p .. "put away")
end
local K = d.W.Kit
K.Learn(true)
local function press(key)
	w:advance(0.4)
	for _, b in ipairs(d.frames) do if b.key == key and b.fn and b:IsVisible() then b.fn() K.Soon() return end end
	S.check(false, "no button " .. key)
end
press("go1")
for i = 1, 4 do
	w:advance(1.2) S.dump(d, "learn2_" .. i)
	local q = K.LearnPlan()
	if q and q.run then d:click(d.W.Drive.button, "LeftButton") end
end
for i = 2, 4 do press("go" .. i) w:advance(1.2) S.dump(d, "learn" .. (i + 1)) end
S.errors(w, "pages")
S.done()
