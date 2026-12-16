--!strict
-- Tendril Eruption: the hero stays in his place and drives his claws into the ground. A row of black
-- spikes ripples along the ground from his feet to the front enemy, then tendrils burst up under
-- every enemy he hits (a tall one in the middle of them), a ground burst goes off in the middle and
-- black splatter flies off each enemy. The tendrils hold a moment and sink back. Every piece is the
-- hero's own art (its sheet's ultimateEffects: spikes, tendrils, tall, burst, splatter) at its normal
-- grid size; a missing piece is skipped. Times are real seconds: it looks the same at every battle
-- speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

-- Seconds for the spike ripple to reach the front enemy; the hits land then.
local TRAVEL_TIME = 0.35
-- Each spike in the ripple rises, holds and sinks.
local SPIKE_RISE_TIME = 0.06
local SPIKE_HOLD_TIME = 0.12
local SPIKE_SINK_TIME = 0.15
-- Spikes stand this share of a spike's width apart.
local SPIKE_SPACING = 0.75
-- Tendrils shoot up, hold the enemies, and sink back.
local TENDRIL_RISE_TIME = 0.1
local TENDRIL_HOLD_TIME = 0.75
local TENDRIL_SINK_TIME = 0.3
local BURST_TIME = 0.55
local SPLATTER_TIME = 0.6
-- How high the splatter flies, in canvas heights.
local SPLATTER_RISE = 0.12
-- The tendrils come up this far in front of an enemy's feet (canvas heights), so they rise from the
-- ground he stands on rather than behind him.
local FEET_SINK = 0.01

local TendrilEruption = {}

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

-- A second tween on the same property, started once the first is done (a tween started while
-- another one is playing on that property cancels it). Eases in: it speeds up as it goes.
local function tweenLater(delay: number, object: Instance, duration: number, goal: { [string]: any })
	SceneClock.delay(delay, function()
		if object.Parent then
			tween(object, duration, goal, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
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
	tween(object, duration, { ImageTransparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, delay)
end

-- A piece that rises out of the ground at `feet` (its bottom middle), holds and sinks back: a
-- clipping box whose bottom is the ground, with the piece sliding up into it from below. Starts
-- after `delay` seconds.
local function riseFromGround(
	name: string,
	piece: Piece,
	feet: UDim2,
	zIndex: number,
	parent: Instance,
	delay: number,
	rise: number,
	hold: number,
	sink: number
)
	local box = Instance.new("Frame")
	box.Name = name
	box.BackgroundTransparency = 1
	box.ClipsDescendants = true
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = feet
	box.Size = piece.size
	box.ZIndex = zIndex
	box.Parent = parent
	local art = image("Art", piece, 1, box)
	art.Size = UDim2.fromScale(1, 1)
	art.Position = UDim2.fromScale(0, 1)
	tween(art, rise, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
	tweenLater(delay + rise + hold, art, sink, { Position = UDim2.fromScale(0, 1) })
end

-- Plays the eruption on effectLayer. `from` is where the hero stands (canvas scale, at his feet),
-- `front` the feet of the front enemy hit, where the ripple ends. When it gets there `onArrive` runs
-- (the hits show), and `targets` is asked where the enemies' feet are right then.
function TendrilEruption.play(
	effectLayer: Frame,
	pieces: Pieces,
	from: UDim2,
	front: UDim2,
	targets: () -> { UDim2 },
	onArrive: () -> ()
)
	-- One holder for every piece, so they stack in this order and all stay under the damage numbers.
	local holder = Instance.new("Frame")
	holder.Name = "TendrilEruption"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	local erupted = TENDRIL_RISE_TIME + TENDRIL_HOLD_TIME + TENDRIL_SINK_TIME
	SceneClock.delay(TRAVEL_TIME + math.max(erupted, BURST_TIME, SPLATTER_TIME), holder.Destroy, holder)

	-- The ripple: spikes pop up one after another along the ground, from his feet to the front enemy.
	local spikes = pieces.spikes
	if spikes then
		local step = spikes.size.X.Scale * SPIKE_SPACING
		local distance = front.X.Scale - from.X.Scale
		local count = math.max(1, math.floor(math.abs(distance) / step))
		for i = 1, count do
			local share = i / (count + 1)
			local feet =
				UDim2.fromScale(from.X.Scale + distance * share, from.Y.Scale + (front.Y.Scale - from.Y.Scale) * share)
			riseFromGround(
				"Spike",
				spikes,
				feet,
				1,
				holder,
				TRAVEL_TIME * share,
				SPIKE_RISE_TIME,
				SPIKE_HOLD_TIME,
				SPIKE_SINK_TIME
			)
		end
	end

	SceneClock.delay(TRAVEL_TIME, function()
		if holder.Parent == nil then
			return
		end
		onArrive()
		local spots = targets()
		if #spots == 0 then
			spots = { front }
		end
		local x, y = 0, 0
		for _, feet in spots do
			x += feet.X.Scale
			y += feet.Y.Scale
		end
		local middle = UDim2.fromScale(x / #spots, y / #spots + FEET_SINK)

		-- The tall tendril goes up behind the others in the middle of the enemies.
		local tall = pieces.tall
		if tall then
			riseFromGround("Tall", tall, middle, 2, holder, 0, TENDRIL_RISE_TIME, TENDRIL_HOLD_TIME, TENDRIL_SINK_TIME)
		end

		local burst = pieces.burst
		if burst then
			local flare = image("Burst", burst, 3, holder)
			flare.AnchorPoint = Vector2.new(0.5, 1)
			flare.Position = middle
			grow(flare, 0.3, 1.2, 0.18, Enum.EasingStyle.Back)
			fade(flare, BURST_TIME * 0.5, BURST_TIME * 0.5)
		end

		for i, feet in spots do
			local ground = feet + UDim2.fromScale(0, FEET_SINK)
			local tendrils = pieces.tendrils
			if tendrils then
				-- A little apart in time, so they don't all come up as one.
				riseFromGround(
					"Tendrils",
					tendrils,
					ground,
					4,
					holder,
					(i - 1) * 0.04,
					TENDRIL_RISE_TIME,
					TENDRIL_HOLD_TIME,
					TENDRIL_SINK_TIME
				)
			end
			local splatter = pieces.splatter
			if splatter then
				local drops = image("Splatter", splatter, 5, holder)
				drops.AnchorPoint = Vector2.new(0.5, 1)
				drops.Position = ground
				grow(drops, 0.6, 1.2, SPLATTER_TIME)
				-- Up fast, slowing at the top, then down faster and faster.
				local rise = SPLATTER_TIME * 0.45
				local fall = SPLATTER_TIME - rise
				tween(drops, rise, { Position = ground - UDim2.fromScale(0, SPLATTER_RISE) })
				tweenLater(rise, drops, fall, { Position = ground })
				fade(drops, fall * 0.6, SPLATTER_TIME - fall * 0.6)
			end
		end
	end)
end

return TendrilEruption
