--!strict
-- Feral Lunge's impact: where the hero (HeroLeap, jumping) lands on the enemy with the most HP, two
-- claw slashes rake across it one after the other (silver, then gold), a giant X is carved into it
-- and the gold burst flares behind it, and shards fly off. Every piece is the hero's own art (its
-- sheet's ultimateEffects: slash, goldSlash, x, burst, shards) at its normal grid size; a missing
-- piece is skipped. Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

-- The two slashes, one after the other.
local SLASH_TIME = 0.22
local SLASH_GAP = 0.08
-- The X comes after the slashes, holds and fades.
local X_DELAY = 0.16
local X_TIME = 0.75
-- The X ends up this many times its grid size: a giant X.
local X_SCALE = 1.5
local BURST_TIME = 0.5
local SHARDS_TIME = 0.55
-- How far the shards fly, in canvas widths and heights.
local SHARDS_DISTANCE = Vector2.new(0.07, -0.08)

local FeralLunge = {}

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

-- A slash that rakes across `center`: it shows after `delay`, moving down-right through the
-- target as it fades.
local function slash(name: string, piece: Piece, center: UDim2, delay: number, parent: Instance)
	SceneClock.delay(delay, function()
		if parent.Parent == nil then
			return
		end
		local cut = image(name, piece, 3, parent)
		local offset = UDim2.fromScale(piece.size.X.Scale * 0.2, piece.size.Y.Scale * 0.15)
		cut.Position = center - offset
		tween(cut, SLASH_TIME, { Position = center + offset })
		grow(cut, 0.8, 1.1, SLASH_TIME)
		fade(cut, SLASH_TIME * 0.5, SLASH_TIME * 0.5)
	end)
end

-- Plays the impact on effectLayer, centered on `center` (canvas scale, the target's chest).
function FeralLunge.play(effectLayer: Frame, pieces: Pieces, center: UDim2)
	-- One holder for every piece, so they stack in this order and all stay under the damage numbers
	-- and the hero.
	local holder = Instance.new("Frame")
	holder.Name = "FeralLunge"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	SceneClock.delay(X_DELAY + math.max(X_TIME, BURST_TIME, SHARDS_TIME), holder.Destroy, holder)

	local silver = pieces.slash
	if silver then
		slash("Slash", silver, center, 0, holder)
	end
	local gold = pieces.goldSlash
	if gold then
		slash("GoldSlash", gold, center, SLASH_GAP, holder)
	end

	SceneClock.delay(X_DELAY, function()
		if holder.Parent == nil then
			return
		end
		local burst = pieces.burst
		if burst then
			local flare = image("Burst", burst, 1, holder)
			flare.Position = center
			grow(flare, 0.3, 1.4, 0.18, Enum.EasingStyle.Back)
			fade(flare, BURST_TIME * 0.5, BURST_TIME * 0.5)
		end
		local x = pieces.x
		if x then
			local carve = image("X", x, 2, holder)
			carve.Position = center
			-- Slams in big and settles.
			grow(carve, X_SCALE * 1.6, X_SCALE, 0.12)
			fade(carve, X_TIME * 0.4, X_TIME * 0.6)
		end
		local shards = pieces.shards
		if shards then
			local bits = image("Shards", shards, 4, holder)
			bits.Position = center
			tween(bits, SHARDS_TIME, {
				Position = center + UDim2.fromScale(SHARDS_DISTANCE.X, SHARDS_DISTANCE.Y),
				Rotation = 40,
			})
			fade(bits, SHARDS_TIME * 0.5, SHARDS_TIME * 0.5)
		end
	end)
end

return FeralLunge
