--!strict
-- Quantum Quake: the hero stays in his place, grown giant, and stomps. A red blast goes off at his
-- feet with rings spreading out on the ground, and a red shockwave rolls along the ground away from
-- him. As it passes each enemy the ground cracks under it, rocks burst up and dust puffs out, and
-- that enemy's damage and stun show. Every piece is the hero's own art (its sheet's
-- ultimateEffects: slam, rings, wave, crack, rocks, dust) at its normal grid size; a missing piece
-- is skipped. Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

-- How fast the shockwave rolls, in canvas widths a second, and how far past the last enemy it goes
-- before it's gone.
local WAVE_SPEED = 0.8
local WAVE_OVERSHOOT = 0.12
local WAVE_GROWTH = 1.8
local SLAM_TIME = 0.5
local RINGS_TIME = 0.6
local RINGS_GROWTH = 3
-- What the stomp leaves under each enemy.
local CRACK_TIME = 1.6
local CRACK_FADE_TIME = 0.5
local ROCKS_RISE_TIME = 0.1
local ROCKS_HOLD_TIME = 0.45
local ROCKS_SINK_TIME = 0.25
local DUST_TIME = 0.9
-- The cracks open this far in front of an enemy's feet (canvas heights), so they're on the ground
-- it stands on rather than behind it.
local FEET_SINK = 0.01

local QuantumQuake = {}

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

local function holderIn(name: string, parent: Instance, lifetime: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = parent
	SceneClock.delay(lifetime, holder.Destroy, holder)
	return holder
end

-- What the shockwave leaves under one enemy, standing at `feet`.
local function tremor(ground: Frame, effects: Frame, pieces: Pieces, feet: UDim2)
	local spot = feet + UDim2.fromScale(0, FEET_SINK)
	local crack = pieces.crack
	if crack then
		local split = image("Crack", crack, 1, ground)
		split.AnchorPoint = Vector2.new(0.5, 0.5)
		split.Position = spot
		grow(split, 0.3, 1, 0.12, Enum.EasingStyle.Back)
		fade(split, CRACK_FADE_TIME, CRACK_TIME - CRACK_FADE_TIME)
	end

	local rocks = pieces.rocks
	if rocks then
		-- The rocks burst out of the ground: a clipping box whose bottom is the ground, with the
		-- rocks sliding up into it from below, and back down again.
		local box = Instance.new("Frame")
		box.Name = "Rocks"
		box.BackgroundTransparency = 1
		box.ClipsDescendants = true
		box.AnchorPoint = Vector2.new(0.5, 1)
		box.Position = spot
		box.Size = rocks.size
		box.ZIndex = 1
		box.Parent = effects
		local stones = image("Stones", rocks, 1, box)
		stones.Size = UDim2.fromScale(1, 1)
		stones.Position = UDim2.fromScale(0, 1)
		tween(stones, ROCKS_RISE_TIME, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Back)
		tweenLater(ROCKS_RISE_TIME + ROCKS_HOLD_TIME, stones, ROCKS_SINK_TIME, { Position = UDim2.fromScale(0, 1) })
	end

	local dust = pieces.dust
	if dust then
		local cloud = image("Dust", dust, 2, effects)
		cloud.AnchorPoint = Vector2.new(0.5, 1)
		cloud.Position = spot + UDim2.fromScale(0, dust.size.Y.Scale * 0.2)
		grow(cloud, 0.4, 1.4, DUST_TIME)
		fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
	end
end

-- Plays the quake on the battle's layers: groundLayer is drawn under the fighters, effectLayer over
-- them. `from` is where the hero stomps (canvas scale, on the ground at his front foot), `targets`
-- the feet of the enemies it reaches. When the shockwave gets to targets[i], `onReach(i)` runs (its
-- damage and stun show then). Returns how long the shockwave takes to reach the last of them.
function QuantumQuake.play(
	groundLayer: Frame,
	effectLayer: Frame,
	pieces: Pieces,
	from: UDim2,
	targets: { UDim2 },
	onReach: (index: number) -> ()
): number
	local farX = from.X.Scale
	local y, count = 0, 0
	for _, feet in targets do
		farX = math.max(farX, feet.X.Scale)
		y += feet.Y.Scale
		count += 1
	end
	local reachTime = (farX - from.X.Scale) / WAVE_SPEED
	local waveTime = reachTime + WAVE_OVERSHOOT / WAVE_SPEED
	local lifetime = waveTime + math.max(CRACK_TIME, ROCKS_RISE_TIME + ROCKS_HOLD_TIME + ROCKS_SINK_TIME, DUST_TIME)
	-- One holder on each layer, so their pieces stack in this order and stay under the damage numbers.
	local ground = holderIn("QuantumQuakeGround", groundLayer, lifetime)
	local effects = holderIn("QuantumQuake", effectLayer, lifetime)

	local rings = pieces.rings
	if rings then
		local ripple = image("Rings", rings, 2, ground)
		ripple.AnchorPoint = Vector2.new(0.5, 0.5)
		ripple.Position = from
		grow(ripple, 0.3, RINGS_GROWTH, RINGS_TIME)
		fade(ripple, RINGS_TIME * 0.6, RINGS_TIME * 0.4)
	end

	local slam = pieces.slam
	if slam then
		local blast = image("Slam", slam, 3, effects)
		blast.AnchorPoint = Vector2.new(0.5, 1)
		blast.Position = from
		grow(blast, 0.3, 1.3, 0.18, Enum.EasingStyle.Back)
		fade(blast, SLAM_TIME * 0.5, SLAM_TIME * 0.5)
	end

	-- The shockwave runs along the ground in the middle of the enemies' rows.
	local wave = pieces.wave
	if wave then
		local waveY = if count > 0 then (from.Y.Scale + y / count) / 2 else from.Y.Scale
		local roll = image("Wave", wave, 3, ground)
		roll.AnchorPoint = Vector2.new(0.5, 0.5)
		roll.Position = UDim2.fromScale(from.X.Scale, waveY)
		grow(roll, 0.5, WAVE_GROWTH, waveTime, Enum.EasingStyle.Linear)
		tween(
			roll,
			waveTime,
			{ Position = UDim2.fromScale(farX + WAVE_OVERSHOOT, waveY) },
			Enum.EasingStyle.Linear,
			Enum.EasingDirection.In
		)
		fade(roll, waveTime * 0.35, waveTime * 0.65)
	end

	for i, feet in targets do
		SceneClock.delay(math.max(0, feet.X.Scale - from.X.Scale) / WAVE_SPEED, function()
			if effects.Parent == nil then
				return
			end
			tremor(ground, effects, pieces, feet)
			onReach(i)
		end)
	end
	return reachTime
end

return QuantumQuake
