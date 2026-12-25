--!strict
-- Angry Woman's Order in the Court: both fists come down like a gavel, twice. The first slam cracks
-- the floor, the second sends a wave through the whole line, and a ring closes on everyone it Seals.

local FX = require(script.Parent.FighterScene)

local OrderInTheCourt = {}

local FEET = Vector2.new(0.5, 1)
local FIRST = 0.46
local SECOND = 1.04

function OrderInTheCourt.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "OrderInTheCourt", 2.9)
	local g = FX.holder(scene.groundLayer, "Gavel", 2.9)
	local home = scene.home()
	local front = scene.targets[1]
	local middle = FX.middleFeet(scene)
	local near = FX.strikeFeet(scene, front, 0.2)
	local center = UDim2.fromScale(math.max(middle.X.Scale - 0.02, near.X.Scale), near.Y.Scale)
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)

	-- Each enemy's first hit goes with the first slam, its second with the second.
	local struck: { [number]: number } = {}
	for _, hit in scene.hits do
		local pass = (struck[hit.target] or 0) + 1
		struck[hit.target] = pass
		local from = if pass == 1 then near else center
		local t = (if pass == 1 then FIRST else SECOND)
			+ math.abs(hit.spot.feet.X.Scale - from.X.Scale) * (if pass == 1 then 0.4 else 0.6)
		FX.after(h, t, hit.land)
		if pass == 1 then
			FX.pop(h, "Hit", p.hit, hit.spot.center, t, { to = 0.8, time = 0.28, zIndex = 5 })
		else
			FX.pop(h, "Flame", p.flame, hit.spot.feet, t, { anchor = FEET, to = 1.2, time = 0.42, zIndex = 5 })
			-- The Seal: a ring drops round it and closes.
			FX.pop(h, "Seal", p.ring, hit.spot.center, t + 0.2, { from = 1.5, to = 0.72, time = 0.75, zIndex = 6 })
		end
	end

	FX.after(h, 0.08, function()
		FX.hop(body, near, FIRST - 0.08, 0.24)
	end)
	FX.after(h, FIRST, function()
		FX.showPose(body, scene.poses.ultimate)
		if scene.shake then
			scene.shake(0.5)
		end
	end)
	FX.pop(g, "Crack", p.crack, near, FIRST, { from = 0.3, to = 0.95, time = 1.5 })
	FX.pop(h, "Burst", p.burst, near, FIRST, { anchor = FEET, from = 0.4, to = 1.05, time = 0.36, zIndex = 5 })
	FX.pop(h, "Puff", p.puff, near - UDim2.fromScale(0.05, 0), FIRST + 0.05, { anchor = FEET, to = 1.1, time = 0.5 })

	-- Up again, higher, and down in the middle of them.
	FX.after(h, FIRST + 0.16, function()
		FX.showPose(body, scene.poses.attack)
		FX.hop(body, center, SECOND - FIRST - 0.16, 0.36)
	end)
	FX.after(h, SECOND, function()
		FX.showPose(body, scene.poses.ultimate)
		scene.impact(center - UDim2.fromScale(0, 0.12))
	end)
	FX.pop(g, "Crack", p.crack, center, SECOND, { from = 0.4, to = 1.45, time = 1.4 })
	FX.pop(g, "Wave", p.wave, center, SECOND, { from = 0.15, to = 1.6, time = 0.6 })
	FX.pop(h, "Slam", p.slam, center, SECOND, { anchor = FEET, from = 0.3, to = 1.15, time = 0.6, zIndex = 5 })
	FX.pop(h, "Dust", p.dust, center, SECOND + 0.18, { anchor = FEET, from = 0.5, to = 1.35, time = 0.75, zIndex = 4 })
	for i = -2, 2 do
		if i ~= 0 then
			FX.arc(
				h,
				"Rock",
				if i % 2 == 0 then p.rock else p.stone,
				center,
				center + UDim2.fromScale(0.075 * i, 0),
				0.2 + 0.05 * math.abs(i),
				0.62,
				SECOND,
				200 * i
			)
		end
	end
	FX.after(h, SECOND + 0.5, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.36, 0.2)
	end)
	FX.after(h, SECOND + 0.86, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return OrderInTheCourt
