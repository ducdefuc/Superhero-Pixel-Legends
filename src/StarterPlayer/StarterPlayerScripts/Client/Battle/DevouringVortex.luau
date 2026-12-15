--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "DevouringVortex", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local mid = FX.middle(scene.targets)
	Art.wash(h, Color3.fromRGB(4, 49, 32), 0.47, 1.18)
	local hand = scene.heroFront
	FX.pop(h, "Reach", p.hand, hand, 0, { to = 1.45, time = 1.25 })
	Art.spin(h, p.vortex, mid, 1.85, -390, 1.23)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local t = 0.21 + 0.23 * i / #scene.hits
		FX.after(h, t, hit.land)
		FX.pop(h, "Touch", p.flare, pos, t, { to = 0.97 })
		FX.arc(h, "Pull", p.swirl, pos, hand, 0.19, 0.41, t + 0.12, -310)
	end
	FX.after(h, 0.46, function()
		scene.impact(mid)
	end)
	FX.after(h, 0.98, function()
		scene.heal()
		for _, spot in scene.team do
			FX.pop(h, "Restore", p.wave, spot.center, 0, { to = 0.57 })
		end
	end)
end
return m
