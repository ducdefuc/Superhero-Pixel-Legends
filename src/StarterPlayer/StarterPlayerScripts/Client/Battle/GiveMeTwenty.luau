--!strict
-- Red Angry Hero's Drop and Give Me Twenty: he lands in the middle of them and gives them twenty. Fists everywhere,
-- and a number counts over his head. The last one is the big one.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local GiveMeTwenty = {}

local JUMP = 0.3
local SLOWEST, QUICKER = 0.088, 0.0016
-- He pulls back for the last one.
local WIND = 0.2
local FEET = Vector2.new(0.5, 1)
local ORANGE, WHITE = Color3.fromRGB(255, 168, 60), Color3.fromRGB(255, 244, 214)

function GiveMeTwenty.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "GiveMeTwenty", 3)
	local g = FX.holder(scene.groundLayer, "GiveMeTwentyFloor", 3)
	local home = scene.home()
	local tall = scene.hero.height
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local count = #scene.hits
	local first = scene.hits[1].spot

	-- Beside an enemy, a little lower than it, so he's in front.
	local function beside(spot: FX.Spot, side: number): UDim2
		return UDim2.fromScale(spot.feet.X.Scale + side * (spot.width * 0.5 + 0.018), spot.feet.Y.Scale + 0.012)
	end
	FX.hop(flyer, beside(first, -1), JUMP, 0.3)
	FX.pop(g, "Off", p.lava, home, 0.02, { from = 0.3, to = 0.6, time = 0.4 })
	FX.pop(g, "Down", p.ring, first.feet, JUMP, { from = 0.3, to = 1.2, time = 0.45 })
	FX.pop(h, "Rocks", p.rocks, first.feet, JUMP, { from = 0.4, to = 0.9, time = 0.35, zIndex = 3, anchor = FEET })
	Art.wash(g, Color3.fromRGB(44, 16, 4), 0.4, JUMP + SLOWEST * count + WIND + 0.3)

	local stars = { p.star, p.pow, p.nova }
	local t = JUMP + 0.05
	for i, hit in scene.hits do
		local spot = hit.spot
		local side = if i % 2 == 0 then 1 else -1
		local gap = SLOWEST - QUICKER * i
		local final = i == count
		if final then
			t += WIND
			-- Up, with both of them.
			local over = beside(spot, -1) - UDim2.fromScale(0, 0.2)
			FX.after(h, t - WIND, function()
				FX.showPose(flyer, scene.poses.ultimate)
				FX.tween(flyer.frame, WIND * 0.6, { Position = over })
				FX.tweenLater(WIND * 0.62, flyer.frame, WIND * 0.38, {
					Position = beside(spot, -1),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		else
			FX.after(h, t - gap * 0.7, function()
				local pose = if i % 3 == 0 then scene.poses.ultimate else scene.poses.attack
				FX.showPose(flyer, FX.facing(pose, 1, -side))
				FX.tween(flyer.frame, gap * 0.7, { Position = beside(spot, side) }, Enum.EasingStyle.Linear)
			end)
		end
		local mark = spot.center + UDim2.fromScale(0.012 * side, 0.03 * math.sin(i * 2.4))
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, spot, if final then 0.55 else 0.085, function(s)
				local out = math.sin(s * math.pi)
				if final then
					return UDim2.fromScale(0, -0.15 * out), 30 * out
				end
				return UDim2.fromScale(-0.01 * side * out, 0), -9 * side * out
			end)
		end)
		local where = beside(spot, if final then -1 else side) - UDim2.fromScale(0, tall * 1.16 + 0.05)
		FX.say(
			h,
			if final then `{i}!` else tostring(i),
			where,
			if final then 0.18 else 0.09 + 0.003 * i,
			if final then WHITE else ORANGE,
			t,
			if final then 0.7 else gap + 0.05
		)
		if final then
			FX.after(h, t, function()
				scene.impact(spot.center)
			end)
			local under = spot.feet + UDim2.fromScale(0, 0.02)
			FX.pop(
				h,
				"Eruption",
				p.eruption,
				under,
				t,
				{ from = 0.25, to = 1.6, time = 0.8, zIndex = 3, anchor = FEET }
			)
			FX.pop(
				h,
				"Wings",
				p.wings,
				under,
				t + 0.02,
				{ from = 0.3, to = 1.5, time = 0.5, zIndex = 2, anchor = FEET }
			)
			FX.pop(h, "Boom", p.boom, spot.center, t, { from = 0.4, to = 1.5, time = 0.4, zIndex = 9 })
			FX.pop(g, "Ring", p.ring, spot.feet, t, { from = 0.4, to = 2, time = 0.6 })
			FX.pop(g, "Lava", p.lava, spot.feet, t, { from = 0.4, to = 1.6, time = 1.1 })
			for k = -2, 2 do
				if k ~= 0 then
					local to = spot.feet + UDim2.fromScale(0.09 * k, 0.02)
					FX.arc(h, "Rock", p.rocks, spot.center, to, 0.26, 0.65, t, 180 * k)
				end
			end
		else
			FX.pop(h, "Pow", stars[(i - 1) % #stars + 1], mark, t, {
				from = 0.3,
				to = 0.55 + 0.016 * i,
				time = 0.2,
				zIndex = 7,
				rotation = 33 * i,
			})
			if i % 2 == 1 then
				local streak = mark + UDim2.fromScale(0.03 * side, 0)
				FX.pop(h, "Streak", if side < 0 then p.dash else p.streak, streak, t - 0.02, {
					from = 0.4,
					to = 0.75,
					time = 0.16,
					zIndex = 6,
				})
			end
		end
		t += gap
	end
	-- Dismissed.
	local over = t + 0.42
	FX.after(h, over, function()
		FX.showPose(flyer, FX.facing(scene.poses.idle, 1, -1))
		FX.hop(flyer, scene.home(), 0.28, 0.2)
	end)
	FX.after(h, over + 0.28, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return GiveMeTwenty
