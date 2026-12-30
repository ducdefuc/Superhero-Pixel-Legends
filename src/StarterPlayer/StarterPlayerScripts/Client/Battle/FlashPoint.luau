--!strict
-- Aldich Kian's Flash Point: the cracks in his skin light up from his chest to his throat, and he
-- breathes it all out: three waves of fire, each wider than the last, over a floor that catches.

local FX = require(script.Parent.FighterScene)

local FlashPoint = {}

local FEET = Vector2.new(0.5, 1)
local DARK = Color3.fromRGB(38, 8, 2)
-- The cracks, from his chest up, and his mouth, in his ultimate pose.
local CRACKS = { Vector2.new(0.04, 0.5), Vector2.new(0.05, 0.6), Vector2.new(0.07, 0.7) }
local MOUTH = Vector2.new(0.2, 0.8)
local BREATH, GAP, FLIGHT = 0.46, 0.15, 0.36
-- The waves' sizes as they leave him and at the far end.
local WAVES = { Vector2.new(0.7, 1.7), Vector2.new(0.5, 1.75), Vector2.new(0.45, 1.8) }

-- What the last wave leaves behind on its way from `mouth` to `goal`: a pillar for everyone it reaches,
-- and a floor that burns on for a while.
local function catchFire(scene: FX.Scene, h: Frame, g: Frame, mouth: UDim2, goal: UDim2)
	local p = scene.pieces
	local left, right, floor = FX.span(scene.targets, scene.hero)
	-- When the last wave is over `x`.
	local function reached(x: number): number
		local whole = math.max(goal.X.Scale - mouth.X.Scale, 0.01)
		return FLIGHT * math.clamp((x - mouth.X.Scale) / whole, 0, 1)
	end
	for i, spot in scene.targets do
		local t = math.max(0, reached(spot.center.X.Scale) - 0.02)
		FX.pop(h, "Pillar", p.pillar, spot.feet + UDim2.fromScale(0, 0.02), t, {
			anchor = FEET,
			from = 0.3,
			to = if spot.boss then 1.3 else 0.95,
			time = 0.6,
			zIndex = 8,
		})
		FX.pop(
			h,
			"Bits",
			p.bits,
			spot.center,
			t + 0.08,
			{ from = 0.5, to = 1.5, time = 0.5, zIndex = 9, rotation = 50 * i }
		)
	end
	-- The floor catches behind it and burns on for a while: a row behind them and a row in front.
	local count = math.max(2, math.ceil((right - left + 0.12) / 0.1))
	for i = 0, count do
		local x = left - 0.05 + (right - left + 0.1) * i / count
		local front = i % 2 == 1
		FX.rise(
			if front then h else g,
			"Floor",
			if front then p.floor2 else p.floor,
			UDim2.fromScale(x, floor + (if front then 0.035 else -0.02)),
			math.max(0, reached(x) - 0.12),
			{ rise = 0.14, hold = 0.65, sink = 0.35 },
			10,
			1.1
		)
	end
end

function FlashPoint.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FlashPoint", 2.8)
	local g = FX.holder(scene.groundLayer, "FlashPointFloor", 2.8)
	scene.holdPose(BREATH + 3 * GAP + 0.6)
	local shade = FX.shade(g, DARK)
	FX.tween(shade, 0.4, { BackgroundTransparency = 0.45 })
	FX.tweenLater(1.5, shade, 0.5, { BackgroundTransparency = 1 })

	-- (Always from where he is by then: the cast can catch him on his way back from a punch.)
	for i, at in CRACKS do
		FX.after(h, 0.02 + 0.11 * (i - 1), function()
			FX.pop(h, "Crack", p.spark, scene.onHero(at), 0, {
				from = 0.3,
				to = 0.7 + 0.25 * i,
				time = 0.34,
				zIndex = 5,
				rotation = 30 * i,
			})
		end)
	end
	FX.after(h, 0.34, function()
		local mouth = scene.onHero(MOUTH)
		FX.pop(h, "Lick", p.lick, mouth, 0, { from = 0.4, to = 1, time = 0.2, zIndex = 5, rotation = -30 })
		FX.pop(h, "Flash", p.star, mouth, 0.07, { from = 0.2, to = 0.85, time = 0.3, zIndex = 6 })
	end)

	local left, right, floor = FX.span(scene.targets, scene.hero)
	local goal = UDim2.fromScale(math.min(right + 0.1, 1.05), floor - 0.11)
	local pieces = { p.arc1, p.arc2, p.arc3 }
	local hit = false
	for i, sizes in WAVES do
		local piece = pieces[i] or p.comet
		FX.after(h, BREATH + GAP * (i - 1), function()
			local mouth = scene.onHero(MOUTH)
			local art = if piece then FX.image("Wave", piece, 4 + i, h) else nil
			local scale = Instance.new("UIScale")
			if art then
				scale.Parent = art
				art.Rotation = FX.angle(h, mouth, goal)
			end
			FX.travel(h, FLIGHT, function(t)
				local at = FX.lerp(mouth, goal, t)
				if art and art.Parent then
					art.Position = at
					scale.Scale = sizes.X + (sizes.Y - sizes.X) * t
					art.ImageTransparency = math.max(0, (t - 0.72) / 0.28)
					if t >= 1 then
						art:Destroy()
					end
				end
				if i < #WAVES then
					return
				end
				-- The widest one burns whoever it reaches.
				for _, wounded in scene.hits do
					if t < 1 and at.X.Scale + 0.03 < wounded.spot.center.X.Scale then
						continue
					end
					wounded.land()
				end
				if not hit and (t >= 1 or at.X.Scale >= (left + right) / 2) then
					hit = true
					scene.impact(UDim2.fromScale((left + right) / 2, floor - 0.1))
				end
			end)
			if i == #WAVES then
				catchFire(scene, h, g, mouth, goal)
			end
		end)
	end
end

return FlashPoint
