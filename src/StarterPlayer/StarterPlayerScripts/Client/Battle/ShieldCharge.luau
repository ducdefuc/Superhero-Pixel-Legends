--!strict
-- Shield Charge's impact: where the hero (HeroLeap, charging) slams his shield into the front enemy,
-- the star burst flashes, a blue shockwave rolls on through the enemies behind it, and dust kicks up
-- at his feet as he stops. Every piece is the hero's own art (its sheet's ultimateEffects: burst,
-- wave, dust; the trail is HeroLeap's) at its normal grid size; a missing piece is skipped. Times are
-- real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

local BURST_TIME = 0.55
local WAVE_TIME = 0.45
local DUST_TIME = 0.8
-- The shockwave rolls at least this far (canvas widths), even with only one enemy hit.
local WAVE_MIN_DISTANCE = 0.08

local ShieldCharge = {}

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

-- Plays the impact on effectLayer. `contact` is where the shield meets the front enemy (canvas
-- scale, chest height), `feet` where the hero stands, and `farX` the canvas X of the farthest enemy
-- hit, where the shockwave ends up.
function ShieldCharge.play(effectLayer: Frame, pieces: Pieces, contact: UDim2, feet: UDim2, farX: number)
	-- One holder for every piece, so they stack in this order and all stay under the damage numbers
	-- and the hero.
	local holder = Instance.new("Frame")
	holder.Name = "ShieldCharge"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	SceneClock.delay(math.max(BURST_TIME, WAVE_TIME, DUST_TIME), holder.Destroy, holder)

	local dust = pieces.dust
	if dust then
		-- Behind his feet: he skids to a stop.
		local cloud = image("Dust", dust, 1, holder)
		cloud.AnchorPoint = Vector2.new(0.8, 1)
		cloud.Position = feet
		grow(cloud, 0.5, 1.3, DUST_TIME)
		fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
	end

	local wave = pieces.wave
	if wave then
		local endX = math.max(farX, contact.X.Scale + WAVE_MIN_DISTANCE)
		local shock = image("Wave", wave, 2, holder)
		shock.AnchorPoint = Vector2.new(0.5, 0.5)
		shock.Position = contact
		grow(shock, 0.6, 1.2, WAVE_TIME)
		tween(shock, WAVE_TIME, { Position = UDim2.fromScale(endX, contact.Y.Scale) })
		fade(shock, WAVE_TIME * 0.5, WAVE_TIME * 0.5)
	end

	local burst = pieces.burst
	if burst then
		local star = image("Burst", burst, 3, holder)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = contact
		grow(star, 0.3, 1.1, 0.18, Enum.EasingStyle.Back)
		fade(star, BURST_TIME * 0.5, BURST_TIME * 0.5)
	end
end

return ShieldCharge
