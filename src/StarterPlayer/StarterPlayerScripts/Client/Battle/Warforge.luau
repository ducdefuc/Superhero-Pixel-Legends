--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Warforge", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(12, 13, 20), 0.4, 1.15)
	local barrel = scene.onHero(Vector2.new(0.31, 0.77))
	local endPoint = FX.middle(scene.targets)
	for _, hit in scene.hits do
		local pos = hit.spot.center
		local pass = hit.pass or 1
		if pass == 4 then
			endPoint = pos
			Art.spin(h, p.lock, pos, 1.16, 90, 1.33)
			FX.throw(h, "Salvo", p.volley, barrel, pos, 0.26, 0.94, function()
				hit.land()
				FX.pop(h, "Overload", p.blast, pos, 0, { time = 0.57, to = 1.36 })
			end)
		else
			local t = 0.08 + (pass - 1) * 0.27 + 0.17 * hit.target / #scene.targets
			FX.pop(h, "Muzzle", p.flash, barrel, t, { time = 0.13 })
			FX.throw(h, "Sweep", if pass == 2 then p.rocket else p.shot, barrel, pos, 0.16, t, function()
				hit.land()
				FX.pop(h, "Impact", p.impact, pos, 0, { to = 0.76, time = 0.22 })
			end)
		end
	end
	FX.after(h, 1.22, function()
		scene.impact(endPoint)
	end)
end
return m
