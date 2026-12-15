--!strict
local FX = require(script.Parent.FighterScene)
local m = {}
-- The shadow belongs to the enemy formation and leaves the rest of the stage lit.
local function dim(h: Frame, spots: { FX.Spot })
	local left, right = math.huge, -math.huge
	local top, bottom = math.huge, -math.huge
	for _, spot in spots do
		left = math.min(left, spot.center.X.Scale - spot.width * 0.64)
		right = math.max(right, spot.center.X.Scale + spot.width * 0.64)
		top = math.min(top, spot.center.Y.Scale - spot.height * 0.84)
		bottom = math.max(bottom, spot.feet.Y.Scale + spot.height * 0.16)
	end
	local shade = FX.shade(h, Color3.fromRGB(13, 1, 13))
	shade.Position = UDim2.fromScale(left - 0.045, top)
	shade.Size = UDim2.fromScale(right - left + 0.09, bottom - top)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.48, 0)
	round.Parent = shade
	local mask = Instance.new("UIGradient")
	mask.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.23, 0),
		NumberSequenceKeypoint.new(0.77, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	mask.Parent = shade
	FX.tween(shade, 0.36, { BackgroundTransparency = 0.17 })
	FX.tweenLater(1.23, shade, 0.34, { BackgroundTransparency = 1 })
end
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "LightsOut", 2.18)
	local line = scene.screenEnemies
	if not line or #line == 0 then
		line = scene.targets
	end
	dim(h, line)
	scene.holdPose(1.42)
	local from = scene.heroFront
	for i, spot in line do
		FX.pop(
			h,
			"Radar",
			p.radar,
			spot.center,
			0.05 + 0.029 * i,
			{ from = 0.12, to = 1.26, time = 0.65, rotation = 45 * i }
		)
	end
	local last = scene.hits[#scene.hits]
	for i, hit in scene.hits do
		local t = 0.32 + 0.163 * (i - 1)
		local pos = hit.spot.center
		local goal = pos + UDim2.fromScale(0, if i % 2 == 1 then -0.024 else 0.024)
		FX.throw(
			h,
			"Chain",
			if i % 2 == 1 then p.chain else p.sweep,
			from,
			goal,
			0.154,
			t,
			hit.land,
			if i % 2 == 1 then 260 else -260
		)
		FX.pop(h, "Arc", p.trail, pos, t + 0.1, { time = 0.2, to = 0.93, rotation = if i % 2 == 1 then 20 else 160 })
		FX.pop(h, "Contact", p.strike, pos, t + 0.154, { time = 0.24, to = if hit == last then 1.27 else 0.65 })
		from = goal
	end
	FX.pop(h, "Cross", p.cross, from, 1.23, { time = 0.41, to = 1.38 })
	FX.after(h, 1.3, function()
		scene.impact(last.spot.center)
		scene.heal()
	end)
end
return m
