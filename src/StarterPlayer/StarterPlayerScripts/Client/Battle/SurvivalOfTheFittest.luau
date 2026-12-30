--!strict
-- The core opens above Crisis. The fault travels along the floor, then the slabs lift
-- under each enemy in turn. Only their individual impacts release the queued hits.
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

local SurvivalOfTheFittest = {}
-- The fault's and the guard's light, what the fault starts as, its dark edge and the sky's shade: molten rock,
-- or a skin's own (SkinDefinitions).
type Look = { light: Color3, lava: Color3, crack: Color3, shade: Color3 }
local LOOK: Look = {
	light = Color3.fromRGB(255, 213, 99),
	lava = Color3.fromRGB(255, 141, 64),
	crack = Color3.fromRGB(54, 17, 44),
	shade = Color3.fromRGB(118, 34, 24),
}
local SKIN_LOOKS: { [string]: Look } = {
	CrisisSecret = {
		light = Color3.fromRGB(150, 246, 255),
		lava = Color3.fromRGB(24, 150, 255),
		crack = Color3.fromRGB(10, 20, 58),
		shade = Color3.fromRGB(12, 42, 104),
	},
}

local function seam(layer: Frame, look: Look, a: UDim2, b: UDim2, delay: number)
	local line = Instance.new("Frame")
	line.Name = "Fault"
	line.BorderSizePixel = 0
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = FX.lerp(a, b, 0.5)
	line.Rotation = FX.angle(layer, a, b)
	line.Size = UDim2.fromScale(FX.length(layer, a, b) + 0.001, 0.013)
	line.BackgroundColor3 = look.crack
	line.Visible = false
	line.Parent = layer
	local light = Instance.new("Frame")
	light.BorderSizePixel = 0
	light.Size = UDim2.fromScale(1, 0.4)
	light.Position = UDim2.fromScale(0, 0.3)
	light.BackgroundColor3 = look.lava
	light.Parent = line
	FX.after(layer, delay, function()
		line.Visible = true
		FX.tween(light, 0.24, { BackgroundColor3 = look.light })
		FX.tweenLater(1, light, 0.55, { BackgroundTransparency = 1 })
		FX.tweenLater(1.15, line, 0.55, { BackgroundTransparency = 1 })
	end)
end

local function guard(spot: FX.Spot, look: Look)
	local root = spot.root
	if not root or not root.Parent then
		return
	end
	local halo = Instance.new("Frame")
	halo.Name = "Guard"
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.5)
	halo.Size = UDim2.fromScale(1.22, 1.22)
	halo.BackgroundColor3 = look.light
	halo.BackgroundTransparency = 0.34
	halo.ZIndex = 4
	halo.Parent = root
	SceneClock.delay(1.05, halo.Destroy, halo)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = halo
	local edge = Instance.new("UIStroke")
	edge.Color = look.light
	edge.Thickness = 2
	edge.Parent = halo
	local shine = Instance.new("UIGradient")
	shine.Rotation = 25
	shine.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.65, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	shine.Offset = Vector2.new(-1, 0)
	shine.Parent = halo
	FX.grow(halo, 0.5, 1, 0.22, Enum.EasingStyle.Back)
	FX.tween(shine, 0.86, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear)
	FX.tweenLater(0.55, edge, 0.44, { Transparency = 1 })
	FX.tweenLater(0.55, halo, 0.44, { BackgroundTransparency = 1 })
end

function SurvivalOfTheFittest.play(scene: FX.Scene)
	local p = scene.pieces
	local look = (if scene.skin then SKIN_LOOKS[scene.skin] else nil) or LOOK
	local sky = FX.holder(scene.groundLayer, "CrisisSky", 2.95)
	local front = FX.holder(scene.effectLayer, "SurvivalOfTheFittest", 2.95)
	scene.holdPose(2.15)
	local shade = FX.shade(sky, look.shade)
	FX.tween(shade, 0.6, { BackgroundTransparency = 0.38 })
	FX.tweenLater(1.86, shade, 0.88, { BackgroundTransparency = 1 })
	local core = scene.onHero(Vector2.new(0, 1.42))
	local seal = FX.image("Seal", p.seal, 2, sky)
	seal.Position = core
	FX.grow(seal, 0.12, 1.1, 0.72)
	FX.tween(seal, 1.6, { Rotation = 180 })
	FX.fade(seal, 0.5, 0.86)
	FX.pop(front, "Core", p.core, core, 0.1, { time = 1.1 })
	FX.rise(sky, "Pillar", p.pillar, scene.hero.feet, 0.56, { rise = 0.36, hold = 0.32, sink = 0.58 })
	local y = scene.hero.feet.Y.Scale
	local from = UDim2.fromScale(0, y)
	for i = 1, 30 do
		local to = UDim2.fromScale(i / 30, y + math.sin(i * 2.7) * 0.016 + math.sin(i * 15.3) * 0.009)
		seam(sky, look, from, to, 0.58 + i * 0.018)
		from = to
	end
	for index, spot in scene.targets do
		local at = 1.15 + 0.4 * (index - 1) / math.max(1, #scene.targets - 1)
		local feet = spot.feet
		if math.abs(feet.Y.Scale - y) > 0.025 then
			local joint = UDim2.fromScale(feet.X.Scale - 0.017, (feet.Y.Scale + y) / 2)
			seam(sky, look, UDim2.fromScale(feet.X.Scale, y), joint, at - 0.26)
			seam(sky, look, joint, feet, at - 0.21)
		end
		for side = -1, 1, 2 do
			local joint = feet + UDim2.fromScale(side * 0.019, 0.026)
			seam(sky, look, feet, joint, at - 0.18)
			seam(sky, look, joint, joint + UDim2.fromScale(-side * 0.009, 0.038), at - 0.12)
			FX.arc(
				front,
				"Slab",
				p.slab,
				feet,
				feet + UDim2.fromScale(0.065 * side, 0),
				spot.height * 0.96,
				0.76,
				at - 0.05,
				side * 230
			)
		end
		FX.pop(sky, "Rune", p.rune, feet, at - 0.29, { time = 1.12 })
		FX.rise(sky, "Uplift", p.burst, feet, at - 0.07, { rise = 0.12, hold = 0.14, sink = 0.34 })
		FX.pop(front, "Spark", p.spark, spot.center, at, { time = 0.47 })
		FX.after(front, at, function()
			if index == 1 then
				scene.impact(FX.middle(scene.targets))
			end
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
	FX.after(front, 1.64, function()
		scene.heal()
		for _, spot in FX.living(scene) do
			guard(spot, look)
		end
	end)
end

return SurvivalOfTheFittest
