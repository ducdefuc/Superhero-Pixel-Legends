--!strict
-- Seismic Slam's landing: where the hero (HeroLeap, jumping with his club over his head) slams
-- down among the enemies at the front, his club's swoosh sweeps down into the ground, the ground
-- cracks, a ring of rubble spreads over it, a white blast goes off (and an energy pillar erupts,
-- for a sheet that has one), ground spikes shoot up and sink back, rocks fly up and fall, and dust
-- rolls out. Every piece is the hero's own art (its sheet's ultimateEffects: swoosh, cracks, ring,
-- pillar, blast, spikes, rocks, dust) at its normal grid size; a missing piece is skipped. Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

export type Piece = { image: string, size: UDim2 }
-- The hero's pieces by name.
export type Pieces = { [string]: Piece }

local SWOOSH_TIME = 0.3
local CRACKS_TIME = 1.1
local RING_TIME = 0.7
local PILLAR_TIME = 0.6
-- The pillar shoots up to this many times its grid height.
local PILLAR_SCALE = 1.6
local BLAST_TIME = 0.5
local SPIKES_TIME = 0.6
local ROCKS_TIME = 0.75
-- How high the rocks fly before falling back, in canvas heights.
local ROCKS_RISE = 0.12
local DUST_TIME = 0.9

local SeismicSlam = {}

local function image(name: string, piece: Piece, zIndex: number, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = piece.image
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.AnchorPoint = Vector2.new(0.5, 1)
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

-- Plays the slam with its middle on the ground at `ground` (canvas scale). The cracks and the ring
-- go on groundLayer, under the fighters; the rest goes on effectLayer, over them.
function SeismicSlam.play(groundLayer: Frame, effectLayer: Frame, pieces: Pieces, ground: UDim2)
	local cracks = pieces.cracks
	if cracks then
		local split = image("SlamCracks", cracks, 1, groundLayer)
		split.AnchorPoint = Vector2.new(0.5, 0.5)
		split.Position = ground
		grow(split, 0.3, 1.3, 0.12, Enum.EasingStyle.Back)
		fade(split, CRACKS_TIME * 0.4, CRACKS_TIME * 0.6)
		task.delay(CRACKS_TIME, split.Destroy, split)
	end
	local ring = pieces.ring
	if ring then
		local glow = image("SlamRing", ring, 2, groundLayer)
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = ground
		grow(glow, 0.3, 1.8, RING_TIME)
		fade(glow, RING_TIME * 0.5, RING_TIME * 0.5)
		task.delay(RING_TIME, glow.Destroy, glow)
	end

	local holder = Instance.new("Frame")
	holder.Name = "SeismicSlam"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = effectLayer
	task.delay(
		math.max(SWOOSH_TIME, PILLAR_TIME, BLAST_TIME, SPIKES_TIME, ROCKS_TIME, DUST_TIME),
		holder.Destroy,
		holder
	)

	local swoosh = pieces.swoosh
	if swoosh then
		-- The club's arc, ending on the ground where it lands, just behind the slam.
		local arc = image("Swoosh", swoosh, 6, holder)
		arc.AnchorPoint = Vector2.new(1, 1)
		arc.Position = ground + UDim2.fromScale(swoosh.size.X.Scale * 0.3, 0)
		grow(arc, 0.8, 1.15, SWOOSH_TIME)
		fade(arc, SWOOSH_TIME * 0.6, SWOOSH_TIME * 0.4)
	end

	local blast = pieces.blast
	if blast then
		local flare = image("Blast", blast, 1, holder)
		flare.Position = ground
		grow(flare, 0.3, 1.5, 0.16, Enum.EasingStyle.Back)
		fade(flare, BLAST_TIME * 0.5, BLAST_TIME * 0.5)
	end

	local pillar = pieces.pillar
	if pillar then
		-- It shoots up out of the ground: its bottom stays on the ground while it grows taller.
		local beam = image("Pillar", pillar, 2, holder)
		beam.Position = ground
		beam.Size = UDim2.new(pillar.size.X, UDim.new(0, 0))
		tween(beam, PILLAR_TIME * 0.25, {
			Size = UDim2.new(pillar.size.X, UDim.new(pillar.size.Y.Scale * PILLAR_SCALE, 0)),
		}, Enum.EasingStyle.Back)
		fade(beam, PILLAR_TIME * 0.5, PILLAR_TIME * 0.5)
	end

	local spikes = pieces.spikes
	if spikes then
		-- The spikes rise out of the ground in a clipping box whose bottom is the ground, and sink back.
		local box = Instance.new("Frame")
		box.Name = "Spikes"
		box.BackgroundTransparency = 1
		box.ClipsDescendants = true
		box.AnchorPoint = Vector2.new(0.5, 1)
		box.Position = ground
		box.Size = UDim2.fromScale(spikes.size.X.Scale * 1.6, spikes.size.Y.Scale * 1.6)
		box.ZIndex = 3
		box.Parent = holder
		local row = image("Row", spikes, 1, box)
		row.AnchorPoint = Vector2.new(0, 0)
		row.Size = UDim2.fromScale(1, 1)
		row.Position = UDim2.fromScale(0, 1)
		tween(row, 0.1, { Position = UDim2.fromScale(0, 0) })
		tweenLater(SPIKES_TIME - 0.25, row, 0.25, { Position = UDim2.fromScale(0, 1) }, nil, Enum.EasingDirection.In)
	end

	local rocks = pieces.rocks
	if rocks then
		for index, side in { -1, 1 } do
			local stone = image("Rocks", rocks, 4, holder)
			stone.Position = ground
			local rise = ROCKS_TIME * 0.45
			local fall = ROCKS_TIME - rise
			local drift = side * 0.05 * index
			tween(stone, rise, {
				Position = ground + UDim2.fromScale(drift * 0.5, -ROCKS_RISE),
				Rotation = side * 90,
			})
			tweenLater(
				rise,
				stone,
				fall,
				{ Position = ground + UDim2.fromScale(drift, 0.02), Rotation = side * 180 },
				nil,
				Enum.EasingDirection.In
			)
			fade(stone, fall * 0.5, ROCKS_TIME - fall * 0.5)
		end
	end

	local dust = pieces.dust
	if dust then
		local cloud = image("Dust", dust, 5, holder)
		cloud.Position = ground + UDim2.fromScale(0, dust.size.Y.Scale * 0.2)
		grow(cloud, 0.5, 1.7, DUST_TIME)
		fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
	end
end

return SeismicSlam
