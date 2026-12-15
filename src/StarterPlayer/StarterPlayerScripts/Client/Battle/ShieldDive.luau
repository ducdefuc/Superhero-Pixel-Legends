--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "ShieldDive", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(4, 42, 73), 0.37, 1.05)
	local flyer = FX.flyer(h, scene.poses.ultimate, scene.home())
	scene.setHidden(true, flyer)
	local front = scene.hits[1].spot
	local dive = FX.strikeFeet(scene, front, 0.23)
	local sky = dive - UDim2.fromScale(0.12, 0.79)
	local shield = FX.image("StarShield", p.shield, 6, flyer.frame)
	shield.Size = UDim2.fromScale(0.58, 0.52)
	shield.Position = UDim2.fromScale(0.86, 0.59)
	FX.tween(flyer.frame, 0.32, { Position = sky }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.pop(h, "Ascent", p.climb, scene.hero.center, 0.04)
	FX.after(h, 0.38, function()
		FX.tween(flyer.frame, 0.29, { Position = dive }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.throw(h, "Dive", p.dive, sky, front.center, 0.29, 0, function() end, 0)
	end)
	FX.after(h, 0.68, function()
		shield.Visible = false
		scene.hits[1].land()
		FX.pop(h, "Impact", p.burst, front.center, 0, { time = 0.5, to = 1.33, zIndex = 6 })
		scene.impact(front.center)
	end)
	for i, hit in scene.hits do
		if i == 1 then
			continue
		end
		local pos = hit.spot.center
		FX.throw(h, "Feather", p.wing, front.center, pos, 0.08 + 0.27 * i / #scene.hits, 0.71, function()
			hit.land()
			FX.pop(h, "Wingbeat", p.gust, pos, 0, { time = 0.29 })
		end, 270)
	end
	FX.after(h, 1.04, function()
		FX.hop(flyer, scene.home(), 0.39, 0.24)
		FX.throw(h, "Return", p.back, front.center, scene.hero.center, 0.39, 0, function()
			scene.setHidden(false)
			flyer.frame:Destroy()
			scene.heal()
			FX.pop(h, "Guard", p.shield, scene.heroFront, 0, { to = 1.21, time = 0.55 })
		end, 0)
	end)
end
return m
