--!strict
-- Titanium Haymaker's impact: where the hero (HeroLeap, charging shoulder-first) lands his punch on
-- the enemy with the most HP, the silver punch wave slams through it, a giant gold burst flares on
-- it with the silver blast behind, steel shards fly off and dust puffs up at its feet. Every piece
-- is the hero's own art (its sheet's ultimateEffects: wave, burst, blast, shards, dust; trail is
-- used by the charge itself) at its normal grid size; a missing piece is skipped. Times are real
-- seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

local WAVE_TIME = 0.3
-- How far the punch wave carries on through the target, in canvas widths.
local WAVE_PUSH = 0.06
local BURST_TIME = 0.55
-- The burst ends up this many times its grid size: a giant burst.
local BURST_SCALE = 1.7
local BLAST_DELAY = 0.05
local BLAST_TIME = 0.6
local SHARDS_TIME = 0.6
-- How far the shards fly, in canvas widths and heights.
local SHARDS_DISTANCE = Vector2.new(0.09, -0.1)
local DUST_TIME = 0.8

local TitaniumHaymaker = {}

local function image(name: string, piece: Piece, zIndex: number, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = piece.image
	label.ResampleMode = BattleLayout.resampleMode()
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
	local info = SceneClock.tweenInfo(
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

-- Plays the impact on effectLayer: `center` is the target's chest, where the punch lands, and `feet`
-- the ground it stands on (canvas scale).
function TitaniumHaymaker.play(effectLayer: Frame, pieces: Pieces, center: UDim2, feet: UDim2)
	-- One holder for every piece, so they stack in this order and all stay under the damage numbers
	-- and the hero.
	local holder = Instance.new("Frame")
	holder.Name = "TitaniumHaymaker"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	SceneClock.delay(
		math.max(WAVE_TIME, BURST_TIME, BLAST_DELAY + BLAST_TIME, SHARDS_TIME, DUST_TIME),
		holder.Destroy,
		holder
	)

	local blast = pieces.blast
	if blast then
		SceneClock.delay(BLAST_DELAY, function()
			if holder.Parent == nil then
				return
			end
			local rays = image("Blast", blast, 1, holder)
			rays.Position = center + UDim2.fromScale(blast.size.X.Scale * 0.25, 0)
			grow(rays, 0.4, 1.6, BLAST_TIME * 0.5, Enum.EasingStyle.Back)
			fade(rays, BLAST_TIME * 0.5, BLAST_TIME * 0.5)
		end)
	end

	local burst = pieces.burst
	if burst then
		local flare = image("Burst", burst, 2, holder)
		flare.Position = center
		grow(flare, 0.3, BURST_SCALE, 0.16, Enum.EasingStyle.Back)
		fade(flare, BURST_TIME * 0.5, BURST_TIME * 0.5)
	end

	local wave = pieces.wave
	if wave then
		local punch = image("Wave", wave, 3, holder)
		punch.Position = center
		tween(punch, WAVE_TIME, { Position = center + UDim2.fromScale(WAVE_PUSH, 0) })
		grow(punch, 0.8, 1.4, WAVE_TIME)
		fade(punch, WAVE_TIME * 0.5, WAVE_TIME * 0.5)
	end

	local shards = pieces.shards
	if shards then
		local bits = image("Shards", shards, 4, holder)
		bits.Position = center
		tween(bits, SHARDS_TIME, {
			Position = center + UDim2.fromScale(SHARDS_DISTANCE.X, SHARDS_DISTANCE.Y),
			Rotation = 60,
		})
		fade(bits, SHARDS_TIME * 0.5, SHARDS_TIME * 0.5)
	end

	local dust = pieces.dust
	if dust then
		local cloud = image("Dust", dust, 1, holder)
		cloud.AnchorPoint = Vector2.new(0.5, 1)
		cloud.Position = feet
		grow(cloud, 0.5, 1.6, DUST_TIME)
		fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
	end
end

return TitaniumHaymaker
