--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "RingDominion", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local mid = FX.middle(scene.targets)
	local sky = UDim2.fromScale(0.5, 0.32)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(55, 20, 6)), 0.61, 1.27)
	local wall = FX.image("Formation", p.wall, 3, h)
	wall.Position = scene.hero.center
	FX.grow(wall, 0.2, 1.36, 0.19, Enum.EasingStyle.Back)
	FX.tween(wall, 0.27, { Position = sky }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.2)
	FX.fade(wall, 0.16, 0.34)
	scene.heal()
	for _, spot in scene.team do
		FX.pop(h, "Guard", p.ring, spot.center, 0.11, { to = 1.24 })
	end
	FX.after(h, 0.28, function()
		Art.spin(h, p.vortex, sky, 1.84, 340, 1.16)
		Art.spin(h, p.circle, sky, 1.32, -175, 1.15)
	end)
	for n = 1, 10 do
		local a = math.rad(n * 36)
		local point = sky + UDim2.fromScale(0.245 * math.cos(a), 0.22 * math.sin(a))
		FX.arc(h, "Orbit", p.ring, scene.heroFront, point, 0.08, 0.28, 0.18, 310)
		FX.throw(h, "Dive", p.ring, point, mid, 0.39, 0.49 + n * 0.039, function() end, 400)
	end
	for _, hit in scene.hits do
		local pass = hit.pass or 1
		local pos = hit.spot.center
		local t = 0.49 + 0.293 * (pass - 1) + 0.09 * hit.target / #scene.targets
		local from = if pass == 1 then scene.heroFront elseif pass == 2 then UDim2.fromScale(1.05, pos.Y.Scale) else sky
		FX.throw(h, "Rush", p.flight, from, pos, 0.15, t, function()
			hit.land()
			FX.pop(h, "Burst", p.sun, pos, 0, { to = if pass == 3 then 1 else 0.61, time = 0.29 })
		end)
	end
	FX.after(h, 1.27, function()
		scene.impact(mid)
		FX.pop(h, "Dominion", p.circle, mid, 0, { to = 1.32, time = 0.5 })
	end)
end
return m
