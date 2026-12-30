--!strict
-- Tyran's Undermined: he points down. The ground hums, and a row of rocks runs towards the enemies. Then the golden
-- drills come up under every one of them, and they drop into the hole that's left.

local FX = require(script.Parent.FighterScene)

local Undermined = {}

local POINT, RUN = 0.14, 0.32
local EACH = 0.05
local FEET = Vector2.new(0.5, 1)

function Undermined.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Undermined", 2.6)
	local g = FX.holder(scene.groundLayer, "UnderminedFloor", 2.6)
	local home = scene.home()
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local first = UDim2.fromScale(left - 0.05, floor)
	scene.holdPose(POINT + RUN + 0.75)
	FX.pop(h, "There", p.chips, scene.onHero(Vector2.new(0.45, 0.35)), 0.02, { from = 0.3, to = 1, time = 0.3 })
	FX.pop(g, "Hum", p.rocks, home + UDim2.fromScale(0.04, 0.01), POINT * 0.5, {
		from = 0.3,
		to = 0.6,
		time = 0.3,
		anchor = FEET,
	})

	-- The rocks run: each one a little bigger.
	local steps = 7
	for i = 1, steps do
		local at = FX.lerp(home + UDim2.fromScale(0.045, 0.01), first, i / steps)
		FX.rise(h, "Bump", if i % 2 == 0 then p.rocks else p.boom, at, POINT + RUN * (i - 1) / steps, {
			rise = 0.06,
			hold = 0.03,
			sink = 0.14,
		}, 4, 0.32 + 0.035 * i)
	end
	-- They feel it coming.
	local up = POINT + RUN + 0.06
	for i, hit in scene.hits do
		local spot = hit.spot
		local t = up + EACH * (i - 1)
		local feet = spot.feet + UDim2.fromScale(0, 0.015)
		FX.after(h, POINT + 0.12, function()
			FX.carry(h, spot, t - POINT - 0.13, function(s)
				return UDim2.fromScale(0.003 * math.sin(s * 70), 0), 0
			end)
		end)
		FX.rise(h, "Drill", if i % 3 == 0 then p.breach or p.drill else p.drill, feet, t - 0.03, {
			rise = 0.1,
			hold = 0.26,
			sink = 0.22,
		}, 7, if i % 3 == 0 then 0.85 else 1.05)
		FX.pop(h, "Burst", p.boom, feet, t, { from = 0.3, to = 1.1, time = 0.45, zIndex = 8, anchor = FEET })
		FX.after(h, t, function()
			hit.land()
			if i == #scene.hits then
				scene.impact(FX.middle(scene.targets))
			end
			-- Up, and down into the hole.
			FX.carry(h, spot, 0.85, function(s)
				if s < 0.4 then
					local lift = math.sin(s / 0.4 * math.pi)
					return UDim2.fromScale(0, -0.11 * lift), 16 * lift
				end
				local hole = math.min((s - 0.4) / 0.08, 1) * math.min((1 - s) / 0.15, 1)
				return UDim2.fromScale(0, 0.032 * hole), 7 * hole * math.sin(s * 40)
			end)
		end)
		FX.pop(g, "Hole", p.mound, feet, t + 0.3, { from = 0.5, to = 0.6, time = 0.8, anchor = FEET })
		for k = -1, 1, 2 do
			local to = feet + UDim2.fromScale(0.055 * k, 0)
			FX.arc(h, "Rock", p.rocks, feet - UDim2.fromScale(0, 0.06), to, 0.15, 0.5, t, 170 * k)
		end
	end
	-- And the big one, sideways through all of it.
	local over = up + EACH * #scene.hits + 0.04
	FX.throw(
		h,
		"Squad",
		p.big,
		UDim2.fromScale(left - 0.12, floor + 0.01),
		UDim2.fromScale(right + 0.2, floor + 0.01),
		0.26,
		over,
		function() end
	)
end

return Undermined
