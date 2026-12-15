--!strict
local FX = require(script.Parent.FighterScene)
local Zeal = {}
function Zeal.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "ImmortalZeal", 2.5)
	local p = scene.pieces
	local middle = FX.middle(scene.targets)
	scene.holdPose(1.48)
	local wash = FX.shade(h, Color3.fromRGB(46, 8, 90))
	FX.tween(wash, 0.22, { BackgroundTransparency = 0.65 })
	FX.tween(wash, 0.32, { BackgroundTransparency = 1 }, nil, nil, 1.18)
	for pass = 1, 2 do
		local t = 0.03 + (pass - 1) * 0.55
		FX.pop(
			h,
			"Sweep",
			p.arc,
			scene.heroFront,
			t,
			{ time = 0.33, to = 1.31, rotation = if pass == 1 then -36 else 28 }
		)
	end
	for _, hit in scene.hits do
		local second = hit.pass == 2
		local pos = hit.spot.center
		local fraction = (hit.target - 1) / math.max(1, #scene.targets - 1)
		local t = if second then 0.63 + 0.32 * (1 - fraction) else 0.08 + 0.32 * fraction
		local from = UDim2.fromScale(pos.X.Scale + (if second then 0.046 else -0.046), 0.08)
		FX.after(h, t, function()
			local blade = FX.image("FallingGlaive", if second then p.glaive else p.rain, 4, h)
			blade.Position = from
			blade.Rotation = if second then 9 else -9
			FX.tween(blade, 0.285, { Position = pos }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(blade, 0.16, 0.3)
		end)
		FX.after(h, t + 0.285, function()
			hit.land()
			FX.pop(
				h,
				"Rift",
				if second then p.flare else p.shards,
				hit.spot.feet,
				0,
				{ time = 0.34, to = 1.02, anchor = Vector2.new(0.5, 1) }
			)
		end)
	end
	FX.after(h, 1.15, function()
		scene.impact(middle)
		scene.heal()
	end)
end
return Zeal
