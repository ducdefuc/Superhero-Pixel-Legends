--!strict
-- B-Bomb's Pick Up the Spare: he folds up into a ball, takes a run-up and bowls through the line like ten pins.
-- They really fly. A pause. Then he comes back for the ones that are left.

local FX = require(script.Parent.FighterScene)

local PickUpTheSpare = {}

local CURL, RUN_UP = 0.14, 0.34
local ROLL, PAUSE, RETURN = 0.32, 0.34, 0.3
local FEET = Vector2.new(0.5, 1)

function PickUpTheSpare.play(scene: FX.Scene)
	local p = scene.pieces
	local ball = p.ball
	if ball == nil then
		FX.landAll(scene)
		return
	end
	local h = FX.holder(scene.effectLayer, "PickUpTheSpare", 3)
	local g = FX.holder(scene.groundLayer, "PickUpTheSpareLane", 3)
	local home = scene.home()
	local _, right, floor = FX.span(scene.targets, scene.hero)
	local out = UDim2.fromScale(math.min(right + 0.13, 1.02), floor)
	local start = home - UDim2.fromScale(0.055, 0)
	local rounds = FX.rounds(scene)

	-- Himself, rolled up.
	local flyer = FX.flyer(h, scene.poses.idle, home)
	scene.setHidden(true, flyer)
	local size = 0.92
	local turn = 0
	local function roll(to: UDim2, seconds: number, turns: number, style: Enum.EasingStyle)
		FX.tween(flyer.frame, seconds, { Position = to }, style, Enum.EasingDirection.InOut)
		turn += 360 * turns
		FX.tween(flyer.picture, seconds, { Rotation = turn }, style, Enum.EasingDirection.InOut)
	end
	FX.after(h, CURL * 0.6, function()
		FX.showPose(flyer, FX.whole(ball))
		flyer.frame.Size = UDim2.fromScale(ball.size.X.Scale * size, ball.size.Y.Scale * size)
		roll(start, RUN_UP - CURL * 0.6, -0.7, Enum.EasingStyle.Sine)
	end)
	FX.pop(h, "Curl", p.swirl, scene.hero.center, 0.02, { from = 1.4, to = 0.7, time = 0.3, zIndex = 5 })
	FX.pop(g, "Lane", p.ring, start, RUN_UP - 0.08, { from = 0.2, to = 0.9, time = 0.4 })

	-- One way through the line: `at` starts at `t` and takes `seconds`.
	local function bowl(hits: { FX.Hit }, from: UDim2, to: UDim2, t: number, seconds: number, last: boolean)
		local way = if to.X.Scale > from.X.Scale then 1 else -1
		FX.after(h, t, function()
			roll(to, seconds, 2.5 * way, Enum.EasingStyle.Linear)
		end)
		local chest = UDim2.fromScale(0.05 * way, ball.size.Y.Scale * size / 2)
		FX.throw(h, "Wind", p.arcs, from - chest, to - chest, seconds, t, function() end)
		for k = 0, 4 do
			local s = (k + 0.5) / 5
			FX.pop(g, "Sparks", p.ground, FX.lerp(from, to, s) - UDim2.fromScale(0.04 * way, 0), t + seconds * s, {
				from = 0.4,
				to = 0.8,
				time = 0.3,
				anchor = FEET,
			})
		end
		local whole = to.X.Scale - from.X.Scale
		for i, hit in hits do
			local spot = hit.spot
			local s = math.clamp((spot.feet.X.Scale - from.X.Scale) / whole, 0, 1)
			local side = if i % 2 == 0 then -1 else 1
			FX.after(h, t + seconds * s, function()
				hit.land()
				if last and i == math.ceil(#hits / 2) then
					scene.impact(spot.center)
				end
				FX.carry(h, spot, if way > 0 then 0.52 else 0.6, function(u)
					local up = math.sin(u * math.pi)
					return UDim2.fromScale(0.05 * way * up, -(0.14 + 0.03 * i) * up), 360 * u * side
				end)
			end)
			FX.pop(h, "Star", p.star, spot.center, t + seconds * s, {
				from = 0.3,
				to = if last then 1.5 else 1.15,
				time = 0.32,
				zIndex = 8,
				rotation = 30 * i,
			})
			FX.pop(h, "Burst", if last then p.burst else p.spout, spot.feet, t + seconds * s + 0.02, {
				from = 0.3,
				to = if last then 1.05 else 0.7,
				time = 0.45,
				zIndex = 6,
				anchor = FEET,
			})
			FX.pop(g, "Crack", p.crack, spot.feet, t + seconds * s, { from = 0.3, to = 0.6, time = 0.9 })
		end
	end

	bowl(rounds[1], start, out, RUN_UP, ROLL, #rounds == 1)
	-- He turns round out there. The pins come down.
	local stop = RUN_UP + ROLL
	FX.pop(h, "Skid", p.heap, out, stop, { from = 0.4, to = 0.8, time = 0.4, zIndex = 6, anchor = FEET })
	FX.after(h, stop, function()
		roll(out, PAUSE, -2, Enum.EasingStyle.Quad)
	end)
	FX.pop(h, "Swirl", p.swirl, out - UDim2.fromScale(0, ball.size.Y.Scale * size / 2), stop + PAUSE * 0.3, {
		from = 0.5,
		to = 1.25,
		time = PAUSE,
		zIndex = 5,
	})
	local back = stop + PAUSE
	bowl(rounds[2] or {}, out, home, back, RETURN, true)
	FX.after(h, back + RETURN, function()
		FX.pop(h, "Uncurl", p.swirl, home - UDim2.fromScale(0, 0.09), 0, { from = 0.6, to = 1.1, time = 0.3 })
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	FX.pop(g, "Stop", p.ring, home, back + RETURN, { from = 0.3, to = 1, time = 0.4 })
end

return PickUpTheSpare
