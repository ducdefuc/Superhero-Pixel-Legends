--!strict
-- Telekinesis lifts the rubble. The phoenix opens its wings over the heroes,
-- pulls the fallen ally home and sweeps a line of fire across the enemy side.
local FX = require(script.Parent.FighterScene)
local SkinLooks = require(script.Parent.SkinLooks)
local PhoenixForce = { noHits = true }
local REBIRTH = 0.72
local SWEEP = 1.04

function PhoenixForce.play(scene: FX.Scene)
	local pieces = scene.pieces
	local front = FX.holder(scene.effectLayer, "PhoenixForce", 2.65)
	local back = FX.holder(scene.groundLayer, "PhoenixLight", 2.65)
	local team = FX.living(scene)
	local center = FX.middle(team)
	local hero = scene.hero
	scene.holdPose(1.63)

	-- The two pink flares lead the stones as they rise and fan out.
	for _, side in { -1, 1 } do
		local palm =
			SkinLooks.point(scene, if side < 0 then "backHand" else "frontHand", Vector2.new(side * 0.34, 0.54))
		local hand = FX.fromFeet(hero.feet, hero.height, palm)
		FX.pop(front, "MindSpark", pieces.spark, hand, 0, { from = 0.12, time = 0.83, zIndex = 4 })
		for i = 1, 3 do
			local offset = side * (0.4 + i * 0.12)
			local stone = FX.image("Stone", pieces.stone, 2, front)
			stone.Position = FX.fromFeet(hero.feet, hero.height, Vector2.new(offset, 0.04))
			local up = FX.fromFeet(hero.feet, hero.height, Vector2.new(offset, 0.54 + i * 0.19))
			FX.grow(stone, 0.1, 0.54 + 0.11 * i, 0.21)
			FX.tween(stone, 0.32 + i * 0.08, { Position = up, Rotation = side * 96 })
			FX.tweenLater(
				0.57,
				stone,
				0.34,
				{ Position = up + UDim2.fromScale(0.047 * side, 0.12), Rotation = side * 240, ImageTransparency = 1 }
			)
		end
	end
	local sky = UDim2.fromScale(math.clamp(center.X.Scale, 0.22, 0.59), 0.39)
	local firebird = FX.image("Phoenix", pieces.soar, 3, back)
	firebird.Position = hero.center
	FX.grow(firebird, 0.12, 1, 0.34)
	FX.tween(firebird, 0.41, { Position = sky }, Enum.EasingStyle.Sine)
	FX.after(back, 0.41, function()
		firebird.Image = pieces.wings.image
		FX.tween(firebird, 0.26, { Size = pieces.wings.size }, Enum.EasingStyle.Back)
	end)
	for _, spot in team do
		FX.pop(back, "Ward", pieces.halo, spot.feet, REBIRTH - 0.24, { from = 0.16, to = 1.12, time = 1.22 })
		FX.rise(front, "Rebirth", pieces.wave, spot.feet, REBIRTH - 0.13, { rise = 0.18, hold = 0.11, sink = 0.25 }, 3)
		for _, side in { -1, 1 } do
			local high = FX.fromFeet(spot.feet, spot.height, Vector2.new(side * 0.46, 0.89))
			FX.arc(front, "Feather", pieces.feather, spot.feet, high, 0.055, 0.73, REBIRTH - 0.04, side * 155)
		end
	end
	FX.after(front, REBIRTH, scene.heal)

	-- The fire marks every enemy on screen, even ones still entering.
	FX.after(back, SWEEP - 0.16, function()
		firebird.Image = pieces.flight.image
		FX.tween(firebird, 0.2, { Size = pieces.flight.size })
		FX.tween(
			firebird,
			0.65,
			{ Position = UDim2.fromScale(1.17, 0.43) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FX.fade(firebird, 0.18, 0.48)
	end)
	local enemies = scene.screenEnemies or {}
	for _, spot in enemies do
		local at = SWEEP
			+ 0.38 * math.clamp((spot.feet.X.Scale - scene.enemyFront) / math.max(0.01, 1 - scene.enemyFront), 0, 1)
		FX.rise(front, "PhoenixFire", pieces.flame, spot.feet, at, { rise = 0.18, hold = 0.15, sink = 0.37 }, 3)
		FX.pop(back, "FireTrail", pieces.wave, spot.feet, at, { time = 0.57 })
	end
	FX.after(front, SWEEP + 0.2, function()
		scene.impact(if #enemies > 0 then FX.middle(enemies) else center)
	end)
end
return PhoenixForce
