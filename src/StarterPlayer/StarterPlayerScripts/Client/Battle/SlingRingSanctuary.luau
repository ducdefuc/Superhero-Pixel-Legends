--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "SlingRingSanctuary", 4.35)
	local p = scene.pieces
	scene.holdPose(1.45)
	local team = FX.living(scene)
	local center = FX.middle(team)
	local floor = UDim2.fromScale(center.X.Scale, 0.83)
	Art.wash(h, Color3.fromRGB(59, 33, 3), 0.45, 1.48)
	Art.spin(h, p.mandala, scene.hero.center, 0.98, 230, 1.32)
	for i, spot in team do
		FX.pop(h, "Ward", p.seal, spot.center, 0.44 + 0.06 * i, { time = 0.57 })
		FX.pop(h, "Star", p.star, spot.feet, 0.78 + 0.06 * i, { to = 1.34, time = 0.49 })
	end
	FX.pop(h, "Mandala", p.ribs, floor, 0.45, { anchor = Vector2.new(0.5, 1), from = 0.13, to = 1.13, time = 0.87 })
	FX.after(h, 0.76, function()
		local dome = FX.image("Sanctuary", p.dome, 1, h)
		dome.AnchorPoint = Vector2.new(0.5, 1)
		dome.Position = floor
		dome.ImageTransparency = 0.42
		FX.grow(dome, 0.82, 1.12, 0.28)
		FX.fade(dome, 0.52, 2.66)
		scene.impact(center)
		scene.heal()
	end)
end
return m
