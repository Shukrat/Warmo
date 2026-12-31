-- a new rider with no guild, group or contact, where the game drops every message on the hidden channel: found by its member list
local S = dofile("warmo/smoke.lua")
local check = S.check
local w = S.H.NewWorld()
local WITH = os.getenv("NO_MEMBERS") == nil
local function deaf(c) -- (the send says it went, nobody gets it)
	local send = c.env.C_ChatInfo.SendAddonMessage
	c.env.C_ChatInfo.SendAddonMessage = function(prefix, text, kind, ...)
		if kind == "CHANNEL" then return 0 end
		return send(prefix, text, kind, ...)
	end
	local p, sel = c.player, 0
	c.env.GetChannelDisplayInfo = function(i)
		local ch = p.channels[i]
		if not ch then return nil end
		local n = 0
		for _ in pairs(w.channels[ch.name:lower()] and w.channels[ch.name:lower()].members or {}) do n = n + 1 end
		return ch.name, false, false, ch.index, n, true, "CHANNEL_CATEGORY_CUSTOM", 1
	end
	c.env.GetSelectedDisplayChannel = function() return sel end
	c.env.SetSelectedDisplayChannel = WITH and function(i) sel = i c:fire("CHANNEL_ROSTER_UPDATE", i, 1) end or nil
	c.env.C_ChatInfo.GetChannelRosterInfo = function(i, k)
		local ch, names = p.channels[i], {}
		for m in pairs(ch and w.channels[ch.name:lower()] and w.channels[ch.name:lower()].members or {}) do names[#names + 1] = m.player.name end
		table.sort(names)
		return names[k], false, false, nil
	end
end
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
local h1, h2 = S.client(w, "Hal Click", "PRIEST"), S.client(w, "Ivy Click", "ROGUE")
for _, c in ipairs({ d, h1, h2 }) do deaf(c) end
w:advance(15)
for _, h in ipairs({ h1, h2 }) do d.W.Drive.OfferCrew(h.W.myName) end
w:advance(5)
for _, h in ipairs({ h1, h2 }) do h.W.Drive.AnswerOffer("Anita Lift", true) end
w:advance(4)
for _, h in ipairs({ h1, h2 }) do d.env.C_PartyInfo.InviteUnit(h.W.myName) w:advance(3) end
d.W.Kit.Char().learned = true
d.W.Kit.Open("Drive") check(d.W.Kit.SetOnline(true), "the driver is online")
w:advance(tonumber(os.getenv("DRIVEN")) or 60)
local r = S.client(w, "New Comer", "MAGE", "Orgrimmar")
deaf(r) w:advance(12)
r.W.Kit.Open("Ride")
local found
for i = 1, 60 do
	w:advance(5)
	if next(r.W.drivers) then found = i * 5 break end
end
local function names(c) local o = {} for _, x in ipairs(c.player.channels) do o[#o + 1] = x.name end return table.concat(o, " ") end
print("driver in:", names(d), "| rider in:", names(r), "| looks", r.W.Mod("Net.Members").stat.looks, "seen", r.W.Mod("Net.Members").stat.seen)
check(found ~= nil, "the driver is found after " .. tostring(found) .. " s")
S.errors(w, "alone") S.done()
