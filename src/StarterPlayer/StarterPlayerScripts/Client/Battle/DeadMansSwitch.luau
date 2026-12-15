--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "DeadMansSwitch", 2.4)
	local body = FX.flyer(h, scene.poses.ultimate, scene.home())
	scene.setHidden(true, body)
	local at = FX.strikeFeet(scene, scene.targets[1], 0.48)
	local center = at - UDim2.fromScale(0, scene.hero.height * 0.52)
	FX.hop(body, at, 0.44, 0.16)
	FX.pop(h, "Ignite", p.fists, scene.heroFront, 0, { time = 0.28, to = 0.92, zIndex = 5 })
	FX.pop(h, "Gauntlets", p.flare, center, 0.36, { time = 0.26, to = 0.83, rotation = 90, zIndex = 5 })
	FX.pop(h, "Slam", p.spark, at, 0.47, { to = 1.54, time = 0.28 })
	FX.after(h, 0.47, function()
		FX.tween(body.frame, 0.11, { Rotation = 12 })
		if scene.shake then
			scene.shake(0.35)
		end
	end)
	for sign = -1, 1, 2 do
		FX.pop(
			h,
			"Shockwave",
			p.shock,
			center + UDim2.fromScale(sign * 0.07, 0),
			0.58,
			{ rotation = if sign < 0 then 180 else 0, to = 1.7, time = 0.52, zIndex = 6 }
		)
	end
	FX.pop(h, "Ignition", p.blast, center, 0.59, { to = 1.42, time = 0.66, zIndex = 6 })
	FX.after(h, 0.64, function()
		scene.heal()
		body.picture.ImageColor3 = Color3.fromRGB(100, 77, 64)
		FX.tween(body.frame, 0.34, { Rotation = 0 })
	end)
	for i, hit in scene.hits do
		local t = 0.66 + 0.045 * (i - 1)
		local spot = hit.spot
		FX.pop(
			h,
			"Blast",
			p.blast,
			spot.center,
			t,
			{ to = 1.03, time = 0.56, rotation = if i % 2 == 0 then -15 else 12 }
		)
		FX.after(h, t, hit.land)
		for sign = -1, 1, 2 do
			FX.arc(
				h,
				"Shards",
				p.debris,
				spot.center,
				spot.feet + UDim2.fromScale(sign * 0.09, 0),
				0.19,
				0.64,
				t,
				sign * 360
			)
		end
	end
	FX.pop(h, "Smoke", p.cloud, at, 0.83, { anchor = feet, to = 1.36, time = 0.85, zIndex = 5 })
	FX.after(h, 0.89, function()
		scene.impact(FX.middle(scene.targets))
	end)
	FX.after(h, 1.04, function()
		FX.showPose(body, scene.poses.idle)
		FX.tween(body.picture, 0.41, { ImageColor3 = Color3.new(1, 1, 1) })
		FX.hop(body, scene.home(), 0.41, 0.09)
	end)
	FX.after(h, 1.47, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end
return m
