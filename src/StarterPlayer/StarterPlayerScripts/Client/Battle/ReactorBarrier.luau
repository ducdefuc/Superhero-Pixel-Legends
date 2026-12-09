--!strict
-- Reactor Barrier: the hero stays in his place, arms out, and the reactor in his chest flares while
-- an energy ring pulses out from it and a blue spark pops over every hero. The domes over the team
-- are drawn by FighterView.setShield (with the sheet's dome) for as long as the barrier lasts.
-- Every piece is the hero's own art (its sheet's ultimateEffects: reactor, ring, spark; dome is
-- the team's shield) at its normal grid size; a missing piece is skipped. Times are real seconds:
-- it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

local REACTOR_TIME = 0.8
local RING_TIME = 0.6
-- The ring pulses out this many times, this far apart.
local RING_COUNT = 2
local RING_GAP = 0.2
local SPARK_TIME = 0.45

local ReactorBarrier = {}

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
	delay: number?
)
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0)
	TweenService:Create(object, info, goal):Play()
end

local function grow(
	object: GuiObject,
	from: number,
	to: number,
	duration: number,
	style: Enum.EasingStyle?,
	delay: number?
)
	local scale = Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = object
	tween(scale, duration, { Scale = to }, style, delay)
end

local function fade(object: ImageLabel, duration: number, delay: number)
	local info = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, delay)
	TweenService:Create(object, info, { ImageTransparency = 1 }):Play()
end

-- Plays it on effectLayer: `chest` is the hero's reactor and `heroes` the middle of every hero on
-- the team (canvas scale).
function ReactorBarrier.play(effectLayer: Frame, pieces: Pieces, chest: UDim2, heroes: { UDim2 })
	local holder = Instance.new("Frame")
	holder.Name = "ReactorBarrier"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	task.delay(math.max(REACTOR_TIME, RING_GAP * (RING_COUNT - 1) + RING_TIME, SPARK_TIME), holder.Destroy, holder)

	local ring = pieces.ring
	if ring then
		for index = 1, RING_COUNT do
			local delay = (index - 1) * RING_GAP
			local pulse = image("Ring", ring, 1, holder)
			pulse.Position = chest
			-- Shown when its turn comes (not a tween: the fade below would cancel it).
			pulse.Visible = false
			task.delay(delay, function()
				pulse.Visible = true
			end)
			grow(pulse, 0.3, 2.6, RING_TIME, nil, delay)
			fade(pulse, RING_TIME * 0.5, delay + RING_TIME * 0.5)
		end
	end

	local reactor = pieces.reactor
	if reactor then
		local core = image("Reactor", reactor, 2, holder)
		core.Position = chest
		grow(core, 0.3, 1.5, REACTOR_TIME * 0.3, Enum.EasingStyle.Back)
		tween(core, REACTOR_TIME, { Rotation = 90 })
		fade(core, REACTOR_TIME * 0.5, REACTOR_TIME * 0.5)
	end

	local spark = pieces.spark
	if spark then
		for _, spot in heroes do
			local flare = image("Spark", spark, 3, holder)
			flare.Position = spot
			grow(flare, 0.4, 1.8, SPARK_TIME * 0.4, Enum.EasingStyle.Back)
			fade(flare, SPARK_TIME * 0.5, SPARK_TIME * 0.5)
		end
	end
end

return ReactorBarrier
