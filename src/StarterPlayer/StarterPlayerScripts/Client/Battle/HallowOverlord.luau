--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "HallowOverlord", 4.15)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(32, 64, 5), 0.44, 1.52)
	local glider = FX.flyer(h, scene.poses.ultimate, scene.home())
	scene.setHidden(true, glider)
	local high = UDim2.fromScale(0.48, 0.36)
	local far = UDim2.fromScale(0.91, 0.28)
	FX.hop(glider, high, 0.29, 0.12)
	FX.after(h, 0.29, function()
		FX.tween(glider.frame, 0.98, { Position = far }, Enum.EasingStyle.Linear)
	end)
	local index = 0
	for volley = 1, 5 do
		local t = 0.29 + (volley - 1) * 0.208
		local at = FX.lerp(high, far, (t - 0.29) / 0.98)
		FX.pop(h, "Exhaust", p.fire, at - UDim2.fromScale(0.06, 0.03), t, { time = 0.23 })
		FX.pop(
			h,
			"Volley",
			if volley >= 3 then p.trio elseif volley == 2 then p.fan else p.jet,
			at,
			t,
			{ to = 0.84, time = 0.19 }
		)
		for j = 1, volley do
			index += 1
			local hit = scene.hits[index]
			if not hit then
				break
			end
			local pos = hit.spot.center
			FX.arc(h, "Fall", p.bomb, at + UDim2.fromScale((j - 1) * 0.014, 0), pos, 0.052, 0.25, t + j * 0.022, 215)
			FX.after(h, t + j * 0.022 + 0.25, function()
				hit.land()
				FX.pop(
					h,
					"Burst",
					p.blast,
					pos,
					0,
					{ to = if volley == 5 then 1.12 else 0.74, time = 0.27, rotation = j * 28 }
				)
				if volley == 5 and j == 1 then
					scene.impact(pos)
				end
			end)
		end
	end
	FX.after(h, 1.3, function()
		FX.hop(glider, scene.home(), 0.32, 0.08)
	end)
	FX.after(h, 1.64, function()
		scene.setHidden(false)
		glider.frame:Destroy()
	end)
	for _, spot in scene.targets do
		for i = 0, 4 do
			FX.pop(
				h,
				"Gas",
				p.cloud,
				spot.feet - UDim2.fromScale(0, 0.044),
				1.53 + 0.42 * i,
				{ from = 0.36, to = 0.94, time = 0.72, rotation = i * 18 }
			)
		end
	end
end
return m
