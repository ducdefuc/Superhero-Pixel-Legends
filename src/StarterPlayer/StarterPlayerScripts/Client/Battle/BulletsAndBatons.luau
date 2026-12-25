--!strict
-- Agent Sister's Bullets and Batons: six pistol shots along the line, each with its flash and its
-- casing, then she runs in and slams both batons down in the middle of whoever is left.

local FX = require(script.Parent.FighterScene)

local BulletsAndBatons = {}

local FIRST_SHOT = 0.2
local SHOT_GAP = 0.11
local FLIGHT = 0.09
-- The pistol's muzzle in her shooting pose, in her heights from her feet.
local MUZZLE = Vector2.new(0.5, 0.64)

function BulletsAndBatons.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "BulletsAndBatons", 2.9)
	local home = scene.home()
	local stand = home + UDim2.fromScale(0.045, 0)
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)
	FX.tween(body.frame, 0.16, { Position = stand })

	local shots = math.min(scene.openingHits, #scene.hits)
	local slams = #scene.hits - shots
	local gun = FX.fromFeet(stand, scene.hero.height, MUZZLE)
	for i = 1, shots do
		local hit = scene.hits[i]
		local t = FIRST_SHOT + SHOT_GAP * (i - 1)
		FX.pop(h, "Muzzle", p.muzzle, gun, t, { from = 0.5, to = 0.95, time = 0.12, zIndex = 6 })
		FX.after(h, t, function()
			-- The kick of the shot.
			body.picture.Position = UDim2.fromScale(-0.035, 0)
			FX.tween(body.picture, 0.08, { Position = UDim2.fromScale(0, 0) })
		end)
		FX.arc(h, "Casing", p.casing, gun, stand - UDim2.fromScale(0.035, 0), 0.11, 0.38, t, -540)
		FX.throw(h, "Bullet", p.bullet, gun, hit.spot.center, FLIGHT, t, function()
			hit.land()
			FX.pop(h, "Spark", p.muzzle, hit.spot.center, 0, { to = 0.72, time = 0.2, rotation = 180 })
			if i == shots and slams == 0 then
				scene.impact(hit.spot.center)
			end
		end)
	end
	FX.pop(h, "Smoke", p.smoke, gun, FIRST_SHOT + SHOT_GAP * shots, { from = 0.5, to = 1.1, time = 0.5 })

	local rush = FIRST_SHOT + SHOT_GAP * shots + 0.16
	local over = rush + 0.1
	if slams > 0 then
		local left = {}
		for i = shots + 1, #scene.hits do
			table.insert(left, scene.hits[i].spot)
		end
		local middle = FX.middle(left)
		local under = UDim2.fromScale(middle.X.Scale - scene.hero.width * 0.35, left[1].feet.Y.Scale)
		FX.after(h, rush, function()
			FX.showPose(body, scene.poses.ultimate)
			FX.hop(body, under, 0.3, 0.17)
		end)
		for i = 1, 3 do
			local at = FX.lerp(stand, under, i / 4) - UDim2.fromScale(0, scene.hero.height * 0.55)
			FX.pop(h, "Trail", p.dash, at, rush + 0.07 * i, { to = 0.9, time = 0.22 })
		end
		FX.pop(h, "Swing", p.swing, middle, rush + 0.2, { to = 1.15, time = 0.2, zIndex = 5 })
		FX.pop(h, "Swing", p.back, middle, rush + 0.27, { to = 1.2, time = 0.2, zIndex = 5, rotation = 24 })
		local slam = rush + 0.36
		FX.pop(h, "Slam", p.slam, middle, slam, { from = 0.35, to = 1.15, time = 0.62, zIndex = 6 })
		FX.after(h, slam, function()
			scene.impact(middle)
		end)
		for i = shots + 1, #scene.hits do
			local hit = scene.hits[i]
			local t = slam + 0.045 * (i - shots - 1)
			FX.after(h, t, hit.land)
			FX.pop(h, "Shock", p.flash, hit.spot.center, t, { to = 0.95, time = 0.36, zIndex = 5 })
			FX.pop(h, "Arc", p.zap, hit.spot.center, t + 0.16, { to = 1.05, time = 0.32, rotation = 40 * i })
		end
		over = slam + 0.42
	end
	FX.after(h, over, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.3, 0.12)
	end)
	FX.after(h, over + 0.3, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return BulletsAndBatons
