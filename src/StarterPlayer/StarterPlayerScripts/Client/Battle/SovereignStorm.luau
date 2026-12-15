--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "SovereignStorm", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(51, 29, 1), 0.43, 1.33)
	for i, spot in scene.screenEnemies or scene.targets do
		for j = 0, 3 do
			FX.pop(h, "Field", p.field, spot.feet, j * 0.28 + 0.034 * i, { from = 0.6, to = 1.17, time = 0.42 })
		end
	end
	local n = #scene.hits
	for i, hit in scene.hits do
		local t = 0.22 + 1.05 * (i - 1) / math.max(1, n - 1)
		local pos = hit.spot.feet
		FX.pop(
			h,
			"Bolt",
			if i == n then p.fork else p.bolt,
			pos,
			t,
			{ from = 0.77, to = if i == n then 1.37 else 1, time = 0.24, anchor = Vector2.new(0.5, 1) }
		)
		FX.pop(h, "Spark", p.spark, hit.spot.center, t + 0.06, { time = 0.21, rotation = 35 * i })
		FX.pop(h, "Ground", p.ground, pos, t + 0.04, { anchor = Vector2.new(0.5, 1), time = 0.28 })
		if i > 1 then
			FX.throw(h, "Arc", p.arc, scene.hits[i - 1].spot.center, hit.spot.center, 0.09, t - 0.09, function() end)
		end
		FX.after(h, t + 0.05, function()
			hit.land()
			if i == n then
				scene.impact(hit.spot.center)
			end
		end)
	end
end
return m
