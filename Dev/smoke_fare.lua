-- A fare is typed, gold and silver: on Drive, in Settings and for an Ask; what is half typed is not sent on.
local S = dofile("warmo/smoke.lua")
local w = S.H.NewWorld()
local d = S.client(w, "Anita Lift", "WARLOCK", "Ratchet", { shards = 14 })
w:advance(8)
local W, K = d.W, d.W.Kit
K.Char().learned = true
K.Open("Drive")
w:advance(0.5)
local function boxes()
	local out = {}
	for _, f in ipairs(d.frames) do if f.o and f.o.number and f:IsVisible() then out[f.o.max] = out[f.o.max] or f end end
	return out[4], out[2]
end
local function type_(b, text)
	for _, f in ipairs(d.frames) do if f ~= b and f.o and f.o.number and f:HasFocus() then f:ClearFocus() end end -- (the game has one focus)
	b:SetFocus()
	b:SetText(text)
	b:GetScript("OnTextChanged")(b, true)
	w:advance(0.2)
end
local function click(key)
	for _, b in ipairs(d.frames) do if b.key == key and b:IsVisible() and b.fn then b.fn() K.Soon() w:advance(0.3) return true end end
end
local here = W.Drive.Dest()
local function fare() return K.FareAt(here) end
S.check(click("slotfare"), "the fare slot opens")
S.dump(d, "fare")
local g, s = boxes()
S.check(g ~= nil and s ~= nil, "the fare has a box for gold and one for silver")
local was = fare()
type_(g, "12")
S.check(fare() == was, "not yet, while typing")
type_(s, "34")
S.check(fare() == was, "nor on the way from gold to silver")
s:ClearFocus()
w:advance(0.4)
S.check(fare() == 123400, "12g 34s: " .. fare())
S.check(W.Char().price == 123400, "and riders are told that")
S.check(g:GetText() == "12" and s:GetText() == "34", "the boxes show it")
type_(g, "75")
w:advance(1.2)
S.check(fare() == 753400, "counts by itself a second later, over 50g too: " .. fare())
type_(g, "")
w:advance(1.5)
S.check(fare() == 753400, "an empty gold box is not sent on while typing")
g:GetScript("OnEscapePressed")(g)
w:advance(0.4)
S.check(fare() == 753400 and g:GetText() == "75", "Escape puts the old one back")
type_(g, "0")
g:ClearFocus()
w:advance(0.4)
S.check(fare() == 10000 and g:GetText() == "1" and s:GetText() == "0", "below the lowest: 1g")
type_(g, "") type_(s, "")
s:ClearFocus()
w:advance(0.4)
S.check(fare() == 10000 and g:GetText() == "1", "both empty: the old one stands")
type_(g, "3")
K.Open("Crew")
w:advance(1.2)
S.check(fare() == 30000, "leaving the page keeps what was typed")
K.OpenSettings("Places and gifts")
w:advance(0.5)
g, s = boxes()
S.check(g ~= nil, "Settings has the boxes")
S.errors(w, "fare")
-- a rider's Ask, pressed with the focus still in the box
local r = S.client(w, "Rida Along", "WARRIOR", "Ratchet")
w:advance(8)
d = r
W, K = r.W, r.W.Kit
K.Open("Ride")
K.ride.mode, K.ride.place = "all", "Everlook"
K.Soon()
w:advance(0.5)
g, s = boxes()
S.check(g ~= nil, "Ask has the boxes")
if g then
	type_(g, "4") type_(s, "5")
	S.check(click("ask"), "Ask drivers")
	local mine = W.Bounty.Mine()
	S.check(mine and mine.copper == 40500, "asks with what was typed: " .. tostring(mine and mine.copper))
end
S.errors(w, "ask")
S.done()
