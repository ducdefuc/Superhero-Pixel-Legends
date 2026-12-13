--!strict
-- Two passes over the same formation. A foe defeated by the first strike
-- has no second hit, even if the other tentacles keep moving.
local FX = require(script.Parent.FighterScene)
local TentacleRampage = {}

function TentacleRampage.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "TentacleRampage", 2.8)
	local ground = FX.holder(scene.groundLayer, "TentacleGround", 2.8)
	local h = scene.hero.height
	local flyer = FX.flyer(layer, scene.poses.idle, scene.home())
	scene.setHidden(true, flyer)
	local plant = FX.fromFeet(FX.strikeFeet(scene, scene.targets[1], 0), h, Vector2.new(-0.38, 0))
	FX.hop(flyer, plant, 0.33, h * 0.28)
	FX.after(layer, 0.28, function()
		FX.showPose(flyer, scene.poses.ultimate)
	end)
	FX.pop(ground, "Plant", p.dust, plant, 0.31, { anchor = Vector2.new(0.5, 1), time = 0.55 })
	local gap = math.min(0.088, 0.45 / math.max(1, #scene.targets - 1))
	for i, spot in scene.targets do
		local hits = FX.hitsOn(scene, i)
		local first = 0.57 + (i - 1) * gap
		local direction = if i % 2 == 0 then 1 else -1
		local offset = spot.width * 0.32
		local at = spot.feet - UDim2.fromScale(offset, 0)
		FX.pop(ground, "Crack", p.crack, spot.feet, first - 0.23, { time = 1.52, to = 1.3 })
		FX.rise(
			layer,
			"Tentacle",
			if direction == 1 then p.right else p.left,
			at,
			first - 0.16,
			{ rise = 0.16, hold = if i == 1 then 0.77 else 0.22, sink = 0.21 },
			2
		)
		FX.after(layer, first, function()
			hits[1].land()
			FX.pop(layer, "Eruption", p.burst, spot.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.28, zIndex = 3 })
			for side = -1, 1, 2 do
				FX.arc(
					layer,
					"Debris",
					p.rocks,
					spot.feet,
					FX.on(spot, Vector2.new(side * 0.74, 0)),
					h * (0.6 + 0.12 * direction * side),
					0.52,
					0,
					side * 250
				)
			end
			if i == 1 and hits[2] then
				FX.pop(layer, "Seize", p.clamp, spot.center, 0, { time = 1.1, zIndex = 5, rotation = -20 })
			end
		end)
		if hits[2] then
			local second = first + 0.64
			local above = spot.feet - UDim2.fromScale(0, h * 1.08)
			FX.after(layer, second - 0.22, function()
				local arm = FX.image("Slam", p.slam, 4, layer)
				arm.AnchorPoint = Vector2.new(0.5, 1)
				arm.Position = above
				arm.ImageTransparency = 1
				FX.tween(
					arm,
					0.22,
					{ Position = spot.feet, ImageTransparency = 0 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				FX.fade(arm, 0.22, 0.31)
			end)
			FX.after(layer, second, function()
				hits[2].land()
				FX.pop(
					layer,
					"Shock",
					p.burst,
					spot.feet,
					0,
					{ from = 0.35, to = 1.42, time = 0.44, anchor = Vector2.new(0.5, 1), zIndex = 5 }
				)
				FX.pop(ground, "Dust", p.dust, spot.feet, 0, { time = 0.6, to = 1.6, anchor = Vector2.new(0.5, 1) })
			end)
		end
	end
	local secondPass = #scene.hits > #scene.targets
	local peak = if secondPass then 1.21 else 0.57
	FX.after(layer, peak - 0.14, function()
		FX.showPose(flyer, scene.poses.attack)
	end)
	FX.after(layer, peak, function()
		scene.impact(FX.middle(scene.targets))
	end)
	local back = peak + (#scene.targets - 1) * gap + 0.18
	FX.after(layer, back, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.36, h * 0.37)
	end)
	FX.after(layer, back + 0.39, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end
return TentacleRampage
