-- Module: Core.WuberToo
-- Purpose: says so when Wuber runs beside Warmo: they are two of the same on one network, so only one may stay on.
local _, W = ...
W.Module("Core.WuberToo", { "Core.Runtime" })
W.OnLogin(function()
	if not W.WuberToo() then return end
	W.After(6, function()
		print("|cffffffffWarmo|r: your Wuber settings, favourites and history are copied. Now turn Wuber off in the AddOns list and /reload: Warmo stays off the network while Wuber runs.")
	end)
end)
