-- Module: Kit.Ride
-- Purpose: the Ride tab: who summons where (by place, then by driver), every place there is, asking when nobody is there, booking, and
--   the ride itself, whose next click is on the orb.
-- API: K.RidePlan, K.RiderPlaces, K.OpenPlaces, K.ShowPlace, K.ShowDriver, K.Search, K.rideEnd
-- Uses: Kit.Shell
-- Later: Kit.Reach, Net.Rides, Net.Beacons, Net.DriverList, Net.Favourites, Net.Bounty, Core.Places
-- Events: Listen RIDE, OWN_ROW; fires -
local _, W = ...
W.Module("Kit.Ride", { "Kit.Shell" })
local K = W.Kit
local C, L = K.C, W.L

local st = { mode = "open", kind = "All", q = "", place = nil, zone = nil, more = nil, offer = 15000 }
K.ride = st
local TIPS = { { 0, "None", 44 }, { 1000, "10s", 40 }, { 2500, "25s", 40 }, { 5000, "50s", 40 } }
local KALIMDOR = { [1411] = 1, [1412] = 1, [1413] = 1, [1454] = 1, [1456] = 1, [1457] = 1, [2482] = 1, [2521] = 1, [2652] = 1 }
for i = 1438, 1452 do KALIMDOR[i] = 1 end

local function tip() return tonumber(K.DB().tip) or 0 end

---------------------------------------------------------------------------
-- Drivers and places
---------------------------------------------------------------------------

local function zoneOf(place)
	local p = W.ExactPlace(place)
	if not p then return nil end
	return p.kind == "zone" and p.name or p.zone, p
end

-- The player's own row while they drive, and what to say under it: words, colour. It is what came back from the riders' channel
-- (W.OwnRow), so it stands in the list only if riders get it too; gone when riders can't see me.
local function own()
	local d = W.OwnRow()
	local r = d and d.dest and K.Reach()
	if not r or r.level == "bad" and r.key ~= "full" then return nil end
	if r.level == "ok" then return d, r.line, C.good end
	if r.key == "noproof" then return d, L["On the list, nobody else heard lately"], C.muted end
	return d, r.line, r.level == "check" and C.muted or C.warn
end
W.Listen("OWN_ROW", function() K.Soon() end)

local function drivers()
	local db, out = K.DB(), {}
	local most = tonumber(db.hideAbove) or 0
	for _, d in ipairs(W.DriversSorted(true)) do
		if d.key ~= W.myKey and d.dest and d.state ~= "paused" and d.state ~= "closed" and (d.state == "open" or db.showFull == true)
			and (most <= 0 or most >= 20 or (W.Num(d.price) or 0) <= most * 10000 or W.IsFav(d.key)) then
			out[#out + 1] = d
		end
	end
	out[#out + 1] = own() and W.OwnRow() or nil -- (whatever the filters say: it is there to be found)
	local quick, favs = db.order == "quick", K.On("favFirst")
	table.sort(out, function(a, b)
		if favs then
			local fa, fb = W.IsFav(a.key) and 1 or 0, W.IsFav(b.key) and 1 or 0
			if fa ~= fb then return fa > fb end
		end
		local oa, ob = a.state == "open" and 0 or 1, b.state == "open" and 0 or 1
		if oa ~= ob then return oa < ob end
		local qa, qb, pa, pb = W.Num(a.queue) or 0, W.Num(b.queue) or 0, W.Num(a.price) or 0, W.Num(b.price) or 0
		if quick then
			if qa ~= qb then return qa < qb end
			if pa ~= pb then return pa < pb end
		else
			if pa ~= pb then return pa < pb end
			if qa ~= qb then return qa < qb end
		end
		-- alike: this rider's own steady shuffle, never the alphabet (somebody else sees another order)
		local ta, tb = W.TieRank(a.key), W.TieRank(b.key)
		if ta ~= tb then return ta < tb end
		return tostring(a.key) < tostring(b.key)
	end)
	return out
end

local function groups(list)
	local by, out = {}, {}
	for _, d in ipairs(list) do
		local p = W.ExactPlace(d.dest)
		local name = p and p.name or d.dest
		local key = W.NormPlace(name)
		if key == "" then key = name end
		local g = by[key]
		if not g then
			g = { place = name, list = {} }
			by[key], out[#out + 1] = g, g
		end
		g.list[#g.list + 1] = d
		local c = W.Num(d.price) or 0
		if not g.low or c < g.low then g.low = c end
	end
	table.sort(out, function(a, b)
		if #a.list ~= #b.list then return #a.list > #b.list end
		return a.place < b.place
	end)
	return out, by
end

-- The same drivers by zone, most first: { zone, list, low, places = the groups in it }. Somebody at a place that no zone is known
-- for has it for a zone of their own.
local function byZone(list)
	local gs = groups(list)
	local by, out = {}, {}
	for _, g in ipairs(gs) do
		local name = zoneOf(g.place) or g.place
		local z = by[name]
		if not z then
			z = { zone = name, list = {}, places = {} }
			by[name], out[#out + 1] = z, z
		end
		z.places[#z.places + 1] = g
		if not z.low or g.low < z.low then z.low = g.low end
	end
	for _, d in ipairs(list) do -- (in the list's own order: favourites and the cheapest first)
		local p = W.ExactPlace(d.dest)
		local name = p and p.name or d.dest
		local z = by[zoneOf(name) or name]
		if z then z.list[#z.list + 1] = d end
	end
	table.sort(out, function(a, b)
		if #a.list ~= #b.list then return #a.list > #b.list end
		return a.zone < b.zone
	end)
	return out, by
end

local function tally(g)
	if not g then return L["nobody now"] end
	return W.Lf("%s, from %s", W.Plural(#g.list, "%d warlock", "%d warlocks"), K.Money(g.low))
end

-- What a search finds: places, and zones by name (some zones have places and are none themselves: Durotar).
local function search(text)
	local places, zones, seen = {}, {}, {}
	local function zone(name)
		if not seen[name] then seen[name], zones[#zones + 1] = true, name end
	end
	for _, p in ipairs(W.SearchPlaces(text, 8)) do
		if p.kind == "zone" then zone(p.name) else places[#places + 1] = p end
	end
	local n = W.NormPlace(text)
	if #n >= 3 then
		for _, p in ipairs(W.PLACES) do
			if p.zone and not seen[p.zone] and not W.ExactPlace(p.zone) and W.PlaceUsable(p) and W.NormPlace(p.zone):find(n, 1, true) then zone(p.zone) end
		end
	end
	for i = #places, 1, -1 do if places[i].zone and seen[places[i].zone] then table.remove(places, i) end end
	return places, zones
end

local function waitWords(d)
	local n = W.Num(d.queue) or 0
	if d.state == "paused" then return L["Paused"] end -- (only ever the player's own row)
	if d.state ~= "open" then return L["group is full"] end
	if n <= 0 then return L["no wait"] end
	return W.Plural(n, "%d waiting", "%d waiting")
end
K.WaitWords = waitWords

---------------------------------------------------------------------------
-- Booking
---------------------------------------------------------------------------

local WHY = {
	gone = "They have just gone offline.", self = "That is you.", active = "You have a ride already.", paused = "They have paused.",
	group = "Leave your group first, then book.", here = "You are there already.",
}
local function book(d)
	local r, why = W.RequestRide(d.key)
	if not r then
		return K.Toast(why == "purse" and W.Lf("You need %s for this ride.", K.Money(d.price)) or L[WHY[why or ""] or "That did not work. Try another driver."], "warn")
	end
	st.booked = r.id
	K.rideEnd = nil
	local at = K.DB()
	at.recent = at.recent or {}
	for i = #at.recent, 1, -1 do if at.recent[i] == d.dest then table.remove(at.recent, i) end end
	table.insert(at.recent, 1, d.dest)
	while #at.recent > 3 do table.remove(at.recent) end
	-- this account may send no hidden messages: the driver hears of it in the chat, by the player's own Enter
	if (W.net and W.net.cantSend) or W.ListenOnly() then
		local text = W.RequestWhisper(d.key)
		if type(text) == "string" and ChatFrame_OpenChat then ChatFrame_OpenChat("/w " .. W.Tell(d.name) .. " " .. text) end
	end
	W.Drive.Button.Refresh()
end

function K.ShowDriver(key)
	local d = W.drivers[key] or W.drivers[W.Key(key) or ""]
	K.Open("Ride")
	if d then
		local p = W.ExactPlace(d.dest)
		st.q, st.zone, st.place, st.more = "", nil, p and p.name or d.dest, d.key
	end
	K.Soon()
end
-- a place's page (a pin on a map was clicked)
function K.ShowPlace(place)
	if not W.RideActive() then K.rideEnd = nil end
	st.q, st.zone, st.place, st.more = "", nil, place, nil
	K.Open("Ride")
end
-- what the list shows, by place: { { place, list }, ... }
function K.OpenPlaces() return (groups(drivers())) end
function K.Search(text)
	st.q, st.place, st.zone = text or "", nil, nil
	K.Soon()
end

function K.RiderPlaces()
	if st.place then return { picked = st.place } end
	return {}
end

---------------------------------------------------------------------------
-- The ride
---------------------------------------------------------------------------

local function due(r)
	local p = W.Num(r.price) or 0
	if r.guildRide or r.gifted then p = 0 end
	return math.max(0, p - (W.Num(r.paidSoFar) or 0)) + (p > 0 and tip() or 0)
end

-- the driver, or whoever of their crew stands here to take the gold
local function payUnit(r)
	local any
	for i = 1, (W.Num(GetNumGroupMembers and GetNumGroupMembers()) or 0) do
		local u = (type(IsInRaid) == "function" and W.Plain(IsInRaid()) and "raid" or "party") .. i
		local key = W.Key(W.UnitName(u))
		if key and key ~= W.myKey and W.RideTrader(r, key) and W.Plain(UnitIsVisible(u)) == true then
			if r.payee and W.Key(r.payee) == key or key == r.driverKey then return u end
			any = any or u
		end
	end
	return any
end

local function act(fn)
	return function()
		if W.InCombat() then return K.Toast(L["Leave combat first"], "warn") end
		fn()
	end
end
local acceptInvite = act(function()
	local ok, line = W.AcceptInvite()
	if not ok then K.Toast(W.Str(line) or L["Click Accept on the invite window"], "warn") end
end)
local acceptSummon = act(function()
	local ok, line = W.AcceptSummon()
	if not ok then K.Toast(W.Str(line) or L["Click Accept on the summon window"], "warn") end
end)
local openTrade = act(function()
	local r = W.ride
	local u = r and payUnit(r)
	if not u then return K.Toast(L["Go to your driver, then click again."], "warn") end
	W.Try("trade-open", InitiateTrade, u)
end)
K.AcceptInvite, K.AcceptSummon = acceptInvite, acceptSummon

function K.RideDue()
	local r = W.ride
	if W.RideActive() and (r.state == "arrived" or r.state == "paying") and not r.paid then return due(r) end
end

local STEPS = { "Asked", "In group", "Summon", "Pay" }
local AT = { requesting = 1, accepted = 1, invited = 2, ingroup = 2, summoning = 3, portal = 3, arrived = 4, paying = 4, done = 4 }

-- what the orb says and does for a rider
function K.RidePlan()
	local r = W.ride
	local p = { marks = {}, color = "wait", look = "wait", title = "", sub = "", rider = true }
	if not W.RideActive() then
		local e = K.rideEnd
		if not e then return nil end
		p.title = W.Lf("Welcome to %s", W.PlaceLabel(e.dest))
		p.sub = e.unpaid and L["not paid through Warmo"] or L["have a good one"]
		if K.view ~= "open" then p.run, p.step = function() K.rideEnd = nil W.Drive.Button.Refresh() K.Soon() end, "end" end
		return p
	end
	local who, s = K.Short(r.driver, "driver"), r.state
	if s == "requesting" then p.title, p.sub = W.Lf("Asking %s", who), L["they answer in a moment"]
	elseif s == "accepted" then
		local n = W.RidePlace(r)
		p.title = L["They said yes"]
		p.sub = n and n > 1 and W.Lf("%d riders are before you", n - 1) or n == 1 and L["you're next, the invite is coming"] or L["the group invite is coming"]
	elseif s == "invited" then
		p.title, p.sub, p.look, p.run, p.step = L["Accept the invite"], W.Lf("%s invites you, click the orb", who), "click", acceptInvite, "invite" .. tostring(r.id)
	elseif s == "ingroup" then p.title, p.sub = L["You're in the group"], L["stay where you are, the summon comes to you"]
	elseif s == "summoning" then p.title, p.sub = L["Your summon is starting"], L["stay where you are"]
	elseif s == "portal" then
		if r.summonAccepted then p.title, p.sub = L["On your way"], W.Lf("next stop: %s", W.PlaceLabel(r.dest))
		else p.title, p.sub, p.look, p.run, p.step = L["Accept the summon"], L["click the orb"], "portal", acceptSummon, "summon" .. tostring(r.id) end
	else
		local n = due(r)
		if n <= 0 then p.title, p.sub = L["This ride is free"], L["nothing to pay"]
		else
			local up = W.tradeOpen or rawget(_G, "TradeFrame") and TradeFrame:IsShown()
			p.mid = K.Money(n)
			p.title = W.Lf("Pay %s", K.Money(n))
			if up then
				p.sub = L["type the gold in, then click Trade"]
			else p.sub, p.look, p.run, p.step = L["click the orb to open the trade"], "click", openTrade, "pay" .. tostring(r.id) end
		end
	end
	return p
end

local WHYEND = {
	busy = "They're busy with another ride.", full = "Their group is full right now.", closed = "They've just closed.", blocked = "They can't take your request.",
	price = "Their price has just changed.", helper = "Leave their group first, then ask for a ride.", crew = "You're in their crew, so they can't take you as a rider.",
	hold = "Try again a little later.", invite = "The invite wasn't accepted. Ask again, then accept it.", group = "You're in a group. Leave it so they can invite you.",
}
local seen = {}
W.Listen("RIDE", function(r)
	if type(r) ~= "table" or not r.id then return end
	local s = r.state
	local was = seen.id == r.id and seen.state or nil
	seen.id, seen.state = r.id, s
	if was == s then return end
	local db = K.DB()
	local who = K.Short(r.driver, "driver")
	local function call(key, words, fn, label)
		if K.On("sounds") and db.rideSound ~= false then W.Sound(key == "summon" and "ready" or "invite") end
		if K.view ~= "open" then K.Card({ key = "ride", title = words, text = W.Lf("%s, %s", who, W.PlaceLabel(r.dest)), buttons = { { label, fn, true } }, time = 50 }) end
	end
	if s ~= "invited" and s ~= "portal" then K.Drop("ride") end
	if s == "accepted" and was == "requesting" then if K.On("sounds") then W.Sound("yes") end
	elseif s == "invited" and K.On("tellInvite") then call("invite", L["Your driver invites you"], acceptInvite, L["Accept"])
	elseif s == "portal" and K.On("tellSummon") and not r.summonAccepted then call("summon", L["Your summon is ready"], acceptSummon, L["Accept"])
	elseif s == "done" and was then
		K.rideEnd = r
		W.After(120, function() if K.rideEnd == r then K.rideEnd = nil W.Drive.Button.Refresh() K.Soon() end end)
	elseif was and W.RIDE_ENDED[s] and s ~= "cancelled" then
		local text = s == "timeout" and W.Lf("%s didn't answer.", who) or s == "failed" and L["This ride didn't work out."]
			or W.Lf("%s can't take this one.", who) .. " " .. L[WHYEND[r.reason or ""] or "Try another driver."]
		local buttons = {}
		if (r.reason == "group" or r.reason == "helper") and W.InGroup() then buttons[1] = { L["Leave my group"], function() W.LeaveGroup() end, true }
		else
			-- the next best driver to the same place, one press away
			for _, d in ipairs(W.DriverList.OpenFor(r.dest)) do
				if d.key ~= r.driverKey then
					buttons[1] = { W.Lf("Book %s, %s", W.Str(d.service) or K.Short(d.name, "driver"), K.Money(d.price)), function() book(d) K.Open("Ride") end, true }
					break
				end
			end
		end
		if not buttons[1] then buttons[1] = { L["Other drivers"], function() K.Open("Ride") end } end
		K.Card({ key = "ride", text = text, kind = "warn", time = 25, buttons = buttons })
	end
end)

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local W1 = K.WIDE
local function clear() st.q, st.place, st.zone, st.more = "", nil, nil, nil end

-- where: the place they summon to, on a line of its own (a search for a zone)
local function driverRow(c, x, y, w, d, where)
	local open = st.more == d.key
	local note = K.DriverNote(d)
	local gift = d.gift and W.Drive.Amenity.Words(d.gift, d.giftMany) or nil
	if not note then note, gift = gift, nil end -- (the note's line, then one more for the gift)
	local more = (where and note and 13 or 0) + (gift and 13 or 0)
	if open then c:Rect(x - 4, y, w + 8, 98 + more, C.row, 1) end
	local fav = not d.me and W.IsFav(d.key)
	local seen, ink
	if d.me then
		seen, ink = select(2, own())
		if seen and (where or note) then more = more + 13 end
		c:Rect(x - 4, y, w + 8, 40 + more, C.row, 1)
	end
	local ny = (where or note or seen) and y + 6 or y + 13 -- nothing to say: the name alone, level with the fare
	c:Slot(x + 2, y + 6, 28, K.Face(d.badge, d.service or d.name), (fav or d.me) and C.gold or K.Badge(d.badge) and C.slot or C.lock)
	local name = W.Str(d.service) or K.Short(d.name, "driver")
	local _, _, tw = c:Text(x + 38, ny, 0, name, 12, C.white)
	local wmax = w - 38 - 120
	local nx = x + 38 + math.min(tw, wmax) + 6
	local medal, rank = K.Rank(d.rank)
	if medal then c:Pic(nx - 1, ny, 14, 14, medal) nx = nx + 17 end
	if fav then c:Pic(nx, ny + 2, 10, 10, "heart", C.gold) nx = nx + 14 end
	c:Text(nx, ny + 1, math.max(20, x + w - 122 - nx), waitWords(d) .. (d.wuberHour and ", " .. L["Wuber Hour"] or ""), 10, C.muted)
	local free = not d.me and W.GuildRideWith(d)
	if where then c:Text(x + 38, y + 21, w - 38 - 122, where, 10, C.body) end
	if note then c:Text(x + 38, y + 21 + (where and 13 or 0), w - 38 - 122, note, 10, C.note) end
	if gift then c:Text(x + 38, y + 21 + (where and 13 or 0) + 13, w - 38 - 122, gift, 10, C.note) end
	c:Text(x + w - 118, y + (free and 6 or 13), 56, free and L["free"] or K.Money(d.price), 12, free and C.good or C.bright, "RIGHT")
	if free then c:Text(x + w - 118, y + 21, 56, L["guild"], 10, C.muted, "RIGHT") end
	if d.me then
		if seen then c:Text(x + 38, y + 21 + more, w - 38 - 122, seen, 10, ink) end
		c:Text(x + w - 54, y + 13, 54, L["You"], 12, C.gold, "CENTER")
		c:Hit(x - 4, y, w + 8, 40 + more, function() K.Open("Drive") end, { key = "row" .. d.key, tip = L["This is you"], tipText = L["Your ride as it came back from the riders' channel. Click for Drive."] })
		return 42 + more
	end
	-- who it is behind a name they made up, on hover
	local who = K.Short(d.name, "driver")
	local hover = who ~= name and (rank and who .. "\n" .. rank or who) or rank
	c:Hit(x - 4, y, w - 56, 40 + more, function() st.more = not open and d.key or nil end, { key = "row" .. d.key, tip = hover and name, tipText = hover })
	c:Button(x + w - 54, y + 6, 54, 28, L["Book"], function() book(d) end, { key = "book" .. d.key, off = W.RideActive() })
	if not open then return 42 + more end
	local yy = y + 42 + more
	c:Text(x + 38, yy + 5, 24, L["Tip"], 11, C.muted)
	c:Seg(x + 62, yy, 24, TIPS, tip(), function(v) K.DB().tip = v end)
	yy = yy + 28
	c:Button(x + 38, yy, 72, 24, L["Favorite"], function() W.ToggleFav(d.key) end, { on = fav, size = 11, key = "fav" .. d.key, tip = fav and L["Click to take them off your favorites"] or nil })
	c:Button(x + 116, yy, 66, 24, L["Whisper"], function() ChatFrame_OpenChat("/w " .. W.Tell(d.name) .. " ") end, { size = 11, key = "wh" .. d.key })
	c:Button(x + 188, yy, 56, 24, L["Block"], function() W.HideDriver(d.key, true) st.more = nil end, { size = 11, key = "bl" .. d.key, tip = L["You never see them again. Undo it in Settings, My drivers."] })
	return 102 + more
end

local function section(c, x, y, w, title, about, fn)
	local _, _, tw = c:Text(x, y + 9, 0, title, 12, C.gold)
	c:Text(x + tw + 8, y + 10, w - tw - 20, about or "", 10, C.muted)
	c:Rect(x, y + 27, w, 1, C.faint, 2)
	if fn then
		c:Pic(x + w - 14, y + 10, 11, 11, "right", C.slot)
		c:Hit(x - 4, y + 2, w + 8, 25, fn, { key = "sec" .. title })
	end
	return 30
end

-- Zones and places fold away with a click on their heading, and stay that way between sessions. Open now ("open") and All places
-- ("all") each keep their own, so folding the long list hides nobody who is open.
local function folded(key)
	local t = K.DB().folded
	return type(t) == "table" and t[key] == true
end
local function fold(key)
	return function()
		local db = K.DB()
		if type(db.folded) ~= "table" then db.folded = {} end
		db.folded[key] = not db.folded[key] or nil
		K.Soon()
	end
end

-- a zone's heading that folds what is under it; second result: whether it is open
local function zoneHead(c, x, y, w, zone, about, key)
	local open, title = not folded(key), W.PlaceLabel(zone)
	c:Pic(x, y + 11, 10, 10, open and "down" or "right", C.slot)
	local _, _, tw = c:Text(x + 16, y + 9, 0, title, 12, C.gold)
	c:Text(x + tw + 24, y + 10, w - tw - 24, about or "", 10, C.muted)
	c:Rect(x, y + 27, w, 1, C.faint, 2)
	c:Hit(x - 4, y + 2, w + 8, 25, fold(key), { key = "fold" .. key })
	return 30, open
end

-- a place under its zone's heading, folding the same way. Folded, it says how many are there.
local function under(c, x, y, w, g, about, key)
	local open, title = not folded(key), W.PlaceLabel(g.place)
	c:Pic(x + 10, y + 8, 8, 8, open and "down" or "right", C.slot)
	local _, _, tw = c:Text(x + 24, y + 6, 0, title, 11, C.body)
	c:Text(x + tw + 32, y + 7, w - tw - 32, open and about or tally(g), 10, C.muted)
	c:Hit(x - 4, y, w + 8, 21, fold(key), { key = "fold" .. key })
	return 21, open
end

local function placeRow(c, x, y, w, p, g)
	local n = g and #g.list or 0
	local _, _, tw = c:Text(x + 2, y + 6, 0, W.PlaceLabel(p.name), 12, n > 0 and C.white or C.grey)
	if p.kind == "dungeon" then c:Text(x + tw + 10, y + 8, 90, L["dungeon"], 10, C.muted) end
	c:Text(x + w - 190, y + 7, 172, tally(g), 11, n > 0 and C.bright or C.muted, "RIGHT")
	c:Pic(x + w - 14, y + 8, 11, 11, "right", C.slot)
	c:Hit(x - 4, y, w + 8, 28, function() st.place, st.q = p.name, "" end, { key = "pl" .. p.name })
	return 29
end

-- What an ask for a zone goes out as: its first town (or city), else its first dungeon. The network takes no whole zones: every
-- driver's addon, Wuber's too, would drop it. nil: a zone without either.
local function askFor(zone)
	for _, p in ipairs(W.PLACES) do
		if p.zone == zone and not p.r and W.Bounty and W.Bounty.Place(p.name) then return p.name end
	end
end

-- nobody summons there: tell me, or ask with a price. zone: the place is a zone, and anywhere in it will do
local function nobody(c, x, y, w, place, zone)
	local B = W.Bounty
	local spot = place
	if zone then spot = askFor(place) end
	local can = spot ~= nil
	c:Box(x, y, w, can and 108 or 70, C.well, C.faint)
	c:Text(x + 12, y + 11, w - 24, zone and W.Lf("Nobody summons in %s right now", W.PlaceLabel(place)) or L["Nobody summons here right now"], 13, C.white)
	local on = W.IsWatched(place)
	c:Text(x + 12, y + 41, w - 130, zone and L["Tell me, anywhere in the zone"] or L["Tell me when somebody does"], 11, C.grey)
	c:Button(x + w - 112, y + 34, 100, 26, on and L["Waiting"] or L["Tell me"], function() W.ToggleWatch(place) end, { on = on, key = "watch" })
	if not can then return 78 end
	local mine = B and B.Mine()
	local here = mine and B.IsFor(spot)
	c:Text(x + 12, y + 75, w - 230, L["Ask, and say what I'd pay"], 11, C.grey)
	if here then
		c:Text(x + w - 206, y + 74, 88, K.Money(mine.copper), 12, C.bright, "RIGHT")
		c:Button(x + w - 112, y + 68, 100, 26, L["Stop asking"], function() B.Cancel() end, { on = true })
	else
		c:Button(x + w - 206, y + 68, 24, 26, "-", function() st.offer = math.max(10000, st.offer - 2500) end, { size = 14, key = "less" })
		c:Text(x + w - 182, y + 74, 44, K.Money(st.offer), 12, C.white, "CENTER")
		c:Button(x + w - 138, y + 68, 24, 26, "+", function() st.offer = math.min(500000, st.offer + 2500) end, { size = 14, key = "more" })
		c:Button(x + w - 112, y + 68, 100, 26, L["Ask drivers"], function()
			if zone and not W.IsWatched(place) then W.ToggleWatch(place) end
			local ok, why = B.Pin(spot, st.offer)
			if not ok then K.Toast(why == "ride" and L["You have a ride already."] or L["That did not work."], "warn") end
		end, { key = "ask", tip = zone and W.Lf("Drivers see it as %s", W.PlaceLabel(spot)) or nil })
	end
	return 116
end

local function usable(p) return W.PlaceUsable(p) end

local function finding(f, c)
	local x, w = 14, W1 - 28
	local y = 40
	c:Box(x, y, w, 32, C.black, C.soft)
	c:Pic(x + 9, y + 9, 14, 14, "search", C.slot)
	local box = c:Edit("q", x + 26, y + 1, w - 28 - (st.q ~= "" and 24 or 0), 30, { hint = L["Where to? Town, dungeon, zone or driver"], text = st.q, size = 13, max = 40,
		change = function(t) st.q, st.place, st.zone = t, nil, nil end })
	box.kitEdge:Paint(nil)
	if st.q ~= "" then c:Button(x + w - 28, y + 4, 24, 24, nil, function() clear() box:SetText("") box:ClearFocus() end, { icon = "x", bare = true, ink = C.slot, iconSize = 12, key = "clear" }) end
	y = y + 40
	-- my raid is being summoned
	local raid = W.Drive.on and W.Drive.RaidHere()
	if raid then
		c:Box(x, y, w, 36, C.well, C.edge)
		c:Text(x + 12, y + 11, w - 130, raid.queued and (raid.position and W.Lf("Raid summon: %d in line", raid.position) or L["Your raid summon is coming"]) or W.Lf("%s summons your raid", K.Short(raid.runner, "driver")), 12, C.white)
		c:Button(x + w - 112, y + 5, 104, 26, raid.queued and L["Never mind"] or L["Summon me"], function()
			if raid.queued then W.Drive.RaidCancel() else
				local ok, why = W.Drive.RaidAsk()
				if not ok then K.Toast(why, "warn") end
			end
		end, { on = not raid.queued, key = raid.queued and "raidoff" or "raidon" })
		y = y + 44
	end
	local seek = #st.q >= 2
	do -- a zone picked as a place (a row, a recent ride, a driver who says no more than the zone) is the zone's page
		local z, p = zoneOf(st.place or "")
		if p and p.kind == "zone" then st.zone, st.place = z, nil end
	end
	local at = st.place or st.zone
	if at and not seek then
		c:Button(x - 2, y, 24, 26, nil, function() if st.place then st.place = nil else st.zone = nil end end, { icon = "back", bare = true, ink = C.slot, iconSize = 14, key = "back" })
		c:Text(x + 24, y + 2, w - 24, W.PlaceLabel(at), 17, C.gold)
		local zone, p = zoneOf(at)
		y = y + 26
		if st.place and zone and zone ~= st.place then
			local _, _, tw = c:Text(x + 24, y, 0, W.PlaceLabel(zone), 11, C.edge)
			c:Hit(x + 22, y - 3, tw + 6, 18, function() st.zone, st.place = zone, nil end, { key = "zone" })
			y = y + 18
		elseif p and p.kind == "dungeon" then
			c:Text(x + 24, y, 200, L["dungeon"], 11, C.muted)
			y = y + 18
		end
	elseif not seek then
		c:Seg(x, y, 26, { { "open", L["Open now"], 74 }, { "all", L["All places"], 70 } }, st.mode, function(v) st.mode = v end)
		local rx = x + w
		for _, name in ipairs(K.DB().recent or {}) do
			local label = W.PlaceLabel(name)
			local bw = math.min(110, #label * 6 + 16)
			if rx - bw > x + 152 then
				rx = rx - bw
				c:Button(rx, y, bw, 26, label, function() st.place = name end, { size = 11, ink = C.body, key = "rec" .. name })
				rx = rx - 6
			end
		end
		y = y + 32
		if st.mode == "all" then
			c:Seg(x, y, 24, { { "All", L["All"], 40 }, { "Kalimdor", L["Kalimdor"], 74 }, { "Eastern Kingdoms", L["Eastern Kingdoms"], 124 }, { "Dungeons", L["Dungeons"], 80 } }, st.kind, function(v) st.kind = v end)
			y = y + 30
		end
	end
	local s = f.list
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
	s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 10)
	s:Show()
	local l, lw = s.c, w - 8
	l:Begin()
	y = 0
	local list = drivers()
	local gs, by = groups(list)
	local function of(name) return by[W.NormPlace(name)] end
	local zs, inZone = byZone(list)
	local hush -- the zone the "nobody" box is for, or the one searched for: sellers heard in chat are told of there too
	local function rows(g, x) for _, d in ipairs(g.list) do y = y + driverRow(l, 4 + (x or 0), y, lw - 4 - (x or 0), d) end end
	local function spots(z)
		for _, g in ipairs(z.places) do
			local _, p = zoneOf(g.place)
			local h, open = 0, true
			if g.place ~= z.zone then h, open = under(l, 4, y, lw - 4, g, p and p.kind == "dungeon" and L["dungeon"] or "", "open/" .. z.zone .. "/" .. g.place) end
			y = y + h
			if open then rows(g, g.place ~= z.zone and 10 or 0) end
		end
	end
	local function toZone(name) return function() st.zone, st.place, st.q = name, nil, "" end end
	local function flat(ds, zone)
		for _, d in ipairs(ds) do
			local p = W.ExactPlace(d.dest)
			local name = p and p.name or d.dest
			y = y + driverRow(l, 4, y, lw - 4, d, name ~= zone and W.PlaceLabel(name) or nil)
		end
	end
	local function places(all) for _, p in ipairs(all) do y = y + placeRow(l, 4, y, lw - 4, p, of(p.name)) end end
	if seek then
		local found, zones = search(st.q)
		local q, hits = st.q:lower(), {}
		for _, d in ipairs(list) do
			if ((d.service or "") .. " " .. d.name):lower():find(q, 1, true) then hits[#hits + 1] = d end
		end
		if #found > 0 then
			y = y + section(l, 4, y, lw - 4, L["Places"])
			places(found)
			y = y + 6
		end
		if #zones == 1 then hush = zones[1] end
		if #zones == 1 and #found == 0 and #hits == 0 and not inZone[zones[1]] then
			y = y + 4 + nobody(l, 4, y + 4, lw - 6, zones[1], true)
		else
			for _, z in ipairs(zones) do
				y = y + section(l, 4, y, lw - 4, W.PlaceLabel(z), tally(inZone[z]), not inZone[z] and toZone(z) or nil)
				if inZone[z] then flat(inZone[z].list, z) end
				y = y + 6
			end
		end
		if #hits > 0 then
			y = y + section(l, 4, y, lw - 4, L["Drivers"])
			flat(hits)
		end
		if #found == 0 and #zones == 0 and #hits == 0 then
			l:Text(4, 24, lw, L["No place or driver by that name."], 12, C.grey, "CENTER")
			y = 50
		end
	elseif st.place then
		local g = of(st.place)
		if g then rows(g) else y = y + 4 + nobody(l, 4, y + 4, lw - 6, st.place) end
		local zone = zoneOf(st.place)
		local near = {}
		for _, o in ipairs(gs) do if W.NormPlace(o.place) ~= W.NormPlace(st.place) and zone and zoneOf(o.place) == zone then near[#near + 1] = o end end
		for _, o in ipairs(near) do
			y = y + section(l, 4, y + 6, lw - 4, W.PlaceLabel(o.place), L["close by"], function() st.place = o.place end) + 6
			rows(o)
		end
	elseif st.zone then
		hush = st.zone
		if inZone[st.zone] then spots(inZone[st.zone]) else y = y + 4 + nobody(l, 4, y + 4, lw - 6, st.zone, true) end
	elseif st.mode == "open" then
		if #gs == 0 then
			local asking = W.AskingDrivers and W.AskingDrivers()
			l:Text(20, 30, lw - 40, asking and L["Looking for warlocks..."] or L["Nobody is open right now. Pick a place under All places, and Warmo tells you when somebody comes."], 12, C.grey, "CENTER", true)
			y = 90
		end
		for _, z in ipairs(zs) do
			local h, open = zoneHead(l, 4, y, lw - 4, z.zone, tally(z), "open/" .. z.zone)
			y = y + h
			if open then spots(z) end
			y = y + 4
		end
	else
		local zones, order = {}, {}
		for _, p in ipairs(W.PLACES) do
			local k = p.kind == "dungeon" and "Dungeons" or KALIMDOR[p.mapID] and "Kalimdor" or "Eastern Kingdoms"
			if usable(p) and (st.kind == "All" or st.kind == k or st.kind ~= "Dungeons" and p.kind == "dungeon" and (KALIMDOR[p.mapID] and "Kalimdor" or "Eastern Kingdoms") == st.kind) then
				local z = p.kind == "zone" and p.name or p.zone or p.name
				if not zones[z] then
					zones[z] = {}
					order[#order + 1] = z
				end
				table.insert(zones[z], p)
			end
		end
		table.sort(order)
		for _, z in ipairs(order) do
			local h, open = zoneHead(l, 4, y, lw - 4, z, inZone[z] and tally(inZone[z]) or "", "all/" .. z)
			y = y + h
			table.sort(zones[z], function(a, b)
				local ka, kb = a.kind == "zone" and 1 or 0, b.kind == "zone" and 1 or 0
				if ka ~= kb then return ka < kb end
				return a.name < b.name
			end)
			for _, p in ipairs(open and zones[z] or {}) do
				-- a zone's own row only when somebody summons "to the zone", or when it is all there is
				if p.kind ~= "zone" or #zones[z] == 1 or of(p.name) then y = y + placeRow(l, 4, y, lw - 4, p, of(p.name)) end
			end
			y = y + 6
		end
	end
	-- warlocks who only advertise in chat: no addon there, so a whisper it is
	local H = W.Heard
	local heard = {}
	if H and (hush or not seek and (st.place or st.mode == "open")) then
		for _, r in ipairs(H.List()) do if hush and r.place and zoneOf(r.place) == hush or not hush and (not st.place or r.place and W.SamePlace(r.place, st.place)) then heard[#heard + 1] = r end end
	end
	if #heard > 0 then
		y = y + 8 + section(l, 4, y + 8, lw - 4, L["Heard in chat"], L["they don't have the addon"])
		for _, r in ipairs(heard) do
			local done = H.WasWhispered(r.key)
			l:Slot(6, y + 6, 28, K.Letter(r.name), C.slot)
			l:Text(42, y + 6, lw - 190, K.Short(r.name, "driver"), 12, C.white)
			l:Text(42, y + 21, lw - 190, W.PlaceLabel(r.place), 10, C.muted)
			l:Text(lw - 142, y + 13, 56, r.price and K.Money(r.price) or "", 12, C.bright, "RIGHT")
			l:Button(lw - 78, y + 6, 74, 28, done and L["Whispered"] or L["Whisper"], function()
				local text, to = H.Whisper(r.key)
				if not text then return K.Toast(L["Wait a moment before the next whisper."], "warn") end
				if ChatFrame_OpenChat then ChatFrame_OpenChat("/w " .. W.Tell(to) .. " " .. text) end
				H.Whispered(r.key)
			end, { off = done, size = 11, key = "heard" .. r.key })
			y = y + 42
		end
	end
	l:End()
	s:Fit(lw, y + 10)
	-- another list: from its top
	local sig = table.concat({ st.mode, st.kind, tostring(st.place), tostring(st.zone), seek and st.q or "" }, "|")
	if st.sig ~= sig then
		st.sig = sig
		s:To(0)
	end
end

local function rideView(f, c)
	f.list:Hide()
	local r = W.RideActive() and W.ride or K.rideEnd
	local over = not W.RideActive()
	local w = K.words or {}
	c:Text(10, 66, W1 - 20, w.title or "", 20, C.gold, "CENTER")
	c:Text(10, 91, W1 - 20, w.sub or "", 11, C.grey, "CENTER")
	c:Pic(60, 114, W1 - 120, 14, "divider")
	c:Text(10, 142, W1 - 20, W.PlaceLabel(r.dest) .. ", " .. ((r.guildRide or r.gifted) and L["free"] or K.Money(r.price)), 15, C.white, "CENTER")
	local d = W.drivers[r.driverKey or ""]
	local _, _, tw = c:Text(10, 164, W1 - 20, W.Str(r.service) or K.Short(r.driver, "driver"), 12, C.grey, "CENTER")
	if d and K.Badge(d.badge) then c:Slot((W1 - tw) / 2 - 28, 160, 22, K.Face(d.badge)) end
	local gift = d and d.gift and W.Drive.Amenity.Words(d.gift, d.giftMany) or nil
	local note = d and K.DriverNote(d)
	if note then c:Text(10, 182, W1 - 20, note, 11, C.note, "CENTER") end
	if gift then c:Text(10, note and 197 or 182, W1 - 20, gift, 11, C.note, "CENTER") end
	local at = over and 5 or AT[r.state] or 1
	for i, name in ipairs(STEPS) do
		local x = 32 + (i - 1) * 90
		local done = i < at
		local ink = i == at and C.gold or done and C.slot or C.off
		c:Slot(x + 16, 222, 30, done and { icon = "check" } or tostring(i), ink, done and C.slot or ink)
		c:Text(x, 258, 62, L[name], 11, i <= at and C.body or C.muted, "CENTER")
	end
	if not over then
		if at == 4 then
			c:Text(30, 296, 40, L["Tip"], 12, C.muted)
			c:Seg(62, 291, 26, TIPS, tip(), function(v) K.DB().tip = v W.Drive.Button.Refresh() end)
			c:Text(30, 328, W1 - 60, W.FareSteps(due(r)), 11, C.grey, "LEFT", true)
			c:Button(16, K.TALL - K.HEAD - 44, W1 - 32, 30, L["End this ride"], function() W.EndRide("rider") end, { tip = L["When you have paid another way."] })
		else
			c:Button(16, K.TALL - K.HEAD - 44, W1 - 32, 30, L["Cancel ride"], function() W.CancelRide() W.Drive.Button.Refresh() end)
		end
		return
	end
	-- stars: only the driver sees them, and only after a paid ride
	if W.ride == r and not r.unpaid and not r.crewRide and (r.paid or r.state == "done") then
		c:Text(10, 296, W1 - 20, r.rated and L["Thanks, your driver sees your stars"] or L["How was the ride? Only your driver sees it"], 11, C.grey, "CENTER")
		local lit = r.rated and tonumber(r.stars) or 0
		for i = 1, 5 do
			local sx = W1 / 2 - 85 + (i - 1) * 34
			c:Pic(sx + 4, 318, 26, 26, "star", i <= lit and C.gold or r.rated and C.off or C.slot)
			if not r.rated then c:Hit(sx, 314, 34, 34, function() W.Rate(i) end, { key = "star" .. i, tip = W.Plural(i, "%d star", "%d stars") }) end
		end
	end
	local fav, y = W.IsFav(r.driverKey), K.TALL - K.HEAD - 82
	c:Button(16, y, W1 - 32, 32, fav and L["In your favorites"] or L["Add to my favorites"], function() W.ToggleFav(r.driverKey) end, { on = fav, key = "fav" })
	local function done() K.rideEnd = nil clear() W.Drive.Button.Refresh() end
	c:Button(16, y + 38, (W1 - 38) / 2, 32, L["Block driver"], function() W.HideDriver(r.driverKey, true) done() end)
	c:Button(16 + (W1 - 38) / 2 + 6, y + 38, (W1 - 38) / 2, 32, L["Done"], done)
end

K.Page("Ride", function(f, c)
	f.list = K.Scroll(f, "ridelist")
	return function()
		c:Begin()
		if K.Riding() then rideView(f, c) else finding(f, c) end
		c:End()
	end
end)
