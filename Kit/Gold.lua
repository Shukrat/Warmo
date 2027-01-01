-- Module: Kit.Gold
-- Purpose: the Gold tab: what driving brought and what riding cost, by day, with every rider, ride and place.
-- Uses: Kit.Shell
-- Later: Drive.Log, Drive.Book, Drive.Ready
-- Events: listens -; fires -
local _, W = ...
W.Module("Kit.Gold", { "Kit.Shell" })
local K = W.Kit
local C, L = K.C, W.L
local function DR() return W.Drive end
local W1 = K.WIDE

local st = { side = "earned", span = "7", view = "who", q = "", who = nil }
local DAY = 86400

local function dayWord(at, short)
	local d = DR()
	local today = d.DayStart(time())
	if at >= today then return L["Today"] end
	if at >= today - DAY and not short then return L["Yesterday"] end
	if at >= today - 6 * DAY then return date(short and "%a" or "%A", at) end
	return date("%b %d", at):gsub(" 0", " ")
end

-- every payment of the time picked: { at, copper, name, place, tip, ride (not more gold for one already counted) }
local function lines(since)
	local d, out = DR(), {}
	if st.side == "earned" then
		d.EachRide(since, function(at, copper, p, more)
			out[#out + 1] = { at = at, copper = copper, name = p[1] or "?", place = p[2] or "", tip = d.TipOf(copper, p, more), ride = not more and copper >= 0 }
		end)
	else
		for _, t in ipairs(W.db.rides or {}) do
			local at = W.Num(t.at) or 0
			if at >= since then
				out[#out + 1] = { at = at, copper = (t.unpaid or t.gift or t.guild) and 0 or W.Num(t.price) or 0, name = t.driver or "?", show = W.Str(t.service), place = t.dest or "", tip = 0, ride = true, saved = W.Num(t.saved) or 0 }
			end
		end
	end
	return out
end

local function bars(list, since)
	local d, out = DR(), {}
	local today = d.DayStart(time())
	if st.span == "today" then
		local first = 24
		for _, r in ipairs(list) do first = math.min(first, tonumber(date("%H", r.at)) or 0) end
		local now = tonumber(date("%H")) or 0
		first = math.max(0, math.min(first, now - 5))
		for h = first, now do out[#out + 1] = { name = date("%I %p", today + h * 3600):gsub("^0", ""), sum = 0, h = h } end
		for _, r in ipairs(list) do
			local b = out[(tonumber(date("%H", r.at)) or 0) - first + 1]
			if b then b.sum = b.sum + r.copper end
		end
	elseif st.span == "all" then
		local by = {}
		for _, r in ipairs(list) do
			local k = date("%Y-%m", r.at)
			if not by[k] then
				by[k] = { name = date("%b", r.at), sum = 0, k = k }
				out[#out + 1] = by[k]
			end
			by[k].sum = by[k].sum + r.copper
		end
		table.sort(out, function(a, b) return a.k < b.k end)
		while #out > 12 do table.remove(out, 1) end
	else
		local n = tonumber(st.span)
		for i = n - 1, 0, -1 do
			local at = d.DayStart(today - i * DAY + 7200)
			out[#out + 1] = { name = n <= 7 and dayWord(at + 1, true) or (i == 0 and L["Today"] or i % 7 == 0 and date("%b %d", at):gsub(" 0", " ") or ""), sum = 0, at = at }
		end
		for _, r in ipairs(list) do
			for i = #out, 1, -1 do
				if r.at >= out[i].at then
					out[i].sum = out[i].sum + r.copper
					break
				end
			end
		end
	end
	return out
end

local function gather(list, key, show)
	local by, out = {}, {}
	for _, r in ipairs(list) do
		local k = key(r)
		local g = by[k]
		if not g then
			g = { k = k, name = show(r), n = 0, sum = 0, last = 0, tip = 0, at = {}, who = r.name }
			by[k], out[#out + 1] = g, g
		end
		g.n, g.sum, g.tip, g.last = g.n + (r.ride and 1 or 0), g.sum + r.copper, g.tip + (r.tip or 0), math.max(g.last, r.at)
		g.at[r.place] = (g.at[r.place] or 0) + (r.ride and 1 or 0)
	end
	return out
end
local function nRides(n) return W.Plural(n, "%d ride", "%d rides") end

K.Page("Gold", function(f, c)
	f.list = K.Scroll(f, "goldlist")
	return function()
		c:Begin()
		local d = DR()
		local earned = st.side == "earned"
		local since = st.span == "today" and d.DayStart(time()) or st.span == "all" and 0 or d.DayStart(time()) - (tonumber(st.span) - 1) * DAY
		local list = lines(since)
		local sum, rides, tips, saved = 0, 0, 0, 0
		for _, r in ipairs(list) do sum, rides, tips, saved = sum + r.copper, rides + (r.ride and 1 or 0), tips + (r.tip or 0), saved + (r.saved or 0) end
		c:Text(10, 36, W1 - 20, K.Money(sum), 20, C.gold, "CENTER")
		c:Text(10, 60, W1 - 20, st.span == "today" and L["since midnight"] or st.span == "all" and (earned and L["since you started driving"] or L["since your first ride"]) or W.Lf("in the last %s days", st.span), 11, C.grey, "CENTER")
		c:Seg(14, 82, 24, { { "earned", L["Earned"], 58 }, { "spent", L["Spent"], 54 } }, st.side, function(v) st.side, st.who = v, nil end)
		c:Seg(W1 - 14 - 229, 82, 24, { { "today", L["Today"], 52 }, { "7", L["7 days"], 56 }, { "30", L["30 days"], 60 }, { "all", L["All time"], 64 } }, st.span, function(v) st.span = v end)
		local open = earned and (W.Num(d.LogTotals(since).open) or 0) or 0
		local stats = { { L["Rides"], tostring(rides) },
			earned and { L["An hour open"], open >= 10 and K.Money(sum / open * 60 - sum / open * 60 % 100) or "-" } or { L["Time saved"], saved >= 60 and W.Lf("%d min", math.floor(saved / 60)) or "-" },
			{ L["Average ride"], rides > 0 and K.Money(sum / rides - sum / rides % 100) or "-" },
			earned and { L["Tips"], K.Money(tips) } or { L["Drivers"], tostring(#gather(list, function(r) return W.Key(r.name) or r.name end, function(r) return r.name end)) } }
		local avg, votes = d.RatingSummary()
		if earned and avg then stats[5] = { L["Stars"], ("%.1f (%d)"):format(avg, votes) } end
		local step = #stats > 4 and 75 or 93
		for i, s in ipairs(stats) do
			local x = 14 + (i - 1) * step
			c:Text(x, 116, step - 5, s[1], 10, C.muted)
			c:Text(x, 129, step - 5, s[2], #stats > 4 and 13 or 14, C.white)
		end
		-- the bars
		local bs, top = bars(list, since), 1
		for _, b in ipairs(bs) do top = math.max(top, b.sum) end
		local n = math.max(1, #bs)
		local gap = n > 12 and 2 or 8
		local bw = (W1 - 28 - gap * (n - 1)) / n
		for i, b in ipairs(bs) do
			local x, h = 14 + (i - 1) * (bw + gap), math.floor(b.sum / top * 66 + 0.5)
			local last = i == #bs
			if h > 0 then c:Rect(x, 240 - h, bw, h, last and C.gold or C.slot, 2) end
			if n <= 12 then c:Text(x - 6, 226 - h, bw + 12, b.sum > 0 and (b.sum >= 100000 and math.floor(b.sum / 10000 + 0.5) .. "g" or K.Money(b.sum)) or "", 10, last and C.gold or C.muted, "CENTER") end
			if b.name ~= "" then c:Text(x - 20, 244, bw + 40, b.name, 10, last and C.gold or C.muted, "CENTER") end
			c:Hit(x, 172, bw, 68, nil, { key = "bar" .. i, tip = (b.name ~= "" and b.name or b.at and date("%b %d", b.at) or "") .. ": " .. K.Money(b.sum) })
		end
		c:Rect(14, 240, W1 - 28, 1, C.faint, 3)
		c:Edit("q", 14, 264, 180, 24, { hint = earned and L["Find a rider"] or L["Find a driver"], text = st.q, size = 11, change = function(t) st.q = t end })
		c:Seg(W1 - 14 - 176, 264, 24, { { "who", earned and L["Riders"] or L["Drivers"], 60 }, { "rides", L["Rides"], 56 }, { "places", L["Places"], 62 } }, st.view, function(v) st.view = v end)
		-- the list
		local s = f.list
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -294)
		s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, K.ROWUP)
		s:Show()
		local l, lw, y = s.c, W1 - 26, 0
		l:Begin()
		local q = st.q:lower()
		local function hit(...)
			if q == "" then return true end
			for _, t in ipairs({ ... }) do if tostring(t):lower():find(q, 1, true) then return true end end
			return false
		end
		local function row(a, b, ink, mid, gold, fn, key)
			l:Text(6, y + 7, 74, a, 10, C.muted)
			l:Text(82, y + 6, 130, b, 12, ink or C.white)
			l:Text(214, y + 7, lw - 214 - 76, mid, 10, C.muted)
			l:Text(lw - 76, y + 6, 68, gold, 12, C.bright, "RIGHT")
			if fn then l:Hit(0, y, lw, 26, fn, { key = key }) end
			y = y + 27
		end
		if #list == 0 then
			l:Text(10, 24, lw - 20, earned and L["No rides yet in this time."] or L["No rides taken in this time."], 12, C.grey, "CENTER")
			y = 50
		elseif st.view == "rides" then
			table.sort(list, function(a, b) return a.at > b.at end)
			local day
			for i, r in ipairs(list) do
				if i > 200 then break end
				if hit(r.name, r.show, r.place) then
					local w = dayWord(r.at)
					if w ~= day then
						day = w
						l:Text(6, y + 7, 200, w, 11, C.gold)
						y = y + 23
					end
					row(date("%I:%M %p", r.at):gsub("^0", ""), r.show or K.Short(r.name, earned and "rider" or "driver"), nil, W.PlaceLabel(r.place), K.Money(r.copper))
				end
			end
		elseif st.view == "places" then
			local g = gather(list, function(r) return W.NormPlace(r.place) end, function(r) return W.PlaceLabel(r.place) end)
			table.sort(g, function(a, b) return a.sum > b.sum end)
			for _, o in ipairs(g) do if hit(o.name) then row(nRides(o.n), o.name, nil, o.n > 0 and W.Lf("%s a ride", K.Money(o.sum / o.n - o.sum / o.n % 100)) or "", K.Money(o.sum)) end end
		else
			local g = gather(list, function(r) return W.Key(r.name) or r.name end, function(r) return r.show or K.Short(r.name, earned and "rider" or "driver") end)
			table.sort(g, function(a, b)
				if a.n ~= b.n then return a.n > b.n end
				return a.last > b.last
			end)
			for i, o in ipairs(g) do
				if i > 120 then break end
				local note = earned and K.Note(o.who) or nil
				if hit(o.name, o.who, note or "") then
					local up = st.who == o.k
					if up then l:Rect(0, y, lw, earned and 108 or 78, C.row, 1) end
					row(nRides(o.n), o.name, K.Color(o.k, not earned), dayWord(o.last) .. (note and "  " .. K.Hex(C.note) .. note .. "|r" or ""), K.Money(o.sum), function() st.who = not up and o.k or nil end, "who" .. o.k)
					if up then
						local at = {}
						for place, k in pairs(o.at) do at[#at + 1] = { place, k } end
						table.sort(at, function(a, b) return a[2] > b[2] end)
						local words = {}
						for j = 1, math.min(3, #at) do words[j] = W.PlaceLabel(at[j][1]) .. " " .. at[j][2] end
						l:Text(12, y, lw - 20, table.concat(words, ", ") .. (o.tip > 0 and ". " .. W.Lf("Tips: %s", K.Money(o.tip)) or ""), 10, C.grey)
						l:Button(12, y + 18, 66, 24, L["Whisper"], function() ChatFrame_OpenChat("/w " .. W.Tell(o.who) .. " ") end, { size = 11, key = "w" .. o.k })
						if earned then
							l:Button(84, y + 18, 60, 24, L["Invite"], function() W.Try("invite", (C_PartyInfo and C_PartyInfo.InviteUnit) or rawget(_G, "InviteUnit"), o.who) end, { size = 11, key = "i" .. o.k })
							l:Button(150, y + 18, 60, 24, L["Block"], function() DR().Blacklist(o.who, "by hand") end, { size = 11, key = "b" .. o.k })
							K.NoteBox(l, 12, y + 47, lw - 24, o.who, o.k)
							y = y + 30
						else
							local fav = W.IsFav(o.k)
							l:Button(84, y + 18, 66, 24, L["Favorite"], function() W.ToggleFav(o.k) end, { on = fav, size = 11, key = "i" .. o.k })
							l:Button(156, y + 18, 60, 24, L["Block"], function() W.HideDriver(o.k, true) end, { size = 11, key = "b" .. o.k })
						end
						y = y + 52
					end
				end
			end
		end
		l:End()
		s:Fit(lw, y + 4)
		local sig = st.side .. st.span .. st.view
		if st.sig ~= sig then
			st.sig = sig
			s:To(0)
		end
		c:End()
	end
end)
