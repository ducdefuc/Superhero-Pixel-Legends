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
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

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
local ROW_SCALE = BattleLayout.ROW_SCALE
-- How far a melee attack pushes the body toward its target, as a share of its width.
local LUNGE_DISTANCE = 0.35
-- The server sends a fighter's place once a step (BattleConfig.TICK_RATE). The fighter glides there
-- over that step, MOVE_BUFFER seconds behind, so a step that comes a little late doesn't stop it.
local MOVE_BUFFER = 0.04
-- A fighter more than MOVE_BUFFER behind (several steps came at once, or a hit stopped it) plays its
-- next steps faster, each in at least this share of a step, until it has caught up.
local MOVE_CATCH_UP_SHARE = 0.6
-- A dash (the server covers it in one step) is drawn with a fast start and a soft landing: this
-- easing's power (4: a quarter of the way through the step it's two thirds of the way there).
local DASH_EASE_POWER = 4
-- A dashing speedster (HeroDefinitions) leaves an afterimage every AFTERIMAGE_SPACING of its heights
-- along its way, so even a blink leaves a trail. They're tinted this much toward its color and fade out over
-- AFTERIMAGE_TIME (real seconds), the ones further back fainter (down to AFTERIMAGE_TAIL more
-- see-through, AFTERIMAGE_TAIL_LENGTH heights back). At most AFTERIMAGE_MAX in one frame.
local AFTERIMAGE_SPACING = 0.4
local AFTERIMAGE_TIME = 0.22
local AFTERIMAGE_TRANSPARENCY = 0.4
local AFTERIMAGE_TAIL = 0.45
local AFTERIMAGE_TAIL_LENGTH = 4
local AFTERIMAGE_TINT = 0.5
local AFTERIMAGE_MAX = 6
-- The 4-frame 16-bit pixel-art dust puff kicked up behind a fighter's heel when dashing:
-- height in fighter heights, total play time (real seconds), and gentle backward drift.
local DUST_HEIGHT = 0.28
local DUST_FRAME_W = 96
local DUST_FRAME_H = 64
local DUST_FRAMES = 4
local DUST_TIME = 0.28
local DUST_DRIFT = 0.14
-- A dash kicks up dust only when the fighter has stood still at least this long (not when a late
-- step of a dash under way catches it standing for a moment).
local DUST_REST = 0.15
-- How far a hit fighter's picture shakes while the hit stops it, as a share of its width.
local SHAKE_SHARE = 0.05
-- Shield Charge's knockback: how far the fighter is thrown back (a share of its width), how long
-- that takes, how long it stays there, and how long it takes to get back to its place. Real seconds,
-- about as long as the stun that comes with it.
local KNOCKBACK_DISTANCE = 0.9
local KNOCKBACK_TIME = 0.15
local KNOCKBACK_HOLD = 0.55
local KNOCKBACK_RETURN_TIME = 0.4
-- Borrowed Armor (FighterView.hold): the drag there and back, and where it hangs: this much of its own
-- width out from the front of whoever holds it, and a little lower on the canvas (in front of them).
local HOLD_TIME = 0.24
local HOLD_BACK_TIME = 0.2
local HOLD_GAP = 0.2
local HOLD_DOWN = 0.012
-- Overhead combat unit plate (forged Origin medallion + metallic beveled HP bar with live numbers
-- + hero Special/Energy bar + status badges), in canvas fractions so every fighter shares crisp
-- proportions regardless of sprite size.
local BAR_WIDTH = 0.074
local HP_BAR_HEIGHT = 0.0195
local ENERGY_BAR_HEIGHT = 0.0085
local OVERHEAD_GAP = 0.003
local NAME_WIDTH = 0.16
local NAME_HEIGHT = 0.023
-- Origin medallion socket bolted onto the left end of the combat plate (heroes & origin enemies).
local ORIGIN_SIZE_HERO = 0.033
local ORIGIN_SIZE_ENEMY = 0.025
-- Horizontal offset nudging the combined Origin+Bar unit optically centered over the fighter's head.
local ORIGIN_CENTER_SHIFT = 0.0075
-- The status icons' row over the HP bar (over the name for block enemies; over the head for bosses).
local STATUS_ICON_HEIGHT = 0.030
local STATUS_ROW_GAP = 0.006
local STATUS_ROW_WIDTH = 0.18
local STATUS_POP_SCALE = 1.65
local STATUS_POP_TIME = 0.18
local STATUS_FADE_TIME = 0.12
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

local BAR_INK = Color3.fromRGB(10, 13, 22)
local BAR_TRACK = Color3.fromRGB(10, 14, 28)
local ENERGY_TRACK = Color3.fromRGB(7, 10, 22)
local HP_TRAIL_COLOR = Color3.fromRGB(255, 232, 126)
-- Damage that gets to the fighter later (Phantom).
local LATE_COLOR = Color3.fromRGB(200, 170, 255)
local HERO_RIM_LIGHT = Color3.fromRGB(172, 198, 240)
local HERO_RIM_MID = Color3.fromRGB(88, 114, 166)
local HERO_RIM_DEEP = Color3.fromRGB(42, 58, 96)
local ENEMY_RIM_LIGHT = Color3.fromRGB(196, 86, 104)
local ENEMY_RIM_MID = Color3.fromRGB(112, 38, 56)
local ENEMY_RIM_DEEP = Color3.fromRGB(52, 18, 32)
local HERO_HP_TOP = Color3.fromRGB(142, 255, 174)
local HERO_HP_MID = Color3.fromRGB(44, 214, 110)
local HERO_HP_BOT = Color3.fromRGB(20, 148, 70)
local HERO_HP_MID_TOP = Color3.fromRGB(255, 236, 128)
local HERO_HP_MID_MID = Color3.fromRGB(246, 168, 28)
local HERO_HP_MID_BOT = Color3.fromRGB(184, 96, 12)
local HERO_HP_LOW_TOP = Color3.fromRGB(255, 136, 144)
local HERO_HP_LOW_MID = Color3.fromRGB(228, 44, 64)
local HERO_HP_LOW_BOT = Color3.fromRGB(152, 16, 36)
local ENEMY_HP_TOP = Color3.fromRGB(255, 132, 138)
local ENEMY_HP_MID = Color3.fromRGB(224, 42, 62)
local ENEMY_HP_BOT = Color3.fromRGB(144, 16, 34)
local ENERGY_TOP = Color3.fromRGB(184, 252, 255)
local ENERGY_MID = Color3.fromRGB(44, 198, 255)
local ENERGY_BOT = Color3.fromRGB(18, 108, 212)
local ENERGY_READY_TOP = Color3.fromRGB(255, 250, 184)
local ENERGY_READY_MID = Color3.fromRGB(252, 186, 32)
local ENERGY_READY_BOT = Color3.fromRGB(214, 108, 14)
local READY_GOLD_LIGHT = Color3.fromRGB(255, 240, 146)
local READY_GOLD = Color3.fromRGB(250, 198, 52)
local HEAL_FLASH_COLOR = Color3.fromRGB(140, 255, 176)
local FACE_COLOR = Color3.fromRGB(255, 236, 205)
local BLOCK_FLASH_COLOR = Color3.new(1, 1, 1)
-- Sprites are tinted (ImageColor3 multiplies), so a hit flashes them red, a fallen hero is dimmed
-- and a webbed enemy turns pale.
local SPRITE_COLOR = Color3.new(1, 1, 1)
local GHOST_COLOR = Color3.fromRGB(190, 225, 255)
local SPRITE_FLASH_COLOR = Color3.fromRGB(255, 90, 90)
local FALLEN_COLOR = Color3.fromRGB(150, 150, 165)
local DARK_COLOR = Color3.fromRGB(38, 32, 54)
local STUNNED_COLOR = Color3.fromRGB(190, 200, 235)
-- A frozen fighter is icy blue, a time-stopped one teal.
local FROZEN_COLOR = Color3.fromRGB(150, 215, 255)
local TIME_STOP_COLOR = Color3.fromRGB(170, 235, 225)
-- Snap splits the right half of the sprite into independently drifting strips.
local GLITCH_SLICES = 10
local SHIELD_COLOR = Color3.fromRGB(120, 200, 255)
local SHIELD_EDGE_COLOR = Color3.fromRGB(200, 240, 255)
local FLASH_TIME = 0.07
local DEATH_TIME = 0.35
-- A fallen enemy with art lies in its death frame this long, then fades away.
local ENEMY_LIE_TIME = 0.8
local ENEMY_FADE_TIME = 0.5

-- An effect image and how big it shows on the canvas.
export type EffectArt = { image: string, size: UDim2 }

-- A place a moving fighter passes (FighterView.moveTo): where its feet are (canvas scale), its
-- ZIndex there, when (os.clock()) it gets there, and whether it dashes on the way.
type Waypoint = { t: number, x: number, y: number, z: number, dash: boolean }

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
	-- A speedster hero: it leaves afterimages when it dashes.
	speedster: boolean,
	root: Frame,
	body: Frame,
	-- Blocks only.
	face: Frame?,
	outline: UIStroke?,
	-- Fighters with art only.
	art: FighterSprite?,
	-- Drawn from a sheet that faces the other way (a hero fighting as an enemy), flipped.
	mirrored: boolean,
	sprite: ImageLabel?,
	shownFrame: number,
	-- Until when (os.clock()) each pose shows. The ultimate pose wins over the attack pose, and both
	-- over the hit pose.
	attackUntil: number,
	ultimateUntil: number,
	hitUntil: number,
	overhead: Frame,
	releasePlate: (() -> ())?,
	barShadow: Frame,
	readyAura: Frame?,
	hpBar: Frame,
	barRimGradient: UIGradient,
	barStroke: UIStroke,
	hpTrail: Frame,
	hpFill: Frame,
	hpGradient: UIGradient,
	hpFlash: Frame,
	hpLabel: TextLabel,
	energyFill: Frame?,
	energyGradient: UIGradient?,
	energyTip: Frame?,
	energySweep: Frame?,
	readyBolt: ImageLabel?,
	energyReady: boolean,
	nameLabel: TextLabel,
	alive: boolean,
	-- Projectiles still flying at this fighter. If it dies meanwhile, it falls when the last one lands.
	incoming: number,
	dying: boolean,
	deathTweens: { Tween },
	-- Stunned: frozen in place and pale, with its stun art (a web, a clock...) on it.
	stunned: boolean,
	-- Its lights are out (Rolling Blackout): drawn nearly black.
	dark: boolean?,
	-- A sleeper's eye (Grandganto): true stands it in its hit pose, false never shows that pose, and nil shows
	-- it for a moment with every hit, as for everybody else.
	shut: boolean?,
	-- The size the battle draws it at (setGrow), and what a gear ability's scene makes of it for a moment:
	-- how many times that size (setScale), and its color (setTint).
	grown: number?,
	posed: number?,
	tint: Color3?,
	-- Takes the stun art away; `again` when the fighter is stunned again straight after.
	stunEnd: ((again: boolean) -> ())?,
	-- Its status effects' icons (by effect), in the row over its HP bar.
	statusRow: Frame,
	statusIcons: { [string]: GuiObject },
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
	-- Where it's going: the places it passes, the first one where it set off from. Empty while it
	-- stands still.
	path: { Waypoint },
	-- Where (canvas scale) a speedster's last afterimage is while it dashes, and when (os.clock()) it
	-- was last drawn dashing.
	trailX: number?,
	trailY: number?,
	dashedAt: number,
	-- Until when (os.clock()) its picture shakes from a hit, and whether it's still off center.
	shakeUntil: number,
	shaken: boolean,
	-- A hero's giant form from its ultimate (Ultimate.giant; FighterView.setGiant), while it lasts.
	giant: Giant?,
	-- Held up in front of another fighter (FighterView.hold): how far from its own place its picture
	-- is (canvas scale), and where its bars go back to.
	held: { shift: UDim2, barHome: UDim2, z: number }?,
	-- Damage on its way to it (Phantom: FighterView.putOff), oldest first, and its piece of the bar.
	-- `lateEra` goes up each time all of it is called off.
	late: { number },
	lateEra: number,
	-- The guild boss, once it stood up again: the HP the battle last said it has (see rise).
	newest: number?,
	lateBar: Frame?,
}

-- A giant form on screen. With its sheet's `giant` piece (Gravelman's sand giant) that picture
-- stands in for the sprite, and its `slam` piece is the attack pose; without one, the sprite
-- just shows bigger (`grow`).
type Giant = {
	label: ImageLabel?,
	idle: EffectArt?,
	slam: EffectArt?,
	grow: UIScale?,
	-- The HP bar's place before it rose over the giant's head.
	barHome: UDim2,
}

local FighterView = { LATE_COLOR = LATE_COLOR }

local function nameAndColor(info: FighterInfo): (string, Color3)
	if info.side == "Hero" then
		return HeroStats.displayName(info.defId, info.ascended), Skins.color(info.defId, info.skin)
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

local function uploaded(art: FighterSprite?): FighterSprite?
	if art == nil or art.images[1] == "" then
		return nil
	end
	return art
end

-- The sheet an enemy is drawn from: its own, which faces left, or for a hero fighting as an enemy
-- (Infinite; EnemyDefinitions' `hero`) its hero's, which faces right and has to be mirrored. The
-- second result says whether to mirror it. Nil for an enemy without art.
function FighterView.enemyArt(defId: string): (FighterSprite?, boolean)
	local definition = EnemyDefinitions[defId]
	local hero = if definition then definition.hero else nil
	if hero then
		local art = uploaded(SpriteSheets.heroes[hero])
		return art, art ~= nil
	end
	-- An enemy drawn from another's sheet (Infinity's Star Twin from his).
	local look = if definition then definition.look else nil
	return uploaded(SpriteSheets.enemies[look or (if defId == "WickedClone" then "MisterWicked" else defId)]), false
end

local function fighterArt(info: FighterInfo): (FighterSprite?, boolean)
	if info.side == "Hero" then
		-- Its skin's, or its ascended form's once that sheet is uploaded (HeroArt).
		return uploaded(HeroArt.of(info.defId, info.ascended, info.skin)), false
	end
	return FighterView.enemyArt(info.defId)
end

-- How a fighter's attack shows: a hero's (or a hero fighting as an enemy) as its definition says;
-- other enemies' by their range (BattleView).
local function attackEffectOf(info: FighterInfo): HeroDefinitions.AttackEffect?
	if info.side == "Hero" then
		return HeroDefinitions[info.defId].attackEffect
	end
	local hero = EnemyDefinitions[info.defId].hero
	return if hero then HeroDefinitions[hero].attackEffect else nil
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
		-- Ascended poses can ship before their new ultimate. Keep any base (or the worn skin's base)
		-- pieces the current scene needs until their replacements are uploaded.
		if view.info.side == "Hero" and view.info.ascended then
			local base = HeroArt.of(view.info.defId, false, view.info.skin)
			if base and art ~= base then
				for name, image in base.ultimateEffects do
					if pieces[name] == nil then
						pieces[name] = FighterView.imageArt(image, 1)
					end
				end
			end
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
	return math.clamp(hp / math.max(maxHp, 1), 0, 1)
end

local function energyShare(energy: number): number
	return math.clamp(energy / BattleConfig.ENERGY_MAX, 0, 1)
end

local function formatHp(hp: number): string
	local value = math.max(math.floor(hp + 0.5), 0)
	if value >= 1000000 then
		local text = string.format("%.2f", value / 1000000):gsub("%.?0+$", "")
		return `{text}M`
	elseif value >= 100000 then
		local text = string.format("%.1f", value / 1000):gsub("%.?0+$", "")
		return `{text}K`
	end
	local digits = tostring(value)
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

local function triSequence(top: Color3, mid: Color3, bot: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.42, mid),
		ColorSequenceKeypoint.new(1, bot),
	})
end

local function hpGradientColor(side: BattleTypes.Side, share: number): ColorSequence
	if side == "Hero" then
		if share <= 0.25 then
			return triSequence(HERO_HP_LOW_TOP, HERO_HP_LOW_MID, HERO_HP_LOW_BOT)
		elseif share <= 0.5 then
			return triSequence(HERO_HP_MID_TOP, HERO_HP_MID_MID, HERO_HP_MID_BOT)
		end
		return triSequence(HERO_HP_TOP, HERO_HP_MID, HERO_HP_BOT)
	end
	return triSequence(ENEMY_HP_TOP, ENEMY_HP_MID, ENEMY_HP_BOT)
end

local function readyRimSequence(heroColor: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, heroColor),
		ColorSequenceKeypoint.new(0.32, READY_GOLD),
		ColorSequenceKeypoint.new(0.5, READY_GOLD_LIGHT),
		ColorSequenceKeypoint.new(0.68, READY_GOLD),
		ColorSequenceKeypoint.new(1, heroColor),
	})
end

local function addQuarterTicks(parent: Instance, heightScale: number, alpha: number)
	for _, frac in { 0.25, 0.5, 0.75 } do
		local tick = Instance.new("Frame")
		tick.Name = "Tick"
		tick.BackgroundColor3 = BAR_INK
		tick.BackgroundTransparency = alpha
		tick.BorderSizePixel = 0
		tick.Position = UDim2.fromScale(frac, 0)
		tick.Size = UDim2.new(0, 1, heightScale, 0)
		tick.ZIndex = 5
		tick.Parent = parent
	end
end

-- Which image frame number `frame` (counting from 1) is on, and where in it.
local function frameRect(art: FighterSprite, frame: number): (string, Vector2)
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	return art.images[(frame - 1) // art.perImage + 1],
		Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y)
end

-- Shows frame number `frame` (counting from 1) of a sprite fighter's sheet. A mirrored sheet's cell
-- is read from its right edge with a negative width, which flips it.
local function showFrame(view: FighterView, frame: number)
	local sprite, art = view.sprite, view.art
	if sprite == nil or art == nil or view.shownFrame == frame then
		return
	end
	view.shownFrame = frame
	local image, offset = frameRect(art, frame)
	sprite.Image = image
	sprite.ImageRectOffset = if view.mirrored then offset + Vector2.new(art.cellSize.X, 0) else offset
end

local function makeSprite(art: FighterSprite, body: Frame, mirrored: boolean): ImageLabel
	local sprite = Instance.new("ImageLabel")
	sprite.Name = "Sprite"
	sprite.BackgroundTransparency = 1
	sprite.Image = art.images[1]
	sprite.ImageRectSize = if mirrored then Vector2.new(-art.cellSize.X, art.cellSize.Y) else art.cellSize
	sprite.ImageRectOffset = if mirrored then Vector2.new(art.cellSize.X, 0) else Vector2.zero
	sprite.ResampleMode = BattleLayout.resampleMode()
	-- Every cell has the feet at its bottom middle, and the body box is the first idle frame, so
	-- sizing the cell against the body box keeps every frame at the same scale and spot.
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(0.5, 1)
	sprite.Size = UDim2.fromScale(art.cellSize.X / art.bodySize.X, art.cellSize.Y / art.bodySize.Y)
	sprite.Parent = body
	return sprite
end

-- Unified Comic-Tech overhead unit plate (forged Origin medallion + metallic beveled HP bar with
-- live HP numbers + hero Special/Energy bar + glowing status badges). `_showOrigin` is kept for
-- call-site compatibility; fighters with an origin now always show their medallion left of the bars.
function FighterView.create(info: FighterInfo, parent: Instance, _showOrigin: boolean, opponent: boolean?): FighterView
	local name, color = nameAndColor(info)
	local art, mirrored = fighterArt(info)
	if opponent then
		mirrored = true
	end
	local boss = FighterView.isBoss(info)
	local facesRight = info.side == "Hero" and not opponent

	local width, height = BLOCK_WIDTH, BLOCK_HEIGHT
	if art then
		local size = onCanvas(art.bodySize)
		width, height = size.X, size.Y
	elseif boss then
		width, height = width * BOSS_BLOCK_SCALE, height * BOSS_BLOCK_SCALE
	end
	-- Fighters on the farther row are drawn smaller, for depth (ROW_SCALE). A dash to the other row
	-- keeps its own row's size.
	local depth = ROW_SCALE[rowOf(info)] * (if info.defId == "WickedClone" then 0.68 else 1)
	width, height = width * depth, height * depth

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
		sprite = makeSprite(art, body, mirrored)
		if info.defId == "WickedClone" then
			sprite.ImageColor3 = Color3.fromRGB(191, 133, 255)
		end
		local enemy = if info.side == "Enemy" then EnemyDefinitions[info.defId] else nil
		if enemy and enemy.ghost then
			-- A see-through, pale copy (Infinity's Star Twin).
			sprite.ImageTransparency = 0.35
			sprite.ImageColor3 = GHOST_COLOR
		elseif enemy and enemy.shade then
			sprite.ImageColor3 = enemy.shade
		end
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

	-- Unified Comic-Tech overhead container (Origin medallion + metallic beveled HP/Special bars
	-- + name + status row) so knockback moves the entire combat unit plate together.
	local hasEnergy = info.side == "Hero" and not boss
	local barHeight = if hasEnergy then HP_BAR_HEIGHT + ENERGY_BAR_HEIGHT else HP_BAR_HEIGHT
	local initialHp = hpShare(info.hp, info.maxHp)
	local initialEnergy = energyShare(info.energy)
	local initialReady = hasEnergy and info.energy >= BattleConfig.ENERGY_MAX
	local origin = originOf(info)
	local showMedallion = not boss and origin ~= nil
	local centerX = if showMedallion then 0.5 + ORIGIN_CENTER_SHIFT / width else 0.5

	local overhead = Instance.new("Frame")
	overhead.Name = "Overhead"
	overhead.AnchorPoint = Vector2.new(0.5, 1)
	overhead.Position = UDim2.fromScale(centerX, -OVERHEAD_GAP / height)
	overhead.Size = UDim2.fromScale(BAR_WIDTH / width, barHeight / height)
	overhead.BackgroundTransparency = 1
	overhead.ZIndex = 6
	overhead.Parent = root
	-- A personal HP bar would give the illusions away.
	overhead.Visible = info.defId ~= "RaidDeceptiveFake"

	local readyAura: Frame? = nil
	if hasEnergy then
		local aura = Instance.new("Frame")
		aura.Name = "ReadyAura"
		aura.AnchorPoint = Vector2.new(0.5, 0.5)
		aura.Position = UDim2.fromScale(0.5, 0.5)
		aura.Size = UDim2.new(1, 7, 1, 7)
		aura.BackgroundColor3 = READY_GOLD
		aura.BackgroundTransparency = 0.62
		aura.BorderSizePixel = 0
		aura.Visible = initialReady
		aura.ZIndex = 0
		aura.Parent = overhead
		local auraCorner = Instance.new("UICorner")
		auraCorner.CornerRadius = UDim.new(0, 4)
		auraCorner.Parent = aura
		local auraGrad = Instance.new("UIGradient")
		auraGrad.Color = ColorSequence.new(color:Lerp(READY_GOLD_LIGHT, 0.55), READY_GOLD)
		auraGrad.Parent = aura
		readyAura = aura
	end

	local barShadow = Instance.new("Frame")
	barShadow.Name = "BarShadow"
	barShadow.BackgroundColor3 = BAR_INK
	barShadow.BackgroundTransparency = 0.30
	barShadow.BorderSizePixel = 0
	barShadow.Position = UDim2.fromOffset(2, 3)
	barShadow.Size = UDim2.fromScale(1, 1)
	barShadow.Visible = not boss
	barShadow.ZIndex = 1
	barShadow.Parent = overhead

	-- Metallic beveled outer rim frame wrapping the HP & Special tracks
	local hpBar = Instance.new("Frame")
	hpBar.Name = "HpBar"
	hpBar.Size = UDim2.fromScale(1, 1)
	hpBar.BackgroundColor3 = Color3.new(1, 1, 1)
	hpBar.BorderSizePixel = 0
	-- A boss's HP shows in the big bar at the top of the screen.
	hpBar.Visible = not boss
	hpBar.ZIndex = 2
	hpBar.Parent = overhead

	local barRimGradient = Instance.new("UIGradient")
	barRimGradient.Rotation = if initialReady then 45 else 90
	barRimGradient.Color = if initialReady
		then readyRimSequence(color)
		elseif info.side == "Hero" then triSequence(HERO_RIM_LIGHT, HERO_RIM_MID, HERO_RIM_DEEP)
		else triSequence(ENEMY_RIM_LIGHT, ENEMY_RIM_MID, ENEMY_RIM_DEEP)
	barRimGradient.Parent = hpBar

	local barStroke = Instance.new("UIStroke")
	barStroke.Color = BAR_INK
	barStroke.Thickness = 2
	barStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	barStroke.LineJoinMode = Enum.LineJoinMode.Miter
	barStroke.Parent = hpBar

	-- Crisp top rim highlight + subtle right-corner rivets on the metallic bezel
	local rimTopHi = Instance.new("Frame")
	rimTopHi.Name = "RimTopHi"
	rimTopHi.BackgroundColor3 = Color3.new(1, 1, 1)
	rimTopHi.BackgroundTransparency = 0.48
	rimTopHi.BorderSizePixel = 0
	rimTopHi.Size = UDim2.new(1, 0, 0, 1)
	rimTopHi.ZIndex = 3
	rimTopHi.Parent = hpBar

	local rimBotLo = Instance.new("Frame")
	rimBotLo.Name = "RimBotLo"
	rimBotLo.BackgroundColor3 = BAR_INK
	rimBotLo.BackgroundTransparency = 0.45
	rimBotLo.BorderSizePixel = 0
	rimBotLo.Position = UDim2.new(0, 0, 1, -1)
	rimBotLo.Size = UDim2.new(1, 0, 0, 1)
	rimBotLo.ZIndex = 3
	rimBotLo.Parent = hpBar

	-- Inner recessed well inset 2px inside the metallic rim
	local barWell = Instance.new("Frame")
	barWell.Name = "Well"
	barWell.Position = UDim2.fromOffset(2, 2)
	barWell.Size = UDim2.new(1, -4, 1, -4)
	barWell.BackgroundColor3 = BAR_INK
	barWell.BorderSizePixel = 0
	barWell.ZIndex = 3
	barWell.Parent = hpBar
	local wellStroke = Instance.new("UIStroke")
	wellStroke.Color = BAR_INK
	wellStroke.Thickness = 1.2
	wellStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	wellStroke.LineJoinMode = Enum.LineJoinMode.Miter
	wellStroke.Parent = barWell

	-- Top HP track inside the recessed well
	local hpTrack = Instance.new("Frame")
	hpTrack.Name = "HpTrack"
	hpTrack.Size = UDim2.fromScale(1, if hasEnergy then HP_BAR_HEIGHT / barHeight else 1)
	hpTrack.BackgroundColor3 = BAR_TRACK
	hpTrack.BorderSizePixel = 0
	hpTrack.ClipsDescendants = true
	hpTrack.ZIndex = 3
	hpTrack.Parent = barWell

	local hpInnerShade = Instance.new("Frame")
	hpInnerShade.Name = "InnerShade"
	hpInnerShade.BackgroundColor3 = BAR_INK
	hpInnerShade.BackgroundTransparency = 0.42
	hpInnerShade.BorderSizePixel = 0
	hpInnerShade.Size = UDim2.new(1, 0, 0, 2)
	hpInnerShade.ZIndex = 5
	hpInnerShade.Parent = hpTrack

	local hpTrail = Instance.new("Frame")
	hpTrail.Name = "Trail"
	hpTrail.Size = UDim2.fromScale(initialHp, 1)
	hpTrail.BackgroundColor3 = HP_TRAIL_COLOR
	hpTrail.BorderSizePixel = 0
	hpTrail.ZIndex = 2
	hpTrail.Parent = hpTrack

	local hpFill = Instance.new("Frame")
	hpFill.Name = "Fill"
	hpFill.Size = UDim2.fromScale(initialHp, 1)
	hpFill.BackgroundColor3 = Color3.new(1, 1, 1)
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 3
	hpFill.Parent = hpTrack

	local hpGradient = Instance.new("UIGradient")
	hpGradient.Color = hpGradientColor(info.side, initialHp)
	hpGradient.Rotation = 90
	hpGradient.Parent = hpFill

	local hpGleam = Instance.new("Frame")
	hpGleam.Name = "Gleam"
	hpGleam.BackgroundColor3 = Color3.new(1, 1, 1)
	hpGleam.BackgroundTransparency = 0.44
	hpGleam.BorderSizePixel = 0
	hpGleam.Size = UDim2.new(1, 0, 0, 2)
	hpGleam.ZIndex = 4
	hpGleam.Parent = hpFill

	local hpShade = Instance.new("Frame")
	hpShade.Name = "Shade"
	hpShade.BackgroundColor3 = BAR_INK
	hpShade.BackgroundTransparency = 0.44
	hpShade.BorderSizePixel = 0
	hpShade.Position = UDim2.new(0, 0, 1, -2)
	hpShade.Size = UDim2.new(1, 0, 0, 2)
	hpShade.ZIndex = 4
	hpShade.Parent = hpFill

	addQuarterTicks(hpTrack, 0.36, 0.56)

	local hpFlash = Instance.new("Frame")
	hpFlash.Name = "HitFlash"
	hpFlash.BackgroundColor3 = Color3.new(1, 1, 1)
	hpFlash.BackgroundTransparency = 1
	hpFlash.BorderSizePixel = 0
	hpFlash.Size = UDim2.fromScale(1, 1)
	hpFlash.ZIndex = 6
	hpFlash.Parent = hpTrack

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Name = "HpText"
	hpLabel.BackgroundTransparency = 1
	hpLabel.Font = Enum.Font.Arcade
	hpLabel.Text = formatHp(info.hp)
	hpLabel.TextScaled = true
	hpLabel.TextColor3 = Color3.new(1, 1, 1)
	hpLabel.TextXAlignment = Enum.TextXAlignment.Center
	hpLabel.TextYAlignment = Enum.TextYAlignment.Center
	hpLabel.Position = UDim2.fromScale(0.05, 0)
	hpLabel.Size = UDim2.fromScale(0.90, if hasEnergy then HP_BAR_HEIGHT / barHeight else 1)
	hpLabel.ZIndex = 7
	hpLabel.Parent = hpBar
	local hpLabelStroke = Instance.new("UIStroke")
	hpLabelStroke.Color = BAR_INK
	hpLabelStroke.Thickness = 1.8
	hpLabelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hpLabelStroke.LineJoinMode = Enum.LineJoinMode.Round
	hpLabelStroke.Parent = hpLabel

	-- Bottom Special / Energy track tucked seamlessly under HP inside the metallic bezel (Heroes)
	local energyFill: Frame? = nil
	local energyGradient: UIGradient? = nil
	local energyTip: Frame? = nil
	local energySweep: Frame? = nil
	local readyBolt: ImageLabel? = nil
	if hasEnergy then
		local energyTrack = Instance.new("Frame")
		energyTrack.Name = "EnergyTrack"
		energyTrack.Position = UDim2.fromScale(0, HP_BAR_HEIGHT / barHeight)
		energyTrack.Size = UDim2.fromScale(1, ENERGY_BAR_HEIGHT / barHeight)
		energyTrack.BackgroundColor3 = ENERGY_TRACK
		energyTrack.BorderSizePixel = 0
		energyTrack.ClipsDescendants = true
		energyTrack.ZIndex = 3
		energyTrack.Parent = barWell

		local divider = Instance.new("Frame")
		divider.Name = "Divider"
		divider.BackgroundColor3 = BAR_INK
		divider.BorderSizePixel = 0
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.ZIndex = 6
		divider.Parent = energyTrack

		local eFill = Instance.new("Frame")
		eFill.Name = "Fill"
		eFill.Position = UDim2.fromOffset(0, 1)
		eFill.Size = UDim2.new(initialEnergy, 0, 1, -1)
		eFill.BackgroundColor3 = Color3.new(1, 1, 1)
		eFill.BorderSizePixel = 0
		eFill.ZIndex = 3
		eFill.Parent = energyTrack

		local eGrad = Instance.new("UIGradient")
		eGrad.Color = if initialReady
			then triSequence(ENERGY_READY_TOP, ENERGY_READY_MID, ENERGY_READY_BOT)
			else triSequence(ENERGY_TOP, ENERGY_MID, ENERGY_BOT)
		eGrad.Rotation = 90
		eGrad.Parent = eFill

		local eGleam = Instance.new("Frame")
		eGleam.Name = "Gleam"
		eGleam.BackgroundColor3 = Color3.new(1, 1, 1)
		eGleam.BackgroundTransparency = 0.42
		eGleam.BorderSizePixel = 0
		eGleam.Size = UDim2.new(1, 0, 0, 1)
		eGleam.ZIndex = 4
		eGleam.Parent = eFill

		-- Bright plasma leading edge spark riding the tip of the charging energy bar
		local tip = Instance.new("Frame")
		tip.Name = "LeadingSpark"
		tip.AnchorPoint = Vector2.new(1, 0)
		tip.Position = UDim2.fromScale(1, 0)
		tip.Size = UDim2.new(0, 3, 1, 0)
		tip.BackgroundColor3 = Color3.fromRGB(225, 255, 255)
		tip.BackgroundTransparency = 0.15
		tip.BorderSizePixel = 0
		tip.Visible = initialEnergy > 0.02 and not initialReady
		tip.ZIndex = 5
		tip.Parent = eFill

		addQuarterTicks(energyTrack, 1, 0.65)

		-- Sweeping diagonal gleam across the Special bar when 100% READY
		local sweep = Instance.new("Frame")
		sweep.Name = "ReadySweep"
		sweep.AnchorPoint = Vector2.new(0.5, 0.5)
		sweep.Position = UDim2.fromScale(-0.3, 0.5)
		sweep.Size = UDim2.fromScale(0.24, 2.4)
		sweep.Rotation = 24
		sweep.BackgroundColor3 = Color3.new(1, 1, 1)
		sweep.BackgroundTransparency = 0.32
		sweep.BorderSizePixel = 0
		sweep.Visible = initialReady
		sweep.ZIndex = 5
		sweep.Parent = energyTrack

		-- Crisp glowing lightning spark perched on the right edge of the bar when ULT is READY
		local bolt = Instance.new("ImageLabel")
		bolt.Name = "ReadyBolt"
		bolt.BackgroundTransparency = 1
		bolt.Image = UiIcons.Power
		bolt.ResampleMode = Enum.ResamplerMode.Pixelated
		bolt.ScaleType = Enum.ScaleType.Fit
		bolt.AnchorPoint = Vector2.new(0.35, 0.5)
		bolt.Position = UDim2.fromScale(1, 0.5)
		bolt.Size = UDim2.fromScale(0.26, 0.92)
		bolt.Visible = initialReady
		bolt.ZIndex = 8
		bolt.Parent = hpBar
		local boltAspect = Instance.new("UIAspectRatioConstraint")
		boltAspect.AspectRatio = 1
		boltAspect.Parent = bolt

		energyFill = eFill
		energyGradient = eGrad
		energyTip = tip
		energySweep = sweep
		readyBolt = bolt
	end

	-- Forged metallic Origin Medallion Socket bolted onto the left edge of the combat plate.
	-- Shown for every fighter that has an origin (both Infinite and Story modes).
	if showMedallion and origin then
		local originColor = Origins.COLORS[origin] or HERO_RIM_MID
		local originSize = if hasEnergy then ORIGIN_SIZE_HERO else ORIGIN_SIZE_ENEMY

		local medallionWrap = Instance.new("Frame")
		medallionWrap.Name = "Origin"
		medallionWrap.BackgroundTransparency = 1
		medallionWrap.AnchorPoint = Vector2.new(1, 0.5)
		medallionWrap.Position = UDim2.new(0, 2, 0.5, 0)
		medallionWrap.Size = UDim2.fromScale(originSize / ASPECT / BAR_WIDTH, originSize / barHeight)
		medallionWrap.ZIndex = 6
		medallionWrap.Parent = hpBar
		local medAspect = Instance.new("UIAspectRatioConstraint")
		medAspect.AspectRatio = 1
		medAspect.Parent = medallionWrap

		local medShadow = Instance.new("Frame")
		medShadow.Name = "Shadow"
		medShadow.BackgroundColor3 = BAR_INK
		medShadow.BackgroundTransparency = 0.30
		medShadow.BorderSizePixel = 0
		medShadow.Position = UDim2.fromOffset(1, 2)
		medShadow.Size = UDim2.fromScale(1, 1)
		medShadow.ZIndex = 1
		medShadow.Parent = medallionWrap

		local medRim = Instance.new("Frame")
		medRim.Name = "Rim"
		medRim.BackgroundColor3 = Color3.new(1, 1, 1)
		medRim.BorderSizePixel = 0
		medRim.Size = UDim2.fromScale(1, 1)
		medRim.ZIndex = 2
		medRim.Parent = medallionWrap
		local medGrad = Instance.new("UIGradient")
		medGrad.Color =
			triSequence(originColor:Lerp(Color3.new(1, 1, 1), 0.45), originColor, originColor:Lerp(BAR_INK, 0.52))
		medGrad.Rotation = 90
		medGrad.Parent = medRim
		local medStroke = Instance.new("UIStroke")
		medStroke.Color = BAR_INK
		medStroke.Thickness = 2
		medStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		medStroke.LineJoinMode = Enum.LineJoinMode.Miter
		medStroke.Parent = medRim

		local medWell = Instance.new("Frame")
		medWell.Name = "Well"
		medWell.Position = UDim2.fromOffset(2, 2)
		medWell.Size = UDim2.new(1, -4, 1, -4)
		medWell.BackgroundColor3 = BAR_TRACK
		medWell.BorderSizePixel = 0
		medWell.ClipsDescendants = true
		medWell.ZIndex = 3
		medWell.Parent = medRim
		local medWellStroke = Instance.new("UIStroke")
		medWellStroke.Color = BAR_INK
		medWellStroke.Thickness = 1.2
		medWellStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		medWellStroke.Parent = medWell

		local medGlow = Instance.new("Frame")
		medGlow.Name = "Glow"
		medGlow.BackgroundColor3 = originColor
		medGlow.BackgroundTransparency = 0.55
		medGlow.BorderSizePixel = 0
		medGlow.Size = UDim2.fromScale(1, 1)
		medGlow.ZIndex = 3
		medGlow.Parent = medWell
		local medGlowFade = Instance.new("UIGradient")
		medGlowFade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.92),
			NumberSequenceKeypoint.new(1, 0.25),
		})
		medGlowFade.Rotation = 90
		medGlowFade.Parent = medGlow

		local originIcon = Instance.new("ImageLabel")
		originIcon.Name = "Icon"
		originIcon.BackgroundTransparency = 1
		originIcon.Image = UiIcons.Origins[origin]
		originIcon.ResampleMode = Enum.ResamplerMode.Pixelated
		originIcon.ScaleType = Enum.ScaleType.Fit
		originIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		originIcon.Position = UDim2.fromScale(0.5, 0.5)
		originIcon.Size = UDim2.fromScale(0.86, 0.86)
		originIcon.ZIndex = 4
		originIcon.Parent = medWell
	end

	-- Name (block enemies without art only), sitting cleanly above the HP bar.
	local showsName = art == nil and not boss
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.AnchorPoint = Vector2.new(0.5, 1)
	nameLabel.Position = UDim2.fromScale(0.5, -0.004 / barHeight)
	nameLabel.Size = UDim2.fromScale(NAME_WIDTH / BAR_WIDTH, NAME_HEIGHT / barHeight)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.Arcade
	nameLabel.Text = string.upper(name)
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.fromRGB(244, 246, 255)
	nameLabel.ZIndex = 5
	-- Fighters with art are recognizable without it, and names of fighters standing close together
	-- overlap.
	nameLabel.Visible = showsName
	nameLabel.Parent = overhead
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = BAR_INK
	nameStroke.Thickness = 2
	nameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	nameStroke.Parent = nameLabel

	-- Status effects row over the HP bar (over the name for block enemies; over the head for bosses).
	local statusBottomY = if boss
		then 1
		elseif showsName then -(0.004 + NAME_HEIGHT + STATUS_ROW_GAP) / barHeight
		else -STATUS_ROW_GAP / barHeight
	local statusRow = Instance.new("Frame")
	statusRow.Name = "Statuses"
	statusRow.AnchorPoint = Vector2.new(0.5, 1)
	statusRow.Position = UDim2.fromScale(0.5, statusBottomY)
	statusRow.Size = UDim2.fromScale(STATUS_ROW_WIDTH / BAR_WIDTH, STATUS_ICON_HEIGHT / barHeight)
	statusRow.BackgroundTransparency = 1
	statusRow.ZIndex = 7
	statusRow.Parent = overhead
	local statusLayout = Instance.new("UIListLayout")
	statusLayout.FillDirection = Enum.FillDirection.Horizontal
	statusLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	statusLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	statusLayout.SortOrder = Enum.SortOrder.LayoutOrder
	statusLayout.Padding = UDim.new(0, 3)
	statusLayout.Parent = statusRow

	root.Parent = parent

	local view: FighterView = {
		info = table.clone(info),
		color = color,
		height = height,
		boss = boss,
		attackEffect = attackEffectOf(info),
		speedster = info.side == "Hero" and HeroDefinitions[info.defId].speedster == true,
		root = root,
		body = body,
		face = face,
		outline = outline,
		art = art,
		mirrored = mirrored,
		sprite = sprite,
		shownFrame = 0,
		attackUntil = 0,
		ultimateUntil = 0,
		hitUntil = 0,
		overhead = overhead,
		barShadow = barShadow,
		readyAura = readyAura,
		hpBar = hpBar,
		barRimGradient = barRimGradient,
		barStroke = barStroke,
		hpTrail = hpTrail,
		hpFill = hpFill,
		hpGradient = hpGradient,
		hpFlash = hpFlash,
		hpLabel = hpLabel,
		energyFill = energyFill,
		energyGradient = energyGradient,
		energyTip = energyTip,
		energySweep = energySweep,
		readyBolt = readyBolt,
		energyReady = initialReady,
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
		path = {},
		trailX = nil,
		trailY = nil,
		dashedAt = 0,
		shakeUntil = 0,
		shaken = false,
		giant = nil,
		held = nil,
		late = {},
		lateEra = 0,
		lateBar = nil,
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

-- Leaves a fading copy of the fighter's picture with its feet at (x, y) (canvas scale), `behind`
-- of its heights back from where it is now. Afterimages go behind every fighter.
local function afterimage(view: FighterView, x: number, y: number, behind: number)
	local sprite = view.sprite
	local layer = view.root.Parent
	if sprite == nil or layer == nil then
		return
	end
	local root = view.root
	local ghost = Instance.new("Frame")
	ghost.Name = "Afterimage"
	ghost.AnchorPoint = root.AnchorPoint
	ghost.Position = UDim2.fromScale(x, y)
	ghost.Size = root.Size
	ghost.BackgroundTransparency = 1
	ghost.ZIndex = 0
	local copy = sprite:Clone()
	copy.Position = UDim2.fromScale(0.5, 1)
	copy.ImageColor3 = SPRITE_COLOR:Lerp(view.color, AFTERIMAGE_TINT)
	local tail = math.clamp(behind / AFTERIMAGE_TAIL_LENGTH, 0, 1) * AFTERIMAGE_TAIL
	copy.ImageTransparency = math.max(sprite.ImageTransparency, AFTERIMAGE_TRANSPARENCY + tail)
	copy.Parent = ghost
	ghost.Parent = layer
	local fade = SceneClock.tweenInfo(AFTERIMAGE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(copy, fade, { ImageTransparency = 1 }):Play()
	SceneClock.delay(AFTERIMAGE_TIME, function()
		ghost:Destroy()
	end)
end

-- A crisp 4-frame 16-bit pixel-art dust puff behind the fighter's back heel as it sets off on a
-- dash; `direction` is 1 if it dashes right, -1 left. Dust goes behind every fighter.
local function kickDust(view: FighterView, direction: number)
	local layer = view.root.Parent
	if layer == nil then
		return
	end
	local feet = view.root.Position
	local height = view.height * DUST_HEIGHT
	local width = height * (DUST_FRAME_W / DUST_FRAME_H)
	local back = -direction
	local flip = direction < 0

	local dust = Instance.new("ImageLabel")
	dust.Name = "DashDust"
	dust.BackgroundTransparency = 1
	dust.BorderSizePixel = 0
	dust.Image = UiIcons.DashDust
	dust.ImageTransparency = 0.18
	dust.ResampleMode = Enum.ResamplerMode.Pixelated
	dust.ScaleType = Enum.ScaleType.Stretch
	dust.ImageRectSize = Vector2.new(if flip then -DUST_FRAME_W else DUST_FRAME_W, DUST_FRAME_H)
	dust.ImageRectOffset = Vector2.new(if flip then DUST_FRAME_W else 0, 0)
	dust.AnchorPoint = Vector2.new(if flip then 0 else 1, 1)
	local start = UDim2.fromScale(feet.X.Scale + back * view.height * 0.06 / ASPECT, feet.Y.Scale + view.height * 0.015)
	dust.Position = start
	dust.Size = UDim2.fromScale(width / ASPECT, height)
	dust.ZIndex = 0
	dust.Parent = layer

	local drift = SceneClock.tweenInfo(DUST_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(dust, drift, {
		Position = start + UDim2.fromScale(back * view.height * DUST_DRIFT / ASPECT, -view.height * 0.025),
	}):Play()
	local fade = SceneClock.tweenInfo(
		DUST_TIME * 0.65,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		0,
		false,
		DUST_TIME * 0.35
	)
	TweenService:Create(dust, fade, { ImageTransparency = 1 }):Play()

	local frameTime = DUST_TIME / DUST_FRAMES
	for frame = 2, DUST_FRAMES do
		SceneClock.delay(frameTime * (frame - 1), function()
			if dust.Parent == nil then
				return
			end
			local offsetX = if flip then frame * DUST_FRAME_W else (frame - 1) * DUST_FRAME_W
			dust.ImageRectOffset = Vector2.new(offsetX, 0)
		end)
	end
	SceneClock.delay(DUST_TIME, function()
		dust:Destroy()
	end)
end

-- Lays afterimages along the way a dashing fighter came since its last one, up to (x, y).
local function trail(view: FighterView, x: number, y: number)
	local fromX, fromY = view.trailX, view.trailY
	if fromX == nil or fromY == nil then
		return
	end
	-- Distances in canvas heights (a canvas width is ASPECT heights).
	local spacing = AFTERIMAGE_SPACING * view.height
	local dx, dy = (x - fromX) * ASPECT, y - fromY
	local length = math.sqrt(dx * dx + dy * dy)
	local count = math.min(math.floor(length / spacing), AFTERIMAGE_MAX)
	if count <= 0 then
		return
	end
	for step = 1, count do
		local share = step * spacing / length
		local ghostX, ghostY = fromX + (x - fromX) * share, fromY + (y - fromY) * share
		afterimage(view, ghostX, ghostY, (length - step * spacing) / view.height)
	end
	local share = count * spacing / length
	view.trailX, view.trailY = fromX + (x - fromX) * share, fromY + (y - fromY) * share
end

-- Draws the fighter where its path has it at `now`; a speedster leaves a trail of afterimages while
-- it dashes.
local function glide(view: FighterView, now: number)
	local path = view.path
	while #path >= 2 and path[2].t <= now do
		table.remove(path, 1)
	end
	local from = path[1]
	if from == nil then
		view.trailX, view.trailY = nil, nil
		return
	end
	local to = path[2]
	local x, y, z = from.x, from.y, from.z
	local dashing = false
	if to and now > from.t and to.t > from.t then
		local alpha = (now - from.t) / (to.t - from.t)
		if to.dash then
			-- Fast start, soft landing.
			alpha = 1 - (1 - alpha) ^ DASH_EASE_POWER
			dashing = true
		end
		x += (to.x - x) * alpha
		y += (to.y - y) * alpha
		if alpha >= 0.5 then
			z = to.z
		end
	end
	if dashing then
		view.dashedAt = now
	end
	if dashing and view.speedster then
		if view.trailX == nil then
			view.trailX, view.trailY = from.x, from.y
		end
		trail(view, x, y)
	else
		view.trailX, view.trailY = nil, nil
	end
	view.root.Position = UDim2.fromScale(x, y)
	view.root.ZIndex = z
	if to == nil then
		-- Arrived: it stands here until the next move.
		table.clear(path)
	end
end

-- Shakes a hit fighter's picture from side to side until its shake runs out.
local function shake(view: FighterView, now: number)
	local sprite = view.sprite
	if sprite == nil then
		return
	end
	if now < view.shakeUntil then
		local side = if math.floor(now * 40) % 2 == 0 then 1 else -1
		sprite.Position = UDim2.fromScale(0.5 + side * SHAKE_SHARE, 1)
		view.shaken = true
	elseif view.shaken then
		view.shaken = false
		sprite.Position = UDim2.fromScale(0.5, 1)
	end
end

-- Moves the fighter along its path, shows the right sprite frame for the moment `now`
-- (os.clock()) and animates a charged hero's overhead overcharge VFX (rotating rim current, pulsing
-- halo, sweeping bar shine).
function FighterView.animate(view: FighterView, now: number)
	glide(view, now)
	shake(view, now)
	if view.alive and view.energyReady then
		local t = 0.5 + 0.5 * math.sin(now * 7.5)
		view.barRimGradient.Rotation = (now * 140 + view.info.id * 55) % 360
		local aura = view.readyAura
		if aura then
			aura.BackgroundTransparency = 0.58 + 0.22 * (1 - t)
		end
		local sweep = view.energySweep
		if sweep then
			local phase = (now * 0.95 + view.info.id * 0.23) % 1.35
			sweep.Position = UDim2.fromScale(-0.25 + phase * 1.15, 0.5)
		end
	end
	local giant = view.giant
	local giantLabel = if giant then giant.label else nil
	if giant and giantLabel then
		-- The giant's own pictures: the slam as it attacks, else the giant standing.
		local slam = giant.slam
		local shown = if slam and now < view.attackUntil then slam else giant.idle
		if shown and giantLabel.Image ~= shown.image then
			giantLabel.Image = shown.image
			giantLabel.Size = UDim2.fromScale(
				shown.size.X.Scale / view.root.Size.X.Scale,
				shown.size.Y.Scale / view.root.Size.Y.Scale
			)
		end
		return
	end
	local art = view.art
	if art == nil or not view.alive or view.stunned or FighterView.isHeld(view) then
		return
	end
	local ultimate, hit = art.ultimate, art.hit
	if ultimate and now < view.ultimateUntil then
		showFrame(view, ultimate)
	elseif now < view.attackUntil or now < view.ultimateUntil then
		showFrame(view, art.attack)
	elseif hit and (if view.shut ~= nil then view.shut else now < view.hitUntil) then
		showFrame(view, hit)
	else
		-- Offset by id so fighters don't all bob in step.
		local step = math.floor(now * IDLE_FPS) + view.info.id
		showFrame(view, art.idle[step % #art.idle + 1])
	end
end

-- Shows the attack pose for `duration` seconds (on the scene's clock inside an ultimate, SceneClock).
function FighterView.attack(view: FighterView, duration: number)
	view.attackUntil = math.max(view.attackUntil, os.clock() + SceneClock.seconds(duration))
end

-- Shows the ultimate pose for `duration` seconds (the attack pose on sheets without one).
function FighterView.ultimatePose(view: FighterView, duration: number)
	view.ultimateUntil = math.max(view.ultimateUntil, os.clock() + SceneClock.seconds(duration))
end

-- One of the fighter's poses as its own picture: the sheet, which cell of it, and how big the cell
-- shows on the canvas. "Idle" is the first idle pose; "Ultimate" is the attack pose on sheets
-- without one; "Down" is how it lies once it has fallen. Nil for fighters without art.
function FighterView.poseImage(
	view: FighterView,
	pose: "Idle" | "Attack" | "Ultimate" | "Down"
): { image: string, rectOffset: Vector2, rectSize: Vector2, size: UDim2 }?
	local art = view.art
	if art == nil then
		return nil
	end
	local frame = if pose == "Idle"
		then art.idle[1]
		elseif pose == "Attack" then art.attack
		elseif pose == "Down" then art.death
		else art.ultimate or art.attack
	local cell = art.cellSize
	local size = onCanvas(cell)
	local image, offset = frameRect(art, frame)
	local mirrored = view.mirrored
	return {
		image = image,
		rectOffset = if mirrored then offset + Vector2.new(cell.X, 0) else offset,
		rectSize = if mirrored then Vector2.new(-cell.X, cell.Y) else cell,
		size = UDim2.fromScale(size.X, size.Y),
	}
end

-- The fighter's look for a copy that fights on its own (FighterScene.Look), nil for one without art.
function FighterView.look(view: FighterView): FighterScene.Look?
	local art = view.art
	if art == nil then
		return nil
	end
	local cell = art.cellSize
	local width = view.root.Size.X.Scale
	-- As big as it stands there: a cell against the body box, as in makeSprite.
	local size = UDim2.fromScale(cell.X / art.bodySize.X * width, cell.Y / art.bodySize.Y * view.height)
	local function pose(frame: number): FighterScene.Pose
		local image, offset = frameRect(art, frame)
		return {
			image = image,
			rectOffset = if view.mirrored then offset + Vector2.new(cell.X, 0) else offset,
			rectSize = if view.mirrored then Vector2.new(-cell.X, cell.Y) else cell,
			size = size,
		}
	end
	local idle = {}
	for _, frame in art.idle do
		table.insert(idle, pose(frame))
	end
	local shoots = view.attackEffect == "Projectile" or (view.attackEffect == nil and view.info.ranged)
	return {
		idle = idle,
		attack = pose(art.attack),
		-- Heroes' sheets face right and enemies' left.
		faces = if view.info.side == "Hero" and not view.mirrored then 1 else -1,
		width = width,
		height = view.height,
		style = if shoots then "Shot" elseif view.info.ranged then "Bolt" else "Melee",
		effect = FighterView.effect(view),
		standing = function(): boolean
			return view.alive
		end,
	}
end

-- How much bigger a giant shows without giant pieces of its own, and how long growing and shrinking
-- take (real seconds).
local GIANT_SCALE = 1.6
local GIANT_GROW_TIME = 0.35
local GIANT_SHRINK_TIME = 0.45

-- A hero's giant form from its ultimate (Ultimate.giant) starts or ends. With its sheet's `giant`
-- piece that picture stands where the hero does (its `slam` piece as it attacks) and the hero's
-- sprite hides; without one, the sprite grows. The HP bar rises over the giant's head. Off, its
-- `sink` piece crumbles into its `pile` where it stood (sand pouring back down), and the hero is
-- himself again.
function FighterView.setGiant(view: FighterView, on: boolean)
	local giant = view.giant
	local overhead = view.overhead
	if on then
		if giant or view.art == nil then
			return
		end
		local pieces = FighterView.ultimatePieces(view)
		local idle = pieces.giant
		local tall = GIANT_SCALE
		local state: Giant = {
			label = nil,
			idle = idle,
			slam = pieces.slam,
			grow = nil,
			barHome = overhead.Position,
		}
		if idle then
			local label = Instance.new("ImageLabel")
			label.Name = "Giant"
			label.BackgroundTransparency = 1
			label.Image = idle.image
			label.ResampleMode = BattleLayout.resampleMode()
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = UDim2.fromScale(0.5, 1)
			label.Size =
				UDim2.fromScale(idle.size.X.Scale / view.root.Size.X.Scale, idle.size.Y.Scale / view.root.Size.Y.Scale)
			label.ZIndex = 2
			label.Parent = view.body
			local scale = Instance.new("UIScale")
			scale.Scale = 0.6
			scale.Parent = label
			TweenService:Create(scale, SceneClock.tweenInfo(GIANT_GROW_TIME, Enum.EasingStyle.Back), { Scale = 1 })
				:Play()
			state.label = label
			tall = idle.size.Y.Scale / view.root.Size.Y.Scale
			local sprite = view.sprite
			if sprite then
				sprite.Visible = false
			end
		else
			local sprite = view.sprite
			if sprite then
				local scale = Instance.new("UIScale")
				scale.Scale = 1
				scale.Parent = sprite
				TweenService
					:Create(
						scale,
						SceneClock.tweenInfo(GIANT_GROW_TIME, Enum.EasingStyle.Back),
						{ Scale = GIANT_SCALE }
					)
					:Play()
				state.grow = scale
			end
		end
		view.giant = state
		TweenService:Create(overhead, SceneClock.tweenInfo(GIANT_GROW_TIME), {
			Position = state.barHome - UDim2.fromScale(0, tall - 1),
		}):Play()
		return
	end
	if giant == nil then
		return
	end
	view.giant = nil
	TweenService:Create(overhead, SceneClock.tweenInfo(GIANT_SHRINK_TIME), { Position = giant.barHome }):Play()
	local grow = giant.grow
	if grow then
		TweenService:Create(grow, SceneClock.tweenInfo(GIANT_SHRINK_TIME, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		SceneClock.delay(GIANT_SHRINK_TIME, grow.Destroy, grow)
	end
	local label = giant.label
	if label then
		local pieces = FighterView.ultimatePieces(view)
		local sink, pile = pieces.sink, pieces.pile
		local function show(piece: EffectArt)
			label.Image = piece.image
			label.Size = UDim2.fromScale(
				piece.size.X.Scale / view.root.Size.X.Scale,
				piece.size.Y.Scale / view.root.Size.Y.Scale
			)
		end
		-- It crumbles where he stood: out of the body, so a falling or lunging hero leaves it behind.
		label.Parent = view.root
		if sink then
			show(sink)
		end
		SceneClock.delay(GIANT_SHRINK_TIME * 0.5, function()
			if pile and label.Parent then
				show(pile)
			end
			TweenService:Create(label, SceneClock.tweenInfo(GIANT_SHRINK_TIME), { ImageTransparency = 1 }):Play()
		end)
		SceneClock.delay(GIANT_SHRINK_TIME * 1.6, label.Destroy, label)
		local sprite = view.sprite
		if sprite then
			sprite.Visible = true
		end
	end
end

-- Whether the hero is in a giant form now.
function FighterView.isGiant(view: FighterView): boolean
	return view.giant ~= nil
end

-- A scene can take the live overhead along with its moving copy of the fighter.
function FighterView.setHidden(view: FighterView, hidden: boolean, flyer: { frame: Frame, picture: ImageLabel }?)
	local release = view.releasePlate
	if release then
		release()
	end
	if hidden and flyer then
		local root, plate = view.root, view.overhead
		local frame, picture = flyer.frame, flyer.picture
		local home = plate.Position
		-- Listen to the actual tween changes. Sampling before the tween step leaves
		-- the plate one frame behind. The frame travels and the picture hops inside it.
		local function follow()
			local delta = frame.Position - root.Position
			local rise = picture.Position.Y.Scale * frame.Size.Y.Scale
			plate.Position = home
				+ UDim2.fromScale(
					delta.X.Scale / root.Size.X.Scale,
					(delta.Y.Scale + rise + view.height - frame.Size.Y.Scale) / view.height
				)
		end
		local function visible()
			plate.Visible = frame.Visible and view.alive
		end
		local blink = frame:GetPropertyChangedSignal("Visible"):Connect(visible)
		visible()
		local travel = frame:GetPropertyChangedSignal("Position"):Connect(follow)
		-- Pym Punch changes size as well as position during the dash.
		local grow = frame:GetPropertyChangedSignal("Size"):Connect(follow)
		local hop = picture:GetPropertyChangedSignal("Position"):Connect(follow)
		local glideHome = root:GetPropertyChangedSignal("Position"):Connect(follow)
		view.releasePlate = function()
			blink:Disconnect()
			plate.Visible = view.alive
			travel:Disconnect()
			grow:Disconnect()
			hop:Disconnect()
			glideHome:Disconnect()
			plate.Position = home
			view.releasePlate = nil
		end
		follow()
	end
	view.body.Visible = not hidden
end

-- Fades the fighter's picture to `transparency` (1 is invisible) over `duration`, for an ultimate
-- where the hero vanishes (Unseen Frenzy). Blocks don't fade.
function FighterView.fade(view: FighterView, transparency: number, duration: number)
	local sprite = view.sprite
	if sprite == nil then
		return
	end
	TweenService:Create(sprite, SceneClock.tweenInfo(duration), { ImageTransparency = transparency }):Play()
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

-- Revivals return to the home row even if a dash ended on the other row.
function FighterView.reviveFeet(view: FighterView, x: number): UDim2
	return UDim2.fromScale(x / BattleConfig.ARENA_WIDTH, rowFeetY(rowOf(view.info)))
end

function FighterView.feet(view: FighterView): UDim2
	local held = view.held
	return if held then view.root.Position + held.shift else view.root.Position
end

-- The middle of the fighter, in canvas scale. Hits land here.
function FighterView.center(view: FighterView): UDim2
	local position = FighterView.feet(view)
	return UDim2.fromScale(position.X.Scale, position.Y.Scale - view.height / 2)
end

-- The fighter's front edge at chest height, in canvas scale. Projectiles start here.
function FighterView.front(view: FighterView): UDim2
	local position = view.root.Position
	local halfWidth = view.root.Size.X.Scale / 2
	local facingRight = view.info.side == "Hero" and not view.mirrored
	local x = position.X.Scale + if facingRight then halfWidth else -halfWidth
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
	-- It glides there (see glide) over `duration`: right after the places it's already on its way
	-- to, or, standing, from where it stands, MOVE_BUFFER later.
	local now = os.clock()
	local path = view.path
	local last = path[#path]
	local dash = towardId ~= nil and closeness ~= nil
	local goalX = x / BattleConfig.ARENA_WIDTH
	local held = if toward then toward.held else nil
	if held and closeness then
		-- Its opponent hangs somewhere else (Borrowed Armor): it goes at it there.
		goalX += held.shift.X.Scale * closeness
		y += held.shift.Y.Scale * closeness
	end
	local at: number
	if last == nil or last.t <= now then
		local here = view.root.Position
		path = { { t = now, x = here.X.Scale, y = here.Y.Scale, z = view.root.ZIndex, dash = false } }
		view.path = path
		at = now + duration + MOVE_BUFFER
		if dash and goalX ~= here.X.Scale and now - view.dashedAt > DUST_REST then
			kickDust(view, if goalX > here.X.Scale then 1 else -1)
		end
	else
		at = last.t + duration
		local soonest = now + duration + MOVE_BUFFER
		if at > soonest then
			at = math.max(soonest, last.t + duration * MOVE_CATCH_UP_SHARE)
		end
	end
	table.insert(path, { t = at, x = goalX, y = y, z = zIndex, dash = dash })
end

-- Seconds until the fighter gets where it's going (0 if it's standing still).
function FighterView.arrivesIn(view: FighterView): number
	local last = view.path[#view.path]
	return if last then math.max(last.t - os.clock(), 0) else 0
end

-- The moment a hit lands: the fighter stops where it is for `seconds` (the rest of its way waits)
-- and holds its pose, and if `shaken` its picture shakes meanwhile.
function FighterView.hitStop(view: FighterView, seconds: number, shaken: boolean)
	local now = os.clock()
	local path = view.path
	if #path >= 2 then
		glide(view, now)
	end
	-- Still on its way (glide empties the path once it has arrived).
	if #path >= 2 then
		local here = view.root.Position
		local stop = { t = now, x = here.X.Scale, y = here.Y.Scale, z = view.root.ZIndex, dash = false }
		local held = table.clone(stop)
		held.t = now + seconds
		local waiting = { stop, held }
		-- glide left path[1] behind it and the rest ahead.
		for index = 2, #path do
			local place = path[index]
			place.t += seconds
			table.insert(waiting, place)
		end
		view.path = waiting
	end
	if view.attackUntil > now then
		view.attackUntil += seconds
	end
	if view.hitUntil > now then
		view.hitUntil += seconds
	end
	if shaken then
		view.shakeUntil = math.max(view.shakeUntil, now + seconds)
	end
end

-- A quick push toward the target and back, for melee attacks: out in `outTime`, held there for
-- `hold` seconds (the hit's stop), then back in `backTime`.
function FighterView.lunge(view: FighterView, towardX: number, outTime: number, hold: number, backTime: number)
	local direction = if towardX >= FighterView.arenaX(view) then 1 else -1
	local out = SceneClock.tweenInfo(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(view.body, out, { Position = UDim2.fromScale(LUNGE_DISTANCE * direction, 0) }):Play()
	SceneClock.delay(outTime + hold, function()
		-- A fallen block's body is falling (FighterView.die).
		if not view.alive and view.art == nil then
			return
		end
		local back = SceneClock.tweenInfo(backTime, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		TweenService:Create(view.body, back, { Position = UDim2.fromScale(0, 0) }):Play()
	end)
end

-- Shield Charge: the fighter (its body and overhead gauge/statuses) is thrown back, away from the
-- hit, stays there a moment and slides back to its place. Only the picture moves: the battle keeps
-- the fighter in its place, stunned meanwhile. `direction` is 1 to throw it right, -1 left;
-- `distance` is how far, in its widths (KNOCKBACK_DISTANCE if left out; Kingpin's Crush throws
-- the front enemy farther).
function FighterView.knockBack(view: FighterView, direction: number, distance: number?)
	if not view.alive or view.held then
		return
	end
	local away = (distance or KNOCKBACK_DISTANCE) * direction
	local overhead = view.overhead
	local barHome = UDim2.fromScale(overhead.Position.X.Scale, overhead.Position.Y.Scale)
	local out = SceneClock.tweenInfo(KNOCKBACK_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(view.body, out, { Position = UDim2.fromScale(away, 0) }):Play()
	TweenService:Create(overhead, out, { Position = barHome + UDim2.fromScale(away, 0) }):Play()
	SceneClock.delay(KNOCKBACK_TIME + KNOCKBACK_HOLD, function()
		-- A fighter that fell meanwhile falls where it is.
		if not view.alive then
			return
		end
		local back = SceneClock.tweenInfo(KNOCKBACK_RETURN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		TweenService:Create(view.body, back, { Position = UDim2.fromScale(0, 0) }):Play()
		TweenService:Create(overhead, back, { Position = barHome }):Play()
	end)
end

-- Borrowed Armor: the fighter's picture (its body and its bars) is dragged in front of `by` and hangs
-- there until it's let go (`by` nil). The battle keeps the fighter in its place, stunned meanwhile.
function FighterView.hold(view: FighterView, by: FighterView?)
	local held = view.held
	if by == nil then
		if held then
			view.held = nil
			view.root.ZIndex = held.z
			local back = SceneClock.tweenInfo(HOLD_BACK_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(view.body, back, { Position = UDim2.fromScale(0, 0) }):Play()
			TweenService:Create(view.overhead, back, { Position = held.barHome }):Play()
		end
		return
	end
	if held or not view.alive then
		return
	end
	local front, feet = FighterView.front(by), FighterView.feet(by)
	local width = view.root.Size.X.Scale
	local side = if front.X.Scale >= feet.X.Scale then 1 else -1
	local goal = UDim2.fromScale(front.X.Scale + side * width * HOLD_GAP, feet.Y.Scale + HOLD_DOWN)
	local shift = goal - view.root.Position
	local offset = UDim2.fromScale(shift.X.Scale / width, shift.Y.Scale / view.height)
	view.held = { shift = shift, barHome = view.overhead.Position, z = view.root.ZIndex }
	view.root.ZIndex = by.root.ZIndex + 1
	local drag = SceneClock.tweenInfo(HOLD_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	TweenService:Create(view.body, drag, { Position = offset }):Play()
	TweenService:Create(view.overhead, drag, { Position = view.overhead.Position + offset }):Play()
end

-- The violet end of its HP that damage on its way is going to take.
local function showLate(view: FighterView)
	local total = 0
	for _, damage in view.late do
		total += damage
	end
	local bar = view.lateBar
	if total <= 0 then
		if bar then
			bar.Visible = false
		end
		return
	end
	if bar == nil then
		local made = Instance.new("Frame")
		made.Name = "Late"
		made.AnchorPoint = Vector2.new(1, 0)
		made.BackgroundColor3 = LATE_COLOR
		made.BorderSizePixel = 0
		made.ZIndex = 4
		made.Parent = view.hpFill.Parent
		view.lateBar = made
		bar = made
	end
	local share = hpShare(view.info.hp, view.info.maxHp)
	local piece = bar :: Frame
	piece.Position = UDim2.fromScale(share, 0)
	piece.Size = UDim2.fromScale(math.min(share, total / math.max(view.info.maxHp, 1)), 1)
	piece.Visible = true
end

-- Damage that gets to the fighter later (Phantom). `era`: the view's lateEra when the battle dealt the
-- hit. It may have been called off while the shot was still flying.
function FighterView.putOff(view: FighterView, damage: number, era: number)
	if era ~= view.lateEra then
		return
	end
	table.insert(view.late, damage)
	showLate(view)
end

-- The oldest of it got here (each takes as long as the next)...
function FighterView.lateLands(view: FighterView)
	table.remove(view.late, 1)
	showLate(view)
end

-- ...or none of it ever will.
function FighterView.forgetLate(view: FighterView)
	view.lateEra += 1
	table.clear(view.late)
	showLate(view)
end

local function setHp(view: FighterView, hp: number, instant: boolean?, restoreTime: number?)
	local previous = view.info.hp
	view.info.hp = hp
	if #view.late > 0 then
		showLate(view)
	end
	local share = hpShare(hp, view.info.maxHp)
	view.hpGradient.Color = hpGradientColor(view.info.side, share)
	view.hpLabel.Text = formatHp(hp)
	local goal = { Size = UDim2.fromScale(share, 1) }
	if instant then
		view.hpFill.Size = goal.Size
		view.hpTrail.Size = goal.Size
		return
	end
	TweenService:Create(view.hpFill, SceneClock.tweenInfo(restoreTime or 0.10, Enum.EasingStyle.Quad), goal):Play()
	if hp < previous then
		-- Punchy white flash on impact + delayed golden damage catch-up trail
		view.hpFlash.BackgroundColor3 = Color3.new(1, 1, 1)
		view.hpFlash.BackgroundTransparency = 0.35
		TweenService
			:Create(view.hpFlash, SceneClock.tweenInfo(0.11, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
			:Play()
		TweenService:Create(
			view.hpTrail,
			SceneClock.tweenInfo(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.08),
			goal
		):Play()
	else
		if hp > previous then
			view.hpFlash.BackgroundColor3 = HEAL_FLASH_COLOR
			view.hpFlash.BackgroundTransparency = 0.42
			TweenService
				:Create(view.hpFlash, SceneClock.tweenInfo(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
				:Play()
		end
		TweenService:Create(view.hpTrail, SceneClock.tweenInfo(restoreTime or 0.12, Enum.EasingStyle.Quad), goal):Play()
	end
end

-- Updates a hero's floating Special / Energy bar (charging electric cyan with leading plasma spark
-- -> blazing solar gold with animated rotating rim, aura, sweep & bolt icon when 100% READY).
function FighterView.setEnergy(view: FighterView, energy: number)
	view.info.energy = energy
	local fill = view.energyFill
	local grad = view.energyGradient
	if fill == nil or grad == nil then
		return
	end
	local share = energyShare(energy)
	local ready = view.alive and energy >= BattleConfig.ENERGY_MAX
	view.energyReady = ready
	grad.Color = if ready
		then triSequence(ENERGY_READY_TOP, ENERGY_READY_MID, ENERGY_READY_BOT)
		else triSequence(ENERGY_TOP, ENERGY_MID, ENERGY_BOT)
	if ready then
		view.barRimGradient.Color = readyRimSequence(view.color)
	else
		view.barRimGradient.Rotation = 90
		view.barRimGradient.Color = triSequence(HERO_RIM_LIGHT, HERO_RIM_MID, HERO_RIM_DEEP)
	end
	if view.readyAura then
		view.readyAura.Visible = ready
	end
	if view.energySweep then
		view.energySweep.Visible = ready
	end
	if view.readyBolt then
		view.readyBolt.Visible = ready
	end
	if view.energyTip then
		view.energyTip.Visible = share > 0.02 and not ready
	end
	TweenService:Create(fill, SceneClock.tweenInfo(0.14, Enum.EasingStyle.Quad), {
		Size = UDim2.new(share, 0, 1, -1),
	}):Play()
end

-- The fighter's normal color, after a flash.
local function restoreColor(view: FighterView)
	local sprite = view.sprite
	if sprite then
		-- Frozen and time-stopped show over a stun (a Time stop shows the stun art too).
		sprite.ImageColor3 = if not view.alive
			then FALLEN_COLOR
			elseif view.dark then DARK_COLOR
			elseif view.statusIcons.Freeze then FROZEN_COLOR
			elseif view.statusIcons.TimeStop then TIME_STOP_COLOR
			elseif view.stunned then STUNNED_COLOR
			elseif view.info.defId == "WickedClone" then Color3.fromRGB(191, 133, 255)
			elseif view.info.side == "Enemy" and EnemyDefinitions[view.info.defId].ghost then GHOST_COLOR
			else view.tint or (view.info.side == "Enemy" and EnemyDefinitions[view.info.defId].shade) or SPRITE_COLOR
	else
		view.body.BackgroundColor3 = view.color
	end
end

-- Puts the fighter's lights out, or on again.
function FighterView.setDark(view: FighterView, dark: boolean)
	view.dark = dark
	restoreColor(view)
end

-- Its picture takes `color` (as rock, or red hot) until this is called with nil. A hit's flash, a stun and
-- the like still show over it.
function FighterView.setTint(view: FighterView, color: Color3?)
	view.tint = color
	restoreColor(view)
end

function FighterView.takeHit(view: FighterView, hpAfter: number)
	-- Hits can land out of order (projectiles take time), so HP only goes down here. One from before it stood up
	-- again (rise) leaves the new HP alone.
	setHp(view, math.min(math.max(hpAfter, view.newest or 0), view.info.hp))
	local sprite = view.sprite
	if sprite then
		view.hitUntil = os.clock() + HIT_POSE_TIME
		sprite.ImageColor3 = SPRITE_FLASH_COLOR
	else
		view.body.BackgroundColor3 = BLOCK_FLASH_COLOR
	end
	SceneClock.delay(FLASH_TIME, restoreColor, view)
end

-- HP it spends itself with every swing: the bar goes down, without the flash and the hurt pose of a hit.
function FighterView.spend(view: FighterView, hpAfter: number)
	setHp(view, math.min(hpAfter, view.info.hp))
end

-- It grew for good (Passives' Grow): more max HP, and that much HP with it.
function FighterView.setMaxHp(view: FighterView, hp: number, maxHp: number)
	view.info.maxHp = maxHp
	if view.alive then
		setHp(view, hp)
	end
end

-- The guild boss is back a level higher, with new HP. From now on `newest` is what the battle last said it has left.
function FighterView.rise(view: FighterView, hp: number, maxHp: number)
	view.newest = hp
	FighterView.setMaxHp(view, hp, maxHp)
end

function FighterView.heal(view: FighterView, hp: number, restoreTime: number?)
	setHp(view, hp, false, restoreTime)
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
			SceneClock.tweenInfo(TILE_CYCLE / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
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
		TweenService:Create(label, SceneClock.tweenInfo(0.16, Enum.EasingStyle.Back), {
			Position = UDim2.fromScale(0.5, 1 - METER_UP),
		}):Play()
	elseif not on and boost then
		view.boost = nil
		view.boostMeter = nil
		TweenService:Create(boost, SceneClock.tweenInfo(0.2), { ImageTransparency = 1 }):Play()
		SceneClock.delay(0.2, boost.Destroy, boost)
		if gauge then
			-- The meter flattens and goes out.
			TweenService:Create(gauge, SceneClock.tweenInfo(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = UDim2.fromScale(gauge.Size.X.Scale, 0),
				ImageTransparency = 1,
			}):Play()
			SceneClock.delay(0.2, gauge.Destroy, gauge)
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
	TweenService:Create(gauge, SceneClock.tweenInfo(0.16), { ImageTransparency = METER_TRANSPARENCY }):Play()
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
		TweenService:Create(spark, SceneClock.tweenInfo(0.16, Enum.EasingStyle.Linear), {
			Position = gauge.Position - UDim2.fromScale(half, 0),
			ImageTransparency = 0.6,
		}):Play()
		SceneClock.delay(0.16, spark.Destroy, spark)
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
		TweenService:Create(label, SceneClock.tweenInfo(0.18, Enum.EasingStyle.Back), { Size = full, Rotation = 0 })
			:Play()
		SceneClock.delay(0.18, function()
			if view.shield == label then
				TweenService:Create(
					label,
					SceneClock.tweenInfo(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Rotation = BRACE_FLEX }
				):Play()
			end
		end)
	elseif not on and shield then
		view.shield = nil
		TweenService:Create(shield, SceneClock.tweenInfo(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromScale(shield.Size.X.Scale, 0.08),
			ImageTransparency = 1,
		}):Play()
		SceneClock.delay(0.2, shield.Destroy, shield)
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
	TweenService:Create(brace, SceneClock.tweenInfo(0.05, Enum.EasingStyle.Quad), {
		Position = home - UDim2.fromScale(across(view, BRACE_PRESS), 0),
		Size = UDim2.fromScale(full.X.Scale * 0.7, full.Y.Scale),
	}):Play()
	SceneClock.delay(0.05, function()
		if view.shield == brace then
			TweenService:Create(brace, SceneClock.tweenInfo(0.12, Enum.EasingStyle.Back), {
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
		TweenService:Create(spark, SceneClock.tweenInfo(0.18), { ImageTransparency = 1 }):Play()
		SceneClock.delay(0.18, spark.Destroy, spark)
	end
end

-- Shield Wall: a see-through bubble around the fighter while it lasts. With `dome` (Reactor
-- Barrier's art) the fighter stands under that dome instead, `transparency` see-through
-- (DOME_TRANSPARENCY if left out; a pale dome needs more, or it hides the fighter). With `brace`,
-- `dome` is Elastic Wall's crescent, drawn as a brace in front of the fighter (setBrace).
function FighterView.setShield(view: FighterView, on: boolean, dome: EffectArt?, transparency: number?, brace: boolean?)
	local shield = view.shield
	-- (A bubble or dome that ends as a brace would is still taken down below: setBrace can only fold its own.)
	if (on and brace) or (shield and shield:GetAttribute("Brace")) then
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
		TweenService:Create(pop, SceneClock.tweenInfo(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
		TweenService:Create(pop, SceneClock.tweenInfo(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
		TweenService:Create(pulse, SceneClock.tweenInfo(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SceneClock.delay(0.3, function()
			if pulse.Parent then
				TweenService:Create(
					pulse,
					SceneClock.tweenInfo(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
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
local SHELL_UP = 0.55
local SHELL_TRANSPARENCY = 0.53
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
		SceneClock.tweenInfo(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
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
		-- His sheet has a dedicated green double. Allies mirror their own idle pose.
		local clone = if view.info.defId == "DeceptiveGod" then FighterView.ultimatePieces(view).clone else nil
		if clone then
			label.Image = clone.image
		else
			label.Image = pose.image
			label.ImageRectOffset = pose.rectOffset
			label.ImageRectSize = pose.rectSize
			label.ImageColor3 = DECOY_COLOR
		end
		label.ImageTransparency = 1
		label.ResampleMode = BattleLayout.resampleMode()
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Size = if clone
			then UDim2.fromScale(
				DECOY_SIZE * view.height * clone.size.X.Scale / (view.root.Size.X.Scale * clone.size.Y.Scale),
				DECOY_SIZE
			)
			else UDim2.fromScale(sprite.Size.X.Scale * DECOY_SIZE, sprite.Size.Y.Scale * DECOY_SIZE)
		-- Behind the fighter.
		label.ZIndex = 0
		label.Parent = view.root
		view.decoy = label
		-- It slides out from behind the fighter.
		label.Position = UDim2.fromScale(0.5, 1)
		TweenService:Create(label, SceneClock.tweenInfo(0.18, Enum.EasingStyle.Quad), {
			Position = decoyHome(view),
			ImageTransparency = DECOY_TRANSPARENCY,
		}):Play()
		local misses = view.decoyMisses
		SceneClock.delay(0.18, function()
			if view.decoy == label and view.decoyMisses == misses then
				swayDecoy(view, label)
			end
		end)
	elseif not on and decoy then
		view.decoy = nil
		TweenService:Create(
			decoy,
			SceneClock.tweenInfo(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.5, 1), ImageTransparency = 1 }
		):Play()
		SceneClock.delay(0.2, decoy.Destroy, decoy)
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
	TweenService:Create(decoy, SceneClock.tweenInfo(0.08), { Position = slip, ImageTransparency = 0.25 }):Play()
	SceneClock.delay(0.08, function()
		if view.decoy == decoy and view.decoyMisses == miss then
			TweenService:Create(
				decoy,
				SceneClock.tweenInfo(DECOY_FOLD_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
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
		TweenService:Create(grow, SceneClock.tweenInfo(0.12, Enum.EasingStyle.Back), { Scale = 1.2 }):Play()
		TweenService
			:Create(
				spark,
				SceneClock.tweenInfo(0.14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.12),
				{
					ImageTransparency = 1,
				}
			)
			:Play()
		SceneClock.delay(0.3, spark.Destroy, spark)
	end
	SceneClock.delay(0.08 + DECOY_FOLD_TIME + 0.04, function()
		if view.decoy ~= decoy or view.decoyMisses ~= miss then
			return
		end
		decoy.ZIndex = 0
		decoy.Size = full
		decoy.ImageTransparency = 1
		swayDecoy(view, decoy)
		TweenService:Create(decoy, SceneClock.tweenInfo(DECOY_FORM_TIME), { ImageTransparency = DECOY_TRANSPARENCY })
			:Play()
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
		TweenService:Create(scale, SceneClock.tweenInfo(0.24, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SceneClock.delay(0.24, function()
			if scale.Parent then
				TweenService:Create(
					scale,
					SceneClock.tweenInfo(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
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
	TweenService:Create(bubble, SceneClock.tweenInfo(0.05, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(size.X.Scale - dent, size.Y.Scale),
		Position = home - UDim2.fromScale(direction * dent / 2, 0),
	}):Play()
	SceneClock.delay(0.05, function()
		if view.bubble == bubble then
			TweenService:Create(bubble, SceneClock.tweenInfo(0.13, Enum.EasingStyle.Back), {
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
	TweenService:Create(bubble, SceneClock.tweenInfo(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.fromScale(size.X.Scale * 0.88, size.Y.Scale * 0.88),
	}):Play()
	SceneClock.delay(0.06, function()
		if rims == nil or bubble.Parent == nil or bubble.Parent ~= view.root then
			TweenService:Create(bubble, SceneClock.tweenInfo(0.15), { ImageTransparency = 1 }):Play()
			SceneClock.delay(0.15, bubble.Destroy, bubble)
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
			TweenService:Create(arc, SceneClock.tweenInfo(SHELL_POP_TIME, Enum.EasingStyle.Quad), {
				Position = middle + UDim2.fromScale(x * across(view, out), y * out),
				Rotation = x * y * 35,
				ImageTransparency = 1,
			}):Play()
			SceneClock.delay(SHELL_POP_TIME, arc.Destroy, arc)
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
		SceneClock.spawn(function()
			local lit = 0
			while view.receiver == frame do
				if os.clock() >= view.receiverPingUntil then
					lit = lit % #labels + 1
					for index, label in labels do
						label.ImageTransparency = if index == lit then RECEIVER_LIT else RECEIVER_DIM
					end
				end
				SceneClock.wait(RECEIVER_STEP)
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
				SceneClock.tweenInfo(
					0.05,
					Enum.EasingStyle.Linear,
					Enum.EasingDirection.In,
					0,
					false,
					(index - 1) * 0.05
				),
				{ ImageTransparency = 1 }
			):Play()
		end
		SceneClock.delay(0.2, receiver.Destroy, receiver)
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
			SceneClock.delay((index - 1) * 0.04, function()
				label.ImageTransparency = 0
				TweenService:Create(label, SceneClock.tweenInfo(0.12), { ImageTransparency = RECEIVER_DIM }):Play()
			end)
		end
	end
end

-- Keep the left half anchored. The strips of the right half scatter and reassemble
-- without moving the real fighter, its status icons or its HP bar.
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
	holder.Parent = root

	local function strip(x: number, y: number, height: number): Frame
		local slice = Instance.new("Frame")
		slice.BackgroundTransparency = 1
		slice.ClipsDescendants = true
		slice.Position = UDim2.fromScale(x, y)
		slice.Size = UDim2.fromScale(0.5, height)
		slice.Parent = holder
		local band = body:Clone()
		band.Size = UDim2.fromScale(2, 1 / height)
		band.Position = UDim2.fromScale(-2 * x, -y / height)
		band.Parent = slice
		return slice
	end
	strip(0, 0, 1)
	for i = 1, GLITCH_SLICES do
		local slice = strip(0.5, (i - 1) / GLITCH_SLICES, 1 / GLITCH_SLICES)
		local home = slice.Position
		local drift = UDim2.fromScale(0.14 + (i * 7 % 11) * 0.052, -0.05 - (i * 3 % 7) * 0.022)
		local delay = i * duration * 0.018
		SceneClock.delay(delay, function()
			if not slice.Parent then
				return
			end
			TweenService:Create(slice, SceneClock.tweenInfo(duration * 0.34), { Position = home + drift }):Play()
			SceneClock.delay(duration * 0.34, function()
				if not slice.Parent then
					return
				end
				slice.Visible = false
				SceneClock.delay(duration * 0.18, function()
					if not slice.Parent then
						return
					end
					slice.Visible = true
					TweenService:Create(slice, SceneClock.tweenInfo(duration * 0.28), { Position = home }):Play()
				end)
			end)
		end)
	end
	body.Visible = false
	SceneClock.delay(duration, function()
		holder:Destroy()
		if body.Parent then
			body.Visible = true
		end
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
	TweenService:Create(object, SceneClock.tweenInfo(duration, style or Enum.EasingStyle.Quad), goal):Play()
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
		SceneClock.delay(0.05, function()
			TweenService:Create(
				label,
				SceneClock.tweenInfo(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Size = UDim2.fromScale(0, 0), ImageTransparency = 1 }
			):Play()
		end)
		SceneClock.delay(0.21, label.Destroy, label)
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
		local info = SceneClock.tweenInfo(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(behind, info, { Size = UDim2.fromScale(0, 0), Rotation = behind.Rotation + 90 }):Play()
		TweenService:Create(face, info, { Size = UDim2.fromScale(0, 0) }):Play()
		SceneClock.delay(0.14, behind.Destroy, behind)
		SceneClock.delay(0.14, face.Destroy, face)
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
		SceneClock.tweenInfo(BRAIN_BREATH / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.fromScale(size.X.Scale * BRAIN_BIG, size.Y.Scale * BRAIN_BIG) }
	)
	local ended = false
	SceneClock.delay(0.12, function()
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
		SceneClock.delay(0.16, label.Destroy, label)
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
		SceneClock.tweenInfo(WEIGHT_TUG / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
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
			SceneClock.tweenInfo(WEIGHT_TUG / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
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
		SceneClock.delay(0.18, ring.Destroy, ring)
		for k, label in plates do
			local side = if k == 1 then -1 else 1
			play(label, 0.18, {
				Position = UDim2.fromScale(0.5 + side * across(view, WEIGHT_OUT + 0.22), y - 0.1),
				Rotation = label.Rotation + side * 40,
				ImageTransparency = 1,
			})
			SceneClock.delay(0.18, label.Destroy, label)
		end
	end
end

-- Stunned: the fighter is frozen and pale, with `stun`'s art on it while it lasts.
-- Frozen or time-stopped: it stands still, tinted (a stun shows its own art: setStunned).
function FighterView.isHeld(view: FighterView): boolean
	return view.statusIcons.Freeze ~= nil or view.statusIcons.TimeStop ~= nil
end

-- Shows or takes away a status effect's badge (in StatusEffects.ORDER along the row). A new one
-- pops in with an effect-colored glow halo, crisp drop shadow and flash; expiring badges shrink out.
function FighterView.setStatus(view: FighterView, effect: StatusEffects.Effect, on: boolean)
	local icon = view.statusIcons[effect]
	if on and view.alive then
		if icon then
			return
		end
		local def = StatusEffects.DEFINITIONS[effect]
		local accent = if def then def.color else READY_GOLD

		local chip = Instance.new("Frame")
		chip.Name = effect
		chip.BackgroundTransparency = 1
		chip.BorderSizePixel = 0
		chip.LayoutOrder = table.find(StatusEffects.ORDER, effect) or 0
		chip.SizeConstraint = Enum.SizeConstraint.RelativeYY
		chip.Size = UDim2.fromScale(1, 1)
		chip.ZIndex = 7

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = chip

		local shadow = Instance.new("Frame")
		shadow.Name = "Shadow"
		shadow.BackgroundColor3 = BAR_INK
		shadow.BackgroundTransparency = 0.24
		shadow.BorderSizePixel = 0
		shadow.Position = UDim2.fromOffset(1, 2)
		shadow.Size = UDim2.fromScale(1, 1)
		shadow.ZIndex = 1
		shadow.Parent = chip

		-- Soft rounded effect-colored outer halo behind the 16x16 pixel badge
		local glow = Instance.new("Frame")
		glow.Name = "Glow"
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.new(1, 4, 1, 4)
		glow.BackgroundColor3 = accent
		glow.BackgroundTransparency = 0.50
		glow.BorderSizePixel = 0
		glow.ZIndex = 2
		glow.Parent = chip
		local glowCorner = Instance.new("UICorner")
		glowCorner.CornerRadius = UDim.new(0, 4)
		glowCorner.Parent = glow

		local label = Instance.new("ImageLabel")
		label.Name = "Icon"
		label.BackgroundTransparency = 1
		label.Image = UiIcons.Status[effect] or ""
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.ScaleType = Enum.ScaleType.Fit
		label.Size = UDim2.fromScale(1, 1)
		label.ZIndex = 3
		label.Parent = chip

		-- Quick application gleam flash
		local flash = Instance.new("Frame")
		flash.Name = "PopFlash"
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 0.25
		flash.BorderSizePixel = 0
		flash.Size = UDim2.fromScale(1, 1)
		flash.ZIndex = 4
		flash.Parent = chip
		TweenService:Create(flash, SceneClock.tweenInfo(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
			:Play()
		SceneClock.delay(0.16, flash.Destroy, flash)

		local pop = Instance.new("UIScale")
		pop.Name = "Pop"
		pop.Scale = STATUS_POP_SCALE
		pop.Parent = chip
		chip.Parent = view.statusRow
		TweenService:Create(pop, SceneClock.tweenInfo(STATUS_POP_TIME, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		view.statusIcons[effect] = chip
		if effect == "Hex" then
			local rune = Instance.new("ImageLabel")
			rune.Name = "HexRune"
			rune.Image = SpriteSheets.enemies.RaidDrDemise.ultimateEffects.hexRune.image
			rune.AnchorPoint = Vector2.new(0.5, 0.5)
			rune.BackgroundTransparency = 1
			rune.Size = UDim2.fromScale(0.27, 0.27)
			rune.SizeConstraint = Enum.SizeConstraint.RelativeYY
			rune.Position = UDim2.fromScale(0.5, -0.51)
			rune.ZIndex = 7
			rune.Parent = view.root
			TweenService:Create(
				rune,
				SceneClock.tweenInfo(0.68, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ ImageTransparency = 0.72 }
			):Play()
			chip.Destroying:Once(function()
				rune:Destroy()
			end)
		elseif effect == "Undying" and view.info.defId == "CorveGlavius" and view.info.ascended then
			local piece = FighterView.ultimatePieces(view).aura
			if piece then
				local glaiveGlow = Instance.new("ImageLabel")
				glaiveGlow.Name = "GlaiveGlow"
				glaiveGlow.BackgroundTransparency = 1
				glaiveGlow.Image = piece.image
				glaiveGlow.ImageColor3 = Color3.fromRGB(205, 125, 255)
				glaiveGlow.AnchorPoint = Vector2.new(0.5, 0.5)
				glaiveGlow.Position = UDim2.fromScale(0.58, 0.42)
				glaiveGlow.Size = UDim2.fromScale(1.09, 0.28)
				glaiveGlow.Rotation = -32
				glaiveGlow.ZIndex = 4
				glaiveGlow.Parent = view.root
				TweenService:Create(
					glaiveGlow,
					SceneClock.tweenInfo(0.34, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ ImageTransparency = 0.57 }
				):Play()
				chip.Destroying:Once(function()
					glaiveGlow:Destroy()
				end)
			end
		end
	elseif not on and icon then
		view.statusIcons[effect] = nil
		local pop = icon:FindFirstChild("Pop")
		if pop and pop:IsA("UIScale") then
			TweenService
				:Create(pop, SceneClock.tweenInfo(STATUS_FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Scale = 0.01,
				})
				:Play()
			SceneClock.delay(STATUS_FADE_TIME, icon.Destroy, icon)
		else
			icon:Destroy()
		end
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
	view.energyReady = false
	if view.readyAura then
		view.readyAura.Visible = false
	end
	if view.energySweep then
		view.energySweep.Visible = false
	end
	if view.readyBolt then
		view.readyBolt.Visible = false
	end
	view.barRimGradient.Rotation = 90
	view.barRimGradient.Color = if view.info.side == "Hero"
		then triSequence(HERO_RIM_LIGHT, HERO_RIM_MID, HERO_RIM_DEEP)
		else triSequence(ENEMY_RIM_LIGHT, ENEMY_RIM_MID, ENEMY_RIM_DEEP)
	view.overhead.Visible = false
	view.barShadow.Visible = false
	view.hpBar.Visible = false
	view.nameLabel.Visible = false
	FighterView.setShield(view, false)
	FighterView.setBoost(view, false)
	FighterView.setDecoy(view, false)
	FighterView.popBubble(view, nil)
	FighterView.setReceiver(view, false)
	FighterView.setStunned(view, false)
	FighterView.setGiant(view, false)
	FighterView.forgetLate(view)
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
			local fadeInfo = SceneClock.tweenInfo(
				ENEMY_FADE_TIME,
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.In,
				0,
				false,
				ENEMY_LIE_TIME
			)
			TweenService:Create(sprite, fadeInfo, { ImageTransparency = 1 }):Play()
			SceneClock.delay(ENEMY_LIE_TIME + ENEMY_FADE_TIME, function()
				view.root:Destroy()
			end)
		end
		-- Fallen heroes stay lying where they fell until the wave is cleared and they get back up.
		return
	end

	local tweenInfo = SceneClock.tweenInfo(DEATH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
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
	SceneClock.delay(DEATH_TIME, function()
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
function FighterView.revive(view: FighterView, x: number, hp: number, restoreTime: number?)
	for _, tween in view.deathTweens do
		tween:Cancel()
	end
	view.deathTweens = {}
	view.alive = true
	view.dying = false
	view.info.x = x
	table.clear(view.path)
	local held = view.held
	if held then
		view.held = nil
		view.overhead.Position = held.barHome
	end
	view.root.Position = FighterView.reviveFeet(view, x)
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
	view.overhead.Visible = true
	view.barShadow.Visible = not view.boss
	view.hpBar.Visible = not view.boss
	view.nameLabel.Visible = view.art == nil and not view.boss
	if restoreTime then
		setHp(view, 0, true)
		setHp(view, hp, false, restoreTime)
	else
		setHp(view, hp, true)
	end
	FighterView.setEnergy(view, view.info.energy)
end

-- How long a World Boss takes to grow (Galaxus's Titan Form).
local GROW_TIME = 0.6

-- A fighter grows on the screen to `scale` times its size, from its feet, over `seconds` (GROW_TIME if
-- left out): a World Boss (Galaxus's Titan Form, 1.3x), or a hero whose passive makes it grow. 1 brings
-- it back.
function FighterView.setGrow(view: FighterView, scale: number, seconds: number?)
	view.grown = scale
	local sprite = view.sprite
	if sprite == nil then
		return
	end
	local grow = sprite:FindFirstChild("Grow") :: UIScale?
	if grow == nil then
		local made = Instance.new("UIScale")
		made.Name = "Grow"
		made.Scale = 1
		made.Parent = sprite
		grow = made
	end
	if grow then
		local info = SceneClock.tweenInfo(seconds or GROW_TIME, Enum.EasingStyle.Back)
		TweenService:Create(grow, info, { Scale = scale * (view.posed or 1) }):Play()
	end
end

-- A gear ability's scene draws it at `scale` times the size it has in the battle (Shrink and Sting, Stand
-- of the Giant). 1 brings it back.
function FighterView.setScale(view: FighterView, scale: number, seconds: number?)
	view.posed = scale
	FighterView.setGrow(view, view.grown or 1, seconds)
end

-- Infinity's Constellation pieces for 1 to 4 stars (SpriteSheets.enemies.Infinity).
local STAR_PIECES = { "star", "starLine", "starTriangle", "starDiamond" }
local STAR_SCALE = 0.7

-- The stars Infinity set on a hero (Constellation), over its head: the piece for the count, none
-- at 0 (they burst).
function FighterView.setStars(view: FighterView, count: number)
	local hero = view.info.side == "Hero"
	local parent = if hero then view.statusRow else view.root
	local old = parent:FindFirstChild("Stars")
	if old then
		old:Destroy()
	end
	local sheet = SpriteSheets.enemies.Infinity
	local name = STAR_PIECES[math.clamp(count, 0, #STAR_PIECES)]
	local image = if sheet and name then sheet.ultimateEffects[name] else nil
	local art = if image then FighterView.imageArt(image, STAR_SCALE) else nil
	if art == nil then
		return
	end
	local label = Instance.new("ImageLabel")
	label.Name = "Stars"
	label.BackgroundTransparency = 1
	label.Image = art.image
	label.ResampleMode = BattleLayout.resampleMode()
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.ZIndex = 9
	local display: GuiObject = label
	if hero then
		-- Share the existing status row. An extra row would overlap the
		-- rear hero's HP. The painted line has four dots even at two stars.
		local plate = Instance.new("Frame")
		plate.Name = "Stars"
		plate.SizeConstraint = Enum.SizeConstraint.RelativeYY
		plate.Size = UDim2.fromScale(3.12, 1.05)
		plate.BackgroundColor3 = Color3.fromRGB(9, 12, 43)
		plate.BackgroundTransparency = 0.07
		plate.BorderSizePixel = 0
		plate.ZIndex = 7
		plate.Parent = parent
		label.Name = "Mark"
		label.Position = UDim2.fromScale(0.24, 1)
		label.Size = UDim2.fromScale(0.48, 1)
		label.ScaleType = Enum.ScaleType.Fit
		label.Parent = plate
		local charges = Instance.new("TextLabel")
		charges.Name = "Count"
		charges.BackgroundTransparency = 1
		charges.Text = `{count}/{#STAR_PIECES}`
		charges.TextColor3 = if count >= 3 then Color3.fromRGB(255, 215, 100) else Color3.fromRGB(170, 238, 255)
		charges.Font = Enum.Font.GothamBold
		charges.TextScaled = true
		charges.Position = UDim2.fromScale(0.48, 0.06)
		charges.Size = UDim2.fromScale(0.48, 0.88)
		charges.Parent = plate
		display = plate
	else
		label.Position = UDim2.fromScale(0.5, -0.12)
		label.Size =
			UDim2.fromScale(art.size.X.Scale / view.root.Size.X.Scale, art.size.Y.Scale / view.root.Size.Y.Scale)
		label.Parent = parent
	end
	local pop = Instance.new("UIScale")
	pop.Scale = 0.4
	pop.Parent = display
	TweenService:Create(pop, SceneClock.tweenInfo(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

return FighterView
