--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Shatterweb", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(32, 12, 76), 0.44, 0.95)
	local mid = FX.middle(scene.targets)
	Art.spin(h, p.net, scene.heroFront, 0.95, 150, 0.52)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local delay = 0.12 + 0.27 * i / #scene.hits
		FX.throw(h, "Silk", p.shot, scene.heroFront, pos, 0.19, delay, function()
			hit.land()
			FX.pop(h, "Web", p.net, pos, 0, { time = 0.78, to = 1.22 })
			FX.pop(h, "Fracture", p.crack, pos, 0.31, { time = 0.35 })
			for j = -1, 1, 2 do
				FX.pop(h, "Glint", p.glint, pos + UDim2.fromScale(j * 0.035, -0.07), 0.13)
			end
		end)
	end
	FX.after(h, 0.53, function()
		scene.impact(mid)
	end)
end
return m
