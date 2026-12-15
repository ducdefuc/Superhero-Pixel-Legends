--!strict
-- The PLAY Mission Select menu, opened from the left-rail PLAY tile.
-- Displays the active battle strip (the Infinite wave, or the story stage) with RETURN TO BATTLE,
-- the wide Story banner (its next stage and stars; PLAY STORY opens the story menu), and five
-- superhero mode cards (INFINITE, WORLD BOSS, BOSS RUSH, ORIGIN BOSS and RAIDS). Built
-- on SuperheroTheme's Comic-Tech Arcade modal system.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local OriginBossDefinitions = require(ReplicatedStorage.Features.OriginBoss.OriginBossDefinitions)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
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

export type PlayMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	activeWaveLabel: TextLabel,
	infiniteMetaLabel: TextLabel,
	bossRushMetaLabel: TextLabel,
	originBossMetaLabel: TextLabel,
	storyStageLabel: TextLabel,
	storyMetaLabel: TextLabel,
	footerLabel: TextLabel,
	toastVersion: number,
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
	buttonText: string,
	accentTop: Color3,
	accentMid: Color3,
	accentDeep: Color3,
	buttonPalette: SuperheroTheme.ButtonPalette,
	live: boolean,
	-- What a live card's button does.
	action: ("Infinite" | "BossRush" | "OriginBoss" | "WorldBoss" | "Raids")?,
	toastMessage: string?,
}

local DEFAULT_FOOTER = "MORE SUPERHERO MISSIONS & CITY DISTRICTS COMING SOON"

local PlayMenu = {}

local function showToast(menu: PlayMenu, message: string)
	menu.toastVersion += 1
	local version = menu.toastVersion
	menu.footerLabel.Text = message
	menu.footerLabel.TextColor3 = COLORS.GoldLight
	task.delay(2.4, function()
		if menu.toastVersion == version then
			menu.footerLabel.Text = DEFAULT_FOOTER
			menu.footerLabel.TextColor3 = COLORS.Muted
		end
	end)
end

local function refreshEvents(menu: PlayMenu)
	local view = menu.view
	if not view then
		return
	end
	local now = workspace:GetServerTimeNow()
	local remaining = BossRushRules.cooldownLeft(view.bossRush, now)
	menu.bossRushMetaLabel.Text = if remaining > 0
		then `DAILY RESET IN {BossRushRules.formatCooldown(remaining)}`
		else `DAILY  •  BEST {view.bossRush.best}/{#BossRushDefinitions.BOSSES}`
	local left = 0
	for _, boss in OriginBossDefinitions.BOSSES do
		left += OriginBossRules.winsLeft(view.originBoss, boss.id, now)
	end
	menu.originBossMetaLabel.Text =
		`HOURLY WINS LEFT {left}/{OriginBossConfig.WINS_PER_HOUR * #OriginBossDefinitions.BOSSES}`
end

local function refreshLabels(menu: PlayMenu)
	local stage = menu.stage
	menu.activeWaveLabel.Text = if stage == "BOSS RUSH"
			or stage == "WORLD BOSS"
			or stage == "ORIGIN BOSS"
			or stage == "RAIDS"
		then `{stage}  —  ACTIVE NOW`
		elseif stage then `STORY STAGE {stage}  —  ACTIVE NOW`
		else `WAVE {menu.currentWave}  —  ACTIVE NOW`
	local bestText = if menu.bestWave > 0 then `BEST WAVE {menu.bestWave}` else "BEST WAVE --"
	menu.infiniteMetaLabel.Text = if stage then `{bestText}  •  PAUSED` else `{bestText}  •  PLAYING NOW`
end

local function returnButtonPalette(): SuperheroTheme.ButtonPalette
	return {
		top = Color3.fromRGB(86, 198, 255),
		mid = Color3.fromRGB(36, 136, 224),
		deep = Color3.fromRGB(18, 76, 152),
		text = COLORS.White,
	}
end

local function buildActiveStrip(content: Frame, onReturn: () -> ()): TextLabel
	local strip = Instance.new("Frame")
	strip.Name = "ActiveStrip"
	strip.BackgroundColor3 = COLORS.White
	strip.BorderSizePixel = 0
	strip.Position = UDim2.fromScale(0.06, 0.01)
	strip.Size = UDim2.fromScale(0.88, 0.105)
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
		"WAVE 1  —  ACTIVE NOW",
		COLORS.GoldLight,
		UDim2.fromScale(0.065, 0.14),
		UDim2.fromScale(0.54, 0.72),
		strip,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 6 }
	)

	local returnButton = SuperheroTheme.arcadeButton({
		name = "ReturnButton",
		text = "RETURN TO BATTLE",
		position = UDim2.fromScale(0.985, 0.5),
		size = UDim2.fromScale(0.35, 0.76),
		anchor = Vector2.new(1, 0.5),
		parent = strip,
		palette = returnButtonPalette(),
		zIndex = 6,
	})
	returnButton.root.Activated:Connect(onReturn)

	return activeLabel
end

local function buildStoryBanner(content: Frame, onStory: () -> ()): (TextLabel, TextLabel)
	local card = Instance.new("Frame")
	card.Name = "StoryCampaign"
	card.BackgroundColor3 = COLORS.White
	card.BorderSizePixel = 0
	card.Position = UDim2.fromScale(0.0, 0.138)
	card.Size = UDim2.fromScale(1.0, 0.285)
	card.ZIndex = 5
	card.Parent = content
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.gradient(card, Color3.fromRGB(32, 44, 82), Color3.fromRGB(16, 22, 46), 90)
	SuperheroTheme.stroke(card, COLORS.Steel, 2)

	-- Panoramic Manhattan rooftop superhero pixel art on the left
	local artFrame = Instance.new("Frame")
	artFrame.Name = "ArtFrame"
	artFrame.BackgroundColor3 = COLORS.Inset
	artFrame.BorderSizePixel = 0
	artFrame.Position = UDim2.fromScale(0.012, 0.07)
	artFrame.Size = UDim2.fromScale(0.45, 0.86)
	artFrame.ClipsDescendants = true
	artFrame.ZIndex = 6
	artFrame.Parent = card
	SuperheroTheme.corner(artFrame, 3)
	SuperheroTheme.stroke(artFrame, COLORS.Ink, 2)

	local art = Instance.new("ImageLabel")
	art.Name = "Banner"
	art.BackgroundTransparency = 1
	art.Image = UiIcons.Banners.Story
	art.ResampleMode = Enum.ResamplerMode.Pixelated
	art.ScaleType = Enum.ScaleType.Crop
	art.Size = UDim2.fromScale(1, 1)
	art.ZIndex = 6
	art.Parent = artFrame

	-- Subtle comic district tag over top-left of art
	local distTag = SuperheroTheme.text(
		"DistrictTag",
		"CITY PATROL",
		COLORS.GoldLight,
		UDim2.fromScale(0.025, 0.06),
		UDim2.fromScale(0.28, 0.22),
		artFrame,
		{ strokeThickness = 1.5, zIndex = 8 }
	)
	distTag.BackgroundTransparency = 0.15
	distTag.BackgroundColor3 = COLORS.Ink
	SuperheroTheme.corner(distTag, 2)
	SuperheroTheme.stroke(distTag, COLORS.Gold, 1.2)

	-- Right-side story details (clean margin away from action button)
	SuperheroTheme.text(
		"Title",
		"STORY: STREET LEGENDS",
		COLORS.White,
		UDim2.fromScale(0.482, 0.14),
		UDim2.fromScale(0.27, 0.24),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 6 }
	)
	local stageLabel = SuperheroTheme.text(
		"Chapter",
		"1-1",
		COLORS.GoldLight,
		UDim2.fromScale(0.482, 0.43),
		UDim2.fromScale(0.27, 0.17),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 6 }
	)
	local metaLabel = SuperheroTheme.text(
		"Meta",
		"0 STARS",
		COLORS.Muted,
		UDim2.fromScale(0.482, 0.64),
		UDim2.fromScale(0.27, 0.16),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 6 }
	)

	local actionButton = SuperheroTheme.arcadeButton({
		name = "StoryButton",
		text = "PLAY STORY",
		position = UDim2.fromScale(0.985, 0.5),
		size = UDim2.fromScale(0.215, 0.40),
		anchor = Vector2.new(1, 0.5),
		parent = card,
		palette = {
			top = Color3.fromRGB(255, 110, 116),
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
		},
		zIndex = 6,
	})
	actionButton.root.Activated:Connect(onStory)
	return stageLabel, metaLabel
end

local function buildModeCard(spec: ModeCardSpec, index: number, container: Frame, onSelect: () -> ()): TextLabel
	local gap = 0.012
	local width = (1 - 4 * gap) / 5
	local x = (index - 1) * (width + gap)

	local card = Instance.new("Frame")
	card.Name = spec.name
	card.BackgroundColor3 = COLORS.White
	card.BorderSizePixel = 0
	card.Position = UDim2.fromScale(x, 0)
	card.Size = UDim2.fromScale(width, 1)
	card.ZIndex = 5
	card.Parent = container
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.triGradient(card, spec.accentTop, spec.accentMid, spec.accentDeep)
	SuperheroTheme.stroke(card, if spec.live then COLORS.GoldLight else COLORS.Ink, 2.5)

	-- Inner dark comic frame so artwork and CTA button pop cleanly
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundColor3 = COLORS.Inset
	inner.BackgroundTransparency = 0.28
	inner.BorderSizePixel = 0
	inner.Position = UDim2.fromOffset(3, 3)
	inner.Size = UDim2.new(1, -6, 1, -6)
	inner.ZIndex = 6
	inner.Parent = card
	SuperheroTheme.corner(inner, 3)

	-- Mode Title
	SuperheroTheme.text(
		"Title",
		spec.title,
		COLORS.White,
		UDim2.fromScale(0.05, 0.03),
		UDim2.fromScale(0.90, 0.13),
		inner,
		{ strokeThickness = 2, zIndex = 7 }
	)

	-- Framed 16-bit Pixel Art Banner Window
	local artBox = Instance.new("Frame")
	artBox.Name = "ArtBox"
	artBox.BackgroundColor3 = COLORS.Ink
	artBox.BorderSizePixel = 0
	artBox.Position = UDim2.fromScale(0.05, 0.18)
	artBox.Size = UDim2.fromScale(0.90, 0.45)
	artBox.ClipsDescendants = true
	artBox.ZIndex = 7
	artBox.Parent = inner
	SuperheroTheme.corner(artBox, 3)
	SuperheroTheme.stroke(artBox, COLORS.Ink, 2)

	local banner = Instance.new("ImageLabel")
	banner.Name = "Art"
	banner.BackgroundTransparency = 1
	banner.Image = spec.banner
	banner.ResampleMode = Enum.ResamplerMode.Pixelated
	banner.ScaleType = Enum.ScaleType.Crop
	banner.Size = UDim2.fromScale(1, 1)
	banner.ZIndex = 7
	banner.Parent = artBox

	-- Status badge over top-right corner of artwork (LIVE emerald vs SOON lock)
	local badge = Instance.new("Frame")
	badge.Name = "StatusBadge"
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.fromScale(0.96, 0.06)
	badge.Size = UDim2.fromScale(if spec.live then 0.30 else 0.34, 0.22)
	badge.BackgroundColor3 = if spec.live then COLORS.Emerald else COLORS.Ink
	badge.BackgroundTransparency = if spec.live then 0 else 0.18
	badge.BorderSizePixel = 0
	badge.ZIndex = 9
	badge.Parent = artBox
	SuperheroTheme.corner(badge, 2)
	SuperheroTheme.stroke(badge, if spec.live then COLORS.Ink else COLORS.Steel, 1.5)

	SuperheroTheme.text(
		"Text",
		if spec.live then "LIVE" else "SOON",
		if spec.live then COLORS.White else COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.08),
		UDim2.fromScale(0.84, 0.84),
		badge,
		{ strokeThickness = 1.4, zIndex = 10 }
	)

	-- Mode telemetry / subtitle line
	local metaLabel = SuperheroTheme.text(
		"Meta",
		spec.subtitle,
		if spec.live then COLORS.EmeraldLight else COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.655),
		UDim2.fromScale(0.90, 0.115),
		inner,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	-- Tactile 3D Arcade CTA button
	local cta = SuperheroTheme.arcadeButton({
		name = "ActionButton",
		text = spec.buttonText,
		position = UDim2.fromScale(0.06, 0.795),
		size = UDim2.fromScale(0.88, 0.175),
		parent = inner,
		palette = spec.buttonPalette,
		icon = if spec.live then nil else UiIcons.Lock,
		zIndex = 7,
	})
	cta.root.Activated:Connect(onSelect)

	return metaLabel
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

	local activeWaveLabel = buildActiveStrip(modal.content, returnToBattle)

	local storyStageLabel, storyMetaLabel = buildStoryBanner(modal.content, function()
		modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		callbacks.onStory()
	end)

	local modesRow = Instance.new("Frame")
	modesRow.Name = "ModesRow"
	modesRow.BackgroundTransparency = 1
	modesRow.Position = UDim2.fromScale(0.0, 0.448)
	modesRow.Size = UDim2.fromScale(1.0, 0.492)
	modesRow.ZIndex = 5
	modesRow.Parent = modal.content

	local modeSpecs: { ModeCardSpec } = {
		{
			name = "InfiniteCard",
			title = "INFINITE",
			banner = SpriteSheets.backgrounds.Infinite.image,
			subtitle = "BEST WAVE --  •  PLAYING NOW",
			buttonText = "PLAY INFINITE",
			action = "Infinite",
			accentTop = Color3.fromRGB(58, 86, 178),
			accentMid = Color3.fromRGB(34, 52, 118),
			accentDeep = Color3.fromRGB(18, 28, 68),
			buttonPalette = {
				top = COLORS.GoldLight,
				mid = COLORS.Gold,
				deep = COLORS.AmberDeep,
				text = COLORS.White,
			},
			live = true,
		},
		{
			name = "WorldBossCard",
			title = "WORLD BOSS",
			banner = UiIcons.Banners.WorldBoss,
			subtitle = "ALL SERVERS  •  SHARED HP",
			buttonText = "PLAY WORLD BOSS",
			action = "WorldBoss",
			accentTop = Color3.fromRGB(132, 34, 54),
			accentMid = Color3.fromRGB(78, 22, 38),
			accentDeep = Color3.fromRGB(38, 12, 24),
			buttonPalette = {
				top = Color3.fromRGB(82, 168, 244),
				mid = Color3.fromRGB(40, 114, 198),
				deep = Color3.fromRGB(22, 64, 128),
				text = COLORS.White,
			},
			live = true,
		},
		{
			name = "BossRushCard",
			title = "BOSS RUSH",
			banner = UiIcons.Banners.BossRush,
			subtitle = "DAILY EVENT",
			buttonText = "PLAY BOSS RUSH",
			action = "BossRush",
			accentTop = Color3.fromRGB(110, 44, 146),
			accentMid = Color3.fromRGB(66, 26, 94),
			accentDeep = Color3.fromRGB(34, 14, 54),
			buttonPalette = {
				top = Color3.fromRGB(178, 114, 255),
				mid = Color3.fromRGB(118, 56, 206),
				deep = Color3.fromRGB(64, 26, 126),
				text = COLORS.White,
			},
			live = true,
		},
		-- In the slot planned for CRISIS RUSH (docs/ORIGIN_BOSS.md): six bosses, one per origin.
		{
			name = "OriginBossCard",
			title = "ORIGIN BOSS",
			banner = UiIcons.Banners.OriginBoss,
			subtitle = "HOURLY EVENT",
			buttonText = "PLAY ORIGIN BOSS",
			action = "OriginBoss",
			accentTop = Color3.fromRGB(36, 102, 168),
			accentMid = Color3.fromRGB(22, 58, 108),
			accentDeep = Color3.fromRGB(14, 30, 62),
			buttonPalette = {
				top = Color3.fromRGB(246, 86, 98),
				mid = COLORS.Crimson,
				deep = COLORS.CrimsonDeep,
				text = COLORS.White,
			},
			live = true,
		},
		{
			name = "RaidsCard",
			title = "RAIDS",
			banner = UiIcons.Banners.Raids,
			subtitle = "SOLO  •  PARTY",
			buttonText = "PLAY RAIDS",
			action = "Raids",
			accentTop = Color3.fromRGB(46, 156, 135),
			accentMid = Color3.fromRGB(18, 94, 98),
			accentDeep = Color3.fromRGB(8, 42, 58),
			buttonPalette = SuperheroTheme.PALETTES.AutoOn,
			live = true,
		},
	}

	local infiniteMetaLabel: TextLabel
	local bossRushMetaLabel: TextLabel
	local originBossMetaLabel: TextLabel
	for idx, spec in modeSpecs do
		local meta = buildModeCard(spec, idx, modesRow, function()
			if spec.action == "BossRush" then
				modal.shade.Visible = false
				SoundPlayer.play("ui_click")
				callbacks.onBossRush()
			elseif spec.action == "WorldBoss" then
				modal.shade.Visible = false
				SoundPlayer.play("ui_click")
				callbacks.onWorldBoss()
			elseif spec.action == "OriginBoss" then
				modal.shade.Visible = false
				SoundPlayer.play("ui_click")
				callbacks.onOriginBoss()
			elseif spec.action == "Raids" then
				modal.shade.Visible = false
				SoundPlayer.play("ui_click")
				callbacks.onRaids()
			elseif spec.live then
				if menu.stage then
					-- Leaves the story stage for the Infinite run.
					modal.shade.Visible = false
					SoundPlayer.play("ui_click")
					callbacks.onInfinite()
				else
					returnToBattle()
				end
			elseif spec.toastMessage then
				SoundPlayer.play("ui_error")
				showToast(menu, spec.toastMessage)
			end
		end)
		if spec.action == "Infinite" then
			infiniteMetaLabel = meta
		elseif spec.action == "BossRush" then
			bossRushMetaLabel = meta
		elseif spec.action == "OriginBoss" then
			originBossMetaLabel = meta
		end
	end

	local footerLabel = SuperheroTheme.text(
		"Footer",
		DEFAULT_FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.955),
		UDim2.fromScale(0.92, 0.045),
		modal.content,
		{ strokeThickness = 1.4, zIndex = 6 }
	)

	menu = {
		callbacks = callbacks,
		modal = modal,
		activeWaveLabel = activeWaveLabel,
		infiniteMetaLabel = infiniteMetaLabel,
		bossRushMetaLabel = bossRushMetaLabel,
		originBossMetaLabel = originBossMetaLabel,
		storyStageLabel = storyStageLabel,
		storyMetaLabel = storyMetaLabel,
		footerLabel = footerLabel,
		toastVersion = 0,
		currentWave = 1,
		bestWave = 0,
		stage = nil,
	}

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
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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

function PlayMenu.setData(menu: PlayMenu, view: PlayerView)
	menu.bestWave = view.bestWave
	refreshLabels(menu)

	-- The story banner: the next stage to play, and the stars so far on Normal.
	local nextKey = StoryRules.nextStage(view.story)
	local _, _, stage = StoryDefinitions.find(nextKey or "")
	if nextKey and stage then
		menu.storyStageLabel.Text = `NEXT: {StoryDefinitions.label(nextKey)}  {stage.name}`
	else
		menu.storyStageLabel.Text = "ALL STAGES CLEARED!"
	end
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
end

return PlayMenu
