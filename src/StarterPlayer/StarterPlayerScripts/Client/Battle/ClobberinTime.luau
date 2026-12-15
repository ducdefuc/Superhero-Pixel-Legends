--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local m = {}
-- Carry the living fighter and its overhead together. Bosses stay planted.
local function toss(h: Frame, spot: FX.Spot, from: UDim2, to: UDim2)
	local body, plate = spot.body, spot.overhead
	if not body or not plate then
		return
	end
	local home = plate.Position
	FX.travel(h, 0.76, function(t)
		if not body.Parent then
			return
		end
		local base = spot.feet
		local pos
		if t < 0.32 then
			pos = FX.lerp(base, from, t / 0.32)
		elseif t < 0.77 then
			local x = (t - 0.32) / 0.45
			pos = FX.lerp(from, to, x) - UDim2.fromScale(0, 0.105 * 4 * x * (1 - x))
		else
			pos = FX.lerp(to, base, (t - 0.77) / 0.23)
		end
		local delta = pos - base
		local offset = UDim2.fromScale(delta.X.Scale / spot.width, delta.Y.Scale / spot.height)
		body.Position = offset
		body.Rotation = if t < 0.77 then 360 * t / 0.77 else 0
		plate.Position = home + offset
	end)
end
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Clobber", 2.4)
	local g = FX.holder(scene.groundLayer, "Flatten", 2.4)
	local front = scene.targets[1]
	local at = FX.strikeFeet(scene, front, 0.26)
	local body = FX.flyer(h, scene.poses.idle, scene.home())
	scene.setHidden(true, body)
	FX.hop(body, at, 0.21, 0.055)
	local landing = scene.targets[#scene.targets].feet
	local lift = at - UDim2.fromScale(0, scene.hero.height * 1.14)
	for i, hit in scene.hits do
		if hit.pass == 2 then
			FX.after(h, 1.15, hit.land)
			FX.pop(g, "Split", p.crack, hit.spot.feet, 1.15, { time = 0.91 })
			FX.pop(h, "Dust", p.cloud, hit.spot.feet, 1.17, { anchor = feet, time = 0.58 })
		else
			local t = 0.21 + (i - 1) * 0.215
			FX.after(h, t, function()
				FX.showPose(body, scene.poses.attack)
				hit.land()
			end)
			FX.after(h, t + 0.11, function()
				FX.showPose(body, scene.poses.idle)
			end)
			FX.pop(h, "Hook", p.swipe, hit.spot.center, t, { rotation = if i == 1 then -25 else 25, time = 0.29 })
			FX.pop(h, "Star", p.spark, hit.spot.center, t + 0.04, { time = 0.2 })
		end
	end
	FX.after(h, 0.56, function()
		FX.showPose(body, scene.poses.ultimate)
		if front.boss or not front.body or not front.body.Visible then
			FX.pop(h, "Lift", p.boulder, lift, 0, { time = 0.33, to = 1.22 })
			FX.arc(h, "Boulder", p.boulder, lift, landing, 0.105, 0.35, 0.24, 360)
		else
			toss(h, front, lift, landing)
		end
	end)
	FX.pop(h, "Smash", p.smash, landing, 1.15, { anchor = feet, to = 1.35, time = 0.63 })
	FX.pop(g, "Wave", p.ring, landing, 1.15, { from = 0.1, to = 2.6, time = 0.6 })
	FX.after(h, 1.15, function()
		scene.impact(landing)
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.31, 0.08)
	end)
	FX.after(h, 1.47, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end
return m
