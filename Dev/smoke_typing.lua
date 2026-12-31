-- Typing in a message: the game makes a box of several lines as high as its text at every letter; the frame seen must not move.
local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
w:advance(8)
local K = d.W.Kit
K.OpenSettings("Messages")
K.SettingsState.msg = "greet"
K.Soon()
w:advance(1.2)
local box
for _, f in ipairs(d.frames) do if f.o and f.o.lines and f:IsVisible() then box = f end end
S.check(box ~= nil, "a message is open")
local seen = box.well or box
local function type_(text, high)
	box:SetText(text)
	box:SetHeight(high) -- (what the game does by itself)
	S.check(seen:GetHeight() == 62, "the frame keeps its height: " .. tostring(seen:GetHeight()))
	box:GetScript("OnTextChanged")(box, true)
	w:advance(0.2)
	S.check(seen:GetHeight() == 62 and box:GetHeight() == high, "and after the page is drawn again")
end
type_("Hello {name}", 23)
S.check(d.W.Drive.Template("greet") == "Hello {name}", "what is typed is kept")
type_(("Hello {name} "):rep(8), 100)
if box.well then
	box:GetScript("OnCursorChanged")(box, 0, -84, 1, 11)
	S.check(box.well.at == 38, "a long one scrolls with the cursor: " .. box.well.at)
	type_("Hello", 23)
	S.check(box.well.at == 0, "and back up when it is short again")
end
K.SettingsState.msg = nil
K.Soon()
w:advance(0.2)
S.check(not seen:IsShown(), "closed: the frame is gone too")
S.errors(w, "typing")
S.done()
