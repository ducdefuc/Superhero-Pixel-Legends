--!strict
-- The player's own Comic-Tech HUD readouts from their save:
-- - Top-left (clear of Roblox topbar icons): Player Level crest + beveled XP bar with live XP/next text.
-- - Top-right: the currency panel: rainbow Infinity Gems (bought with Robux), gems, and the shop's +,
--   with the SETTINGS gear beside it.
-- Floating comic pop-ups fire when a cleared wave pays out gems or grants a level up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type WaveRewards = PlayerDataTypes.WaveRewards

local COLORS = SuperheroTheme.COLORS

-- Seconds the "+gems" / "LEVEL UP!" pop-ups rise and fade.
local POPUP_TIME = 1.15
local POPUP_RISE = 0.055
local LEVEL_UP_TIME = 1.65

export type PlayerHud = {
	layer: Frame,
	levelPanel: SuperheroTheme.Panel,
	levelLabel: TextLabel,
	xpMeter: SuperheroTheme.Meter,
	titleTag: TextLabel,
	gemsPanel: SuperheroTheme.Panel,
	gemsLabel: TextLabel,
	-- Infinity Gems (docs/MONETIZATION.md): the rainbow count, the button over it and the shop's +
	-- (both open the shop: BattleView connects them), and the last count shown (nil before the first).
	infinityLabel: TextLabel,
	infinityButton: TextButton,
	plusButton: SuperheroTheme.ArcadeButton,
	-- The gear beside the gems: SETTINGS (MoreMenu's page; BattleView connects it).
	settingsButton: SuperheroTheme.ArcadeButton,
	lastInfinity: number?,
	levelPopupX: number,
	gemsPopupX: number,
	infinityPopupX: number,
	-- Where the gems' pop-ups start, as a share of the screen's height: under PLAYERS, so they don't
	-- cover it.
	gemsPopupY: number,
	viewH: number,
	movingBorder: boolean,
}

local PlayerHud = {}

local function gemsPopupY(layout: BattleLayout.HudLayout): number
	return BattleLayout.topRight(layout).below / layout.viewH + POPUP_RISE
end

-- Top bar (dynamically positioned right of Roblox CoreGui icons on both PC and mobile).
local function buildLevelPanel(
	layer: Frame,
	layout: BattleLayout.HudLayout
): (SuperheroTheme.Panel, TextLabel, SuperheroTheme.Meter)
	local panel = SuperheroTheme.panel({
		name = "LevelPanel",
		position = UDim2.fromOffset(layout.levelX, layout.topY + math.round(layout.viewH * 0.004)),
		size = UDim2.fromOffset(layout.levelW, layout.levelH),
		parent = layer,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		rivets = true,
		zIndex = 3,
	})
	panel.root.Visible = false

	-- Recessed dark level crest on the left inside the panel (clear of corner rivets on phones)
	local crest = Instance.new("Frame")
	crest.Name = "LevelCrest"
	crest.BackgroundColor3 = COLORS.Inset
	crest.BorderSizePixel = 0
	crest.AnchorPoint = Vector2.new(0, 0.5)
	crest.Position = UDim2.fromScale(0.06, 0.5)
	crest.Size = UDim2.fromScale(0.27, 0.72)
	crest.ZIndex = 4
	crest.Parent = panel.body
	SuperheroTheme.corner(crest, 2)
	SuperheroTheme.stroke(crest, COLORS.Steel, 1.5)

	local lvTag = SuperheroTheme.text(
		"Tag",
		"LV",
		COLORS.Gold,
		UDim2.fromScale(0.06, 0.16),
		UDim2.fromScale(0.42, 0.68),
		crest,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)
	lvTag.TextTransparency = 0.05

	local levelLabel = SuperheroTheme.text(
		"Value",
		"1",
		COLORS.White,
		UDim2.fromScale(0.46, 0.1),
		UDim2.fromScale(0.5, 0.8),
		crest,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.8, zIndex = 5 }
	)

	-- Beveled XP meter on the right with live "xp / xpToNext XP" text
	local xpMeter = SuperheroTheme.meter({
		name = "XpMeter",
		position = UDim2.fromScale(0.355, 0.2),
		size = UDim2.fromScale(0.585, 0.6),
		parent = panel.body,
		fillLight = COLORS.CyanLight,
		fillMain = COLORS.Cobalt,
		text = "0 / 100 XP",
		zIndex = 4,
	})
	xpMeter.setValue(0, 0)

	return panel, levelLabel, xpMeter
end

-- The rainbow the Infinity Gem count is painted with; its offset drifts (PlayerHud.create).
local function rainbowSequence(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 120)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 170, 64)),
		ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 236, 92)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 240, 120)),
		ColorSequenceKeypoint.new(0.67, Color3.fromRGB(80, 220, 255)),
		ColorSequenceKeypoint.new(0.84, Color3.fromRGB(120, 140, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 92, 120)),
	})
end

type CurrencyParts = {
	infinityLabel: TextLabel,
	infinityGradient: UIGradient,
	infinityButton: TextButton,
	plusButton: SuperheroTheme.ArcadeButton,
}

-- Top-right: the currency panel, left of the SETTINGS gear: Infinity Gems (rainbow, bought with
-- Robux, docs/MONETIZATION.md) on the left, gems on the right, and a green + that opens the shop.
local function buildGemsPanel(
	layer: Frame,
	layout: BattleLayout.HudLayout
): (SuperheroTheme.Panel, TextLabel, CurrencyParts)
	local panel = SuperheroTheme.panel({
		name = "GemsPanel",
		position = UDim2.fromOffset(layout.gemsRightX, layout.topY + math.round(layout.viewH * 0.004)),
		size = UDim2.fromOffset(layout.gemsW, layout.gemsH),
		anchor = Vector2.new(1, 0),
		parent = layer,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		rivets = true,
		zIndex = 3,
	})
	panel.root.Visible = false

	-- Infinity Gems: the whole left part is a button that opens the shop.
	local infinityButton = Instance.new("TextButton")
	infinityButton.Name = "Infinity"
	infinityButton.Text = ""
	infinityButton.AutoButtonColor = false
	infinityButton.BackgroundTransparency = 1
	infinityButton.Position = UDim2.fromScale(0.02, 0)
	infinityButton.Size = UDim2.fromScale(0.34, 1)
	infinityButton.ZIndex = 5
	infinityButton.Parent = panel.body

	local infinityIcon = SuperheroTheme.icon(
		"InfinityIcon",
		UiIcons.InfinityGem,
		UDim2.fromScale(0.16, 0.5),
		UDim2.fromScale(0.4, 0.76),
		infinityButton,
		false
	)
	infinityIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	infinityIcon.ZIndex = 6
	local infinityAspect = Instance.new("UIAspectRatioConstraint")
	infinityAspect.AspectRatio = 18 / 16
	infinityAspect.Parent = infinityIcon

	local infinityLabel = SuperheroTheme.text(
		"InfinityCount",
		"0",
		COLORS.White,
		UDim2.fromScale(0.36, 0.14),
		UDim2.fromScale(0.62, 0.72),
		infinityButton,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 6 }
	)
	local infinityGradient = Instance.new("UIGradient")
	infinityGradient.Color = rainbowSequence()
	infinityGradient.Parent = infinityLabel

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BackgroundColor3 = COLORS.Steel
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromScale(0.37, 0.18)
	divider.Size = UDim2.new(0, 2, 0.64, 0)
	divider.ZIndex = 5
	divider.Parent = panel.body

	-- Gems: the icon sits straight on the panel, with no backing behind it.
	local gemIcon = SuperheroTheme.icon(
		"GemIcon",
		UiIcons.Gem,
		UDim2.fromScale(0.45, 0.5),
		UDim2.fromScale(0.16, 0.76),
		panel.body,
		true
	)
	gemIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	gemIcon.ZIndex = 5

	local count = SuperheroTheme.text(
		"Count",
		"0",
		COLORS.White,
		UDim2.fromScale(0.52, 0.14),
		UDim2.fromScale(0.33, 0.72),
		panel.body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 2, zIndex = 5 }
	)

	-- The shop's +.
	local plusButton = SuperheroTheme.arcadeButton({
		name = "ShopPlus",
		text = "+",
		position = UDim2.fromScale(0.985, 0.5),
		size = UDim2.fromScale(0.12, 0.84),
		anchor = Vector2.new(1, 0.5),
		parent = panel.body,
		palette = {
			top = Color3.fromRGB(86, 232, 138),
			mid = COLORS.Emerald,
			deep = COLORS.EmeraldDeep,
			text = COLORS.White,
			slice = UiIcons.Slices.Buttons.Emerald,
		},
		zIndex = 6,
	})
	local plusAspect = Instance.new("UIAspectRatioConstraint")
	plusAspect.AspectRatio = 1
	plusAspect.Parent = plusButton.root

	return panel,
		count,
		{
			infinityLabel = infinityLabel,
			infinityGradient = infinityGradient,
			infinityButton = infinityButton,
			plusButton = plusButton,
		}
end

function PlayerHud.create(layer: Frame): PlayerHud
	local initial = BattleLayout.adaptiveHudLayout(PixelCanvas.hudMetrics(layer))
	local levelPanel, levelLabel, xpMeter = buildLevelPanel(layer, initial)
	local gemsPanel, gemsLabel, currency = buildGemsPanel(layer, initial)
	local settingsButton = SuperheroTheme.iconButton({
		name = "SettingsButton",
		icon = UiIcons.MoreMenu.Settings,
		parent = layer,
		palette = SuperheroTheme.PALETTES.AutoOff,
		zIndex = 4,
	})
	settingsButton.root.Visible = false

	-- Equipped Bond Title pill tucked neatly below the top-left Player Level panel
	local titleTag = SuperheroTheme.text(
		"BondTitle",
		"",
		COLORS.GoldLight,
		UDim2.new(0, 0, 1, 2),
		UDim2.new(1, 0, 0, 16),
		levelPanel.root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	)
	titleTag.Visible = false

	local hud: PlayerHud = {
		layer = layer,
		levelPanel = levelPanel,
		levelLabel = levelLabel,
		xpMeter = xpMeter,
		titleTag = titleTag,
		gemsPanel = gemsPanel,
		gemsLabel = gemsLabel,
		infinityLabel = currency.infinityLabel,
		infinityButton = currency.infinityButton,
		plusButton = currency.plusButton,
		settingsButton = settingsButton,
		lastInfinity = nil,
		levelPopupX = initial.levelPopupX,
		gemsPopupX = initial.gemsPopupX,
		infinityPopupX = initial.infinityPopupX,
		gemsPopupY = gemsPopupY(initial),
		viewH = initial.viewH,
		movingBorder = false,
	}

	local rainbowDrift = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if hud.movingBorder and levelPanel.root.Visible then
			levelPanel.rimGradient.Rotation = (levelPanel.rimGradient.Rotation + 90 * dt) % 360
		end
		-- The Infinity Gem count's rainbow drifts across it.
		if gemsPanel.root.Visible then
			rainbowDrift = (rainbowDrift + dt * 0.25) % 1
			currency.infinityGradient.Offset = Vector2.new(rainbowDrift * 2 - 1, 0)
		end
	end)

	PixelCanvas.onHudMetricsChanged(
		layer,
		function(viewW: number, viewH: number, topbarRightPx: number, topbarBottomPx: number)
			local layout = BattleLayout.adaptiveHudLayout(viewW, viewH, topbarRightPx, topbarBottomPx)
			local panelY = layout.topY + math.round(layout.viewH * 0.004)
			levelPanel.root.Position = UDim2.fromOffset(layout.levelX, panelY)
			levelPanel.root.Size = UDim2.fromOffset(layout.levelW, layout.levelH)
			gemsPanel.root.Position = UDim2.fromOffset(layout.gemsRightX, panelY)
			gemsPanel.root.Size = UDim2.fromOffset(layout.gemsW, layout.gemsH)
			BattleLayout.put(settingsButton.root, BattleLayout.topRight(layout).settings)
			hud.levelPopupX = layout.levelPopupX
			hud.gemsPopupX = layout.gemsPopupX
			hud.infinityPopupX = layout.infinityPopupX
			hud.gemsPopupY = gemsPopupY(layout)
			hud.viewH = layout.viewH
		end
	)

	return hud
end

local function popUp(hud: PlayerHud, text: string, color: Color3, position: UDim2, size: UDim2, duration: number)
	local pop = SuperheroTheme.text("PopUp", text, color, position, size, hud.layer, {
		align = Enum.TextXAlignment.Center,
		strokeThickness = 2.5,
		zIndex = 8,
	})
	pop.AnchorPoint = Vector2.new(0.5, 0)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(duration, Enum.EasingStyle.Quad), {
		Position = position - UDim2.fromScale(0, POPUP_RISE),
	}):Play()

	local stroke = pop:FindFirstChildOfClass("UIStroke")
	local fade =
		TweenInfo.new(duration * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration * 0.6)
	TweenService:Create(pop, fade, { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(duration, pop.Destroy, pop)
end

-- Shows the player's latest numbers and triggers floating pop-ups on wave payouts / level ups.
function PlayerHud.show(hud: PlayerHud, view: PlayerView, rewards: WaveRewards?)
	hud.levelPanel.root.Visible = true
	hud.gemsPanel.root.Visible = true
	hud.settingsButton.root.Visible = true
	hud.levelLabel.Text = tostring(view.level)
	hud.gemsLabel.Text = SuperheroTheme.withCommas(view.gems)
	local infinity = view.infinityGems or 0
	hud.infinityLabel.Text = SuperheroTheme.withCommas(infinity)
	local lastInfinity = hud.lastInfinity
	hud.lastInfinity = infinity
	if lastInfinity and infinity > lastInfinity then
		SoundPlayer.play("prog_gems_clink")
		popUp(
			hud,
			`+{SuperheroTheme.withCommas(infinity - lastInfinity)}`,
			Color3.fromRGB(255, 170, 236),
			UDim2.new(0, hud.infinityPopupX, hud.gemsPopupY, 0),
			UDim2.fromOffset(math.round(hud.viewH * 0.18), math.round(hud.viewH * 0.042)),
			POPUP_TIME
		)
	end

	local xpToNext = math.max(view.xpToNext, 1)
	local share = math.clamp(view.xp / xpToNext, 0, 1)
	hud.xpMeter.setValue(share, 0.3)
	if hud.xpMeter.label then
		hud.xpMeter.label.Text = `{SuperheroTheme.withCommas(view.xp)} / {SuperheroTheme.withCommas(xpToNext)} XP`
	end

	-- Apply equipped Bond Title & Bond Border (static Lv 7 or moving shimmer Lv 10) to the Player Level HUD
	local titleText = ""
	if view.equippedTitleHero ~= "" then
		local tHero = view.heroes[view.equippedTitleHero]
		if tHero then
			titleText = BondConfig.unlockedTitle(view.equippedTitleHero, tHero.bondLevel) or ""
		end
	end
	hud.titleTag.Text = titleText
	hud.titleTag.Visible = titleText ~= ""

	local borderHeroId = view.equippedBorderHero
	local borderHero = if borderHeroId ~= "" then view.heroes[borderHeroId] else nil
	local borderDef = if borderHeroId ~= "" then HeroDefinitions[borderHeroId] else nil
	if borderHero and borderDef and borderHero.bondLevel >= BondConfig.BORDER_LEVEL then
		local isMoving = borderHero.bondLevel >= BondConfig.MOVING_BORDER_LEVEL
		hud.movingBorder = isMoving
		local c = borderDef.color
		if borderDef.rarity == "Secret" or borderDef.rarity == "Divine" then
			SuperheroTheme.styleRarityRim(hud.levelPanel.rimGradient, borderDef.rarity)
		else
			SuperheroTheme.stopRarityShimmer(hud.levelPanel.rimGradient)
			hud.levelPanel.rimGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, c:Lerp(COLORS.White, 0.45)),
				ColorSequenceKeypoint.new(0.5, c),
				ColorSequenceKeypoint.new(1, c:Lerp(COLORS.GoldLight, 0.35)),
			})
			if not isMoving then
				hud.levelPanel.rimGradient.Rotation = 90
			end
		end
	else
		hud.movingBorder = false
		SuperheroTheme.stopRarityShimmer(hud.levelPanel.rimGradient)
		hud.levelPanel.rimGradient.Rotation = 90
		hud.levelPanel.rimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.GoldLight),
			ColorSequenceKeypoint.new(0.5, COLORS.Gold),
			ColorSequenceKeypoint.new(1, COLORS.GoldDeep),
		})
	end

	if rewards == nil then
		return
	end
	if rewards.gems > 0 then
		SoundPlayer.play("prog_gems_clink")
		if rewards.milestoneGems and rewards.milestoneGems > 0 then
			SoundPlayer.play("battle_drop_special")
		end
		popUp(
			hud,
			`+{SuperheroTheme.withCommas(rewards.gems)}`,
			COLORS.CyanLight,
			UDim2.new(0, hud.gemsPopupX, hud.gemsPopupY, 0),
			UDim2.fromOffset(math.round(hud.viewH * 0.22), math.round(hud.viewH * 0.042)),
			POPUP_TIME
		)
	end
	if rewards.levelsGained > 0 then
		SoundPlayer.play("prog_level_up")
		popUp(
			hud,
			"LEVEL UP!",
			COLORS.GoldLight,
			UDim2.new(0, hud.levelPopupX, 0.098, 0),
			UDim2.fromOffset(math.round(hud.viewH * 0.34), math.round(hud.viewH * 0.052)),
			LEVEL_UP_TIME
		)
	end
	if rewards.bondLevelsGained and rewards.bondLevelsGained > 0 then
		SoundPlayer.play("prog_bond_level_up")
		popUp(
			hud,
			"BOND LEVEL UP!",
			Color3.fromRGB(255, 134, 192),
			UDim2.new(0, hud.levelPopupX, 0.145, 0),
			UDim2.fromOffset(math.round(hud.viewH * 0.36), math.round(hud.viewH * 0.048)),
			LEVEL_UP_TIME
		)
	end
end

return PlayerHud
