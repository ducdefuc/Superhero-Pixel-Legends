--!strict
local FX = require(script.Parent.FighterScene)
local m = {}
local function returnLight(h: Frame, scene: FX.Scene, hit: FX.Hit)
	local p = scene.pieces
	local restore = hit.restore
	local spot = if restore then restore.spot else scene.hero
	local light = FX.image("ReturningLight", p.light, 5, h)
	local from = hit.spot.center
	light.ImageColor3 = Color3.fromRGB(218, 248, 255)
	FX.travel(h, 0.24, function(t)
		light.Position = FX.lerp(from, spot.center, t) - UDim2.fromScale(0, 0.135 * 4 * t * (1 - t))
		light.Rotation = 180 + t * 360
		if t == 1 then
			light:Destroy()
			FX.pop(h, "Starlight", p.star, spot.center, 0, { time = 0.46, to = 1.62 })
			if restore then
				restore.show()
			end
		end
	end)
end
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Duality", 2.4)
	local g = FX.holder(scene.groundLayer, "Eclipse", 2.1)
	scene.holdPose(1.48)
	local ring = FX.image("Eclipse", p.ring, 1, g)
	ring.Position = scene.hero.feet
	FX.grow(ring, 0.12, 1.08, 0.32, Enum.EasingStyle.Quad)
	FX.fade(ring, 0.32, 1.16)
	for i, hit in scene.hits do
		local index = hit.pass or i
		local black = index % 2 == 1
		local t = 0.045 + 0.183 * (index - 1)
		local origin = scene.onHero(Vector2.new(if black then -0.31 else 0.36, if black then 0.8 else 0.51))
		local at = hit.spot.center
		FX.pop(h, "Gather", p.star, origin, t, { time = 0.19, to = 1.1 })
		FX.throw(h, if black then "Night" else "Day", if black then p.dark else p.light, origin, at, 0.18, t, function()
			hit.land()
			if black then
				FX.rise(h, "Darkforce", p.spike, hit.spot.feet, 0, { rise = 0.108, hold = 0.14, sink = 0.23 }, 3, 1.03)
				FX.pop(h, "Burst", p.burst, at, 0, { to = 0.92, time = 0.35, zIndex = 4 })
			else
				FX.pop(h, "Halo", p.ring, at, 0, { to = 1.13, time = 0.31, rotation = 24 })
				returnLight(h, scene, hit)
			end
		end)
	end
	FX.after(h, 1.18, function()
		scene.impact(FX.middle(scene.targets))
	end)
	FX.after(h, 1.49, scene.heal)
end
return m
