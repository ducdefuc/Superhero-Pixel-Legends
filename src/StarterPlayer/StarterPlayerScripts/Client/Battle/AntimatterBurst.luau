--!strict
-- A caged star above his hands contracts into a point before it breaks the line.
local FX = require(script.Parent.FighterScene)
local AntimatterBurst = {}

function AntimatterBurst.play(scene: FX.Scene)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "AntimatterBurst", 2.96)
	local front = FX.holder(scene.effectLayer, "AntimatterWave", 2.96)
	scene.holdPose(2.32)
	local shade = FX.shade(sky, Color3.fromRGB(1, 9, 47))
	FX.tween(shade, 0.51, { BackgroundTransparency = 0.13 })
	FX.tweenLater(1.86, shade, 0.82, { BackgroundTransparency = 1 })
	local nexus = UDim2.fromScale(0.51, 0.326)
	local start = scene.onHero(Vector2.new(0.09, 1))
	local core = FX.image("Core", p.core, 2, sky)
	local star = FX.image("Star", p.star, 3, sky)
	local ring = FX.image("Orbit", p.ring, 4, sky)
	for i, part in { core, star, ring } do
		part.Position = start
		FX.tween(part, 0.71, { Position = nexus })
		local scale = FX.grow(part, 0.03, if i == 3 then 1.33 else 1, 0.99, Enum.EasingStyle.Sine)
		FX.tweenLater(1.03, scale, 0.32, { Scale = 0.065 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		FX.fade(part, 0.1, 1.38)
	end
	FX.tween(star, 1.33, { Rotation = 175 }, Enum.EasingStyle.Linear)
	for i = 1, 12 do
		local a = i * math.pi / 6
		local photon = FX.image("Photon", p.orb, 5, sky)
		photon.Position = nexus + UDim2.fromScale(0.48 * math.cos(a), 0.6 * math.sin(a))
		photon.ImageTransparency = 1
		FX.tween(photon, 0.25, { ImageTransparency = 0 }, nil, nil, 0.16 + i * 0.033)
		FX.tween(
			photon,
			0.63,
			{ Position = nexus, Rotation = 240 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			0.24 + i * 0.036
		)
		FX.fade(photon, 0.11, 1.26)
	end
	local aim = FX.middle(scene.targets)
	local source = UDim2.fromScale(0.1, aim.Y.Scale)
	FX.pop(front, "Nova", p.star, nexus, 1.36, { to = 1.48, from = 0.03, time = 0.54 })
	FX.after(front, 1.41, function()
		local wave = FX.image("Pulse", p.pulse, 3, front)
		wave.Position = source
		FX.tween(wave, 0.46, { Position = source + UDim2.fromScale(1, 0) }, Enum.EasingStyle.Linear)
		FX.fade(wave, 0.26, 0.4)
	end)
	for _, hit in scene.hits do
		local at = 1.41 + 0.46 * math.max(0, hit.spot.center.X.Scale - 0.1)
		FX.pop(front, "Shock", p.ring, hit.spot.center, at, { from = 0.06, to = 0.54, time = 0.57, zIndex = 4 })
		FX.pop(front, "Flare", p.star, hit.spot.center, at, { from = 0.02, to = 0.29, time = 0.44, zIndex = 5 })
		FX.after(front, at, hit.land)
	end
	FX.after(front, 1.41 + 0.46 * math.max(0, aim.X.Scale - 0.1), function()
		scene.impact(aim)
	end)
end
return AntimatterBurst
