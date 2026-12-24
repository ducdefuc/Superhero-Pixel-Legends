--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "DominionOmega", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(14, 15, 23), 0.67, 1.56)
	local gate = UDim2.fromScale(0.52, 0.3)
	Art.spin(h, p.edge, gate, 1.26, -174, 1.53)
	FX.pop(h, "Rift", p.portal, gate, 0, { to = 1.24, time = 1.52 })
	for i, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass then
			FX.after(h, 1.12, function()
				local beam = FX.stretch(h, "Omega", p.ray, gate, pos, 1.41, 6)
				FX.fade(beam, 0.19, 0.28)
				hit.land()
				scene.impact(pos)
			end)
			FX.pop(h, "Blast", p.burst, pos, 1.16, { to = 1.53, time = 0.59 })
		else
			local t = 0.19 + (i - 1) * 0.056
			local dst = UDim2.fromScale(0.33 + 0.054 * i, 0.21 + 0.16 * (i % 2))
			FX.throw(h, "Legion", p.drone, gate, dst, 0.19, t, function()
				FX.pop(h, "Reticle", p.eye, dst, 0, { time = 0.33 })
				FX.throw(h, "Ray", p.bolt, dst, pos, 0.14, 0, function()
					hit.land()
					FX.pop(h, "Blast", p.burst, pos, 0, { to = 0.49, time = 0.21 })
				end)
			end)
		end
	end
end
return m
