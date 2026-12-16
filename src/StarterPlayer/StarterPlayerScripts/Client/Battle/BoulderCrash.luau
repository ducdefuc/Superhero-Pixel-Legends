--!strict
-- Boulder Crash's landing: where the boulder (HeroLeap) hits the ground, the blast erupts, rocks fly
-- out and fall back, and dust rolls. Every piece is the hero's own art (its sheet's
-- ultimateEffects: blast, rocks, dust; the streaks are HeroLeap's trail) at its normal grid size;
-- a missing piece is skipped. Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

local BLAST_TIME = 0.7
local ROCKS_TIME = 0.8
local DUST_TIME = 1
-- How high the rocks fly, in canvas heights.
local ROCKS_RISE = 0.12

local BoulderCrash = {}

local function image(name: string, piece: Piece, zIndex: number, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = piece.image
	label.ResampleMode = BattleLayout.resampleMode()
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
	direction: Enum.EasingDirection?
)
	local info = SceneClock.tweenInfo(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	TweenService:Create(object, info, goal):Play()
end

local function grow(object: GuiObject, from: number, to: number, duration: number, style: Enum.EasingStyle?)
	local scale = Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = object
	tween(scale, duration, { Scale = to }, style)
end

local function fade(object: ImageLabel, duration: number, delay: number)
	local info = SceneClock.tweenInfo(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, delay)
	TweenService:Create(object, info, { ImageTransparency = 1 }):Play()
end

-- Plays the landing with its middle on the ground at `ground` (canvas scale), on effectLayer.
function BoulderCrash.play(effectLayer: Frame, pieces: Pieces, ground: UDim2)
	-- One holder for every piece, so they stack in this order and all stay under the damage
	-- numbers and the hero.
	local holder = Instance.new("Frame")
	holder.Name = "BoulderCrash"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	SceneClock.delay(math.max(BLAST_TIME, ROCKS_TIME, DUST_TIME), holder.Destroy, holder)

	local blast = pieces.blast
	if blast then
		local flare = image("Blast", blast, 1, holder)
		flare.AnchorPoint = Vector2.new(0.5, 1)
		flare.Position = ground
		grow(flare, 0.3, 1, 0.2, Enum.EasingStyle.Back)
		fade(flare, BLAST_TIME * 0.45, BLAST_TIME * 0.55)
	end

	local dust = pieces.dust
	if dust then
		local cloud = image("Dust", dust, 2, holder)
		cloud.AnchorPoint = Vector2.new(0.5, 1)
		cloud.Position = ground + UDim2.fromScale(0, dust.size.Y.Scale * 0.15)
		grow(cloud, 0.6, 1.6, DUST_TIME)
		fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
	end

	local rocks = pieces.rocks
	if rocks then
		-- The ring of rocks spreads out from the middle, flies up and falls back.
		local stones = image("Rocks", rocks, 3, holder)
		stones.AnchorPoint = Vector2.new(0.5, 1)
		stones.Position = ground
		grow(stones, 0.4, 1.3, ROCKS_TIME)
		local rise = ROCKS_TIME * 0.45
		tween(stones, rise, { Position = ground - UDim2.fromScale(0, ROCKS_RISE) })
		SceneClock.delay(rise, function()
			if stones.Parent then
				tween(stones, ROCKS_TIME - rise, { Position = ground }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end)
		fade(stones, (ROCKS_TIME - rise) * 0.6, ROCKS_TIME - (ROCKS_TIME - rise) * 0.6)
	end
end

return BoulderCrash
