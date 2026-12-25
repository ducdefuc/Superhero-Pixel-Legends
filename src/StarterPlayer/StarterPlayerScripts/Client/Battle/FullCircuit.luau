--!strict
-- Arc Lasher's Full Circuit: he drops into the middle of the line and whirls both whips round
-- himself, wider and faster with every turn. Then both come down, and the current runs along the
-- ground to everyone.

local FX = require(script.Parent.FighterScene)

local FullCircuit = {}

local FEET = Vector2.new(0.5, 1)
local WHIRLS = 4
local LEAP = 0.06
local FIRST = 0.42
-- The seconds between the whirls: each comes a little sooner.
local GAPS = { 0.27, 0.23, 0.19 }
local SIZES = { 0.62, 0.85, 1.1, 1.4 }

function FullCircuit.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FullCircuit", 2.95)
	local g = FX.holder(scene.groundLayer, "FullCircuitGround", 2.95)
	local home = scene.home()
	local height = scene.hero.height
	local spot = FX.middleFeet(scene)
	local heart = spot - UDim2.fromScale(0, height * 0.5)
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)
	FX.after(h, LEAP, function()
		FX.hop(body, spot, 0.26, 0.16)
	end)
	FX.pop(h, "Off", p.star, scene.hero.center, 0.02, { from = 0.2, to = 0.7, time = 0.22 })

	local times = { FIRST }
	for i, gap in GAPS do
		times[i + 1] = times[i] + gap
	end
	local rise = times[WHIRLS] + 0.26
	FX.after(h, 0.32, function()
		FX.showPose(body, scene.poses.ultimate)
		FX.pop(g, "Down", p.floor, spot, 0, { from = 0.3, to = 0.8, time = 0.3 })
		local piece = p.spiral
		if piece == nil then
			return
		end
		local wheel = FX.image("Spiral", piece, 5, h)
		wheel.Position = heart
		local scale = FX.grow(wheel, 0.15, SIZES[1], 0.1)
		for i = 2, WHIRLS do
			FX.tweenLater(times[i] - 0.32 - 0.1, scale, 0.14, { Scale = SIZES[i] }, Enum.EasingStyle.Back)
		end
		-- Faster and faster.
		FX.tween(wheel, rise - 0.32, { Rotation = 1700 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(wheel, 0.12, rise - 0.32 - 0.1)
	end)

	-- An enemy's nth hit is the nth whirl's; the one after the last whirl is the ground's.
	local struck: { [number]: number } = {}
	local grounded: { FX.Hit } = {}
	for _, hit in scene.hits do
		local whirl = (struck[hit.target] or 0) + 1
		struck[hit.target] = whirl
		if whirl > WHIRLS then
			table.insert(grounded, hit)
			continue
		end
		local away = math.abs(hit.spot.feet.X.Scale - spot.X.Scale)
		local t = times[whirl] + away * 0.22
		FX.after(h, t, hit.land)
		FX.pop(h, "Lash", if whirl % 2 == 1 then p.flash else p.burst, hit.spot.center, t, {
			from = 0.3,
			to = 0.62 + 0.09 * whirl,
			time = 0.24,
			rotation = 70 * whirl + 40 * hit.target,
			zIndex = 6,
		})
	end

	-- Up, and both whips into the ground.
	local slam = rise + 0.3
	FX.after(h, rise, function()
		FX.hop(body, spot, 0.3, 0.2)
	end)
	FX.pop(
		h,
		"Up",
		p.up,
		heart - UDim2.fromScale(0, 0.2),
		rise + 0.04,
		{ from = 0.5, to = 1.05, time = 0.24, zIndex = 6 }
	)
	FX.pop(h, "Strike", p.strike, spot + UDim2.fromScale(0.02, 0.015), slam - 0.03, {
		anchor = FEET,
		from = 1.4,
		to = 1.25,
		time = 0.5,
		zIndex = 7,
	})
	FX.after(h, slam, function()
		scene.impact(heart)
	end)
	FX.pop(h, "Bloom", p.star, spot - UDim2.fromScale(0, 0.03), slam, { from = 0.3, to = 1.7, time = 0.4, zIndex = 5 })
	-- The current runs both ways along the ground, in jumps.
	local floor = p.floor
	if floor then
		local step = floor.size.X.Scale * 0.42
		for side = -1, 1, 2 do
			for i = 0, 2 do
				local at = spot + UDim2.fromScale(side * step * (i + 0.5), 0.006 * i)
				FX.pop(
					h,
					"Current",
					floor,
					at,
					slam + 0.05 * i,
					{ from = 0.5, to = 0.95 - 0.1 * i, time = 0.5, zIndex = 4 }
				)
			end
		end
	end
	for i, hit in grounded do
		local t = slam + 0.03 + math.abs(hit.spot.feet.X.Scale - spot.X.Scale) * 0.5
		FX.after(h, t, hit.land)
		FX.pop(h, "Shock", p.burst, hit.spot.feet, t, { anchor = FEET, from = 0.3, to = 1.05, time = 0.42, zIndex = 6 })
		FX.pop(h, "Spark", p.spark, hit.spot.center, t + 0.14, { to = 2, time = 0.34, rotation = 45 * i, zIndex = 7 })
	end
	FX.after(h, slam + 0.44, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.3, 0.14)
	end)
	FX.after(h, slam + 0.76, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return FullCircuit
