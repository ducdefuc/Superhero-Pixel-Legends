--!strict
local FX = require(script.Parent.FighterScene)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "HarvestMoon", 2.3)
	scene.holdPose(1.38)
	local left, right = math.huge, -math.huge
	local middle = FX.middle(scene.targets)
	local reap = false
	for i, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass then
			reap = true
			left = math.min(left, pos.X.Scale)
			right = math.max(right, pos.X.Scale)
		else
			local high = i % 2 == 1
			local t = 0.04 + 0.119 * (i - 1)
			local from = scene.onHero(Vector2.new(0.26, if high then 0.83 else 0.41))
			FX.pop(h, "Scatter", p.shards, from, t, { time = 0.24, to = 0.78 })
			FX.throw(h, "Lance", if high then p.spear else p.trail, from, pos, 0.26, t, function()
				hit.land()
				FX.pop(h, "Mark", p.spark, pos, 0, { time = 0.24, to = 1.07, rotation = i * 45 })
			end)
		end
	end
	if not reap then
		FX.after(h, 0.72, function()
			scene.impact(middle)
			scene.heal()
		end)
		return
	end
	local start = UDim2.fromScale(left - 0.09, middle.Y.Scale)
	local finish = UDim2.fromScale(right + 0.075, middle.Y.Scale)
	FX.pop(h, "Gather", p.harvest, scene.heroFront, 0.54, { from = 0.24, to = 1.15, time = 0.36 })
	FX.after(h, 0.72, function()
		local blade = FX.image("Moon", p.moon, 5, h)
		blade.Position = start
		FX.grow(blade, 0.32, 1.65, 0.51, Enum.EasingStyle.Quad)
		FX.tween(blade, 0.54, { Position = finish }, Enum.EasingStyle.Linear)
		FX.fade(blade, 0.16, 0.48)
	end)
	for _, hit in scene.hits do
		if not hit.pass then
			continue
		end
		local pos = hit.spot.center
		local t = 0.72 + 0.54 * (pos.X.Scale - start.X.Scale) / (finish.X.Scale - start.X.Scale)
		FX.after(h, t, function()
			hit.land()
			if hit.pass == 3 then
				local wither = FX.image("WitherBurst", p.harvest, 6, h)
				wither.ImageColor3 = Color3.fromRGB(62, 66, 84)
				wither.Position = pos
				FX.grow(wither, 0.47, 1.07, 0.24, Enum.EasingStyle.Back)
				FX.tween(wither, 0.37, { Rotation = 215 })
				FX.fade(wither, 0.23, 0.13)
			else
				FX.pop(h, "Glint", p.spark, pos, 0, { time = 0.29 })
			end
		end)
	end
	FX.after(h, 1.2, function()
		scene.impact(middle)
		scene.heal()
	end)
end
return m
