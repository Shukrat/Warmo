-- Module: Kit.Crew
-- Purpose: the Crew tab. My crew: who is here, who summons and who clicks, each one's share, inviting them all with one press, asking
--   somebody in; the same list for who helps. Find crew: clickers who are free, and warlocks who are short.
-- API: K.crewView ("mine", "add", "find")
-- Uses: Kit.Shell
-- Later: Drive.Core, Drive.Team, Drive.Cut, Drive.Service, Drive.Places, Net.Clickers
-- Events: listens -; fires -
local _, W = ...
W.Module("Kit.Crew", { "Kit.Shell" })
local K = W.Kit
local C, L = K.C, W.L
local function DR() return W.Drive end
local W1 = K.WIDE

K.crewView = "mine"
local st = { who = "", asked = {}, invited = {}, plain = {} }

---------------------------------------------------------------------------
-- Inviting
---------------------------------------------------------------------------

local function inviteOne(name)
	local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or rawget(_G, "InviteUnit")
	if W.LabStranger(name) or W.Restricted() or W.InInstance() then return false end
	return W.Try("invite", f, name)
end
local function mayInvite()
	return not W.InGroup() or DR().IsLeader()
end

-- Everybody of the crew who is missing and online, one after the other. Who once said yes has the invite accepted for them.
local function inviteAll()
	local d, list = DR(), {}
	for _, m in ipairs(d.Crew()) do
		if not m.me and not m.here and not d.KnownOffline(m.name) then list[#list + 1] = m.name end
	end
	if #list == 0 then return K.Toast(L["Everybody who is online is here."], "info") end
	if not mayInvite() then return K.Toast(L["Only the group's leader can invite."], "warn") end
	local room = (d.InRaid() and 40 or 5) - math.max(1, d.GroupSize())
	for i, name in ipairs(list) do
		if i > room then
			K.Toast(L["The group is full. Make it a raid to fit the others."], "warn")
			break
		end
		st.invited[W.Key(name)] = GetTime()
		W.After((i - 1) * 1, function()
			if not inviteOne(name) and ChatFrame_OpenChat and i == 1 then ChatFrame_OpenChat("/invite " .. name) end
		end)
	end
	d.lastInviteAt = GetTime()
end

local WHYNOT = { offline = "They are not online.", badname = "That is not a name.", name = "That is not a name.", member = "You are in somebody's crew yourself." }
local function ask(name)
	name = W.Clean(name or "", 48)
	if name == "" then return end
	local ok, why = DR().OfferCrew(name)
	if not ok then return K.Toast(L[WHYNOT[why or ""] or "That did not work."], "warn") end
	st.who = ""
end

---------------------------------------------------------------------------
-- My crew
---------------------------------------------------------------------------

local function shares()
	local by = {}
	local rows, rule, more = DR().Cut()
	for _, r in ipairs(rows) do by[r.key] = r end
	return by, rule, more
end

-- who summons: a warlock can be told to click for now
local function summons(m)
	local d = DR()
	if not m.warlock or d.CantSummon(m.key) then return false end
	if not d.ChoosesCaster() then return true end
	for _, k in ipairs(d.Summoners()) do if k == m.key then return true end end
	return false
end
local function switchRole(m, all)
	local d, list, every = DR(), {}, true
	for _, o in ipairs(all) do
		if o.warlock and not d.CantSummon(o.key) then
			local on = summons(o)
			if o.key == m.key then on = not on end
			if on then list[#list + 1] = o.key else every = false end
		end
	end
	if #list == 0 then return K.Toast(L["Somebody has to summon."], "warn") end
	if every then return d.SetOpt("chooseCaster", false) end
	d.SetOpt("chooseCaster", true)
	d.SetSummoners(list)
end

local function person(c, x, y, w, m, all, helping, share)
	local d = DR()
	if m.me then c:Rect(x, y, w, 40, C.row, 1) end
	local color = K.Color(m.key, m.warlock)
	if not m.here then color = { color[1], color[2], color[3], 0.6 } end
	c:Slot(x + 6, y + 6, 28, K.Letter(m.name), color)
	c:Text(x + 42, y + 6, w - 42 - 160, K.Short(m.name, "driver") .. (m.me and " (" .. L["you"] .. ")" or ""), 12, color)
	local about
	if not m.here then
		local at = st.invited[m.key]
		about = at and GetTime() - at < 60 and L["Invited, joins by itself"] or d.KnownOffline(m.name) and L["Offline"] or L["Not in your group"]
	elseif m.warlock and not summons(m) then about = L["Only clicks for now"]
	else about = m.app == false and L["Clicks by hand, no addon"] or m.shards and W.Lf("In your group, %d shards", m.shards) or L["In your group"] end
	if m.me then about = m.shards and W.Plural(m.shards, "%d shard", "%d shards") or L["In your group"] end
	local own = not m.me and d.BookOwn(m.key)
	c:Text(x + 42, y + 21, w - 42 - 160, own and L["Yours"] .. " · " .. about or about, 10, own and C.note or C.muted)
	local r = share[m.key]
	c:Text(x + w - 160, y + 6, 58, r and K.Money(r.share) or "", 12, C.bright, "RIGHT")
	if r then
		local n = (r.casts or 0) > 0 and W.Plural(r.casts, "%d summon", "%d summons") or W.Plural(r.clicks or 0, "%d click", "%d clicks")
		c:Text(x + w - 160, y + 21, 58, n, 10, C.muted, "RIGHT")
	end
	local bx = x + w - 94
	if not m.here and not helping then
		c:Button(bx, y + 7, 68, 26, L["Invite"], function()
			if not mayInvite() then return K.Toast(L["Only the group's leader can invite."], "warn") end
			st.invited[m.key] = GetTime()
			if not inviteOne(m.name) and ChatFrame_OpenChat then ChatFrame_OpenChat("/invite " .. m.name) end
		end, { key = "inv" .. m.key })
	else
		local can = not helping and m.warlock and not d.CantSummon(m.key)
		c:Button(bx, y + 7, 68, 26, not m.here and L["Away"] or summons(m) and L["Summons"] or L["Clicks"], function() switchRole(m, all) end,
			{ off = not can, key = "role" .. m.key, tip = can and L["Click to change: summons, or only clicks"] or nil })
	end
	if not helping and not m.me then
		c:Button(x + w - 22, y + 8, 20, 24, nil, function() DR().RemoveCrew(m.name) end, { icon = "x", bare = true, iconSize = 11, ink = C.slot, key = "out" .. m.key, tip = L["Take them out of the crew"] })
	end
	if m.me or m.app == false then return 42 end
	local up = st.more == m.key
	c:Hit(x, y, w - 100, 40, function() st.more = not up and m.key or nil end, { key = "who" .. m.key, tip = not up and K.Short(m.name, "driver") or nil, tipText = L["Click if this is your own character"] })
	if up then
		c:Check(x + 42, y + 41, w - 54, 24, L["This is my own character"], own, function(v) d.SetBookOwn(m.key, v) end,
			{ tip = L["You share your notes on riders, your blocked riders and the requests each of you hears. Tick it on both characters, and only for your own."] })
		return 70
	end
	return 42
end

local function mine(f, c, top)
	local d = DR()
	local helping = not d.IsCaptain()
	local all, share, rule, more = {}, shares()
	for _, m in ipairs(d.Crew()) do
		local t = {}
		for k, v in pairs(m) do t[k] = v end
		all[#all + 1] = t
	end
	local foot = helping and 96 or 128
	local s = f.list
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -top)
	s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, foot)
	s:Show()
	local l, lw, y = s.c, W1 - 26, 0
	l:Begin()
	if helping then
		l:Text(6, y, lw - 12, W.Lf("You're in %s's crew. Your orb glows when there is a portal to click.", K.Short(W.Char().captain, "driver")), 11, C.grey, "LEFT", true)
		y = y + 34
	end
	if #all == 1 then
		l:Text(20, 20, lw - 40, L["Every summon needs three people. Add a friend, or find clickers near you."], 12, C.grey, "CENTER", true)
		y = 60
	end
	-- by place: everybody at a station of theirs, who is not here with me
	local at, places = {}, {}
	for _, x in ipairs(d.Stations()) do
		local g = { place = x.place, off = x.off, station = true, list = {} }
		places[#places + 1] = g
		for _, k in ipairs(x.summoners or {}) do at[k] = g end
		for _, k in ipairs(x.helpers or {}) do at[k] = at[k] or g end
	end
	local home = at[W.myKey] or places[1]
	if not home then
		home = { place = d.Dest(), list = {} }
		places[1] = home
	end
	for _, m in ipairs(all) do
		local g = at[m.key] or home
		g.list[#g.list + 1] = m
	end
	for _, g in ipairs(#all > 1 and places or {}) do
		if #g.list > 0 then
			local here = {}
			for _, m in ipairs(g.list) do if m.here then here[#here + 1] = m end end
			local n = math.min(3, #here)
			local _, _, tw = l:Text(4, y + 8, 0, W.PlaceLabel(g.place), 13, C.gold)
			local _, _, tw2 = l:Text(14 + tw, y + 9, 0, g.off and L["Off, riders can't book it"] or n == 3 and L["Ready"] or W.Lf("Needs %d more to click", 3 - n), 11, g.off and C.muted or n == 3 and C.good or C.warn)
			-- more than one place: each has its own switch
			if g.station and not helping and #d.Stations() > 1 then
				l:Button(lw - 102, y + 5, 42, 21, g.off and L["Off"] or L["On"], function() d.SetStation(g.place, g.off == true) end,
					{ size = 10, on = not g.off, key = "station" .. g.place, tip = W.PlaceLabel(g.place), tipText = L["Off: nobody can book a ride to this place"] })
			end
			if n < 3 and not helping and not g.off then l:Button(20 + tw + tw2, y + 5, 58, 21, L["Find one"], function() K.crewView = "find" end, { size = 10, key = "find" .. g.place }) end
			for i = 1, 3 do l:Pic(lw - 50 + (i - 1) * 15, y + 9, 12, 12, "dot", here[i] and K.Color(here[i].key, here[i].warlock) or C.pip) end
			l:Rect(4, y + 29, lw - 8, 1, C.faint, 2)
			y = y + 32
			for _, m in ipairs(g.list) do y = y + person(l, 0, y, lw, m, all, helping, share) end
			y = y + 8
		end
	end
	l:End()
	s:Fit(lw, y)
	local by = K.TALL - K.HEAD
	c:Rect(1, by - foot + 2, W1 - 2, 1, C.faint, 2)
	if helping then
		local r = share[W.myKey]
		c:Text(18, by - 84, 200, L["Your share this shift"], 13, C.gold)
		c:Text(W1 - 130, by - 84, 112, K.Money(r and r.share or 0), 15, C.white, "RIGHT")
		c:Text(18, by - 65, W1 - 36, W.Plural(r and r.clicks or 0, "%d click.", "%d clicks.") .. " " .. W.Lf("%s pays you by trade.", K.Short(W.Char().captain, "driver")), 11, C.grey)
		c:Button(K.ROWX, K.ROW, K.ROWW, K.ROWH, st.sure and GetTime() - st.sure < 5 and L["Click again to leave"] or L["Leave crew"], function()
			if st.sure and GetTime() - st.sure < 5 then
				st.sure = nil
				d.LeaveCrew()
			else st.sure = GetTime() end
		end, { key = "leave" })
		return
	end
	local _, _, tw = c:Text(18, by - 116, 0, L["Split this shift"], 13, C.gold)
	c:Text(26 + tw, by - 116, 80, K.Money(more.gold), 13, C.white)
	c:Seg(W1 - 142, by - 121, 24, { { "clicks", L["By clicks"], 70 }, { "equal", L["Equal"], 56 } }, rule == "equal" and "equal" or "clicks", function(v) d.SetOpt("cutRule", v) end)
	if rule ~= "equal" then
		c:Text(18, by - 90, 100, L["Warlocks' part"], 11, C.grey)
		c:Slider("part", 112, by - 91, W1 - 130, 0, 100, 5, math.max(0, math.min(100, W.Num(more.pct) or 40)), function(v) return v .. "%" end, function(v) d.SetOpt("cutCaster", v) end)
	end
	c:Text(18, by - 67, W1 - 36, L["Pay your crew by trade. The addon never moves gold."], 10, C.muted)
	local missing = 0
	for _, m in ipairs(all) do if not m.here then missing = missing + 1 end end
	local half = K.ROWHALF
	c:Button(K.ROWX, K.ROW, half, K.ROWH, #all == 1 and L["No crew yet"] or missing == 0 and L["Everyone is here"] or W.Lf("Invite my crew (%d missing)", missing), inviteAll, { off = missing == 0, on = missing > 0, key = "inviteall" })
	c:Button(K.ROWX + half + 6, K.ROW, half, K.ROWH, L["Add someone"], function() K.crewView = "add" end)
end

---------------------------------------------------------------------------
-- Adding somebody
---------------------------------------------------------------------------

local function knownRow(l, y, lw, o)
	l:Slot(6, y + 5, 26, K.Letter(o.name), K.Color(o.key))
	l:Text(40, y + 5, lw - 170, K.Short(o.name), 12, C.white)
	l:Text(40, y + 20, lw - 170, o.about, 10, o.ink or C.muted)
	if o.word then l:Button(lw - 112, y + 6, 106, 25, o.word, o.fn, { size = 11, key = "k" .. o.word .. o.key }) end
	return 38
end

local function adding(f, c, top)
	local d = DR()
	c:Button(10, top - 2, 24, 26, nil, function() K.crewView = "mine" end, { icon = "back", bare = true, ink = C.slot, iconSize = 14, key = "back" })
	c:Text(38, top + 2, 300, L["Add someone to my crew"], 15, C.gold)
	local box = c:Edit("who", 14, top + 34, W1 - 120, 28, { hint = L["Their name"], max = 48, change = function(t) st.who = t end, enter = ask, text = st.who })
	c:Button(W1 - 100, top + 34, 86, 28, L["Ask them"], function() ask(box:GetText()) box:SetText(st.who) end, { on = true })
	c:Text(16, top + 70, W1 - 32, L["They say yes once. After that, your group invites are accepted for them."], 10, C.muted)
	local s = f.list
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -(top + 92))
	s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, K.ROWUP)
	s:Show()
	local l, lw, y, n = s.c, W1 - 26, 0, 0
	l:Begin()
	for k, o in pairs(d.offers or {}) do
		if not d.CrewEntry(k) or o.state ~= "yes" then
			n = n + 1
			if n == 1 then l:Text(6, y + 4, lw, L["Asked"], 11, C.gold) y = y + 24 end
			local late = o.state == "noapp" or o.late
			y = y + knownRow(l, y, lw, { key = k, name = o.name, ink = late and C.warn or C.bright,
				about = o.state == "no" and L["Said no"] or late and L["No answer, may not have the addon"] or L["Asked, waiting for their yes"],
				word = late and L["Add as clicker"] or nil, fn = function() d.AddPlainHelper(o.name) d.offers[k] = nil end })
		end
	end
	local known, seen = {}, {}
	for _, m in ipairs(d.Roster()) do
		if m.key ~= W.myKey and not d.CrewEntry(m.key) and not d.customers[m.key] and not (d.offers or {})[m.key] then
			known[#known + 1], seen[m.key] = { key = m.key, name = m.name, about = L["In your group, not your crew"] }, true
		end
	end
	for k, was in pairs(d.db and d.db.mates or {}) do
		local name = W.NameFromKey and W.NameFromKey(k) or k
		if was ~= "left" and k ~= W.myKey and not seen[k] and not d.CrewEntry(k) and not (d.offers or {})[k] and #known < 14 then
			known[#known + 1] = { key = k, name = name, about = L["In a crew with you before"] }
		end
	end
	if #known > 0 then
		l:Text(6, y + 6, lw, L["People you know"], 11, C.gold)
		y = y + 26
		for _, o in ipairs(known) do
			o.word, o.fn = L["Ask"], function() ask(o.name) end
			y = y + knownRow(l, y, lw, o)
		end
	end
	l:End()
	s:Fit(lw, y)
end

---------------------------------------------------------------------------
-- Finding crew
---------------------------------------------------------------------------

local WHYASK = { class = "Only a warlock who can summon needs clickers.", captain = "You are in somebody's crew. Their warlock looks for clickers.", crew = "Your crew is complete, you need nobody.", off = "Not while another addon drives, or in raid mode." }
local WHYOFFER = { asking = "You are looking for clickers yourself.", driving = "Not while you drive.", crew = "You are in a crew already.", group = "There is a warlock in your group already." }

local function finding(f, c, top)
	local d, Cl = DR(), W.Clickers
	local s = f.list
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -top)
	s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, K.ROWUP)
	s:Show()
	local l, lw, y = s.c, W1 - 26, 0
	l:Begin()
	local function part(title, about, on, flip)
		l:Text(4, y + 4, 230, title, 15, C.gold)
		l:Button(lw - 84, y + 3, 78, 28, on and L["Stop"] or L["Start"], flip, { on = on, key = "flip" .. title })
		local _, h = l:Text(4, y + 24, lw - 100, about, 11, C.grey, "LEFT", true)
		y = y + math.max(38, h + 30)
		l:Rect(4, y, lw - 8, 1, C.faint, 2)
		y = y + 4
	end
	local function row(key, name, about, word, done, fn)
		l:Slot(6, y + 6, 28, K.Letter(name), K.Color(key))
		l:Text(42, y + 6, lw - 140, K.Short(name), 12, C.white)
		l:Text(42, y + 21, lw - 140, about, 10, C.muted)
		l:Button(lw - 84, y + 7, 78, 26, done and (word == L["Invite"] and L["Invited"] or L["Offered"]) or word, fn, { off = done, key = "f" .. word .. key })
		y = y + 42
	end
	local asking = Cl.Asking()
	part(L["I need clickers"], asking and W.Lf("Asking players near you. Stops by itself in %d min.", (Cl.MinutesLeft()) or 1) or L["Asks players near you who said they can click."], asking, function()
		local ok, why = Cl.Ask(not asking)
		if not asking and not ok then K.Toast(L[WHYASK[why or ""] or "That did not work."], "warn") end
	end)
	local n, listed = 0, {}
	local function clicker(o, about)
		if listed[o.key] or d.CrewEntry(o.key) then return end
		listed[o.key] = true
		n = n + 1
		row(o.key, o.name, about, L["Invite"], st.asked[o.key] ~= nil and GetTime() - st.asked[o.key] < 60, function()
			local ok, why = d.InviteClicker(o.name)
			if ok == false and why ~= "failed" then return K.Toast(L[WHYNOT[why or ""] or "That did not work."], "warn") end
			st.asked[o.key] = GetTime()
		end)
	end
	if asking then for _, o in ipairs(Cl.Offers()) do clicker(o, L["answered you, wants to click"]) end end
	for _, o in ipairs(Cl.AvailList()) do clicker(o, W.PlaceLabel(o.place) .. ", " .. L["wants to click"]) end
	if n == 0 then
		l:Text(6, y + 6, lw - 12, asking and L["Nobody has answered yet."] or L["Not asking right now."], 11, C.muted)
		y = y + 28
	end
	y = y + 18
	local offering = Cl.IsAvailable()
	part(L["I can click for others"], offering and L["You're on the list. Warlocks near you can invite you."] or L["Agree on your share before you start."], offering, function()
		local ok, why = Cl.Available(not offering)
		if not offering and not ok then K.Toast(L[WHYOFFER[why or ""] or "That did not work."], "warn") end
	end)
	local list = Cl.List()
	for _, o in ipairs(list) do
		local split = o.split and (o.split.rule == "equal" and L["equal shares"] or W.Lf("clickers get %d%%", 100 - (W.Num(o.split.caster) or 40))) or nil
		row(o.key, o.name, W.PlaceLabel(o.place) .. ", " .. W.Plural(W.Num(o.need) or 1, "needs %d clicker", "needs %d clickers") .. (split and ", " .. split or ""), L["Offer"], o.offered == true, function()
			if not Cl.Offer(o.key) then K.Toast(L["That did not work."], "warn") end
		end)
	end
	if #list == 0 then
		l:Text(6, y + 6, lw - 12, L["Nobody is looking right now."], 11, C.muted)
		y = y + 28
	end
	l:End()
	s:Fit(lw, y)
end

K.Page("Crew", function(f, c)
	f.list = K.Scroll(f, "crewlist")
	return function()
		c:Begin()
		if not DR().on then
			f.list:Hide()
			c:End()
			return
		end
		if K.crewView == "add" and not DR().IsCaptain() then K.crewView = "mine" end
		if st.view ~= K.crewView then
			st.view = K.crewView
			f.list:To(0)
		end
		c:Seg(W1 / 2 - 90, 38, 26, { { "mine", L["My crew"], 90 }, { "find", L["Find crew"], 90 } }, K.crewView == "find" and "find" or "mine", function(v) K.crewView = v end, 12)
		c:Pic(60, 68, W1 - 120, 13, "divider")
		if K.crewView == "find" then finding(f, c, 90) elseif K.crewView == "add" then adding(f, c, 90) else mine(f, c, 90) end
		c:End()
	end
end)
