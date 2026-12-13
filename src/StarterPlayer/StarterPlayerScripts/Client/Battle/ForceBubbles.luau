--!strict
-- Force Fields. Light gathers between her palms and bends into a dome over
-- the living team. A crest sweeps the enemy line as each ally's shell closes.
-- BattleView keeps the shells on moving fighters and pops them when spent.
local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)

type Scene = FX.Scene
type Spot = FX.Spot

local ForceBubbles = { noHits = true }
local RISE = 0.39
local RELEASE = 1.03
local SWEEP = 0.54
local SETTLE = 2.08
local DURATION = 2.83

-- The rim sits just beyond the outermost feet. Even the solo field
-- covers the hero side, with the brightest lines above the HP bars.
local function fieldSize(team: { Spot }, height: number): (UDim2, UDim2)
	local left, right, bottom, top = 0.07, 0.6, 0, 1
	for _, spot in team do
		local margin = spot.height / BattleLayout.ASPECT
		left = math.min(left, spot.feet.X.Scale - margin)
		right = math.max(right, spot.feet.X.Scale + margin)
		top = math.min(top, spot.feet.Y.Scale - spot.height * 1.35)
		bottom = math.max(bottom, spot.feet.Y.Scale)
	end
	local width = right - left
	local tall = math.max(bottom - top, height * 2.35)
	return UDim2.fromScale((left + right) * 0.5, bottom + 0.01), UDim2.fromScale(width, tall)
end

local function raiseField(scene: Scene, front: Frame, ground: Frame, base: UDim2, size: UDim2)
	local pieces = scene.pieces
	local floor = FX.image("FieldFoot", pieces.lensFloor, 1, ground)
	floor.Position = base
	floor.Size = UDim2.fromScale(size.X.Scale, scene.hero.height * 0.55)
	FX.grow(floor, 0.04, 1, 0.46, Enum.EasingStyle.Back)
	FX.fade(floor, 0.36, SETTLE - RISE)
	local dome = FX.image("TeamField", pieces.dome, 1, front)
	dome.AnchorPoint = Vector2.new(0.5, 1)
	dome.Position = base
	dome.Size = UDim2.fromScale(size.X.Scale * 0.52, 0)
	dome.ImageTransparency = 0.19
	local glass = Instance.new("UIGradient")
	glass.Rotation = 90
	glass.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.29, 0.11),
		NumberSequenceKeypoint.new(0.44, 0.67),
		NumberSequenceKeypoint.new(0.83, 0.63),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	glass.Parent = dome
	FX.tween(dome, RELEASE - RISE, { Size = size }, Enum.EasingStyle.Back)
	FX.fade(dome, 0.46, SETTLE - RISE)
	FX.after(front, RELEASE - RISE, function()
		local glint = FX.image("Shimmer", pieces.shimmer, 2, front)
		glint.AnchorPoint = dome.AnchorPoint
		glint.Position = base
		glint.Size = size
		local band = Instance.new("UIGradient")
		band.Rotation = 16
		band.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.39, 1),
			NumberSequenceKeypoint.new(0.5, 0.12),
			NumberSequenceKeypoint.new(0.61, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		band.Offset = Vector2.new(-0.85, 0)
		band.Parent = glint
		FX.tween(band, 1.08, { Offset = Vector2.new(0.85, 0) }, Enum.EasingStyle.Linear)
		FX.fade(glint, 0.22, 0.85)
	end)
end

local function refraction(scene: Scene, front: Frame, ground: Frame, base: UDim2)
	local pieces = scene.pieces
	local height = scene.hero.height
	local start = math.clamp(scene.enemyFront - 0.08, 0.4, 0.65)
	-- Three expanding rings and a pair of cyan wave fronts bend away
	-- from the field. The flare travels all the way off the right edge.
	for i = 0, 2 do
		FX.after(ground, i * 0.14, function()
			local ripple = FX.image("Ripple", pieces.shellFloor, 2, ground)
			ripple.Position = base - UDim2.fromScale(0, height * 0.88)
			ripple.Size = UDim2.fromScale(0.25, 0.36)
			ripple.ImageTransparency = 0.38
			FX.tween(ripple, 0.78, { Size = UDim2.fromScale(1.7, 1.95), ImageTransparency = 1 }, Enum.EasingStyle.Sine)
		end)
	end
	for i = 0, 1 do
		FX.after(front, i * 0.095, function()
			local flare = FX.image("Flare", pieces.flare, 3, front)
			flare.Size = UDim2.fromScale(0.15 - i * 0.05, height * (2.5 - i * 0.45))
			flare.Position = UDim2.fromScale(start, base.Y.Scale - height * 0.85)
			flare.ImageTransparency = 0.13 + i * 0.36
			FX.tween(
				flare,
				SWEEP,
				{ Position = UDim2.fromScale(1.14, base.Y.Scale - height * 0.85) },
				Enum.EasingStyle.Linear
			)
			FX.fade(flare, 0.12, SWEEP - 0.12)
		end)
	end
	for _, spot in scene.screenEnemies or {} do
		local at = SWEEP * math.clamp((spot.center.X.Scale - start) / (1.14 - start), 0, 1)
		FX.pop(front, "BlindFlash", pieces.seed, spot.center, at, { from = 0.1, to = 1.8, time = 0.34, zIndex = 4 })
	end
end

function ForceBubbles.play(scene: Scene)
	local front = FX.holder(scene.effectLayer, "ForceBubbles", DURATION)
	local ground = FX.holder(scene.groundLayer, "ForceBubblesFloor", DURATION)
	local height = scene.hero.height
	local team = FX.living(scene)
	local pieces = scene.pieces
	local base, size = fieldSize(team, height)
	local source = FX.fromFeet(scene.hero.feet, height, Vector2.new(0.03, 0.6))
	scene.holdPose(1.86)
	local shade = FX.shade(ground, Color3.fromRGB(6, 47, 85))
	FX.tween(shade, 0.44, { BackgroundTransparency = 0.48 })
	FX.tweenLater(SETTLE, shade, 0.54, { BackgroundTransparency = 1 })
	for _, side in { -1, 1 } do
		local hand = FX.fromFeet(scene.hero.feet, height, Vector2.new(side * 0.37, 0.63))
		local piece = if side < 0 then pieces.leftRim else pieces.rightRim
		local film = FX.image("Film", piece, 4, front)
		film.Position = hand
		FX.grow(film, 0.15, 1, 0.16)
		FX.tween(film, RISE, { Position = source, Rotation = -side * 45 })
		FX.fade(film, 0.14, RISE - 0.08)
	end
	FX.pop(front, "Lens", pieces.lens, source, RISE - 0.12, { from = 0.08, to = 1, time = 0.53 })
	FX.after(front, RISE, function()
		raiseField(scene, front, ground, base, size)
	end)
	for _, spot in team do
		local travel = 0.28 + math.min(0.31, FX.length(front, source, spot.center))
		FX.arc(front, "Seed", pieces.seed, source, spot.center, height * 0.64, travel, RELEASE - travel, 180)
		FX.pop(ground, "ShellFloor", pieces.shellFloor, spot.feet, RELEASE - 0.08, { time = 1 })
	end
	FX.after(front, RELEASE, function()
		scene.heal()
		refraction(scene, front, ground, base)
	end)
	FX.after(front, RELEASE + 0.34, function()
		local enemies = scene.screenEnemies or {}
		scene.impact(if #enemies > 0 then FX.middle(enemies) else FX.middle(team))
	end)
end

return ForceBubbles
