--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "VoidWhisper", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(38, 6, 63), 0.45, 1.31)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local t = 0.12 + 0.055 * i
		FX.after(h, t, function()
			Art.spin(h, p.ring, pos, 1.1, 340, 0.77)
			for n = 1, 3 do
				local a = n * math.pi * 2 / 3
				local at = pos + UDim2.fromScale(0.08 * math.cos(a), 0.2 * math.sin(a))
				FX.throw(h, "Stone", p.stone, at, pos, 0.24, 0.46, function() end, 220)
			end
		end)
		FX.pop(h, "Shatter", p.crush, pos, t + 0.69, { to = 1.16, time = 0.48 })
		FX.after(h, t + 0.7, function()
			hit.land()
			if i == 1 then
				scene.impact(pos)
			end
		end)
	end
	if #scene.hits == 0 then
		scene.impact(scene.hero.center)
	end
end
return m
