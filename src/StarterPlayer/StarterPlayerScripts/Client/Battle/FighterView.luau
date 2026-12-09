--!strict
-- One fighter on the battle screen. Fighters with art (heroes, and enemies like the boss) are drawn
-- from their sprite sheet: the idle frames on a loop, the attack pose for a moment when they
-- attack, the ultimate pose while they fire their ultimate, the hit pose for a moment when they get
-- hit (sheets without those two poses skip them), and the death pose when they fall. Fighters
-- without art are colored blocks with a face on the side they look toward. The root frame stands
-- at the fighter's feet and only moves along the battle line; the "body" inside it does the lunges
-- and falls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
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
	-- Stuck in a web: frozen in place and pale.
	stunned: boolean,
	web: ImageLabel?,
	shield: GuiObject?,
	-- Pulse Overdrive's glowing circle under its feet.
	boost: GuiObject?,
	-- The opponent the fighter last dashed at, and that opponent's team slot (for its row): a dash
	-- takes the fighter over to the opponent's row, and the way back brings it home to its own.
	towardId: number?,
	towardSlot: number?,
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

local function fighterArt(info: FighterInfo): FighterSprite?
	local sheets = if info.side == "Hero" then SpriteSheets.heroes else SpriteSheets.enemies
	local art = sheets[info.defId]
	if art == nil or art.image == "" then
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

local function rowFeetY(slot: number): number
	return ROW_FEET_Y[(slot - 1) % #ROW_FEET_Y + 1]
end

-- The front row draws over the back row.
local function rowZIndex(slot: number): number
	return #ROW_FEET_Y + 1 - ((slot - 1) % #ROW_FEET_Y + 1)
end

local function hpShare(hp: number, maxHp: number): number
	return math.clamp(hp / maxHp, 0, 1)
end

-- Shows frame number `frame` (counting from 1) of a sprite fighter's sheet.
local function showFrame(view: FighterView, frame: number)
	local sprite, art = view.sprite, view.art
	if sprite == nil or art == nil or view.shownFrame == frame then
		return
	end
	view.shownFrame = frame
	local index = frame - 1
	local cell = art.cellSize
	sprite.ImageRectOffset = Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y)
end

local function makeSprite(art: FighterSprite, body: Frame): ImageLabel
	local sprite = Instance.new("ImageLabel")
	sprite.Name = "Sprite"
	sprite.BackgroundTransparency = 1
	sprite.Image = art.image
	sprite.ImageRectSize = art.cellSize
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	-- Every cell has the feet at its bottom middle, and the body box is the first idle frame, so
	-- sizing the cell against the body box keeps every frame at the same scale and spot.
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(0.5, 1)
	sprite.Size = UDim2.fromScale(art.cellSize.X / art.bodySize.X, art.cellSize.Y / art.bodySize.Y)
	sprite.Parent = body
	return sprite
end

function FighterView.create(info: FighterInfo, parent: Instance): FighterView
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
	root.Position = UDim2.fromScale(info.x / BattleConfig.ARENA_WIDTH, rowFeetY(info.slot))
	root.BackgroundTransparency = 1
	root.ZIndex = rowZIndex(info.slot)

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
	nameLabel.Visible = art == nil and not boss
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
		web = nil,
		shield = nil,
		boost = nil,
		towardId = nil,
		towardSlot = nil,
	}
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
	if art == nil or not view.alive or view.stunned then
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
	local index = frame - 1
	local cell = art.cellSize
	local size = onCanvas(cell)
	return {
		image = art.image,
		rectOffset = Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y),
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
	local slot = view.info.slot
	local y = rowFeetY(slot)
	local zIndex = rowZIndex(slot)
	if towardId and closeness then
		if toward then
			view.towardSlot = toward.info.slot
		elseif view.towardId ~= towardId then
			-- An opponent that's gone from the screen and wasn't known yet: stay in the own row.
			view.towardSlot = nil
		end
		view.towardId = towardId
		local towardSlot = view.towardSlot
		if towardSlot then
			y += (rowFeetY(towardSlot) - y) * closeness
			if closeness > 0.5 then
				zIndex = rowZIndex(towardSlot)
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
		sprite.ImageColor3 = if not view.alive then FALLEN_COLOR elseif view.stunned then STUNNED_COLOR else SPRITE_COLOR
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

-- Shield Wall: a see-through bubble around the fighter while it lasts. With `dome` (Reactor
-- Barrier's art) the fighter stands under that dome instead, `transparency` see-through
-- (DOME_TRANSPARENCY if left out; a pale dome needs more, or it hides the fighter).
function FighterView.setShield(view: FighterView, on: boolean, dome: EffectArt?, transparency: number?)
	local shield = view.shield
	if on and shield == nil and view.alive and dome then
		local cover = Instance.new("ImageLabel")
		cover.Name = "Shield"
		cover.BackgroundTransparency = 1
		cover.Image = dome.image
		cover.ImageTransparency = transparency or DOME_TRANSPARENCY
		cover.ResampleMode = Enum.ResamplerMode.Pixelated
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
		local across = view.height * SHIELD_SIZE / ASPECT
		bubble.Size = UDim2.fromScale(across / view.root.Size.X.Scale, SHIELD_SIZE)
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

-- Pulse Overdrive: a glowing circle (`aura`, the hero's art) under the fighter's feet while it
-- lasts, BOOST_WIDTH times as wide as the fighter, pulsing.
function FighterView.setBoost(view: FighterView, on: boolean, aura: EffectArt?)
	local boost = view.boost
	if on and boost == nil and view.alive and aura then
		local circle = Instance.new("ImageLabel")
		circle.Name = "Boost"
		circle.BackgroundTransparency = 1
		circle.Image = aura.image
		circle.ResampleMode = Enum.ResamplerMode.Pixelated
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

-- Web Trap: the fighter is frozen and pale, with the web drawn over it, while it's stuck.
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

function FighterView.setStunned(view: FighterView, on: boolean, web: EffectArt?)
	view.stunned = on and view.alive
	local current = view.web
	if current then
		current:Destroy()
		view.web = nil
	end
	if view.stunned and web then
		local label = Instance.new("ImageLabel")
		label.Name = "Web"
		label.BackgroundTransparency = 1
		label.Image = web.image
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.ScaleType = Enum.ScaleType.Fit
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.45)
		label.Size = UDim2.fromScale(1.3, 0.9)
		label.ImageTransparency = 0.15
		label.ZIndex = 2
		label.Parent = view.root
		view.web = label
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
	FighterView.setStunned(view, false, nil)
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
	view.root.Position = UDim2.fromScale(x / BattleConfig.ARENA_WIDTH, rowFeetY(view.info.slot))
	view.root.ZIndex = rowZIndex(view.info.slot)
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
