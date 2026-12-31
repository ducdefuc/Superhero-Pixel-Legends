--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "DreadPact", 5.14)
	local p = scene.pieces
	scene.holdPose(1.45)
	local line = scene.screenEnemies or {}
	local mid = FX.middle(line)
	local gate = UDim2.fromScale(math.clamp(mid.X.Scale - 0.083, 0.46, 0.74), 0.38)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(21, 0, 26)), 0.79, 1.97)
	Art.spin(h, p.sigil, gate, 1.54, 254, 1.92)
	FX.pop(h, "Portal", p.portal, gate, 0.19, { to = 1.31, time = 1.75 })
	FX.pop(h, "Demon", p.demon, gate, 0.36, { from = 0.16, to = 1.15, time = 1.63, zIndex = 3 })
	for i, spot in line do
		local t = 0.54 + 0.038 * i
		FX.after(h, t, function()
			local tendril = FX.stretch(h, "Tendril", p.grasp, gate, spot.center, 1, 4)
			FX.fade(tendril, 0.4, 0.48)
		end)
		FX.pop(
			h,
			"Grip",
			if i % 2 == 0 then p.claw else p.coil,
			spot.center,
			t + 0.1,
			{ to = 1.11, time = 1.02, zIndex = 5 }
		)
		FX.pop(h, "Curse", p.seal, spot.center, t + 0.17, { time = 0.53, zIndex = 6 })
	end
	for i, ally in FX.living(scene) do
		FX.throw(h, "Bargain", p.bolt, gate, ally.center, 0.32, 0.88 + 0.04 * i, function()
			FX.pop(h, "Grant", p.burst, ally.center, 0, { to = 0.88, time = 0.45 })
		end)
		for j = 0, 3 do
			FX.pop(h, "Sigil", p.seal, ally.feet, 1.27 + 0.92 * j, { time = 0.71, from = 0.41, to = 0.83 })
		end
	end
	FX.after(h, 1.28, function()
		scene.impact(gate)
		scene.heal()
	end)
	FX.pop(h, "Price", p.burst, scene.hero.center, 1.41, { to = 1.53, time = 0.48, zIndex = 6 })
end
return m
