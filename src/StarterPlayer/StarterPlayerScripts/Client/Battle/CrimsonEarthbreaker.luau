--!strict
local FX = require(script.Parent.FighterScene)
local Ground = require(script.Parent.TankGround)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "CrimsonRush", 2.3)
	local g = Ground.plant(scene)
	local home = scene.home()
	local endSpot = scene.targets[#scene.targets]
	local goal = endSpot.feet + UDim2.fromScale(0.045, 0)
	local body = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, body)
	local crescent = FX.image("Crescent", p.crescent, 6, h)
	local streak = FX.image("Streak", p.rush, 2, h)
	crescent.Visible = false
	streak.Visible = false
	FX.tween(body.frame, 0.23, { Position = home - UDim2.fromScale(0.03, 0) })
	FX.after(h, 0.23, function()
		crescent.Visible = true
		streak.Visible = true
		FX.travel(h, 0.55, function(progress)
			local pos = FX.lerp(home - UDim2.fromScale(0.03, 0), goal, progress)
			body.frame.Position = pos
			crescent.Position = pos + UDim2.fromScale(0.045, -0.093)
			streak.Position = pos - UDim2.fromScale(0.105, 0.088)
		end)
	end)
	for _, hit in scene.hits do
		local spot = hit.spot
		local fraction =
			math.clamp((spot.feet.X.Scale - home.X.Scale) / math.max(goal.X.Scale - home.X.Scale, 0.01), 0, 1)
		local t = if hit.pass == 2 then 0.79 else 0.23 + fraction * 0.5
		FX.after(h, t, hit.land)
		FX.pop(h, "Crash", p.shock, spot.center, t, { time = 0.31, to = if hit.pass == 2 then 1.65 else 0.8 })
		if hit.pass ~= 2 then
			FX.after(g, t, function()
				local trail = FX.image("Rift", p.trail, 2, g)
				trail.Position = spot.feet
				FX.grow(trail, 0.1, 1, 0.12, Enum.EasingStyle.Quad)
			end)
		end
	end
	FX.after(h, 0.8, function()
		scene.impact(endSpot.center)
		scene.heal()
		crescent:Destroy()
		streak:Destroy()
	end)
	FX.after(h, 0.97, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.42, 0.145)
	end)
	FX.after(h, 1.4, function()
		scene.setHidden(false)
		body.frame:Destroy()
	end)
end
return m
