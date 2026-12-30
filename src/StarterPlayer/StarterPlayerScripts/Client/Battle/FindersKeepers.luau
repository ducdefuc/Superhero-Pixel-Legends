--!strict
-- Mole Guy & Gaginto's Finders Keepers: Gaginto goes up on his hind legs, and the ground does the same: emeralds,
-- bigger and bigger down the line. A gem flies back from each of them to the heroes and breaks into a green shield.

local FX = require(script.Parent.FighterScene)

local FindersKeepers = {}

local REAR, STOMP = 0.3, 0.1
local EACH = 0.075
local FLY = 0.32
local FEET = Vector2.new(0.5, 1)

function FindersKeepers.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FindersKeepers", 3)
	local g = FX.holder(scene.groundLayer, "FindersKeepersFloor", 3)
	local home = scene.home()
	local tall = scene.hero.height
	local flyer = FX.flyer(h, scene.poses.idle, home)
	scene.setHidden(true, flyer)
	local left, right, floor = FX.span(scene.targets, scene.hero)

	-- Up. And down, with all forty tons.
	FX.tween(flyer.picture, REAR, { Rotation = -24 }, Enum.EasingStyle.Back)
	FX.tween(flyer.frame, REAR, { Position = home - UDim2.fromScale(0.012, 0.035) })
	FX.after(h, REAR, function()
		FX.showPose(flyer, scene.poses.attack)
		FX.tween(flyer.picture, STOMP, { Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.tween(flyer.frame, STOMP, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	local start = REAR + STOMP
	local paw = home + UDim2.fromScale(scene.hero.width * 0.4, 0.012)
	FX.pop(h, "Staff", p.glow, home - UDim2.fromScale(0, tall * 1.05), 0.08, { from = 0.2, to = 0.8, time = 0.35 })
	FX.pop(g, "Ring", p.ring, paw, start, { from = 0.3, to = 1.5, time = 0.5 })
	FX.pop(h, "Dust", p.dust, paw, start, { from = 0.4, to = 0.8, time = 0.4, zIndex = 6, anchor = FEET })
	FX.after(h, start + 0.45, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	for i = 1, 3 do
		local at = FX.lerp(paw, UDim2.fromScale(left, floor), i / 4)
		FX.pop(g, "Crack", p.crack, at, start + 0.025 * i, { from = 0.2, to = 0.5, time = 0.8 })
	end

	-- What was down there comes up.
	local line = start + 0.1
	local kinds = { p.gem, p.cluster, p.wide, p.tall }
	local count = #scene.hits
	for i, hit in scene.hits do
		local spot = hit.spot
		local t = line + EACH * (i - 1)
		local big = 0.7 + 0.5 * i / count
		FX.rise(h, "Emeralds", kinds[math.clamp(4 - count + i, 1, 4)], spot.feet + UDim2.fromScale(0, 0.02), t - 0.03, {
			rise = 0.1,
			hold = 0.62,
			sink = 0.25,
		}, 7, big)
		FX.pop(h, "Burst", p.burst, spot.feet, t, { from = 0.3, to = big, time = 0.35, zIndex = 6, anchor = FEET })
		FX.pop(h, "Star", p.star, spot.center, t, { from = 0.3, to = 0.7 + 0.4 * big, time = 0.3, zIndex = 8 })
		FX.after(h, t, function()
			hit.land()
			if i == count then
				scene.impact(spot.center)
			end
			FX.carry(h, spot, 0.55, function(s)
				return UDim2.fromScale(0, -0.13 * big * math.sin(s * math.pi)), 22 * math.sin(s * math.pi)
			end)
		end)
		local to = spot.feet + UDim2.fromScale(0.06 * (if i % 2 == 0 then 1 else -1), 0.01)
		FX.arc(h, "Rock", p.rocks, spot.feet, to, 0.2, 0.6, t, 200)
	end
	if count > 2 and p.tall then
		-- One of them is much too big to take home.
		local x = math.min(right + 0.05, 0.97)
		FX.rise(h, "Biggest", p.tall, UDim2.fromScale(x, floor), line + EACH * count, {
			rise = 0.12,
			hold = 0.5,
			sink = 0.25,
		}, 3, 1.75)
	end

	-- Keepers.
	local team = FX.living(scene)
	local keep = line + EACH * count + 0.2
	for i, spot in team do
		for k = 1, count do
			-- (Every hero gets one from everybody they hit, but three are enough to see.)
			if k > 3 then
				break
			end
			local from = scene.hits[(i + k) % count + 1].spot
			local t = keep + 0.03 * (i - 1) + 0.05 * (k - 1)
			local over = from.center - UDim2.fromScale(0, 0.06)
			FX.throw(h, "Jewel", p.jewel, over, spot.center, FLY, t, function() end, -300)
		end
		local shut = keep + FLY + 0.03 * (i - 1) + 0.08
		local on = FX.riding(scene.effectLayer, spot, "FindersShield", 3)
		FX.pop(on, "Shield", p.glow, spot.center, shut, { from = 0.3, to = 1.15, time = 0.55, zIndex = 7 })
		FX.pop(g, "Round", p.wave, spot.feet, shut, { from = 0.3, to = 0.55, time = 0.5 })
	end
	FX.after(h, keep + FLY + 0.08, scene.heal)
end

return FindersKeepers
