-- the window's own Close and Shrink, and the minimap button's right-click menu
local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
w:advance(8)
local K, mini, orb = d.W.Kit, d.env.WuberMinimapButton, d.W.Drive.button
K.Char().learned = true
local function find(key) for _, b in ipairs(d.frames) do if b.key == key and b.fn and b:IsVisible() then return b end end end
local function press(key)
	w:advance(0.4)
	local b = find(key)
	S.check(b ~= nil, "there is " .. key)
	if b then d:click(b, "LeftButton") w:advance(0.4) end
end
K.Open("Ride") w:advance(1.2) S.dump(d, "close_bar")
S.check(not find("gear"), "no settings button in the window")
S.check(find("close"):GetLeft() > find("shrink"):GetLeft(), "close is right of shrink")
press("shrink") S.check(not K.IsShown() and orb:IsShown(), "shrunk to the orb")
K.Open("Ride") press("close") S.check(not K.IsShown() and not orb:IsShown(), "closed: no orb either")
local function menu() d:click(mini, "RightButton") w:advance(0.4) return d.env.WarmoMinimapMenu end
S.check(menu():IsShown() and not K.SettingsShown(), "right-click: the menu, not the settings")
S.check(not menu():IsShown(), "right-click again: gone")
for _, tab in ipairs({ "Drive", "Ride" }) do
	menu() press("menu" .. tab)
	S.check(K.IsShown() and K.tab == tab and not d.env.WarmoMinimapMenu:IsShown(), "menu: " .. tab)
end
K.Close() menu() press("menuSettings") S.check(K.SettingsShown() and not K.IsShown(), "menu: Settings alone")
K.HideSettings()
menu() d:moveMouse(5, 5) d:fire("GLOBAL_MOUSE_DOWN", "LeftButton") S.check(not d.env.WarmoMinimapMenu:IsShown(), "a click elsewhere puts the menu away")
menu() d:click(mini, "LeftButton") w:advance(0.4) S.check(K.IsShown() and not d.env.WarmoMinimapMenu:IsShown(), "left-click: the window, menu gone")
-- shrinking keeps the orb's size and place, from every tab; the setting is a share of it
for _, tab in ipairs({ "Ride", "Drive", "Crew", "Gold" }) do
	K.Open(tab) w:advance(1.2)
	local size, x, y = orb:GetWidth(), orb:GetCenter()
	press("shrink") w:advance(1.2)
	local x2, y2 = orb:GetCenter()
	S.check(orb:GetWidth() == size and math.abs(x2 - x) < 0.1 and math.abs(y2 - y) < 0.1, "shrunk from " .. tab .. ": the orb stays as it was, " .. size)
	S.dump(d, "shrunk_" .. tab)
end
K.DB().orbSize = 150 d.W.Drive.Button.Place() S.check(orb:GetWidth() == 126, "the setting still counts")
K.DB().orbSize = nil
S.errors(w, "close") S.done()
