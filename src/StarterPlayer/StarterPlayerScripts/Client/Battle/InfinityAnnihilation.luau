--!strict
-- The six beams are resolved in server order. A last beam that clears
-- the line has no spear hit after it.
local FX = require(script.Parent.FighterScene)
local InfinityAnnihilation = {}
local COLORS = {
	Color3.fromRGB(177, 38, 255),
	Color3.fromRGB(37, 161, 255),
	Color3.fromRGB(255, 35, 69),
	Color3.fromRGB(255, 143, 18),
	Color3.fromRGB(38, 255, 86),
	Color3.fromRGB(255, 230, 30),
}
-- Spokes on the supplied wheel, measured clockwise from the top.
local ANGLES = { 45, 180, 0, 315, 225, 270 }

function InfinityAnnihilation.play(scene: FX.Scene)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "InfinityAnnihilation", 2.96)
	local front = FX.holder(scene.effectLayer, "GemBeams", 2.96)
	local shade = FX.shade(sky, Color3.fromRGB(19, 1, 39))
	FX.tween(shade, 0.44, { BackgroundTransparency = 0.1 })
	FX.tweenLater(2.16, shade, 0.67, { BackgroundTransparency = 1 })
	scene.holdPose(2.37)
	local center = UDim2.fromScale(math.clamp(scene.hero.center.X.Scale, 0.22, 0.37), 0.39)
	local wheel = FX.image("GemWheel", p.wheel, 2, sky)
	wheel.Position = scene.hero.center
	wheel.Rotation = -160
	FX.grow(wheel, 0.03, 1, 0.6, Enum.EasingStyle.Back)
	FX.tween(wheel, 0.57, { Rotation = 0, Position = center })
	FX.fade(wheel, 0.47, 1.94)
	local beams = math.min(scene.openingHits, #scene.hits)
	local finish = scene.hits[scene.openingHits + 1]
	for i = 1, beams do
		local hit = scene.hits[i]
		local angle = math.rad(ANGLES[i])
		local from = center
			+ UDim2.fromScale(
				0.39 * p.wheel.size.X.Scale * math.sin(angle),
				-0.39 * p.wheel.size.Y.Scale * math.cos(angle)
			)
		local at = 0.63 + 0.188 * (i - 1)
		local to = hit.spot.center
		local color = COLORS[i]
		FX.pop(front, "Gem", p.gem, from, at - 0.094, { time = 0.32, zIndex = 3 })
		FX.after(front, at, function()
			for j = 1, 3 do
				local ray = Instance.new("Frame")
				ray.Name = "GemRay"
				ray.BorderSizePixel = 0
				ray.AnchorPoint = Vector2.new(0.5, 0.5)
				ray.Position = from
				ray.Rotation = FX.angle(front, from, to)
				ray.Size = UDim2.fromScale(0, 0.086 / (j * j))
				ray.BackgroundColor3 = if j == 3 then Color3.new(1, 1, 1) else color
				ray.BackgroundTransparency = if j == 1 then 0.58 else 0
				ray.ZIndex = j
				ray.Parent = front
				local length = FX.length(front, from, to)
				FX.tween(
					ray,
					0.093,
					{ Position = FX.lerp(from, to, 0.5), Size = UDim2.fromScale(length, ray.Size.Y.Scale) },
					Enum.EasingStyle.Linear
				)
				FX.tweenLater(0.117, ray, 0.18, { BackgroundTransparency = 1, Size = UDim2.fromScale(length, 0) })
			end
		end)
		FX.pop(front, "BeamHit", p.burst, to, at + 0.093, { from = 0.1, to = 0.54, time = 0.31, zIndex = 4 })
		FX.after(front, at + 0.093, function()
			hit.land()
			if not finish and i == beams then
				scene.impact(to)
			end
		end)
	end
	if finish then
		local to = finish.spot.center
		local origin = scene.heroFront
		FX.after(front, 1.83, function()
			local trail = FX.stretch(front, "Spectrum", p.prism, origin, to, 0.65, 2)
			FX.fade(trail, 0.32, 0.2)
			local spear = FX.image("Spear", p.thrust, 3, front)
			spear.Position = origin
			spear.Rotation = FX.angle(front, origin, to)
			FX.tween(spear, 0.21, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(spear, 0.14, 0.21)
		end)
		FX.pop(front, "Annihilation", p.burst, to, 2.04, { from = 0.14, to = 1.76, time = 0.66, zIndex = 4 })
		FX.after(front, 2.04, function()
			scene.impact(to)
			finish.land()
		end)
	end
	FX.after(front, 2.12, scene.heal)
end
return InfinityAnnihilation
