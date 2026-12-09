--!strict
-- Invisible Hero's Force Bubbles (designed by Codex, batch 5): a curved film grows from each of her
-- palms; they tilt together and meet in front of her emblem, then stretch into one broad lens with
-- its reflection on the floor, flexing wide once. She pinches a small oval seed off the lens for
-- every living hero (her own loops up and settles back on her); they float out on shallow arcs,
-- the farthest first, and all arrive together, snapping into round shells (the impact; BattleView
-- keeps each shell on its hero until it's used up or runs out, denting when it soaks a hit and
-- popping into four arcs when it breaks). The lens flattens to a gleam and goes back into her
-- palms. No damage. Pieces: leftRim, rightRim, lowLeftRim, lowRightRim, lens, lensFloor, seed,
-- shell, shellFloor.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

local MEET_TIME = 0.36
local LENS_TIME = 0.62
local ARRIVE_TIME = 1.1
local DONE_TIME = 1.95
local POSE_TIME = 1.5
-- Seeds take this long to the nearest hero and this much longer to the farthest.
local SEED_TIME = 0.2
local SEED_EXTRA = 0.28
-- How high a seed's arc goes over its straight path (her heights).
local SEED_ARC = 0.3
-- Her palms and her emblem in her ultimate pose (her widths across, heights up).
local LEFT_PALM = Vector2.new(-0.25, 0.62)
local RIGHT_PALM = Vector2.new(0.87, 0.65)
local EMBLEM = Vector2.new(0.37, 0.55)
-- The lens's middle (her heights forward and up), and sizes in her heights.
local LENS_AT = Vector2.new(0.55, 0.85)
local LENS = Vector2.new(2.35, 1.2)
local LENS_FLOOR = Vector2.new(2.1, 0.24)
local SHELL_FLOOR = Vector2.new(1.05, 0.2)
-- A shell's middle on its hero (that hero's heights up).
local SHELL_UP = 0.53

local ForceBubbles = {}
ForceBubbles.noHits = true

-- A piece that floats from `from` to `to` over `duration` after `delay`, in an arc `lift` canvas
-- heights over the straight line, and is gone when it gets there.
local function float(
	holder: Instance,
	piece: Piece?,
	from: UDim2,
	to: UDim2,
	lift: number,
	duration: number,
	delay: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local frame = Instance.new("Frame")
		frame.Name = "Seed"
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Size = piece.size
		frame.Position = from
		frame.ZIndex = 4
		frame.Parent = holder
		local art = FighterScene.image("Art", piece, 4, frame)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(1, 1)
		FighterScene.grow(art, 0.3, 1, 0.12, Enum.EasingStyle.Back)
		FighterScene.tween(frame, duration, { Position = to }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local half = duration / 2
		FighterScene.tween(art, half, { Position = UDim2.fromScale(0.5, 0.5 - lift / piece.size.Y.Scale) })
		FighterScene.tweenLater(
			half,
			art,
			half,
			{ Position = UDim2.fromScale(0.5, 0.5) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(duration, frame.Destroy, frame)
	end)
end

function ForceBubbles.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ForceBubbles", DONE_TIME + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "ForceBubblesFloor", DONE_TIME + 0.3)
	local home = scene.home()
	local height = scene.hero.height
	local function heights(size: Vector2): UDim2
		return UDim2.fromScale(size.X * height / ASPECT, size.Y * height)
	end
	scene.holdPose(POSE_TIME)
	local leftPalm, rightPalm = scene.onHero(LEFT_PALM), scene.onHero(RIGHT_PALM)
	local emblem = scene.onHero(EMBLEM)
	local lensAt = FighterScene.fromFeet(home, height, LENS_AT)
	local lensSize = heights(LENS)

	-- The two films: grow at her palms, tilt together and meet at her emblem, then slide out to the
	-- lens's edges and fade into it.
	for side = -1, 1, 2 do
		local piece = if side < 0 then pieces.leftRim else pieces.rightRim
		if piece then
			local palm = if side < 0 then leftPalm else rightPalm
			local label = FighterScene.image("Film", piece, 4, holder)
			label.Position = palm
			label.ImageTransparency = 0.2
			FighterScene.grow(label, 0.2, 1, MEET_TIME * 0.5, Enum.EasingStyle.Back)
			FighterScene.tweenLater(MEET_TIME * 0.4, label, MEET_TIME * 0.6, {
				Position = emblem + UDim2.fromScale(side * piece.size.X.Scale * 0.35, 0),
				Rotation = -side * 20,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			FighterScene.tweenLater(MEET_TIME, label, LENS_TIME - MEET_TIME, {
				Position = lensAt + UDim2.fromScale(side * lensSize.X.Scale * 0.45, 0),
				Rotation = 0,
				ImageTransparency = 1,
			})
			task.delay(LENS_TIME, label.Destroy, label)
		end
	end

	-- The lens and its reflection, flexing wide once; at the end it flattens into her palms.
	local lens = pieces.lens
	if lens then
		FighterScene.after(holder, MEET_TIME, function()
			local label = FighterScene.image("Lens", lens, 3, holder)
			label.Position = lensAt
			label.Size = UDim2.fromScale(lensSize.X.Scale * 0.15, lensSize.Y.Scale * 0.3)
			label.ImageTransparency = 0.25
			local flex = UDim2.fromScale(lensSize.X.Scale * 1.12, lensSize.Y.Scale * 0.94)
			local stretch = LENS_TIME - MEET_TIME
			FighterScene.tween(label, stretch * 0.65, { Size = flex })
			FighterScene.tweenLater(stretch * 0.65, label, stretch * 0.35, { Size = lensSize }, Enum.EasingStyle.Back)
			local palms = FighterScene.lerp(leftPalm, rightPalm, 0.5)
			FighterScene.tweenLater(ARRIVE_TIME - MEET_TIME, label, DONE_TIME - ARRIVE_TIME - 0.2, {
				Size = UDim2.fromScale(lensSize.X.Scale * 0.5, lensSize.Y.Scale * 0.04),
				Position = palms,
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(DONE_TIME - MEET_TIME, label.Destroy, label)
		end)
	end
	local lensFloor = pieces.lensFloor
	if lensFloor then
		FighterScene.after(ground, MEET_TIME + 0.06, function()
			local label = FighterScene.image("LensFloor", lensFloor, 1, ground)
			label.Position = UDim2.fromScale(lensAt.X.Scale, home.Y.Scale)
			label.Size = heights(LENS_FLOOR)
			label.ImageTransparency = 0.4
			FighterScene.grow(label, 0.2, 1, LENS_TIME - MEET_TIME)
			FighterScene.fade(label, 0.5, ARRIVE_TIME - MEET_TIME)
			task.delay(ARRIVE_TIME - MEET_TIME + 0.5, label.Destroy, label)
		end)
	end

	-- The seeds: one per living hero, the farthest setting out first, all arriving together.
	local team = FighterScene.living(scene)
	local farthest = 0
	for _, spot in team do
		farthest =
			math.max(farthest, FighterScene.length(holder, lensAt, FighterScene.on(spot, Vector2.new(0, SHELL_UP))))
	end
	for _, spot in team do
		local to = FighterScene.on(spot, Vector2.new(0, SHELL_UP))
		local share = if farthest > 0 then FighterScene.length(holder, lensAt, to) / farthest else 0
		local duration = math.min(SEED_TIME + SEED_EXTRA * share, ARRIVE_TIME - LENS_TIME)
		float(holder, pieces.seed, lensAt, to, SEED_ARC * height, duration, ARRIVE_TIME - duration)
		-- A soft reflection opens under it as it settles.
		local shellFloor = pieces.shellFloor
		if shellFloor then
			FighterScene.after(ground, ARRIVE_TIME, function()
				local label = FighterScene.image("ShellFloor", shellFloor, 1, ground)
				label.Position = spot.feet
				label.Size = heights(SHELL_FLOOR)
				label.ImageTransparency = 0.3
				FighterScene.grow(label, 0.3, 1, 0.2, Enum.EasingStyle.Back)
				FighterScene.fade(label, 0.4, 0.4)
				task.delay(0.8, label.Destroy, label)
			end)
		end
	end
	FighterScene.after(holder, ARRIVE_TIME, function()
		scene.heal()
		scene.impact(FighterScene.middle(team))
	end)
end

return ForceBubbles
