--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "DirectorsStrike", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local spot = scene.targets[1]
	local lock = spot.center
	Art.wash(h, Color3.fromRGB(0, 31, 44), 0.4, 1.4)
	FX.pop(h, "Brackets", p.brackets, lock, 0.04, { from = 1.77, to = 0.87, time = 1.46 })
	FX.pop(h, "Reticle", p.target, lock, 0.27, { from = 1.3, to = 0.91, time = 1.21 })
	local air = UDim2.fromScale(lock.X.Scale, 0.25)
	FX.throw(h, "Formation", p.squad, UDim2.fromScale(0.17, 0.18), air, 0.43, 0, function()
		FX.pop(h, "Patrol", p.squad, air, 0, { from = 1, time = 1.13 })
	end, 0)
	for i, hit in scene.hits do
		local from = air + UDim2.fromScale((i - 2) * 0.063, if i == 2 then -0.041 else 0.031)
		local t = 0.4 + i * 0.19
		FX.throw(h, "Drone", p.flight, scene.heroFront, from, 0.27, t - 0.29, function() end)
		FX.throw(h, "Salvo", p.salvo, from, hit.spot.center, 0.17, t, function()
			FX.pop(h, "DirectHit", p.blast, hit.spot.center, 0, { to = 0.9, time = 0.38 })
			hit.land()
			if i == #scene.hits then
				scene.impact(lock)
				scene.heal()
			end
		end)
	end
	for _, ally in scene.allies do
		FX.pop(h, "Orders", p.cross, ally.center, 0.92, { to = 0.97, time = 0.68 })
	end
end
return m
