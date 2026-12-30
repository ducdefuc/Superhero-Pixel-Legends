--!strict
-- Skroll Field Marshal's Twenty-One Fist Salute: fists in green fire go up behind him in threes and come down on
-- the line, seven times, faster each time. The last three are burning, and as big as he is.

local FX = require(script.Parent.FighterScene)

local FistSalute = {}

local FIRST, FLY = 0.22, 0.36
local SLOWEST, QUICKER = 0.21, 0.017
local VOLLEY = 3
local LAST_FLY = 0.42
local FEET = Vector2.new(0.5, 1)

function FistSalute.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FistSalute", 3)
	local g = FX.holder(scene.groundLayer, "FistSaluteFloor", 3)
	local home = scene.home()
	local tall = scene.hero.height
	local count = #scene.hits
	local volleys = math.max(math.ceil(count / VOLLEY), 1)

	-- He stands to attention, and so does everybody else.
	scene.holdPose(FIRST + SLOWEST * volleys + LAST_FLY + 0.35)
	scene.heal()
	for i, spot in FX.living(scene) do
		local on = FX.riding(scene.effectLayer, spot, "Salute", 1)
		FX.pop(on, "Flame", p.flame, spot.feet, 0.04 * i, { from = 0.3, to = 0.6, time = 0.4, anchor = FEET })
	end

	local kinds = { p.fist, p.up, p.fat }
	local t = FIRST
	for volley = 1, volleys do
		local last = volley == volleys
		local fly = if last then LAST_FLY else FLY
		if last then
			t += 0.12
		end
		-- Up behind him.
		FX.pop(g, "Launch", p.drop, home - UDim2.fromScale(0.03, 0), t - 0.02, {
			from = 0.2,
			to = if last then 0.9 else 0.45,
			time = 0.26,
			anchor = FEET,
		})
		for k = 1, VOLLEY do
			local hit = scene.hits[(volley - 1) * VOLLEY + k]
			if hit == nil then
				continue
			end
			local from = home + UDim2.fromScale(-0.05 + 0.02 * k, -tall * (0.5 + 0.2 * k))
			local spot = hit.spot
			local to = spot.center + UDim2.fromScale(0.012 * (k - 2), 0)
			local at = t + 0.035 * (k - 1)
			local scale = if last then 1.5 else 0.6 + 0.03 * volley
			local final = last and (volley - 1) * VOLLEY + k == count
			local height = 0.2 + 0.05 * k
			FX.lob(h, "Fist", if last then p.fat else kinds[k], from, to, height, fly, at, scale, function()
				hit.land()
				FX.pop(h, "Chips", p.chips, to, 0, { from = 0.5, to = 1.3, time = 0.28, zIndex = 8 })
				if last then
					FX.pop(h, "Flame", p.flame, spot.feet + UDim2.fromScale(0, 0.01), 0, {
						from = 0.3,
						to = 1.25,
						time = 0.55,
						zIndex = 7,
						anchor = FEET,
					})
				end
				if final then
					scene.impact(spot.center)
					local middle = FX.middle(scene.targets)
					FX.pop(h, "Finale", p.finale, middle, 0, { from = 0.3, to = 1.75, time = 0.7, zIndex = 9 })
				end
				FX.carry(h, spot, if last then 0.45 else 0.14, function(s)
					local up = if last then 0.08 else 0.012
					return UDim2.fromScale(0, -up * math.sin(s * math.pi)), 10 * math.sin(s * math.pi) * (k - 2)
				end)
			end)
		end
		t += SLOWEST - QUICKER * volley
	end
end

return FistSalute
