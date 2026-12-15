--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "EdenLullaby", 3.54)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(7, 61, 44), 0.43, 1.55)
	local head = scene.hero.center - UDim2.fromScale(0, scene.hero.height * 0.55)
	FX.pop(h, "Antenna", p.antenna, head, 0, { time = 0.73 })
	local enemies = scene.screenEnemies or {}
	for i = 0, 2 do
		FX.throw(h, "Lullaby", p.waves, head, UDim2.fromScale(0.97, 0.54), 0.63, 0.19 + 0.16 * i, function() end, 0)
	end
	for i, spot in enemies do
		local above = spot.center - UDim2.fromScale(0, spot.height * 0.49)
		for j = 0, 2 do
			FX.pop(
				h,
				"Sleep",
				p.sleep,
				above - UDim2.fromScale(0, j * 0.029),
				0.43 + 0.036 * i + 0.235 * j,
				{ to = 1.1 - 0.2 * j, time = 0.68 }
			)
		end
	end
	for i, ally in FX.living(scene) do
		local t = 0.37 + 0.06 * i
		FX.pop(h, "Seed", p.bud, ally.feet, t, { anchor = Vector2.new(0.5, 1), time = 0.47 })
		FX.pop(h, "Bloom", p.bloom, ally.feet, t + 0.19, { anchor = Vector2.new(0.5, 1), to = 1.06, time = 1.06 })
		for j = 0, 2 do
			FX.pop(h, "Spark", p.spark, ally.center, t + 0.22 + j * 0.88, { time = 0.57 })
		end
	end
	FX.after(h, 0.83, function()
		scene.heal()
		scene.impact(FX.middle(FX.living(scene)))
	end)
end
return m
