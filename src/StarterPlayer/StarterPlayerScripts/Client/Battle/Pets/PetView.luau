--!strict
-- The equipped pet on the battle screen, in Codex's look (docs/PET_CONCEPTS.md, Part A): it faces
-- right at the front of the formation (the owner's, 2026-12-11), at PET_X on the lower row ahead
-- of the front hero, as tall as a hero, and switches between its two idle poses on a loop of
-- about 2 seconds, holding the first longer. Fliers hover
-- over a small shadow. Its skill's scene (a module in this folder) shows its action pose, another
-- of its poses, makes it hop, or sends it across the field and back (move).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterScene = require(script.Parent.Parent.FighterScene)

type PetSprite = SpriteSheets.PetSprite
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT
-- Where the pet stands on the battle line (0 to ARENA_WIDTH): in front of the heroes, the heroes'
-- spacing (6.5) ahead of place 1 (BattleConfig.HERO_HOME_X), as in the owner's prototype, so the
-- back of the team isn't empty when no pet is equipped (the owner's, 2026-12-11; it used to stand
-- behind the back hero). On the lower row, and the rows take turns from it: place 1 up, place 2
-- down and so on (FighterView's rowOf). tools/sprites/build.py's lineup does the same.
local PET_X = 43.5
local PET_ROW = 1
-- A hero's height on the canvas (pixelGrid.heroHeight in tools/sprites/heroes.json over the canvas
-- height): the H that pets' sizes are given in.
local HERO_HEIGHT = 180 / SpriteSheets.canvasPixels
-- Fliers: how high they hover (in H), and their slow bob.
local HOVER = 0.12
local HOVER_BOB = 0.012
local HOVER_BOB_HZ = 0.55
-- The idle loop: seconds on the first pose, then on the second.
local IDLE_FIRST = 1.3
local IDLE_SECOND = 0.7
-- A flier's shadow: its width (of the pet's), its height (in H) and how see-through it is.
local SHADOW_WIDTH = 0.65
local SHADOW_HEIGHT = 0.045
local SHADOW_TRANSPARENCY = 0.6

export type PetView = {
	petId: string,
	art: PetSprite,
	-- Its feet on the walkway (its bottom middle), the size of its body.
	root: Frame,
	-- The pet itself, raised over its feet while it hovers or hops.
	body: Frame,
	sprite: ImageLabel,
	shadow: Frame?,
	-- How tall and wide its body is, as fractions of the canvas.
	height: number,
	width: number,
	shownFrame: number,
	-- A pose the scene asked for, and until when (os.clock()) it shows.
	pose: number,
	poseUntil: number,
	-- How high a hop has it now, in canvas heights (tweened).
	lift: NumberValue,
	-- How far a skill has sent it from its place, in canvas widths (tweened; its shadow goes too).
	shift: NumberValue,
	-- Offsets the idle loop so it doesn't start on the same beat as the heroes'.
	start: number,
}

local PetView = {}

PetView.HERO_HEIGHT = HERO_HEIGHT

-- How much of the canvas an image of `pixels` takes (see FighterView: every battle image shares
-- one pixel grid).
local function onCanvas(pixels: Vector2): Vector2
	return Vector2.new(pixels.X / ASPECT, pixels.Y) / SpriteSheets.canvasPixels
end

-- Which image frame number `frame` (counting from 1) is on, and where in it.
local function frameRect(art: PetSprite, frame: number): (string, Vector2)
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	return art.images[(frame - 1) // art.perImage + 1],
		Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y)
end

local function showFrame(view: PetView, frame: number)
	if view.shownFrame == frame then
		return
	end
	view.shownFrame = frame
	local image, offset = frameRect(view.art, frame)
	view.sprite.Image = image
	view.sprite.ImageRectOffset = offset
end

-- The pet's sprite, or nil if it has no art yet.
function PetView.create(petId: string, parent: Instance): PetView?
	local art = SpriteSheets.pets[petId]
	if art == nil or art.images[1] == nil or art.images[1] == "" then
		return nil
	end
	local size = onCanvas(art.bodySize)

	local root = Instance.new("Frame")
	root.Name = "Pet"
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Size = UDim2.fromScale(size.X, size.Y)
	root.Position = UDim2.fromScale(PET_X / BattleConfig.ARENA_WIDTH, BattleLayout.ROW_FEET_Y[PET_ROW])
	root.BackgroundTransparency = 1
	-- With the lower row's fighters (FighterView's rowZIndex: the lower row is 2, the upper 1), so
	-- it draws over the front hero on the upper row.
	root.ZIndex = 2

	local shadow: Frame? = nil
	if art.flies then
		local made = Instance.new("Frame")
		made.Name = "Shadow"
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Position = UDim2.fromScale(0.5, 1)
		made.Size = UDim2.fromScale(SHADOW_WIDTH, SHADOW_HEIGHT * HERO_HEIGHT / size.Y)
		made.BackgroundColor3 = Color3.new(0, 0, 0)
		made.BackgroundTransparency = SHADOW_TRANSPARENCY
		made.BorderSizePixel = 0
		made.ZIndex = 0
		made.Parent = root
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = made
		shadow = made
	end

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = UDim2.fromScale(1, 1)
	body.BackgroundTransparency = 1
	body.ZIndex = 1
	body.Parent = root

	-- Every cell has the feet at its bottom middle, and the body box is the first idle frame (see
	-- FighterView's makeSprite).
	local sprite = Instance.new("ImageLabel")
	sprite.Name = "Sprite"
	sprite.BackgroundTransparency = 1
	sprite.Image = art.images[1]
	sprite.ImageRectSize = art.cellSize
	sprite.ResampleMode = BattleLayout.resampleMode()
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(0.5, 1)
	sprite.Size = UDim2.fromScale(art.cellSize.X / art.bodySize.X, art.cellSize.Y / art.bodySize.Y)
	sprite.Parent = body

	local lift = Instance.new("NumberValue")
	lift.Name = "Lift"
	lift.Value = 0
	lift.Parent = root
	local shift = Instance.new("NumberValue")
	shift.Name = "Shift"
	shift.Value = 0
	shift.Parent = root

	root.Parent = parent
	local view: PetView = {
		petId = petId,
		art = art,
		root = root,
		body = body,
		sprite = sprite,
		shadow = shadow,
		height = size.Y,
		width = size.X,
		shownFrame = 0,
		pose = 0,
		poseUntil = 0,
		lift = lift,
		shift = shift,
		start = os.clock() + 0.4,
	}
	PetView.animate(view, os.clock())
	return view
end

function PetView.destroy(view: PetView)
	view.root:Destroy()
end

-- How high the pet's feet are off the walkway now (canvas heights): its hover and any hop.
local function raised(view: PetView, now: number): number
	local height = view.lift.Value
	if view.art.flies then
		height += (HOVER + HOVER_BOB * math.sin(now * HOVER_BOB_HZ * math.pi * 2)) * HERO_HEIGHT
	end
	return height
end

-- Shows the right frame for the moment `now` (os.clock()) and places it over its feet. The battle
-- screen calls this every frame.
function PetView.animate(view: PetView, now: number)
	local art = view.art
	if now < view.poseUntil then
		showFrame(view, view.pose)
	else
		local beat = (now - view.start) % (IDLE_FIRST + IDLE_SECOND)
		showFrame(view, art.idle[if beat < IDLE_FIRST or #art.idle < 2 then 1 else 2])
	end
	local across = 0.5 + view.shift.Value / view.width
	view.body.Position = UDim2.fromScale(across, 1 - raised(view, now) / view.height)
	local shadow = view.shadow
	if shadow then
		shadow.Position = UDim2.fromScale(across, 1)
		-- The shadow shrinks a little as the pet bobs up.
		local up = raised(view, now) / HERO_HEIGHT
		shadow.Size =
			UDim2.fromScale(SHADOW_WIDTH * (1.15 - up), SHADOW_HEIGHT * HERO_HEIGHT / view.height * (1.15 - up))
	end
end

-- Shows sheet frame `frame` for `seconds` from now.
local function hold(view: PetView, frame: number, seconds: number)
	view.pose = frame
	view.poseUntil = os.clock() + seconds
	view.shownFrame = 0
end

-- Its action pose for `seconds`.
function PetView.act(view: PetView, seconds: number)
	hold(view, view.art.action, seconds)
end

-- Its idle pose number `index` (1 or 2) for `seconds` (Pizza Dog sits with its slice in its second).
function PetView.idlePose(view: PetView, index: number, seconds: number)
	local art = view.art
	hold(view, art.idle[math.clamp(index, 1, #art.idle)], seconds)
end

-- One of its extra poses (Jeffy's leap and belly slide) for `seconds`, or its action pose if its
-- sheet has none by that name.
function PetView.pose(view: PetView, name: string, seconds: number)
	local art = view.art
	hold(view, art.poses[name] or art.action, seconds)
end

-- A hop `height` hero heights high that lands `duration` seconds from now: up fast, slowing at the
-- top, then down faster and faster.
function PetView.hop(view: PetView, height: number, duration: number)
	local half = duration / 2
	local lift = view.lift
	TweenService:Create(lift, TweenInfo.new(half, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Value = height * HERO_HEIGHT,
	}):Play()
	task.delay(half, function()
		if lift.Parent then
			TweenService:Create(lift, TweenInfo.new(half, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Value = 0,
			}):Play()
		end
	end)
end

-- Sends it across the field, so its feet are at canvas X `x` `duration` seconds from now (its place
-- is PetView.feet). With a hop of the same duration it leaps there. It still faces right.
function PetView.move(view: PetView, x: number, duration: number, style: Enum.EasingStyle?)
	TweenService
		:Create(view.shift, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
			Value = x - view.root.Position.X.Scale,
		})
		:Play()
end

-- Where its feet are on the walkway when it's in its place, in canvas scale (a flier's shadow).
function PetView.feet(view: PetView): UDim2
	return view.root.Position
end

-- A point on the pet as it is now, `at` its widths across from its middle and heights up from its
-- feet (raised while it hovers or hops).
function PetView.on(view: PetView, at: Vector2): UDim2
	local feet = view.root.Position
	return UDim2.fromScale(
		feet.X.Scale + view.shift.Value + view.width * at.X,
		feet.Y.Scale - raised(view, os.clock()) - view.height * at.Y
	)
end

-- The pet as a FighterScene spot, where its body is now.
function PetView.spot(view: PetView): Spot
	local feet = PetView.on(view, Vector2.zero)
	return {
		center = UDim2.fromScale(feet.X.Scale, feet.Y.Scale - view.height / 2),
		feet = feet,
		width = view.width,
		height = view.height,
	}
end

-- Its skill's pieces by name, at their grid size.
function PetView.pieces(view: PetView): { [string]: Piece }
	local pieces = {}
	for name, image in view.art.skillEffects do
		if image.image ~= "" then
			local size = onCanvas(image.size)
			pieces[name] = { image = image.image, size = UDim2.fromScale(size.X, size.Y) }
		end
	end
	return pieces
end

return PetView
