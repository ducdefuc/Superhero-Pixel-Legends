--!strict
-- Thorn Lash: the hero stays in his place with his vine arm flung out, and a lash of wood whips
-- across the screen from his fist to the enemy at the back of the line. Where it lands a big
-- crescent slash rakes the enemy, a wooden burst flares, thorny spikes stab up at its feet, wood
-- chips fly and leaves flutter down, with dust at its feet. Every piece is the hero's own art (its
-- sheet's ultimateEffects: lash, slash, burst, spikes, chips, leaves, dust) at its normal grid
-- size; a missing piece is skipped. Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

-- The canvas is 16:9: a width w is as long as a height w * ASPECT.
local ASPECT = 16 / 9
local LASH_TIME = 0.22
local SLASH_TIME = 0.4
local BURST_TIME = 0.55
local SPIKES_TIME = 0.6
local CHIPS_TIME = 0.6
-- How far the chips fly, in canvas widths and heights.
local CHIPS_DISTANCE = Vector2.new(0.07, -0.09)
local LEAVES_TIME = 1.0
local DUST_TIME = 0.8

local ThornLash = {}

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

-- Starts a tween after `delay` seconds. A tween played on a property stops any other tween on that
-- property at once, even one with a delay of its own, so a second tween on the same property has
-- to wait to be played.
local function tweenLater(
	delay: number,
	object: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	task.delay(delay, function()
		if object.Parent then
			TweenService:Create(
				object,
				TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
				goal
			):Play()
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

-- Plays it on effectLayer: the lash flies from `from` (his fist) to `center` (the target's
-- middle); `feet` is the ground under the target (canvas scale). onHit runs as the lash lands: the
-- hit shows then.
function ThornLash.play(effectLayer: Frame, pieces: Pieces, from: UDim2, center: UDim2, feet: UDim2, onHit: () -> ())
	local holder = Instance.new("Frame")
	holder.Name = "ThornLash"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	task.delay(
		LASH_TIME + math.max(SLASH_TIME, BURST_TIME, SPIKES_TIME, CHIPS_TIME, LEAVES_TIME, DUST_TIME),
		holder.Destroy,
		holder
	)

	local lash = pieces.lash
	if lash then
		-- It points right; turned to face the target.
		local offset = Vector2.new(center.X.Scale - from.X.Scale, (center.Y.Scale - from.Y.Scale) / ASPECT)
		local whip = image("Lash", lash, 3, holder)
		whip.Position = from
		whip.Rotation = math.deg(math.atan2(offset.Y, offset.X))
		tween(whip, LASH_TIME, { Position = center }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		fade(whip, 0.1, LASH_TIME)
	end

	task.delay(LASH_TIME, function()
		if holder.Parent == nil then
			return
		end
		onHit()

		local burst = pieces.burst
		if burst then
			local flare = image("Burst", burst, 1, holder)
			flare.AnchorPoint = Vector2.new(0.5, 1)
			flare.Position = feet
			grow(flare, 0.3, 1.3, 0.16, Enum.EasingStyle.Back)
			fade(flare, BURST_TIME * 0.5, BURST_TIME * 0.5)
		end

		local spikes = pieces.spikes
		if spikes then
			local thorns = image("Spikes", spikes, 2, holder)
			thorns.AnchorPoint = Vector2.new(0.5, 1)
			thorns.Position = feet
			thorns.Size = UDim2.new(spikes.size.X, UDim.new(0, 0))
			tween(thorns, 0.1, { Size = spikes.size }, Enum.EasingStyle.Back)
			fade(thorns, SPIKES_TIME * 0.4, SPIKES_TIME * 0.6)
		end

		local slash = pieces.slash
		if slash then
			local rake = image("Slash", slash, 4, holder)
			rake.Position = center
			rake.Rotation = -20
			tween(rake, SLASH_TIME, { Rotation = 20 })
			grow(rake, 0.6, 1.3, SLASH_TIME * 0.4, Enum.EasingStyle.Back)
			fade(rake, SLASH_TIME * 0.5, SLASH_TIME * 0.5)
		end

		local chips = pieces.chips
		if chips then
			local bits = image("Chips", chips, 5, holder)
			bits.Position = center
			tween(bits, CHIPS_TIME, {
				Position = center + UDim2.fromScale(CHIPS_DISTANCE.X, CHIPS_DISTANCE.Y),
				Rotation = 120,
			})
			fade(bits, CHIPS_TIME * 0.5, CHIPS_TIME * 0.5)
		end

		local leaves = pieces.leaves
		if leaves then
			-- They blow up off the target and drift down, swaying.
			local drift = image("Leaves", leaves, 5, holder)
			drift.Position = center
			tween(drift, LEAVES_TIME * 0.3, { Position = center + UDim2.fromScale(-0.02, -0.08), Rotation = -30 })
			tweenLater(
				LEAVES_TIME * 0.3,
				drift,
				LEAVES_TIME * 0.7,
				{ Position = feet + UDim2.fromScale(0.03, -0.02), Rotation = 25 },
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut
			)
			fade(drift, LEAVES_TIME * 0.4, LEAVES_TIME * 0.6)
		end

		local dust = pieces.dust
		if dust then
			local cloud = image("Dust", dust, 1, holder)
			cloud.AnchorPoint = Vector2.new(0.5, 1)
			cloud.Position = feet
			grow(cloud, 0.5, 1.5, DUST_TIME)
			fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
		end
	end)
end

return ThornLash
