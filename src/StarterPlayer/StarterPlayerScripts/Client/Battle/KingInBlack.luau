--!strict
-- The hive closes in from both edges. Each victim has its own pool and tendril,
-- including enemies that are still walking onto the field.
local FX = require(script.Parent.FighterScene)
local KingInBlack = {}

function KingInBlack.play(scene: FX.Scene)
	local p = scene.pieces
	local ground = FX.holder(scene.groundLayer, "Hive", 2.96)
	local front = FX.holder(scene.effectLayer, "KingInBlack", 2.96)
	scene.holdPose(2.42)
	local shade = FX.shade(ground, Color3.fromRGB(58, 60, 74))
	FX.tween(shade, 0.68, { BackgroundTransparency = 0.03 })
	FX.tweenLater(2.19, shade, 0.65, { BackgroundTransparency = 1 })
	local vortex = FX.image("Whorl", p.whorl, 2, ground)
	vortex.Position = UDim2.fromScale(0.5, 0.4)
	FX.grow(vortex, 0.09, 1.3, 1.15)
	FX.tween(vortex, 2.7, { Rotation = -237 }, Enum.EasingStyle.Linear)
	FX.fade(vortex, 0.75, 1.82)
	for _, sign in { -1, 1 } do
		local wing = Instance.new("Frame")
		wing.Name = "Night"
		wing.Size = UDim2.fromScale(1.12, 1)
		wing.BorderSizePixel = 0
		wing.BackgroundColor3 = Color3.fromRGB(6, 0, 9)
		wing.BackgroundTransparency = 0.11
		wing.AnchorPoint = Vector2.new(0.5, 0.5)
		local outside = UDim2.fromScale(0.5 + sign * 1.52, 0.5)
		wing.Position = outside
		wing.Parent = front
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = if sign == 1 then 180 else 0
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.78, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = wing
		for i = 0, 5 do
			local curl = FX.image("Wisp", p.wisp, 1, wing)
			curl.Position = UDim2.fromScale(0.5 - sign * (0.39 + 0.036 * (i % 2)), i * 0.2)
			curl.Rotation = sign * 90
			curl.ImageColor3 = Color3.fromRGB(170, 174, 196)
			FX.grow(curl, 0.65, 1.75, 0.87)
		end
		FX.tween(
			wing,
			1.02,
			{ Position = UDim2.fromScale(0.5 + sign * 0.39, 0.5) },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut
		)
		FX.tweenLater(1.69, wing, 0.67, { Position = outside }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	local eye = scene.onHero(Vector2.new(0.058, 0.89))
	FX.pop(front, "Eye", p.burst, eye, 0.77, { from = 0.02, to = 0.36, time = 1.36, zIndex = 5 })
	local aim = FX.middle(scene.targets)
	for i, hit in scene.hits do
		local feet = hit.spot.feet
		local time = 0.8 + 0.18 * feet.X.Scale
		-- A pale corona behind the dark silhouettes keeps the rise legible at full blackout.
		FX.pop(front, "Corona", p.whorl, hit.spot.center, time, { from = 0.1, to = 0.56, time = 1.28, zIndex = 2 })
		FX.pop(front, "Pool", p.pool, feet, time - 0.38, { time = 1.6, zIndex = 2 })
		FX.rise(
			front,
			"Tendril",
			p.tendril,
			feet,
			time,
			{ rise = 0.39, hold = 0.68, sink = 0.51 },
			3,
			if i % 2 == 0 then 0.94 else 1.21
		)
		FX.pop(front, "Bite", p.burst, hit.spot.center, time + 0.64, { time = 0.57, zIndex = 4 })
		FX.after(front, time + 0.64, hit.land)
	end
	FX.after(front, 1.56, function()
		scene.impact(aim)
	end)
end
return KingInBlack
