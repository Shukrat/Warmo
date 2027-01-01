-- Module: Kit.Drive
-- Purpose: the Drive tab: the riders with the step each is on and one button that whispers them the right line; the place, the fare and
--   the gift; going online, pausing and stopping; the walk through a first ride; the page for other classes.
-- API: K.Note, K.NoteBox, K.Riders, K.Whisper, K.Bags, K.FareAt, K.SetFare, K.FareBoxes, K.LearnPlan, K.Learn, K.Near
-- Uses: Kit.Shell
-- Later: Drive.*, Net.*
-- Events: login, Listen SETTINGS, On TRADE_SHOW; fires -
local _, W = ...
W.Module("Kit.Drive", { "Kit.Shell" })
local K = W.Kit
local C, L = K.C, W.L
local function DR() return W.Drive end

local st = { part = nil, sent = setmetatable({}, { __mode = "k" }) }
local learn = nil -- the walk through: { at = 1..5, ride = 0..3 }
local W1 = K.WIDE

---------------------------------------------------------------------------
-- One whisper, by one press
---------------------------------------------------------------------------

local SAME = 45 -- s: the button says "Sent" that long
function K.Whisper(c, kind)
	local d = DR()
	local line = W.Str(d.Text(kind, c))
	if not line or line == "" then return false end
	line = line:sub(1, 255)
	local target = W.Tell(c.name)
	st.sent[c] = st.sent[c] or {}
	st.sent[c][kind] = GetTime()
	local ci = rawget(_G, "C_ChatInfo")
	local send = type(ci) == "table" and ci.SendChatMessage or nil
	local ok = false
	if send and not W.IsBlocked("chat") and not W.Restricted() then
		d.WatchEcho({ c })
		ok = W.Try("chat", send, line, "WHISPER", nil, target)
	end
	-- the game takes no line from an addon here: it waits in the chat box for Enter
	if not ok and ChatFrame_OpenChat then ChatFrame_OpenChat("/w " .. target .. " " .. line) end
	if kind ~= "nudge" and kind ~= "next" then d.MarkSent(c, kind) end
	d.Changed()
	return true
end

---------------------------------------------------------------------------
-- Your own note on a rider: only you see it, and characters you marked as yours on Crew
---------------------------------------------------------------------------

function K.Note(name)
	local e = name and DR().BookEntry(name)
	local t = e and W.Str(e.note)
	return t and t ~= "" and (t:gsub("|", "")) or nil
end
function K.NoteBox(c, x, y, w, name, key)
	local function save(t) DR().SetNote(name, t) end
	return c:Edit("note" .. tostring(key), x, y, w, 24, { hint = L["Your note, only you see it"], text = K.Note(name) or "", max = 120, size = 11, enter = save, done = save })
end

local STAGE = { L["Asked"], L["Invited"], L["Waiting"], L["Summoned"], L["Trading"], L["Paid"] }
local function trading(c)
	local t = DR().trade
	return t ~= nil and t.key == c.key
end

-- what the button on a rider's row does: words (nil: no button), the message it sends (or a function), whether that is done. now: the
-- orb has them already
local function buttonOf(c, now)
	local d, s = DR(), c.state
	if s == "lead" then return L["Invite"], function() d.Invite(c) d.Changed() end end
	if s == "queued" then
		if d.ClickInvites(c) then return L["Invite"], function() d.Invite(c) d.Changed() end end
		return L["Tell them"], "next"
	end
	if s == "invited" then return L["Nudge"], "nudge" end
	-- (they are in the group: the whisper above would say "I'll invite you")
	if s == "joined" then
		if now then return nil end
		return L["Next up"], function() d.SetPriority(c) d.Changed() end, c.priority == true
	end
	if s == "summoning" or s == "waiting" then return L["Greet"], "greet", c.greeted end
	if s == "arrived" then return L["Remind"], c.short and "short" or "pay", nil end
	return L["Thank"], (c.paid or 0) > (c.price or 0) and "tip" or "thanks", c.thanked or s == "done"
end

local function stateWords(c)
	local d, s = DR(), c.state
	if trading(c) then
		local m = W.Num(d.trade.money) or 0
		return m > 0 and W.Lf("%s in the trade", K.Money(m)) or L["The trade is open"]
	end
	if s == "lead" then return W.Str(c.want) or L["Wrote about a summon"] end
	if s == "queued" then return L["Waits for room in your group"] end
	if s == "invited" then return L["Not accepted yet"] end
	if s == "joined" then
		if d.units[c.key] and d.Online(d.units[c.key]) == false then return L["Offline"] end
		return L["In your group"]
	end
	if s == "summoning" then return L["Portal is open"] end
	if s == "waiting" then return L["Has the summon, not accepted yet"] end
	if s == "arrived" then return (c.paid or 0) > 0 and W.Lf("Landed, %s missing", K.Money(d.Due(c))) or L["Landed, no trade yet"] end
	if s == "done" then return L["Thanked"] end
	return d.units[c.key] and L["Paid"] or L["Paid, left the group"]
end

local AT = { lead = 1, queued = 1, invited = 2, joined = 3, summoning = 4, waiting = 4, arrived = 4, paid = 6, done = 6 }
function K.Riders()
	local d, out = DR(), {}
	local up = d.button and d.button.plan
	local now = up and up.marks and up.marks[#up.marks] and up.marks[#up.marks].c
	for _, c in ipairs(d.Sorted()) do
		if not c.oops then
			local at = trading(c) and 5 or AT[c.state] or 1
			local r = { c = c, key = c.key, name = K.Short(c.name), at = at, stage = STAGE[at], fare = c.gifted and L["free"] or (c.price or 0) > 0 and K.Money(c.price) or "",
				color = K.Color(c.key), state = stateWords(c), now = now == c or trading(c) }
			r.word, r.send, r.went = buttonOf(c, r.now)
			local last = type(r.send) == "string" and st.sent[c] and st.sent[c][r.send]
			r.sent = r.went or last and GetTime() - last < SAME
			out[#out + 1] = r
		end
	end
	return out
end

---------------------------------------------------------------------------
-- What a place costs. Each place keeps its own fare; the others share one
---------------------------------------------------------------------------

local function fares()
	local c = K.Char()
	if type(c.fares) ~= "table" then c.fares = {} end
	return c.fares
end
K.Fares = fares
function K.Here() return DR().Dest() end
function K.FareAt(place)
	local f = fares()
	return W.Num(f[place or "*"]) or W.Num(f["*"]) or W.Num(W.Char().price) or W.MIN_PRICE
end
function K.SetFare(place, copper)
	copper = math.max(W.MIN_PRICE, math.min(99999900, math.floor(copper)))
	fares()[place or "*"] = copper
	if place == nil or W.SamePlace(place, K.Here()) then DR().SetPrice(K.FareAt(K.Here())) end
	K.Soon()
	return copper
end
-- the fare of a place, typed in gold and silver
function K.FareBoxes(c, key, x, y, h, place, cost, dim)
	c:Coins(key .. tostring(place or "*"), x, y, h, cost, function(copper, left)
		K.SetFare(place, copper)
		if left and copper < W.MIN_PRICE then K.Toast(W.Lf("The lowest fare is %s.", K.Money(W.MIN_PRICE)), "warn") end
	end, dim)
end

-- the fare follows the driver from place to place
local lastPlace
local function followPlace()
	local d = DR()
	if not (d.on and d.IsWarlock() and d.IsCaptain()) or d.PriceFrom() then return end
	local here = d.Dest()
	if here == lastPlace or here == "our spot" then return end
	lastPlace = here
	local f = fares()
	if f["*"] == nil then f["*"] = W.Num(W.Char().price) or W.MIN_PRICE end
	local want = K.FareAt(here)
	if want ~= W.Num(W.Char().price) and d.UnfinishedCount() == 0 then d.SetPrice(want) elseif want ~= W.Num(W.Char().price) then lastPlace = nil end
end

-- What a driver's fare was before they changed it, for ten minutes: seen whenever the fares are looked at. Another place is another fare.
local paid = {} -- [key] = { dest, cost, was, at }
local function wasFare(o, cost)
	local p, t = paid[o.key], GetTime()
	if not p or p.dest ~= o.dest then
		p = { dest = o.dest, cost = cost }
		paid[o.key] = p
	elseif p.cost ~= cost then p.was, p.cost, p.at = p.cost, cost, t end
	return p.was ~= cost and p.at and t - p.at < 600 and p.was or nil
end

-- Refresh: the drivers on the list are asked what they charge now (W.AskFares). Who has answered is known by when they were last heard
local asked = { at = -1000, keys = {} }
local WAIT = 12 -- s: no answer by then is none
function K.AskFares()
	if GetTime() - asked.at < W.Mod("Net.Base").NETK.FARE_GAP then return false end
	local at, near = K.Near()
	local list = {}
	for _, g in ipairs({ at, near }) do for _, o in ipairs(g) do if o.d then list[#list + 1] = o.d end end end
	local keys = W.AskFares(list)
	if not keys then
		K.Toast(L["This account can't send hidden messages, so nobody can be asked."], "warn")
		return false
	end
	asked = { at = GetTime(), keys = keys }
	-- (who hasn't answered by then is asked once more: a whisper, or the answer to one that went out just before, can get lost)
	W.After(W.Mod("Net.Base").NETK.FARE_AGAIN + 0.5, function()
		local late = {}
		for _, d in ipairs(list) do
			local since, now = keys[d.key], W.drivers[d.key]
			if since and now and (now.told or (W.Num(now.heard) or -1) < since) then late[#late + 1] = now end
		end
		if #late > 0 then W.AskFares(late) end
		K.Soon()
	end)
	return true
end
-- how old their word is: "asking now", "just now", "40 sec ago", "no answer"
local function freshness(d)
	local heard, t = not d.told and W.Num(d.heard) or nil, GetTime()
	local since = asked.keys[d.key]
	if since and t - asked.at < 60 and not (heard and heard >= since) then
		return t - asked.at < WAIT and L["asking now"] or L["no answer"]
	end
	if not heard then return nil end
	return t - heard < 10 and L["just now"] or K.Ago(t - heard)
end

-- drivers here and close by, cheapest first, the player among them
function K.Near()
	local d = DR()
	local here = d.Dest()
	local p = W.ExactPlace(here)
	local zone = p and (p.zone or p.name)
	local at, near, lo, hi = {}, {}, nil, nil
	for _, o in ipairs(W.DriversSorted(true)) do
		if o.key ~= W.myKey and o.dest and o.state ~= "closed" and o.state ~= "paused" then
			local c = W.Num(o.price) or 0
			local note = K.DriverNote(o)
			local was, age = wasFare(o, c), freshness(o)
			local row = { d = o, name = W.Str(o.service) or K.Short(o.name, "driver"), cost = c, badge = K.Badge(o.badge), about = K.WaitWords(o) .. (note and ", " .. note or ""),
				news = (was and K.Hex(C.bright) .. W.Lf("was %s", K.Money(was)) .. "|r, " or "") .. (age and age .. ", " or "") }
			if W.SamePlace(o.dest, here) then
				at[#at + 1] = row
				if c > 0 then lo, hi = math.min(lo or c, c), math.max(hi or c, c) end
			else
				local q = W.ExactPlace(o.dest)
				if q and zone and (q.zone or q.name) == zone then
					row.about = W.PlaceLabel(o.dest) .. ", " .. row.about
					near[#near + 1] = row
				end
			end
		end
	end
	at[#at + 1] = { name = L["You"], cost = d.EffectivePrice(), me = true, badge = K.Badge(W.Char().badge), about = d.Amenity.Now() and L["Gift"] .. ": " .. (d.Amenity.Name(d.Amenity.Now()) or "") or "" }
	local function by(a, b)
		if a.cost ~= b.cost then return a.cost < b.cost end
		if (a.me or false) ~= (b.me or false) then return a.me == true end
		return a.name < b.name
	end
	table.sort(at, by)
	table.sort(near, by)
	return at, near, zone, lo, hi
end

-- what lies in the bags and can be traded: { id, icon, name, count }
function K.Bags()
	local out, by = {}, {}
	local cc = rawget(_G, "C_Container")
	if type(cc) ~= "table" then return out end
	for b = 0, W.Num(rawget(_G, "NUM_BAG_SLOTS")) or 4 do
		for i = 1, W.Num(cc.GetContainerNumSlots(b)) or 0 do
			local it = W.Plain(cc.GetContainerItemInfo(b, i))
			local id = type(it) == "table" and W.Num(it.itemID)
			if id and W.Plain(it.isBound) ~= true then
				local r = by[id]
				if not r then
					r = { id = id, icon = it.iconFileID, count = 0, name = W.Str(it.itemName) or DR().Amenity.Name(id) or "?" }
					by[id], out[#out + 1] = r, r
				end
				r.count = r.count + (W.Num(it.stackCount) or 1)
			end
		end
	end
	table.sort(out, function(a, b)
		if (a.count > 1) ~= (b.count > 1) then return a.count > 1 end
		return a.name < b.name
	end)
	return out
end
local function iconOf(id)
	local ci = rawget(_G, "C_Item")
	local f = type(ci) == "table" and ci.GetItemIconByID or rawget(_G, "GetItemIcon")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, id)
	return ok and W.Plain(v) or nil
end
K.IconOf = iconOf

---------------------------------------------------------------------------
-- The advert: one press, one line in one channel
---------------------------------------------------------------------------

local function advert()
	local d = DR()
	local ad = d.NextAd()
	local plan, why, wait = W.AdvertPlan(d.Dest(), d.EffectivePrice(), { text = d.AdvertText(), channel = ad and ad.index })
	return plan, why, wait
end
local function postAdvert()
	local plan, why, wait = advert()
	if not plan then
		return K.Toast(why == "wait" and W.Lf("Your next advert can go out in %d minutes.", math.ceil((wait or 60) / 60)) or why == "channel" and L["You are in none of your advert channels here."]
			or L["That advert can't go out. Look at My advert under Settings, Messages."], "warn")
	end
	local ci = rawget(_G, "C_ChatInfo")
	local send = type(ci) == "table" and ci.SendChatMessage or nil
	if send and W.Try("chat", send, plan.text, "CHANNEL", nil, plan.index) then W.AdvertPosted(plan)
	elseif ChatFrame_OpenChat then ChatFrame_OpenChat(plan.macro) end
end

---------------------------------------------------------------------------
-- The three boxes: place, fare, gift
---------------------------------------------------------------------------

local function line(c, x, y, w, o)
	if o.on then c:Rect(x, y, w, 30, C.row, 1) end
	c:Slot(x + 5, y + 4, 22, o.icon and { item = o.icon } or o.letter, o.on and C.gold or o.rim or C.slot)
	local _, _, tw = c:Text(x + 34, y + 8, 0, o.name, 12, o.on and C.gold or C.white)
	c:Text(x + 40 + tw, y + 9, math.max(10, w - 40 - tw - 70), o.about or "", 10, C.muted)
	c:Text(x + w - 66, y + 8, 60, o.fare or "", 12, C.bright, "RIGHT")
	if o.fn then c:Hit(x, y, w, 30, o.fn, { key = "line" .. o.name }) end
	return 30
end
local function head(c, x, y, text) c:Text(x + 6, y + 5, 340, text, 10, C.muted) return 20 end

local function plusMinus(c, x, y, words, less, more, w)
	c:Button(x, y, 24, 24, "-", less, { size = 14, key = "less" })
	c:Text(x + 24, y + 5, w, words, 12, C.white, "CENTER")
	c:Button(x + 24 + w, y, 24, 24, "+", more, { size = 14, key = "more" })
end

local PART = { place = { "pin", "Where you summon to", 1 }, fare = { "coin", "Your fare", 2 }, gift = { "gift", "Your gift", 3 }, reach = { "search", "Riders", 0 } }
local LEVEL = { ok = C.good, check = C.muted, warn = C.warn, bad = C.bad }
local function part(f, c, y, bottom)
	local d, A = DR(), DR().Amenity
	local x, w = 10, W1 - 20
	local h = bottom - y
	local me = PART[st.part]
	local here = d.Dest()
	c:Box(x, y, w, h, C.box, C.gold)
	c:Pic(x + 10, y + 9, 16, 16, me[1], C.gold)
	c:Text(x + 34, y + 9, 170, st.part == "reach" and L["Who sees you, who is looking"] or L[me[2]], 13, C.gold)
	c:Button(x + w - 26, y + 5, 22, 24, nil, function() st.part = nil end, { icon = "x", bare = true, ink = C.slot, iconSize = 12, key = "shutpart" })
	c:Rect(x + 1, y + 34, w - 2, 1, C.soft, 2)
	-- the box points at the slot it belongs to
	if me[3] > 0 then c:Pic(x + 22 + (me[3] - 1) * 124, bottom - 2, 14, 10, "down", C.gold) end
	local s = f.list
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", f, "TOPLEFT", x + 6, -(y + 38))
	s:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", x + w - 3, -(bottom - 6))
	s:Show()
	local l, lw, yy = s.c, w - 22, 0
	l:Begin()
	if st.part == "reach" then
		local r = K.Reach()
		local n, places, asks, asked = K.Looking()
		yy = 6
		if r then
			l:Pic(6, yy + 2, 10, 10, "dot", LEVEL[r.level])
			l:Text(24, yy, lw - 30, r.line, 13, LEVEL[r.level])
			yy = yy + 18
			if r.todo then
				local _, th = l:Text(24, yy, lw - 30, r.todo, 11, C.body, "LEFT", true)
				yy = yy + th + 4
			end
			yy = yy + 4
			for _, o in ipairs(r.rows) do
				l:Pic(8, yy + 4, 7, 7, "dot", LEVEL[o.level])
				l:Text(24, yy, 170, o.label, 11, C.grey)
				l:Text(lw - 180, yy, 174, o.value, 11, o.level == "ok" and C.white or LEVEL[o.level], "RIGHT")
				yy = yy + 18
			end
		end
		yy = yy + 8
		l:Text(6, yy, lw, n > 0 and W.Plural(n, "%d rider looked in the last 10 minutes", "%d riders looked in the last 10 minutes") or L["Nobody has looked in the last 10 minutes"], 13, n > 0 and C.gold or C.grey)
		yy = yy + 18
		if n > 0 then l:Text(6, yy, lw, asked > 0 and W.Plural(asked, "%d of them asked for a ride", "%d of them asked for a ride") or L["None of them has asked for a ride yet"], 11, C.grey) end
		yy = yy + 20
		if #asks > 0 then
			yy = yy + head(l, 0, yy, L["Asking for a place nobody summons to"])
			for _, o in ipairs(asks) do
				yy = yy + line(l, 0, yy, lw, { name = W.PlaceLabel(o.place), letter = K.Letter(o.place), about = W.Plural(o.riders, "%d rider", "%d riders"), fare = K.Money(o.high) })
			end
		end
		if #places > 0 then
			yy = yy + head(l, 0, yy + 4, L["Asked for in the last hour"]) + 4
			for i = 1, math.min(8, #places) do
				local o = places[i]
				l:Text(24, yy, 200, W.PlaceLabel(o.place), 11, C.body)
				l:Text(lw - 100, yy, 94, tostring(o.n), 11, C.bright, "RIGHT")
				yy = yy + 18
			end
		end
	elseif st.part == "fare" then
		local cost = W.Num(W.Char().price) or 0
		K.FareBoxes(c, "fare", x + w - 32 - K.COINS, y + 5, 24, here, cost)
		local at, near, zone = K.Near()
		local wait = #at + #near > 1 and W.Mod("Net.Base").NETK.FARE_GAP - (GetTime() - asked.at) or nil
		if wait then
			l:Button(lw - 78, yy + 3, 72, 20, L["Refresh"], K.AskFares, { size = 11, off = wait > 0, key = "fares" .. (wait > 0 and "off" or ""), tip = L["Refresh"], tipText = L["Asks the drivers below what they charge right now."] })
		end
		yy = yy + head(l, 0, yy + 3, W.Lf("Drivers at %s", W.PlaceLabel(here))) + 7
		for _, o in ipairs(at) do yy = yy + line(l, 0, yy, lw, { name = o.name, letter = K.Face(o.badge, o.name), about = (o.news or "") .. o.about, fare = K.Money(o.cost), on = o.me, rim = not o.badge and C.lock or nil }) end
		if #near > 0 then
			yy = yy + head(l, 0, yy + 4, W.Lf("Elsewhere in %s", W.PlaceLabel(zone))) + 4
			for _, o in ipairs(near) do yy = yy + line(l, 0, yy, lw, { name = o.name, letter = K.Face(o.badge, o.name), about = o.news .. o.about, fare = K.Money(o.cost), rim = not o.badge and C.lock or nil }) end
		end
	elseif st.part == "place" then
		local mine = W.Char().dest
		local typed = type(mine) == "string" and mine ~= ""
		local ok, stand = pcall(W.DestHere)
		stand = ok and W.Str(stand) or L["Unknown"]
		yy = yy + head(l, 0, yy, L["Where you stand now"])
		yy = yy + line(l, 0, yy, lw, { name = W.PlaceLabel(stand), letter = K.Letter(stand), about = L["follows you by itself"], fare = K.Money(K.FareAt(stand)), on = not typed, fn = typed and function() d.SetDest("") end })
		if typed then yy = yy + line(l, 0, yy, lw, { name = W.PlaceLabel(mine), letter = K.Letter(mine), about = L["you typed this"], fare = K.Money(K.FareAt(mine)), on = true }) end
		-- the crew stands at more than one place: each can be put on hold
		local crewAt = d.IsCaptain() and d.Stations() or {}
		if #crewAt > 1 then
			yy = yy + head(l, 0, yy + 4, L["Places your crew covers, click one to turn it on or off"]) + 4
			for _, o in ipairs(crewAt) do
				yy = yy + line(l, 0, yy, lw, { name = W.PlaceLabel(o.place), letter = K.Letter(o.place), rim = o.off and C.off or C.lock, about = o.off and L["riders can't book it"] or o.ready and L["ready"] or L["needs more people"],
					fare = o.off and L["Off"] or L["On"], fn = function() d.SetStation(o.place, o.off == true) end })
			end
		end
		yy = yy + head(l, 0, yy + 4, L["Fares you have set"]) + 4
		local names = {}
		for name in pairs(fares()) do if name ~= "*" and name ~= stand then names[#names + 1] = name end end
		table.sort(names)
		for _, name in ipairs(names) do
			local g = A.Get(name)
			yy = yy + line(l, 0, yy, lw, { name = W.PlaceLabel(name), letter = K.Letter(name), about = g and L["Gift"] .. ": " .. (A.Name(g) or "") or "", fare = K.Money(K.FareAt(name)) })
		end
		yy = yy + line(l, 0, yy, lw, { name = L["Everywhere else"], letter = "*", fare = K.Money(K.FareAt(nil)) })
		l:Edit("dest", 4, yy + 8, lw - 8, 26, { hint = L["Another name for this place (only if Warmo gets it wrong)"], text = typed and mine or "", max = 32, size = 11, enter = function(t) d.SetDest(t) end })
		yy = yy + 40
	else
		local id = A.Get(here)
		local at = here
		if not id and A.Get(nil) then id, at = A.Get(nil), nil end
		if id then
			c:Text(x + w - 176, y + 10, 34, L["Each"], 11, C.muted, "RIGHT")
			plusMinus(c, x + w - 136, y + 5, tostring(A.Many(at)), function() A.SetMany(at, A.Many(at) - 1) end, function() A.SetMany(at, A.Many(at) + 1) end, 54)
		end
		yy = yy + head(l, 0, yy, id and (at and W.Lf("At %s", W.PlaceLabel(here)) or L["Everywhere"]) or L["No gift here"])
		if id then
			yy = yy + line(l, 0, yy, lw, { name = A.Name(id) or "?", icon = iconOf(id), letter = "?", on = true, about = A.Now() == id and L["goes in when they trade to pay"] or L["none left in your bags"] })
			l:Button(0, yy + 2, 170, 24, at and L["Give it everywhere"] or L["Only here"], function()
				local n = A.Many(at)
				if at then A.Set(nil, id) A.SetMany(nil, n) A.Set(here, nil) else A.Set(here, id) A.SetMany(here, n) A.Set(nil, nil) end
			end, { size = 11, key = "scope" })
			l:Button(176, yy + 2, 90, 24, L["No gift"], function() A.Set(at, nil) end, { size = 11 })
			yy = yy + 30
		end
		yy = yy + head(l, 0, yy + 4, L["In your bags, click one to give it"]) + 4
		local n = 0
		for _, it in ipairs(K.Bags()) do
			if it.id ~= id then
				n = n + 1
				yy = yy + line(l, 0, yy, lw, { name = it.name, icon = it.icon, letter = "?", about = it.count > 1 and "x" .. it.count or "", fn = function() A.Set(here, it.id) end })
			end
		end
		if n == 0 then yy = yy + head(l, 0, yy, L["Nothing in your bags can be traded."]) end
	end
	l:End()
	s:Fit(lw, yy + 4)
	if st.sig ~= st.part then
		st.sig = st.part
		s:To(0)
	end
end

local function slotButton(c, x, y, key, cap, val, more)
	local me = PART[key]
	local on, dim = st.part == key, st.part ~= nil and st.part ~= key
	local a = dim and 0.4 or 1
	local function fade(k) return { k[1], k[2], k[3], a } end
	if on then c:Box(x, y, 122, 44, { 0.227, 0.18, 0.078, 1 }, C.gold) end
	c:Slot(x + 4, y + 5, 34, { icon = me[1] }, on and C.gold or fade(C.slot), on and C.bright or fade(C.gold))
	c:Text(x + 44, y + (more and 2 or 8), 78, cap, 10, on and C.gold or fade(C.muted))
	c:Text(x + 44, y + (more and 14 or 21), 78, val, 12, fade(C.white))
	if more then c:Text(x + 44, y + 29, 80, more, 10, fade(C.note)) end
	c:Hit(x, y, 122, 44, function() st.part = not on and key or nil end, { key = "slot" .. key })
end

---------------------------------------------------------------------------
-- The riders
---------------------------------------------------------------------------

local function riderRow(c, x, y, w, r)
	local d, open = DR(), st.more == r.key
	local extra = {}
	if open then
		local ride = r.c
		local function add(label, fn, tip) extra[#extra + 1] = { label, function() st.more = nil fn() d.Changed() end, tip } end
		if r.at < 3 and not ride.priority and ride.state ~= "lead" then add(L["Next up"], function() d.SetPriority(ride) end, L["Summon them before the others"]) end
		if r.at < 6 and ride.state ~= "lead" then add(L["Paid"], function() d.MarkPaid(ride) end, L["They paid another way, like by mail or to somebody else"]) end
		if ride.giftHeld then add(L["Undo free ride"], function() d.GiftUndo(ride) end) elseif d.CanGift(ride) then add(L["Free ride"], function() d.GiftRide(ride, true) end, L["This one costs them nothing. You can undo it for 5 seconds."]) end
		if d.units[ride.key] then add(L["Not a rider"], function() d.NotRider(ride) end, L["A friend who came along, or somebody who clicks"]) end
		if d.CanOops and d.CanOops(ride) then add(L["Wrong invite"], function() d.Oops(ride) end, L["Says sorry and takes them out of the group with your next click on the orb"]) end
		if d.GetAppState(ride, true) == "ok" then add(L["Get the addon"], function() K.Whisper(ride, "getapp") end, d.Text("getapp", ride)) end
		add(L["Block"], function() d.Blacklist(ride.name, "by hand") end)
	end
	local tall, bx = 42, x + 42
	if open then
		local by = y + 40
		for _, e in ipairs(extra) do
			local bw = #e[1] * (6 + K.TextPlus() * 0.5) + 14
			if bx + bw > x + w - 4 then bx, by = x + 42, by + 26 end
			c:Button(bx, by, bw, 22, e[1], e[2], { size = 11, key = "more" .. e[1] .. tostring(r.key), tip = e[3] and e[1], tipText = e[3] })
			bx = bx + bw + 5
		end
		K.NoteBox(c, x + 42, by + 27, w - 50, r.c.name, r.key)
		tall = by + 57 - y
	end
	if r.now or open then c:Rect(x, y, w, tall, C.row, 1) end
	local note = K.Note(r.c.name)
	c:Hit(x, y, w - 86, 42, function() st.more = not open and r.key or nil end, { key = "rider" .. tostring(r.key), tip = not open and r.name or nil, tipText = (note and note .. "\n" or "") .. L["Click for more: paid, free ride, next up, your note, block"] })
	local ink = r.at == 6 and C.grey or r.now and C.bright or C.body
	c:Slot(x + 6, y + 7, 28, K.Letter(r.name), r.color)
	local _, _, tw = c:Text(x + 42, y + 7, 0, r.name, 12, r.color)
	c:Text(x + 48 + tw, y + 8, 60, r.fare, 10, C.muted)
	c:Text(x + 42, y + 22, w - 42 - 156, note and K.Hex(C.note) .. note .. "|r  " .. r.state or r.state, 10, ink)
	local px = x + w - 148
	c:Text(px, y + 8, 60, r.stage, 10, ink)
	for i = 2, 6 do c:Rect(px + (i - 2) * 12, y + 24, 10, 3, i <= r.at and (r.at == 6 and C.slot or C.gold) or C.pip, 3) end
	local text = type(r.send) == "string" and DR().Text(r.send, r.c) or nil
	if r.word then c:Button(x + w - 82, y + 7, 58, 28, r.sent and type(r.send) == "string" and L["Sent"] or r.word, function()
		if type(r.send) == "function" then r.send() else K.Whisper(r.c, r.send) end
	end, { off = r.sent, key = "say" .. tostring(r.key) .. r.word, size = #r.word > 8 and 11 or 12,
		tip = text and r.name or type(r.send) == "function" and r.c.state == "joined" and L["Summon them before the others"] or nil, tipText = text }) end
	local here = d.JustHere(r.c)
	c:Button(x + w - 22, y + 9, 20, 24, nil, function()
		if not d.JustHere(r.c) then return d.Do("DROP", r.c.name) end
		d.NotRider(r.c)
		K.Toast(W.Lf("%s stays in your group, not as a rider.", r.name), "info")
	end, { icon = "x", bare = true, iconSize = 11, ink = C.slot, key = "x" .. tostring(r.key), tip = L["Take them off the list"],
		tipText = here and L["They never asked for a ride. They stay in your group."] or nil })
	return tall + 1
end

local function raidPage(c, l, lw)
	local d, y = DR(), 0
	for _, r in ipairs(d.RaidQueue()) do
		c = l
		c:Slot(6, y + 6, 24, K.Letter(r.name), K.Color(r.key))
		c:Text(38, y + 10, 140, K.Short(r.name), 12, K.Color(r.key))
		c:Text(180, y + 11, 120, W.Str(r.state) or "", 10, C.muted)
		c:Button(lw - 22, y + 6, 20, 24, nil, function() d.RaidDrop(r.name, "skip") end, { icon = "x", bare = true, iconSize = 11, ink = C.slot, key = "rx" .. tostring(r.key) })
		y = y + 34
	end
	local away = d.NotHere()
	if #away > 0 then
		l:Button(40, y + 8, lw - 80, 28, W.Lf("Summon everyone who isn't here (%d)", #away), function() for _, m in ipairs(away) do d.RaidAdd(m.name) end end, { key = "all" })
		y = y + 44
	end
	return y
end

local function console(f, c)
	local d = DR()
	local raid, open, paused = d.Mode() == "raid", d.IsOpen(), d.IsPaused()
	local t = d.LogTotals(d.DayStart(time()))
	c:Text(16, 8, 100, L["Today"], 10, C.muted)
	local secs, began = d.ShiftTime()
	local gold = K.Money(t.copper)
	if secs and #gold > 7 then gold = K.Money(math.floor(t.copper / 10000) * 10000) end -- (little room beside the time: no silver)
	local _, _, wide = c:Text(16, 20, 0, gold, 15, C.white)
	c:Text(16, 38, 60, L["History"], 10, C.edge)
	-- beside it, left of the orb: how long this shift has been open
	local x = 92
	if secs then
		x = math.max(64, 16 + math.ceil(wide) + 9)
		local m = math.floor(secs / 60)
		c:Text(x, 8, 138 - x, L["Driving"], 10, C.muted)
		c:Text(x, 22, 138 - x, m < 60 and m .. "m" or ("%dh %02dm"):format(math.floor(m / 60), m % 60), 12, paused and C.muted or C.white)
		c:Hit(x - 2, 6, 138 - x, 32, nil, { key = "shift", tip = L["Driving"], tipText = W.Lf("Since %s, breaks not counted.", date("%H:%M", began)) })
	end
	c:Hit(12, 6, x - 16, 46, function() K.Open("Gold") end, { key = "history", tip = L["Your gold and every rider so far"] })
	local riders = K.Riders()
	c:Text(W1 - 116, 8, 100, L["Riders"], 10, C.muted, "RIGHT")
	c:Text(W1 - 116, 20, 100, tostring(#riders), 15, C.white, "RIGHT")
	local w = K.words or {}
	c:Text(10, 58, W1 - 20, w.title or "", 19, C.gold, "CENTER")
	c:Text(10, 82, W1 - 20, w.sub or "", 11, C.grey, "CENTER")
	c:Pic(50, 98, W1 - 100, 13, "divider")
	local bottom = K.ROW - 58
	local top = 114
	if open and not raid then
		local r = K.Reach()
		local n, _, _, _, more = K.Looking()
		c:Rect(12, 114, W1 - 24, 22, C.well, 1)
		if r then
			c:Pic(19, 120, 9, 9, "dot", LEVEL[r.level])
			c:Text(34, 118, W1 - 160, r.line, 11, r.level == "check" and C.grey or LEVEL[r.level])
		end
		c:Text(W1 - 130, 118, 110, n > 0 and W.Lf("%s looking", n .. (more and "+" or "")) or L["nobody looking"], 11, n > 0 and C.bright or C.muted, "RIGHT")
		c:Hit(12, 114, W1 - 24, 22, function() st.part = st.part ~= "reach" and "reach" or nil end, { key = "reach", tip = r and r.line or L["Riders"], tipText = (r and r.todo and r.todo .. "\n" or "") .. L["Click for more"] })
		top = 140
	elseif st.part == "reach" then st.part = nil end
	if st.part and not raid then part(f, c, top, bottom)
	else
		local s = f.list
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -top)
		s:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", W1 - 3, -bottom)
		s:Show()
		local l, lw, y = s.c, W1 - 26, 0
		l:Begin()
		if raid then y = raidPage(c, l, lw)
		else
			if d.WuberHourDue() then
				l:Box(0, y + 2, lw, 62, C.well, C.edge)
				l:Text(10, y + 9, lw - 20, d.WuberHourWindow() == "active" and L["It's Wuber Hour, until 17:20 server time"] or L["Wuber Hour starts at 16:20 server time"], 12, C.gold)
				l:Text(10, y + 25, lw - 20, W.Lf("Drivers who join charge %s at most.", K.Money(W.WUBER_HOUR_PRICE)), 10, C.muted)
				l:Button(10, y + 38, 84, 22, L["Join today"], function() d.WuberHourJoinToday() end, { size = 11, key = "hourjoin" })
				l:Button(100, y + 38, 84, 22, L["Every day"], function() d.WuberHourSetAuto(true) end, { size = 11, key = "hourauto" })
				l:Button(190, y + 38, 84, 22, L["Not today"], function() d.WuberHourSkipToday() end, { size = 11, key = "hourskip" })
				y = y + 70
			end
			-- closed to riders only because clickers logged off: the setting for that, where it is missed
			local off = open and d.IsCaptain() and d.Opt("clickersOffline") ~= true and d.CrewStops() and d.CrewOffNames() or nil
			if off then
				l:Box(0, y + 2, lw, 62, C.well, C.edge)
				l:Text(10, y + 9, lw - 20, W.Lf("Riders can't see you: %s offline", off), 12, C.gold)
				l:Text(10, y + 24, lw - 20, L["You can stay on the list and log them in when somebody books."], 10, C.muted)
				l:Button(10, y + 38, 110, 22, L["Stay on the list"], function() d.SetOpt("clickersOffline", true) end,
					{ size = 11, key = "stayon", tip = L["Keep driving with clickers offline"], tipText = L["You can turn it off under Settings > Crew."] })
				y = y + 70
			end
			for _, r in ipairs(riders) do y = y + riderRow(l, 0, y, lw, r) end
			-- off the list and still in the group: the orb offers to remove them, and here they can stay
			for _, e in ipairs(open and d.Strays() or {}) do
				l:Slot(6, y + 7, 28, K.Letter(e.name), C.grey)
				l:Text(42, y + 7, lw - 160, K.Short(e.name), 12, C.white)
				l:Text(42, y + 22, lw - 160, L["Off the list, still in your group"], 10, C.muted)
				l:Button(lw - 92, y + 8, 86, 26, L["Keep them"], function() d.KeepHere(e.key) end,
					{ key = "keep" .. e.key, tip = L["Keep them in the group"], tipText = L["The orb stops offering to remove them."] })
				y = y + 43
			end
			-- who left owing: blocked by the settings, or decided here
			for _, e in ipairs(d.LeftUnpaidList()) do
				l:Slot(6, y + 7, 28, K.Letter(e.name), C.bad)
				l:Text(42, y + 7, lw - 200, K.Short(e.name), 12, C.white)
				l:Text(42, y + 22, lw - 200, W.Lf("Left without paying %s", K.Money(e.due)), 10, C.bad)
				l:Button(lw - 140, y + 8, 64, 26, L["Block"], function() d.BlockLeftUnpaid(e.key) end, { key = "lub" .. e.key })
				l:Button(lw - 70, y + 8, 64, 26, L["Forget"], function() d.DismissLeftUnpaid(e.key) end, { key = "luf" .. e.key })
				y = y + 43
			end
			if #riders == 0 then
				l:Text(24, 18 + y, lw - 48, open and "Riders with Warmo, Wuber or Wyft can see you. To reach people without an addon, advertise in chat." or L["Set the place, the fare and a gift below, then click the orb."], 12, C.grey, "CENTER", true)
				y = y + 62
			end
			if open and not paused and (#riders == 0 or d.AdvertDue() or d.WuberHourAdvertDue()) then
				local ad = d.NextAd()
				local wait = W.AdvertWait()
				l:Button(lw / 2 - 95, y + 6, 190, 28, wait > 0 and W.Lf("Next advert in %d min", math.ceil(wait / 60)) or ad and W.Lf("Advertise in %s", (ad.name:gsub(" ?%-.*$", ""))) or L["Advertise"], postAdvert,
					{ off = wait > 0, key = "advert", tip = L["Posts one line in public chat"], tipText = d.AdvertText() })
				y = y + 40
			end
			if not open and #riders == 0 and d.InRaid() then
				l:Button(lw / 2 - 95, y + 6, 190, 28, L["Summon my raid"], function() d.SetMode("raid") d.SetRaidRun(true) end)
				y = y + 40
			end
		end
		l:End()
		s:Fit(lw, y)
	end
	local y = K.ROW - 52
	if not raid then
		c:Rect(1, y, W1 - 2, 1, C.faint, 2)
		local _, _, _, lo, hi = K.Near()
		local gift = d.Amenity.Now()
		slotButton(c, 10, y + 4, "place", L["Summon to"], d.MultiStation() and d.StationList() or W.PlaceLabel(d.Dest()))
		slotButton(c, 135, y + 4, "fare", L["Fare"], K.Money(d.EffectivePrice()), d.WuberHourActive() and L["Wuber Hour"] or lo and (lo == hi and W.Lf("others %s", K.Money(lo)) or W.Lf("others %s-%s", K.Money(lo), K.Money(hi))) or nil)
		slotButton(c, 260, y + 4, "gift", L["Gift"], gift and d.Amenity.Name(gift) or L["none"])
	end
	y = y + 52
	local x, half, h = K.ROWX, K.ROWHALF, K.ROWH
	if raid then
		c:Button(x, y, K.ROWW, h, d.IsOpen() and L["Stop raid summons"] or L["Back to riders"], function() if d.IsOpen() then d.SetRaidRun(false) end d.SetMode("sell") end, { key = "raidstop" })
	elseif open then
		c:Button(x, y, half, h, paused and L["Go on"] or L["Pause"], function() d.SetPaused(not paused) end, { on = paused, key = paused and "goon" or "pause" })
		c:Button(x + half + 6, y, half, h, L["Stop driving"], function() K.SetOnline(false) end)
	else
		c:Button(x, y, K.ROWW, h, L["Go online"], function() K.SetOnline(true) end, { on = true })
	end
end

---------------------------------------------------------------------------
-- The first time: five steps
---------------------------------------------------------------------------

function K.Learn(on)
	learn = on ~= false and { at = 1, ride = 0 } or nil
	if learn then K.Open("Drive") else K.Char().learned = true end
	W.Drive.Button.Refresh()
end
local function learning()
	local d = DR()
	if learn then return true end
	if K.learnAsked or K.Char().learned or not d.on or not d.IsWarlock() or d.IsOpen() or next(d.customers) then return false end
	K.learnAsked = true
	if (d.DrivenSoFar().rides or 0) > 0 then
		K.Char().learned = true
		return false
	end
	learn = { at = 1, ride = 0 }
	return true
end

local STEP = {
	{ "Drive and get paid", "a whole ride in three steps" }, { "", "" }, { "Your place and fare", "you can change these any time" },
	{ "Who clicks with you?", "every summon needs three people" }, { "Go online", "click the orb to start" },
}
local RIDE = {
	{ "Summon your rider", "click the orb", "In your group", 3, "Gold glow means click", "Your rider has joined your group. Click the orb, and your character targets them and starts the summoning ritual.", "click" },
	{ "The portal is open", "click the orb to go on", "Portal is open", 4, "Purple means there is a portal", "You hold the ritual. Two other people click the portal, and the summon goes out.", "portal" },
	{ "Your rider is paying", "they open a trade", "1g 50s in the trade", 5, "This click is yours", "The game only lets you accept a trade by hand. Warmo checks the gold, puts your gift in and lights up the Trade button. Here, click the orb.", "click" },
	{ "Paid", "that was a whole ride", "Paid 1g 50s", 6, "That's all of it", "After each ride the orb goes on to the next rider, or waits for one.", "wait" },
}
function K.LearnPlan()
	if K.view ~= "open" or K.tab ~= "Drive" or not learning() then return nil end
	local p = { marks = {}, color = "idle", look = "off", rider = true, title = L[STEP[learn.at][1]], sub = L[STEP[learn.at][2]] }
	if learn.at == 2 then
		local r = RIDE[learn.ride + 1]
		p.title, p.sub, p.look = L[r[1]], L[r[2]], r[7]
		p.mid = learn.ride == 2 and "1g 50s" or nil
		if learn.ride < 3 then p.run, p.step = function() learn.ride = learn.ride + 1 W.Drive.Button.Refresh() end, "learn" .. learn.ride end
	elseif learn.at == 5 then
		p.look, p.step = "click", "learngo"
		p.run = function()
			K.Learn(false)
			K.SetOnline(true)
		end
	end
	return p
end

local function says(c, y, n, title, text)
	c:Slot(30, y, 31, n, C.gold)
	c:Text(74, y, W1 - 104, title, 13, C.white)
	c:Text(74, y + 17, W1 - 104, text, 11, C.grey, "LEFT", true)
	return y + 54
end

local function learnPage(f, c)
	f.list:Hide()
	local d, n = DR(), learn.at
	local w = K.words or {}
	c:Text(10, 58, W1 - 20, w.title or "", 19, C.gold, "CENTER")
	c:Text(10, 82, W1 - 20, w.sub or "", 11, C.grey, "CENTER")
	c:Pic(50, 98, W1 - 100, 13, "divider")
	local y = 126
	local go, goOn = L["Next"], true
	if n == 1 then
		y = says(c, y, "1", L["A rider books you"], L["Warmo invites them to your group."])
		y = says(c, y, "2", L["You click the orb"], L["It summons them. Two other people click the portal."])
		y = says(c, y, "3", L["They land and pay you"], L["They open a trade. Check the gold, then click Trade."])
		local can, shards = not d.CantSummon(W.myKey), d.Shards() or 0
		y = y + 14
		for i, t in ipairs({ { can, can and L["Ritual of Summoning"] or L["You learn Ritual of Summoning at level 20"] }, { shards > 0, shards > 0 and W.Plural(shards, "%d Soul Shard", "%d Soul Shards") or L["No Soul Shards: each summon takes one"] } }) do
			c:Pic(60, y + (i - 1) * 24, 14, 14, t[1] and "check" or "x", t[1] and C.good or C.bad)
			c:Text(82, y + (i - 1) * 24, 260, t[2], 12, t[1] and C.body or C.bad)
		end
		go = L["Try a ride"]
	elseif n == 2 then
		local r = RIDE[learn.ride + 1]
		c:Rect(14, y, W1 - 28, 44, C.row, 1)
		c:Slot(22, y + 8, 28, "P", { 0.85, 0.68, 0.51, 1 })
		c:Text(60, y + 8, 180, L["Practice rider"], 12, C.white)
		c:Text(60, y + 23, 180, L[r[3]], 10, C.bright)
		c:Text(W1 - 100, y + 9, 80, STAGE[r[4]], 10, C.bright)
		for i = 2, 6 do c:Rect(W1 - 100 + (i - 2) * 15, y + 27, 13, 3, i <= r[4] and C.gold or C.pip, 3) end
		c:Text(30, y + 66, W1 - 60, L[r[5]], 14, C.gold, "CENTER")
		c:Text(40, y + 90, W1 - 80, L[r[6]], 12, C.body, "CENTER", true)
		c:Text(20, K.TALL - K.HEAD - 72, W1 - 40, L["This is only practice. Nobody is invited and nothing is sent."], 10, C.muted, "CENTER")
		go, goOn = learn.ride < 3 and L["Skip"] or L["Next"], learn.ride >= 3
	elseif n == 3 then
		local here, cost = d.Dest(), W.Num(W.Char().price) or 0
		c:Slot(30, y, 34, { icon = "pin" })
		c:Text(78, y, 290, L["You summon people to"], 11, C.muted)
		c:Text(78, y + 15, 290, W.PlaceLabel(here), 15, C.white)
		c:Text(78, y + 38, W1 - 110, L["It's always the place you're standing at. Walk somewhere else and it changes by itself."], 11, C.grey, "LEFT", true)
		y = y + 92
		c:Slot(30, y, 34, { icon = "coin" })
		c:Text(78, y + 11, W1 - 110 - K.COINS, L["Each rider pays you"], 11, C.muted)
		K.FareBoxes(c, "learn", W1 - 26 - K.COINS, y + 5, 24, here, cost)
		local _, _, _, lo, hi = K.Near()
		c:Text(78, y + 40, W1 - 110, not lo and L["Nobody else summons here right now."] or cost < lo and W.Lf("Others here take %s to %s, so you are the cheapest.", K.Money(lo), K.Money(hi))
			or cost > hi and W.Lf("Others here take %s to %s. Riders may pick them first.", K.Money(lo), K.Money(hi)) or W.Lf("Others here take %s to %s.", K.Money(lo), K.Money(hi)), 11, C.grey, "LEFT", true)
	elseif n == 4 then
		local here = {}
		for _, m in ipairs(d.Crew()) do if m.here then here[#here + 1] = { name = m.me and L["You"] or K.Short(m.name), key = m.key, lock = m.warlock, me = m.me } end end
		for i = 1, 3 do
			local m = here[i]
			local x = W1 / 2 - 160 + (i - 1) * 112
			c:Slot(x + 26, y, 44, m and K.Letter(m.name) or "", m and K.Color(m.key, m.lock) or C.off)
			c:Text(x, y + 50, 96, m and m.name or L["Empty"], 12, m and C.white or C.muted, "CENTER")
			c:Text(x, y + 66, 96, i == 1 and L["summons"] or L["clicks"], 10, C.muted, "CENTER")
		end
		y = y + 96
		for i, o in ipairs({ { L["I have someone"], L["Invite a friend, any class works"], function() K.crewView = "add" K.Open("Crew") end },
			{ L["Find clickers for me"], L["Asks players near you who said they can click"], function() K.crewView = "find" W.Clickers.Ask(true) K.Open("Crew") end } }) do
			local yy = y + (i - 1) * 54
			c:Button(24, yy, W1 - 48, 46, "", o[3], { key = "who" .. i })
			c:Text(40, yy + 8, W1 - 80, o[1], 13, C.gold)
			c:Text(40, yy + 25, W1 - 80, o[2], 10, C.grey)
		end
		local full = #here >= 3
		c:Text(30, y + 120, W1 - 60, full and L["All three are here. You are ready."] or L["You can go online when all three are in your group. You can do this later, too."], 11, full and C.good or C.grey, "CENTER", true)
		go, goOn = full and L["Next"] or L["Later"], full
	else
		local cost = K.Money(W.Char().price)
		local names = {}
		for _, m in ipairs(d.Crew()) do if m.here then names[#names + 1] = m.me and L["You"] or K.Short(m.name) end end
		for i, t in ipairs({ { "pin", W.PlaceLabel(d.Dest()) }, { "coin", W.Lf("%s a ride", cost) }, { "check", table.concat(names, ", ") } }) do
			c:Slot(70, y + (i - 1) * 46, 34, { icon = t[1] })
			c:Text(118, y + 10 + (i - 1) * 46, 250, t[2], 14, C.white)
		end
		c:Text(40, y + 156, W1 - 80, L["From here the orb always tells you what to do next. When it glows, click it."], 12, C.grey, "CENTER", true)
	end
	local by = K.ROW
	if n > 1 then c:Button(K.ROWX, by, 90, K.ROWH, L["Back"], function() learn.at, learn.ride = n - 1, 0 W.Drive.Button.Refresh() end) end
	for i = 1, 5 do c:Pic(W1 / 2 - 37 + (i - 1) * 16, by + 10, 9, 9, "dot", i == n and C.gold or i < n and C.slot or C.pip) end
	if n < 5 then c:Button(W1 - 104, by, 90, K.ROWH, go, function() learn.at, learn.ride = n + 1, 0 W.Drive.Button.Refresh() end, { on = goOn, key = "go" .. n }) end
end

local function otherClass(f, c)
	f.list:Hide()
	local d = DR()
	local helping = not d.IsCaptain()
	c:Text(10, 58, W1 - 20, helping and W.Lf("You click for %s", K.Short(W.Char().captain, "driver")) or L["Only warlocks can summon"], 19, C.gold, "CENTER")
	c:Text(10, 82, W1 - 20, L["but every summon needs you too"], 11, C.grey, "CENTER")
	c:Pic(50, 98, W1 - 100, 13, "divider")
	local y = says(c, 130, "1", L["Say that you can click"], L["Warlocks near you who are short see your name."])
	y = says(c, y, "2", L["Join one"], L["Their group invites are accepted for you."])
	says(c, y, "3", L["Click the portal, get a share"], L["Your orb glows when it is time to click."])
	local by, half = K.ROW, K.ROWHALF
	c:Button(K.ROWX, by, half, K.ROWH, helping and L["My crew"] or L["I can click"], function() K.crewView = helping and "mine" or "find" K.Open("Crew") end, { on = true, key = "click" })
	c:Button(K.ROWX + half + 6, by, half, K.ROWH, L["I just want a ride"], function() K.Open("Ride") end)
	if not helping then c:Button(60, by - 34, W1 - 120, 24, L["I run the rides for a warlock friend"], function() d.SetRunner(true) end, { bare = true, size = 11, ink = C.edge, tip = L["You invite, set the fare and take the gold. Your friend summons."] }) end
end

K.Page("Drive", function(f, c)
	f.list = K.Scroll(f, "drivelist")
	return function()
		local d = DR()
		c:Begin()
		if not d.on or d.Lock() then
			f.list:Hide()
			c:Text(30, 120, W1 - 60, W.WuberToo() and W.OtherCopy() .. " is on as well. Turn it off in the AddOns list, then type /reload." or L["Another addon drives for you right now."], 13, C.grey, "CENTER", true)
		elseif not d.IsWarlock() and d.Role() ~= "driver" then otherClass(f, c)
		elseif learning() then learnPage(f, c)
		else console(f, c) end
		c:End()
	end
end)

W.OnLogin(function() W.Every(2, function() W.Safe("fare follows", followPlace) end) end)
