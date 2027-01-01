-- Module: Kit.Settings
-- Purpose: the settings window, laid out as the kits' are: the pages down the left with a search, cards of rows on the right.
-- API: K.OpenSettings, K.DrawSettings, K.SettingsShown
-- Uses: Kit.Shell
-- Later: Drive.*, Net.*
-- Events: listens -; fires -
local _, W = ...
W.Module("Kit.Settings", { "Kit.Shell", "Kit.Drive" })
local K = W.Kit
local C, L = K.C, W.L
local function DR() return W.Drive end

local WIDE, TALL, NAV = 730, 540, 168
local win
local st = { page = 1, q = "", fold = {}, msg = nil, draft = {}, why = {} }

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------

local function opt(name, key, tip) -- a driver's switch
	return { kind = "check", name = name, tip = tip, get = function() return DR().Opt(key) == true end, set = function(v) DR().SetOpt(key, v) end }
end
local function sel(name, key, choices, tip)
	return { kind = "pick", name = name, tip = tip, list = choices, get = function() return DR().Opt(key) end, set = function(v) DR().SetOpt(key, v) end }
end
local function base(name, key, tip) -- one of the account's own switches
	return { kind = "check", name = name, tip = tip, get = function() return W.db[key] ~= false end, set = function(v) W.db[key] = v W.Fire("SETTINGS", key) end }
end
local function mine(name, key, def, tip, after) -- a switch of this window
	return { kind = "check", name = name, tip = tip, get = function() if def then return K.DB()[key] ~= false end return K.DB()[key] == true end,
		set = function(v) K.DB()[key] = v if after then after() end end }
end
local function slide(name, min, max, step, get, set, fmt, tip)
	return { kind = "slide", name = name, tip = tip, min = min, max = max, step = step, get = get, set = set, fmt = fmt }
end
local function press(name, label, fn, tip) return { kind = "press", name = name, label = label, fn = fn, tip = tip } end
local function write(name, key, max, get, set, tip) return { kind = "write", name = name, key = key, max = max, get = get, set = set, tip = tip } end

local function pct(v) return v .. "%" end
local function btn() return W.db.drive and W.db.drive.button or {} end

local function regulars()
	local r = W.Char().regulars
	return type(r) == "table" and r or {}
end

local ALL = { { "all", "Everyone", 64 }, { "wuber", "Addon only", 78 }, { "none", "Nobody", 56 } }

local function names(hash, word, fn, none)
	local out = {}
	for k, on in pairs(hash or {}) do
		if on then out[#out + 1] = press(W.NameFromKey and W.NameFromKey(k) or tostring(k), word, function() fn(k) end) end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	if #out == 0 then out[1] = { kind = "words", name = none } end
	return out
end

-- { group, name, words under it, function -> cards { name, rows, fold = words, draw = "me" | "places" | "msgs", at } }
local PAGES = {
	{ "DRIVING", "How you appear", "Your line in the driver list, for everybody on the network.", function() return {
		{ name = "Riders see this", draw = "me" },
		{ name = "Your line", rows = {
			{ kind = "face", name = "Your picture" },
			write("Name riders see", "service", 24, function() return W.Str(W.Char().service) or "" end, function(v)
				local ok, why = DR().SetService(v)
				st.why.service = ok == false and W.Lf("Not saved: %s", W.SpamReason and tostring(why) or tostring(why)) or nil
			end),
			write("Your note", "note", 32, function() return W.Str(W.Char().driverNote) or "" end, function(v)
				local clean = v ~= "" and W.DriverList.CleanNote(v) or nil
				st.why.note = v ~= "" and not clean and L["Not saved: only letters, digits and plain signs, and no links."] or nil
				if clean or v == "" then W.Char().driverNote = clean W.Fire("SETTINGS", "driverNote") end
			end),
			{ kind = "check", name = "Add the gift to my note", get = function() return W.Char().giftNote ~= false end, set = function(v) W.Char().giftNote = v W.Fire("SETTINGS", "amenity") end },
		} } } end },
	{ "DRIVING", "Places and gifts", "What each place costs, and what riders get.", function() return {
		{ name = "Your places", draw = "places" },
		{ name = "Prices", rows = {
			opt("Guildies ride free", "guildHouse", "Riders from your guild pay nothing when they book you."),
			{ kind = "check", name = "Join Wuber Hour every day", tip = "From 16:20 to 17:20 server time, drivers who join charge 67s at most. Off: Drive asks you each day.",
				get = function() return W.Char().wuberHourAuto == true end, set = function(v) DR().WuberHourSetAuto(v) end },
			opt("Skip requests that offer less than my price", "skipLowOffers"),
			slide("Still take offers from", 0, 200, 5, function() return (tonumber(W.Char().lowestPrice) or 0) / 1000 end, function(v) DR().SetLowestPrice(v > 0 and v * 1000 or nil) end, function(v) return v == 0 and L["off"] or K.Money(math.max(W.MIN_PRICE, v * 1000)) end, "Somebody who offers less than your price, but at least this, gets the ride for what they offered."),
			slide("Regulars after so many rides", 0, 20, 1, function() return tonumber(regulars().after) or 0 end, function(v) DR().SetRegularsPart("after", v) end, function(v) return v == 0 and L["off"] or tostring(v) end),
			slide("Regulars get off", 0, 50, 5, function() return tonumber(regulars().off) or 0 end, function(v) DR().SetRegularsPart("off", v) end, pct),
		} } } end },
	{ "DRIVING", "Getting riders", "Who gets in, and how they hear about you.", function() return {
		{ name = "Inviting", rows = {
			opt("Invite riders who book or whisper me", "autoInvite"),
			{ kind = "check", name = "Invite public chat riders", tip = "Reads public chat and invites who asks for a summon to your place.", get = function() return DR().Opt("autoPublic") == true end, set = function(v) DR().SetAutoPublic(v) end },
			opt("List everybody who joins my group", "listAll", "Off: only who asked for a ride is a rider. Friends and guards you invite stay out of the list."),
			slide("Group size", 2, 40, 1, function() local v = tonumber(DR().Opt("maxGroup")) or 0 return v < 3 and 2 or v end, function(v) DR().SetOpt("maxGroup", v) end, function(v) return v < 3 and L["Auto"] or tostring(v) end, "Auto: 5, or 10 with a crew of three or more. Over 5 the game asks once for a raid."),
		} },
		{ name = "Chat adverts", rows = {
			write("Advertise in", "adChannels", 100, function() return W.Str(DR().Opt("adChannels")) or "" end, function(v) DR().SetOpt("adChannels", v) end, "Names or numbers of channels, with commas between."),
			slide("Remind me to advertise every", 0, 60, 15, function() return tonumber(DR().Opt("adEvery")) or 0 end, function(v) DR().SetOpt("adEvery", v) end, function(v) return v == 0 and L["never"] or v .. " min" end),
		} },
		{ name = "Alerts", rows = { mine("Tell me when a rider comes", "waiting", true) } },
		{ name = "More", fold = "public replies, request words, busy whisper", rows = {
			opt("Whisper back to public requests", "autoReply"),
			opt("Count mage portal requests too", "answerPortals"),
			opt("Show requests from public chat", "watchPublic"),
			write("Read these channels", "watchChannels", 100, function() return W.Str(DR().Opt("watchChannels")) or "" end, function(v) DR().SetOpt("watchChannels", v) end),
			write("Request words", "keywords", 120, function() local v = DR().Opt("keywords") return type(v) == "table" and table.concat(v, " ") or "" end, function(v) DR().SetOpt("keywords", v) end, "A whisper with one of these words is a request."),
			sel("Whisper to riders already in a group", "busyWhisper", ALL),
			{ kind = "check", name = "List me for new riders", tip = "Your name may ship in a starter list, so new riders find you.", get = function() return W.Char().starter ~= false end, set = function(v) W.Char().starter = v end },
		} } } end },
	{ "DRIVING", "Messages", "Click one to change it. It saves as you type.", function() return {
		{ name = "On the rider buttons", draw = "msgs", at = "b" }, { name = "Other whispers to riders", draw = "msgs", at = "w" }, { name = "Chat and group", draw = "msgs", at = "g" },
		{ name = "All messages", rows = {
			{ kind = "check", name = "Write to other players in English", get = function() return DR().Opt("writeEnglish") == true end, set = function(v) DR().SetOpt("writeEnglish", v) end },
			sel("How whispers leave", "whisperMode", { { "auto", "One click", 66 }, { "box", "Chat box", 64 }, { "off", "Off", 40 } }, "One click: they go out with your click. Chat box: they are typed for you, Enter sends them."),
			press("Put every message back", "Reset all", function() for _, k in ipairs(DR().TEMPLATE_ORDER) do DR().SetTemplate(k, nil) end st.draft = {} end),
		} } } end },
	{ "DRIVING", "Summoning", "The orb and what it does for you.", function() return {
		{ name = "The orb", rows = {
			press("See how driving works again", "Show me", function() K.HideSettings() K.Learn(true) end),
			{ kind = "key", name = "Key for the orb" },
			slide("Orb size when shrunk", 50, 150, 10, function() return K.DB().orbSize or 100 end, function(v) K.DB().orbSize = v DR().Button.Place() end, pct),
		} },
		{ name = "While you summon", rows = {
			opt("Only cast with a Soul Shard", "needShards"),
			opt("Ask the raid to click the portal", "raidclick"), opt("Whisper raiders when their summon starts", "raidsum"),
			opt("Call out summons in group chat", "summonCallout"),
			slide("Warn me at this many shards", 0, 10, 1, function() return tonumber(DR().Opt("lowShards")) or 0 end, function(v) DR().SetOpt("lowShards", v) end, function(v) return v == 0 and L["never"] or tostring(v) end),
		} },
		{ name = "Pausing", rows = { opt("Pause when I am away, in an instance or on a flight", "autoPause"), opt("Pause when a rider has waited 4 minutes", "awayGuard") } } } end },
	{ "DRIVING", "Getting paid", "The trade, thanks and riders who leave.", function() return {
		{ name = "The trade", rows = {
			opt("Open the trade for a rider who landed", "autoTrade"), opt("Remind riders who have not paid", "remindPay"),
			{ kind = "pick", name = "Remove riders after the thanks", list = { { "now", "At once", 56 }, { "full", "When full", 66 }, { "off", "Off", 40 } },
				get = function() return DR().Opt("kickAfter") == false and "off" or DR().Opt("kickNow") == true and "now" or "full" end,
				set = function(v) DR().SetOpt("kickAfter", v ~= "off") DR().SetOpt("kickNow", v == "now") end },
		} },
		{ name = "Riders who leave without paying", rows = {
			{ kind = "pick", name = "What to do", list = { { "off", "Nothing", 58 }, { "quiet", "Block", 48 }, { "tell", "Block and tell them", 118 } },
				get = function() return DR().Opt("autoBlock") ~= true and "off" or DR().Opt("tellBlocked") == true and "tell" or "quiet" end,
				set = function(v) DR().SetOpt("autoBlock", v ~= "off") DR().SetOpt("tellBlocked", v == "tell") end },
		} },
		{ name = "More", fold = "smaller payments, mail", rows = {
			opt("Count a smaller payment as paid", "acceptUnder"), sel("Whisper about paying by mail", "mailWhisper", ALL),
		} } } end },
	{ "RIDING", "Booking", "What you see on Ride, and what happens by itself.", function() return {
		{ name = "The driver list", rows = {
			slide("Hide fares above", 1, 20, 1, function() return tonumber(K.DB().hideAbove) or 20 end, function(v) K.DB().hideAbove = v < 20 and v or nil end, function(v) return v >= 20 and L["show all"] or v .. "g" end),
			mine("Show drivers whose group is full", "showFull", false), base("Show warlocks who only advertise in chat", "heardSellers"),
		} },
		{ name = "On the maps", rows = {
			mine("Show summons on the maps", "maps", false, "A small portal on every place somebody summons to, on the world map and the flight master's map. Point at it for who and how much, click it to book. A button in the corner of the world map hides them for a while.", function() K.DB().mapsHidden = nil W.Fire("SETTINGS", "maps") end),
		} },
		{ name = "Once I have booked", rows = {
			base("Accept my driver's group invite", "autoAccept"), base("Leave the group after I pay", "autoLeave"),
			{ kind = "pick", name = "Tip", list = { { 0, "None", 44 }, { 1000, "10s", 40 }, { 2500, "25s", 40 }, { 5000, "50s", 40 } }, get = function() return tonumber(K.DB().tip) or 0 end, set = function(v) K.DB().tip = v end },
		} },
		{ name = "Thank my driver", rows = {
			base("Whisper them after I pay", "thankWhisper"),
			write("What I say", "thank", 120, function() return W.Str(W.db.thankText) or "" end, function(v) if W.ValidateThankText(v) then W.db.thankText = v st.why.thank = nil else st.why.thank = L["Not saved: that line can't be sent."] end end),
		} } } end },
	{ "RIDING", "Tell me when", "Pop-ups and sounds while you do something else.", function()
		local rows = names(W.db.watch, "Stop waiting", function(k) W.db.watch[k] = nil W.Fire("SETTINGS", "watch") end, "No places. Pick one on Ride and press Tell me.")
		rows[#rows + 1] = slide("Only below", 1, 20, 1, function() return tonumber(K.DB().watchMost) or 20 end, function(v) K.DB().watchMost = v < 20 and v or nil end, function(v) return v >= 20 and L["any fare"] or v .. "g" end)
		return {
		{ name = "My ride", rows = { mine("My driver invites me", "tellInvite", true), mine("The summon is ready to accept", "tellSummon", true), mine("Play a sound as well", "rideSound", true) } },
		{ name = "Places I wait for", rows = rows },
		{ name = "Favorite drivers", rows = { mine("A favorite comes online", "favOnline", true) } } } end },
	{ "RIDING", "My drivers", "Favorites, and drivers you never want again.", function() return {
		{ name = "Favorites", rows = names(W.db.favs, "Remove", function(k) W.ToggleFav(k) end, "None yet. Click a driver on Ride, then Favorite.") },
		{ name = "Blocked drivers", rows = names(W.db.hidden, "Unblock", function(k) W.HideDriver(k, false) end, "Nobody is blocked.") } } end },
	{ "WARMO", "Look", "The same choices as your kits.", function() return {
		{ name = "Window", rows = {
			slide("Size", 60, 160, 5, function() return math.floor(DR().Scale() * 100 + 0.5) end, function(v) DR().SetScale(v / 100) if K.win then K.win:SetScale(DR().Scale()) end end, pct),
			{ kind = "pick", name = "Text size", tip = "Only the words. Size makes the whole window bigger.", list = { { 0, "Normal", 58 }, { 1, "Large", 50 }, { 2, "Larger", 54 } },
				get = function() return K.TextPlus() end, set = function(v) K.SetTextPlus(v) end },
			{ kind = "check", name = "Minimap button", tip = "Right-click it for Ride, Drive and Settings. Without it, type /warmo settings to get back here.", get = function() return W.db.minimapHidden ~= true end, set = function(v) W.db.minimapHidden = not v K.SyncMinimap() end },
			mine("Sounds", "sounds", true),
			{ kind = "check", name = "Keep the orb still", tip = "The portal in the orb stops turning.", get = function() return W.db.reduceMotion == true end, set = function(v) W.db.reduceMotion = v end },
			{ kind = "pick", name = "Server type", tip = "Who you can meet depends on it. Change it only if the network has it wrong.", list = { { "PvE", "PvE", 40 }, { "PvP", "PvP", 40 }, { "RP", "RP", 34 }, { "RPPvP", "RP-PvP", 54 }, { "HC", "Hardcore", 62 } },
				get = function() return (tostring(W.Ruleset() or ""):match("%-(%a+)$")) end,
				set = function(v)
					local region = tostring(W.Ruleset() or ""):match("^(%u%u)%-") or (type(GetCurrentRegion) == "function" and GetCurrentRegion() == 3 and "EU") or "US"
					W.SetRuleset(region .. "-" .. v)
				end },
			press("Put the orb back where it started", "Reset", function() DR().ResetPosition() end),
		} },
		{ name = "Version", rows = {
			{ kind = "words", name = K.VersionLine() },
			{ kind = "check", name = "Tell me when a newer Warmo is out", tip = "One line in your own chat window, once a day at most.", get = function() return W.db.updateNotes ~= false end,
				set = function(v) W.db.updateNotes = v W.Fire("SETTINGS", "updateNotes") end },
		} } } end },
	{ "WARMO", "Crew", "Who is in it, and the split, are on the Crew tab.", function() return {
		{ name = "Your crew", rows = {
			opt("Accept my crew's invites", "autoAccept"), opt("Take turns", "takeTurns", "The warlock with the most Soul Shards summons next."),
			opt("Share rider notes with my own characters", "shareNotes", "Say which are yours on the Crew tab: click them there."),
			opt("Open with my crew on call", "crewOnCall", "Go online before your clickers are in the group."),
			opt("Keep driving with clickers offline", "clickersOffline", "For power users: stay open and take riders while your clickers are logged out. Log them in when a rider is waiting; nothing is summoned until enough of them can click."),
			mine("Call me when there is a portal to click", "callClick", true),
			mine("The orb clicks the portal for me", "orbPortal", true, "Face the portal and click the orb, or press its key. For as long as the portal is up, Warmo changes the game's interact settings; yours come back after."),
			{ kind = "check", name = "I run the rides for a warlock friend", tip = "For other classes: you invite, set the fare and take the gold. Your friend summons.", get = function() return W.Char().runner == true end, set = function(v) if DR().IsCaptain() then DR().SetRunner(v) end end },
		} } } end },
	{ "WARMO", "Second account", "Get called on another account when your crew needs you.", function()
		local bell = W.db.drive and W.db.drive.bell or {}
		return {
		{ name = "On the account that drives", rows = {
			{ kind = "write", keep = true, name = "Character to alert", key = "bell", max = 40, tip = "A character on your other account. It gets a banner when a rider books, whispers or pays, or when the orb needs a click.",
				get = function() return W.Str(bell.name) or "" end, set = function(v)
					if v == (W.Str(bell.name) or "") then return end
					local ok, why = DR().BellSet(v)
					st.why.bell = ok == false and W.Lf("Not saved: %s", W.Str(why) or "?") or nil
				end },
			press("Send a test alert", "Test", function()
				local ok, why = DR().BellTest()
				K.Toast(ok and (why == "here" and L["This is the character that gets the alerts."] or L["Sent. Look at your other account."]) or W.Str(why) or L["That did not work."], ok and "info" or "warn")
			end),
		} },
		{ name = "On the account that gets the alerts", rows = {
			{ kind = "words", name = "The first alert asks you if it's yours. Say Yes once." },
			{ kind = "check", name = "Only take alerts from my own captain", tip = "Tick this when this character is in your crew too.", get = function() return DR().AlertWindow() end, set = function(v) DR().SetAlertWindow(v) end },
			press("Forget who alerts me", "Forget", function() DR().BellForget() K.Toast(L["Forgotten. The next alert asks you again."], "info") end),
		} } } end },
	{ "WARMO", "Blocked riders", "They cannot book you.", function()
		local rows = {}
		for _, b in ipairs(DR().BlockedList()) do
			if #rows < 100 then rows[#rows + 1] = press(K.Short(b.name or b.key) .. (W.Str(b.reason) and "  " .. K.Hex(C.muted) .. b.reason .. "|r" or ""), "Unblock", function() DR().Unblacklist(b.name or b.key) end) end
		end
		if #rows == 0 then rows[1] = { kind = "words", name = "Nobody is blocked." } end
		rows[#rows + 1] = write("Block somebody", "blockname", 48, function() return "" end, function() end, "Type a name, then press Enter.")
		rows[#rows].enter = function(v) if v ~= "" then DR().Blacklist(v, "by hand") end end
		return { { name = "Blocked", rows = rows } } end },
}

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------

local MSG = {
	{ "b", "nudge", "Nudge", "when they haven't accepted your invite", "Nudge button" },
	{ "b", "next", "You're next", "when they are first in line", "Tell them button", "Send it by itself when they reach the front" },
	{ "b", "greet", "Greeting", "when you start their summon", "Greet button", "Send it by itself when you start their summon" },
	{ "b", "pay", "Welcome, please pay", "when they land", "Remind button", "Send it by itself 25 seconds after they land, once" },
	{ "b", "thanks", "Thanks", "when they have paid", "Thank button" },
	{ "w", "price", "Price", "when someone asks what it costs" }, { "w", "offer", "Offer", "to a buyer in public chat, with the invite" },
	{ "w", "where", "Where to?", "when the place isn't known" }, { "w", "busy", "Already in a group", "when they can't be invited" },
	{ "w", "tip", "Thanks for the tip", "when they pay more than your price" }, { "w", "short", "Paid too little", "when the trade is short" },
	{ "w", "oops", "Oops, wrong invite", "when you undo a wrong invite" }, { "w", "refuse", "Blocked", "to a blocked player who asks" },
	{ "w", "getapp", "Get the addon", "to a rider without it, when you pick it" },
	{ "g", "advert", "My advert", "public chat, when you advertise" }, { "g", "callsum", "Ask a summoner", "group chat, to a warlock without the addon" },
	{ "g", "raidsum", "Raid summon", "to a raider, when their summon starts" }, { "g", "raidclick", "Click the portal", "raid chat, when you need clickers" },
}
local SAID = { name = "Name", dest = "Place", price = "Price", service = "My name", keyword = "Request word", paid = "What they paid", due = "What they owe", reason = "Reason", places = "My places",
	summoner = "Summoner", caster = "Who summons", guild = "Guild", payto = "Pay to" }
local function sample(kind)
	local price = W.Num(W.Char().price) or 10000
	return { name = "Ysolde", key = "ysolde", price = price, paid = kind == "tip" and price * 1.2 or kind == "short" and price * 0.6 or price, state = "arrived", reason = "left without paying", summoner = "Harlan", caster = W.myKey }
end

local function message(l, x, y, w, m)
	local d = DR()
	local kind, open = m[2], st.msg == m[2]
	local text = st.draft[kind] or d.Template(kind) or ""
	local ok, shown = pcall(d.Text, kind, sample(kind), st.draft[kind])
	shown = ok and W.Str(shown) or text
	local top = y
	local _, _, tw = l:Text(x + 22, y + 6, 0, L[m[3]], 12, open and C.gold or C.white)
	l:Text(x + 30 + tw, y + 7, w - tw - 130, L[m[4]], 10, C.muted)
	if m[5] then l:Text(x + w - 100, y + 7, 92, L[m[5]], 10, C.note, "RIGHT") end
	l:Pic(x + 6, y + 8, 10, 10, open and "down" or "right", C.slot)
	l:Hit(x, y, w, 38, function() st.msg = not open and kind or nil end, { key = "msg" .. kind })
	if not open then
		l:Text(x + 22, y + 22, w - 32, shown, 10, C.grey)
		return 42
	end
	y = y + 26
	local box = l:Edit("msg" .. kind, x + 22, y, w - 32, 62, { text = text, max = 400, lines = true, size = 11, change = function(t)
		st.draft[kind] = t
		local fine, why = d.SetTemplate(kind, t)
		st.why[kind] = fine == false and W.Lf("Not saved: %s", W.Str(why) or "?") or nil
	end, done = function() if not st.why[kind] then st.draft[kind] = nil end end })
	y = y + 68
	local cx, used = x + 22, {}
	local words = { "name", "dest", "price", "service" }
	for k in (d.TEMPLATES[kind] or ""):gmatch("{(%w+)}") do words[#words + 1] = k end
	for _, k in ipairs(words) do
		if SAID[k] and not used[k] then
			used[k] = true
			local label = "+ " .. L[SAID[k]]
			local bw = #label * (5.6 + K.TextPlus() * 0.5) + 14
			if cx + bw > x + w - 10 then cx, y = x + 22, y + 24 end
			l:Button(cx, y, bw, 21, label, function()
				local t = (box:GetText() or ""):gsub("%s*$", "") .. " {" .. k .. "}"
				box:SetText(t)
				st.draft[kind] = t
				box.o.change(t)
			end, { size = 10, key = "chip" .. kind .. k })
			cx = cx + bw + 5
		end
	end
	y = y + 28
	local why = st.why[kind]
	local _, h = l:Text(x + 22, y, w - 130, why or shown, 11, why and C.bad or C.bright, "LEFT", true)
	l:Text(x + w - 100, y, 90, W.Lf("%d of 255", #shown), 10, #shown > 255 and C.bad or C.muted, "RIGHT")
	y = y + math.max(18, h + 6)
	if m[6] then l:Check(x + 22, y, w - 110, 22, L[m[6]], d.LineOn(kind), function(v) d.SetLineOn(kind, v) end, { size = 11 }) end
	l:Button(x + w - 66, y, 56, 22, L["Reset"], function() d.SetTemplate(kind, nil) st.draft[kind], st.why[kind] = nil, nil box:SetText(d.Template(kind) or "") end, { size = 10, key = "reset" .. kind })
	y = y + 30
	l:Rect(x, top, w, y - top, C.row, 1)
	return y - top + 4
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------

local function meCard(l, x, y, w)
	local d, A = DR(), DR().Amenity
	local name = W.Str(W.Char().service)
	if not name or name == "" then name = W.Str(W.myName) or W.Me() end
	local badge = K.Badge(W.Char().badge)
	l:Slot(x + 10, y + 8, 32, K.Face(badge, name), badge and C.slot or C.lock)
	local _, _, tw = l:Text(x + 52, y + 8, 0, name, 13, C.white)
	local medal, rank = K.Rank(d.RankCount())
	if medal then
		l:Pic(x + 58 + tw, y + 9, 14, 14, medal)
		l:Hit(x + 56 + tw, y + 7, 18, 18, nil, { key = "rank", tip = rank })
	end
	-- (what riders on Warmo read: the note, and the gift under it)
	local own, id, many = K.DriverNote({ note = W.DriverList.Note(), service = name, name = W.Me() }), A.Now()
	local gift = id and W.Char().giftNote ~= false and A.Words(id, many) or nil
	local more = own and gift and 15 or 0
	l:Text(x + 52, y + 25, w - 160, own or gift or "", 11, C.note)
	if more > 0 then l:Text(x + 52, y + 40, w - 160, gift, 11, C.note) end
	l:Text(x + w - 150, y + 9, 76, K.Money(W.Char().price), 13, C.bright, "RIGHT")
	l:Button(x + w - 66, y + 9, 56, 27, L["Book"], nil, { off = true })
	local wire = W.Str(W.DriverList.NoteWire()) or ""
	l:Text(x + 10, y + 50 + more, w - 20, more > 0 and wire ~= own .. " - " .. gift and "Riders on Wuber or Wyft see 32 letters at most: " .. wire
		or L["Place, fare and gift come from Places and gifts. The wait is worked out from your riders."], 10, C.muted)
	return 70 + more
end

local function placesCard(l, x, y, w)
	local A, top = DR().Amenity, y
	l:Text(x + 8, y + 4, 140, L["Place"], 10, C.muted)
	l:Text(x + 170, y + 4, 90, L["Fare"], 10, C.muted)
	l:Text(x + 290, y + 4, 160, L["Gift, and how many"], 10, C.muted)
	y = y + 20
	local list, seen = {}, {}
	local function add(p) if p and p ~= "our spot" and not seen[p] then seen[p] = true list[#list + 1] = p end end
	add(DR().Dest())
	for p in pairs(K.Fares()) do if p ~= "*" then add(p) end end
	local am = W.Char().amenity
	for p in pairs(type(am) == "table" and am.places or {}) do add(p) end
	table.sort(list)
	list[#list + 1] = false
	for _, p in ipairs(list) do
		local at = p or nil
		local cost, id = K.FareAt(at), A.Get(at)
		local set = at == nil or K.Fares()[at] ~= nil
		l:Text(x + 8, y + 8, 156, at and W.PlaceLabel(at) or L["Everywhere else"], 12, C.white)
		K.FareBoxes(l, "f", x + 168, y + 4, 22, at, cost, not set)
		-- a well: drop an item from the bags here, or click it to take the gift out
		local name = id and (A.Name(id) or "?") or L["Drop an item here"]
		local b = l:Button(x + 288, y + 4, w - 288 - (id and 92 or 10), 22, "", function()
			local what, item = GetCursorInfo()
			if what == "item" then
				A.Set(at, item)
				ClearCursor()
			elseif id then A.Set(at, nil) end
		end, { key = "g" .. tostring(p) .. tostring(id), bg = C.black, tip = id and L["Click to take this gift out"] or L["Drag an item from your bags to here"] })
		b:SetScript("OnReceiveDrag", function(self) if self.fn and self.key and self.key:sub(1, 1) == "g" then self.freshAt = 0 self:Click() end end)
		if id then l:Pic(x + 291, y + 6, 18, 18, K.IconOf(id) or 134400, nil, 5) end
		l:Text(x + (id and 314 or 296), y + 9, w - 314 - 96, name, 11, id and C.body or C.muted)
		if id then
			l:Button(x + w - 78, y + 4, 22, 22, "-", function() A.SetMany(at, A.Many(at) - 1) end, { size = 13, key = "n-" .. tostring(p) })
			l:Text(x + w - 56, y + 8, 24, tostring(A.Many(at)), 12, C.white, "CENTER")
			l:Button(x + w - 32, y + 4, 22, 22, "+", function() A.SetMany(at, A.Many(at) + 1) end, { size = 13, key = "n+" .. tostring(p) })
		end
		y = y + 30
	end
	return y - top + 4
end

local function row(l, x, y, w, r)
	if r.kind == "words" then
		l:Text(x + 8, y + 7, w - 16, L[r.name], 11, C.muted)
		return 28
	end
	if r.kind == "face" then
		local cur, n = W.ValidBadge(W.Char().badge), #W.BADGES + 1
		l:Text(x + 8, y + 11, w - n * 36 - 20, L[r.name], 12, C.body)
		for i = 0, #W.BADGES do
			local id = i == 0 and "" or W.BADGES[i].id
			local bx = x + w - 10 - (n - i) * 36
			if id == cur then l:Rect(bx, y + 1, 36, 36, C.on, 1) end
			l:Slot(bx + 3, y + 4, 30, K.Face(id, W.Str(W.Char().service) or W.Str(W.myName) or W.Me()), id == cur and C.gold or C.slot)
			l:Hit(bx, y + 1, 36, 36, function() W.Char().badge = id W.Fire("SETTINGS", "badge") end,
				{ key = "face" .. id, tip = i == 0 and L["The first letter of your name"] or L[W.BADGES[i].name] })
		end
		return 40
	end
	if r.kind == "check" then
		l:Check(x + 8, y + 2, w - 18, 24, L[r.name], r.get() and true or false, r.set, { right = true, tip = r.tip and L[r.tip] })
		return 28
	end
	l:Text(x + 8, y + 7, w * 0.55, L[r.name], 12, C.body)
	if r.tip then l:Hit(x + 4, y, w * 0.5, 28, nil, { key = "tip" .. r.name, tip = L[r.name], tipText = L[r.tip] }) end
	if r.kind == "slide" then
		local v = math.max(r.min, math.min(r.max, r.get()))
		l:Slider(r.name, x + w - 236, y + 6, 228, r.min, r.max, r.step, v, r.fmt, r.set, 62)
	elseif r.kind == "pick" then
		local total = 1
		for _, o in ipairs(r.list) do total = total + (o[3] or 50) - 1 end
		local list = {}
		for i, o in ipairs(r.list) do list[i] = { o[1], L[o[2]], o[3] } end
		l:Seg(x + w - 10 - total, y + 3, 22, list, r.get(), r.set, 10)
	elseif r.kind == "press" then
		l:Button(x + w - 110, y + 3, 100, 22, L[r.label], r.fn, { size = 11, key = "press" .. r.name })
	elseif r.kind == "key" then
		local key = btn().key
		l:Button(x + w - 160, y + 3, 150, 22, st.waitKey and L["Press a key, Esc clears it"] or key or L["Set a key"], function() st.waitKey = true win.keys:Show() end, { size = 11, on = st.waitKey, key = "setkey" })
	elseif r.kind == "write" then
		local box = l:Edit("row" .. r.key, x + w - 250, y + 3, 240, 22, { text = r.get(), max = r.max, size = 11, change = r.enter == nil and not r.keep and r.set or nil, enter = r.enter or r.keep and r.set or nil, done = r.keep and r.set or nil })
		if r.enter then box:SetScript("OnEditFocusLost", function(self) self:SetText("") end) end
		if st.why[r.key] then
			l:Text(x + 8, y + 27, w - 18, st.why[r.key], 10, C.bad, "RIGHT")
			return 42
		end
	end
	return 28
end

local function drawCards(l, w)
	local y, d = 0, DR()
	local seek = #st.q > 1
	local q = st.q:lower()
	local function card(name, body, fold, key)
		local open = not fold or st.fold[key]
		local tx = 2
		if fold then
			l:Pic(4, y + 9, 10, 10, open and "down" or "right", C.gold)
			tx = 20
		end
		local _, _, tw = l:Text(tx, y + 6, 0, name, 13, C.gold)
		if fold then
			l:Text(tx + tw + 8, y + 8, w - tw - 40, fold, 10, C.muted)
			l:Hit(0, y + 2, w, 24, function() st.fold[key] = not open end, { key = "fold" .. key })
		end
		y = y + 27
		if not open then return end
		local top = y
		y = y + 3
		body()
		y = y + 3
		l:Box(0, top, w, y - top, { 0, 0, 0, 0.35 }, C.faint)
		y = y + 8
	end
	local function msgs(at, only)
		for _, m in ipairs(MSG) do
			if m[1] == at and (not only or (L[m[3]] .. " " .. L[m[4]] .. " " .. (m[5] or "")):lower():find(q, 1, true)) then y = y + message(l, 2, y, w - 4, m) end
		end
	end
	if seek then
		for i, p in ipairs(PAGES) do
			local hits, any = {}, false
			for _, cd in ipairs(p[4]()) do
				for _, r in ipairs(cd.rows or {}) do if L[r.name]:lower():find(q, 1, true) then hits[#hits + 1] = r end end
			end
			if p[2] == "Messages" then for _, m in ipairs(MSG) do if (L[m[3]] .. " " .. L[m[4]] .. " " .. (m[5] or "")):lower():find(q, 1, true) then any = true end end end
			if #hits > 0 or any then
				card(L[p[2]], function()
					for _, r in ipairs(hits) do y = y + row(l, 0, y, w, r) end
					if any then msgs("b", true) msgs("w", true) msgs("g", true) end
				end)
			end
		end
		if y == 0 then
			l:Text(0, 30, w, L["Nothing by that name."], 12, C.grey, "CENTER")
			y = 60
		end
		return y
	end
	for _, cd in ipairs(PAGES[st.page][4]()) do
		card(L[cd.name], function()
			if cd.draw == "me" then y = y + meCard(l, 0, y, w)
			elseif cd.draw == "places" then y = y + placesCard(l, 0, y, w)
			elseif cd.draw == "msgs" then msgs(cd.at)
			else for _, r in ipairs(cd.rows) do y = y + row(l, 0, y, w, r) end end
		end, cd.fold and L[cd.fold], st.page .. cd.name)
	end
	return y
end

function K.SettingsShown() return win ~= nil and win:IsShown() == true end
function K.HideSettings() if win then win:Hide() end end

function K.DrawSettings()
	if not K.SettingsShown() then return end
	local c = win.c
	c:Begin()
	c:Pic(12, 9, 22, 22, "Interface\\AddOns\\Warmo\\Media\\icon")
	c:Text(42, 12, 200, "Warmo", 15, C.gold)
	c:Button(WIDE - 32, 8, 24, 24, nil, function() win:Hide() end, { icon = "x", bare = true, ink = C.slot, iconSize = 13, key = "close" })
	c:Rect(1, 38, WIDE - 2, 1, C.faint, 2)
	c:Rect(NAV, 38, 1, TALL - 39, C.faint, 2)
	c:Edit("q", 10, 48, NAV - 20, 24, { hint = L["Search"], text = st.q, size = 11, change = function(t) st.q = t end })
	local y, group = 80, nil
	local seek = #st.q > 1
	for i, p in ipairs(PAGES) do
		if p[1] ~= group then
			group = p[1]
			c:Text(14, y + 6, 140, L[group], 10, C.muted)
			y = y + 23
		end
		local on = i == st.page and not seek
		if on then
			c:Rect(1, y, NAV - 1, 25, C.row, 1)
			c:Rect(1, y, 2, 25, C.bright, 3)
		end
		c:Text(18, y + 6, NAV - 26, L[p[2]], 12, on and C.gold or C.body)
		c:Hit(1, y, NAV - 1, 25, function() st.page, st.q = i, "" win.list:To(0) end, { key = "nav" .. i })
		y = y + 25
	end
	c:Button(12, TALL - 36, NAV - 24, 24, L["Key bindings"], function()
		if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID) else K.Toast(L["Open the game's options and look under Key Bindings for Warmo."], "info") end
	end, { size = 11 })
	c:Text(NAV + 18, 48, 400, seek and L["Found"] or L[PAGES[st.page][2]], 18, C.gold)
	c:Text(NAV + 18, 72, 500, seek and "" or L[PAGES[st.page][3]], 11, C.grey)
	c:End()
	local l, w = win.list.c, WIDE - NAV - 42
	l:Begin()
	if DR() and DR().on then y = drawCards(l, w) else
		l:Text(0, 30, w, "Turn Wuber off in the AddOns list first.", 12, C.grey, "CENTER")
		y = 60
	end
	l:End()
	win.list:Fit(w, y + 6)
end

function K.OpenSettings(name)
	if not win then
		win = CreateFrame("Frame", "WarmoSettings", UIParent)
		win:SetSize(WIDE, TALL)
		win:SetPoint("CENTER")
		win:SetFrameStrata("HIGH")
		win:SetFrameLevel(120)
		win:EnableMouse(true)
		win:SetMovable(true)
		win:SetClampedToScreen(true)
		K.Panel(win)
		win:RegisterForDrag("LeftButton")
		win:SetScript("OnDragStart", function(self) self:StartMoving() end)
		win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() self:SetUserPlaced(false) end)
		win:Hide()
		if type(UISpecialFrames) == "table" then UISpecialFrames[#UISpecialFrames + 1] = "WarmoSettings" end
		win.c = K.Canvas(win)
		win.c.name = "settings"
		win.list = K.Scroll(win, "settingslist")
		win.list:SetPoint("TOPLEFT", win, "TOPLEFT", NAV + 18, -94)
		win.list:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -5, 10)
		-- the next key pressed is the orb's
		local keys = CreateFrame("Frame", nil, win)
		keys:Hide()
		keys:EnableKeyboard(true)
		keys:SetScript("OnKeyDown", function(self, key)
			key = W.Str(key)
			if not key or key:find("^[LR]?SHIFT$") or key:find("^[LR]?CTRL$") or key:find("^[LR]?ALT$") then return end
			local pre = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
			DR().SetKey(key ~= "ESCAPE" and pre .. key or nil)
			st.waitKey = nil
			self:Hide()
			K.Soon()
		end)
		keys:SetScript("OnHide", function() st.waitKey = nil end)
		win.keys = keys
	end
	if name then for i, p in ipairs(PAGES) do if p[2] == name then st.page = i end end end
	win:SetScale(DR().Scale())
	win:Show()
	win:Raise()
	K.DrawSettings()
end
K.SettingsPages, K.SettingsState = PAGES, st
