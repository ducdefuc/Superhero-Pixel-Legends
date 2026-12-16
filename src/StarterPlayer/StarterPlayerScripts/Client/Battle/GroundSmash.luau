--!strict
-- Rage Smash's ground smash: one big blow on the ground under the enemies it hits. The crater
-- opens in the ground (under the fighters), the burst erupts out of it, rock spikes shoot up and
-- sink back, debris flies up and falls, and dust rolls out. Every piece is the hero's own art (its
-- sheet's ultimateEffects) at its normal grid size; a missing piece is skipped. Times are real
-- seconds: the smash looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name: crater, burst, rocks, debris and dust.
export type Pieces = { [string]: Piece }

-- How long each piece shows.
local CRATER_TIME = 2
local CRATER_FADE_TIME = 0.6
local BURST_TIME = 0.6
local ROCKS_TIME = 1
local DEBRIS_TIME = 0.7
local DUST_TIME = 1
-- How high the debris flies, in canvas heights.
local DEBRIS_RISE = 0.16
-- How far into the crater the pieces stand, as a share of the crater's height, so they come out
-- of the hole and not off its back edge.
local CRATER_DEPTH = 0.15

local GroundSmash = {}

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

-- A second tween on the same property, started once the first is done (a tween started while
-- another one is playing on that property cancels it).
local function tweenLater(
	delay: number,
	object: Instance,
	duration: number,
	goal: { [string]: any },
	direction: Enum.EasingDirection
)
	SceneClock.delay(delay, function()
		if object.Parent then
			tween(object, duration, goal, Enum.EasingStyle.Quad, direction)
		end
	end)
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

-- Plays the smash with its middle on the ground at `position` (canvas scale). The crater goes on
-- groundLayer, which is drawn under the fighters; the rest goes on effectLayer, over them.
function GroundSmash.play(groundLayer: Frame, effectLayer: Frame, pieces: Pieces, position: UDim2)
	local crater = pieces.crater
	local floor = position
	if crater then
		local hole = image("SmashCrater", crater, 1, groundLayer)
		hole.AnchorPoint = Vector2.new(0.5, 0.5)
		hole.Position = position
		grow(hole, 0.4, 1, 0.15, Enum.EasingStyle.Back)
		fade(hole, CRATER_FADE_TIME, CRATER_TIME - CRATER_FADE_TIME)
		SceneClock.delay(CRATER_TIME, hole.Destroy, hole)
		floor = position + UDim2.fromScale(0, crater.size.Y.Scale * CRATER_DEPTH)
	end

	-- One holder for the rest, so its pieces stack in this order and all stay under the damage
	-- numbers.
	local holder = Instance.new("Frame")
	holder.Name = "GroundSmash"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	SceneClock.delay(math.max(BURST_TIME, ROCKS_TIME, DEBRIS_TIME, DUST_TIME), holder.Destroy, holder)

	local burst = pieces.burst
	if burst then
		local flare = image("Burst", burst, 1, holder)
		flare.AnchorPoint = Vector2.new(0.5, 1)
		flare.Position = floor
		grow(flare, 0.3, 1, 0.18, Enum.EasingStyle.Back)
		fade(flare, BURST_TIME * 0.5, BURST_TIME * 0.5)
	end

	local rocks = pieces.rocks
	if rocks then
		-- The spikes rise out of the ground: a clipping box whose bottom is the ground, with the
		-- rocks sliding up into it from below, and back down again.
		local box = Instance.new("Frame")
		box.Name = "Rocks"
		box.BackgroundTransparency = 1
		box.ClipsDescendants = true
		box.AnchorPoint = Vector2.new(0.5, 1)
		box.Position = floor
		box.Size = rocks.size
		box.ZIndex = 2
		box.Parent = holder
		local spikes = image("Spikes", rocks, 1, box)
		spikes.Size = UDim2.fromScale(1, 1)
		spikes.Position = UDim2.fromScale(0, 1)
		tween(spikes, 0.12, { Position = UDim2.fromScale(0, 0) })
		tweenLater(ROCKS_TIME - 0.3, spikes, 0.3, { Position = UDim2.fromScale(0, 1) }, Enum.EasingDirection.In)
	end

	local dust = pieces.dust
	if dust then
		local cloud = image("Dust", dust, 3, holder)
		cloud.AnchorPoint = Vector2.new(0.5, 1)
		cloud.Position = floor + UDim2.fromScale(0, dust.size.Y.Scale * 0.2)
		grow(cloud, 0.5, 1.5, DUST_TIME)
		fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
	end

	local debris = pieces.debris
	if debris then
		local stones = image("Debris", debris, 4, holder)
		stones.AnchorPoint = Vector2.new(0.5, 1)
		stones.Position = floor
		grow(stones, 0.6, 1.3, DEBRIS_TIME)
		-- Up fast, slowing at the top, then down faster and faster.
		local rise = DEBRIS_TIME * 0.45
		local fall = DEBRIS_TIME - rise
		tween(stones, rise, { Position = floor - UDim2.fromScale(0, DEBRIS_RISE) })
		tweenLater(rise, stones, fall, { Position = floor + UDim2.fromScale(0, 0.02) }, Enum.EasingDirection.In)
		fade(stones, fall * 0.6, DEBRIS_TIME - fall * 0.6)
	end
end

return GroundSmash
