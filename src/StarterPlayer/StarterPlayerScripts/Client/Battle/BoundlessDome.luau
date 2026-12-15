--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "BoundlessDome", 5.2)
	local p = scene.pieces
	scene.holdPose(1.45)
	local team = FX.living(scene)
	local mid = FX.middle(team)
	local floor = UDim2.fromScale(mid.X.Scale, 0.83)
	Art.wash(h, Color3.fromRGB(2, 34, 81), 0.36, 1.37)
	FX.pop(h, "Wall", p.dome, floor, 0.03, { time = 0.89, anchor = Vector2.new(0.5, 1) })
	local shell = FX.image("Elastic", p.shell, 2, h)
	shell.AnchorPoint = Vector2.new(0.5, 1)
	shell.Position = floor
	shell.ImageTransparency = 0.38
	FX.grow(shell, 0.06, 1.14, 0.55, Enum.EasingStyle.Elastic)
	FX.tweenLater(4.44, shell, 0.21, { Size = UDim2.fromScale(0.13, 0.33) })
	FX.fade(shell, 0.24, 4.66)
	for i, spot in team do
		FX.pop(h, "Shield", p.shield, spot.center, 0.16 + 0.064 * i, { to = 0.91, time = 0.91 })
		FX.pop(h, "Heal", p.spark, spot.center, 0.28 + 0.064 * i, { to = 0.73, time = 0.49 })
	end
	for i = 0, 5 do
		FX.pop(
			h,
			"Ripple",
			p.ripple,
			floor - UDim2.fromScale(0, 0.37),
			0.42 + 0.69 * i,
			{ from = 0.36, to = 1.37, time = 0.61 }
		)
	end
	FX.after(h, 0.55, function()
		scene.impact(mid)
		scene.heal()
	end)
end
return m
