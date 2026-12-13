--!strict
-- The orbit empties a third at a time. Each survivor's nth hit belongs
-- to volley n, even if a neighbour fell to an earlier one.
local FX = require(script.Parent.FighterScene)
local SwordSun = {}

function SwordSun.play(scene: FX.Scene)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "SwordSun", 2.94)
	local front = FX.holder(scene.effectLayer, "SunRain", 2.94)
	scene.holdPose(2.39)
	local light = FX.shade(sky, Color3.fromRGB(102, 48, 3))
	FX.tween(light, 0.44, { BackgroundTransparency = 0.24 })
	FX.tweenLater(2.13, light, 0.61, { BackgroundTransparency = 1 })
	local center = UDim2.fromScale(0.53, 0.323)
	local sun = FX.image("Sun", p.sun, 2, sky)
	sun.Position = center + UDim2.fromScale(0, 0.27)
	FX.grow(sun, 0.06, 1, 0.52, Enum.EasingStyle.Back)
	FX.tween(sun, 0.53, { Position = center })
	FX.tween(sun, 2.4, { Rotation = 180 }, Enum.EasingStyle.Linear)
	FX.fade(sun, 0.48, 1.98)
	local blades = {} :: { ImageLabel }
	local count = math.max(4, #scene.targets)
	for _ = 1, count * 3 do
		local blade = FX.image("SunBlade", p.sword, 3, sky)
		FX.grow(blade, 0.05, 0.92, 0.4)
		table.insert(blades, blade)
	end
	FX.travel(sky, 1.74, function(t)
		for i, blade in blades do
			local angle = i * 2 * math.pi / #blades + t * 1.72
			local radius = scene.hero.height * 1.19
			blade.Position = sun.Position
				+ UDim2.fromScale(math.sin(angle) * radius * 9 / 16, -math.cos(angle) * radius)
			blade.Rotation = math.deg(angle)
		end
	end)
	for wave = 1, 3 do
		local start = 0.63 + (wave - 1) * 0.49
		FX.after(front, start, function()
			FX.pop(sky, "Sunlight", p.spark, center, 0, { from = 0.1, to = 4.2, time = 0.46, zIndex = 4 })
			for i = 1, count do
				local blade = blades[3 * (i - 1) + wave]
				local spot = scene.targets[i]
				local hit = if spot then FX.hitsOn(scene, i)[wave] else nil
				if not hit then
					FX.fade(blade, 0.16, 0)
					continue
				end
				local shot = FX.image("FallingSword", p.sword, 2, front)
				shot.Position = blade.Position
				shot.Rotation = blade.Rotation % 360
				blade.Visible = false
				local duration = 0.26 + 0.06 * i / count
				FX.tween(
					shot,
					duration,
					{ Position = spot.center, Rotation = 180 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				FX.fade(shot, 0.09, duration)
				FX.pop(
					front,
					"Strike",
					p.strike,
					spot.feet,
					duration,
					{ anchor = Vector2.new(0.5, 1), from = 0.68, time = 0.33, zIndex = 3 }
				)
				FX.after(front, duration, hit.land)
			end
		end)
	end
	FX.after(front, 1.91, function()
		scene.impact(FX.middle(scene.targets))
		scene.heal()
		for _, ally in FX.living(scene) do
			FX.pop(front, "Aegis", p.crest, ally.center, 0, { time = 0.78, zIndex = 4 })
		end
	end)
end
return SwordSun
