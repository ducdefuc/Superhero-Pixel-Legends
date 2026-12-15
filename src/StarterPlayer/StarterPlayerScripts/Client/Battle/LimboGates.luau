--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "LimboGates", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(32, 3, 68), 0.6, 1.27)
	local origin = scene.heroFront
	local levels = { 0.01, -0.21, 0.074, -0.105 }
	local gates = { p.one, p.two, p.three, p.five }
	local times = { 0.06, 0.31, 0.56, 0.98 }
	local counts = { 1, 2, 3, 5 }
	local index = 0
	local group = 0
	local focus = FX.middle(scene.targets)
	for i, hit in scene.hits do
		local wave = if hit.pass == 4 then 4 elseif i <= 1 then 1 elseif i <= 3 then 2 else 3
		local pos = hit.spot.center
		local gate = origin + UDim2.fromScale(0.042 * wave, levels[wave])
		local t = times[wave]
		if group ~= wave then
			group = wave
			index = 0
			FX.pop(h, "Open", gates[wave], gate, t, { time = 0.39, to = if wave == 4 then 1.71 else 1.43 })
			if wave == 4 then
				focus = pos
				FX.after(h, t, function()
					Art.spin(h, p.vortex, pos, 1.83, -230, 0.71)
				end)
			end
		end
		index += 1
		local start = gate + UDim2.fromScale(0.026, (index - (counts[wave] + 1) * 0.5) * 0.059)
		FX.throw(h, "Sword", p.sword, start, pos, 0.18, t + 0.1, function()
			hit.land()
			FX.pop(
				h,
				"Pin",
				if wave == 4 then p.sword else p.gate,
				pos,
				0,
				{ rotation = FX.angle(h, start, pos), time = 0.29, to = 0.8 }
			)
		end)
	end
	FX.after(h, 1.29, function()
		FX.pop(h, "SoulStar", p.star, focus, 0, { to = 1.44, time = 0.56, zIndex = 5 })
		scene.impact(focus)
	end)
end
return m
