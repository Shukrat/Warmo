-- your own characters, several places at once, Wuber Hour, guild rides, the alert on a second account
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local lock = S.client(w, "Lou Dark", "WARLOCK", "Orgrimmar", { shards = 9 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST"), S.client(w, "Ivy Click", "ROGUE")
local r = S.client(w, "Bea Jones", "MAGE", "Orgrimmar")
local alt = S.client(w, "Second Screen", "DRUID", "Orgrimmar")
w:player(d.W.myName).guild, w:player(r.W.myName).guild = "Fel Cabs", "Fel Cabs"
w:advance(15)
for _, c in ipairs(w.clients) do c.W.Kit.Char().learned = true end
local K, DR = d.W.Kit, d.W.Drive
local function press(c, key)
	for _, b in ipairs(c.frames) do if b.key == key and b.fn and b:IsVisible() then b.fn() c.W.Kit.Soon() w:advance(1.2) return true end end
	check(false, "no button " .. key)
end
for _, h in ipairs({ lock, h1, h2 }) do DR.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ lock, h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
for _, h in ipairs({ lock, h1, h2 }) do d.env.C_PartyInfo.InviteUnit(h.W.myName) w:advance(3) end
w:advance(8)

-- your own characters: notes go across once both are ticked
DR.SetNote("Cal Brown", "always late")
K.crewView = "mine" K.Open("Crew") w:advance(1.5)
press(d, "who" .. h1.W.myKey) S.dump(d, "x_own")
press(d, "checkThis is my own character")
check(DR.BookOwn(h1.W.myKey), "ticked as my own")
h1.W.Kit.Open("Crew") w:advance(1.5) press(h1, "who" .. d.W.myKey) press(h1, "checkThis is my own character")
w:advance(30)
check(h1.W.Kit.Note("Cal Brown") == "always late", "the note is on the other character: " .. tostring(h1.W.Kit.Note("Cal Brown")))
check(h2.W.Kit.Note("Cal Brown") == nil, "and not on a friend's")

-- two places
local st = DR.Stations()
check(#st == 2, "two places: " .. #st)
K.Open("Crew") w:advance(1.5) S.dump(d, "x_places")
local other
for _, o in ipairs(st) do if o.place ~= DR.Dest() then other = o.place end end
if other then
	check(DR.MultiStation(), "both open")
	press(d, "station" .. other)
	check(not DR.MultiStation() and DR.StationList() ~= "" and not DR.StationList():find(other, 1, true), "one is off, left: " .. DR.StationList())
	S.dump(d, "x_placeoff")
	K.Open("Drive") w:advance(1.2) press(d, "slotplace") S.dump(d, "x_placepart")
	press(d, "line" .. d.W.PlaceLabel(other)) check(DR.MultiStation(), "and on again from Drive")
	press(d, "slotplace")
	DR.SetStation(other, false)
end

-- guildies free
K.SetFare(nil, 20000) K.SetFare(DR.Dest(), 20000)
DR.SetOpt("guildHouse", true)
check(K.SetOnline(true), "online") w:advance(30)
r.W.Kit.Open("Ride") w:advance(30) S.dump(r, "x_guild")
local row = r.W.drivers[d.W.myKey]
check(row and r.W.GuildRideWith(row), "a guildie sees the ride as free")

-- Wuber Hour: asked on Drive, joined, 67s, gone after
local mins = 16 * 60 + 16
local at = w.time
for _, c in ipairs(w.clients) do c.env.GetGameTime = function() local m = math.floor(mins + (w.time - at) / 60) return math.floor(m / 60), m % 60 end end
w:advance(3) K.Open("Drive") w:advance(1.2) S.dump(d, "x_hour")
check(DR.WuberHourDue(), "Drive asks about the hour")
press(d, "hourjoin")
check(not DR.WuberHourDue() and DR.EffectivePrice() == 20000, "joined, the fare holds until it starts")
w:advance(270) K.Soon() w:advance(1.2) S.dump(d, "x_houron")
check(tostring(K.words and K.words.sub):find("67s", 1, true) ~= nil, "the line under the orb too: " .. tostring(K.words and K.words.sub))
check(DR.WuberHourActive() and DR.EffectivePrice() == 6700, "67s in the hour: " .. DR.EffectivePrice())
w:advance(80) row = r.W.drivers[d.W.myKey]
check(row and row.wuberHour == true and row.price == 6700, "riders see it: " .. tostring(row and row.price))
r.W.Kit.Soon() w:advance(1.2) S.dump(r, "x_hourride")
check(DR.AdvertText():find("WUBER HOUR", 1, true) ~= nil and d.W.L["Wuber Hour"] == "Wuber Hour" and d.W.L["Wuber says"] == "Warmo says", "it keeps its name")
at, mins = w.time, 17 * 60 + 21 w:advance(3)
check(DR.EffectivePrice() == 20000, "the old fare is back")

-- the alert on a second account
local page
for i, p in ipairs(K.SettingsPages) do if p[2] == "Second account" then page = i end end
local rows = K.SettingsPages[page][4]()[1].rows
rows[1].set("Second Screen") w:advance(5)
check(rows[1].get() == "Second Screen", "the name is kept")
K.OpenSettings("Second account") w:advance(1.2) S.dump(d, "x_second")
press(d, "pressSend a test alert") w:advance(8)
local f = alt.env.WuberBell
check(f and f:IsShown() and tostring(f.lastText):find("alert works", 1, true) ~= nil, "the banner is on the other account: " .. tostring(f and f.lastText))
rows[1].set("Hal Click") w:advance(1)
check(rows[1].get() == "Second Screen" and K.SettingsState.why.bell ~= nil, "one of the crew is refused: " .. tostring(K.SettingsState.why.bell))
K.OpenSettings("Places and gifts") w:advance(1.2) S.dump(d, "x_prices")
S.errors(w, "extra") S.done()
