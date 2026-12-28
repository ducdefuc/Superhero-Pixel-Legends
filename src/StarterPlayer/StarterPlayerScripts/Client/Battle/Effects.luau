--!strict
-- Short-lived battle effects: damage numbers, projectiles, impacts and big center-screen messages.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local ClientSettings = require(script.Parent.Parent.More.ClientSettings)
local SceneClock = require(script.Parent.SceneClock)

-- The canvas is 16:9: a width w is as long as a height w * ASPECT.
local ASPECT = 16 / 9
local CENTER = Vector2.new(0.5, 0.5)
-- The most a shot fired by a fighter tilts up or down (Effects.imageProjectile), in degrees.
local MAX_SHOT_TILT = 30
-- A normal attack's hit (Effects.strike): it swings in from STRIKE_SWING degrees to STRIKE_SETTLE
-- past level as it grows to STRIKE_GROW times its size, drifting STRIKE_DRIFT canvas widths on in
-- the hit's direction.
local STRIKE_SWING = 35
local STRIKE_SETTLE = 8
local STRIKE_GROW = 1.1
local STRIKE_DRIFT = 0.012
local NUMBER_TIME = 0.65
local NUMBER_RISE = 0.07
-- Ultimate damage numbers stay longer and start out this many times bigger.
local HUGE_NUMBER_TIME = 1.1
local HUGE_NUMBER_POP = 2.6
local BANNER_TIME = 1.4
-- The comic word: slams in from WORD_POP times its size, holds, then blows up and fades.
local WORD_POP = 3.2
local WORD_IN_TIME = 0.16
local WORD_HOLD_TIME = 0.55
local WORD_OUT_TIME = 0.25
local WORD_COLOR = Color3.fromRGB(255, 232, 60)
-- A pet's word: its size on the canvas, and how big it slams in from.
local SMALL_WORD_SIZE = Vector2.new(0.2, 0.075)
local SMALL_WORD_POP = 2.2
-- Outline thickness, as a share of the canvas height.
local WORD_OUTLINE = 0.012
-- The shockwave ring: grows to RING_SIZE canvas widths across, thinning out as it goes.
local RING_SIZE = 1.5
local RING_TIME = 0.5
local RING_THICKNESS = 0.035
-- Dropped gear (loot): a LOOT_SIZE square (canvas heights) that pops up LOOT_RISE out of the
-- enemy over LOOT_POP_TIME and hangs there LOOT_HOLD_TIME. Then it jumps into the bag: an arc
-- LOOT_ARC above the higher end, over LOOT_JUMP_TIME, shrinking to LOOT_JUMP_SCALE. One that can't
-- go to the bag (sold) hangs LOOT_SOLD_HOLD_TIME instead, then drifts up and fades over
-- LOOT_FADE_TIME. The dust puff grows to LOOT_DUST_SIZE.
local LOOT_SIZE = 0.055
local LOOT_RISE = 0.07
local LOOT_POP_TIME = 0.3
local LOOT_HOLD_TIME = 0.45
local LOOT_SOLD_HOLD_TIME = 1.1
local LOOT_FADE_TIME = 0.4
local LOOT_ARC = 0.18
local LOOT_JUMP_TIME = 0.55
local LOOT_JUMP_SCALE = 0.45
local LOOT_DUST_SIZE = 0.09
local LOOT_DUST_TIME = 0.4
local LOOT_BACKGROUND = Color3.fromRGB(26, 28, 44)
-- The screen never flashes red: red fighters flash and ring in this slate instead. Red is
-- a hue (0 to 1) this close to 0 or 1, at least RED_SATURATION strong: pink and orange stay.
local SLATE = Color3.fromRGB(140, 146, 172)
local RED_HUE = 0.04
local RED_SATURATION = 0.5

local Effects = {}

local currentBanner: TextLabel? = nil

local function pixelText(name: string, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Arcade
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	return label
end

-- A number (or short text) that pops up at position and floats away. Big ones are for crits; huge
-- ones, bigger still and slower, for ultimates.
function Effects.number(layer: Frame, position: UDim2, text: string, color: Color3, big: boolean, huge: boolean?)
	-- SETTINGS > DAMAGE NUMBERS.
	if not ClientSettings.on("damageNumbers") then
		return
	end
	local label = pixelText("Number", text, color)
	label.AnchorPoint = Vector2.new(0.5, 1)
	-- A little sideways jitter so numbers landing together don't cover each other.
	local jitter = (math.random() - 0.5) * (if huge then 0.05 else 0.025)
	label.Position = UDim2.fromScale(position.X.Scale + jitter, position.Y.Scale)
	label.Size = if huge
		then UDim2.fromScale(0.22, 0.1)
		elseif big then UDim2.fromScale(0.12, 0.06)
		else UDim2.fromScale(0.12, 0.042)
	label.ZIndex = if huge or big then 3 else 2
	label.Parent = layer

	if huge or big then
		local scale = Instance.new("UIScale")
		scale.Scale = if huge then HUGE_NUMBER_POP else 1.7
		scale.Parent = label
		TweenService
			:Create(scale, SceneClock.tweenInfo(if huge then 0.22 else 0.15, Enum.EasingStyle.Back), { Scale = 1 })
			:Play()
	end

	local duration = if huge then HUGE_NUMBER_TIME else NUMBER_TIME
	local riseGoal = { Position = label.Position - UDim2.fromScale(0, NUMBER_RISE) }
	TweenService
		:Create(label, SceneClock.tweenInfo(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), riseGoal)
		:Play()
	local fadeInfo =
		SceneClock.tweenInfo(duration * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration * 0.6)
	TweenService:Create(label, fadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	SceneClock.delay(duration, function()
		label:Destroy()
	end)
end

local function effectImage(name: string, image: string, size: UDim2): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = image
	label.ResampleMode = BattleLayout.resampleMode()
	label.Size = size
	-- Under the damage numbers.
	label.ZIndex = 1
	return label
end

-- Moves an effect to `to`, then destroys it. onArrive runs only if it gets there.
local function fly(object: GuiObject, to: UDim2, duration: number, onArrive: () -> ())
	local tween =
		TweenService:Create(object, SceneClock.tweenInfo(duration, Enum.EasingStyle.Linear), { Position = to })
	tween.Completed:Connect(function(state)
		object:Destroy()
		if state == Enum.PlaybackState.Completed then
			onArrive()
		end
	end)
	tween:Play()
end

-- A small square flying from one point to another, for fighters without art.
function Effects.projectile(layer: Frame, from: UDim2, to: UDim2, color: Color3, duration: number, onArrive: () -> ())
	local bolt = Instance.new("Frame")
	bolt.Name = "Projectile"
	bolt.AnchorPoint = Vector2.new(0.5, 0.5)
	bolt.Position = from
	bolt.Size = UDim2.fromScale(0.016, 0.016 * ASPECT)
	bolt.BackgroundColor3 = color
	bolt.BorderSizePixel = 0
	bolt.Parent = layer

	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = Color3.new(1, 1, 1)
	outline.Parent = bolt

	fly(bolt, to, duration, onArrive)
end

-- An effect image flying from one point to another, turned to face where it's going. The art
-- points right. `facing` (1 right, -1 left) keeps a shot's picture the way its shooter faces, tilted
-- MAX_SHOT_TILT degrees at most: at a target right in front of a tall boss, the way there is nearly
-- straight down.
function Effects.imageProjectile(
	layer: Frame,
	image: string,
	size: UDim2,
	from: UDim2,
	to: UDim2,
	duration: number,
	onArrive: () -> (),
	facing: number?
)
	local shot = effectImage("Projectile", image, size)
	shot.AnchorPoint = Vector2.new(0.5, 0.5)
	shot.Position = from
	-- Canvas scale is stretched 16:9, so turn x into the same units as y before taking the angle.
	local dx = (to.X.Scale - from.X.Scale) * ASPECT
	local dy = to.Y.Scale - from.Y.Scale
	if facing then
		local tilt = math.min(math.deg(math.atan2(math.abs(dy), math.max(dx * facing, 0))), MAX_SHOT_TILT)
		shot.Rotation = (if facing > 0 then 0 else 180) + tilt * math.sign(dy) * facing
	else
		shot.Rotation = math.deg(math.atan2(dy, dx))
	end
	shot.Parent = layer
	fly(shot, to, duration, onArrive)
end

-- An effect image that pops up at position and fades. anchor says which point of the image sits
-- on position: (0.5, 0.5) bursts around it, (0.5, 1) strikes down onto it.
function Effects.impact(layer: Frame, image: string, size: UDim2, position: UDim2, anchor: Vector2, duration: number)
	local burst = effectImage("Impact", image, size)
	burst.AnchorPoint = anchor
	burst.Position = position
	burst.Parent = layer

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = burst
	TweenService:Create(scale, SceneClock.tweenInfo(duration * 0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local fadeInfo =
		SceneClock.tweenInfo(duration * 0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration * 0.5)
	TweenService:Create(burst, fadeInfo, { ImageTransparency = 1 }):Play()
	SceneClock.delay(duration, function()
		burst:Destroy()
	end)
end

-- A normal attack's hit effect on the target at `position` (its middle): it swings into place as it
-- grows, like a slash sweeping through, drifts on in the hit's direction and fades. `direction` is 1
-- for a hit going right, -1 for one going left.
function Effects.strike(layer: Frame, image: string, size: UDim2, position: UDim2, direction: number, duration: number)
	local burst = effectImage("Strike", image, size)
	burst.AnchorPoint = CENTER
	burst.Position = position
	burst.Rotation = -STRIKE_SWING * direction
	burst.Parent = layer

	local scale = Instance.new("UIScale")
	scale.Scale = 0.5
	scale.Parent = burst
	local grow = SceneClock.tweenInfo(duration * 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(scale, grow, { Scale = STRIKE_GROW }):Play()
	local swing = SceneClock.tweenInfo(duration * 0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	TweenService:Create(burst, swing, { Rotation = STRIKE_SETTLE * direction }):Play()
	local drift = SceneClock.tweenInfo(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(burst, drift, { Position = position + UDim2.fromScale(STRIKE_DRIFT * direction, 0) }):Play()
	local fadeInfo =
		SceneClock.tweenInfo(duration * 0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration * 0.5)
	TweenService:Create(burst, fadeInfo, { ImageTransparency = 1 }):Play()
	SceneClock.delay(duration, function()
		burst:Destroy()
	end)
end

export type LootOptions = {
	-- The piece's picture (a part of an atlas), and its rarity's color for the frame.
	icon: { image: string, offset: Vector2, size: Vector2 }?,
	color: Color3,
	-- Shown under the piece in `noteColor` (SOLD +10 when a full bag sold it).
	note: string?,
	noteColor: Color3?,
	-- Where the piece jumps once it has hung there (the BAG tile, in the layer's scale), asked when
	-- it leaves. Nil, or no `target`, and it fades where it is.
	target: (() -> UDim2?)?,
	-- Runs when the piece lands in the bag.
	onArrive: (() -> ())?,
}

-- Gear an enemy dropped as it fell (story mode, as in the owner's prototype): a puff of dust, and
-- the piece in a small square framed in its rarity's color pops up out of the enemy at `position`,
-- hangs there a moment, then jumps in an arc into the bag (options.target) and is gone. A piece
-- with nowhere to go (sold) fades where it is instead.
function Effects.loot(layer: Frame, position: UDim2, options: LootOptions)
	local dust = Instance.new("Frame")
	dust.Name = "LootDust"
	dust.AnchorPoint = CENTER
	dust.BackgroundColor3 = Color3.fromRGB(200, 200, 210)
	dust.BackgroundTransparency = 0.35
	dust.BorderSizePixel = 0
	dust.Position = position
	dust.Size = UDim2.fromScale(LOOT_DUST_SIZE * 0.3 / ASPECT, LOOT_DUST_SIZE * 0.3)
	dust.ZIndex = 3
	dust.Parent = layer
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = dust
	TweenService:Create(dust, SceneClock.tweenInfo(LOOT_DUST_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(LOOT_DUST_SIZE / ASPECT, LOOT_DUST_SIZE),
		BackgroundTransparency = 1,
	}):Play()
	SceneClock.delay(LOOT_DUST_TIME, function()
		dust:Destroy()
	end)

	local box = Instance.new("Frame")
	box.Name = "Loot"
	box.AnchorPoint = CENTER
	box.BackgroundColor3 = LOOT_BACKGROUND
	box.BorderSizePixel = 0
	box.Position = position
	box.Size = UDim2.fromScale(LOOT_SIZE / ASPECT, LOOT_SIZE)
	box.ZIndex = 4
	box.Parent = layer
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = options.color
	stroke.Thickness = 2
	stroke.Parent = box
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.AnchorPoint = CENTER
	picture.BackgroundTransparency = 1
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromScale(0.84, 0.84)
	picture.ScaleType = Enum.ScaleType.Fit
	-- Gear art is shrunk from the sheet's size, so it's smoothed (as in the menus).
	picture.ResampleMode = Enum.ResamplerMode.Default
	picture.ZIndex = 5
	local icon = options.icon
	if icon then
		picture.Image = icon.image
		picture.ImageRectOffset = icon.offset
		picture.ImageRectSize = icon.size
	end
	picture.Parent = box
	local label: TextLabel? = nil
	if options.note then
		local noteLabel = pixelText("Note", options.note, options.noteColor or Color3.new(1, 1, 1))
		noteLabel.AnchorPoint = Vector2.new(0.5, 0)
		noteLabel.Position = UDim2.fromScale(0.5, 1.15)
		noteLabel.Size = UDim2.fromScale(3, 0.5)
		noteLabel.ZIndex = 5
		noteLabel.Parent = box
		label = noteLabel
	end

	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = box
	TweenService:Create(scale, SceneClock.tweenInfo(LOOT_POP_TIME, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local hover = position - UDim2.fromScale(0, LOOT_RISE)
	TweenService:Create(box, SceneClock.tweenInfo(LOOT_POP_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = hover,
	}):Play()

	-- Drifts up and fades where it is.
	local function fadeOut()
		local fade = SceneClock.tweenInfo(LOOT_FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(box, fade, {
			Position = hover - UDim2.fromScale(0, LOOT_RISE * 0.4),
			BackgroundTransparency = 1,
		}):Play()
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		TweenService:Create(picture, fade, { ImageTransparency = 1 }):Play()
		if label then
			TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		SceneClock.delay(LOOT_FADE_TIME, function()
			box:Destroy()
		end)
	end

	-- Jumps in an arc to `to` (a curve through a point LOOT_ARC above the higher end), shrinking.
	local function jump(to: UDim2)
		local from = box.Position
		local fromX, fromY = from.X.Scale, from.Y.Scale
		local toX, toY = to.X.Scale, to.Y.Scale
		local peakX, peakY = (fromX + toX) / 2, math.min(fromY, toY) - LOOT_ARC
		local progress = Instance.new("NumberValue")
		progress.Changed:Connect(function(t: number)
			if box.Parent == nil then
				return
			end
			local a, b, c = (1 - t) ^ 2, 2 * (1 - t) * t, t ^ 2
			box.Position = UDim2.fromScale(a * fromX + b * peakX + c * toX, a * fromY + b * peakY + c * toY)
			scale.Scale = 1 + (LOOT_JUMP_SCALE - 1) * t
		end)
		local flight = TweenService:Create(
			progress,
			SceneClock.tweenInfo(LOOT_JUMP_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ Value = 1 }
		)
		flight.Completed:Connect(function(state)
			progress:Destroy()
			if box.Parent == nil then
				return
			end
			box:Destroy()
			if state == Enum.PlaybackState.Completed and options.onArrive then
				options.onArrive()
			end
		end)
		flight:Play()
	end

	local target = options.target
	SceneClock.delay(LOOT_POP_TIME + (if target then LOOT_HOLD_TIME else LOOT_SOLD_HOLD_TIME), function()
		if box.Parent == nil then
			return
		end
		local to = if target then target() else nil
		if to then
			jump(to)
		else
			fadeOut()
		end
	end)
end

local function withoutRed(color: Color3): Color3
	local hue, saturation = color:ToHSV()
	local red = saturation >= RED_SATURATION and (hue <= RED_HUE or hue >= 1 - RED_HUE)
	return if red then SLATE else color
end

-- The whole screen flashes color (red as SLATE) and fades back, for an ultimate landing.
-- transparency is how see-through it starts (0.35 if not given).
function Effects.flash(layer: Frame, color: Color3, duration: number, transparency: number?)
	-- SETTINGS > FLASHING LIGHTS.
	if not ClientSettings.on("flashes") then
		return
	end
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.AnchorPoint = CENTER
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromScale(3, 3)
	flash.BackgroundColor3 = withoutRed(color)
	flash.BackgroundTransparency = transparency or 0.35
	flash.BorderSizePixel = 0
	flash.ZIndex = 4
	flash.Parent = layer
	TweenService:Create(flash, SceneClock.tweenInfo(duration, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
		:Play()
	SceneClock.delay(duration, function()
		flash:Destroy()
	end)
end

-- Darkens everything under the layer's effects (the background and the fighters) for hold
-- seconds, then fades back over fade seconds. The effects themselves stay bright.
function Effects.dim(layer: Frame, darkness: number, hold: number, fade: number)
	local dim = Instance.new("Frame")
	dim.Name = "Dim"
	dim.AnchorPoint = CENTER
	dim.Position = UDim2.fromScale(0.5, 0.5)
	dim.Size = UDim2.fromScale(3, 3)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1 - darkness
	dim.BorderSizePixel = 0
	-- Under the effect images (1) and the numbers (2, 3).
	dim.ZIndex = 0
	dim.Parent = layer
	local fadeInfo = SceneClock.tweenInfo(fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, hold)
	TweenService:Create(dim, fadeInfo, { BackgroundTransparency = 1 }):Play()
	SceneClock.delay(hold + fade, function()
		dim:Destroy()
	end)
end

-- A ring in color (red as SLATE) bursting out from position across the whole screen, thinning and
-- fading as it goes.
-- delay holds it back a moment, for rings following each other.
function Effects.shockwave(layer: Frame, position: UDim2, color: Color3, delay: number)
	SceneClock.delay(delay, function()
		if layer.Parent == nil then
			return
		end
		local ring = Instance.new("Frame")
		ring.Name = "Shockwave"
		ring.AnchorPoint = CENTER
		ring.Position = position
		ring.Size = UDim2.fromScale(0.02, 0.02 * ASPECT)
		ring.BackgroundTransparency = 1
		-- Over the flash (4).
		ring.ZIndex = 5
		ring.Parent = layer

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = ring

		local edge = Instance.new("UIStroke")
		edge.Color = withoutRed(color)
		edge.Thickness = layer.AbsoluteSize.Y * RING_THICKNESS
		edge.Parent = ring

		local info = SceneClock.tweenInfo(RING_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(ring, info, { Size = UDim2.fromScale(RING_SIZE, RING_SIZE * ASPECT) }):Play()
		TweenService:Create(edge, info, { Thickness = 1, Transparency = 1 }):Play()
		SceneClock.delay(RING_TIME, function()
			ring:Destroy()
		end)
	end)
end

-- A huge, tilted comic-book word (SMASH!) that slams in over position, holds, then blows up and
-- fades. Its shadow is in color. It stays on the screen however close to the edge position is.
-- A `small` one (a pet's skill) is a third the size and shows right at position.
function Effects.impactWord(layer: Frame, text: string, color: Color3, position: UDim2, small: boolean?)
	-- SETTINGS > COMIC WORDS.
	if not ClientSettings.on("comicWords") then
		return
	end
	local width, height = if small then SMALL_WORD_SIZE.X else 0.5, if small then SMALL_WORD_SIZE.Y else 0.22
	local x = math.clamp(position.X.Scale, width / 2 + 0.03, 1 - width / 2 - 0.03)
	local y = if small
		then math.clamp(position.Y.Scale, height / 2 + 0.12, 0.7)
		else math.clamp(position.Y.Scale - 0.2, 0.2, 0.45)
	local holder = Instance.new("Frame")
	holder.Name = "ImpactWord"
	holder.AnchorPoint = CENTER
	holder.Position = UDim2.fromScale(x, y)
	holder.Size = UDim2.fromScale(width, height)
	holder.BackgroundTransparency = 1
	-- Tilted one way or the other, never flat.
	local tilt = 8 + math.random() * 6
	holder.Rotation = if math.random() < 0.5 then -tilt else tilt
	holder.ZIndex = 6
	holder.Parent = layer

	local outline = layer.AbsoluteSize.Y * WORD_OUTLINE * (if small then SMALL_WORD_SIZE.Y / 0.22 else 1)
	local labels: { TextLabel } = {}
	local strokes: { UIStroke } = {}
	local function word(name: string, textColor: Color3, offset: UDim2, zIndex: number)
		local label = pixelText(name, text, textColor)
		label.Size = UDim2.fromScale(1, 1)
		label.Position = offset
		label.TextStrokeTransparency = 1
		label.ZIndex = zIndex
		label.Parent = holder
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = outline
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Parent = label
		table.insert(labels, label)
		table.insert(strokes, stroke)
	end
	word("Shadow", color, UDim2.fromScale(0.015, 0.06), 1)
	word("Word", WORD_COLOR, UDim2.fromScale(0, 0), 2)

	local scale = Instance.new("UIScale")
	scale.Scale = if small then SMALL_WORD_POP else WORD_POP
	scale.Parent = holder
	TweenService:Create(scale, SceneClock.tweenInfo(WORD_IN_TIME, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	SceneClock.delay(WORD_IN_TIME + WORD_HOLD_TIME, function()
		if holder.Parent == nil then
			return
		end
		local info = SceneClock.tweenInfo(WORD_OUT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(scale, info, { Scale = 1.4 }):Play()
		for _, label in labels do
			TweenService:Create(label, info, { TextTransparency = 1 }):Play()
		end
		for _, stroke in strokes do
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		end
	end)
	SceneClock.delay(WORD_IN_TIME + WORD_HOLD_TIME + WORD_OUT_TIME, function()
		holder:Destroy()
	end)
end

local bannerY: number? = nil

-- Where banners go while something is in their place (the tutorial's tips); nil puts them back.
function Effects.setBannerY(y: number?)
	bannerY = y
end

-- A big message in the middle of the screen, with an optional smaller line under it.
-- A new banner replaces the one showing.
function Effects.banner(layer: Frame, text: string, color: Color3, subtext: string?, centerY: number?)
	if currentBanner then
		currentBanner:Destroy()
	end

	local banner = pixelText("Banner", text, color)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, centerY or bannerY or 0.33)
	banner.Size = UDim2.fromScale(0.6, 0.11)
	banner.ZIndex = 5
	banner.Parent = layer
	currentBanner = banner

	if subtext then
		local line = pixelText("Subtext", subtext, Color3.new(1, 1, 1))
		line.AnchorPoint = Vector2.new(0.5, 0)
		line.Position = UDim2.fromScale(0.5, 1.05)
		line.Size = UDim2.fromScale(0.8, 0.45)
		line.Parent = banner
	end

	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = banner
	TweenService:Create(scale, SceneClock.tweenInfo(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	SceneClock.delay(BANNER_TIME, function()
		if currentBanner == banner then
			currentBanner = nil
		end
		banner:Destroy()
	end)
end

return Effects
