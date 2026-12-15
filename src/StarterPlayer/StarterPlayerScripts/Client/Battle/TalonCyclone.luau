--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Cyclone", 2.32)
	local g = FX.holder(scene.groundLayer, "Crosswind", 2)
	local home = scene.home()
	local high = home + UDim2.fromScale(0.095, -0.27)
	local mid = FX.middle(scene.targets)
	local body = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, body)
	FX.tween(body.frame, 0.37, { Position = high }, Enum.EasingStyle.Quad)
	FX.pop(g, "Wind", p.ring, home, 0, { to = 1.1, time = 0.52 })
	for i, spot in scene.targets do
		local start = 0.05 + 0.03 * (i - 1)
		FX.after(h, start, function()
			local cyclone = FX.image("Whirl", p.vortex, 2, h)
			cyclone.Position = spot.center
			FX.grow(cyclone, 0.04, 1.04, 0.36, Enum.EasingStyle.Back)
			FX.tween(cyclone, 0.91, { Rotation = 620 }, Enum.EasingStyle.Linear)
			FX.fade(cyclone, 0.23, 0.68)
		end)
	end
	for wave = 1, 3 do
		local t = 0.2 + 0.21 * (wave - 1)
		FX.pop(h, "Spiral", p.spin, mid, t, { rotation = wave * 44, to = 1 + wave * 0.24, time = 0.36, zIndex = 3 })
		for _, hit in scene.hits do
			if hit.pass == wave then
				local pos = hit.spot.center
				FX.after(h, t + 0.024 * hit.target, hit.land)
				FX.arc(
					h,
					"Plumes",
					p.feathers,
					pos,
					pos + UDim2.fromScale(0.095 * (if wave == 2 then -1 else 1), 0.03),
					0.14,
					0.4,
					t,
					210
				)
			end
		end
	end
	local last = scene.hits[#scene.hits]
	local dive = last.pass == 4
	local goal = if dive then FX.strikeFeet(scene, last.spot, 0.63) else FX.middleFeet(scene)
	FX.after(h, 0.83, function()
		FX.tween(body.frame, 0.27, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.throw(h, "Dive", p.wind, high - UDim2.fromScale(0, scene.hero.height * 0.45), goal, 0.27, 0.83, function()
		if dive then
			last.land()
		end
		FX.pop(h, "Gust", p.burst, goal, 0, { anchor = feet, to = 1.45, time = 0.6, zIndex = 5 })
		FX.pop(g, "Ring", p.ring, goal, 0, { to = 1.6, time = 0.57 })
		scene.impact(goal)
		scene.heal()
		FX.hop(body, scene.home(), 0.36, 0.19)
	end)
	FX.after(h, 1.48, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end
return m
