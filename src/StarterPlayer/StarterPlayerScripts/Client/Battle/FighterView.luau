--!strict
-- One fighter on the battle screen. Fighters with art (heroes, and enemies like the boss) are drawn
-- from their sprite sheet: the idle frames on a loop, the attack pose for a moment when they
-- attack, the ultimate pose while they fire their ultimate, the hit pose for a moment when they get
-- hit (sheets without those two poses skip them), and the death pose when they fall. Fighters
-- without art are colored blocks with a face on the side they look toward. The root frame stands
-- at the fighter's feet and only moves along the battle line; the "body" inside it does the lunges
-- and falls. Its status effects (StatusEffects) show as a row of icons over its HP bar; a frozen or
-- time-stopped fighter stands still, tinted.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)

type FighterInfo = BattleTypes.FighterInfo
type FighterSprite = SpriteSheets.FighterSprite

-- Sizes and places are fractions of the canvas. The canvas is 16:9, so a width w is as long as a
-- height w * ASPECT.
local ASPECT = BattleLayout.ASPECT
local BLOCK_WIDTH = 0.06
local BLOCK_HEIGHT = BLOCK_WIDTH * ASPECT
-- A boss without art is a bigger block.
local BOSS_BLOCK_SCALE = 1.5
local ROW_FEET_Y = BattleLayout.ROW_FEET_Y
-- How far a melee attack pushes the body toward its target, as a share of its width.
local LUNGE_DISTANCE = 0.35
-- Shield Charge's knockback: how far the fighter is thrown back (a share of its width), how long
-- that takes, how long it stays there, and how long it takes to get back to its place. Real seconds,
-- about as long as the stun that comes with it.
local KNOCKBACK_DISTANCE = 0.9
local KNOCKBACK_TIME = 0.15
local KNOCKBACK_HOLD = 0.55
local KNOCKBACK_RETURN_TIME = 0.4
-- HP bar and name sizes, in canvas fractions, so they're the same for every fighter.
local HP_BAR_WIDTH = 0.065
local HP_BAR_HEIGHT = 0.012
local HP_BAR_GAP = 0.008
local NAME_WIDTH = 0.16
local NAME_HEIGHT = 0.024
-- The origin icon left of the HP bar (where origins count): its height, and its gap from the bar,
-- in canvas fractions.
local ORIGIN_ICON_HEIGHT = 0.03
local ORIGIN_ICON_GAP = 0.003
-- The status icons' row over the HP bar (over the name, for fighters that show one; over the head
-- for a boss, whose HP is in the top bar): each icon's height, the gap between icons, the gap under
-- the row, and how wide the row is (room for 8), in canvas fractions. A new icon pops in from this
-- size over this long.
local STATUS_ICON_HEIGHT = 0.026
local STATUS_ICON_GAP = 0.002
local STATUS_ROW_GAP = 0.004
local STATUS_ROW_WIDTH = 0.13
local STATUS_POP_SCALE = 1.6
local STATUS_POP_TIME = 0.18
-- Idle frames per second.
local IDLE_FPS = 5
-- Seconds a fighter shows its hit pose after a hit.
local HIT_POSE_TIME = 0.2
-- Shield Wall's bubble, as a share of the fighter's height.
local SHIELD_SIZE = 1.3
-- Reactor Barrier's dome: as tall as this share of the fighter's height, and this see-through, so
-- the fighter shows under it.
local DOME_SIZE = 1.15
local DOME_TRANSPARENCY = 0.5
-- Pulse Overdrive's circle, in fighter widths across.
local BOOST_WIDTH = 1.6

local HERO_HP_COLOR = Color3.fromRGB(80, 220, 100)
local ENEMY_HP_COLOR = Color3.fromRGB(230, 70, 70)
local FACE_COLOR = Color3.fromRGB(255, 236, 205)
local BLOCK_FLASH_COLOR = Color3.new(1, 1, 1)
-- Sprites are tinted (ImageColor3 multiplies), so a hit flashes them red, a fallen hero is dimmed
-- and a webbed enemy turns pale.
local SPRITE_COLOR = Color3.new(1, 1, 1)
local SPRITE_FLASH_COLOR = Color3.fromRGB(255, 90, 90)
local FALLEN_COLOR = Color3.fromRGB(150, 150, 165)
local STUNNED_COLOR = Color3.fromRGB(190, 200, 235)
-- A frozen fighter is icy blue, a time-stopped one teal.
local FROZEN_COLOR = Color3.fromRGB(150, 215, 255)
local TIME_STOP_COLOR = Color3.fromRGB(170, 235, 225)
-- The glitch (FighterView.glitch): how many slices the body breaks into, how far they jump (body
-- widths), how far the red and cyan ghosts split off (body widths), how much of it blinks out at
-- worst, how see-through the ghosts are, and seconds between one jitter and the next.
local GLITCH_SLICES = 7
local GLITCH_SHIFT = 0.35
local GLITCH_SPLIT = 0.12
local GLITCH_VANISH = 0.8
local GLITCH_GHOST_TRANSPARENCY = 0.35
local GLITCH_STEP = 0.04
local GLITCH_RED = Color3.fromRGB(255, 50, 90)
local GLITCH_CYAN = Color3.fromRGB(40, 240, 255)
local SHIELD_COLOR = Color3.fromRGB(120, 200, 255)
local SHIELD_EDGE_COLOR = Color3.fromRGB(200, 240, 255)
local FLASH_TIME = 0.07
local DEATH_TIME = 0.35
-- A fallen enemy with art lies in its death frame this long, then fades away.
local ENEMY_LIE_TIME = 0.8
local ENEMY_FADE_TIME = 0.5

-- An effect image and how big it shows on the canvas.
export type EffectArt = { image: string, size: UDim2 }

-- What a stunned fighter shows while it can't act (FighterView.setStunned). On its own, `art` is a
-- web drawn over the fighter.
export type StunArt = {
	art: EffectArt,
	-- Web Barrage's binding: its middle place.X of the fighter's height up from its feet, place.Y
	-- of its height tall.
	place: Vector2?,
	-- Time Rift's stopped clock (the art), with this tick ring behind it.
	ring: EffectArt?,
	-- Mind Lock's brain: the art floats over the fighter's head, breathing.
	hover: boolean?,
	-- Iron Sphere's weights: the art is one steel plate, and two sit at the fighter's boots over
	-- this violet ring.
	bootRing: EffectArt?,
}

export type FighterView = {
	info: FighterInfo,
	color: Color3,
	-- How tall the fighter stands, as a fraction of the canvas height.
	height: number,
	boss: boolean,
	-- Heroes only: how their attack effect shows (see HeroDefinitions).
	attackEffect: HeroDefinitions.AttackEffect?,
	root: Frame,
	body: Frame,
	-- Blocks only.
	face: Frame?,
	outline: UIStroke?,
	-- Fighters with art only.
	art: FighterSprite?,
	sprite: ImageLabel?,
	shownFrame: number,
	-- Until when (os.clock()) each pose shows. The ultimate pose wins over the attack pose, and both
	-- over the hit pose.
	attackUntil: number,
	ultimateUntil: number,
	hitUntil: number,
	hpBar: Frame,
	hpFill: Frame,
	nameLabel: TextLabel,
	alive: boolean,
	-- Projectiles still flying at this fighter. If it dies meanwhile, it falls when the last one lands.
	incoming: number,
	dying: boolean,
	deathTweens: { Tween },
	-- Stunned: frozen in place and pale, with its stun art (a web, a clock...) on it.
	stunned: boolean,
	-- Takes the stun art away; `again` when the fighter is stunned again straight after.
	stunEnd: ((again: boolean) -> ())?,
	-- Its status effects' icons (by effect), in the row over its HP bar.
	statusRow: Frame,
	statusIcons: { [string]: ImageLabel },
	shield: GuiObject?,
	-- The team boost's art under its feet: Radiant Aegis's glowing circle, or Pulse Overdrive's hex
	-- tile, with Pulse Overdrive's power meter over its head.
	boost: GuiObject?,
	boostMeter: ImageLabel?,
	-- Trickster's Mirage's copy of it, and how many attacks that copy has taken (so a new miss
	-- restarts the copy's reaction).
	decoy: ImageLabel?,
	decoyMisses: number,
	-- Force Bubbles' shell round it.
	bubble: ImageLabel?,
	-- Field Orders' receiver at its shoulder, and until when (os.clock()) an attack's sweep shows on it.
	receiver: Frame?,
	receiverPingUntil: number,
	-- The opponent the fighter last dashed at, and that opponent's row (rowOf): a dash
	-- takes the fighter over to the opponent's row, and the way back brings it home to its own.
	towardId: number?,
	towardRow: number?,
}

local FighterView = {}

local function nameAndColor(info: FighterInfo): (string, Color3)
	if info.side == "Hero" then
		local definition = HeroDefinitions[info.defId]
		return definition.name, definition.color
	end
	local definition = EnemyDefinitions[info.defId]
	return definition.name, definition.color
end

local function originOf(info: FighterInfo): Origins.Origin?
	if info.side == "Hero" then
		return HeroDefinitions[info.defId].origin
	end
	return EnemyDefinitions[info.defId].origin
end

local function fighterArt(info: FighterInfo): FighterSprite?
	local sheets = if info.side == "Hero" then SpriteSheets.heroes else SpriteSheets.enemies
	local art = sheets[info.defId]
	if art == nil or art.images[1] == "" then
		return nil
	end
	return art
end

-- Whether this fighter is a boss (big HP bar at the top of the screen instead of its own).
function FighterView.isBoss(info: FighterInfo): boolean
	return info.side == "Enemy" and EnemyDefinitions[info.defId].boss == true
end

-- How much of the canvas an image of `pixels` takes (width and height, as canvas fractions). Every
-- battle image is drawn on one shared pixel grid, so showing them all at this scale makes their
-- pixels the same size on screen.
local function onCanvas(pixels: Vector2): Vector2
	return Vector2.new(pixels.X / ASPECT, pixels.Y) / SpriteSheets.canvasPixels
end

-- A battle image (an effect, or one of an ultimate's pieces) at `scale` times its normal size, or
-- nil if it wasn't uploaded.
function FighterView.imageArt(image: SpriteSheets.Image, scale: number): EffectArt?
	if image.image == "" then
		return nil
	end
	local size = onCanvas(image.size) * scale
	return { image = image.image, size = UDim2.fromScale(size.X, size.Y) }
end

-- A sheet's attack effect at `scale` times its normal size, or nil if it wasn't uploaded.
function FighterView.effectArt(art: FighterSprite, scale: number): EffectArt?
	return FighterView.imageArt(art.effect, scale)
end

-- The fighter's ultimate effect pieces by name (see SpriteSheets), at their normal size. Empty for
-- fighters without any.
function FighterView.ultimatePieces(view: FighterView): { [string]: EffectArt }
	local pieces = {}
	local art = view.art
	if art then
		for name, image in art.ultimateEffects do
			pieces[name] = FighterView.imageArt(image, 1)
		end
	end
	return pieces
end

-- A fighter's row (ROW_FEET_Y: 1 is the lower one, nearer the camera). Both teams' places take
-- turns from the upper row, their first on it, as in the owner's prototype (2026-12-11): the heroes'
-- pet stands in front of place 1 on the lower row (PetView), so the heroes' line takes turns from
-- the pet on.
local function rowOf(info: FighterInfo): number
	return info.slot % #ROW_FEET_Y + 1
end

local function rowFeetY(row: number): number
	return ROW_FEET_Y[row]
end

-- The front row draws over the back row.
local function rowZIndex(row: number): number
	return #ROW_FEET_Y + 1 - row
end

local function hpShare(hp: number, maxHp: number): number
	return math.clamp(hp / maxHp, 0, 1)
end

-- Which image frame number `frame` (counting from 1) is on, and where in it.
local function frameRect(art: FighterSprite, frame: number): (string, Vector2)
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	return art.images[(frame - 1) // art.perImage + 1],
		Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y)
end

-- Shows frame number `frame` (counting from 1) of a sprite fighter's sheet.
local function showFrame(view: FighterView, frame: number)
	local sprite, art = view.sprite, view.art
	if sprite == nil or art == nil or view.shownFrame == frame then
		return
	end
	view.shownFrame = frame
	local image, offset = frameRect(art, frame)
	sprite.Image = image
	sprite.ImageRectOffset = offset
end

local function makeSprite(art: FighterSprite, body: Frame): ImageLabel
	local sprite = Instance.new("ImageLabel")
	sprite.Name = "Sprite"
	sprite.BackgroundTransparency = 1
	sprite.Image = art.images[1]
	sprite.ImageRectSize = art.cellSize
	sprite.ResampleMode = BattleLayout.resampleMode()
	-- Every cell has the feet at its bottom middle, and the body box is the first idle frame, so
	-- sizing the cell against the body box keeps every frame at the same scale and spot.
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(0.5, 1)
	sprite.Size = UDim2.fromScale(art.cellSize.X / art.bodySize.X, art.cellSize.Y / art.bodySize.Y)
	sprite.Parent = body
	return sprite
end

-- showOrigin: origins count in this battle, so the fighter's origin shows left of its HP bar.
function FighterView.create(info: FighterInfo, parent: Instance, showOrigin: boolean): FighterView
	local name, color = nameAndColor(info)
	local art = fighterArt(info)
	local boss = FighterView.isBoss(info)
	local facesRight = info.side == "Hero"

	local width, height = BLOCK_WIDTH, BLOCK_HEIGHT
	if art then
		local size = onCanvas(art.bodySize)
		width, height = size.X, size.Y
	elseif boss then
		width, height = width * BOSS_BLOCK_SCALE, height * BOSS_BLOCK_SCALE
	end

	local root = Instance.new("Frame")
	root.Name = `Fighter{info.id}`
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Size = UDim2.fromScale(width, height)
	root.Position = UDim2.fromScale(info.x / BattleConfig.ARENA_WIDTH, rowFeetY(rowOf(info)))
	root.BackgroundTransparency = 1
	root.ZIndex = rowZIndex(rowOf(info))

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Size = UDim2.fromScale(1, 1)
	body.BorderSizePixel = 0
	body.Parent = root

	local face: Frame? = nil
	local outline: UIStroke? = nil
	local sprite: ImageLabel? = nil
	if art then
		body.BackgroundTransparency = 1
		sprite = makeSprite(art, body)
	else
		body.BackgroundColor3 = color

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Parent = body
		outline = stroke

		local faceFrame = Instance.new("Frame")
		faceFrame.Name = "Face"
		faceFrame.AnchorPoint = Vector2.new(if facesRight then 1 else 0, 0)
		faceFrame.Position = UDim2.fromScale(if facesRight then 1 else 0, 0.18)
		faceFrame.Size = UDim2.fromScale(0.45, 0.18)
		faceFrame.BackgroundColor3 = FACE_COLOR
		faceFrame.BorderSizePixel = 0
		faceFrame.Parent = body
		face = faceFrame
	end

	local hpBar = Instance.new("Frame")
	hpBar.Name = "HpBar"
	hpBar.AnchorPoint = Vector2.new(0.5, 1)
	hpBar.Position = UDim2.fromScale(0.5, -HP_BAR_GAP / height)
	hpBar.Size = UDim2.fromScale(HP_BAR_WIDTH / width, HP_BAR_HEIGHT / height)
	hpBar.BackgroundColor3 = Color3.fromRGB(30, 20, 40)
	hpBar.BorderSizePixel = 0
	-- A boss's HP shows in the big bar at the top of the screen.
	hpBar.Visible = not boss
	hpBar.Parent = root

	local hpFill = Instance.new("Frame")
	hpFill.Name = "Fill"
	hpFill.Size = UDim2.fromScale(hpShare(info.hp, info.maxHp), 1)
	hpFill.BackgroundColor3 = if info.side == "Hero" then HERO_HP_COLOR else ENEMY_HP_COLOR
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBar

	-- On the bar, so it moves and hides with it.
	local origin = originOf(info)
	if showOrigin and origin then
		local originIcon = Instance.new("ImageLabel")
		originIcon.Name = "Origin"
		originIcon.BackgroundTransparency = 1
		originIcon.Image = UiIcons.Origins[origin]
		originIcon.ResampleMode = Enum.ResamplerMode.Pixelated
		originIcon.AnchorPoint = Vector2.new(1, 0.5)
		originIcon.Position = UDim2.fromScale(-ORIGIN_ICON_GAP / HP_BAR_WIDTH, 0.5)
		originIcon.Size =
			UDim2.fromScale(ORIGIN_ICON_HEIGHT / ASPECT / HP_BAR_WIDTH, ORIGIN_ICON_HEIGHT / HP_BAR_HEIGHT)
		originIcon.Parent = hpBar
	end

	-- Over the HP bar, or over the name when it shows, or over the head for a boss (no bar).
	local showsName = art == nil and not boss
	local overHead = if boss
		then STATUS_ROW_GAP
		elseif showsName then HP_BAR_GAP * 1.5 + HP_BAR_HEIGHT + NAME_HEIGHT + STATUS_ROW_GAP
		else HP_BAR_GAP + HP_BAR_HEIGHT + STATUS_ROW_GAP
	local statusRow = Instance.new("Frame")
	statusRow.Name = "Statuses"
	statusRow.AnchorPoint = Vector2.new(0.5, 1)
	statusRow.Position = UDim2.fromScale(0.5, -overHead / height)
	statusRow.Size = UDim2.fromScale(STATUS_ROW_WIDTH / width, STATUS_ICON_HEIGHT / height)
	statusRow.BackgroundTransparency = 1
	statusRow.ZIndex = 6
	statusRow.Parent = root
	local statusLayout = Instance.new("UIListLayout")
	statusLayout.FillDirection = Enum.FillDirection.Horizontal
	statusLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	statusLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	statusLayout.SortOrder = Enum.SortOrder.LayoutOrder
	statusLayout.Padding = UDim.new(STATUS_ICON_GAP / STATUS_ROW_WIDTH, 0)
	statusLayout.Parent = statusRow

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.fromScale(0.5, -(HP_BAR_GAP * 1.5 + HP_BAR_HEIGHT) / height)
	nameLabel.Size = UDim2.fromScale(NAME_WIDTH / width, NAME_HEIGHT / height)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.Arcade
	nameLabel.Text = string.upper(name)
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0
	-- Fighters with art are recognizable without it, and names of fighters standing close together
	-- overlap.
	nameLabel.Visible = showsName
	nameLabel.Parent = root

	root.Parent = parent

	local view: FighterView = {
		info = table.clone(info),
		color = color,
		height = height,
		boss = boss,
		attackEffect = if info.side == "Hero" then HeroDefinitions[info.defId].attackEffect else nil,
		root = root,
		body = body,
		face = face,
		outline = outline,
		art = art,
		sprite = sprite,
		shownFrame = 0,
		attackUntil = 0,
		ultimateUntil = 0,
		hitUntil = 0,
		hpBar = hpBar,
		hpFill = hpFill,
		nameLabel = nameLabel,
		alive = info.hp > 0,
		incoming = 0,
		dying = false,
		deathTweens = {},
		stunned = false,
		stunEnd = nil,
		statusRow = statusRow,
		statusIcons = {},
		shield = nil,
		boost = nil,
		boostMeter = nil,
		decoy = nil,
		decoyMisses = 0,
		bubble = nil,
		receiver = nil,
		receiverPingUntil = 0,
		towardId = nil,
		towardRow = nil,
	}
	for _, effect in info.statuses or {} do
		FighterView.setStatus(view, effect, true)
	end
	if view.alive then
		FighterView.animate(view, os.clock())
	elseif art and info.side == "Hero" then
		FighterView.die(view)
	else
		root.Visible = false
	end
	return view
end

-- Shows the right sprite frame for the moment `now` (os.clock()). The battle screen calls this
-- every frame; it does nothing for blocks, and a webbed fighter stays frozen.
function FighterView.animate(view: FighterView, now: number)
	local art = view.art
	if art == nil or not view.alive or view.stunned or FighterView.isHeld(view) then
		return
	end
	local ultimate, hit = art.ultimate, art.hit
	if ultimate and now < view.ultimateUntil then
		showFrame(view, ultimate)
	elseif now < view.attackUntil or now < view.ultimateUntil then
		showFrame(view, art.attack)
	elseif hit and now < view.hitUntil then
		showFrame(view, hit)
	else
		-- Offset by id so fighters don't all bob in step.
		local step = math.floor(now * IDLE_FPS) + view.info.id
		showFrame(view, art.idle[step % #art.idle + 1])
	end
end

-- Shows the attack pose for `duration` seconds.
function FighterView.attack(view: FighterView, duration: number)
	view.attackUntil = math.max(view.attackUntil, os.clock() + duration)
end

-- Shows the ultimate pose for `duration` seconds (the attack pose on sheets without one).
function FighterView.ultimatePose(view: FighterView, duration: number)
	view.ultimateUntil = math.max(view.ultimateUntil, os.clock() + duration)
end

-- One of the fighter's poses as its own picture: the sheet, which cell of it, and how big the cell
-- shows on the canvas. "Idle" is the first idle pose; "Ultimate" is the attack pose on sheets
-- without one. Nil for fighters without art.
function FighterView.poseImage(
	view: FighterView,
	pose: "Idle" | "Attack" | "Ultimate"
): { image: string, rectOffset: Vector2, rectSize: Vector2, size: UDim2 }?
	local art = view.art
	if art == nil then
		return nil
	end
	local frame = if pose == "Idle"
		then art.idle[1]
		elseif pose == "Attack" then art.attack
		else art.ultimate or art.attack
	local cell = art.cellSize
	local size = onCanvas(cell)
	local image, offset = frameRect(art, frame)
	return {
		image = image,
		rectOffset = offset,
		rectSize = cell,
		size = UDim2.fromScale(size.X, size.Y),
	}
end

-- Hides the fighter's body (its HP bar stays), for an ultimate that flies a copy of it to the
-- enemies and back.
function FighterView.setHidden(view: FighterView, hidden: boolean)
	view.body.Visible = not hidden
end

-- Fades the fighter's picture to `transparency` (1 is invisible) over `duration`, for an ultimate
-- where the hero vanishes (Unseen Frenzy). Blocks don't fade.
function FighterView.fade(view: FighterView, transparency: number, duration: number)
	local sprite = view.sprite
	if sprite == nil then
		return
	end
	TweenService:Create(sprite, TweenInfo.new(duration), { ImageTransparency = transparency }):Play()
end

-- The fighter's attack effect image at `scale` times its normal size (1 if left out), or nil for
-- fighters without one.
function FighterView.effect(view: FighterView, scale: number?): EffectArt?
	local art = view.art
	if art == nil then
		return nil
	end
	return FighterView.effectArt(art, scale or 1)
end

-- A ranged hero's burst on the target when the shot lands, or nil for fighters without one.
function FighterView.hitEffect(view: FighterView): EffectArt?
	local hit = if view.art then view.art.hitEffect else nil
	if hit == nil then
		return nil
	end
	return FighterView.imageArt(hit, 1)
end

-- Where the fighter's feet are, in canvas scale.
function FighterView.feet(view: FighterView): UDim2
	return view.root.Position
end

-- The middle of the fighter, in canvas scale. Hits land here.
function FighterView.center(view: FighterView): UDim2
	local position = view.root.Position
	return UDim2.fromScale(position.X.Scale, position.Y.Scale - view.height / 2)
end

-- The fighter's front edge at chest height, in canvas scale. Projectiles start here.
function FighterView.front(view: FighterView): UDim2
	local position = view.root.Position
	local halfWidth = view.root.Size.X.Scale / 2
	local x = position.X.Scale + if view.info.side == "Hero" then halfWidth else -halfWidth
	return UDim2.fromScale(x, position.Y.Scale - view.height * 0.6)
end

function FighterView.arenaX(view: FighterView): number
	return view.root.Position.X.Scale * BattleConfig.ARENA_WIDTH
end

-- Moves the fighter to x on the battle line. For a dash (or the way back from one), `towardId` is
-- the opponent it's aimed at, `toward` that opponent's view if it's still on the screen, and
-- `closeness` how far along the dash it is (0 at its own place, 1 where it strikes): it moves that
-- far from its own row over to the opponent's, so it goes at the opponent diagonally. It's drawn with
-- whichever row it's closer to.
function FighterView.moveTo(
	view: FighterView,
	x: number,
	duration: number,
	towardId: number?,
	toward: FighterView?,
	closeness: number?
)
	if not view.alive then
		return
	end
	view.info.x = x
	local row = rowOf(view.info)
	local y = rowFeetY(row)
	local zIndex = rowZIndex(row)
	if towardId and closeness then
		if toward then
			view.towardRow = rowOf(toward.info)
		elseif view.towardId ~= towardId then
			-- An opponent that's gone from the screen and wasn't known yet: stay in the own row.
			view.towardRow = nil
		end
		view.towardId = towardId
		local towardRow = view.towardRow
		if towardRow then
			y += (rowFeetY(towardRow) - y) * closeness
			if closeness > 0.5 then
				zIndex = rowZIndex(towardRow)
			end
		end
	end
	view.root.ZIndex = zIndex
	local goal = { Position = UDim2.fromScale(x / BattleConfig.ARENA_WIDTH, y) }
	TweenService:Create(view.root, TweenInfo.new(duration, Enum.EasingStyle.Linear), goal):Play()
end

-- A quick push toward the target and back, for melee attacks.
function FighterView.lunge(view: FighterView, towardX: number, duration: number)
	local direction = if towardX >= FighterView.arenaX(view) then 1 else -1
	local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	TweenService:Create(view.body, tweenInfo, { Position = UDim2.fromScale(LUNGE_DISTANCE * direction, 0) }):Play()
end

-- Shield Charge: the fighter (its body and HP bar) is thrown back, away from the hit, stays there a
-- moment and slides back to its place. Only the picture moves: the battle keeps the fighter in its
-- place, stunned meanwhile. `direction` is 1 to throw it right, -1 left.
function FighterView.knockBack(view: FighterView, direction: number)
	if not view.alive then
		return
	end
	local away = KNOCKBACK_DISTANCE * direction
	local hpBar = view.hpBar
	local barHome = UDim2.fromScale(0.5, hpBar.Position.Y.Scale)
	local out = TweenInfo.new(KNOCKBACK_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(view.body, out, { Position = UDim2.fromScale(away, 0) }):Play()
	TweenService:Create(hpBar, out, { Position = barHome + UDim2.fromScale(away, 0) }):Play()
	task.delay(KNOCKBACK_TIME + KNOCKBACK_HOLD, function()
		-- A fighter that fell meanwhile falls where it is.
		if not view.alive then
			return
		end
		local back = TweenInfo.new(KNOCKBACK_RETURN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		TweenService:Create(view.body, back, { Position = UDim2.fromScale(0, 0) }):Play()
		TweenService:Create(hpBar, back, { Position = barHome }):Play()
	end)
end

local function setHp(view: FighterView, hp: number)
	view.info.hp = hp
	local goal = { Size = UDim2.fromScale(hpShare(hp, view.info.maxHp), 1) }
	TweenService:Create(view.hpFill, TweenInfo.new(0.12), goal):Play()
end

-- The fighter's normal color, after a flash.
local function restoreColor(view: FighterView)
	local sprite = view.sprite
	if sprite then
		-- Frozen and time-stopped show over a stun (a Time stop shows the stun art too).
		sprite.ImageColor3 = if not view.alive
			then FALLEN_COLOR
			elseif view.statusIcons.Freeze then FROZEN_COLOR
			elseif view.statusIcons.TimeStop then TIME_STOP_COLOR
			elseif view.stunned then STUNNED_COLOR
			else SPRITE_COLOR
	else
		view.body.BackgroundColor3 = view.color
	end
end

function FighterView.takeHit(view: FighterView, hpAfter: number)
	-- Hits can land out of order (projectiles take time), so HP only goes down here.
	setHp(view, math.min(hpAfter, view.info.hp))
	local sprite = view.sprite
	if sprite then
		view.hitUntil = os.clock() + HIT_POSE_TIME
		sprite.ImageColor3 = SPRITE_FLASH_COLOR
	else
		view.body.BackgroundColor3 = BLOCK_FLASH_COLOR
	end
	task.delay(FLASH_TIME, restoreColor, view)
end

function FighterView.heal(view: FighterView, hp: number)
	setHp(view, hp)
end

-- `heights` of the fighter's heights across, in widths of its root.
local function across(view: FighterView, heights: number): number
	return heights * view.height / ASPECT / view.root.Size.X.Scale
end

-- Pulse Overdrive (designed by Codex, batch 6): a hex tile lit under the fighter's boots, slowly
-- brightening and dimming, and a three-cell power meter over its head while the boost lasts. Sizes
-- are in the fighter's heights.
local TILE_SIZE = Vector2.new(1.05, 0.23)
local TILE_DIM = 0.45
local TILE_LIT = 0.15
local TILE_CYCLE = 0.9
local METER_SIZE = Vector2.new(0.67, 0.29)
-- The meter's middle rises from this high over the feet to this high.
local METER_FROM = 0.82
local METER_UP = 1.24
local METER_TRANSPARENCY = 0.15
-- The glint that crosses the meter when the fighter deals boosted damage.
local METER_GLINT = 0.28
-- Elastic Wall's brace (designed by Codex, batch 6): a see-through crescent standing in front of the
-- fighter, its middle this far forward and this high, this tall and wide, flexing at the top.
local BRACE_FORWARD = 0.46
local BRACE_UP = 0.56
local BRACE_SIZE = Vector2.new(0.39, 1.08)
local BRACE_TRANSPARENCY = 0.3
local BRACE_FLEX = 2
-- A blocked hit presses it this far back toward the fighter, and the glint at the contact is this tall.
local BRACE_PRESS = 0.12
local BRACE_GLINT = 0.24

-- Pulse Overdrive's tile (`tile`) and meter (`meter`) on the fighter while `on`.
local function setOverdrive(view: FighterView, on: boolean, tile: EffectArt?, meter: EffectArt?)
	local boost, gauge = view.boost, view.boostMeter
	if on and boost == nil and view.alive and tile and meter then
		local floor = Instance.new("ImageLabel")
		floor.Name = "Boost"
		floor.BackgroundTransparency = 1
		floor.Image = tile.image
		floor.ImageTransparency = TILE_DIM
		floor.ResampleMode = BattleLayout.resampleMode()
		floor.AnchorPoint = Vector2.new(0.5, 0.5)
		floor.Position = UDim2.fromScale(0.5, 1)
		floor.Size = UDim2.fromScale(across(view, TILE_SIZE.X), TILE_SIZE.Y)
		-- Under the fighter's picture.
		floor.ZIndex = 0
		floor.Parent = view.root
		view.boost = floor
		TweenService:Create(
			floor,
			TweenInfo.new(TILE_CYCLE / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ ImageTransparency = TILE_LIT }
		):Play()
		local label = Instance.new("ImageLabel")
		label.Name = "BoostMeter"
		label.BackgroundTransparency = 1
		label.Image = meter.image
		label.ImageTransparency = METER_TRANSPARENCY
		label.ResampleMode = BattleLayout.resampleMode()
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 1 - METER_FROM)
		label.Size = UDim2.fromScale(across(view, METER_SIZE.X), METER_SIZE.Y)
		label.ZIndex = 3
		label.Parent = view.root
		view.boostMeter = label
		TweenService:Create(label, TweenInfo.new(0.16, Enum.EasingStyle.Back), {
			Position = UDim2.fromScale(0.5, 1 - METER_UP),
		}):Play()
	elseif not on and boost then
		view.boost = nil
		view.boostMeter = nil
		TweenService:Create(boost, TweenInfo.new(0.2), { ImageTransparency = 1 }):Play()
		task.delay(0.2, boost.Destroy, boost)
		if gauge then
			-- The meter flattens and goes out.
			TweenService:Create(gauge, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = UDim2.fromScale(gauge.Size.X.Scale, 0),
				ImageTransparency = 1,
			}):Play()
			task.delay(0.2, gauge.Destroy, gauge)
		end
	end
end

-- The fighter dealt boosted damage: its meter flares and a glint (`glint`, the hero's art) crosses
-- it from the smallest cell to the largest.
function FighterView.pingBoost(view: FighterView, glint: EffectArt?)
	local gauge = view.boostMeter
	if gauge == nil then
		return
	end
	gauge.ImageTransparency = 0
	TweenService:Create(gauge, TweenInfo.new(0.16), { ImageTransparency = METER_TRANSPARENCY }):Play()
	if glint then
		local half = gauge.Size.X.Scale * 0.4
		local spark = Instance.new("ImageLabel")
		spark.Name = "MeterGlint"
		spark.BackgroundTransparency = 1
		spark.Image = glint.image
		spark.ResampleMode = BattleLayout.resampleMode()
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		local tall = METER_GLINT
		spark.Size = UDim2.fromScale(across(view, tall * glint.size.X.Scale / glint.size.Y.Scale * ASPECT), tall)
		spark.Position = gauge.Position + UDim2.fromScale(half, 0)
		spark.ZIndex = 4
		spark.Parent = view.root
		TweenService:Create(spark, TweenInfo.new(0.16, Enum.EasingStyle.Linear), {
			Position = gauge.Position - UDim2.fromScale(half, 0),
			ImageTransparency = 0.6,
		}):Play()
		task.delay(0.16, spark.Destroy, spark)
	end
end

local function braceHome(view: FighterView): UDim2
	-- Its bottom tip: the brace folds and flexes about it.
	return UDim2.fromScale(0.5 + across(view, BRACE_FORWARD), 1 - (BRACE_UP - BRACE_SIZE.Y / 2))
end

-- Elastic Wall's brace (`rim`, the hero's art) in front of the fighter while `on`: it springs up
-- from a line, then flexes at the top; when it ends it folds down to its lower tip and fades.
local function setBrace(view: FighterView, on: boolean, rim: EffectArt?)
	local shield = view.shield
	if on and shield == nil and view.alive and rim then
		local label = Instance.new("ImageLabel")
		label.Name = "Shield"
		label.BackgroundTransparency = 1
		label.Image = rim.image
		label.ImageTransparency = BRACE_TRANSPARENCY
		label.ResampleMode = BattleLayout.resampleMode()
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = braceHome(view)
		local full = UDim2.fromScale(across(view, BRACE_SIZE.X), BRACE_SIZE.Y)
		label.Size = UDim2.fromScale(full.X.Scale * 0.25, BRACE_SIZE.Y)
		label.Rotation = 6
		label.ZIndex = 3
		label:SetAttribute("Brace", true)
		label.Parent = view.root
		view.shield = label
		TweenService:Create(label, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = full, Rotation = 0 }):Play()
		task.delay(0.18, function()
			if view.shield == label then
				TweenService:Create(
					label,
					TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Rotation = BRACE_FLEX }
				):Play()
			end
		end)
	elseif not on and shield then
		view.shield = nil
		TweenService:Create(shield, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromScale(shield.Size.X.Scale, 0.08),
			ImageTransparency = 1,
		}):Play()
		task.delay(0.2, shield.Destroy, shield)
	end
end

-- The brace takes a hit: it presses back toward the fighter, flashes (`glint`, the hero's art) at
-- the contact and springs back.
function FighterView.pressBrace(view: FighterView, glint: EffectArt?)
	local brace = view.shield
	if brace == nil or not brace:GetAttribute("Brace") or not brace:IsA("ImageLabel") then
		return
	end
	local home = braceHome(view)
	local full = UDim2.fromScale(across(view, BRACE_SIZE.X), BRACE_SIZE.Y)
	brace.ImageTransparency = 0
	TweenService:Create(brace, TweenInfo.new(0.05, Enum.EasingStyle.Quad), {
		Position = home - UDim2.fromScale(across(view, BRACE_PRESS), 0),
		Size = UDim2.fromScale(full.X.Scale * 0.7, full.Y.Scale),
	}):Play()
	task.delay(0.05, function()
		if view.shield == brace then
			TweenService:Create(brace, TweenInfo.new(0.12, Enum.EasingStyle.Back), {
				Position = home,
				Size = full,
				ImageTransparency = BRACE_TRANSPARENCY,
			}):Play()
		end
	end)
	if glint then
		local spark = Instance.new("ImageLabel")
		spark.Name = "BraceGlint"
		spark.BackgroundTransparency = 1
		spark.Image = glint.image
		spark.ResampleMode = BattleLayout.resampleMode()
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Size = UDim2.fromScale(across(view, BRACE_GLINT), BRACE_GLINT)
		spark.Position = UDim2.fromScale(0.5 + across(view, BRACE_FORWARD + 0.08), 1 - BRACE_UP)
		spark.ZIndex = 4
		spark.Parent = view.root
		TweenService:Create(spark, TweenInfo.new(0.18), { ImageTransparency = 1 }):Play()
		task.delay(0.18, spark.Destroy, spark)
	end
end

-- Shield Wall: a see-through bubble around the fighter while it lasts. With `dome` (Reactor
-- Barrier's art) the fighter stands under that dome instead, `transparency` see-through
-- (DOME_TRANSPARENCY if left out; a pale dome needs more, or it hides the fighter). With `brace`,
-- `dome` is Elastic Wall's crescent, drawn as a brace in front of the fighter (setBrace).
function FighterView.setShield(view: FighterView, on: boolean, dome: EffectArt?, transparency: number?, brace: boolean?)
	local shield = view.shield
	if brace or (not on and shield and shield:GetAttribute("Brace")) then
		setBrace(view, on, dome)
	elseif on and shield == nil and view.alive and dome then
		local cover = Instance.new("ImageLabel")
		cover.Name = "Shield"
		cover.BackgroundTransparency = 1
		cover.Image = dome.image
		cover.ImageTransparency = transparency or DOME_TRANSPARENCY
		cover.ResampleMode = BattleLayout.resampleMode()
		cover.AnchorPoint = Vector2.new(0.5, 1)
		cover.Position = UDim2.fromScale(0.5, 1)
		-- The dome's own shape, scaled to DOME_SIZE times the fighter's height.
		local scale = view.height * DOME_SIZE / dome.size.Y.Scale
		cover.Size = UDim2.fromScale(dome.size.X.Scale * scale / view.root.Size.X.Scale, DOME_SIZE)
		cover.ZIndex = 2
		cover.Parent = view.root
		view.shield = cover
		local pop = Instance.new("UIScale")
		pop.Scale = 0.3
		pop.Parent = cover
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif on and shield == nil and view.alive then
		local bubble = Instance.new("Frame")
		bubble.Name = "Shield"
		bubble.AnchorPoint = Vector2.new(0.5, 0.5)
		bubble.Position = UDim2.fromScale(0.5, 0.5)
		-- Round on screen: the same length across as up, in canvas terms.
		local wide = view.height * SHIELD_SIZE / ASPECT
		bubble.Size = UDim2.fromScale(wide / view.root.Size.X.Scale, SHIELD_SIZE)
		bubble.BackgroundColor3 = SHIELD_COLOR
		bubble.BackgroundTransparency = 0.7
		bubble.ZIndex = 2
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = bubble
		local edge = Instance.new("UIStroke")
		edge.Color = SHIELD_EDGE_COLOR
		edge.Thickness = 2
		edge.Parent = bubble
		bubble.Parent = view.root
		view.shield = bubble
		local pop = Instance.new("UIScale")
		pop.Scale = 0.3
		pop.Parent = bubble
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif not on and shield then
		shield:Destroy()
		view.shield = nil
	end
end

-- A team boost: a glowing circle (`aura`, the hero's art: Radiant Aegis's glyph) under the
-- fighter's feet while it lasts, BOOST_WIDTH times as wide as the fighter, pulsing. With `meter`,
-- it's Pulse Overdrive's hex tile and power meter instead (setOverdrive).
function FighterView.setBoost(view: FighterView, on: boolean, aura: EffectArt?, meter: EffectArt?)
	local boost = view.boost
	if meter or (not on and view.boostMeter) then
		setOverdrive(view, on, aura, meter)
	elseif on and boost == nil and view.alive and aura then
		local circle = Instance.new("ImageLabel")
		circle.Name = "Boost"
		circle.BackgroundTransparency = 1
		circle.Image = aura.image
		circle.ResampleMode = BattleLayout.resampleMode()
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 1)
		-- Its own shape, BOOST_WIDTH fighter widths across.
		local height = aura.size.Y.Scale / aura.size.X.Scale * view.root.Size.X.Scale * BOOST_WIDTH
		circle.Size = UDim2.fromScale(BOOST_WIDTH, height / view.root.Size.Y.Scale)
		circle.ImageTransparency = 0.2
		-- Under the fighter's picture.
		circle.ZIndex = 0
		circle.Parent = view.root
		view.boost = circle
		local pulse = Instance.new("UIScale")
		pulse.Scale = 0.3
		pulse.Parent = circle
		TweenService:Create(pulse, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(0.3, function()
			if pulse.Parent then
				TweenService:Create(
					pulse,
					TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Scale = 0.85 }
				):Play()
			end
		end)
	elseif not on and boost then
		boost:Destroy()
		view.boost = nil
	end
end

-- Trickster's Mirage's decoy (designed by Codex, batch 5): a pale green copy of the fighter's idle
-- pose stands just in front of it and a little higher, behind it, swaying slowly, while the mirage
-- lasts. Sizes are in the fighter's heights.
local DECOY_SIZE = 0.92
local DECOY_FORWARD = 0.38
local DECOY_UP = 0.12
local DECOY_SWAY = 0.04
local DECOY_TRANSPARENCY = 0.55
local DECOY_COLOR = Color3.fromRGB(140, 255, 160)
-- A miss: the decoy slips this far toward the attacker, folds away and forms again.
local DECOY_SLIP = 0.18
local DECOY_FOLD_TIME = 0.16
local DECOY_FORM_TIME = 0.14
-- Force Bubbles' shell: this tall, its middle this high, this see-through, breathing by this much.
local SHELL_SIZE = 1.16
local SHELL_UP = 0.53
local SHELL_TRANSPARENCY = 0.35
local SHELL_BREATHE = 0.03
-- A hit dents it this much along the way it came, then it springs back.
local SHELL_SQUEEZE = 0.16
-- When it pops its rim flies apart in four arcs this far out, over this long.
local SHELL_SHARDS_OUT = 0.35
local SHELL_POP_TIME = 0.22
-- Field Orders' receiver: three arcs at the fighter's back shoulder, this far behind its middle and
-- this high, lit one after another.
local RECEIVER_BACK = 0.32
local RECEIVER_UP = 0.86
local RECEIVER_GAP = 0.07
local RECEIVER_STEP = 0.15
local RECEIVER_DIM = 0.5
local RECEIVER_LIT = 0.1

local function decoyHome(view: FighterView): UDim2
	return UDim2.fromScale(0.5 + across(view, DECOY_FORWARD), 1 - DECOY_UP)
end

local function swayDecoy(view: FighterView, decoy: ImageLabel)
	local home = decoyHome(view)
	decoy.Position = home
	TweenService:Create(
		decoy,
		TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = home - UDim2.fromScale(0, DECOY_SWAY) }
	):Play()
end

-- Trickster's Mirage: the decoy stands by the fighter while `on`, and slides back into it and fades
-- when it ends.
function FighterView.setDecoy(view: FighterView, on: boolean)
	local decoy = view.decoy
	local sprite = view.sprite
	if on and decoy == nil and view.alive and sprite then
		local pose = FighterView.poseImage(view, "Idle")
		if pose == nil then
			return
		end
		local label = Instance.new("ImageLabel")
		label.Name = "Decoy"
		label.BackgroundTransparency = 1
		label.Image = pose.image
		label.ImageRectOffset = pose.rectOffset
		label.ImageRectSize = pose.rectSize
		label.ImageColor3 = DECOY_COLOR
		label.ImageTransparency = 1
		label.ResampleMode = BattleLayout.resampleMode()
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Size = UDim2.fromScale(sprite.Size.X.Scale * DECOY_SIZE, sprite.Size.Y.Scale * DECOY_SIZE)
		-- Behind the fighter.
		label.ZIndex = 0
		label.Parent = view.root
		view.decoy = label
		-- It slides out from behind the fighter.
		label.Position = UDim2.fromScale(0.5, 1)
		TweenService:Create(label, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
			Position = decoyHome(view),
			ImageTransparency = DECOY_TRANSPARENCY,
		}):Play()
		local misses = view.decoyMisses
		task.delay(0.18, function()
			if view.decoy == label and view.decoyMisses == misses then
				swayDecoy(view, label)
			end
		end)
	elseif not on and decoy then
		view.decoy = nil
		TweenService:Create(
			decoy,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.5, 1), ImageTransparency = 1 }
		):Play()
		task.delay(0.2, decoy.Destroy, decoy)
	end
end

-- An attack hit the decoy instead: it slips `direction` (1 is right) toward the attacker, comes to
-- the front and folds away with a wink (`wink`, the hero's art) at its shoulder, then forms beside
-- the fighter again. Returns where its middle was on the canvas (for MISS), or nil without a decoy.
function FighterView.decoyMiss(view: FighterView, direction: number, wink: EffectArt?): UDim2?
	local decoy = view.decoy
	if decoy == nil then
		return nil
	end
	view.decoyMisses += 1
	local miss = view.decoyMisses
	local home = decoyHome(view)
	local full = decoy.Size
	local slip = home + UDim2.fromScale(direction * across(view, DECOY_SLIP), 0)
	decoy.ZIndex = 3
	decoy.Size = full
	TweenService:Create(decoy, TweenInfo.new(0.08), { Position = slip, ImageTransparency = 0.25 }):Play()
	task.delay(0.08, function()
		if view.decoy == decoy and view.decoyMisses == miss then
			TweenService:Create(
				decoy,
				TweenInfo.new(DECOY_FOLD_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Size = UDim2.fromScale(0, full.Y.Scale), ImageTransparency = 0.6 }
			):Play()
		end
	end)
	if wink then
		local spark = Instance.new("ImageLabel")
		spark.Name = "Wink"
		spark.BackgroundTransparency = 1
		spark.Image = wink.image
		spark.ResampleMode = BattleLayout.resampleMode()
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = slip - UDim2.fromScale(0, 0.75 * DECOY_SIZE)
		spark.Size = UDim2.fromScale(wink.size.X.Scale / view.root.Size.X.Scale, wink.size.Y.Scale / view.height)
		spark.ZIndex = 4
		spark.Parent = view.root
		local grow = Instance.new("UIScale")
		grow.Scale = 0.3
		grow.Parent = spark
		TweenService:Create(grow, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1.2 }):Play()
		TweenService
			:Create(spark, TweenInfo.new(0.14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.12), {
				ImageTransparency = 1,
			})
			:Play()
		task.delay(0.3, spark.Destroy, spark)
	end
	task.delay(0.08 + DECOY_FOLD_TIME + 0.04, function()
		if view.decoy ~= decoy or view.decoyMisses ~= miss then
			return
		end
		decoy.ZIndex = 0
		decoy.Size = full
		decoy.ImageTransparency = 1
		swayDecoy(view, decoy)
		TweenService:Create(decoy, TweenInfo.new(DECOY_FORM_TIME), { ImageTransparency = DECOY_TRANSPARENCY }):Play()
	end)
	local feet = FighterView.feet(view)
	return UDim2.fromScale(
		feet.X.Scale + (DECOY_FORWARD + direction * DECOY_SLIP) * view.height / ASPECT,
		feet.Y.Scale - (DECOY_UP + 0.5 * DECOY_SIZE) * view.height
	)
end

-- Force Bubbles: a round shell (`shell`, the hero's art) around the fighter, inflating with a little
-- overshoot and then breathing. Off takes it away at once (popBubble pops it).
function FighterView.setBubble(view: FighterView, on: boolean, shell: EffectArt?)
	local bubble = view.bubble
	if on and bubble == nil and view.alive and shell then
		local label = Instance.new("ImageLabel")
		label.Name = "Bubble"
		label.BackgroundTransparency = 1
		label.Image = shell.image
		label.ImageTransparency = SHELL_TRANSPARENCY
		label.ResampleMode = BattleLayout.resampleMode()
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 1 - SHELL_UP)
		local tall = SHELL_SIZE * view.height
		local wide = shell.size.X.Scale * tall / shell.size.Y.Scale
		label.Size = UDim2.fromScale(wide / view.root.Size.X.Scale, SHELL_SIZE)
		label.ZIndex = 2
		label.Parent = view.root
		view.bubble = label
		local scale = Instance.new("UIScale")
		scale.Scale = 0.3
		scale.Parent = label
		TweenService:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(0.24, function()
			if scale.Parent then
				TweenService:Create(
					scale,
					TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Scale = 1 + SHELL_BREATHE }
				):Play()
			end
		end)
	elseif not on and bubble then
		bubble:Destroy()
		view.bubble = nil
	end
end

-- The bubble soaks a hit from `direction` (1 is from the right): its rim flares and it dents along
-- that way, then springs back.
function FighterView.squeezeBubble(view: FighterView, direction: number)
	local bubble = view.bubble
	if bubble == nil then
		return
	end
	local size = UDim2.fromScale(bubble.Size.X.Scale, SHELL_SIZE)
	local home = UDim2.fromScale(0.5, 1 - SHELL_UP)
	local dent = size.X.Scale * SHELL_SQUEEZE
	bubble.ImageTransparency = 0
	TweenService:Create(bubble, TweenInfo.new(0.05, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(size.X.Scale - dent, size.Y.Scale),
		Position = home - UDim2.fromScale(direction * dent / 2, 0),
	}):Play()
	task.delay(0.05, function()
		if view.bubble == bubble then
			TweenService:Create(bubble, TweenInfo.new(0.13, Enum.EasingStyle.Back), {
				Size = size,
				Position = home,
				ImageTransparency = SHELL_TRANSPARENCY,
			}):Play()
		end
	end)
end

-- The bubble pops: it pinches in, and its rim flies apart in four arcs (`rims`: upper left, upper
-- right, lower left, lower right, the hero's art) that turn away and fade. Without the arcs it
-- just fades.
function FighterView.popBubble(view: FighterView, rims: { EffectArt }?)
	local bubble = view.bubble
	if bubble == nil then
		return
	end
	view.bubble = nil
	local size = bubble.Size
	TweenService:Create(bubble, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.fromScale(size.X.Scale * 0.88, size.Y.Scale * 0.88),
	}):Play()
	task.delay(0.06, function()
		if rims == nil or bubble.Parent == nil or bubble.Parent ~= view.root then
			TweenService:Create(bubble, TweenInfo.new(0.15), { ImageTransparency = 1 }):Play()
			task.delay(0.15, bubble.Destroy, bubble)
			return
		end
		bubble:Destroy()
		local middle = UDim2.fromScale(0.5, 1 - SHELL_UP)
		local reach = SHELL_SIZE * 0.3
		for index, rim in rims do
			local x = if index % 2 == 1 then -1 else 1
			local y = if index <= 2 then -1 else 1
			local arc = Instance.new("ImageLabel")
			arc.Name = "Shard"
			arc.BackgroundTransparency = 1
			arc.Image = rim.image
			arc.ImageTransparency = SHELL_TRANSPARENCY
			arc.ResampleMode = BattleLayout.resampleMode()
			arc.AnchorPoint = Vector2.new(0.5, 0.5)
			arc.Size = UDim2.fromScale(rim.size.X.Scale / view.root.Size.X.Scale, rim.size.Y.Scale / view.height)
			arc.Position = middle + UDim2.fromScale(x * across(view, reach), y * reach)
			arc.ZIndex = 3
			arc.Parent = view.root
			local out = reach + SHELL_SHARDS_OUT
			TweenService:Create(arc, TweenInfo.new(SHELL_POP_TIME, Enum.EasingStyle.Quad), {
				Position = middle + UDim2.fromScale(x * across(view, out), y * out),
				Rotation = x * y * 35,
				ImageTransparency = 1,
			}):Play()
			task.delay(SHELL_POP_TIME, arc.Destroy, arc)
		end
	end)
end

-- Field Orders: a receiver of three arcs (`arcs`, small to large, the hero's art) at the fighter's
-- back shoulder while `on`, lit one after another; it goes out from the outside in when it ends.
function FighterView.setReceiver(view: FighterView, on: boolean, arcs: { EffectArt }?)
	local receiver = view.receiver
	if on and receiver == nil and view.alive and arcs and #arcs > 0 then
		local frame = Instance.new("Frame")
		frame.Name = "Receiver"
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0, 0.5)
		frame.Position = UDim2.fromScale(0.5 - across(view, RECEIVER_BACK), 1 - RECEIVER_UP)
		frame.Size = UDim2.fromScale(across(view, RECEIVER_GAP * #arcs + 0.1), 0.3)
		frame.ZIndex = 3
		frame.Parent = view.root
		view.receiver = frame
		local labels: { ImageLabel } = {}
		for index, arc in arcs do
			local label = Instance.new("ImageLabel")
			label.Name = `Arc{index}`
			label.BackgroundTransparency = 1
			label.Image = arc.image
			label.ImageTransparency = RECEIVER_DIM
			label.ResampleMode = BattleLayout.resampleMode()
			label.AnchorPoint = Vector2.new(0, 0.5)
			local wide = arc.size.X.Scale / view.root.Size.X.Scale / frame.Size.X.Scale
			label.Size = UDim2.fromScale(wide, arc.size.Y.Scale / view.height / 0.3)
			label.Position = UDim2.fromScale((index - 1) * RECEIVER_GAP / (RECEIVER_GAP * #arcs + 0.1), 0.5)
			label.ZIndex = 3
			label.Parent = frame
			table.insert(labels, label)
		end
		task.spawn(function()
			local lit = 0
			while view.receiver == frame do
				if os.clock() >= view.receiverPingUntil then
					lit = lit % #labels + 1
					for index, label in labels do
						label.ImageTransparency = if index == lit then RECEIVER_LIT else RECEIVER_DIM
					end
				end
				task.wait(RECEIVER_STEP)
			end
		end)
	elseif not on and receiver then
		view.receiver = nil
		local labels = receiver:GetChildren()
		table.sort(labels, function(a: Instance, b: Instance)
			return a.Name > b.Name
		end)
		for index, label in labels do
			TweenService:Create(
				label,
				TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, (index - 1) * 0.05),
				{ ImageTransparency = 1 }
			):Play()
		end
		task.delay(0.2, receiver.Destroy, receiver)
	end
end

-- The fighter attacked under Field Orders: a quick bright sweep through its receiver's arcs.
function FighterView.pingReceiver(view: FighterView)
	local receiver = view.receiver
	if receiver == nil then
		return
	end
	view.receiverPingUntil = os.clock() + 0.2
	for _, label in receiver:GetChildren() do
		if label:IsA("ImageLabel") then
			local index = tonumber(string.sub(label.Name, 4)) or 1
			task.delay((index - 1) * 0.04, function()
				label.ImageTransparency = 0
				TweenService:Create(label, TweenInfo.new(0.12), { ImageTransparency = RECEIVER_DIM }):Play()
			end)
		end
	end
end

-- Glitches the fighter for `duration` seconds, as if it's being erased (Gem Cataclysm's Snap): its
-- body breaks into slices that jump sideways, red and cyan ghosts of it shake around it, and more
-- and more of it blinks out, worst halfway, until it pulls back together whole at the end. Its HP
-- bar stays. Blocks glitch the same way.
function FighterView.glitch(view: FighterView, duration: number)
	local root, body = view.root, view.body
	if root.Parent == nil or not body.Visible or root:FindFirstChild("Glitch") then
		return
	end
	local holder = Instance.new("Frame")
	holder.Name = "Glitch"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = body.ZIndex

	-- A copy of the body, tinted for a ghost.
	local function copy(parent: Instance, tint: Color3?, transparency: number): GuiObject
		local clone = body:Clone()
		clone.Visible = true
		for _, part in clone:GetDescendants() do
			if part:IsA("ImageLabel") then
				part.ImageColor3 = tint or part.ImageColor3
				part.ImageTransparency = transparency
			end
		end
		if tint and view.sprite == nil then
			clone.BackgroundColor3 = tint
			clone.BackgroundTransparency = transparency
		end
		clone.Parent = parent
		return clone
	end

	local red = copy(holder, GLITCH_RED, GLITCH_GHOST_TRANSPARENCY)
	local cyan = copy(holder, GLITCH_CYAN, GLITCH_GHOST_TRANSPARENCY)
	local slices: { Frame } = {}
	for index = 1, GLITCH_SLICES do
		local slice = Instance.new("Frame")
		slice.Name = "Slice"
		slice.BackgroundTransparency = 1
		slice.ClipsDescendants = true
		slice.Position = UDim2.fromScale(0, (index - 1) / GLITCH_SLICES)
		slice.Size = UDim2.fromScale(1, 1 / GLITCH_SLICES)
		slice.Parent = holder
		-- The whole body inside, shifted so this slice shows its own band of it.
		local band = copy(slice, nil, 0)
		band.Size = UDim2.fromScale(1, GLITCH_SLICES)
		band.Position = UDim2.fromScale(0, -(index - 1))
		table.insert(slices, slice)
	end
	body.Visible = false
	holder.Parent = root

	local random = Random.new()
	local started = os.clock()
	task.spawn(function()
		while holder.Parent and os.clock() - started < duration do
			-- 0 at the start and the end, 1 halfway: how badly it's glitching.
			local strength = math.sin(math.min((os.clock() - started) / duration, 1) * math.pi)
			for index, slice in slices do
				local shift = if random:NextNumber() < 0.6
					then random:NextNumber(-1, 1) * GLITCH_SHIFT * strength
					else 0
				slice.Position = UDim2.fromScale(shift, (index - 1) / GLITCH_SLICES)
				slice.Visible = random:NextNumber() > strength * GLITCH_VANISH
			end
			local split = GLITCH_SPLIT * (0.4 + strength)
			red.Position = UDim2.fromScale(-split * random:NextNumber(0.5, 1), random:NextNumber(-0.03, 0.03))
			cyan.Position = UDim2.fromScale(split * random:NextNumber(0.5, 1), random:NextNumber(-0.03, 0.03))
			red.Visible = random:NextNumber() > 0.25
			cyan.Visible = random:NextNumber() > 0.25
			task.wait(GLITCH_STEP)
		end
		holder:Destroy()
		body.Visible = true
	end)
end

-- A piece's canvas size as a share of the fighter's root.
local function onRoot(view: FighterView, art: EffectArt): UDim2
	local root = view.root.Size
	return UDim2.fromScale(art.size.X.Scale / root.X.Scale, art.size.Y.Scale / root.Y.Scale)
end

local function stunLabel(view: FighterView, name: string, art: EffectArt, zIndex: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = art.image
	label.ResampleMode = BattleLayout.resampleMode()
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.ZIndex = zIndex
	label.Parent = view.root
	return label
end

local function play(object: Instance, duration: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quad), goal):Play()
end

-- The web over the fighter, or Web Barrage's binding at `place`. A placed web cinches on, and when
-- it ends it flexes once and collapses toward its middle.
local function showWeb(view: FighterView, web: EffectArt, place: Vector2?): (again: boolean) -> ()
	local label = stunLabel(view, "Web", web, 2)
	label.ScaleType = Enum.ScaleType.Fit
	label.Position = UDim2.fromScale(0.5, 0.45)
	label.Size = UDim2.fromScale(1.3, 0.9)
	label.ImageTransparency = 0.15
	if place == nil then
		return function()
			label:Destroy()
		end
	end
	label.Position = UDim2.fromScale(0.5, 1 - place.X)
	local wide = 1.3 * place.Y / 0.9
	label.Size = UDim2.fromScale(wide * 0.94 / place.Y, 0.94)
	label.ImageTransparency = 0.2
	play(label, 0.1, { Size = UDim2.fromScale(wide, place.Y) })
	return function(again)
		if again then
			label:Destroy()
			return
		end
		play(label, 0.05, { Size = UDim2.fromScale(wide * 0.96, place.Y * 0.96) })
		task.delay(0.05, function()
			TweenService:Create(
				label,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Size = UDim2.fromScale(0, 0), ImageTransparency = 1 }
			):Play()
		end)
		task.delay(0.21, label.Destroy, label)
	end
end

-- Time Rift (designed by Codex, batch 7): the stopped clock sits off the frozen fighter's back
-- shoulder, this far behind its middle and below its crown (hero heights), with the tick ring
-- behind it (this big against the ring piece's own size).
local CLOCK_BACK = 0.28
local CLOCK_DOWN = 0.18
local CLOCK_RING = 0.74 / 0.82

-- The ring ticks once into line as it starts; when the stun ends it ticks a quarter turn on and
-- both shrink away.
local function showClock(view: FighterView, clock: EffectArt, ring: EffectArt): (again: boolean) -> ()
	local back = if view.info.side == "Enemy" then 1 else -1
	local spot =
		UDim2.fromScale(0.5 + back * across(view, CLOCK_BACK), CLOCK_DOWN * view.height / view.root.Size.Y.Scale)
	local face = stunLabel(view, "Clock", clock, 3)
	face.Position = spot
	face.Size = onRoot(view, clock)
	local behind = stunLabel(view, "ClockRing", ring, 2)
	behind.Position = spot
	local size = onRoot(view, ring)
	behind.Size = UDim2.fromScale(size.X.Scale * CLOCK_RING, size.Y.Scale * CLOCK_RING)
	behind.Rotation = -30
	behind.ImageTransparency = 0.15
	play(behind, 0.1, { Rotation = 0 }, Enum.EasingStyle.Back)
	return function()
		local info = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(behind, info, { Size = UDim2.fromScale(0, 0), Rotation = behind.Rotation + 90 }):Play()
		TweenService:Create(face, info, { Size = UDim2.fromScale(0, 0) }):Play()
		task.delay(0.14, behind.Destroy, behind)
		task.delay(0.14, face.Destroy, face)
	end
end

-- Mind Lock (designed by Codex, batch 8): the brain rises out of the fighter's forehead and settles
-- over its head, clear of its name and HP bar (this far above its crown, in canvas heights, to its
-- lower edge), breathing between these sizes against its own every BRAIN_BREATH seconds. When the
-- stun ends it narrows to a sliver, lifts and fades.
local BRAIN_CLEAR = 0.064
local BRAIN_SMALL = 0.42 / 0.45
local BRAIN_BIG = 0.47 / 0.45
local BRAIN_BREATH = 0.6

local function showBrain(view: FighterView, brain: EffectArt): (again: boolean) -> ()
	local size = onRoot(view, brain)
	local rootHeight = view.root.Size.Y.Scale
	local above = -(BRAIN_CLEAR + brain.size.Y.Scale / 2) / rootHeight
	local label = stunLabel(view, "Brain", brain, 3)
	label.Position = UDim2.fromScale(0.5, 0.22)
	label.Size = UDim2.fromScale(size.X.Scale * 0.3, size.Y.Scale * 0.3)
	label.ImageTransparency = 0.05
	local small = UDim2.fromScale(size.X.Scale * BRAIN_SMALL, size.Y.Scale * BRAIN_SMALL)
	play(label, 0.12, { Position = UDim2.fromScale(0.5, above), Size = small }, Enum.EasingStyle.Back)
	-- It starts breathing once it has settled (a tween takes its start size when it's played).
	local breath = TweenService:Create(
		label,
		TweenInfo.new(BRAIN_BREATH / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.fromScale(size.X.Scale * BRAIN_BIG, size.Y.Scale * BRAIN_BIG) }
	)
	local ended = false
	task.delay(0.12, function()
		if not ended and label.Parent then
			label.Size = small
			breath:Play()
		end
	end)
	return function()
		ended = true
		breath:Cancel()
		local lift = 0.12 * brain.size.Y.Scale / 0.45 / rootHeight
		play(label, 0.16, {
			Size = UDim2.fromScale(size.X.Scale * 0.08, size.Y.Scale * BRAIN_BIG),
			Position = UDim2.fromScale(0.5, above - lift),
			ImageTransparency = 1,
		})
		task.delay(0.16, label.Destroy, label)
	end
end

-- Iron Sphere (designed by Codex, batch 8): two steel plates pinned either side of the fighter's
-- boots (this far out and up, in its heights) over a flat violet ring (this squashed against the
-- ring piece's own height). Every WEIGHT_TUG seconds the ring brightens and the plates tug in;
-- when the stun ends the ring pinches out and the plates spring away, tipping and fading.
local WEIGHT_OUT = 0.26
local WEIGHT_UP = 0.14
local WEIGHT_TUG = 0.3
local WEIGHT_PULL = 0.03
local BOOT_RING_FLAT = 0.16 / 0.78

local function showWeights(view: FighterView, plate: EffectArt, bootRing: EffectArt): (again: boolean) -> ()
	local ring = stunLabel(view, "BootRing", bootRing, 1)
	local ringSize = onRoot(view, bootRing)
	ring.Position = UDim2.fromScale(0.5, 1)
	ring.Size = UDim2.fromScale(ringSize.X.Scale, ringSize.Y.Scale * BOOT_RING_FLAT)
	ring.ImageTransparency = 0.3
	local glow = TweenService:Create(
		ring,
		TweenInfo.new(WEIGHT_TUG / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ ImageTransparency = 0.02 }
	)
	glow:Play()
	local y = 1 - WEIGHT_UP
	local plates = {}
	local tugs = {}
	for _, side in { -1, 1 } do
		local label = stunLabel(view, "Weight", plate, 3)
		label.Position = UDim2.fromScale(0.5 + side * across(view, WEIGHT_OUT), y)
		label.Size = onRoot(view, plate)
		label.Rotation = if side < 0 then 0 else 180
		local tug = TweenService:Create(
			label,
			TweenInfo.new(WEIGHT_TUG / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.fromScale(0.5 + side * across(view, WEIGHT_OUT - WEIGHT_PULL), y) }
		)
		tug:Play()
		table.insert(plates, label)
		table.insert(tugs, tug)
	end
	return function()
		glow:Cancel()
		for _, tug in tugs do
			tug:Cancel()
		end
		play(ring, 0.18, { Size = UDim2.fromScale(0, 0), ImageTransparency = 1 })
		task.delay(0.18, ring.Destroy, ring)
		for k, label in plates do
			local side = if k == 1 then -1 else 1
			play(label, 0.18, {
				Position = UDim2.fromScale(0.5 + side * across(view, WEIGHT_OUT + 0.22), y - 0.1),
				Rotation = label.Rotation + side * 40,
				ImageTransparency = 1,
			})
			task.delay(0.18, label.Destroy, label)
		end
	end
end

-- Stunned: the fighter is frozen and pale, with `stun`'s art on it while it lasts.
-- Frozen or time-stopped: it stands still, tinted (a stun shows its own art: setStunned).
function FighterView.isHeld(view: FighterView): boolean
	return view.statusIcons.Freeze ~= nil or view.statusIcons.TimeStop ~= nil
end

-- Shows or takes away a status effect's icon (in StatusEffects.ORDER along the row). A new one pops
-- in. A fallen fighter shows none.
function FighterView.setStatus(view: FighterView, effect: StatusEffects.Effect, on: boolean)
	local icon = view.statusIcons[effect]
	if on and view.alive then
		if icon then
			return
		end
		local label = Instance.new("ImageLabel")
		label.Name = effect
		label.BackgroundTransparency = 1
		label.Image = UiIcons.Status[effect] or ""
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.LayoutOrder = table.find(StatusEffects.ORDER, effect) or 0
		label.Size = UDim2.fromScale(STATUS_ICON_HEIGHT / ASPECT / STATUS_ROW_WIDTH, 1)
		label.ZIndex = 6
		local pop = Instance.new("UIScale")
		pop.Scale = STATUS_POP_SCALE
		pop.Parent = label
		label.Parent = view.statusRow
		TweenService:Create(pop, TweenInfo.new(STATUS_POP_TIME, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		view.statusIcons[effect] = label
	elseif not on and icon then
		icon:Destroy()
		view.statusIcons[effect] = nil
	else
		return
	end
	if effect == "Freeze" or effect == "TimeStop" then
		restoreColor(view)
	end
end

-- Takes every status icon away (the fighter fell).
local function clearStatuses(view: FighterView)
	for _, icon in view.statusIcons do
		icon:Destroy()
	end
	table.clear(view.statusIcons)
end

function FighterView.setStunned(view: FighterView, on: boolean, stun: StunArt?)
	view.stunned = on and view.alive
	local ending = view.stunEnd
	if ending then
		view.stunEnd = nil
		ending(view.stunned)
	end
	if view.stunned and stun then
		if stun.ring then
			view.stunEnd = showClock(view, stun.art, stun.ring)
		elseif stun.hover then
			view.stunEnd = showBrain(view, stun.art)
		elseif stun.bootRing then
			view.stunEnd = showWeights(view, stun.art, stun.bootRing)
		else
			view.stunEnd = showWeb(view, stun.art, stun.place)
		end
	end
	restoreColor(view)
end

function FighterView.die(view: FighterView)
	view.alive = false
	view.dying = false
	view.hpBar.Visible = false
	view.nameLabel.Visible = false
	FighterView.setShield(view, false)
	FighterView.setBoost(view, false)
	FighterView.setDecoy(view, false)
	FighterView.popBubble(view, nil)
	FighterView.setReceiver(view, false)
	FighterView.setStunned(view, false)
	clearStatuses(view)
	restoreColor(view)

	local art, sprite = view.art, view.sprite
	if art and sprite then
		view.attackUntil = 0
		view.ultimateUntil = 0
		view.hitUntil = 0
		showFrame(view, art.death)
		if view.info.side == "Enemy" then
			-- Fallen enemies lie there a moment, then fade away.
			local fadeInfo = TweenInfo.new(
				ENEMY_FADE_TIME,
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.In,
				0,
				false,
				ENEMY_LIE_TIME
			)
			TweenService:Create(sprite, fadeInfo, { ImageTransparency = 1 }):Play()
			task.delay(ENEMY_LIE_TIME + ENEMY_FADE_TIME, function()
				view.root:Destroy()
			end)
		end
		-- Fallen heroes stay lying where they fell until the wave is cleared and they get back up.
		return
	end

	local tweenInfo = TweenInfo.new(DEATH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	view.deathTweens = {
		TweenService:Create(view.body, tweenInfo, { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.4) }),
	}
	local face, outline = view.face, view.outline
	if face then
		table.insert(view.deathTweens, TweenService:Create(face, tweenInfo, { BackgroundTransparency = 1 }))
	end
	if outline then
		table.insert(view.deathTweens, TweenService:Create(outline, tweenInfo, { Transparency = 1 }))
	end
	for _, tween in view.deathTweens do
		tween:Play()
	end
	task.delay(DEATH_TIME, function()
		if view.alive then
			return
		end
		if view.info.side == "Enemy" then
			view.root:Destroy()
		else
			view.root.Visible = false
		end
	end)
end

-- Brings a fallen hero back at x with hp.
function FighterView.revive(view: FighterView, x: number, hp: number)
	for _, tween in view.deathTweens do
		tween:Cancel()
	end
	view.deathTweens = {}
	view.alive = true
	view.dying = false
	view.info.x = x
	view.root.Position = UDim2.fromScale(x / BattleConfig.ARENA_WIDTH, rowFeetY(rowOf(view.info)))
	view.root.ZIndex = rowZIndex(rowOf(view.info))
	view.root.Visible = true
	view.body.Position = UDim2.fromScale(0, 0)
	view.body.Visible = true
	local sprite = view.sprite
	if sprite then
		sprite.ImageTransparency = 0
	else
		view.body.BackgroundTransparency = 0
	end
	local face, outline = view.face, view.outline
	if face then
		face.BackgroundTransparency = 0
	end
	if outline then
		outline.Transparency = 0
	end
	restoreColor(view)
	view.hpBar.Visible = not view.boss
	view.nameLabel.Visible = view.art == nil and not view.boss
	setHp(view, hp)
end

return FighterView
