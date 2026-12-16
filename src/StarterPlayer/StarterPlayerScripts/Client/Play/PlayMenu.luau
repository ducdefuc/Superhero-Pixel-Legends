--!strict
-- The PLAY Mission Select menu, opened from the left-rail PLAY tile.
-- Displays the active battle strip (the Infinite wave, or the story stage) with the team's power and
-- RETURN TO BATTLE, the wide Story banner (its next stage, stars and the next stage's recommended
-- power; PLAY STORY opens the story menu), and the mode cards (INFINITE, WORLD BOSS, RAIDS, ORIGIN
-- BOSS and BOSS RUSH, the owner's order, 2026-12-15) four to a row, further rows scrolling down with
-- the next row peeking in. The banner and the cards are drawn like the left rail's tiles, dimmed to
-- soft colours (owner, 2026-12-15): the tiles' hand-pixelled 9-slice faces, hard pixel shadows and
-- square art windows. Each card's art carries a tag with the mode's recommended minimum power,
-- coloured against the team's power. Labels of a kind (titles, lines, buttons, tags) share one text
-- size: each is fitted to its own box on one line, and the group takes the smallest. The gaps
-- between cards match the margins. Built on SuperheroTheme's Comic-Tech Arcade modal system.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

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
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local WorldBossRules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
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
}

type Action = "Infinite" | "BossRush" | "OriginBoss" | "WorldBoss" | "Raids"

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
	-- The latest World Boss state from the server; until it comes, the window's own times.
	worldBoss: WorldBossStatus?,
	showStoryCover: (key: string) -> (),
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
local TAG_W, TAG_H = 0.5, 0.14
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
	for _, powers in RaidsConfig.POWERS do
		raids = math.min(raids, powers[1])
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

-- The recommended power of the story's next stage on Normal (or of the first stage once all are
-- cleared).
local function storyPower(view: PlayerView): number
	local key = StoryRules.nextStage(view.story) or StoryDefinitions.playableKeys()[1] or ""
	local _, _, stage = StoryDefinitions.find(key)
	return if stage then StoryRules.recommendedPower(StoryRules.level(key, "Normal")) else 0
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
end

local function refreshLabels(menu: PlayMenu)
	local stage = menu.stage
	menu.activeWaveLabel.Text = if stage == "BOSS RUSH"
			or stage == "WORLD BOSS"
			or stage == "ORIGIN BOSS"
			or stage == "RAIDS"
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

-- Build each cover out of the same art as its encounters.
local function figure(parent: Frame, id: string, x: number, bottom: number, width: number, height: number, z: number, faceLeft: boolean): ImageLabel?
	local sprite = SpriteSheets.enemies[id]
	if not sprite or not sprite.card then return nil end
	local card = sprite.card
	local art = SuperheroTheme.icon(id, card.image, UDim2.fromScale(x, bottom), UDim2.fromScale(width, height), parent, false)
	art.AnchorPoint = Vector2.new(0.5, 1)
	art.ZIndex = z
	if faceLeft then
		art.ImageRectOffset = Vector2.new(card.size.X, 0)
		art.ImageRectSize = Vector2.new(-card.size.X, card.size.Y)
	end
	return art
end

local function celestialCover(window: Frame)
	local bosses = BossRushDefinitions.BOSSES
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.ImageColor3 = Color3.fromRGB(152, 126, 207)
	-- Leave the upper-right corner open for the minimum power tag.
	figure(window, bosses[#bosses].id, 0.36, 0.99, 0.47, 0.94, 8, false)
	figure(window, bosses[#bosses - 1].id, 0.78, 1.06, 0.40, 0.82, 8, false)
	figure(window, bosses[3].id, 0.57, 1.21, 0.38, 0.76, 8, false)
	figure(window, bosses[1].id, 0.15, 1.18, 0.34, 0.73, 8, false)
end

local function paintStory(window: Frame, tag: TextLabel, title: TextLabel, key: string)
	if window:GetAttribute("StageKey") == key then return end
	local act, chapter, stage = StoryDefinitions.find(key)
	if not act or not chapter or not stage then return end
	title.Text = `STORY: {act.name}`
	local map = StoryDefinitions.background(chapter, stage)
	local bg = if map then SpriteSheets.backgrounds[map] else nil
	local art = window:FindFirstChild("Art") :: ImageLabel
	art.Image = if bg then bg.image else SpriteSheets.backgrounds.HellsKitchen.image
	art.ImageColor3 = Color3.fromRGB(236, 220, 226)
	tag.Text = `CHAPTER {chapter.number}`
	local old = window:FindFirstChild("Encounter")
	if old then old:Destroy() end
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
		if #cast >= 3 then break end
	end
	if cast[3] then figure(scene, cast[3], 0.889, 1.20, 0.215, 1.02, 8, true) end
	if cast[2] then figure(scene, cast[2], 0.515, 1.21, 0.237, 1.07, 8, true) end
	if cast[1] then
		local lead = figure(scene, cast[1], 0.714, 1.33, 0.312, 1.29, 9, true)
		-- The next stage is undefeated. Match the hidden portrait on the Story map.
		if lead and StoryRules.enemyRank(cast[1]) ~= "Goon" then
			lead.ImageColor3 = Color3.fromRGB(13, 11, 24)
			SuperheroTheme.text("Mystery", "?", COLORS.GoldLight, UDim2.fromScale(0.65, 0.29),
				UDim2.fromScale(0.128, 0.42), scene, { strokeThickness = 2, zIndex = 10 })
		end
	end
	window:SetAttribute("StageKey", key)
end

type StoryBanner = {
	root: Frame,
	showCover: (key: string) -> (),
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
	local artWindow =
		buildArtWindow(SpriteSheets.backgrounds.HellsKitchen.image, UDim2.fromOffset(14, 13), UDim2.new(0.38, -14, 1, -31), face)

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
	local function showCover(key: string)
		paintStory(artWindow, tag, title, key)
	end
	showCover(StoryDefinitions.playableKeys()[1] or "")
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
	tag.ZIndex = 9
	tag.Parent = window
	SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)

	local value = SuperheroTheme.text(
		"Value",
		"ANY POWER",
		COLORS.White,
		UDim2.fromScale(0.05, 0.1),
		UDim2.fromScale(0.9, 0.8),
		tag,
		{ strokeThickness = 1.2, zIndex = 11 }
	)
	return { frame = tag, value = value }
end

-- One mode card on the grid, drawn like the left rail's tiles: its name, its art with the power tag,
-- its event line and the mode's button on the tile's face. Layout places and sizes it. Returns the
-- card, its title, its line, its button's label and its power tag.
local function buildModeCard(
	spec: ModeCardSpec,
	grid: ScrollingFrame,
	onSelect: () -> ()
): (Frame, TextLabel, TextLabel, TextLabel, PowerTag)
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
	if spec.action == "BossRush" then
		celestialCover(window)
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

	return card, title, line, cta.label, tag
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
			banner = UiIcons.Banners.WorldBoss,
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
			banner = UiIcons.Banners.Raids,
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
			banner = UiIcons.Banners.OriginBoss,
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
			banner = SpriteSheets.backgrounds.BossRush.image,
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
	for _, spec in modeSpecs do
		local card, title, line, button, tag = buildModeCard(spec, grid, function()
			if spec.action == "Infinite" then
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

-- The story stage being fought ("1-3", or "BOSS RUSH" in a Boss Rush run), or nil when it's the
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

	-- The story banner: the next stage to play, and the stars so far on Normal.
	local nextKey = StoryRules.nextStage(view.story)
	menu.showStoryCover(nextKey or StoryDefinitions.playableKeys()[1] or "")
	local _, _, stage = StoryDefinitions.find(nextKey or "")
	menu.storyStageLabel.Text = if nextKey and stage
		then `NEXT: {StoryDefinitions.label(nextKey)} {stage.name}`
		else "ALL STAGES CLEARED!"
	local have, most = 0, 0
	for _, act in StoryDefinitions.ACTS do
		for _, chapter in act.chapters do
			if chapter.playable then
				local stars, max = StoryRules.chapterStars(view.story, "Normal", act.number, chapter)
				have += stars
				most += max
			end
		end
	end
	menu.storyMetaLabel.Text = `{have}/{most} STARS ON NORMAL`
	menu.view = view
	refreshEvents(menu)
	refreshPower(menu)
end

return PlayMenu
