--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "KrakenProtocol", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local core = scene.heroFront
	local mid = FX.middle(scene.targets)
	Art.wash(h, Color3.fromRGB(6, 48, 20), 0.41, 1.22)
	FX.pop(h, "Deploy", p.arms, scene.hero.center, 0, { to = 1.6, time = 0.68 })
	FX.pop(h, "Reactor", p.core, core, 0.34, { to = 1.36, time = 0.83 })
	local punch = 0
	for _, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass == 4 then
			punch += 1
			local last = punch == 3
			local t = 0.69 + 0.173 * (punch - 1)
			local origin = core + UDim2.fromScale(0, if punch % 2 == 0 then 0.081 else -0.09)
			FX.throw(h, "Piston", p.fist, origin, pos, 0.16, t, function()
				hit.land()
				FX.pop(h, "Crush", p.flash, pos, 0, { to = if last then 1.18 else 0.8, time = 0.29 })
			end)
		else
			if hit.pass == 2 then
				FX.throw(h, "Seize", p.coil, core, pos, 0.18, 0.04, function()
					FX.pop(h, "Lock", p.coil, pos, 0, { to = 1.4, time = 0.87 })
				end)
			end
			FX.throw(h, "Plasma", p.beam, core, pos, 0.2, 0.4, function()
				hit.land()
				FX.pop(h, "Flash", p.flash, pos, 0, { to = 0.84, time = 0.29 })
			end)
		end
	end
	FX.after(h, 1.19, function()
		scene.impact(mid)
		scene.heal()
	end)
	FX.pop(h, "Brace", p.guard, core, 1.15, { to = 1.32, time = 0.64 })
end
return m
