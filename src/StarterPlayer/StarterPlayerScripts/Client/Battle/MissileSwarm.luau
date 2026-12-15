--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "MissileSwarm", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(1, 36, 55), 0.45, 1.2)
	local barrel = scene.heroFront
	for i, spot in scene.targets do
		FX.pop(h, "Scan", p.lock, spot.center, 0.04 * i, { from = 1.9, to = 1, time = 1, rotation = 0 })
	end
	FX.pop(h, "Backblast", p.fire, barrel, 0.18)
	FX.pop(h, "Launch", p.fan, barrel + UDim2.fromScale(0.075, -0.09), 0.2, { time = 0.29 })
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local t = 0.21 + 0.075 * (i - 1)
		local high = 0.13 + 0.072 * ((i - 1) % 3)
		local apex = FX.lerp(barrel, pos, 0.56) - UDim2.fromScale(0, high)
		FX.after(h, t, function()
			local rocket = FX.image("Homing", p.missile, 4, h)
			rocket.Position = barrel
			rocket.Rotation = FX.angle(h, barrel, apex)
			FX.tween(rocket, 0.2, { Position = apex, Rotation = 0 })
			FX.tween(
				rocket,
				0.21,
				{ Position = pos, Rotation = FX.angle(h, apex, pos) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In,
				0.2
			)
			FX.after(h, 0.41, function()
				rocket:Destroy()
				hit.land()
				local last = i == #scene.hits
				FX.pop(
					h,
					"Contact",
					if last then p.blast else p.impact,
					pos,
					0,
					{ time = if last then 0.58 else 0.26, to = if last then 1.53 else 0.83 }
				)
				if last then
					scene.impact(pos)
				end
			end)
		end)
	end
end
return m
