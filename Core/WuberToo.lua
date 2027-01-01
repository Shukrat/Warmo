-- Module: Core.WuberToo
-- Purpose: says so when Wuber or Wyft runs beside Warmo: they are of the same kind on one network, so only one may stay on.
local _, W = ...
W.Module("Core.WuberToo", { "Core.Runtime" })
W.OnLogin(function()
	local other = W.OtherCopy()
	if not other then return end
	W.After(6, function()
		print("|cffffffffWarmo|r: " .. (other == "Wuber" and "your Wuber settings, favourites and history are copied. Now turn Wuber off" or other .. " is on as well. Turn one of the two off")
			.. " in the AddOns list and /reload: Warmo stays off the network while " .. other .. " runs.")
	end)
end)
