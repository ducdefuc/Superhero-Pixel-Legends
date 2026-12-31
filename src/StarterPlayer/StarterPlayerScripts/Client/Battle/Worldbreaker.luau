--!strict
local FX = require(script.Parent.FighterScene)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Worldbreaker", 2.55)
	local g = FX.holder(scene.groundLayer, "Fault", 2.55)
	local sky = FX.shade(h, Color3.fromRGB(3, 38, 19))
	FX.tween(sky, 0.28, { BackgroundTransparency = 0.46 })
	FX.tweenLater(1.24, sky, 0.39, { BackgroundTransparency = 1 })
	scene.holdPose(1.48)
	local origin = scene.onHero(SkinLooks.point(scene, "origin", Vector2.new(0.23, 0.55)))
	local focus = FX.middle(scene.targets)
	local orb = FX.image("Gamma", p.core, 5, h)
	orb.Position = origin
	FX.grow(orb, 0.07, 1.05, 0.38, Enum.EasingStyle.Quad)
	for i = 1, 8 do
		local a = i * math.pi / 4
		local dot = FX.image("Node", p.core, 4, h)
		dot.Position = origin + UDim2.fromScale(0.09 * math.cos(a), 0.17 * math.sin(a))
		FX.grow(dot, 0.08, 0.26, 0.2, Enum.EasingStyle.Quad)
		FX.tweenLater(0.08, dot, 0.3, { Position = origin }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(dot, 0.12, 0.29)
	end
	FX.fade(orb, 0.12, 0.36)
	for wave, art in { p.ring, p.surge, p.shockwave } do
		local t = 0.4 + 0.365 * (wave - 1)
		FX.pop(h, "Clap", p.charged, origin, t - 0.09, { time = 0.28, from = 0.3, to = 0.62 + wave * 0.2, zIndex = 6 })
		FX.after(h, t, function()
			local ring = FX.image("GammaRing", art, 3, h)
			ring.Position = origin
			FX.tween(ring, 0.35, { Position = UDim2.fromScale(1, origin.Y.Scale) }, Enum.EasingStyle.Linear)
			FX.grow(ring, 0.12, 2.1, 0.45, Enum.EasingStyle.Quad)
			FX.fade(ring, 0.19, 0.21)
			if wave < 3 and scene.shake then
				scene.shake(0.3 * wave)
			end
		end)
		for _, hit in scene.hits do
			if hit.pass ~= wave then
				continue
			end
			local spot = hit.spot
			local when = t
				+ 0.31
					* math.clamp((spot.center.X.Scale - origin.X.Scale) / math.max(0.01, 1 - origin.X.Scale), 0, 1)
			FX.after(h, when, hit.land)
			if wave == 1 then
				if p.crater then
					FX.pop(g, "Crater", p.crater, spot.feet, when, { time = 1.42, to = 1.4 })
				end
				FX.pop(h, "Flash", p.flash, spot.center, when, { time = 0.35, to = 0.71 })
			else
				FX.rise(
					h,
					"GammaVent",
					if wave == 2 then p.vent else p.gamma,
					spot.feet,
					when - 0.04,
					{ rise = 0.14, hold = 0.12, sink = 0.31 },
					4,
					if wave == 2 then 0.62 else 1
				)
				for sign = -1, 1, 2 do
					FX.arc(
						h,
						"Debris",
						p.rock,
						spot.feet,
						spot.feet + UDim2.fromScale(sign * 0.1, 0),
						0.12 * wave,
						0.79,
						when,
						sign * 360
					)
				end
			end
		end
	end
	FX.after(h, 0.4, scene.heal)
	FX.after(h, 1.31, function()
		scene.impact(focus)
	end)
end
return m
