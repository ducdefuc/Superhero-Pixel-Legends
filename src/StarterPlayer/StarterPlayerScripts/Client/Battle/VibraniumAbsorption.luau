--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "VibraniumAbsorption", 3.35)
	local p = scene.pieces
	scene.holdPose(1.45)
	local pos = scene.hero.center
	Art.wash(h, Color3.fromRGB(33, 6, 63), 0.56, 1.11)
	for i = 1, 3 do
		FX.pop(
			h,
			"Stored",
			p.pulse,
			scene.hero.feet,
			1.35 + 0.48 * (i - 1),
			{ from = 0.93, to = 1.09 + 0.18 * i, time = 0.61 }
		)
	end
	for i = 1, 4 do
		FX.after(h, (i - 1) * 0.19, function()
			local ring = FX.image("Charge", p.ring, 3, h)
			ring.Position = scene.hero.feet
			FX.grow(ring, 1.72, 0.72, 0.49)
			FX.tween(ring, 0.51, { Position = pos - UDim2.fromScale(0, 0.14) })
			FX.fade(ring, 0.2, 0.27)
		end)
	end
	for i, spot in scene.screenEnemies or {} do
		FX.throw(h, "Draw", p.star, spot.center, pos, 0.39, 0.2 + i * 0.066, function()
			FX.pop(h, "Absorb", p.pulse, pos, 0, { time = 0.29 })
		end, 180)
	end
	FX.pop(h, "Crown", p.shock, scene.hero.feet, 0.85, { to = 2.1, time = 0.94 })
	FX.pop(h, "Ready", p.claw, pos, 0.96, { to = 1.4 })
	FX.after(h, 0.98, function()
		scene.heal()
	end)
end
return m
