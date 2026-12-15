--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local Ground = require(script.Parent.TankGround)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Steelquake", 2.4)
	local g = FX.holder(scene.groundLayer, "Ripples", 2.4)
	local slam = scene.hero.feet + UDim2.fromScale(scene.hero.width * 0.39, 0)
	scene.holdPose(1.38)
	FX.pop(g, "Split", p.split, slam, 0.22, { time = 1.4, to = 1.15 })
	FX.pop(h, "Spark", p.spark, slam, 0.21, { anchor = feet, time = 0.4 })
	FX.after(h, 0.22, function()
		Ground.aura(scene, p.whirl, 0.87)
		scene.heal()
	end)
	for wave = 1, 3 do
		local t = 0.22 + (wave - 1) * 0.36
		local last = scene.targets[math.min(wave, #scene.targets)].feet
		FX.after(h, t, function()
			local ring = FX.image("Teeth", p.teeth, 1, g)
			ring.Position = slam
			FX.tween(ring, 0.28, { Position = last }, Enum.EasingStyle.Linear)
			FX.grow(ring, 0.25, 0.77 + wave * 0.28, 0.39, Enum.EasingStyle.Quad)
			FX.fade(ring, 0.18, 0.29)
		end)
		for _, hit in scene.hits do
			if hit.pass ~= wave then
				continue
			end
			local at = hit.spot.feet
			local when = t
				+ 0.28 * math.clamp((at.X.Scale - slam.X.Scale) / math.max(0.01, last.X.Scale - slam.X.Scale), 0, 1)
			FX.after(h, when, hit.land)
			FX.rise(
				h,
				"Steel",
				p.spike,
				at,
				when - 0.05,
				{ rise = 0.1, hold = 0.09, sink = 0.19 },
				3,
				0.42 + wave * 0.19
			)
			FX.arc(h, "Shards", p.rock, at, at + UDim2.fromScale(0.07, 0), 0.17, 0.49, when, 235)
		end
	end
	FX.after(h, 1.22, function()
		scene.impact(scene.targets[1].center)
	end)
end
return m
