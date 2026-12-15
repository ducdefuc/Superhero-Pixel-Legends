--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "BerserkerFrenzy", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(57, 21, 5), 0.38, 1.19)
	local copy = FX.flyer(h, scene.poses.attack, scene.home())
	scene.setHidden(true, copy)
	local n = #scene.hits
	for i, hit in scene.hits do
		local last = i == n
		local t = if last then 1.19 else 0.09 + 0.84 * (1 - (1 - (i - 1) / math.max(1, n - 1)) ^ 1.4)
		local pos = hit.spot.center
		FX.after(h, t, function()
			local feet = FX.strikeFeet(scene, hit.spot, 0.22)
			local trail = FX.stretch(
				h,
				"Streak",
				p.dash,
				copy.frame.Position - UDim2.fromScale(0, scene.hero.height * 0.5),
				pos,
				0.74,
				2
			)
			FX.fade(trail, 0.11, 0.025)
			FX.tween(copy.frame, 0.055, { Position = feet })
			if last then
				FX.showPose(copy, scene.poses.ultimate)
			end
		end)
		FX.pop(
			h,
			"Slash",
			if last then p.cross elseif i % 2 == 0 then p.back else p.slash,
			pos,
			t + 0.045,
			{ time = if last then 0.53 else 0.225, to = if last then 1.7 else 1, zIndex = 5 }
		)
		FX.after(h, t + 0.055, function()
			hit.land()
			if last then
				scene.impact(pos)
				FX.pop(h, "Split", p.burst, pos, 0.07, { to = 1.95, zIndex = 6 })
				for j = 1, 8 do
					local a = j * math.pi / 4
					FX.arc(
						h,
						"Sparks",
						p.spark,
						pos,
						pos + UDim2.fromScale(0.17 * math.sin(a), 0.2 * math.cos(a)),
						0.065,
						0.36,
						0,
						120
					)
				end
			end
		end)
	end
	FX.after(h, 1.39, function()
		FX.tween(copy.frame, 0.16, { Position = scene.home() })
	end)
	FX.after(h, 1.56, function()
		scene.setHidden(false)
		copy.frame:Destroy()
	end)
end
return m
