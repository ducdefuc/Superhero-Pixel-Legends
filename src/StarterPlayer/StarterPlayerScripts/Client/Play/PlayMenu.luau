--!strict
-- The PLAY Mission Select menu, opened from the left-rail PLAY tile.
-- Displays the active battle strip (the Infinite wave, or the story stage) with the team's power and
-- RETURN TO BATTLE, the wide Story banner (its next stage, stars and the next stage's recommended
-- power; PLAY STORY opens the story menu), and the mode cards (INFINITE, WORLD BOSS, RAIDS, ORIGIN
-- BOSS and BOSS RUSH, the owner's order, 2026-12-15, then the ARENA) four to a row, further rows scrolling down with
-- the next row peeking in. A limited event has no card here: the battle screen's LIMITED EVENT button opens
-- it (owner, 2026-12-25). The banner and the cards are drawn like the left rail's tiles, dimmed to
-- soft colours (owner, 2026-12-15): the tiles' hand-pixelled 9-slice faces, hard pixel shadows and
-- square art windows. Each card's art carries a tag with the mode's recommended minimum power,
-- coloured against the team's power. Labels of a kind (titles, lines, buttons, tags) share one text
-- size: each is fitted to its own box on one line, and the group takes the smallest. The gaps
-- between cards match the margins. Built on SuperheroTheme's Comic-Tech Arcade modal system.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local OriginBossDefinitions = require(ReplicatedStorage.Features.OriginBoss.OriginBossDefinitions)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RaidsConfig = require(ReplicatedStorage.Features.Raids.RaidsConfig)
local RaidsDefinitions = require(ReplicatedStorage.Features.Raids.RaidsDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local WorldBossRules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local ArenaMenu = require(script.Parent.Parent.Arena.ArenaMenu)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

export type Callbacks = {
	onReturnToBattle: () -> (),
	onClose: () -> (),
	-- PLAY STORY: the story menu opens.
	onStory: () -> (),
	-- PLAY INFINITE while a story stage is on: back to the Infinite run.
	onInfinite: () -> (),
	-- PLAY BOSS RUSH: the Boss Rush menu opens.
	onBossRush: () -> (),
	-- PLAY ORIGIN BOSS: the Origin Boss menu opens.
	onOriginBoss: () -> (),
	onWorldBoss: () -> (),
	onRaids: () -> (),
	-- PLAY ARENA: the arena opens (only once ArenaMenu.locked lets the player in).
	onArena: () -> (),
}

type Action = "Infinite" | "BossRush" | "OriginBoss" | "WorldBoss" | "Raids" | "Arena"

-- The power tag in a card's art: its colour is the team's standing against the power.
type PowerTag = {
	frame: Frame,
	value: TextLabel,
}

-- The World Boss's state, as the server sends it for the HUD banner (WorldBossBanner.Payload).
export type WorldBossStatus = {
	window: number,
	open: boolean,
	fell: boolean,
	escapesAt: number?,
	endsAt: number,
}

-- Labels that share one text size, and how much of its box's height a label's text may fill.
type SizeGroup = {
	labels: { TextLabel },
	fill: number,
}

export type PlayMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	activeWaveLabel: TextLabel,
	teamPowerLabel: TextLabel,
	infiniteMetaLabel: TextLabel,
	bossRushMetaLabel: TextLabel,
	originBossMetaLabel: TextLabel,
	worldBossMetaLabel: TextLabel,
	arenaMetaLabel: TextLabel,
	-- Something in the arena can be claimed.
	arenaDot: ImageLabel,
	-- The latest World Boss state from the server; until it comes, the window's own times.
	worldBoss: WorldBossStatus?,
	showStoryCover: (key: string, beaten: boolean) -> (),
	storyStageLabel: TextLabel,
	storyMetaLabel: TextLabel,
	storyPowerLabel: TextLabel,
	powerTags: { [string]: PowerTag },
	footerLabel: TextLabel,
	-- Fits every size group again on the next frame.
	refit: () -> (),
	currentWave: number,
	bestWave: number,
	view: PlayerView?,
	-- The story stage being fought ("1-3"), nil in Infinite.
	stage: string?,
}

type ModeCardSpec = {
	name: string,
	title: string,
	banner: string,
	subtitle: string,
	-- The soft colour of its event line.
	lineColor: Color3,
	buttonText: string,
	-- The rail tile sprite its face is drawn with (UiIcons.Slices.Tiles).
	tile: string,
	buttonPalette: SuperheroTheme.ButtonPalette,
	action: Action,
}

local FOOTER = "MORE MODES COMING SOON"
local FONT = Enum.Font.Arcade
-- What the active strip says as it is; anything else being fought is a story stage.
local MODE_STAGES: { [string]: boolean } = {
	["BOSS RUSH"] = true,
	["WORLD BOSS"] = true,
	["ORIGIN BOSS"] = true,
	["RAIDS"] = true,
}
for _, boss in RaidsDefinitions.EVENTS do
	MODE_STAGES[string.upper(boss.name)] = true
end

-- The card grid (owner's sketch, 2026-12-15): at most four cards a row, more rows scroll down.
local CARDS_PER_ROW = 4
-- The margin on both sides of the grid and between cards (the same, as in the owner's reference): a
-- share of the grid's width, at least MIN_GAP pixels. The Story banner spans the cards.
local GAP = 0.016
local MIN_GAP = 10
-- The scroll bar's thickness (it sits in the right margin), the pixels above the first row (for a
-- card's hover lift), and how much of the next row peeks in below the first, as a share of the
-- grid's height.
local SCROLL_BAR = 6
local ROW_PAD = 6
local PEEK = 0.04
-- The tile sprites' scale (the rail tiles use 0.5 at a third of the size), dimmed to soft colours
-- at rest and a little brighter on hover.
local TILE_SCALE = 0.6
local TILE_REST = Color3.fromRGB(112, 112, 124)
local TILE_HOVER = Color3.fromRGB(136, 136, 150)
-- A card's insides, as shares of its face's width (the side margins) and height (each part's top
-- and height).
local CARD_INSET = 0.06
local TITLE_INSET = 0.04
local TITLE_Y, TITLE_H = 0.025, 0.12
local ART_Y, ART_H = 0.155, 0.505
local LINE_Y, LINE_H = 0.675, 0.08
local BUTTON_Y, BUTTON_H = 0.77, 0.155
-- The power tag, as shares of the art window.
local TAG_W, TAG_H = 0.6, 0.16
-- A button's label, as a share of the button's width (the theme's buttons use 0.84).
local BUTTON_LABEL = 0.92
-- How much of a box a label's text may fill: of its height, and of its width (room for the outline).
local FILL_TITLE = 0.9
local FILL_LINE = 0.85
local FILL_BUTTON = 0.85
local FILL_TAG = 0.8
local FILL_STRIP = 0.75
local FILL_WIDTH = 0.94

-- Each boss mode's recommended minimum team power: the recommended power of its easiest fight, read
-- from the mode's own numbers so it follows any retune. Infinite and World Boss scale to the team, so
-- any power can play them (no entry). Story's comes from the next stage (refreshPower).
local MIN_POWER: { [string]: number } = {}
do
	local raids = math.huge
	for _, boss in RaidsDefinitions.BOSSES do
		raids = math.min(raids, RaidsConfig.POWERS[boss.id][1])
	end
	MIN_POWER.Raids = raids
	local origin = math.huge
	for _, tier in OriginBossConfig.TIERS do
		origin = math.min(origin, tier.power)
	end
	MIN_POWER.OriginBoss = origin
	local rush = math.huge
	for _, boss in BossRushDefinitions.BOSSES do
		rush = math.min(rush, boss.power)
	end
	MIN_POWER.BossRush = rush
end

-- The same bands as the story stage panel's READY / RISKY / DANGER.
local RISKY_SHARE = 0.75

local PlayMenu = {}

local function teamPower(view: PlayerView): number
	return HeroStats.teamPower(
		view.team,
		view.heroes,
		EmblemStats.heroBonuses(
			view.gear,
			view.emblems,
			view.heroes,
			PetStats.equippedPassive(view.pets, view.equippedPet)
		)
	)
end

-- The stage the story card shows, and on which difficulty: the next one to win. Once every stage is
-- won (true) it's the story's last one, on the hardest difficulty.
local function storyCard(view: PlayerView): (string, StoryConfig.Difficulty, boolean)
	local key, difficulty = StoryRules.nextStage(view.story)
	if key and difficulty then
		return key, difficulty, false
	end
	local keys = StoryDefinitions.playableKeys()
	return keys[#keys] or "", StoryConfig.DIFFICULTIES[#StoryConfig.DIFFICULTIES], true
end

-- The recommended power of the stage the story card shows.
local function storyPower(view: PlayerView): number
	local key, difficulty = storyCard(view)
	local _, _, stage = StoryDefinitions.find(key)
	return if stage then StoryRules.recommendedPower(StoryRules.level(key, difficulty)) else 0
end

-- Light text colour and tag colour for the team's power against `need`.
local function standing(yours: number, need: number): (Color3, Color3)
	if yours >= need then
		return COLORS.EmeraldLight, COLORS.EmeraldDeep
	elseif yours >= need * RISKY_SHARE then
		return COLORS.AmberLight, COLORS.AmberDeep
	end
	return COLORS.CrimsonLight, COLORS.CrimsonDeep
end

-- A power short enough for the tag: 30K, 350K, 1.2M.
local function shortPower(power: number): string
	if power >= 1e6 then
		return `{math.floor(power / 1e5 + 0.5) / 10}M`
	elseif power >= 1e4 then
		return `{math.floor(power / 1e3 + 0.5)}K`
	end
	return SuperheroTheme.withCommas(power)
end

local function refreshPower(menu: PlayMenu)
	local view = menu.view
	local yours = if view then teamPower(view) else 0
	menu.teamPowerLabel.Text = `YOUR POWER {SuperheroTheme.withCommas(yours)}`
	for action, tag in menu.powerTags do
		local need = MIN_POWER[action]
		if need then
			local _, fill = standing(yours, need)
			tag.frame.BackgroundColor3 = fill
			tag.value.Text = `REC. MIN {shortPower(need)}`
		else
			tag.frame.BackgroundColor3 = COLORS.EmeraldDeep
			tag.value.Text = "ANY POWER"
		end
	end
	local need = if view then storyPower(view) else 0
	menu.storyPowerLabel.Text = `REC. POWER {SuperheroTheme.withCommas(need)}`
	menu.storyPowerLabel.TextColor3 = (standing(yours, need))
end

local function clock(seconds: number): string
	local n = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", n // 3600, n // 60 % 60, n % 60)
end

-- The World Boss line: how long the boss stays alive, or, once he has fallen or escaped, when the
-- next one comes.
local function refreshWorldBoss(menu: PlayMenu)
	local now = workspace:GetServerTimeNow()
	local window = WorldBossRules.windowOf(now)
	local status = menu.worldBoss
	local escapesAt = WorldBossRules.escapeAt(window)
	local nextAt = WorldBossRules.windowEnd(window)
	local fell = false
	if status and status.window == window then
		escapesAt = status.escapesAt or status.endsAt
		nextAt = status.endsAt
		fell = status.fell or not status.open
	end
	menu.worldBossMetaLabel.Text = if not fell and now < escapesAt
		then `ALIVE {clock(escapesAt - now)}`
		else `NEXT BOSS {clock(nextAt - now)}`
end

local function refreshEvents(menu: PlayMenu)
	refreshWorldBoss(menu)
	local view = menu.view
	if not view then
		return
	end
	local now = workspace:GetServerTimeNow()
	local remaining = BossRushRules.cooldownLeft(view.bossRush, now)
	menu.bossRushMetaLabel.Text = if remaining > 0
		then `RESETS IN {BossRushRules.formatCooldown(remaining)}`
		else `DAILY • BEST {view.bossRush.best}/{#BossRushDefinitions.BOSSES}`
	local left = 0
	for _, boss in OriginBossDefinitions.BOSSES do
		left += OriginBossRules.winsLeft(view.originBoss, boss.id, now)
	end
	menu.originBossMetaLabel.Text =
		`HOURLY • WINS {left}/{OriginBossConfig.WINS_PER_HOUR * #OriginBossDefinitions.BOSSES}`
	local locked = ArenaMenu.locked()
	local tickets = ArenaRules.tickets(view.arena.tickets, view.arena.ticketAt, now) + view.arenaTickets
	menu.arenaMetaLabel.Text = locked or `{ArenaRules.rankAt(view.arena.rank).name} • {tickets} TICKETS`
	menu.arenaDot.Visible = locked == nil and view.arena.claimable
end

local function refreshLabels(menu: PlayMenu)
	local stage = menu.stage
	menu.activeWaveLabel.Text = if stage and MODE_STAGES[stage]
		then `{stage} — ACTIVE NOW`
		elseif stage then `STORY {stage} — ACTIVE NOW`
		else `WAVE {menu.currentWave} — ACTIVE NOW`
	menu.infiniteMetaLabel.Text = if menu.bestWave > 0 then `BEST WAVE {menu.bestWave}` else "BEST WAVE --"
end

-- The largest text size at which `text` stays within `width` pixels on one line.
local function fitWidth(text: string, width: number): number
	local measured = TextService:GetTextSize(text, 100, FONT, Vector2.new(1e5, 1e5)).X
	return if measured > 0 then 100 * width / measured else math.huge
end

-- Gives every label of each group one text size: the largest at which each fits its own box on one
-- line, the smallest of those. Labels not laid out yet (no size) are left out of the measure.
local function fitGroups(groups: { SizeGroup })
	for _, group in groups do
		local size = math.huge
		for _, label in group.labels do
			local box = label.AbsoluteSize
			if box.X > 0 and box.Y > 0 and label.ContentText ~= "" then
				size = math.min(size, box.Y * group.fill, fitWidth(label.ContentText, box.X * FILL_WIDTH))
			end
		end
		if size < math.huge then
			local whole = math.max(math.floor(size), 8)
			for _, label in group.labels do
				label.TextScaled = false
				label.TextWrapped = false
				label.TextSize = whole
			end
		end
	end
end

-- Lets a button's label use more of its width, so button text can match the rest.
local function widenLabel(button: SuperheroTheme.ArcadeButton)
	button.label.Position = UDim2.fromScale((1 - BUTTON_LABEL) / 2, 0.12)
	button.label.Size = UDim2.fromScale(BUTTON_LABEL, 0.64)
end

local function returnButtonPalette(): SuperheroTheme.ButtonPalette
	return {
		top = Color3.fromRGB(86, 198, 255),
		mid = Color3.fromRGB(36, 136, 224),
		deep = Color3.fromRGB(18, 76, 152),
		text = COLORS.White,
	}
end

local function buildActiveStrip(content: Frame, onReturn: () -> ()): (Frame, TextLabel, TextLabel)
	local strip = Instance.new("Frame")
	strip.Name = "ActiveStrip"
	strip.BackgroundColor3 = COLORS.White
	strip.BorderSizePixel = 0
	strip.Position = UDim2.fromScale(0.06, 0.008)
	strip.Size = UDim2.fromScale(0.88, 0.085)
	strip.ZIndex = 5
	strip.Parent = content
	SuperheroTheme.corner(strip, 3)
	SuperheroTheme.gradient(strip, Color3.fromRGB(28, 108, 64), Color3.fromRGB(16, 62, 38), 90)
	SuperheroTheme.stroke(strip, COLORS.EmeraldLight, 2)

	-- Glowing active mission indicator dot
	local dot = Instance.new("Frame")
	dot.Name = "LiveDot"
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.fromScale(0.03, 0.5)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.BackgroundColor3 = COLORS.EmeraldLight
	dot.BorderSizePixel = 0
	dot.ZIndex = 6
	dot.Parent = strip
	SuperheroTheme.corner(dot, 5)
	SuperheroTheme.stroke(dot, COLORS.Ink, 1.5)

	local activeLabel = SuperheroTheme.text(
		"ActiveWave",
		"WAVE 1 — ACTIVE NOW",
		COLORS.GoldLight,
		UDim2.fromScale(0.065, 0.14),
		UDim2.fromScale(0.36, 0.72),
		strip,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 6 }
	)

	-- The team's power, which every power tag below is measured against.
	local powerLabel = SuperheroTheme.text(
		"TeamPower",
		"YOUR POWER 0",
		COLORS.White,
		UDim2.fromScale(0.43, 0.14),
		UDim2.fromScale(0.2, 0.72),
		strip,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 6 }
	)

	local returnButton = SuperheroTheme.arcadeButton({
		name = "ReturnButton",
		text = "RETURN TO BATTLE",
		position = UDim2.fromScale(0.985, 0.5),
		size = UDim2.fromScale(0.33, 0.76),
		anchor = Vector2.new(1, 0.5),
		parent = strip,
		palette = returnButtonPalette(),
		zIndex = 6,
	})
	returnButton.root.Activated:Connect(onReturn)

	return strip, activeLabel, powerLabel
end

-- A tile like the left rail's: a hard pixel shadow under the tile sprite's 9-slice face (dimmed to
-- a soft colour), which is returned for the contents. It brightens on hover, and lifts too when
-- `lift` is given.
local function buildTile(name: string, tile: string, parent: Instance, lift: number?): (Frame, ImageLabel)
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.ZIndex = 5
	root.Parent = parent

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.48
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(3, 3)
	shadow.Size = UDim2.new(1, -3, 1, -3)
	shadow.ZIndex = 4
	shadow.Parent = root

	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Image = tile
	face.ResampleMode = Enum.ResamplerMode.Pixelated
	face.ScaleType = Enum.ScaleType.Slice
	face.SliceCenter = SuperheroTheme.TILE_SLICE_CENTER
	face.SliceScale = TILE_SCALE
	face.Size = UDim2.new(1, -3, 1, -3)
	face.ImageColor3 = TILE_REST
	face.ZIndex = 5
	face.Parent = root

	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.MouseEnter:Connect(function()
		face.ImageColor3 = TILE_HOVER
		if lift then
			TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = lift }):Play()
		end
	end)
	root.MouseLeave:Connect(function()
		face.ImageColor3 = TILE_REST
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
	end)
	return root, face
end

-- A square pixel art window with a hard ink frame; returns the window, which clips its art.
local function buildArtWindow(image: string, position: UDim2, size: UDim2, parent: Instance): Frame
	local window = Instance.new("Frame")
	window.Name = "ArtBox"
	window.BackgroundColor3 = COLORS.Ink
	window.BorderSizePixel = 0
	window.Position = position
	window.Size = size
	window.ClipsDescendants = true
	window.ZIndex = 7
	window.Parent = parent
	SuperheroTheme.stroke(window, COLORS.Ink, 2)

	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.Image = image
	art.ResampleMode = Enum.ResamplerMode.Pixelated
	art.ScaleType = Enum.ScaleType.Crop
	art.Size = UDim2.fromScale(1, 1)
	art.ZIndex = 7
	art.Parent = window
	return window
end

local COVER_TINT = Color3.fromRGB(236, 220, 226)

-- Build each cover out of the same art as its encounters.
local function figure(
	parent: Frame,
	id: string,
	x: number,
	bottom: number,
	width: number,
	height: number,
	z: number,
	faceLeft: boolean
): ImageLabel?
	local sprite = SpriteSheets.enemies[id]
	if not sprite or not sprite.card then
		return nil
	end
	local card = sprite.card
	local art =
		SuperheroTheme.icon(id, card.image, UDim2.fromScale(x, bottom), UDim2.fromScale(width, height), parent, false)
	art.AnchorPoint = Vector2.new(0.5, 1)
	art.ZIndex = z
	if faceLeft then
		art.ImageRectOffset = Vector2.new(card.size.X, 0)
		art.ImageRectSize = Vector2.new(-card.size.X, card.size.Y)
	end
	return art
end

-- Draws a specific packed pose frame (e.g. an enemy's ultimate pose) of an enemy's or a hero's sheet,
-- tightly cropped inside its cell so it matches card-sprite sizing.
local function poseFigure(
	parent: Frame,
	id: string,
	frameIndex: number,
	cropOffset: Vector2,
	cropSize: Vector2,
	x: number,
	bottom: number,
	width: number,
	height: number,
	z: number,
	faceLeft: boolean
): ImageLabel?
	local sprite = SpriteSheets.enemies[id] or SpriteSheets.heroes[id]
	if not sprite or #sprite.images == 0 then
		return nil
	end
	local zero = frameIndex - 1
	local page = zero // sprite.perImage + 1
	local inPage = zero % sprite.perImage
	local col = inPage % sprite.columns
	local row = inPage // sprite.columns
	local image = sprite.images[page]
	if not image then
		return nil
	end
	local art =
		SuperheroTheme.icon(id, image, UDim2.fromScale(x, bottom), UDim2.fromScale(width, height), parent, false)
	art.AnchorPoint = Vector2.new(0.5, 1)
	art.ZIndex = z
	local ox = col * sprite.cellSize.X + cropOffset.X
	local oy = row * sprite.cellSize.Y + cropOffset.Y
	if faceLeft then
		art.ImageRectOffset = Vector2.new(ox + cropSize.X, oy)
		art.ImageRectSize = Vector2.new(-cropSize.X, cropSize.Y)
	else
		art.ImageRectOffset = Vector2.new(ox, oy)
		art.ImageRectSize = cropSize
	end
	return art
end

-- Soft vertical gradient shade across a cover window.
local function coverShade(parent: Frame, color: Color3, topAlpha: number, bottomAlpha: number, z: number)
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = color
	shade.BorderSizePixel = 0
	shade.ZIndex = z
	shade.Parent = parent
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, topAlpha),
		NumberSequenceKeypoint.new(1, bottomAlpha),
	})
	grad.Parent = shade
end

-- Draws a pixel-art VFX sprite (e.g. from SpriteSheets.enemies[id].ultimateEffects) centered at
-- `(x, y)` in scale coordinates.
local function vfxImage(
	parent: Instance,
	name: string,
	image: string,
	x: number,
	y: number,
	width: number,
	height: number,
	z: number,
	transparency: number?,
	tint: Color3?
): ImageLabel
	local fx = Instance.new("ImageLabel")
	fx.Name = name
	fx.BackgroundTransparency = 1
	fx.AnchorPoint = Vector2.new(0.5, 0.5)
	fx.Position = UDim2.fromScale(x, y)
	fx.Size = UDim2.fromScale(width, height)
	fx.Image = image
	fx.ImageTransparency = transparency or 0
	if tint then
		fx.ImageColor3 = tint
	end
	fx.ResampleMode = Enum.ResamplerMode.Pixelated
	fx.ScaleType = Enum.ScaleType.Fit
	fx.ZIndex = z
	fx.Parent = parent
	return fx
end

type SpinVfx = {
	image: ImageLabel,
	speed: number,
	pulseBase: number?,
	pulseAmp: number?,
	pulseFreq: number?,
	pulsePhase: number?,
}

-- World Boss: The Above All center-front in his wide-arms ascending pose (ultimate) surrounded by
-- his golden creation VFX (light pillar, spinning sacred rune ring, pulsing starburst, halo),
-- flanked by Infinity on the left and Galaxus on the right over the black-hole arena.
local function worldBossCover(window: Frame, spinners: { SpinVfx })
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.Image = SpriteSheets.backgrounds.CelestialZyraanMap.image
	art.ImageColor3 = Color3.fromRGB(215, 200, 235)
	coverShade(window, Color3.fromRGB(10, 6, 22), 0.90, 0.55, 8)
	figure(window, "Infinity", 0.14, 1.10, 0.48, 0.94, 9, false)
	figure(window, "Galaxus", 0.86, 1.16, 0.48, 0.96, 9, true)

	local effects = SpriteSheets.enemies.TheAboveAll.ultimateEffects
	if effects then
		if effects.pillarLarge then
			vfxImage(window, "GoldPillar", effects.pillarLarge.image, 0.48, 0.52, 0.46, 1.12, 9, 0.34)
		end
		if effects.runeTarget then
			local ring = vfxImage(window, "GoldRune", effects.runeTarget.image, 0.48, 0.56, 0.62, 0.88, 9, 0.24)
			table.insert(spinners, { image = ring, speed = 18 })
		end
		if effects.sunBurst then
			local burst = vfxImage(window, "GoldBurst", effects.sunBurst.image, 0.48, 0.54, 0.72, 0.98, 9, 0.26)
			table.insert(spinners, {
				image = burst,
				speed = -12,
				pulseBase = 0.28,
				pulseAmp = 0.14,
				pulseFreq = 2.6,
			})
		end
		if effects.halo then
			local halo = vfxImage(window, "GoldHalo", effects.halo.image, 0.48, 0.16, 0.28, 0.18, 10, 0.12)
			table.insert(spinners, {
				image = halo,
				speed = 0,
				pulseBase = 0.14,
				pulseAmp = 0.10,
				pulseFreq = 3.2,
			})
		end
	end

	poseFigure(window, "TheAboveAll", 4, Vector2.new(35, 0), Vector2.new(294, 281), 0.48, 1.24, 0.72, 1.08, 10, false)
end

-- Raid Battle: rotates through each Raid boss one at a time inside their own battle arena with
-- their signature pixel-art ultimate VFX. Returns a callback to advance to the next boss.
local function raidsCover(window: Frame, spinners: { SpinVfx }): () -> ()
	local art = window:FindFirstChild("Art") :: ImageLabel
	local bossSlides = {
		{
			id = "RaidDrDemise",
			bg = "RaidDrDemiseMap",
			bgTint = Color3.fromRGB(236, 246, 236),
			shade = Color3.fromRGB(8, 16, 12),
			accent = Color3.fromRGB(54, 236, 124),
		},
		{
			id = "RaidGauntletTitan",
			bg = "RaidGauntletTitanMap",
			bgTint = Color3.fromRGB(240, 224, 234),
			shade = Color3.fromRGB(16, 8, 22),
			accent = Color3.fromRGB(184, 88, 255),
		},
		{
			id = "RaidMadRobot",
			bg = "RaidMadRobotMap",
			bgTint = Color3.fromRGB(244, 222, 224),
			shade = Color3.fromRGB(18, 6, 10),
			accent = Color3.fromRGB(244, 58, 86),
		},
		{
			id = "RaidDeceptiveGod",
			bg = "RaidDeceptiveGodMap",
			bgTint = Color3.fromRGB(224, 238, 246),
			shade = Color3.fromRGB(8, 14, 22),
			accent = Color3.fromRGB(70, 206, 255),
		},
	}

	-- Four small dot indicators at the bottom center so the player sees the 4-boss rotation.
	local dots: { Frame } = {}
	local dotRow = Instance.new("Frame")
	dotRow.Name = "SlideDots"
	dotRow.BackgroundTransparency = 1
	dotRow.AnchorPoint = Vector2.new(0.5, 1)
	dotRow.Position = UDim2.new(0.5, 0, 1, -5)
	dotRow.Size = UDim2.fromOffset(54, 8)
	dotRow.ZIndex = 12
	dotRow.Parent = window
	for i = 1, #bossSlides do
		local dot = Instance.new("Frame")
		dot.Name = `Dot{i}`
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromOffset(9 + (i - 1) * 12, 4)
		dot.Size = UDim2.fromOffset(6, 6)
		dot.BackgroundColor3 = COLORS.White
		dot.BackgroundTransparency = 0.65
		dot.BorderSizePixel = 0
		dot.ZIndex = 12
		dot.Parent = dotRow
		SuperheroTheme.corner(dot, 3)
		SuperheroTheme.stroke(dot, COLORS.Ink, 1)
		table.insert(dots, dot)
	end

	local slideSpinners: { SpinVfx } = {}
	local current = 0

	local function showSlide(index: number)
		current = index
		local slide = bossSlides[index]
		local bg = SpriteSheets.backgrounds[slide.bg]
		if bg then
			art.Image = bg.image
		end
		art.ImageColor3 = slide.bgTint

		-- Remove spinners belonging to the previous slide before destroying its container.
		for i = #spinners, 1, -1 do
			if table.find(slideSpinners, spinners[i]) then
				table.remove(spinners, i)
			end
		end
		table.clear(slideSpinners)

		local old = window:FindFirstChild("RaidSlide")
		if old then
			old:Destroy()
		end
		local stage = Instance.new("Frame")
		stage.Name = "RaidSlide"
		stage.BackgroundTransparency = 1
		stage.Size = UDim2.fromScale(1, 1)
		stage.ZIndex = 8
		stage.Parent = window
		coverShade(stage, slide.shade, 0.92, 0.52, 8)

		local function track(entry: SpinVfx)
			table.insert(slideSpinners, entry)
			table.insert(spinners, entry)
		end

		local sprite = SpriteSheets.enemies[slide.id]
		local fx = if sprite then sprite.ultimateEffects else nil
		if slide.id == "RaidDrDemise" then
			if fx then
				if fx.pillarA then
					vfxImage(stage, "PillarL", fx.pillarA.image, 0.16, 0.54, 0.34, 0.92, 8, 0.20)
				end
				if fx.pillarC then
					vfxImage(stage, "PillarR", fx.pillarC.image, 0.84, 0.54, 0.34, 0.92, 8, 0.20)
				end
				if fx.runeCircle then
					local ring = vfxImage(stage, "RuneRing", fx.runeCircle.image, 0.48, 0.54, 0.72, 0.96, 9, 0.22)
					track({ image = ring, speed = 22 })
				end
				if fx.circleRising then
					vfxImage(stage, "GroundCircle", fx.circleRising.image, 0.48, 0.86, 0.70, 0.44, 9, 0.24)
				end
			end
			poseFigure(
				stage,
				"RaidDrDemise",
				4,
				Vector2.new(24, 0),
				Vector2.new(348, 286),
				0.48,
				1.22,
				0.86,
				1.06,
				10,
				false
			)
		elseif slide.id == "RaidGauntletTitan" then
			if fx then
				if fx.stoneRing then
					local ring = vfxImage(stage, "StoneRing", fx.stoneRing.image, 0.46, 0.52, 0.76, 1.02, 8, 0.18)
					track({ image = ring, speed = 20 })
				end
				if fx.slashRing then
					local slash = vfxImage(stage, "SlashRing", fx.slashRing.image, 0.46, 0.54, 0.86, 1.08, 9, 0.34)
					track({ image = slash, speed = -28 })
				end
				if fx.nova then
					local nova = vfxImage(stage, "Nova", fx.nova.image, 0.62, 0.58, 0.48, 0.64, 9, 0.22)
					track({ image = nova, speed = 14, pulseBase = 0.24, pulseAmp = 0.14, pulseFreq = 3.0 })
				end
			end
			figure(stage, "RaidGauntletTitan", 0.46, 1.18, 0.68, 1.06, 10, false)
		elseif slide.id == "RaidMadRobot" then
			if fx then
				if fx.forkBeam then
					vfxImage(stage, "BeamL", fx.forkBeam.image, 0.24, 0.54, 0.58, 0.36, 8, 0.16)
				end
				if fx.twinBeams then
					local beamR = vfxImage(stage, "BeamR", fx.twinBeams.image, 0.78, 0.54, 0.54, 0.32, 8, 0.16)
					beamR.Rotation = 180
				end
				if fx.burst then
					local burst = vfxImage(stage, "RedBurst", fx.burst.image, 0.46, 0.52, 0.64, 0.86, 9, 0.22)
					track({ image = burst, speed = 24, pulseBase = 0.24, pulseAmp = 0.14, pulseFreq = 3.4 })
				end
				if fx.twinOrbs then
					vfxImage(stage, "Orbs", fx.twinOrbs.image, 0.72, 0.56, 0.36, 0.56, 9, 0.24)
				end
			end
			figure(stage, "RaidMadRobot", 0.46, 1.18, 0.60, 1.06, 10, false)
		else
			if fx then
				if fx.swirl then
					local swirl = vfxImage(stage, "Swirl", fx.swirl.image, 0.48, 0.50, 0.62, 0.88, 8, 0.20)
					track({ image = swirl, speed = -26 })
				end
				if fx.copyCast then
					local cloneL = vfxImage(
						stage,
						"CloneL",
						fx.copyCast.image,
						0.22,
						0.62,
						0.42,
						0.84,
						9,
						0.36,
						Color3.fromRGB(165, 255, 200)
					)
					cloneL.AnchorPoint = Vector2.new(0.5, 0.5)
				end
				if fx.copyIdle then
					local cloneR = vfxImage(
						stage,
						"CloneR",
						fx.copyIdle.image,
						0.78,
						0.62,
						0.40,
						0.84,
						9,
						0.36,
						Color3.fromRGB(165, 255, 200)
					)
					cloneR.AnchorPoint = Vector2.new(0.5, 0.5)
				end
				if fx.star then
					local star = vfxImage(stage, "ScepterStar", fx.star.image, 0.36, 0.50, 0.36, 0.48, 9, 0.18)
					track({ image = star, speed = 18, pulseBase = 0.20, pulseAmp = 0.12, pulseFreq = 3.0 })
				end
			end
			figure(stage, "RaidDeceptiveGod", 0.48, 1.18, 0.60, 1.06, 10, false)
		end

		for i, dot in dots do
			local active = i == index
			dot.BackgroundColor3 = if active then slide.accent else COLORS.White
			dot.BackgroundTransparency = if active then 0 else 0.65
			dot.Size = if active then UDim2.fromOffset(8, 8) else UDim2.fromOffset(6, 6)
		end
	end

	showSlide(1)
	return function()
		showSlide(current % #bossSlides + 1)
	end
end

-- Origin Fight: exact polygon-clipped 6-wedge Origin Hub held at a fixed landscape aspect ratio
-- inside a centered cover-fitted canvas (so characters are never squished/distorted — excess outer
-- edges simply clip cleanly at the art window border), with a sweeping 6-origin wedge glow wave and
-- pulsing golden center hexagon VFX.
local function originBossCover(window: Frame, spinners: { SpinVfx })
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.Visible = false

	local hubCanvas = Instance.new("Frame")
	hubCanvas.Name = "HubCanvas"
	hubCanvas.AnchorPoint = Vector2.new(0.5, 0.5)
	hubCanvas.Position = UDim2.fromScale(0.5, 0.5)
	hubCanvas.Size = UDim2.fromScale(1.5, 1)
	hubCanvas.BackgroundTransparency = 1
	hubCanvas.BorderSizePixel = 0
	hubCanvas.ZIndex = 7
	hubCanvas.Parent = window

	local TARGET_ASPECT = 1.68
	local function fitHub()
		local size = window.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local ar = size.X / size.Y
		if ar < TARGET_ASPECT then
			hubCanvas.Size = UDim2.fromScale(TARGET_ASPECT / ar, 1)
		else
			hubCanvas.Size = UDim2.fromScale(1, ar / TARGET_ASPECT)
		end
	end
	window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHub)
	fitHub()

	local backdrop = Instance.new("ImageLabel")
	backdrop.Name = "HubBackdrop"
	backdrop.BackgroundTransparency = 1
	backdrop.Image = UiIcons.OriginHub.Backdrop
	backdrop.ImageColor3 = Color3.fromRGB(245, 245, 255)
	backdrop.ScaleType = Enum.ScaleType.Stretch
	backdrop.ResampleMode = Enum.ResamplerMode.Pixelated
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.ZIndex = 7
	backdrop.Parent = hubCanvas

	local hubSlots = {
		{
			slot = "ml",
			color = Color3.fromRGB(78, 178, 255),
			maskBox = { 0.003906, 0.019531, 0.369141, 0.960938 },
			bossBox = { 0.001953, 0.011719, 0.373047, 0.976562 },
		},
		{
			slot = "tl",
			color = Color3.fromRGB(255, 212, 72),
			maskBox = { 0.021484, 0.007812, 0.472656, 0.378906 },
			bossBox = { 0.013672, 0.003906, 0.482422, 0.386719 },
		},
		{
			slot = "tr",
			color = Color3.fromRGB(255, 84, 96),
			maskBox = { 0.505859, 0.007812, 0.472656, 0.378906 },
			bossBox = { 0.503906, 0.003906, 0.482422, 0.386719 },
		},
		{
			slot = "mr",
			color = Color3.fromRGB(122, 244, 78),
			maskBox = { 0.626953, 0.019531, 0.369141, 0.960938 },
			bossBox = { 0.625000, 0.011719, 0.373047, 0.976562 },
		},
		{
			slot = "br",
			color = Color3.fromRGB(224, 102, 255),
			maskBox = { 0.505859, 0.613281, 0.472656, 0.378906 },
			bossBox = { 0.503906, 0.609375, 0.482422, 0.386719 },
		},
		{
			slot = "bl",
			color = Color3.fromRGB(82, 236, 255),
			maskBox = { 0.021484, 0.613281, 0.472656, 0.378906 },
			bossBox = { 0.013672, 0.609375, 0.482422, 0.386719 },
		},
	}
	for index, entry in hubSlots do
		local wedgeMask = UiIcons.OriginHub.Wedges[entry.slot]
		if wedgeMask then
			local m = entry.maskBox
			local wash = Instance.new("ImageLabel")
			wash.Name = `WedgeGlow_{entry.slot}`
			wash.BackgroundTransparency = 1
			wash.Position = UDim2.fromScale(m[1], m[2])
			wash.Size = UDim2.fromScale(m[3], m[4])
			wash.Image = wedgeMask
			wash.ImageColor3 = entry.color
			wash.ImageTransparency = 0.72
			wash.ScaleType = Enum.ScaleType.Stretch
			wash.ResampleMode = Enum.ResamplerMode.Pixelated
			wash.ZIndex = 8
			wash.Parent = hubCanvas
			table.insert(spinners, {
				image = wash,
				speed = 0,
				pulseBase = 0.72,
				pulseAmp = 0.24,
				pulseFreq = 2.4,
				pulsePhase = (index - 1) * (math.pi / 3),
			})
		end
		local bossImage = UiIcons.OriginHub.Bosses[entry.slot]
		if bossImage then
			local b = entry.bossBox
			local bust = Instance.new("ImageLabel")
			bust.Name = `HubBoss_{entry.slot}`
			bust.BackgroundTransparency = 1
			bust.Position = UDim2.fromScale(b[1], b[2])
			bust.Size = UDim2.fromScale(b[3], b[4])
			bust.Image = bossImage
			bust.ScaleType = Enum.ScaleType.Stretch
			bust.ResampleMode = Enum.ResamplerMode.Default
			bust.ZIndex = 9
			bust.Parent = hubCanvas
		end
	end

	local frame = Instance.new("ImageLabel")
	frame.Name = "HubFrame"
	frame.BackgroundTransparency = 1
	frame.Image = UiIcons.OriginHub.Frame
	frame.ResampleMode = Enum.ResamplerMode.Pixelated
	frame.ScaleType = Enum.ScaleType.Stretch
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 10
	frame.Parent = hubCanvas

	local hexRing =
		vfxImage(hubCanvas, "HexRing", UiIcons.ShockwaveRing, 0.50, 0.50, 0.28, 0.48, 10, 0.52, COLORS.GoldLight)
	table.insert(spinners, {
		image = hexRing,
		speed = 24,
		pulseBase = 0.56,
		pulseAmp = 0.16,
		pulseFreq = 2.8,
	})

	local hexGlow = Instance.new("ImageLabel")
	hexGlow.Name = "HexGlow"
	hexGlow.BackgroundTransparency = 1
	hexGlow.Position = UDim2.fromScale(0.388672, 0.324219)
	hexGlow.Size = UDim2.fromScale(0.222656, 0.351562)
	hexGlow.Image = UiIcons.OriginHub.HexGlow
	hexGlow.ImageColor3 = COLORS.Gold
	hexGlow.ImageTransparency = 0.38
	hexGlow.ScaleType = Enum.ScaleType.Stretch
	hexGlow.ResampleMode = Enum.ResamplerMode.Pixelated
	hexGlow.ZIndex = 11
	hexGlow.Parent = hubCanvas
	table.insert(spinners, {
		image = hexGlow,
		speed = 0,
		pulseBase = 0.36,
		pulseAmp = 0.22,
		pulseFreq = 3.0,
	})

	local emblems = {
		{ origin = "Tech", x = 0.456, y = 0.50 },
		{ origin = "Mutant", x = 0.478, y = 0.436 },
		{ origin = "Skill", x = 0.522, y = 0.436 },
		{ origin = "Science", x = 0.544, y = 0.50 },
		{ origin = "Mystic", x = 0.522, y = 0.564 },
		{ origin = "Cosmic", x = 0.478, y = 0.564 },
	}
	for _, entry in emblems do
		local icon = UiIcons.Origins[entry.origin]
		if icon then
			local badge = SuperheroTheme.icon(
				`Origin{entry.origin}`,
				icon,
				UDim2.fromScale(entry.x, entry.y),
				UDim2.fromScale(0.056, 0.088),
				hubCanvas,
				true
			)
			badge.AnchorPoint = Vector2.new(0.5, 0.5)
			badge.ZIndex = 12
		end
	end
end

-- Celestial Rush: 5-boss Colossal Celestial Council towering edge-to-edge before the dying sun,
-- backed by spinning fiery solar corona, sunburst, and Arish's solar flare VFX.
local function celestialCover(window: Frame, spinners: { SpinVfx })
	local bosses = BossRushDefinitions.BOSSES
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.Image = SpriteSheets.backgrounds.CelestialArishMap.image
	art.ImageColor3 = Color3.fromRGB(232, 212, 218)
	coverShade(window, Color3.fromRGB(12, 5, 16), 0.92, 0.49, 8)

	local galaxy = vfxImage(
		window,
		"SolarGalaxy",
		UiIcons.SummonGalaxy,
		0.49,
		0.40,
		0.92,
		1.06,
		8,
		0.36,
		Color3.fromRGB(255, 138, 62)
	)
	table.insert(spinners, { image = galaxy, speed = 12 })

	local sunburst = vfxImage(
		window,
		"SolarBurst",
		UiIcons.Pets.Sunburst,
		0.49,
		0.42,
		0.86,
		0.98,
		8,
		0.38,
		Color3.fromRGB(255, 174, 72)
	)
	table.insert(spinners, {
		image = sunburst,
		speed = -16,
		pulseBase = 0.40,
		pulseAmp = 0.16,
		pulseFreq = 2.6,
	})

	local arishFx = SpriteSheets.enemies.Arish.ultimateEffects
	if arishFx and arishFx.fan then
		local flare = vfxImage(window, "ArishFlare", arishFx.fan.image, 0.49, 0.44, 0.72, 0.88, 9, 0.28)
		table.insert(spinners, {
			image = flare,
			speed = 20,
			pulseBase = 0.30,
			pulseAmp = 0.14,
			pulseFreq = 3.2,
		})
	end

	local ring = vfxImage(
		window,
		"SolarRing",
		UiIcons.ShockwaveRing,
		0.49,
		0.40,
		0.68,
		0.76,
		9,
		0.42,
		Color3.fromRGB(255, 198, 86)
	)
	table.insert(spinners, {
		image = ring,
		speed = -24,
		pulseBase = 0.44,
		pulseAmp = 0.18,
		pulseFreq = 2.9,
	})

	local farLeft = figure(window, bosses[3].id, 0.10, 1.04, 0.38, 0.86, 8, false)
	if farLeft then
		farLeft.ImageColor3 = Color3.fromRGB(210, 195, 220)
	end
	local farRight = figure(window, bosses[5].id, 0.91, 1.04, 0.38, 0.86, 8, true)
	if farRight then
		farRight.ImageColor3 = Color3.fromRGB(210, 195, 220)
	end
	figure(window, bosses[1].id, 0.27, 1.18, 0.44, 0.98, 9, false)
	figure(window, bosses[#bosses - 1].id, 0.74, 1.18, 0.44, 0.98, 9, true)
	figure(window, bosses[#bosses].id, 0.49, 1.38, 0.58, 1.30, 10, false)
end

-- The Arena: Athena and Symbiote Father lunge at each other in the colosseum, she in blue light and he in red, and
-- their swords meet in a burst of sparks.
local ARENA_STAGE_ASPECT = 1.524
local function arenaCover(window: Frame, spinners: { SpinVfx })
	-- Closer in on the stands than the whole map.
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.Image = SpriteSheets.backgrounds.ArenaColosseum.image
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.fromScale(0.5, -0.025)
	art.Size = UDim2.fromScale(1.25, 1.25)

	for _, left in { true, false } do
		local light = Instance.new("Frame")
		light.Name = if left then "Blue" else "Red"
		light.Position = UDim2.fromScale(if left then 0 else 0.5, 0)
		light.Size = UDim2.fromScale(0.5, 1)
		light.BackgroundColor3 = if left then Color3.fromRGB(40, 150, 255) else Color3.fromRGB(255, 40, 60)
		light.BorderSizePixel = 0
		light.ZIndex = 8
		light.Parent = window
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new(if left then 0.35 else 1, if left then 1 else 0.35)
		fade.Parent = light
	end
	coverShade(window, Color3.fromRGB(14, 6, 20), 1, 0.55, 8)

	-- The fighters and the sparks stand on a stage of one shape, so the swords meet in any window.
	local stage = Instance.new("Frame")
	stage.Name = "Clash"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(ARENA_STAGE_ASPECT, 1)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.ZIndex = 9
	stage.Parent = window

	local rays =
		vfxImage(stage, "Rays", UiIcons.Pets.Sunburst, 0.49, 0.52, 1, 1.15, 9, 0.3, Color3.fromRGB(255, 220, 130))
	table.insert(spinners, { image = rays, speed = 10, pulseBase = 0.32, pulseAmp = 0.12, pulseFreq = 2.4 })

	-- Their attack poses.
	local father, athena = SpriteSheets.heroes.SymbioteFather, SpriteSheets.heroes.Athena
	poseFigure(
		stage,
		"SymbioteFather",
		father.attack,
		Vector2.new(23, 25),
		Vector2.new(268, 173),
		0.8,
		1.02,
		1,
		0.8,
		9,
		true
	)
	poseFigure(
		stage,
		"Athena",
		athena.attack,
		Vector2.new(28, 25),
		Vector2.new(197, 160),
		0.24,
		1.02,
		1,
		0.8,
		10,
		false
	)

	local dark = father.ultimateEffects and father.ultimateEffects.burst
	if dark then
		vfxImage(stage, "DarkBurst", dark.image, 0.49, 0.52, 0.6, 0.5, 11)
	end
	local gold = athena.ultimateEffects and athena.ultimateEffects.spark
	if gold then
		local spark = vfxImage(stage, "Spark", gold.image, 0.49, 0.52, 0.6, 0.55, 11)
		table.insert(spinners, { image = spark, speed = 0, pulseBase = 0.12, pulseAmp = 0.12, pulseFreq = 5 })
	end
end

-- `beaten`: the stage is won, so its boss shows its face.
local function paintStory(window: Frame, tag: TextLabel, title: TextLabel, key: string, beaten: boolean)
	local painted = if beaten then `{key} beaten` else key
	if window:GetAttribute("StageKey") == painted then
		return
	end
	local act, chapter, stage = StoryDefinitions.find(key)
	if not act or not chapter or not stage then
		return
	end
	title.Text = `STORY: {act.name}`
	local map = StoryDefinitions.background(chapter, stage)
	local bg = if map then SpriteSheets.backgrounds[map] else nil
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.Image = if bg then bg.image else SpriteSheets.backgrounds.HellsKitchen.image
	art.ImageColor3 = COVER_TINT
	tag.Text = `CHAPTER {chapter.number}`
	local old = window:FindFirstChild("Encounter")
	if old then
		old:Destroy()
	end
	local scene = Instance.new("Frame")
	scene.Name = "Encounter"
	scene.BackgroundTransparency = 1
	scene.Size = UDim2.fromScale(1, 1)
	scene.ZIndex = 8
	scene.Parent = window

	-- Lead with the final wave, then fill the flanks from earlier rounds.
	local cast: { string } = {}
	for round = #stage.rounds, 1, -1 do
		for _, id in stage.rounds[round] do
			if not table.find(cast, id) then
				if StoryRules.enemyRank(id) == "Goon" then
					table.insert(cast, id)
				else
					table.insert(cast, 1, id)
				end
			end
		end
		if #cast >= 3 then
			break
		end
	end
	if cast[3] then
		figure(scene, cast[3], 0.889, 1.20, 0.215, 1.02, 8, true)
	end
	if cast[2] then
		figure(scene, cast[2], 0.515, 1.21, 0.237, 1.07, 8, true)
	end
	if cast[1] then
		local lead = figure(scene, cast[1], 0.714, 1.33, 0.312, 1.29, 9, true)
		-- The next stage is undefeated. Match the hidden portrait on the Story map.
		if lead and not beaten and StoryRules.enemyRank(cast[1]) ~= "Goon" then
			lead.ImageColor3 = Color3.fromRGB(13, 11, 24)
			SuperheroTheme.text(
				"Mystery",
				"?",
				COLORS.GoldLight,
				UDim2.fromScale(0.65, 0.29),
				UDim2.fromScale(0.128, 0.42),
				scene,
				{ strokeThickness = 2, zIndex = 10 }
			)
		end
	end
	window:SetAttribute("StageKey", painted)
end

type StoryBanner = {
	root: Frame,
	showCover: (key: string, beaten: boolean) -> (),
	title: TextLabel,
	stage: TextLabel,
	stars: TextLabel,
	power: TextLabel,
	button: TextLabel,
	tag: TextLabel,
}

-- The Story banner: its art on the left, its name and three lines in the middle, PLAY STORY on the
-- right.
local function buildStoryBanner(content: Frame, onStory: () -> ()): StoryBanner
	local banner, face = buildTile("StoryCampaign", UiIcons.Slices.Tiles.Cobalt, content)

	-- The map and lineup follow the next playable encounter.
	local artWindow = buildArtWindow(
		SpriteSheets.backgrounds.HellsKitchen.image,
		UDim2.fromOffset(14, 13),
		UDim2.new(0.38, -14, 1, -31),
		face
	)

	local tag = SuperheroTheme.text(
		"DistrictTag",
		"CHAPTER 1",
		COLORS.GoldLight,
		UDim2.fromOffset(5, 5),
		UDim2.fromScale(0.34, 0.2),
		artWindow,
		{ strokeThickness = 1.5, zIndex = 8 }
	)
	tag.BackgroundTransparency = 0.15
	tag.BackgroundColor3 = COLORS.Ink

	local left = 0.41
	local width = 0.36
	local function line(name: string, color: Color3, y: number, height: number, stroke: number): TextLabel
		return SuperheroTheme.text(
			name,
			"",
			color,
			UDim2.fromScale(left, y),
			UDim2.fromScale(width, height),
			face,
			{ align = Enum.TextXAlignment.Left, strokeThickness = stroke, zIndex = 7 }
		)
	end
	local title = line("Title", COLORS.White, 0.06, 0.28, 2)
	local function showCover(key: string, beaten: boolean)
		paintStory(artWindow, tag, title, key, beaten)
	end
	showCover(StoryDefinitions.playableKeys()[1] or "", false)
	local stage = line("Chapter", COLORS.GoldLight, 0.37, 0.17, 1.5)
	local stars = line("Meta", COLORS.OffWhite, 0.55, 0.17, 1.5)
	local power = line("RecPower", COLORS.EmeraldLight, 0.73, 0.17, 1.5)

	local actionButton = SuperheroTheme.arcadeButton({
		name = "StoryButton",
		text = "PLAY STORY",
		position = UDim2.new(1, -16, 0.47, 0),
		size = UDim2.fromScale(0.19, 0.34),
		anchor = Vector2.new(1, 0.5),
		parent = face,
		palette = {
			top = Color3.fromRGB(255, 110, 116),
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
		},
		zIndex = 7,
	})
	widenLabel(actionButton)
	actionButton.root.Activated:Connect(onStory)
	return {
		root = banner,
		showCover = showCover,
		title = title,
		stage = stage,
		stars = stars,
		power = power,
		button = actionButton.label,
		tag = tag,
	}
end

-- The power tag in the top-right corner of a card's art window.
local function buildPowerTag(window: Frame): PowerTag
	local tag = Instance.new("Frame")
	tag.Name = "PowerTag"
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -5, 0, 5)
	tag.Size = UDim2.fromScale(TAG_W, TAG_H)
	tag.BackgroundColor3 = COLORS.EmeraldDeep
	tag.BorderSizePixel = 0
	tag.ZIndex = 13
	tag.Parent = window
	SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)

	local value = SuperheroTheme.text(
		"Value",
		"ANY POWER",
		COLORS.White,
		UDim2.fromScale(0.05, 0.1),
		UDim2.fromScale(0.9, 0.8),
		tag,
		{ strokeThickness = 1.2, zIndex = 14 }
	)
	return { frame = tag, value = value }
end

-- One mode card on the grid, drawn like the left rail's tiles: its name, its art with the power tag,
-- its event line and the mode's button on the tile's face. Layout places and sizes it. Returns the
-- card, its title, its line, its button's label and its power tag.
local function buildModeCard(
	spec: ModeCardSpec,
	grid: ScrollingFrame,
	spinners: { SpinVfx },
	onSelect: () -> ()
): (Frame, TextLabel, TextLabel, TextLabel, PowerTag, (() -> ())?)
	local card, face = buildTile(spec.name, spec.tile, grid, 1.03)
	local inner = 1 - 2 * CARD_INSET

	local title = SuperheroTheme.text(
		"Title",
		spec.title,
		COLORS.White,
		UDim2.fromScale(TITLE_INSET, TITLE_Y),
		UDim2.fromScale(1 - 2 * TITLE_INSET, TITLE_H),
		face,
		{ strokeThickness = 2, zIndex = 7 }
	)

	local window = buildArtWindow(spec.banner, UDim2.fromScale(CARD_INSET, ART_Y), UDim2.fromScale(inner, ART_H), face)
	local nextSlide: (() -> ())? = nil
	if spec.action == "WorldBoss" then
		worldBossCover(window, spinners)
	elseif spec.action == "Raids" then
		nextSlide = raidsCover(window, spinners)
	elseif spec.action == "Arena" then
		arenaCover(window, spinners)
	elseif spec.action == "OriginBoss" then
		originBossCover(window, spinners)
	elseif spec.action == "BossRush" then
		celestialCover(window, spinners)
	end
	local tag = buildPowerTag(window)

	local line = SuperheroTheme.text(
		"Meta",
		spec.subtitle,
		spec.lineColor,
		UDim2.fromScale(CARD_INSET, LINE_Y),
		UDim2.fromScale(inner, LINE_H),
		face,
		{ strokeThickness = 1.5, zIndex = 7 }
	)

	local cta = SuperheroTheme.arcadeButton({
		name = "ActionButton",
		text = spec.buttonText,
		position = UDim2.fromScale(CARD_INSET, BUTTON_Y),
		size = UDim2.fromScale(inner, BUTTON_H),
		parent = face,
		palette = spec.buttonPalette,
		zIndex = 7,
	})
	widenLabel(cta)
	cta.root.Activated:Connect(onSelect)

	return card, title, line, cta.label, tag, nextSlide
end

-- Places the cards four to a row with gaps equal to the side margins, each row a little shorter
-- than the window so the next one peeks in, and lines the banner up with them.
local function layoutGrid(grid: ScrollingFrame, banner: Frame, cards: { Frame })
	local width = grid.AbsoluteSize.X
	local height = grid.AbsoluteSize.Y
	if width <= 0 or height <= 0 then
		return
	end
	local gap = math.max(math.floor(width * GAP), MIN_GAP)
	local cardWidth = math.floor((width - 2 * gap - (CARDS_PER_ROW - 1) * gap) / CARDS_PER_ROW)
	local cardHeight = math.floor(height - ROW_PAD - gap - height * PEEK)
	local rows = math.ceil(#cards / CARDS_PER_ROW)
	for index, card in cards do
		local column = (index - 1) % CARDS_PER_ROW
		local row = (index - 1) // CARDS_PER_ROW
		card.Position = UDim2.fromOffset(gap + column * (cardWidth + gap), ROW_PAD + row * (cardHeight + gap))
		card.Size = UDim2.fromOffset(cardWidth, cardHeight)
	end
	grid.CanvasSize = UDim2.fromOffset(0, 2 * ROW_PAD + rows * (cardHeight + gap) - gap)

	-- The banner spans the cards: from the first column's left edge to the last one's right.
	banner.Position = UDim2.new(0, gap, banner.Position.Y.Scale, 0)
	banner.Size = UDim2.new(0, CARDS_PER_ROW * cardWidth + (CARDS_PER_ROW - 1) * gap, banner.Size.Y.Scale, 0)
end

function PlayMenu.create(menuLayer: Frame, callbacks: Callbacks): PlayMenu
	local modal = SuperheroTheme.modal({
		name = "PlayMenu",
		title = "PLAY",
		parent = menuLayer,
		size = UDim2.fromScale(0.88, 0.84),
	})

	local menu: PlayMenu
	local function closeMenu()
		if not modal.shade.Visible then
			return
		end
		modal.shade.Visible = false
		SoundPlayer.play("ui_modal_close")
		callbacks.onClose()
	end

	local function returnToBattle()
		modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		callbacks.onReturnToBattle()
	end

	-- Leaves the menu for a mode's own menu.
	local function go(callback: () -> ())
		modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		callback()
	end

	local strip, activeWaveLabel, teamPowerLabel = buildActiveStrip(modal.content, returnToBattle)

	local story = buildStoryBanner(modal.content, function()
		go(callbacks.onStory)
	end)
	story.root.Position = UDim2.fromScale(0, 0.108)
	story.root.Size = UDim2.fromScale(1, 0.255)

	local modeSpecs: { ModeCardSpec } = {
		{
			name = "InfiniteCard",
			title = "INFINITE MODE",
			banner = SpriteSheets.backgrounds.Infinite.image,
			subtitle = "BEST WAVE --",
			lineColor = COLORS.EmeraldLight,
			buttonText = "PLAY INFINITE",
			action = "Infinite",
			tile = UiIcons.Slices.Tiles.Emerald,
			buttonPalette = {
				top = COLORS.GoldLight,
				mid = COLORS.Gold,
				deep = COLORS.AmberDeep,
				text = COLORS.White,
			},
		},
		{
			name = "WorldBossCard",
			title = "WORLD BOSS",
			banner = SpriteSheets.backgrounds.CelestialZyraanMap.image,
			subtitle = "",
			lineColor = COLORS.CyanLight,
			buttonText = "PLAY WORLD BOSS",
			action = "WorldBoss",
			tile = UiIcons.Slices.Tiles.Crimson,
			buttonPalette = {
				top = Color3.fromRGB(82, 168, 244),
				mid = Color3.fromRGB(40, 114, 198),
				deep = Color3.fromRGB(22, 64, 128),
				text = COLORS.White,
			},
		},
		{
			name = "RaidsCard",
			title = "RAID BATTLE",
			banner = SpriteSheets.backgrounds.RaidDrDemiseMap.image,
			subtitle = "SOLO • PARTY",
			lineColor = COLORS.OffWhite,
			buttonText = "PLAY RAID",
			action = "Raids",
			tile = UiIcons.Slices.Tiles.Cyan,
			buttonPalette = SuperheroTheme.PALETTES.AutoOn,
		},
		-- In the slot planned for CRISIS RUSH (docs/ORIGIN_BOSS.md): six bosses, one per origin.
		{
			name = "OriginBossCard",
			title = "ORIGIN FIGHT",
			banner = UiIcons.OriginHub.Backdrop,
			subtitle = "HOURLY",
			lineColor = COLORS.AmberLight,
			buttonText = "PLAY ORIGIN",
			action = "OriginBoss",
			tile = UiIcons.Slices.Tiles.Amber,
			buttonPalette = {
				top = Color3.fromRGB(246, 86, 98),
				mid = COLORS.Crimson,
				deep = COLORS.CrimsonDeep,
				text = COLORS.White,
			},
		},
		{
			name = "BossRushCard",
			title = "CELESTIAL RUSH",
			banner = SpriteSheets.backgrounds.CelestialArishMap.image,
			subtitle = "DAILY EVENT",
			lineColor = COLORS.CrimsonLight,
			buttonText = "PLAY RUSH",
			action = "BossRush",
			tile = UiIcons.Slices.Tiles.Magenta,
			buttonPalette = {
				top = Color3.fromRGB(178, 114, 255),
				mid = Color3.fromRGB(118, 56, 206),
				deep = Color3.fromRGB(64, 26, 126),
				text = COLORS.White,
			},
		},
		{
			name = "ArenaCard",
			title = "ARENA",
			banner = SpriteSheets.backgrounds.ArenaColosseum.image,
			subtitle = "",
			lineColor = COLORS.GoldLight,
			buttonText = "PLAY ARENA",
			action = "Arena",
			tile = UiIcons.Slices.Tiles.Cobalt,
			buttonPalette = SuperheroTheme.BUTTONS.Red,
		},
	}

	-- The card grid: four cards a row; the next rows scroll in from below.
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "ModesGrid"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromScale(0.0, 0.372)
	grid.Size = UDim2.fromScale(1.0, 0.588)
	grid.CanvasSize = UDim2.fromOffset(0, 0)
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ScrollBarThickness = SCROLL_BAR
	grid.ScrollBarImageColor3 = COLORS.Muted
	grid.ScrollBarImageTransparency = 0.3
	grid.VerticalScrollBarInset = Enum.ScrollBarInset.None
	grid.ElasticBehavior = Enum.ElasticBehavior.Never
	grid.ZIndex = 5
	grid.Parent = modal.content

	local onAction: { [string]: () -> () } = {
		WorldBoss = callbacks.onWorldBoss,
		Raids = callbacks.onRaids,
		OriginBoss = callbacks.onOriginBoss,
		BossRush = callbacks.onBossRush,
		Arena = callbacks.onArena,
	}

	local titles = { story.title }
	local lines = { story.stage, story.stars, story.power }
	local buttons = { story.button }
	local tags = { story.tag }
	local cards: { Frame } = {}
	local powerTags: { [string]: PowerTag } = {}
	local infiniteMetaLabel: TextLabel
	local bossRushMetaLabel: TextLabel
	local originBossMetaLabel: TextLabel
	local worldBossMetaLabel: TextLabel
	local arenaMetaLabel: TextLabel
	local arenaDot: ImageLabel
	local spinners: { SpinVfx } = {}
	local nextRaidSlide: (() -> ())? = nil
	for _, spec in modeSpecs do
		local card, title, line, button, tag, onNextSlide = buildModeCard(spec, grid, spinners, function()
			if spec.action == "Arena" and ArenaMenu.locked() then
				SoundPlayer.play("ui_error")
			elseif spec.action == "Infinite" then
				if menu.stage then
					-- Leaves the story stage (or boss fight) for the Infinite run.
					go(callbacks.onInfinite)
				else
					returnToBattle()
				end
			else
				go(onAction[spec.action])
			end
		end)
		if onNextSlide then
			nextRaidSlide = onNextSlide
		end
		powerTags[spec.action] = tag
		table.insert(cards, card)
		table.insert(titles, title)
		table.insert(lines, line)
		table.insert(buttons, button)
		table.insert(tags, tag.value)
		if spec.action == "Infinite" then
			infiniteMetaLabel = line
		elseif spec.action == "BossRush" then
			bossRushMetaLabel = line
		elseif spec.action == "OriginBoss" then
			originBossMetaLabel = line
		elseif spec.action == "WorldBoss" then
			worldBossMetaLabel = line
		elseif spec.action == "Arena" then
			arenaMetaLabel = line
			arenaDot = SuperheroTheme.icon(
				"NotifyDot",
				UiIcons.NotifyBadge,
				UDim2.fromScale(0.97, 0.02),
				UDim2.fromOffset(18, 18),
				card,
				true
			)
			arenaDot.AnchorPoint = Vector2.new(0.5, 0.5)
			arenaDot.ZIndex = 12
			arenaDot.Visible = false
		end
	end

	local groups: { SizeGroup } = {
		{ labels = { activeWaveLabel, teamPowerLabel }, fill = FILL_STRIP },
		{ labels = titles, fill = FILL_TITLE },
		{ labels = lines, fill = FILL_LINE },
		{ labels = buttons, fill = FILL_BUTTON },
		{ labels = tags, fill = FILL_TAG },
	}
	-- Fits the groups on the next frame, once sizes have settled; several asks in one frame fit once.
	local fitPending = false
	local function refit()
		if fitPending then
			return
		end
		fitPending = true
		task.defer(function()
			RunService.Heartbeat:Wait()
			fitPending = false
			fitGroups(groups)
		end)
	end
	for _, group in groups do
		for _, label in group.labels do
			label:GetPropertyChangedSignal("Text"):Connect(refit)
		end
	end

	local function relayout()
		layoutGrid(grid, story.root, cards)
		refit()
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	relayout()

	local footerLabel = SuperheroTheme.text(
		"Footer",
		FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.962),
		UDim2.fromScale(0.92, 0.036),
		modal.content,
		{ strokeThickness = 1.4, zIndex = 6 }
	)

	menu = {
		callbacks = callbacks,
		modal = modal,
		activeWaveLabel = activeWaveLabel,
		teamPowerLabel = teamPowerLabel,
		infiniteMetaLabel = infiniteMetaLabel,
		bossRushMetaLabel = bossRushMetaLabel,
		originBossMetaLabel = originBossMetaLabel,
		worldBossMetaLabel = worldBossMetaLabel,
		arenaMetaLabel = arenaMetaLabel,
		arenaDot = arenaDot,
		showStoryCover = story.showCover,
		storyStageLabel = story.stage,
		storyMetaLabel = story.stars,
		storyPowerLabel = story.power,
		powerTags = powerTags,
		footerLabel = footerLabel,
		refit = refit,
		currentWave = 1,
		bestWave = 0,
		stage = nil,
	}
	refreshLabels(menu)
	refreshPower(menu)
	refreshWorldBoss(menu)

	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)

	-- Animate cover VFX rings/bursts and rotate the Raid Battle boss showcase while open.
	local vfxElapsed = 0
	local raidElapsed = 0
	local RAID_ROTATE_SECONDS = 3.5
	local vfxConn: RBXScriptConnection? = nil
	vfxConn = RunService.RenderStepped:Connect(function(dt: number)
		if not modal.shade.Parent then
			if vfxConn then
				vfxConn:Disconnect()
				vfxConn = nil
			end
			return
		end
		if not modal.shade.Visible then
			return
		end
		vfxElapsed += dt
		for _, fx in spinners do
			if fx.image.Parent then
				if fx.speed ~= 0 then
					fx.image.Rotation = (fx.image.Rotation + fx.speed * dt) % 360
				end
				if fx.pulseBase and fx.pulseAmp and fx.pulseFreq then
					local phase = fx.pulsePhase or 0
					fx.image.ImageTransparency =
						math.clamp(fx.pulseBase + math.sin(vfxElapsed * fx.pulseFreq + phase) * fx.pulseAmp, 0, 1)
				end
			end
		end
		if nextRaidSlide then
			raidElapsed += dt
			if raidElapsed >= RAID_ROTATE_SECONDS then
				raidElapsed -= RAID_ROTATE_SECONDS
				nextRaidSlide()
			end
		end
	end)

	task.spawn(function()
		while modal.shade.Parent do
			if modal.shade.Visible then
				refreshEvents(menu)
			end
			task.wait(1)
		end
	end)
	return menu
end

function PlayMenu.open(menu: PlayMenu)
	refreshEvents(menu)
	refreshLabels(menu)
	refreshPower(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	local tween = TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 })
	-- Sizes measured mid-tween are a little small; fit again once it has settled.
	tween.Completed:Connect(menu.refit)
	tween:Play()
	SoundPlayer.play("ui_modal_open")
end

function PlayMenu.close(menu: PlayMenu)
	if not menu.modal.shade.Visible then
		return
	end
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function PlayMenu.isOpen(menu: PlayMenu): boolean
	return menu.modal.shade.Visible
end

function PlayMenu.setWave(menu: PlayMenu, wave: number)
	menu.currentWave = wave
	refreshLabels(menu)
end

-- The story stage being fought ("1-3", or a mode's name, MODE_STAGES), or nil when it's the
-- Infinite run.
function PlayMenu.setStage(menu: PlayMenu, stage: string?)
	menu.stage = stage
	refreshLabels(menu)
end

-- The World Boss's state from the server (the HUD banner's payload).
function PlayMenu.setWorldBoss(menu: PlayMenu, status: WorldBossStatus)
	menu.worldBoss = status
	refreshWorldBoss(menu)
end

function PlayMenu.setData(menu: PlayMenu, view: PlayerView)
	menu.bestWave = view.bestWave
	refreshLabels(menu)

	-- The story banner: the stage it shows (storyCard), and the stars so far in its act on its
	-- difficulty.
	local key, difficulty, allWon = storyCard(view)
	menu.showStoryCover(key, allWon)
	local act, _, stage = StoryDefinitions.find(key)
	menu.storyStageLabel.Text = if stage and not allWon
		then `NEXT: {StoryDefinitions.label(key)} {stage.name}`
		else "ALL STAGES CLEARED!"
	local have, most = StoryRules.actStars(view.story, difficulty, if act then act.number else 1)
	menu.storyMetaLabel.Text = `{have}/{most} STARS ON {StoryConfig.RULES[difficulty].name}`
	menu.view = view
	refreshEvents(menu)
	refreshPower(menu)
end

return PlayMenu
