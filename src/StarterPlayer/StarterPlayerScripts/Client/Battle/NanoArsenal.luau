--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "NanoArsenal", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(4, 33, 57), 0.48, 1.21)
	local chest = scene.onHero(Vector2.new(0.09, 0.62))
	local focus = scene.hits[1].spot.center
	local final = focus
	FX.pop(h, "Reactor", p.core, chest, 0, { time = 1.26, to = 1.16 })
	for i = 1, 5 do
		local theta = math.rad((i - 3) * 34)
		local pod = chest - UDim2.fromScale(0.075 * math.cos(theta), 0.19 * math.sin(theta))
		FX.pop(h, "Deploy", p.blade, pod, 0.026 * i, { rotation = math.deg(theta) + 29, time = 0.83, to = 0.85 })
	end
	FX.after(h, 0.23, function()
		local fan = FX.stretch(h, "Converge", p.fan, chest - UDim2.fromScale(0.075, 0), focus, 1.26, 2)
		FX.fade(fan, 0.24, 0.31)
	end)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass == 2 then
			FX.arc(h, "Blade", p.blade, chest, pos, 0.21, 0.38, 0.55, 470)
			FX.after(h, 0.93, hit.land)
			FX.pop(h, "Slice", p.arc, pos, 0.91)
		elseif hit.pass == 3 then
			final = pos
			FX.after(h, 1.09, function()
				local beam = FX.stretch(h, "Unibeam", p.beam, chest, pos, 1.42, 3)
				FX.fade(beam, 0.19, 0.26)
				hit.land()
			end)
		else
			local t = 0.25 + 0.07 * i
			FX.after(h, t, hit.land)
			FX.pop(h, "Contact", p.flash, pos, t, { time = 0.18 })
		end
	end
	FX.after(h, 1.14, function()
		FX.pop(h, "Blast", p.burst, final, 0, { to = 1.34, time = 0.56, zIndex = 5 })
		scene.impact(final)
	end)
end
return m
