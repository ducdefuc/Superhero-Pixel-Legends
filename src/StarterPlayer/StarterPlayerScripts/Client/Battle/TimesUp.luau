--!strict
-- Zero-Hour Centurion's Time's Up: a clock as big as the sky opens over the line, and a beam of light is its hand.
-- It goes round three times, faster each time. Tick. Tock. Then everything's still, and the dial breaks.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local BattleLayout = require(script.Parent.BattleLayout)

local TimesUp = {}

local OPEN = 0.32
local ROUNDS = { 0.5, 0.36, 0.25 }
local WORDS = { "TICK.", "TOCK." }
local STILL = 0.32
-- Where its middle is, how long its hand is (canvas heights) and how big the dial is.
local HIGH, HAND, DIAL = 0.33, 0.52, 1.75
local LIGHT = Color3.fromRGB(255, 226, 120)

function TimesUp.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "TimesUp", 3)
	local g = FX.holder(scene.groundLayer, "TimesUpSky", 3)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local pivot = UDim2.fromScale((left + right) / 2, HIGH)
	local rounds = FX.rounds(scene)
	local laps = math.clamp(#rounds, 1, #ROUNDS)
	local stop = OPEN
	for i = 1, laps do
		stop += ROUNDS[i]
	end
	scene.holdPose(stop + STILL + 0.2)
	Art.wash(g, Color3.fromRGB(34, 12, 4), 0.6, stop + STILL + 0.15)

	-- The dial, with a wheel turning on it.
	local parts: { ImageLabel } = {}
	for i, piece in { p.dial, p.gear } do
		local art = FX.image("Dial", piece, 2 + i, g)
		art.Position = pivot
		art.Rotation = -120
		FX.grow(art, 0.05, if i == 1 then DIAL else DIAL * 0.72, OPEN - 0.04, Enum.EasingStyle.Back)
		FX.tween(art, OPEN, { Rotation = 0 })
		FX.tweenLater(OPEN + 0.01, art, stop - OPEN, { Rotation = if i == 1 then 40 else -300 }, Enum.EasingStyle.Quad)
		table.insert(parts, art)
	end
	FX.pop(g, "Halo", p.halo, UDim2.fromScale(pivot.X.Scale, floor), OPEN * 0.5, { from = 0.3, to = 1.6, time = 0.7 })

	-- The hand: it hangs on a frame that turns round the dial's middle.
	local hand = p.hand
	local arm: Frame? = nil
	if hand then
		local frame = Instance.new("Frame")
		frame.Name = "Hand"
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = pivot
		frame.Size = UDim2.fromScale(2 * HAND / BattleLayout.ASPECT, 2 * HAND)
		frame.ZIndex = 6
		frame.Parent = h
		local art = FX.image("Beam", hand, 6, frame)
		art.AnchorPoint = Vector2.new(0.5, 1)
		art.Position = UDim2.fromScale(0.5, 0.54)
		art.Size = UDim2.fromScale(0.13, 0.04)
		FX.tweenLater(OPEN * 0.6, art, OPEN * 0.4, { Size = UDim2.fromScale(0.13, 0.54) })
		arm = frame
	end
	FX.pop(h, "Hub", p.disc, pivot, OPEN * 0.6, { from = 0.2, to = 0.4, time = stop - OPEN * 0.6 + 0.2, zIndex = 7 })

	local t = OPEN
	for lap = 1, laps do
		local seconds = ROUNDS[lap]
		FX.after(h, t, function()
			local beam = arm
			if beam then
				FX.travel(h, seconds, function(s)
					if beam.Parent then
						beam.Rotation = 360 * s
					end
				end)
			end
		end)
		if WORDS[lap] and lap < laps then
			local at = pivot - UDim2.fromScale(0, 0.21)
			FX.say(h, WORDS[lap], at, 0.09, LIGHT, t + seconds * 0.35, seconds * 0.8)
		end
		for _, hit in rounds[lap] do
			local spot = hit.spot
			-- Where the hand points when it points at this one (from twelve o'clock, the way clocks go).
			local dx = (spot.center.X.Scale - pivot.X.Scale) * BattleLayout.ASPECT
			local dy = spot.center.Y.Scale - pivot.Y.Scale
			local share = (math.deg(math.atan2(dx, -dy)) % 360) / 360
			local at = t + seconds * share
			FX.after(h, at, function()
				hit.land()
				FX.carry(h, spot, seconds * 0.5, function(s)
					local out = math.sin(s * math.pi)
					return UDim2.fromScale(-0.012 * lap * out, -0.012 * lap * out), -7 * lap * out
				end)
			end)
			FX.pop(h, "Hit", if lap == laps then p.star else p.spin, spot.center, at, {
				from = 0.3,
				to = 0.6 + 0.2 * lap,
				time = 0.3,
				zIndex = 8,
				rotation = 90 * lap,
			})
			FX.pop(g, "Burn", p.wave, spot.feet, at, { from = 0.3, to = 0.45, time = 0.4 })
		end
		t += seconds
	end

	-- Everything's still.
	FX.after(h, stop, function()
		scene.impact(FX.middle(scene.targets))
		if arm then
			arm.Rotation = 0
		end
	end)
	FX.pop(h, "Now", p.clock, pivot, stop, { from = 1.3, to = 1, time = STILL + 0.1, zIndex = 5 })
	-- And it breaks.
	FX.after(h, stop + STILL, function()
		for i, art in parts do
			FX.tween(art, 0.16, { ImageTransparency = 1, Rotation = art.Rotation + (if i == 1 then 14 else -20) })
		end
		if arm then
			arm:Destroy()
		end
	end)
	FX.pop(h, "Break", p.star, pivot, stop + STILL, { from = 0.4, to = 1.9, time = 0.45, zIndex = 8 })
	for i = 1, 7 do
		local turn = math.rad(360 / 7 * i)
		local from = pivot + UDim2.fromScale(math.cos(turn) * 0.1, math.sin(turn) * 0.17)
		local to = UDim2.fromScale(from.X.Scale + math.cos(turn) * 0.12, floor + 0.03)
		FX.arc(h, "Shard", p.shards, from, to, 0.08, 0.6, stop + STILL, 220 * math.cos(turn))
	end
end

return TimesUp
