-- Module: Kit.Ride
-- Purpose: the Ride tab in two views, and the ride itself, whose next click is on the orb. Places: one row a place, and "Summon me" asks
--   the drivers there one after another (W.Booking). Drivers: who is open, by zone and place, to find somebody; never ordered by fare.
-- API: K.RidePlan, K.RiderPlaces, K.OpenPlaces, K.ShowPlace, K.ShowDriver, K.Search, K.SummonTo, K.RideView, K.rideEnd, K.nobody
-- Uses: Kit.Shell
-- Later: Kit.Reach, Net.Rides, Net.Beacons, Net.DriverList, Net.Favourites, Net.Bounty, Core.Places
-- Events: Listen RIDE, OWN_ROW; fires -
local _, W = ...
W.Module("Kit.Ride", { "Kit.Shell" })
local K = W.Kit
local C, L = K.C, W.L

local st = { cap = {}, mode = "open", kind = "All", q = "", place = nil, zone = nil, more = nil, offer = 15000 }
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

-- Busy, and there is a place in the group: riders are waiting already, or the clickers still have to log in. They take requests
local function hasRoom(d) return d.state == "busy" and (W.Num(d.seats) or 0) > 0 end

-- The rider stands at this place already: the engine books nobody there (W.Booking.Start, W.RequestRide), so no button offers it
local function amAt(place) return W.AlreadyAt(place, true) ~= nil end

-- What the rider pays, and how it reads
local function fareOf(d) return not d.me and W.GuildRideWith(d) and 0 or W.Num(d.price) or 0 end
local function money(n) return n <= 0 and L["free"] or K.Money(n) end

-- Who stands first among the drivers listed: a favorite, then somebody I have ridden with, then the lot, drawn anew each session. Never the
-- fare: a list with the cheapest on top has drivers undercut each other for the place.
local lot, drawn = tostring(math.random(1, 2147483646)), {}
local function draw(key)
	if not drawn[key] then drawn[key] = W.EvenNumber(lot .. "|" .. tostring(key)) end
	return drawn[key]
end
local function known(d) return W.IsFav(d.key) and 1 or W.RodeWith(d.key) > 0 and 2 or 3 end

local function drivers()
	local db, out, rank = K.DB(), {}, {}
	local most = tonumber(db.hideAbove) or 0
	for _, d in ipairs(W.DriversSorted(true)) do
		if d.key ~= W.myKey and d.dest and d.state ~= "paused" and d.state ~= "closed" and (d.state == "open" or hasRoom(d) or db.showFull == true)
			and (most <= 0 or most >= 20 or fareOf(d) <= most * 10000 or W.IsFav(d.key)) then
			out[#out + 1], rank[d] = d, known(d)
		end
	end
	table.sort(out, function(a, b)
		if rank[a] ~= rank[b] then return rank[a] < rank[b] end
		local oa, ob = a.state == "open" and 0 or 1, b.state == "open" and 0 or 1
		if oa ~= ob then return oa < ob end
		local ta, tb = draw(a.key), draw(b.key)
		if ta ~= tb then return ta < tb end
		return tostring(a.key) < tostring(b.key)
	end)
	out[#out + 1] = own() and W.OwnRow() or nil -- (whatever the filters say: it is there to be found)
	return out
end

-- What a place has for the rider: n drivers besides myself, lo and hi what they ask, and the wait in words
local function offer(g)
	local o, wait, busy = { n = 0 }, nil, false
	for _, d in ipairs(g and g.list or {}) do
		if not d.me then
			local f, q = fareOf(d), W.Num(d.queue) or 0
			o.n, o.lo, o.hi = o.n + 1, math.min(o.lo or f, f), math.max(o.hi or f, f)
			if d.state == "open" then wait = math.min(wait or q, q) elseif hasRoom(d) then busy = true end
		end
	end
	o.wait = wait and (wait <= 0 and L["no wait"] or W.Plural(wait, "%d waiting", "%d waiting")) or busy and L["busy right now"] or L["group is full"]
	o.fare = o.n > 0 and (o.lo == o.hi and money(o.lo) or W.Lf("%s to %s", money(o.lo), money(o.hi))) or ""
	return o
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
		if not d.me then
			g.n = (g.n or 0) + 1
			local c = fareOf(d)
			if not g.low or c < g.low then g.low = c end
		end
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
		if g.low then
			z.n = (z.n or 0) + g.n
			if not z.low or g.low < z.low then z.low = g.low end
		end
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
	if not g.n then return L["only you"] end
	return W.Lf("%s, from %s", W.Plural(g.n, "%d warlock", "%d warlocks"), money(g.low))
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
	if d.state ~= "open" and not hasRoom(d) then return L["group is full"] end
	if n <= 0 and d.state ~= "open" then return L["busy right now"] end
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
-- the places booked last, for the buttons beside the switch
local function remember(place)
	local at = K.DB()
	at.recent = at.recent or {}
	for i = #at.recent, 1, -1 do if at.recent[i] == place then table.remove(at.recent, i) end end
	table.insert(at.recent, 1, place)
	while #at.recent > 3 do table.remove(at.recent) end
end
local function book(d)
	local r, why = W.RequestRide(d.key)
	if not r then
		return K.Toast(why == "purse" and W.Lf("You need %s for this ride.", K.Money(d.price)) or L[WHY[why or ""] or "That did not work. Try another driver."], "warn")
	end
	st.booked = r.id
	K.rideEnd, K.nobody = nil, nil
	remember(d.dest)
	-- this account may send no hidden messages: the driver hears of it in the chat, by the player's own Enter
	if (W.net and W.net.cantSend) or W.ListenOnly() then
		local text = W.RequestWhisper(d.key)
		if type(text) == "string" and ChatFrame_OpenChat then ChatFrame_OpenChat("/w " .. W.Tell(d.name) .. " " .. text) end
	end
	W.Drive.Button.Refresh()
end

-- "Summon me": the drivers there are asked one after another, whoever can come first. most: what the rider pays at most (nil: what the
-- dearest one shown asks). Who is asked first is Wuber's rule, left as it is (W.DriverList.OpenFor): favorites, then everybody who is free
-- and asks about as much as the cheapest, shared out evenly among the riders.
local asking
function K.SummonTo(place, most)
	local _, by = groups(drivers())
	local g = by[W.NormPlace(place)]
	if W.InGroup() then return K.Toast(L[WHY.group], "warn") end
	if not most then most = 0 for _, d in ipairs(g and g.list or {}) do if not d.me then most = math.max(most, fareOf(d)) end end end
	local r, why = W.Booking.Start(place, most, nil, W.Mod("Net.Base").NETK.MAX_PRICE)
	if r then
		asking = { place = place, most = most }
		st.booked, K.rideEnd, K.nobody = r.id, nil, nil
		remember(place)
		K.Open("Ride")
		return W.Drive.Button.Refresh()
	end
	-- nobody it asks by itself: a busy driver, one I only know from others, or an account that can't send hidden messages
	if why == "nobody" or why == "nonet" then
		for _, d in ipairs(g and g.list or {}) do if not d.me and fareOf(d) <= most then return book(d) end end
		return K.Toast(g and L["Nobody there takes that little. Raise what you'd pay."] or L["Nobody summons there any more."], "warn")
	end
	K.Toast(why == "purse" and W.Lf("You need %s for this ride.", K.Money(g and g.low or most)) or L[WHY[why or ""] or "That did not work. Try another driver."], "warn")
end

-- Everybody a booking has asked or will: { name, fare, at = "no", "now" or "next", words }
local GAVE = { busy = "busy with another ride", full = "group is full", closed = "just closed", price = "the fare went up", gone = "gone offline", skipped = "skipped" }
local function askedRows(B)
	local out = {}
	for i, e in ipairs(B.list or {}) do
		local why, at = B.why and B.why[e.key], not B.active and "no" or i < B.index and "no" or i == B.index and "now" or "next"
		if B.active or i <= B.index then
			out[#out + 1] = { key = e.key, name = W.Str(e.driver and e.driver.service) or K.Short(e.name, "driver"), at = at, fare = money(fareOf(e.driver or e)),
				words = at == "now" and L["asking now"] or at == "next" and L["next"] or why and L[GAVE[why] or "can't take you"] or L["didn't answer"] }
		end
	end
	return out
end
-- a booking under way: its state, else nil
local function asks()
	local B = W.Booking.State()
	return B.active and W.ride and W.ride.state == "requesting" and B or nil
end

function K.RideView(v)
	if v then K.DB().rideView, st.more = v, nil K.Soon() end
	return K.DB().rideView == "drivers" and "drivers" or "places"
end
function K.ShowDriver(key)
	local d = W.drivers[key] or W.drivers[W.Key(key) or ""]
	K.Open("Ride")
	if d then
		K.RideView("drivers")
		st.q, st.zone, st.place, st.more = "", nil, nil, d.key
		local t, p = K.DB().folded, W.ExactPlace(d.dest)
		local name = p and p.name or d.dest
		local zone = zoneOf(name) or name
		if type(t) == "table" then t["open/" .. zone], t["open/" .. zone .. "/" .. name] = nil, nil end -- (not folded away)
	end
	K.Soon()
end
-- a place's page (a pin on a map was clicked)
function K.ShowPlace(place)
	if not W.RideActive() then K.rideEnd, K.nobody = nil, nil end
	K.RideView("places")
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

---------------------------------------------------------------------------
-- After the landing
---------------------------------------------------------------------------

local WELCOME, LOOKING, RATED = 10, 20, 3 -- s the welcome stays; once they came to rate; once they did
local till = 0

-- The welcome goes by itself, and the page with it. Not under the mouse
local function stay(r, s)
	till = GetTime() + s
	local function look()
		if K.rideEnd ~= r then return end
		local left = till - GetTime()
		if left > 0.05 then return W.After(left, look) end
		if K.IsShown() and K.tab == "Ride" and W.Plain(K.win:IsMouseOver()) == true then return W.After(1, look) end
		K.rideEnd = nil
		K.PutAway("Ride")
		W.Drive.Button.Refresh()
		K.Soon()
	end
	W.After(s, look)
end

local function rateable(r) return W.ride == r and not r.unpaid and not r.crewRide and (r.paid or r.state == "done") end

-- A summon that was not booked here: the window has done its work just the same
local function tookSummon()
	if W.RideActive() or K.Driving() then return end
	W.After(3, function()
		if W.RideActive() or K.Driving() then return end
		K.nobody = nil
		K.PutAway()
		W.Drive.Button.Refresh()
	end)
end
W.OnLogin(function()
	if type(hooksecurefunc) ~= "function" then return end
	local SI = rawget(_G, "C_SummonInfo")
	local function took() W.Safe("summon taken", tookSummon) end
	if type(SI) == "table" and type(SI.ConfirmSummon) == "function" then pcall(hooksecurefunc, SI, "ConfirmSummon", took)
	elseif type(rawget(_G, "ConfirmSummon")) == "function" then pcall(hooksecurefunc, "ConfirmSummon", took) end
end)

local STEPS = { "Asked", "In group", "Summon", "Pay" }
local AT = { requesting = 1, accepted = 1, invited = 2, ingroup = 2, summoning = 3, portal = 3, arrived = 4, paying = 4, done = 4 }

-- what the orb says and does for a rider
function K.RidePlan()
	local r = W.ride
	local p = { marks = {}, color = "wait", look = "wait", title = "", sub = "", rider = true }
	if not W.RideActive() then
		local e, no = K.rideEnd, K.nobody
		if no and not e then
			p.title, p.sub = L["Nobody could take you"], W.Plural(#no.rows, "%d warlock asked", "%d warlocks asked")
			if K.view ~= "open" then p.run, p.step = function() K.Open("Ride") end, "open" end
			return p
		end
		if not e then return nil end
		p.title = W.Lf("Welcome to %s", W.PlaceLabel(e.dest))
		p.sub = e.unpaid and L["not paid through Warmo"] or L["have a good one"]
		if K.view ~= "open" then
			if rateable(e) and not e.rated then
				p.sub = L["Click to rate the ride"]
				p.run, p.step = function() stay(e, LOOKING) K.Open("Ride") end, "rate"
			else p.run, p.step = function() K.rideEnd = nil K.Close() end, "end" end
		end
		return p
	end
	local who, s = K.Short(r.driver, "driver"), r.state
	local B = asks()
	if B then p.title, p.sub = W.Lf("Asking %s", who), W.Lf("%d of %d, to %s", B.index, #B.list, W.PlaceLabel(B.place))
	elseif s == "requesting" then p.title, p.sub = W.Lf("Asking %s", who), L["they answer in a moment"]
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
	local B = W.Booking.State()
	if asking and not B.active then
		local a = asking
		asking = nil
		if B.status == "nobody" then
			local no = { place = a.place, most = a.most, rows = askedRows(B) }
			K.nobody = no
			W.After(120, function() if K.nobody == no then K.nobody = nil W.Drive.Button.Refresh() K.Soon() end end)
			if K.view ~= "open" then
				K.Card({ key = "ride", title = L["Nobody could take you"], text = W.PlaceLabel(a.place), kind = "warn", time = 25, buttons = { { L["Look"], function() K.Open("Ride") end, true } } })
			end
			W.Drive.Button.Refresh()
			return K.Soon()
		end
	end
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
	elseif s == "arrived" then K.PutAway()
	elseif s == "done" and was then
		if r.arrivedAt and (r.endedBy or r.doneByTimeout) then K.PutAway("Ride") -- (ended by hand, or by itself: out of their group or the place, or ten minutes without a trade)
		else
			K.rideEnd = r
			stay(r, r.arrivedAt and WELCOME or 120)
		end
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

-- the place they summon to (not under that place's own heading) and the wait stand under the name, the fare small beside the button
local function driverRow(c, x, y, w, d, headed)
	local where = (headed and "" or W.PlaceLabel(d.dest) .. ", ") .. waitWords(d) .. (d.wuberHour and ", " .. L["Wuber Hour"] or "")
	local open = st.more == d.key
	local note = K.DriverNote(d)
	local gift = d.gift and W.Drive.Amenity.Words(d.gift, d.giftMany) or nil
	if not note then note, gift = gift, nil end -- (the note's line, then one more for the gift)
	local more = (note and 13 or 0) + (gift and 13 or 0)
	if open then c:Rect(x - 4, y, w + 8, 98 + more, C.row, 1) end
	local fav = not d.me and W.IsFav(d.key)
	local seen, ink
	if d.me then
		seen, ink = select(2, own())
		if seen then more = more + 13 end
		c:Rect(x - 4, y, w + 8, 40 + more, C.row, 1)
	end
	local ny = y + 6
	c:Slot(x + 2, y + 6, 28, K.Face(d.badge, d.service or d.name), (fav or d.me) and C.gold or K.Badge(d.badge) and C.slot or C.lock)
	local name = W.Str(d.service) or K.Short(d.name, "driver")
	local _, _, tw = c:Text(x + 38, ny, 0, name, 12, C.white)
	local wmax = w - 38 - 120
	local nx = x + 38 + math.min(tw, wmax) + 6
	local medal, rank = K.Rank(d.rank)
	if medal then c:Pic(nx - 1, ny, 14, 14, medal) nx = nx + 17 end
	if fav then c:Pic(nx, ny + 2, 10, 10, "heart", C.gold) nx = nx + 14 end
	local free = not d.me and W.GuildRideWith(d)
	c:Text(x + 38, y + 21, w - 38 - 122, where, 10, C.grey)
	if note then c:Text(x + 38, y + 34, w - 38 - 122, note, 10, C.note) end
	if gift then c:Text(x + 38, y + 47, w - 38 - 122, gift, 10, C.note) end
	c:Text(x + w - 118, y + (free and 6 or 14), 56, free and L["free"] or money(W.Num(d.price) or 0), free and 12 or 11, free and C.good or C.grey, "RIGHT")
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
	if not W.AlreadyAt(d.dest, d) then c:Button(x + w - 54, y + 6, 54, 28, L["Book"], function() book(d) end, { key = "book" .. d.key, off = W.RideActive() }) end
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

-- a zone's heading that folds what is under it; second result: whether it is open. all: nothing folds (a search)
local function zoneHead(c, x, y, w, zone, about, key, all)
	local open, title = all or not folded(key), W.PlaceLabel(zone)
	c:Pic(x, y + 11, 10, 10, open and "down" or "right", C.slot)
	local _, _, tw = c:Text(x + 16, y + 9, 0, title, 12, C.gold)
	c:Text(x + tw + 24, y + 10, w - tw - 24, about or "", 10, C.muted)
	c:Rect(x, y + 27, w, 1, C.faint, 2)
	if not all then c:Hit(x - 4, y + 2, w + 8, 25, fold(key), { key = "fold" .. key }) end
	return 30, open
end

-- a place under its zone's heading, folding the same way
local function under(c, x, y, w, place, about, key, all)
	local open, title = all or not folded(key), W.PlaceLabel(place)
	c:Pic(x + 10, y + 8, 8, 8, open and "down" or "right", C.slot)
	local _, _, tw = c:Text(x + 24, y + 6, 0, title, 11, C.body)
	c:Text(x + tw + 32, y + 7, w - tw - 32, about, 10, C.muted)
	if not all then c:Hit(x - 4, y, w + 8, 21, fold(key), { key = "fold" .. key }) end
	return 22, open
end

-- a place: what it has, and the one click that books it. A click on its name is its page, with a limit to what I'd pay.
local function placeRow(c, x, y, w, p, g)
	local o = offer(g)
	local here = g and o.n == 0
	local function open() st.place, st.zone, st.q = p.name, nil, "" end
	if o.n == 0 then
		local _, _, tw = c:Text(x + 2, y + 6, 0, W.PlaceLabel(p.name), 12, here and C.white or C.grey)
		if p.kind == "dungeon" then c:Text(x + tw + 10, y + 8, 90, L["dungeon"], 10, C.muted) end
		c:Text(x + w - 190, y + 7, 172, here and L["only you"] or L["nobody now"], 11, C.muted, "RIGHT")
		c:Pic(x + w - 14, y + 8, 11, 11, "right", C.slot)
		c:Hit(x - 4, y, w + 8, 28, open, { key = "pl" .. p.name })
		return 29
	end
	if amAt(p.name) then
		c:Text(x + 2, y + 6, w - 196, W.PlaceLabel(p.name), 12, C.grey)
		c:Text(x + w - 190, y + 7, 190, L["You're here"], 11, C.muted, "RIGHT")
		return 29
	end
	c:Text(x + 2, y + 6, w - 196, W.PlaceLabel(p.name), 13, C.white)
	c:Text(x + 2, y + 23, w - 196, (p.kind == "dungeon" and L["dungeon"] .. ", " or "") .. W.Plural(o.n, "%d warlock", "%d warlocks") .. ", " .. o.wait, 10, C.muted)
	c:Text(x + w - 190, y + 6, 98, o.fare, 12, C.bright, "RIGHT")
	c:Text(x + w - 190, y + 23, 98, L["Set limit"], 10, C.grey, "RIGHT")
	c:Hit(x - 4, y, w - 84, 41, open, { key = "pl" .. p.name, tip = W.PlaceLabel(p.name), tipText = L["Click to set the most you'd pay"] })
	c:Button(x + w - 84, y + 7, 84, 27, L["Summon me"], function() K.SummonTo(p.name) end, { key = "go" .. p.name, off = W.RideActive(), tip = L["Summon me"],
		tipText = o.n > 1 and W.Lf("Asks the drivers there one after another. You pay %s at most.", money(o.hi)) or nil })
	c:Rect(x, y + 41, w, 1, C.faint, 2)
	return 43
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
	c:Text(x + 12, y + 75, w - 136 - K.COINS, L["Ask, and say what I'd pay"], 11, C.grey)
	if here then
		c:Text(x + w - 206, y + 74, 88, K.Money(mine.copper), 12, C.bright, "RIGHT")
		c:Button(x + w - 112, y + 68, 100, 26, L["Stop asking"], function() B.Cancel() end, { on = true })
	else
		c:Coins("offer", x + w - 118 - K.COINS, y + 69, 24, st.offer, function(copper) st.offer = math.max(W.MIN_PRICE, copper) end)
		c:Button(x + w - 112, y + 68, 100, 26, L["Ask drivers"], function()
			if zone and not W.IsWatched(place) then W.ToggleWatch(place) end
			c:CoinsNow("offer")
			local ok, why = B.Pin(spot, st.offer)
			if not ok then K.Toast(why == "ride" and L["You have a ride already."] or L["That did not work."], "warn") end
		end, { key = "ask", tip = zone and W.Lf("Drivers see it as %s", W.PlaceLabel(spot)) or nil })
	end
	return 116
end

local function usable(p) return W.PlaceUsable(p) end

-- a place's page: the same click with a limit
local function limits(c, x, y, w, place, o)
	if amAt(place) then
		c:Box(x, y, w, 40, C.well, C.faint)
		c:Text(x + 12, y + 13, w - 24, L["You're here"], 13, C.white)
		return 48
	end
	local th = (o.n > 1 and 28 or 15) + 2 * K.TextPlus()
	c:Box(x, y, w, 77 + th, C.well, C.edge)
	c:Text(x + 12, y + 31, w - 24, o.n > 1 and L["Asks one at a time: your favorites first, then whoever is free. Fares close to the cheapest count the same."] or L["Asks the one driver there."], 11, C.grey, "LEFT", true)
	c:Text(x + 12, y + 11, w - 24, W.Plural(o.n, "%d warlock", "%d warlocks") .. ", " .. o.fare .. ", " .. o.wait, 13, C.white)
	local by = y + 31 + th + 9
	c:Text(x + 12, by + 7, 64, L["Pay up to"], 11, C.body)
	c:Coins("cap" .. place, x + 78, by + 2, 24, st.cap[place] or o.hi, function(copper) st.cap[place] = copper end)
	c:Button(x + w - 122, by, 110, 28, L["Summon me"], function()
		c:CoinsNow("cap" .. place)
		K.SummonTo(place, st.cap[place])
	end, { on = true, key = "go" .. place, size = 13, off = W.RideActive() })
	return 85 + th
end

local function finding(f, c)
	local view = K.RideView()
	local people = view == "drivers" and not st.place and not st.zone
	local x, w = 14, W1 - 28
	local y = 40
	c:Box(x, y, w, 32, C.black, C.soft)
	c:Pic(x + 9, y + 9, 14, 14, "search", C.slot)
	local box = c:Edit("q", x + 26, y + 1, w - 28 - (st.q ~= "" and 24 or 0), 30, { hint = people and L["Find a driver by name or place"] or L["Where to? Town, dungeon, zone or driver"], text = st.q, size = 13, max = 40,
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
	local page = st.place or st.zone
	if page and not seek then
		c:Button(x - 2, y, 24, 26, nil, function() if st.place then st.place = nil else st.zone = nil end end, { icon = "back", bare = true, ink = C.slot, iconSize = 14, key = "back" })
		c:Text(x + 24, y + 2, w - 24, W.PlaceLabel(page), 17, C.gold)
		local zone, p = zoneOf(page)
		y = y + 26
		if st.place and zone and zone ~= st.place then
			local _, _, tw = c:Text(x + 24, y, 0, W.PlaceLabel(zone), 11, C.edge)
			c:Hit(x + 22, y - 3, tw + 6, 18, function() st.zone, st.place = zone, nil end, { key = "zone" })
			y = y + 18
		elseif p and p.kind == "dungeon" then
			c:Text(x + 24, y, 200, L["dungeon"], 11, C.muted)
			y = y + 18
		end
	elseif people or not seek then
		c:Seg(x, y, 26, { { "places", L["Places"], 74 }, { "drivers", L["Drivers"], 74 } }, view, function(v) clear() st.mode = "open" K.RideView(v) end)
		local rx = x + w
		for _, name in ipairs(K.DB().recent or {}) do
			local label = W.PlaceLabel(name)
			local bw = math.min(110, #label * (6 + K.TextPlus() * 0.5) + 16)
			if rx - bw > x + 152 and not amAt(name) then
				rx = rx - bw
				c:Button(rx, y, bw, 26, label, function() clear() st.place = name end, { size = 11, ink = C.body, key = "rec" .. name })
				rx = rx - 6
			end
		end
		y = y + 32
		if st.mode == "all" and not people then
			c:Button(x - 2, y, 24, 24, nil, function() st.mode = "open" end, { icon = "back", bare = true, ink = C.slot, iconSize = 14, key = "allback" })
			c:Seg(x + 26, y, 24, { { "All", L["All"], 40 }, { "Kalimdor", L["Kalimdor"], 74 }, { "Eastern Kingdoms", L["Eastern Kingdoms"], 124 }, { "Dungeons", L["Dungeons"], 80 } }, st.kind, function(v) st.kind = v end)
			y = y + 30
		end
	end
	local s = f.list
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
	s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, K.ROWUP)
	s:Show()
	local l, lw = s.c, w - 8
	l:Begin()
	y = 0
	local list = drivers()
	local gs, by = groups(list)
	local function of(name) return by[W.NormPlace(name)] end
	local zs, inZone = byZone(list)
	local hush -- the zone the "nobody" box is for, or the one searched for: sellers heard in chat are told of there too
	-- the places of a list, each with its button; where I stand comes last
	local function spots(list)
		local mine
		local function one(g)
			local p = W.ExactPlace(g.place)
			y = y + placeRow(l, 4, y, lw - 4, p and p.name == g.place and p or { name = g.place }, g)
		end
		for _, g in ipairs(list) do if not mine and amAt(g.place) then mine = g else one(g) end end
		if mine then one(mine) end
	end
	local function toZone(name) return function() st.zone, st.place, st.q = name, nil, "" end end
	local function flat(ds) for _, d in ipairs(ds) do y = y + driverRow(l, 4, y, lw - 4, d) end end
	local function places(all) for _, p in ipairs(all) do y = y + placeRow(l, 4, y, lw - 4, p, of(p.name)) end end
	if people then
		-- by zone, then by place. At a place my own row, my favorites, who I've ridden with, and the others as the lot has it (drivers())
		local q, some, shown = seek and st.q:lower(), {}, 0
		for _, d in ipairs(list) do
			local at = W.PlaceLabel(d.dest) .. " " .. (zoneOf(d.dest) or "") .. " " .. d.dest
			if not q or ((d.service or "") .. " " .. d.name .. " " .. at):lower():find(q, 1, true) then
				shown = shown + 1
				if d.me then table.insert(some, 1, d) else some[#some + 1] = d end
			end
		end
		local function count(g) return g.n and W.Plural(g.n, "%d warlock", "%d warlocks") or L["only you"] end
		for _, z in ipairs((byZone(some))) do
			local h, open = zoneHead(l, 4, y, lw - 4, z.zone, count(z), "open/" .. z.zone, q)
			y = y + h
			for _, g in ipairs(open and z.places or {}) do
				local sub, show = g.place ~= z.zone, true -- (somebody who says no more than the zone stands right under it)
				if sub then
					h, show = under(l, 4, y, lw - 4, g.place, amAt(g.place) and L["You're here"] or count(g), "open/" .. z.zone .. "/" .. g.place, q)
					y = y + h
				end
				for _, d in ipairs(show and g.list or {}) do y = y + driverRow(l, sub and 14 or 4, y, lw - (sub and 14 or 4), d, true) end
			end
			y = y + 6
		end
		if shown == 0 then
			local _, th = l:Text(20, 30, lw - 40, q and L["No place or driver by that name."] or W.AskingDrivers() and L["Looking for warlocks..."] or L["Nobody is open right now."], 12, C.grey, "CENTER", true)
			y = 46 + th
		end
	elseif seek then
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
				if inZone[z] then spots(inZone[z].places) end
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
		local o = offer(g)
		if o.n > 0 then y = y + 2 + limits(l, 4, y + 2, lw - 6, st.place, o) else y = y + 4 + nobody(l, 4, y + 4, lw - 6, st.place) end
		for _, d in ipairs(g and g.list or {}) do if d.me then y = y + driverRow(l, 4, y, lw - 4, d) end end
		local zone = zoneOf(st.place)
		local near = {}
		for _, o in ipairs(gs) do if W.NormPlace(o.place) ~= W.NormPlace(st.place) and zone and zoneOf(o.place) == zone then near[#near + 1] = o end end
		if #near > 0 then
			y = y + section(l, 4, y + 6, lw - 4, L["Close by"]) + 6
			spots(near)
		end
	elseif st.zone then
		hush = st.zone
		if inZone[st.zone] then spots(inZone[st.zone].places) else y = y + 4 + nobody(l, 4, y + 4, lw - 6, st.zone, true) end
	elseif st.mode == "open" then
		if #gs == 0 then
			local asking = W.AskingDrivers and W.AskingDrivers()
			l:Text(20, 30, lw - 40, asking and L["Looking for warlocks..."] or L["Nobody is open right now. Pick a place below, and Warmo tells you when somebody comes."], 12, C.grey, "CENTER", true)
			y = 90
		end
		spots(gs)
		y = y + 6 + section(l, 4, y + 6, lw - 4, L["Everywhere else"], L["nobody there now"]) + 6
		local bx = 4
		for _, k in ipairs({ { "Kalimdor", 84 }, { "Eastern Kingdoms", 134 }, { "Dungeons", 90 } }) do
			l:Button(bx, y, k[2], 26, L[k[1]], function() st.mode, st.kind = "all", k[1] end, { size = 11, ink = C.body, key = "kind" .. k[1] })
			bx = bx + k[2] + 6
		end
		y = y + 30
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
	if H and (hush or people or not seek and (st.place or st.mode == "open" and #gs == 0)) then
		local q = people and seek and st.q:lower()
		for _, r in ipairs(H.List()) do if q and not (r.name .. " " .. W.PlaceLabel(r.place or "")):lower():find(q, 1, true) then r = {} end if r.key and ( hush and r.place and zoneOf(r.place) == hush or not hush and (not st.place or r.place and W.SamePlace(r.place, st.place))) then heard[#heard + 1] = r end end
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
	local sig = table.concat({ view, st.mode, st.kind, tostring(st.place), tostring(st.zone), seek and st.q or "" }, "|")
	if st.sig ~= sig then
		st.sig = sig
		s:To(0)
	end
end

-- who was asked, one row each
local function askedList(c, y, rows)
	for i, r in ipairs(rows) do
		if i > 6 then break end
		local on = r.at == "now"
		if on then c:Rect(14, y, W1 - 28, 40, C.row, 1) end
		c:Slot(24, y + 6, 28, K.Letter(r.name), on and C.gold or C.slot)
		c:Text(62, y + 6, W1 - 200, r.name, 13, on and C.white or r.at == "no" and C.muted or C.body)
		c:Text(62, y + 23, W1 - 200, r.words, 10, on and C.bright or C.muted)
		if r.at == "no" then c:Pic(W1 - 116, y + 15, 10, 10, "x", C.muted) end
		c:Text(W1 - 94, y + 14, 70, r.fare, 12, r.at == "no" and C.muted or C.bright, "RIGHT")
		y = y + 42
	end
	return y
end

-- "Summon me" is asking
local function askView(c, B)
	local r = W.ride
	c:Text(10, 66, W1 - 20, W.Lf("Asking %s", K.Short(r.driver, "driver")), 20, C.gold, "CENTER")
	local left = math.max(0, math.ceil(W.Mod("Net.Base").NETK.BOOK_STEP - (GetTime() - (r.at or GetTime()))))
	c:Text(10, 91, W1 - 20, W.Plural(left, "%d second left to answer", "%d seconds left to answer"), 11, C.grey, "CENTER")
	c:Pic(60, 114, W1 - 120, 14, "divider")
	c:Text(10, 138, W1 - 20, W.Lf("%s, up to %s", W.PlaceLabel(B.place), money(B.maxCopper or 0)), 15, C.white, "CENTER")
	local y = askedList(c, 170, askedRows(B))
	c:Text(20, y + 12, W1 - 40, L["You can close the window. The orb keeps you posted."], 11, C.muted, "CENTER")
	local x, by, half, h = K.ROWX, K.ROW, K.ROWHALF, K.ROWH
	local more = B.index < #B.list
	if more then c:Button(x, by, half, h, L["Ask the next one now"], function() W.Booking.Next() W.Drive.Button.Refresh() end, { key = "asknext" }) end
	c:Button(more and x + half + 6 or x, by, more and half or K.ROWW, h, L["Cancel"], function() asking = nil W.Booking.Cancel() W.Drive.Button.Refresh() end, { key = "askoff" })
end

-- ... and nobody came of it
local function nobodyView(c, no)
	c:Button(12, 40, 24, 26, nil, function() K.nobody = nil W.Drive.Button.Refresh() end, { icon = "back", bare = true, ink = C.slot, iconSize = 14, key = "back" })
	c:Text(10, 66, W1 - 20, L["Nobody could take you"], 20, C.gold, "CENTER")
	c:Text(10, 91, W1 - 20, W.Plural(#no.rows, "%d warlock asked", "%d warlocks asked"), 11, C.grey, "CENTER")
	c:Pic(60, 114, W1 - 120, 14, "divider")
	c:Text(10, 138, W1 - 20, W.Lf("%s, up to %s", W.PlaceLabel(no.place), money(no.most)), 15, C.white, "CENTER")
	local y = askedList(c, 166, no.rows) + 6
	local B, on = W.Bounty, W.IsWatched(no.place)
	local can = B and B.Place(no.place)
	c:Box(14, y, W1 - 28, can and 72 or 40, C.well, C.faint)
	c:Text(26, y + 14, W1 - 170, L["Tell me when somebody can"], 11, C.body)
	c:Button(W1 - 124, y + 7, 98, 26, on and L["Waiting"] or L["Tell me"], function() W.ToggleWatch(no.place) end, { on = on, key = "watch" })
	if can then
		local mine = B.Mine()
		local here = mine and B.IsFor(no.place)
		c:Text(26, y + 46, 100, L["Say what I'd pay"], 11, C.body)
		if here then c:Text(W1 - 218, y + 45, 88, K.Money(mine.copper), 12, C.bright, "RIGHT")
		else c:Coins("offer", W1 - 130 - K.COINS, y + 40, 24, st.offer, function(copper) st.offer = math.max(W.MIN_PRICE, copper) end) end
		c:Button(W1 - 124, y + 39, 98, 26, here and L["Stop asking"] or L["Ask drivers"], function()
			if here then return B.Cancel() end
			c:CoinsNow("offer")
			if not B.Pin(no.place, st.offer) then K.Toast(L["That did not work."], "warn") end
		end, { on = here, key = "ask" })
	end
	local x, by, half, h = K.ROWX, K.ROW, K.ROWHALF, K.ROWH
	c:Button(x, by, half, h, L["Ask them again"], function() K.SummonTo(no.place, no.most) end, { on = true, key = "again" })
	c:Button(x + half + 6, by, half, h, L["See who is open"], function() K.nobody = nil clear() K.RideView("drivers") W.Drive.Button.Refresh() end, { key = "seeopen" })
end

local function rideView(f, c)
	f.list:Hide()
	local B = asks()
	if B then return askView(c, B) end
	if K.nobody and not K.rideEnd and not W.RideActive() then return nobodyView(c, K.nobody) end
	local r = W.RideActive() and W.ride or K.rideEnd
	local over = not W.RideActive()
	local w = K.words or {}
	c:Text(10, 66, W1 - 20, w.title or "", 20, C.gold, "CENTER")
	c:Text(10, 91, W1 - 20, w.sub or "", 11, C.grey, "CENTER")
	c:Pic(60, 114, W1 - 120, 14, "divider")
	c:Text(10, 142, W1 - 20, W.PlaceLabel(r.dest) .. ", " .. ((r.guildRide or r.gifted) and L["free"] or money(W.Num(r.price) or 0)), 15, C.white, "CENTER")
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
			c:Button(K.ROWX, K.ROW, K.ROWW, K.ROWH, L["End this ride"], function() W.EndRide("rider") end, { tip = L["When you have paid another way."] })
		else
			c:Button(K.ROWX, K.ROW, K.ROWW, K.ROWH, L["Cancel ride"], function() W.CancelRide() W.Drive.Button.Refresh() end)
		end
		return
	end
	-- stars: only the driver sees them, and only after a paid ride
	if rateable(r) then
		c:Text(10, 296, W1 - 20, r.rated and L["Thanks, your driver sees your stars"] or L["How was the ride? Only your driver sees it"], 11, C.grey, "CENTER")
		local lit = r.rated and tonumber(r.stars) or 0
		for i = 1, 5 do
			local sx = W1 / 2 - 85 + (i - 1) * 34
			c:Pic(sx + 4, 318, 26, 26, "star", i <= lit and C.gold or r.rated and C.off or C.slot)
			if not r.rated then c:Hit(sx, 314, 34, 34, function() if W.Rate(i) then stay(r, RATED) end end, { key = "star" .. i, tip = W.Plural(i, "%d star", "%d stars") }) end
		end
	end
	local fav, y = W.IsFav(r.driverKey), K.ROW
	c:Button(14, y - K.ROWH - 6, W1 - 28, K.ROWH, fav and L["In your favorites"] or L["Add to my favorites"], function() W.ToggleFav(r.driverKey) end, { on = fav, key = "fav" })
	local function done() K.rideEnd = nil clear() K.PutAway("Ride") W.Drive.Button.Refresh() end
	c:Button(K.ROWX, y, K.ROWHALF, K.ROWH, L["Block driver"], function() W.HideDriver(r.driverKey, true) done() end)
	c:Button(K.ROWX + K.ROWHALF + 6, y, K.ROWHALF, K.ROWH, L["Done"], done, { key = "done" })
end

K.Page("Ride", function(f, c)
	f.list = K.Scroll(f, "ridelist")
	return function()
		c:Begin()
		if K.Riding() then rideView(f, c) else finding(f, c) end
		c:End()
	end
end)
