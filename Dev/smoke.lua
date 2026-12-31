-- How to run these: in a clone of github.com/WuberAddon/wuber at v3.0.3, put this repo's files in place of the Wuber folder, rename
-- Warmo.toc in it to Wuber.toc, put Dev/ at the top as warmo/, and run lua5.1 warmo/smoke_pages.lua (and _ride, _menu, _more, _extra, _alone, _zone, _face, _gift, _wyft, _close, _own, _map, _fare, _fight).
-- Warmo's own check: every tab and settings page opens in the fake game (tests/harness.lua), and one whole ride is driven and taken.
--   lua5.1 warmo/smoke.lua            KIT_TRACE=<folder>: writes what each page drew there (warmo/draw.py makes pictures of it)
package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local OUT = os.getenv("KIT_TRACE")
local bad = 0
local function check(on, what)
	if not on then bad = bad + 1 end
	print((on and "ok    " or "FAIL  ") .. what)
end
local function dump(c, name)
	if not OUT then return end
	local K = c.W.Kit
	K.trace = {}
	K.Draw()
	local f = io.open(OUT .. "/" .. name .. ".txt", "w")
	for _, t in ipairs(K.trace) do
		local o = {}
		for i = 1, 14 do
			local v = t[i]
			if type(v) == "table" then v = table.concat(v, ",") end
			o[i] = tostring(v):gsub("[\t\n]", " ")
		end
		f:write(table.concat(o, "\t"), "\n")
	end
	f:close()
	K.trace = nil
end
local function errors(w, what)
	local seen = {}
	for _, e in ipairs(w.errors) do
		local t = type(e) == "table" and (e.text or e.err or e[1]) or e
		seen[#seen + 1] = tostring(t):sub(1, 400)
	end
	for _, c in ipairs(w.clients) do if c.W and c.W.lastError then seen[#seen + 1] = "lastError " .. tostring(type(c.W.lastError) == "table" and (c.W.lastError.text or c.W.lastError.err) or c.W.lastError):sub(1, 300) end end
	for i = 1, math.min(6, #seen) do print("      " .. seen[i]) end
	check(#seen == 0, what .. ": no errors (" .. #seen .. ")")
end
local function client(w, name, class, spot, more)
	local o = { spot = spot or "Ratchet", class = class, money = 200000 }
	for k, v in pairs(more or {}) do o[k] = v end
	return w:addClient(name, o)
end
return { H = H, dump = dump, errors = errors, check = check, client = client, done = function() print(bad == 0 and "all fine" or bad .. " failed") os.exit(bad == 0 and 0 or 1) end }
