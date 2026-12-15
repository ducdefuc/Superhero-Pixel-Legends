--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "SpiritOfBast", 2.49)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(41, 4, 70), 0.57, 1.42)
	local from = scene.heroFront
	local last = scene.targets[#scene.targets].center
	FX.pop(h, "Cub", p.cub, from, 0, { time = 0.32 })
	FX.pop(h, "Bast", p.head, from, 0.18, { time = 0.42 })
	local spirit = FX.image("Panther", p.spirit, 5, h)
	spirit.Position = from
	FX.grow(spirit, 0, 1.06, 0.39)
	FX.tweenLater(0.28, spirit, 0.59, { Position = last + UDim2.fromScale(0.053, 0) }, Enum.EasingStyle.Linear)
	for _, hit in scene.hits do
		local t = 0.28
			+ 0.59
				* math.clamp(
					(hit.spot.center.X.Scale - from.X.Scale) / math.max(0.08, last.X.Scale + 0.053 - from.X.Scale),
					0,
					1
				)
		FX.pop(h, "Claw", p.claws, hit.spot.center, t, { time = 0.32 })
		FX.pop(h, "Strike", p.impact, hit.spot.center, t + 0.074, { time = 0.36 })
		FX.after(h, t, hit.land)
	end
	FX.after(h, 0.88, function()
		FX.fade(spirit, 0.23, 0)
		FX.throw(h, "Roar", p.roar, last, from, 0.31, 0, function()
			scene.impact(from)
			scene.heal()
		end)
	end)
	for _, spot in FX.living(scene) do
		FX.pop(h, "Charge", p.ring, spot.feet, 1.1, { to = 1.09, time = 0.61 })
		FX.pop(h, "Burst", p.burst, spot.center, 1.21, { time = 0.4 })
	end
end
return m
