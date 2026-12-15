--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "NovaOutlaw", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(8, 37, 59), 0.4, 1.24)
	local flyer = FX.flyer(h, scene.poses.ultimate, scene.home())
	scene.setHidden(true, flyer)
	local air = scene.home() + UDim2.fromScale(0.042, -0.265)
	local muzzle = air + UDim2.fromScale(scene.hero.width * 0.42, -scene.hero.height * 0.61)
	FX.tween(flyer.frame, 0.26, { Position = air }, Enum.EasingStyle.Back)
	for side = -1, 1, 2 do
		for n = 0, 4 do
			FX.pop(
				h,
				"Jet",
				p.jet,
				air + UDim2.fromScale(side * 0.023, 0.025),
				0.2 + n * 0.205,
				{ to = 0.76, time = 0.3, rotation = 7 }
			)
		end
	end
	local mid = FX.middle(scene.targets)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass then
			FX.after(h, 1.19, hit.land)
			FX.pop(h, "NovaHit", p.flash, pos, 1.19, { to = 1.15 })
		else
			local t = 0.21 + math.floor((i - 1) / 2) * 0.212 + (i - 1) % 2 * 0.063
			local start = muzzle + UDim2.fromScale(0, if i % 2 == 0 then 0.034 else -0.034)
			FX.pop(h, "Fire", p.spark, start, t, { time = 0.17 })
			FX.throw(h, "Bolt", p.bolt, start, pos, 0.175, t, function()
				hit.land()
				FX.pop(h, "Burn", p.flash, pos, 0, { time = 0.2 })
			end)
		end
	end
	FX.throw(h, "Twin", p.pair, muzzle, mid, 0.23, 0.96, function()
		scene.impact(mid)
		FX.pop(h, "Supernova", p.nova, mid, 0, { to = 1.37, time = 0.56, zIndex = 5 })
	end)
	FX.after(h, 1.23, function()
		FX.tween(flyer.frame, 0.21, { Position = scene.home() })
	end)
	FX.after(h, 1.47, function()
		scene.setHidden(false)
		flyer.frame:Destroy()
	end)
end
return m
