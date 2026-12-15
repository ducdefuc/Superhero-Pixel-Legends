--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "TesseractCage", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(5, 16, 63), 0.45, 1.14)
	local pos = scene.hits[1].spot.center
	local hand = scene.onHero(Vector2.new(-0.18, 0.88))
	FX.pop(h, "Raise", p.cube, hand, 0, { time = 1.14 })
	Art.spin(h, p.frame, pos, 1.33, 180, 1.13)
	FX.pop(h, "Cage", p.cage, pos, 0.13, { from = 2.1, to = 1.06, time = 1.09 })
	for i, hit in scene.hits do
		local t = 0.28 + (i - 1) * 0.39
		FX.throw(h, "CubeBeam", p.beam, hand, pos, 0.24, t, function()
			hit.land()
			FX.pop(h, "Shards", p.burst, pos, 0, { to = if i == 1 then 0.84 else 1.53 })
		end)
	end
	FX.after(h, 0.94, function()
		scene.impact(pos)
		scene.heal()
		for _, spot in FX.living(scene) do
			local order = FX.image("Order", p.order, 3, h)
			order.ImageColor3 = Color3.fromRGB(255, 66, 79)
			order.Position = spot.center
			FX.tween(order, 0.39, { Position = spot.center - UDim2.fromScale(0, 0.15) })
			FX.fade(order, 0.25, 0.23)
		end
	end)
end
return m
