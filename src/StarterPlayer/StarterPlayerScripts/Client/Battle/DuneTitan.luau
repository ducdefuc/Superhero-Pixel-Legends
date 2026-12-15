--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local DuneTitan = {}

DuneTitan.noHits = true

function DuneTitan.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "DuneTitan", 2.4)
	local g = FX.holder(scene.groundLayer, "SandWake", 2.4)
	local origin = scene.hero.feet
	scene.holdPose(0.42)
	FX.pop(h, "Twister", p.swirl, origin, 0, { anchor = feet, from = 0.16, to = 1.12, time = 0.87, zIndex = 5 })
	FX.after(h, 0.36, function()
		scene.setHidden(true)
	end)
	FX.rise(h, "Titan", p.giant, origin, 0.32, { rise = 0.43, hold = 0.24, sink = 0.1 }, 3)
	FX.after(h, 0.76, function()
		scene.impact(scene.hero.center)
	end)
	FX.after(h, 0.93, function()
		scene.heal()
		scene.setHidden(false)
	end)
	-- If the front boss resists the hold, the hands still close around it.
	local front = scene.targets[1]
	if not front then
		for _, enemy in scene.screenEnemies or {} do
			if not front or enemy.feet.X.Scale < front.feet.X.Scale then
				front = enemy
			end
		end
	end
	if not front then
		return
	end
	local spot = front
	local wave = FX.image("Surge", p.wave, 2, g)
	wave.AnchorPoint = feet
	wave.Position = origin
	wave.Visible = false
	FX.after(g, 0.55, function()
		wave.Visible = true
		FX.tween(wave, 0.38, { Position = spot.feet }, Enum.EasingStyle.Linear)
		FX.fade(wave, 0.25, 0.29)
	end)
	for side = -1, 1, 2 do
		local hand = FX.image("Grip", if side < 0 then p.left else p.right, 5, h)
		hand.AnchorPoint = feet
		hand.Visible = false
		hand.Position = spot.feet + UDim2.fromScale(side * 0.085, 0.045)
		FX.after(h, 0.81, function()
			hand.Visible = true
			FX.grow(hand, 0.15, 1, 0.19, Enum.EasingStyle.Back)
			FX.tween(hand, 0.18, { Position = spot.feet + UDim2.fromScale(side * 0.07, 0) })
			FX.tweenLater(
				0.18,
				hand,
				0.13,
				{ Position = spot.feet + UDim2.fromScale(side * 0.027, 0) },
				Enum.EasingStyle.Quart,
				Enum.EasingDirection.In
			)
			FX.fade(hand, 0.24, 0.66)
		end)
	end
	FX.after(h, 1.12, function()
		FX.landAll(scene)
	end)
end
return DuneTitan
