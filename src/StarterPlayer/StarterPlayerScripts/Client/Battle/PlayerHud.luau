--!strict
-- The player's own Comic-Tech HUD readouts from their save:
-- - Top-left (clear of Roblox topbar icons): Player Level crest + beveled XP bar with live XP/next text.
-- - Under it: the playtime bar (PlaytimeBar), while Infinite runs.
-- - Top-right: the currency panel: rainbow Infinity Gems (bought with Robux) with the shop's +, then gems,
--   with the SETTINGS gear beside it.
-- Floating comic pop-ups fire when a cleared wave pays out gems or grants a level up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local PlaytimeBar = require(script.Parent.PlaytimeBar)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local ShopGlow = require(script.Parent.Parent.UI.ShopGlow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type WaveRewards = PlayerDataTypes.WaveRewards

local COLORS = SuperheroTheme.COLORS

-- Seconds the "+gems" / "LEVEL UP!" pop-ups rise and fade.
local POPUP_TIME = 1.15
local POPUP_RISE = 0.055
local LEVEL_UP_TIME = 1.65
-- How far the faint light behind the Infinity Gem reaches (ShopGlow).
local INFINITY_GLOW_SPREAD = 0.13

export type PlayerHud = {
	layer: Frame,
	levelPanel: SuperheroTheme.Panel,
	levelLabel: TextLabel,
	xpMeter: SuperheroTheme.Meter,
	gemsPanel: SuperheroTheme.Panel,
	gemsLabel: TextLabel,
	-- Infinity Gems (docs/MONETIZATION.md): the rainbow count, the button over it and the shop's +
	-- (both open the shop: BattleView connects them), and the last count shown (nil before the first).
	infinityLabel: TextLabel,
	infinityButton: TextButton,
	plusButton: SuperheroTheme.ArcadeButton,
	-- The gear beside the gems: SETTINGS (MoreMenu's page; BattleView connects it).
	settingsButton: SuperheroTheme.ArcadeButton,
	playtimeBar: PlaytimeBar.PlaytimeBar,
	lastInfinity: number?,
	levelPopupX: number,
	gemsPopupX: number,
	infinityPopupX: number,
	-- Where the gems' pop-ups start, as a share of the screen's height: under PLAYERS, so they don't
	-- cover it.
	gemsPopupY: number,
	viewH: number,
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
	infinityGlow: { Frame },
	plusButton: SuperheroTheme.ArcadeButton,
}

-- Top-right: the currency panel, left of the SETTINGS gear: Infinity Gems (rainbow, bought with
-- Robux, docs/MONETIZATION.md) on the left with a green + that opens the shop, gems on the right.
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

	-- Infinity Gems: the whole left part is a button that opens the shop. It runs on behind the +, which
	-- is only 15 pixels wide on a phone, so a tap just beside the + counts too.
	local infinityButton = Instance.new("TextButton")
	infinityButton.Name = "Infinity"
	infinityButton.Text = ""
	infinityButton.AutoButtonColor = false
	infinityButton.BackgroundTransparency = 1
	infinityButton.Position = UDim2.fromScale(0.02, 0)
	infinityButton.Size = UDim2.fromScale(0.485, 1)
	infinityButton.ZIndex = 5
	infinityButton.Parent = panel.body
	local infinityBody = Instance.new("Frame")
	infinityBody.Name = "Body"
	infinityBody.BackgroundTransparency = 1
	infinityBody.Size = UDim2.fromScale(0.34 / 0.485, 1)
	infinityBody.ZIndex = 5
	infinityBody.Parent = infinityButton

	-- The SHOP tile's faint light, behind the gem (owner, 2026-12-25).
	local glowBox = Instance.new("Frame")
	glowBox.Name = "InfinityGlow"
	glowBox.BackgroundTransparency = 1
	glowBox.AnchorPoint = Vector2.new(0.5, 0.5)
	glowBox.Position = UDim2.fromScale(0.16, 0.5)
	glowBox.Size = UDim2.fromScale(0.5, 0.5)
	glowBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glowBox.ZIndex = 5
	glowBox.Parent = infinityBody
	local infinityGlow = ShopGlow.add(glowBox, INFINITY_GLOW_SPREAD, true)

	local infinityIcon = SuperheroTheme.icon(
		"InfinityIcon",
		UiIcons.InfinityGem,
		UDim2.fromScale(0.16, 0.5),
		UDim2.fromScale(0.4, 0.76),
		infinityBody,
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
		infinityBody,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 6 }
	)
	local infinityGradient = Instance.new("UIGradient")
	infinityGradient.Color = rainbowSequence()
	infinityGradient.Parent = infinityLabel

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BackgroundColor3 = COLORS.Steel
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromScale(0.505, 0.18)
	divider.Size = UDim2.new(0, 2, 0.64, 0)
	divider.ZIndex = 5
	divider.Parent = panel.body

	-- Gems: the icon sits straight on the panel, with no backing behind it. The count ends left of the panel's
	-- corner rivets, which would cover its last digit on a phone.
	local gemIcon = SuperheroTheme.icon(
		"GemIcon",
		UiIcons.Gem,
		UDim2.fromScale(0.58, 0.5),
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
		UDim2.fromScale(0.648, 0.14),
		UDim2.fromScale(0.295, 0.72),
		panel.body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 2, zIndex = 5 }
	)

	-- The shop's +, beside the Infinity Gems it sells (owner, 2026-12-25).
	local plusButton = SuperheroTheme.arcadeButton({
		name = "ShopPlus",
		text = "+",
		position = UDim2.fromScale(0.485, 0.5),
		size = UDim2.fromScale(0.12, 0.8),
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
			infinityGlow = infinityGlow,
			plusButton = plusButton,
		}
end

-- `modeBar` is the battle HUD's LEAVE row: the playtime bar has its place while it's hidden. The bar's window
-- opens in `menuLayer`, and sells its pass through `shop`.
function PlayerHud.create(layer: Frame, modeBar: GuiObject, menuLayer: Frame, shop: PlaytimeBar.PassShop): PlayerHud
	local initial = BattleLayout.adaptiveHudLayout(PixelCanvas.hudMetrics(layer))
	local levelPanel, levelLabel, xpMeter = buildLevelPanel(layer, initial)
	local gemsPanel, gemsLabel, currency = buildGemsPanel(layer, initial)
	local settingsButton = SuperheroTheme.iconButton({
		name = "SettingsButton",
		icon = UiIcons.MoreMenu.Settings,
		parent = layer,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 4,
	})
	settingsButton.root.Visible = false
	local gemIcon = gemsPanel.root:FindFirstChild("GemIcon", true) :: GuiObject
	local playtimeBar = PlaytimeBar.create(layer, modeBar, menuLayer, gemIcon, shop)
	playtimeBar.place(initial)

	local hud: PlayerHud = {
		layer = layer,
		levelPanel = levelPanel,
		levelLabel = levelLabel,
		xpMeter = xpMeter,
		gemsPanel = gemsPanel,
		gemsLabel = gemsLabel,
		infinityLabel = currency.infinityLabel,
		infinityButton = currency.infinityButton,
		plusButton = currency.plusButton,
		settingsButton = settingsButton,
		playtimeBar = playtimeBar,
		lastInfinity = nil,
		levelPopupX = initial.levelPopupX,
		gemsPopupX = initial.gemsPopupX,
		infinityPopupX = initial.infinityPopupX,
		gemsPopupY = gemsPopupY(initial),
		viewH = initial.viewH,
	}

	local rainbowDrift = 0
	RunService.RenderStepped:Connect(function(dt: number)
		-- The Infinity Gem count's rainbow drifts across it.
		if gemsPanel.root.Visible then
			rainbowDrift = (rainbowDrift + dt * 0.25) % 1
			currency.infinityGradient.Offset = Vector2.new(rainbowDrift * 2 - 1, 0)
			ShopGlow.step(currency.infinityGlow, os.clock())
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
			playtimeBar.place(layout)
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
	hud.playtimeBar.setData(view)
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
