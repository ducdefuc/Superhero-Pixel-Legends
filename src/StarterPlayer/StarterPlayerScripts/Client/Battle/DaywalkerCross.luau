--!strict
-- The two passes draw opposite strokes. Targets lost to the first cut have no second hit.
local FX = require(script.Parent.FighterScene)
local DaywalkerCross = {}

-- The bright middle of the two cuts. The Crimson Beast's pieces are black and gold.
local CORE = Color3.fromRGB(240, 244, 255)
local SKIN_CORES: { [string]: Color3 } = { SaberSecret = Color3.fromRGB(255, 226, 150) }

function DaywalkerCross.play(scene: FX.Scene)
	local p = scene.pieces
	local core = (if scene.skin then SKIN_CORES[scene.skin] else nil) or CORE
	local layer = FX.holder(scene.effectLayer, "DaywalkerCross", 2.85)
	local ground = FX.holder(scene.groundLayer, "PaleSky", 2.85)
	local tint = FX.shade(ground, Color3.fromRGB(118, 124, 142))
	FX.tween(tint, 0.34, { BackgroundTransparency = 0.14 })
	FX.tweenLater(1.86, tint, 0.71, { BackgroundTransparency = 1 })
	scene.holdPose(2.2)
	local hilt = scene.onHero(Vector2.new(0.31, 0.77))
	FX.pop(layer, "Glint", p.burst, hilt, 0.08, { from = 0.1, to = 0.68, time = 0.47 })
	local aim = FX.middle(scene.targets)
	local center = UDim2.fromScale(0.53, aim.Y.Scale - 0.045)
	for pass = 1, 2 do
		local t = if pass == 1 then 0.42 else 1.05
		local dy = if pass == 1 then -0.36 else 0.36
		local a = center - UDim2.fromScale(0.56, dy)
		local b = center + UDim2.fromScale(0.56, dy)
		FX.pop(
			layer,
			"Arc",
			p.arc,
			scene.heroFront,
			t - 0.08,
			{ rotation = if pass == 1 then -36 else 28, time = 0.43 }
		)
		FX.after(layer, t, function()
			local blade = FX.image("Sword", p.sword, 4, layer)
			blade.Rotation = FX.angle(layer, a, b)
			blade.Position = a
			FX.tween(blade, 0.31, { Position = b }, Enum.EasingStyle.Linear)
			FX.fade(blade, 0.12, 0.29)
			local length = FX.length(layer, a, b)
			for i, color in { Color3.fromRGB(12, 13, 19), Color3.fromRGB(38, 41, 54), core } do
				local stripe = Instance.new("Frame")
				stripe.Name = "Slash"
				stripe.BorderSizePixel = 0
				stripe.AnchorPoint = Vector2.new(0.5, 0.5)
				stripe.Position = a
				stripe.Size = UDim2.fromScale(0, 0.084 / (i * i))
				stripe.Rotation = blade.Rotation
				stripe.BackgroundColor3 = color
				stripe.BackgroundTransparency = if i == 1 then 0.34 else 0
				stripe.ZIndex = i
				stripe.Parent = layer
				FX.tween(
					stripe,
					0.31,
					{ Size = UDim2.fromScale(length, stripe.Size.Y.Scale), Position = center },
					Enum.EasingStyle.Linear
				)
				FX.tweenLater(1.62 - t, stripe, 0.43, { BackgroundTransparency = 1, Size = UDim2.fromScale(length, 0) })
			end
		end)
	end
	for i, hit in scene.hits do
		local second = i > #scene.targets
		local at = (if second then 1.05 else 0.42) + 0.31 * hit.spot.center.X.Scale
		FX.after(layer, at, hit.land)
		FX.pop(
			layer,
			if second then "Cross" else "Burst",
			if second then p.cross else p.burst,
			hit.spot.center,
			at,
			{ time = 0.57, zIndex = 5 }
		)
	end
	FX.after(layer, 1.26, function()
		scene.impact(aim)
	end)
	FX.pop(layer, "Flare", p.cross, center, 1.26, { from = 0.2, to = 1.86, time = 0.64, zIndex = 6 })
	for i = 1, 16 do
		local from = FX.lerp(center, aim, (i % 5) * 0.24)
		FX.after(layer, 1.3 + 0.012 * i, function()
			local spark = FX.image("Ember", p.spark, 5, layer)
			spark.Position = from
			spark.Rotation = i * 137
			local angle = math.rad(spark.Rotation)
			FX.tween(spark, 0.65, { Position = from + UDim2.fromScale(0.3 * math.cos(angle), 0.35 * math.sin(angle)) })
			FX.fade(spark, 0.42, 0.18)
		end)
	end
	FX.after(layer, 1.64, scene.heal)
end
return DaywalkerCross
