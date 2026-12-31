--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "ContainmentGrid", 4.12)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(79, 40, 0), 0.43, 1.63)
	for i, spot in scene.targets do
		local pos = spot.center
		local cell = FX.image("Containment", p.hex, 2, h)
		cell.Position = pos - UDim2.fromScale(0, 0.64)
		FX.tweenLater(0.043 * i, cell, 0.29, { Position = pos }, Enum.EasingStyle.Back)
		FX.fade(cell, 0.33, 3.54)
		for j = 0, 3 do
			FX.pop(h, "Grid", p.grid, pos, 0.36 + 0.044 * i + 0.9 * j, { time = 0.57, from = 0.33, to = 1.16 })
		end
	end
	local chest = SkinLooks.at(scene, "chest", scene.hero.center)
	Art.spin(h, p.core, chest, 1, 345, 1.59)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local t = if hit.pass == 2 then 1.01 + 0.36 * (1 - pos.X.Scale) else 0.26 + 0.6 * pos.X.Scale
		FX.after(h, t, function()
			for j = -1, 1, 2 do
				local shift = UDim2.fromScale(0, 0.024 * j)
				local beam = FX.stretch(h, "Lock", p.beam, chest + shift, pos + shift, 0.84, 4)
				FX.fade(beam, 0.13, 0.06)
			end
			FX.pop(h, "Spark", p.flash, pos, 0, { time = 0.32 })
			hit.land()
			if i == #scene.hits then
				scene.impact(pos)
				FX.pop(h, "Burst", p.burst, pos, 0, { to = 1.36, time = 0.47 })
			end
		end)
	end
	FX.throw(h, "Sweep", p.pair, chest, FX.middle(scene.targets), 0.23, 0.25, function() end)
end
return m
