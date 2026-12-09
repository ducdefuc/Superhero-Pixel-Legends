--!strict
-- Gem Cataclysm: the hero stays in his place with his fist raised, and the six gems of his gauntlet
-- light up one after another in an arc above it. Then they shoot over to the middle of the
-- enemies, where the rainbow burst blooms, the purple ring rolls out, and a spark goes off on every
-- enemy hit. Every piece is the hero's own art (its sheet's ultimateEffects: gemPurple, gemBlue,
-- gemRed, gemGreen, gemOrange, gemYellow, burst, ring, spark) at its normal grid size; a missing
-- piece is skipped. Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

local GEM_NAMES = { "gemPurple", "gemBlue", "gemRed", "gemGreen", "gemOrange", "gemYellow" }
-- Seconds between one gem lighting up and the next, and how long they hover after the last one.
local GEM_STEP = 0.08
local GEM_HOLD = 0.15
-- The arc the gems hang in above the fist, in canvas widths across and canvas heights up.
local ARC_WIDTH = 0.09
local ARC_HEIGHT = 0.05
-- Seconds the gems take to fly over to the enemies.
local FLY_TIME = 0.2
local BURST_TIME = 0.7
-- The burst ends up this many times its grid size.
local BURST_SCALE = 1.8
local RING_TIME = 0.6
local SPARK_TIME = 0.4

local GemCataclysm = {}

local function image(name: string, piece: Piece, zIndex: number, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = piece.image
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = piece.size
	label.ZIndex = zIndex
	label.Parent = parent
	return label
end

local function tween(
	object: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	delay: number?
)
	local info = TweenInfo.new(
		duration,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out,
		0,
		false,
		delay or 0
	)
	TweenService:Create(object, info, goal):Play()
end

local function grow(object: GuiObject, from: number, to: number, duration: number, style: Enum.EasingStyle?)
	local scale = Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = object
	tween(scale, duration, { Scale = to }, style)
end

local function fade(object: ImageLabel, duration: number, delay: number)
	tween(object, duration, { ImageTransparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, delay)
end

-- Plays it on effectLayer: `fist` is the hero's raised fist and `middle` the middle of the enemies
-- (canvas scale). targets() gives the middle of every enemy hit, asked when the burst goes off.
-- onBlast runs as the burst goes off: the hits show then.
function GemCataclysm.play(
	effectLayer: Frame,
	pieces: Pieces,
	fist: UDim2,
	middle: UDim2,
	targets: () -> { UDim2 },
	onBlast: () -> ()
)
	local holder = Instance.new("Frame")
	holder.Name = "GemCataclysm"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer

	local charge = #GEM_NAMES * GEM_STEP + GEM_HOLD
	task.delay(charge + FLY_TIME + math.max(BURST_TIME, RING_TIME, SPARK_TIME), holder.Destroy, holder)

	-- The gems light up in an arc over the fist, left to right.
	for index, name in GEM_NAMES do
		local piece = pieces[name]
		if piece then
			local share = (index - 1) / (#GEM_NAMES - 1)
			local spot = fist
				+ UDim2.fromScale((share - 0.5) * ARC_WIDTH, -math.sin(share * math.pi) * ARC_HEIGHT - 0.02)
			local gem = image(name, piece, 3, holder)
			gem.Position = spot
			-- Shown when its turn comes (not a tween: the fade below would cancel it).
			gem.Visible = false
			task.delay((index - 1) * GEM_STEP, function()
				gem.Visible = true
			end)
			grow(gem, 0.2, 1.2, 0.2 + (index - 1) * GEM_STEP, Enum.EasingStyle.Back)
			-- Then they all shoot over to the enemies together.
			tween(gem, FLY_TIME, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, charge)
			fade(gem, FLY_TIME * 0.4, charge + FLY_TIME * 0.6)
		end
	end

	task.delay(charge + FLY_TIME, function()
		if holder.Parent == nil then
			return
		end
		onBlast()

		local ring = pieces.ring
		if ring then
			local wave = image("Ring", ring, 1, holder)
			wave.Position = middle
			grow(wave, 0.3, 2.2, RING_TIME)
			fade(wave, RING_TIME * 0.6, RING_TIME * 0.4)
		end

		local burst = pieces.burst
		if burst then
			local bloom = image("Burst", burst, 2, holder)
			bloom.Position = middle
			grow(bloom, 0.3, BURST_SCALE, 0.2, Enum.EasingStyle.Back)
			tween(bloom, BURST_TIME, { Rotation = 45 })
			fade(bloom, BURST_TIME * 0.5, BURST_TIME * 0.5)
		end

		local spark = pieces.spark
		if spark then
			for _, spot in targets() do
				local flare = image("Spark", spark, 4, holder)
				flare.Position = spot
				grow(flare, 0.4, 1.6, SPARK_TIME * 0.4, Enum.EasingStyle.Back)
				fade(flare, SPARK_TIME * 0.5, SPARK_TIME * 0.5)
			end
		end
	end)
end

return GemCataclysm
