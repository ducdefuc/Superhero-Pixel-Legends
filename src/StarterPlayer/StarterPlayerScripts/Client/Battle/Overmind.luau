--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Overmind", 5.25)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(39, 7, 69)), 0.65, 1.51)
	local head = scene.hero.center - UDim2.fromScale(0, 0.072)
	Art.spin(h, p.orbit, head, 1.31, 385, 1.57)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local t = 0.069 * i
		FX.after(h, t, function()
			Art.spin(h, p.circle, pos, 1.04, -140, 1.03)
		end)
		FX.throw(h, "Mind", p.arrow, head, pos, 0.29, t + 0.45, function()
			hit.land()
			FX.pop(h, "Pulse", p.flash, pos, 0, { to = 1.22, time = 0.48 })
			if i == 1 then
				scene.impact(pos)
				scene.heal()
			end
		end)
		FX.throw(h, "Link", p.wave, pos, head, 0.24, t + 0.86, function() end)
	end
	for _, ally in scene.team do
		for i = 0, 4 do
			FX.pop(h, "Halo", p.halo, ally.feet, 0.74 + 0.85 * i, { to = 0.86, time = 0.76 })
			FX.pop(h, "Glow", p.glow, ally.center, 0.83 + 0.85 * i, { to = 0.56, time = 0.46 })
		end
	end
end
return m
