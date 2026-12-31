--!strict
-- Quantum Aurora's Full Spectrum: she gathers all the light there is, splits it like a prism over
-- the enemies, and gives each teammate the color it needs: blue for Tanks, red for Fighters, green
-- for Range heroes and gold for Supports.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

local FullSpectrum = {}

local SPLIT = 0.62
local NOVA = 1.16
local GIFT = 1.55

local LIGHT = {
	Tank = Color3.fromRGB(120, 170, 255),
	Fighter = Color3.fromRGB(255, 125, 125),
	Range = Color3.fromRGB(165, 255, 130),
	Support = Color3.fromRGB(255, 225, 125),
}

-- A ray of colored light from above, down to a hero's feet.
local function shaft(h: Frame, hero: FX.Spot, color: Color3, delay: number)
	FX.after(h, delay, function()
		local ray = Instance.new("Frame")
		ray.Name = "Light"
		ray.BorderSizePixel = 0
		ray.AnchorPoint = Vector2.new(0.5, 0)
		ray.Position = UDim2.fromScale(hero.feet.X.Scale, -0.1)
		ray.Size = UDim2.fromScale(hero.width * 0.15, hero.feet.Y.Scale + 0.1)
		ray.BackgroundColor3 = color
		ray.BackgroundTransparency = 0.15
		ray.ZIndex = 4
		local edges = Instance.new("UIGradient")
		edges.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.35),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.65, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		edges.Parent = ray
		ray.Parent = h
		FX.tween(
			ray,
			0.2,
			{ Size = UDim2.fromScale(hero.width * 0.95, hero.feet.Y.Scale + 0.1) },
			Enum.EasingStyle.Back
		)
		FX.tweenLater(0.45, ray, 0.4, { BackgroundTransparency = 1 })
	end)
end

function FullSpectrum.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FullSpectrum", 2.95)
	scene.holdPose(2.3)
	local hands = scene.heroFront
	local middle = FX.middle(scene.targets)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(8, 8, 34)), 0.68, GIFT + 0.3)

	-- The light comes to her hands from everywhere.
	for i = 1, 8 do
		local a = math.rad(i * 45)
		local from = hands + UDim2.fromScale(0.2 * math.cos(a), 0.34 * math.sin(a))
		FX.throw(h, "Gather", p.dart, from, hands, 0.26, 0.04 * i, function() end)
	end
	FX.after(h, 0.16, function()
		local seed = FX.image("Seed", p.bloom, 5, h)
		seed.Position = hands
		FX.grow(seed, 0.1, 0.75, SPLIT - 0.16)
		FX.tween(seed, NOVA - 0.16, { Rotation = 200 }, Enum.EasingStyle.Linear)
		FX.fade(seed, 0.2, NOVA - 0.36)
	end)

	-- One ray for each enemy, front to back.
	for i, hit in scene.hits do
		local t = SPLIT + 0.07 * (i - 1)
		FX.after(h, t, function()
			local ray = FX.stretch(h, "Ray", if i % 2 == 0 then p.lance else p.beam, hands, hit.spot.center, 0.7, 4)
			ray.ImageTransparency = 1
			FX.tween(ray, 0.06, { ImageTransparency = 0 })
			FX.tweenLater(NOVA - t, ray, 0.24, { ImageTransparency = 1 })
		end)
		FX.after(h, t + 0.05, hit.land)
		FX.pop(h, "Bloom", p.burst, hit.spot.center, t + 0.05, { from = 0.2, to = 0.95, time = 0.5, zIndex = 5 })
	end
	FX.pop(
		h,
		"Prism",
		p.prism,
		FX.lerp(hands, middle, 0.35),
		SPLIT,
		{ from = 0.4, to = 1.1, time = 0.5, rotation = 180 }
	)
	FX.pop(h, "Nova", p.star, middle, NOVA, { from = 0.1, to = 1.2, time = 0.8, zIndex = 6 })
	FX.after(h, NOVA, function()
		scene.impact(middle)
	end)
	for i, spot in scene.targets do
		FX.pop(
			h,
			"Shards",
			p.shards,
			spot.center,
			NOVA + 0.1 + 0.03 * i,
			{ from = 0.4, to = 1.4, time = 0.5, rotation = 60 * i }
		)
	end

	-- Everyone's color.
	for i, hero in FX.living(scene) do
		local color = LIGHT[hero.role or "Support"] or LIGHT.Support
		local t = GIFT + 0.06 * (i - 1)
		FX.after(h, t, function()
			local comet = FX.image("Gift", p.comet, 5, h)
			comet.Position = hands
			comet.Rotation = FX.angle(h, hands, hero.center)
			comet.Size = UDim2.fromScale(p.comet.size.X.Scale * 0.6, p.comet.size.Y.Scale * 0.6)
			FX.tween(comet, 0.2, { Position = hero.center }, Enum.EasingStyle.Linear)
			SceneClock.delay(0.2, comet.Destroy, comet)
		end)
		shaft(h, hero, color, t + 0.16)
		for k = 0, 2 do
			local at = FX.on(hero, Vector2.new(0.3 * (k - 1), 0.25 + 0.3 * k))
			FX.pop(h, "Glint", p.glint, at, t + 0.24 + 0.07 * k, { to = 1.2, time = 0.45, zIndex = 6 })
		end
	end
	FX.after(h, GIFT + 0.24, function()
		scene.heal()
	end)
end

return FullSpectrum
