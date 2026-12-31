--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "HellfireJudgment", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(91, 19, 0)), 0.62, 1.48)
	local at = scene.hero.center
	for i, spot in scene.screenEnemies or scene.targets do
		local t = 0.05 + 0.042 * i
		FX.after(h, t, function()
			local chain = FX.stretch(h, "Chain", p.lash, at, spot.center, 0.72, 3)
			FX.fade(chain, 0.16, 0.34)
			Art.spin(h, p.coil, spot.center, 1.08, -245, 0.62)
		end)
		FX.pop(h, "Bind", p.lock, spot.center, t + 0.22, { to = 1.15, time = 0.71 })
		FX.pop(h, "Release", p.burst, spot.center, t + 0.69, { to = 0.87, time = 0.37 })
	end
	for i, hit in scene.hits do
		local t = 0.61 + (i - 1) * 0.077
		local from = at + UDim2.fromScale(0.029, if i % 2 == 0 then 0.029 else -0.026)
		local pos = hit.spot.center
		FX.pop(h, "Flare", p.flare, from, t, { to = 0.62, time = 0.15 })
		FX.throw(h, "Fire", if i % 2 == 0 then p.double else p.bullet, from, pos, 0.14, t, function()
			hit.land()
			FX.pop(h, "Burst", p.flare, pos, 0, { to = 0.99, time = 0.24 })
			if i == #scene.hits then
				scene.impact(pos)
			end
		end)
	end
end
return m
