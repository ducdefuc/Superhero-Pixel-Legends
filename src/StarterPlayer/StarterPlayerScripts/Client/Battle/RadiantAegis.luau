--!strict
-- Radiant Aegis. The forehead gem sends a spark skyward. A column opens
-- behind the formation, lighting the great halo and then each hero in turn.
local FX = require(script.Parent.FighterScene)
local BattleLayout = require(script.Parent.BattleLayout)

type Scene = FX.Scene
local CHARGE = 0.39
local OPEN = 0.68
local LAND = 1.12
local CLOSE = 2.15
local RadiantAegis = { noHits = true }

-- The light's colors, and where the forehead gem is in the ultimate's pose: gold, or a skin's own
-- (SkinDefinitions).
type Look = { core: Color3, ray: Color3, wash: Color3, gem: Vector2 }
local LOOK: Look = {
	core = Color3.fromRGB(255, 251, 185),
	ray = Color3.fromRGB(255, 181, 42),
	wash = Color3.fromRGB(255, 172, 26),
	gem = Vector2.new(0.09, 0.9),
}
local SKIN_LOOKS: { [string]: Look } = {
	OracleSecret = {
		core = Color3.fromRGB(226, 255, 255),
		ray = Color3.fromRGB(38, 214, 226),
		wash = Color3.fromRGB(20, 150, 176),
		gem = Vector2.new(0.05, 0.93),
	},
}

-- Graduated rays let the sky show through on either side of the core.
local function shaft(ground: Frame, look: Look, x: number, floorY: number, width: number, tilt: number, delay: number)
	FX.after(ground, delay, function()
		local ray = Instance.new("Frame")
		ray.Name = "SunColumn"
		ray.BorderSizePixel = 0
		ray.AnchorPoint = Vector2.new(0.5, 0)
		ray.Position = UDim2.fromScale(x, -0.1)
		ray.Size = UDim2.fromScale(0.002, 0)
		ray.BackgroundColor3 = if tilt == 0 then look.core else look.ray
		ray.BackgroundTransparency = if tilt == 0 then 0.1 else 0.27
		ray.Rotation = tilt
		ray.ZIndex = 2
		local edges = Instance.new("UIGradient")
		edges.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.36, 0.14),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.64, 0.14),
			NumberSequenceKeypoint.new(1, 1),
		})
		edges.Parent = ray
		ray.Parent = ground
		FX.tween(ray, 0.31, { Size = UDim2.fromScale(width, floorY + 0.12) }, Enum.EasingStyle.Quad)
		FX.tweenLater(
			CLOSE - delay,
			ray,
			0.52,
			{ Size = UDim2.fromScale(0.001, floorY + 0.12), BackgroundTransparency = 1 }
		)
	end)
end

local function sky(scene: Scene, look: Look, ground: Frame, center: UDim2, bottom: number)
	local pieces = scene.pieces
	local x = center.X.Scale
	local wash = FX.shade(ground, look.wash)
	FX.tween(wash, 0.33, { BackgroundTransparency = 0.68 })
	FX.tweenLater(0.61, wash, 0.28, { BackgroundTransparency = 0.51 })
	FX.tweenLater(CLOSE - CHARGE, wash, 0.58, { BackgroundTransparency = 1 })
	for i = -2, 2 do
		shaft(ground, look, x + i * 0.039, bottom, if i == 0 then 0.19 else 0.053, i * 5, 0.055 * math.abs(i))
	end
	FX.after(ground, OPEN - CHARGE, function()
		local halo = FX.image("Halo", pieces.halo, 3, ground)
		halo.Position = center
		halo.Rotation = -45
		halo.ImageTransparency = 0.1
		local scale = FX.grow(halo, 0.04, 1, 0.43, Enum.EasingStyle.Back)
		FX.tween(halo, 0.47, { Rotation = 0 }, Enum.EasingStyle.Quad)
		FX.tweenLater(0.47, halo, 0.97, { Rotation = 24 }, Enum.EasingStyle.Sine)
		FX.tweenLater(0.49, scale, 0.33, { Scale = 0.94 })
		FX.tweenLater(0.82, scale, 0.4, { Scale = 1.05 })
		FX.tweenLater(CLOSE - OPEN, scale, 0.42, { Scale = 0.06 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		FX.fade(halo, 0.34, CLOSE - OPEN + 0.07)
		for i = 1, 12 do
			local angle = i * math.pi / 6
			local point = center
				+ UDim2.fromScale(
					math.cos(angle) * halo.Size.X.Scale * 0.54,
					math.sin(angle) * halo.Size.Y.Scale * 0.54
				)
			FX.pop(
				ground,
				"Corona",
				pieces.star,
				point,
				0.22 + i * 0.035,
				{ from = 0.1, to = 0.68, time = 0.87, zIndex = 4, rotation = i * 30 }
			)
		end
	end)
end

function RadiantAegis.play(scene: Scene)
	local pieces = scene.pieces
	local look = (if scene.skin then SKIN_LOOKS[scene.skin] else nil) or LOOK
	local front = FX.holder(scene.effectLayer, "RadiantAegis", 2.94)
	local ground = FX.holder(scene.groundLayer, "RadiantAegisGround", 2.94)
	local team = FX.living(scene)
	table.sort(team, function(a: FX.Spot, b: FX.Spot)
		return a.feet.X.Scale < b.feet.X.Scale
	end)
	local height = scene.hero.height
	local gem = FX.fromFeet(scene.hero.feet, height, look.gem)
	local middle = FX.middle(team)
	local bottom = 0
	for _, spot in team do
		bottom = math.max(bottom, spot.feet.Y.Scale)
	end
	local center = UDim2.fromScale(math.clamp(middle.X.Scale, 0.23, 0.58), 0.4)
	scene.holdPose(2.12)

	for i = 1, 8 do
		local a = i * math.pi / 4
		local offset = UDim2.fromScale(math.cos(a) * height * 0.72 / BattleLayout.ASPECT, math.sin(a) * height * 0.72)
		FX.throw(front, "Spark", pieces.sparkle, gem + offset, gem, 0.24, i * 0.015, function() end, 110)
	end
	FX.pop(front, "Gem", pieces.orb, gem, 0, { from = 0.14, to = 1.25, time = 0.61 })
	FX.pop(front, "Star", pieces.star, gem, 0.19, { from = 0.1, to = 1.16, time = 0.46 })
	FX.after(front, CHARGE, function()
		local beam = FX.stretch(ground, "SkyRay", pieces.beam, gem, UDim2.fromScale(center.X.Scale, 0), 0.43, 4)
		FX.fade(beam, 0.19, 0.16)
		sky(scene, look, ground, center, bottom)
	end)
	FX.pop(ground, "SkyFlare", pieces.burst, center, OPEN - 0.08, { from = 0.2, to = 1.85, time = 0.44, zIndex = 5 })

	for i, spot in team do
		local at = LAND - 0.22 + 0.23 * (i - 1) / math.max(1, #team - 1)
		FX.after(ground, at, function()
			local ray =
				FX.stretch(ground, "Light", pieces.beam, UDim2.fromScale(spot.feet.X.Scale, 0.08), spot.feet, 1.14, 4)
			FX.grow(ray, 0.08, 1, 0.19)
			FX.fade(ray, 0.38, 0.3)
		end)
		FX.pop(ground, "Ring", pieces.ring, spot.center, at + 0.08, { from = 0.32, to = 1.13, time = 0.78, zIndex = 5 })
		FX.pop(
			front,
			"Badge",
			pieces.badge,
			FX.fromFeet(spot.feet, spot.height, Vector2.new(0.34, 0.45)),
			at + 0.15,
			{ time = 0.59, zIndex = 5 }
		)
		for j = -1, 1 do
			local point = FX.fromFeet(spot.feet, spot.height, Vector2.new(j * 0.44, 0.8))
			FX.after(front, at + 0.41 + j * 0.08, function()
				local glint = FX.image("Glint", pieces.sparkle, 3, front)
				glint.Position = point
				FX.tween(glint, 0.63, { Position = point + UDim2.fromScale(0, spot.height * 0.72), Rotation = 140 })
				FX.fade(glint, 0.32, 0.28)
			end)
		end
	end
	FX.after(front, LAND, function()
		scene.heal()
		scene.impact(middle)
	end)
end
return RadiantAegis
