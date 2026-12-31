--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "TemporalEcho", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(20, 12, 79)), 0.61, 1.42)
	local mid = FX.middle(scene.targets)
	local tear = UDim2.fromScale(0.48, 0.43)
	Art.spin(h, p.core, tear, 1.16, 290, 1.37)
	FX.pop(h, "Open", p.rift, tear, 0.17, { to = 1.39, time = 1.31 })
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local dial = Art.spin(h, p.clock, pos, 1, 420, 1.18)
		dial.ImageTransparency = 0.19
		FX.pop(h, "Dial", p.dial, pos, 0.42, { from = 1.25, to = 0.93, time = 0.69 })
		FX.throw(h, "Rift", p.shot, tear, pos, 0.24, 0.68 + 0.039 * i, function()
			hit.land()
			FX.pop(h, "Break", p.burst, pos, 0, { to = 0.95, time = 0.52 })
			if i == 1 then
				scene.impact(mid)
			end
		end)
	end
end
return m
