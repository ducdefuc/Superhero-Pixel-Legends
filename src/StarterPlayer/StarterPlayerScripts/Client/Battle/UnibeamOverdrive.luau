--!strict
local FX = require(script.Parent.FighterScene)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "UnibeamOverdrive", 2.5)
	local origin = scene.onHero(Vector2.new(0.12, 0.53))
	scene.holdPose(1.38)
	FX.pop(h, "Reactor", p.core, origin, 0, { time = 0.65, to = 0.9, zIndex = 5 })
	for i = 1, 5 do
		FX.pop(h, "Lightning", p.arc, origin, 0.06 * i, { time = 0.18, rotation = 72 * i, to = 1.4 })
	end
	local last = scene.targets[#scene.targets].center
	local tip = UDim2.fromScale(last.X.Scale + 0.07, origin.Y.Scale)
	for i, spot in scene.targets do
		FX.pop(h, "Lock", p.reticle, spot.center, 0.035 * i, { time = 0.68, from = 1.8, to = 0.68, zIndex = 6 })
	end
	for wave = 1, 3 do
		local t = 0.38 + 0.206 * (wave - 1)
		FX.after(h, t, function()
			local bar = FX.stretch(h, "Beam", p.beam, origin, tip, 0.8 + wave * 0.11, 2)
			FX.fade(bar, 0.09, 0.1)
			FX.pop(h, "Muzzle", p.start, origin, 0, { from = 0.8, to = 1.04, time = 0.21, zIndex = 3 })
			FX.pop(h, "Tip", p.tip, tip, 0, { from = 0.8, time = 0.21, zIndex = 3 })
			for _, hit in scene.hits do
				if hit.pass == wave then
					hit.land()
					FX.pop(h, "Ion", p.impact, hit.spot.center, 0, { to = 0.4, time = 0.19 })
				end
			end
		end)
	end
	local punch = scene.hits[#scene.hits]
	if punch.pass == 4 then
		FX.throw(h, "Repulsor", p.fist, scene.heroFront, punch.spot.center, 0.27, 1, function()
			punch.land()
			scene.impact(punch.spot.center)
			scene.knockBack(punch.target, 0.55)
			FX.pop(h, "Overdrive", p.impact, punch.spot.center, 0, { to = 1.55, time = 0.59 })
		end)
	else
		FX.after(h, 0.88, function()
			scene.impact(last)
		end)
	end
	FX.after(h, 0.38, scene.heal)
end
return m
