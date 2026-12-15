--!strict
local FX = require(script.Parent.FighterScene)
local Ground = require(script.Parent.TankGround)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Devour", 2.4)
	scene.holdPose(1.36)
	Ground.aura(scene, p.veins, 1.12)
	for i, hit in scene.hits do
		local spot = hit.spot
		if hit.pass == 2 then
			FX.rise(h, "Cage", p.cage, spot.feet, 0.62, { rise = 0.21, hold = 0.27, sink = 0.16 }, 5, 1.25)
			FX.pop(h, "Jaws", p.bite, spot.center, 0.91, { from = 1.5, to = 0.4, time = 0.26, zIndex = 6 })
			FX.pop(h, "Nova", p.nova, spot.center, 1.09, { time = 0.54, to = 1.48, zIndex = 7 })
			FX.after(h, 1.1, function()
				hit.land()
				scene.impact(spot.center)
			end)
		else
			local t = 0.07 * i
			FX.rise(h, "Coil", p.coil, spot.feet, t, { rise = 0.26, hold = 0.31, sink = 0.24 }, 2)
			for sign = -1, 1, 2 do
				local arm = if sign < 0 then p.left else p.right
				FX.rise(
					h,
					"Tendril",
					arm,
					spot.feet + UDim2.fromScale(spot.width * 0.36 * sign, 0),
					t + 0.12,
					{ rise = 0.22, hold = 0.24, sink = 0.19 },
					3,
					0.84
				)
			end
			FX.after(h, t + 0.34, hit.land)
		end
	end
	if scene.hits[#scene.hits].pass ~= 2 then
		for _, spot in scene.targets do
			FX.pop(h, "Venom", p.nova, spot.center, 0.91, { to = 0.8, time = 0.4 })
		end
		FX.after(h, 0.96, function()
			scene.impact(FX.middle(scene.targets))
		end)
	end
	FX.after(h, 1.16, scene.heal)
end
return m
