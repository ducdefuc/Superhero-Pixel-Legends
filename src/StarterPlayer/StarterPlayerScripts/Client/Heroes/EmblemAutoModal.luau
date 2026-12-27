--!strict
-- The AUTO ROLL sub-screen popped up from the EMBLEMS screen when tapping AUTO.
-- Two sub-menus matching the Superhero Pixel Legends comic-arcade theme:
-- - ROLL UNTIL: pick a target rarity (Epic+, Legendary+, Mythic+, Secret) and start auto-rolling.
-- - INSTANT CREST ROLL: many rolls at once (a preset, or any number typed in the count box), the rarest
--   one kept (the Instant Emblem Roll pass;
--   without it the tab points at the pass in the shop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type ArcadeButton = SuperheroTheme.ArcadeButton

local COLORS = SuperheroTheme.COLORS

-- Above EMBLEMS modal, HeroDetailView (20), OriginRing (30), and TeamSwap (40).
local MODAL_Z = 45

type TabKey = "RollUntil" | "Instant"

type TargetDef = {
	rarity: string,
	label: string,
	textColor: Color3,
	activeTop: Color3,
	activeBottom: Color3,
}

local TARGETS: { TargetDef } = {
	{
		rarity = "Epic",
		label = "EPIC OR BETTER",
		textColor = Color3.fromRGB(206, 128, 255),
		activeTop = COLORS.PurpleLight,
		activeBottom = COLORS.PurpleDeep,
	},
	{
		rarity = "Legendary",
		label = "LEGENDARY OR BETTER",
		textColor = COLORS.GoldLight,
		activeTop = COLORS.GoldLight,
		activeBottom = COLORS.AmberDeep,
	},
	{
		rarity = "Mythic",
		label = "MYTHIC OR BETTER",
		textColor = Color3.fromRGB(255, 118, 152),
		activeTop = Color3.fromRGB(255, 84, 122),
		activeBottom = Color3.fromRGB(168, 28, 66),
	},
	{
		rarity = "Secret",
		label = "SECRET",
		textColor = Color3.fromRGB(224, 130, 255),
		activeTop = Color3.fromRGB(196, 56, 255),
		activeBottom = Color3.fromRGB(16, 4, 28),
	},
}

type PresetDef = {
	label: string,
	count: number?,
}

local PRESETS: { PresetDef } = {
	{ label = "10", count = 10 },
	{ label = "100", count = 100 },
	{ label = "500", count = 500 },
	{ label = "MAX", count = nil },
}

local START_PALETTE = SuperheroTheme.BUTTONS.Gold
-- The chosen tab: ROLL UNTIL blue, INSTANT CREST ROLL purple. The other one has no color (owner, 2026-12-25).
local TAB_BLUE_PALETTE = SuperheroTheme.BUTTONS.Cobalt
local TAB_PURPLE_PALETTE = SuperheroTheme.BUTTONS.Purple
local TAB_IDLE_PALETTE = SuperheroTheme.BUTTONS.Slate
local PRESET_IDLE_PALETTE = SuperheroTheme.BUTTONS.Cobalt
local PRESET_ACTIVE_PALETTE = SuperheroTheme.BUTTONS.Gold
local DISABLED_PALETTE = SuperheroTheme.BUTTONS.Disabled

type TargetButton = {
	def: TargetDef,
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	plateGradient: UIGradient,
	label: TextLabel,
}

type PresetButton = {
	def: PresetDef,
	button: ArcadeButton,
}

export type Callbacks = {
	onStartRollUntil: (heroId: string, targetRarity: string) -> (),
	-- INSTANT CREST ROLL: `count` rolls at once (instantAnswered passes the answer back).
	onInstantRoll: (heroId: string, count: number) -> (),
	-- INSTANT without its pass: the shop opens at the pass.
	onOffer: (passId: string) -> (),
}

export type EmblemAutoModal = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	rollUntilTab: ArcadeButton,
	instantTab: ArcadeButton,
	rollUntilPage: Frame,
	instantPage: Frame,
	rollPrompt: TextLabel,
	targetButtons: { TargetButton },
	tokensHaveLabel: TextLabel,
	startButton: ArcadeButton,
	instantPrompt: TextLabel,
	countInput: TextBox,
	presetButtons: { PresetButton },
	instantCostLabel: TextLabel,
	comingSoonNotice: TextLabel,
	comingSoonButton: ArcadeButton,
	-- State
	activeTab: TabKey,
	selectedTarget: string,
	selectedPresetIdx: number,
	-- The number of instant rolls typed in, instead of a preset.
	typedCount: number?,
	heroId: string?,
	view: PlayerView?,
	-- An INSTANT CREST ROLL was asked for and the server hasn't answered yet.
	instantBusy: boolean,
}

local EmblemAutoModal = {}

local function heroDisplayName(heroId: string?): string
	local def = if heroId then HeroDefinitions[heroId] else nil
	return if def then string.upper(def.name) else "HERO"
end

local function styleTargetButton(item: TargetButton, selected: boolean)
	local def = item.def
	if selected then
		if def.rarity == "Secret" then
			SuperheroTheme.styleRarityRim(item.rimGradient, "Secret")
			SuperheroTheme.styleRarityPlate(item.plateGradient, "Secret")
			item.rimStroke.Color = Color3.fromRGB(224, 118, 255)
			item.rimStroke.Thickness = 2.6
		else
			SuperheroTheme.stopRarityShimmer(item.rimGradient)
			SuperheroTheme.stopRarityShimmer(item.plateGradient)
			item.rimGradient.Rotation = 90
			item.rimGradient.Color = ColorSequence.new(COLORS.White, def.activeTop)
			item.plateGradient.Rotation = 90
			item.plateGradient.Color = ColorSequence.new(def.activeTop, def.activeBottom)
			item.rimStroke.Color = COLORS.White
			item.rimStroke.Thickness = 2.4
		end
		item.label.TextColor3 = COLORS.White
	else
		SuperheroTheme.stopRarityShimmer(item.plateGradient)
		item.plateGradient.Rotation = 90
		item.plateGradient.Color = ColorSequence.new(COLORS.PlateBottom, COLORS.Inset)
		if def.rarity == "Secret" then
			SuperheroTheme.styleRarityRim(item.rimGradient, "Secret")
		else
			SuperheroTheme.stopRarityShimmer(item.rimGradient)
			item.rimGradient.Rotation = 90
			local c = COLORS.Rarity[def.rarity] or COLORS.Steel
			item.rimGradient.Color = ColorSequence.new(c:Lerp(COLORS.Steel, 0.35), c:Lerp(COLORS.Ink, 0.45))
		end
		item.rimStroke.Color = COLORS.Ink
		item.rimStroke.Thickness = 1.8
		item.label.TextColor3 = def.textColor
	end
end

-- How many rolls INSTANT CREST ROLL does: the number typed or the preset picked, at most the tokens (MAX:
-- all of them) and what the server does at once.
local function instantCount(popup: EmblemAutoModal): number
	local tokens = if popup.view then popup.view.emblemTokens else 0
	local preset = PRESETS[popup.selectedPresetIdx] or PRESETS[2]
	local wanted = popup.typedCount or preset.count or tokens
	return math.max(math.min(wanted, tokens, EmblemConfig.MAX_INSTANT), 1)
end

local function refresh(popup: EmblemAutoModal)
	local view = popup.view
	local tokens = if view then view.emblemTokens else 0
	local heroName = heroDisplayName(popup.heroId)

	-- Tabs
	local isRollUntil = popup.activeTab == "RollUntil"
	popup.rollUntilPage.Visible = isRollUntil
	popup.instantPage.Visible = not isRollUntil
	popup.rollUntilTab.setPalette(if isRollUntil then TAB_BLUE_PALETTE else TAB_IDLE_PALETTE)
	popup.instantTab.setPalette(if not isRollUntil then TAB_PURPLE_PALETTE else TAB_IDLE_PALETTE)

	-- Roll Until sub-menu
	popup.rollPrompt.Text = `ROLL {heroName}'S EMBLEM UNTIL YOU GET:`
	for _, item in popup.targetButtons do
		styleTargetButton(item, item.def.rarity == popup.selectedTarget)
	end
	popup.tokensHaveLabel.Text = `YOU HAVE {SuperheroTheme.withCommas(tokens)} EMBLEM TOKENS`
	local canStart = popup.heroId ~= nil and tokens > 0
	popup.startButton.setPalette(if canStart then START_PALETTE else DISABLED_PALETTE)
	popup.startButton.setText(if canStart then "START" else "NO TOKENS")

	-- Instant Crest Roll sub-menu (the Instant Emblem Roll pass)
	popup.instantPrompt.Text = `ROLL {heroName}'S EMBLEM THIS MANY TIMES:`
	local desired = instantCount(popup)
	if not popup.countInput:IsFocused() then
		popup.countInput.Text = SuperheroTheme.withCommas(desired)
	end
	for idx, item in popup.presetButtons do
		local picked = popup.typedCount == nil and idx == popup.selectedPresetIdx
		item.button.setPalette(if picked then PRESET_ACTIVE_PALETTE else PRESET_IDLE_PALETTE)
	end
	popup.instantCostLabel.Text =
		`COSTS {SuperheroTheme.withCommas(desired)} TOKEN{if desired == 1 then "" else "S"}  •  YOU HAVE {SuperheroTheme.withCommas(
			tokens
		)}`
	local owned = Passes.has(view, "InstantEmblem")
	popup.instantTab.setIcon(if owned then "" else UiIcons.Lock)
	popup.comingSoonButton.setIcon(if owned then "" else UiIcons.Lock)
	if not owned then
		popup.comingSoonButton.setText("GET THE PASS")
		popup.comingSoonButton.setPalette(TAB_PURPLE_PALETTE)
	elseif popup.instantBusy then
		popup.comingSoonButton.setText("ROLLING...")
		popup.comingSoonButton.setPalette(DISABLED_PALETTE)
	elseif tokens < 1 then
		popup.comingSoonButton.setText("NO TOKENS")
		popup.comingSoonButton.setPalette(DISABLED_PALETTE)
	else
		popup.comingSoonButton.setText(`ROLL {SuperheroTheme.withCommas(desired)}`)
		popup.comingSoonButton.setPalette(START_PALETTE)
	end
end

-- The notice under INSTANT CREST ROLL's hint: what the pass does, or the last instant roll's result.
local function instantNotice(popup: EmblemAutoModal)
	if Passes.has(popup.view, "InstantEmblem") then
		popup.comingSoonNotice.Text = "PICK OR TYPE HOW MANY, THEN ROLL THEM ALL IN ONE TAP"
		popup.comingSoonNotice.TextColor3 = COLORS.OffWhite
	else
		popup.comingSoonNotice.Text = "NEEDS THE INSTANT EMBLEM ROLL GAMEPASS"
		popup.comingSoonNotice.TextColor3 = COLORS.Amber
	end
end

function EmblemAutoModal.create(parent: Frame, callbacks: Callbacks): EmblemAutoModal
	local modal = SuperheroTheme.modal({
		name = "EmblemAutoModal",
		title = "AUTO ROLL",
		parent = parent,
		size = UDim2.fromScale(0.66, 0.76),
	})
	modal.shade.ZIndex = MODAL_Z
	local content = modal.content

	-- Top 2 sub-menu tabs: ROLL UNTIL | INSTANT CREST ROLL
	local rollUntilTab = SuperheroTheme.arcadeButton({
		name = "RollUntilTab",
		text = "ROLL UNTIL",
		position = UDim2.fromScale(0, 0.008),
		size = UDim2.fromScale(0.488, 0.12),
		parent = content,
		palette = TAB_BLUE_PALETTE,
		zIndex = 7,
	})
	local instantTab = SuperheroTheme.arcadeButton({
		name = "InstantRollTab",
		text = "INSTANT CREST ROLL",
		position = UDim2.fromScale(0.512, 0.008),
		size = UDim2.fromScale(0.488, 0.12),
		parent = content,
		palette = TAB_IDLE_PALETTE,
		icon = UiIcons.Lock,
		zIndex = 7,
	})

	-- === SUB-MENU 1: ROLL UNTIL ===
	local rollUntilPage = Instance.new("Frame")
	rollUntilPage.Name = "RollUntilPage"
	rollUntilPage.BackgroundTransparency = 1
	rollUntilPage.Position = UDim2.fromScale(0, 0.145)
	rollUntilPage.Size = UDim2.fromScale(1, 0.855)
	rollUntilPage.ZIndex = 6
	rollUntilPage.Parent = content

	local rollPrompt = SuperheroTheme.text(
		"Prompt",
		"ROLL HERO'S EMBLEM UNTIL YOU GET:",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.015),
		UDim2.fromScale(0.96, 0.085),
		rollUntilPage,
		{ strokeThickness = 1.6, zIndex = 7 }
	)

	local popup: EmblemAutoModal
	local targetButtons: { TargetButton } = {}
	for idx, def in TARGETS do
		local col = (idx - 1) % 2
		local row = (idx - 1) // 2
		local x = if col == 0 then 0 else 0.515
		local y = 0.13 + row * 0.235

		local button = Instance.new("TextButton")
		button.Name = `Target_{def.rarity}`
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = COLORS.White
		button.BorderSizePixel = 0
		button.Position = UDim2.fromScale(x, y)
		button.Size = UDim2.fromScale(0.485, 0.205)
		button.ZIndex = 7
		button.Parent = rollUntilPage
		SuperheroTheme.corner(button, 4)
		local rimGradient = SuperheroTheme.gradient(button, COLORS.SteelLight, COLORS.SteelDeep, 90)
		local rimStroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)

		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = COLORS.White
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromOffset(3, 3)
		plate.Size = UDim2.new(1, -6, 1, -6)
		plate.ZIndex = 8
		plate.Parent = button
		SuperheroTheme.corner(plate, 3)
		local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateBottom, COLORS.Inset, 90)

		local label = SuperheroTheme.text(
			"Label",
			def.label,
			def.textColor,
			UDim2.fromScale(0.06, 0.18),
			UDim2.fromScale(0.88, 0.64),
			plate,
			{ strokeThickness = 1.8, zIndex = 9 }
		)

		table.insert(targetButtons, {
			def = def,
			button = button,
			rimGradient = rimGradient,
			rimStroke = rimStroke,
			plateGradient = plateGradient,
			label = label,
		})

		button.Activated:Connect(function()
			if popup.selectedTarget ~= def.rarity then
				SoundPlayer.play("ui_filter")
			end
			popup.selectedTarget = def.rarity
			refresh(popup)
		end)
	end

	SuperheroTheme.text(
		"TokenCost",
		"1 TOKEN A ROLL",
		COLORS.CrimsonLight,
		UDim2.fromScale(0.05, 0.62),
		UDim2.fromScale(0.90, 0.065),
		rollUntilPage,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	local tokensHaveLabel = SuperheroTheme.text(
		"TokensHave",
		"YOU HAVE 0 EMBLEM TOKENS",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.695),
		UDim2.fromScale(0.90, 0.070),
		rollUntilPage,
		{ strokeThickness = 1.5, zIndex = 7 }
	)

	local startButton = SuperheroTheme.arcadeButton({
		name = "StartAutoRoll",
		text = "START",
		position = UDim2.fromScale(0.22, 0.795),
		size = UDim2.fromScale(0.56, 0.185),
		parent = rollUntilPage,
		palette = START_PALETTE,
		zIndex = 7,
	})

	-- === SUB-MENU 2: INSTANT CREST ROLL (COMING SOON) ===
	local instantPage = Instance.new("Frame")
	instantPage.Name = "InstantRollPage"
	instantPage.BackgroundTransparency = 1
	instantPage.Position = UDim2.fromScale(0, 0.145)
	instantPage.Size = UDim2.fromScale(1, 0.855)
	instantPage.Visible = false
	instantPage.ZIndex = 6
	instantPage.Parent = content

	local instantPrompt = SuperheroTheme.text(
		"Prompt",
		"ROLL HERO'S EMBLEM THIS MANY TIMES:",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.015),
		UDim2.fromScale(0.96, 0.085),
		instantPage,
		{ strokeThickness = 1.6, zIndex = 7 }
	)

	local countBox = Instance.new("Frame")
	countBox.Name = "CountBox"
	countBox.BackgroundColor3 = COLORS.Inset
	countBox.BorderSizePixel = 0
	countBox.Position = UDim2.fromScale(0, 0.145)
	countBox.Size = UDim2.fromScale(0.41, 0.21)
	countBox.ZIndex = 7
	countBox.Parent = instantPage
	SuperheroTheme.corner(countBox, 4)
	local countRim = SuperheroTheme.stroke(countBox, COLORS.Steel, 1.8)

	-- All of the box takes the tap; the padding leaves room for the line under the number.
	local countInput = Instance.new("TextBox")
	countInput.Name = "Count"
	countInput.BackgroundTransparency = 1
	countInput.Font = Enum.Font.Arcade
	countInput.Text = "100"
	countInput.PlaceholderText = "HOW MANY?"
	countInput.PlaceholderColor3 = COLORS.Muted
	countInput.TextColor3 = COLORS.GoldLight
	countInput.TextScaled = true
	countInput.ClearTextOnFocus = true
	countInput.Size = UDim2.fromScale(1, 1)
	countInput.ZIndex = 8
	countInput.Parent = countBox
	local countPadding = Instance.new("UIPadding")
	countPadding.PaddingLeft = UDim.new(0.08, 0)
	countPadding.PaddingRight = UDim.new(0.08, 0)
	countPadding.PaddingTop = UDim.new(0.1, 0)
	countPadding.PaddingBottom = UDim.new(0.34, 0)
	countPadding.Parent = countInput
	local countOutline = Instance.new("UIStroke")
	countOutline.Color = COLORS.Ink
	countOutline.Thickness = 2
	countOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	countOutline.LineJoinMode = Enum.LineJoinMode.Round
	countOutline.Parent = countInput
	SuperheroTheme.text(
		"Hint",
		"TAP TO TYPE",
		COLORS.SteelLight,
		UDim2.fromScale(0.08, 0.7),
		UDim2.fromScale(0.84, 0.2),
		countBox,
		{ strokeThickness = 1.2, zIndex = 8 }
	)

	-- The typed number from before the box was tapped, which comes back if it's left empty.
	local typedBefore: number? = nil
	local presetButtons: { PresetButton } = {}
	for idx, def in PRESETS do
		local btn = SuperheroTheme.arcadeButton({
			name = `Preset_{def.label}`,
			text = def.label,
			position = UDim2.fromScale(0.435 + (idx - 1) * 0.145, 0.145),
			size = UDim2.fromScale(0.13, 0.21),
			parent = instantPage,
			palette = if idx == 2 then PRESET_ACTIVE_PALETTE else PRESET_IDLE_PALETTE,
			zIndex = 7,
		})
		table.insert(presetButtons, { def = def, button = btn })
		btn.root.Activated:Connect(function()
			if popup.selectedPresetIdx ~= idx or popup.typedCount then
				SoundPlayer.play("ui_filter")
			end
			popup.selectedPresetIdx = idx
			popup.typedCount = nil
			typedBefore = nil
			refresh(popup)
		end)
	end

	local instantCostLabel = SuperheroTheme.text(
		"Cost",
		"COSTS 100 TOKENS  •  YOU HAVE 0",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.425),
		UDim2.fromScale(0.92, 0.072),
		instantPage,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	SuperheroTheme.text(
		"InstantHint",
		"EVERY ROLL HAPPENS AT ONCE  •  THE BEST EMBLEM IS KEPT",
		COLORS.CyanLight,
		UDim2.fromScale(0.04, 0.515),
		UDim2.fromScale(0.92, 0.072),
		instantPage,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local comingSoonNotice = SuperheroTheme.text(
		"ComingSoonNotice",
		"NEEDS THE INSTANT EMBLEM ROLL GAMEPASS",
		COLORS.Amber,
		UDim2.fromScale(0.04, 0.665),
		UDim2.fromScale(0.92, 0.082),
		instantPage,
		{ strokeThickness = 1.5, zIndex = 7 }
	)

	local comingSoonButton = SuperheroTheme.arcadeButton({
		name = "InstantRoll",
		text = "GET THE PASS",
		position = UDim2.fromScale(0.18, 0.785),
		size = UDim2.fromScale(0.64, 0.195),
		parent = instantPage,
		palette = TAB_PURPLE_PALETTE,
		icon = UiIcons.Lock,
		zIndex = 7,
	})

	popup = {
		modal = modal,
		callbacks = callbacks,
		rollUntilTab = rollUntilTab,
		instantTab = instantTab,
		rollUntilPage = rollUntilPage,
		instantPage = instantPage,
		rollPrompt = rollPrompt,
		targetButtons = targetButtons,
		tokensHaveLabel = tokensHaveLabel,
		startButton = startButton,
		instantPrompt = instantPrompt,
		countInput = countInput,
		presetButtons = presetButtons,
		instantCostLabel = instantCostLabel,
		comingSoonNotice = comingSoonNotice,
		comingSoonButton = comingSoonButton,
		activeTab = "RollUntil",
		selectedTarget = "Mythic",
		selectedPresetIdx = 2,
		typedCount = nil,
		heroId = nil,
		view = nil,
		instantBusy = false,
	}

	rollUntilTab.root.Activated:Connect(function()
		if popup.activeTab ~= "RollUntil" then
			SoundPlayer.play("ui_tab")
		end
		popup.activeTab = "RollUntil"
		refresh(popup)
	end)
	instantTab.root.Activated:Connect(function()
		if popup.activeTab ~= "Instant" then
			SoundPlayer.play("ui_tab")
		end
		popup.activeTab = "Instant"
		instantNotice(popup)
		refresh(popup)
	end)
	startButton.root.Activated:Connect(function()
		local heroId = popup.heroId
		local view = popup.view
		if heroId and view and view.emblemTokens > 0 then
			local target = popup.selectedTarget
			popup.modal.shade.Visible = false
			callbacks.onStartRollUntil(heroId, target)
		else
			SoundPlayer.play("ui_error")
		end
	end)
	countInput.Focused:Connect(function()
		SoundPlayer.play("ui_click")
		countRim.Color = COLORS.Gold
	end)
	countInput:GetPropertyChangedSignal("Text"):Connect(function()
		if not countInput:IsFocused() then
			return
		end
		-- Digits only, as many as the most rolls has.
		local digits = string.sub(string.gsub(countInput.Text, "%D", ""), 1, #tostring(EmblemConfig.MAX_INSTANT))
		if digits ~= countInput.Text then
			-- Comes back here with the digits.
			countInput.Text = digits
			return
		end
		popup.typedCount = if digits == "" then typedBefore else tonumber(digits)
		refresh(popup)
	end)
	countInput.FocusLost:Connect(function()
		countRim.Color = COLORS.Steel
		typedBefore = popup.typedCount
		-- Shows the number it will really roll.
		refresh(popup)
	end)
	comingSoonButton.root.Activated:Connect(function()
		local heroId = popup.heroId
		local view = popup.view
		if not Passes.has(view, "InstantEmblem") then
			SoundPlayer.play("ui_click")
			callbacks.onOffer("InstantEmblem")
			return
		end
		if popup.instantBusy or heroId == nil or view == nil or view.emblemTokens < 1 then
			SoundPlayer.play("ui_error")
			return
		end
		popup.instantBusy = true
		SoundPlayer.play("ui_click")
		callbacks.onInstantRoll(heroId, instantCount(popup))
		refresh(popup)
	end)

	local function closePopup()
		EmblemAutoModal.close(popup)
	end
	modal.closeButton.root.Activated:Connect(closePopup)
	modal.shade.Activated:Connect(closePopup)

	return popup
end

function EmblemAutoModal.open(popup: EmblemAutoModal, heroId: string, view: PlayerView)
	popup.heroId = heroId
	popup.view = view
	popup.activeTab = "RollUntil"
	instantNotice(popup)
	refresh(popup)
	popup.modal.shade.Visible = true
	popup.modal.panelScale.Scale = 0.92
	TweenService:Create(popup.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function EmblemAutoModal.close(popup: EmblemAutoModal)
	if popup.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	popup.modal.shade.Visible = false
end

function EmblemAutoModal.isOpen(popup: EmblemAutoModal): boolean
	return popup.modal.shade.Visible
end

-- The server's answer to an INSTANT CREST ROLL: "InstantRolled" with the best emblem, whether the hero
-- now wears it and how many rolls it did, or "Refused" with why.
function EmblemAutoModal.instantAnswered(popup: EmblemAutoModal, kind: string, emblemId: any, kept: any, rolls: any)
	if not popup.instantBusy then
		return
	end
	popup.instantBusy = false
	local emblem = if typeof(emblemId) == "string" then EmblemDefinitions[emblemId] else nil
	if kind == "InstantRolled" and emblem then
		local count = SuperheroTheme.withCommas(if typeof(rolls) == "number" then rolls else 0)
		local rarity = string.upper(emblem.rarity)
		if kept == true then
			SoundPlayer.play("prog_auto_best")
			popup.comingSoonNotice.Text = `{count} ROLLS  •  BEST: {emblem.name} ({rarity})  •  EQUIPPED!`
			popup.comingSoonNotice.TextColor3 = COLORS.EmeraldLight
		else
			SoundPlayer.play("ui_click")
			popup.comingSoonNotice.Text =
				`{count} ROLLS  •  BEST: {emblem.name} ({rarity})  •  YOURS IS BETTER, KEPT`
			popup.comingSoonNotice.TextColor3 = COLORS.GoldLight
		end
	else
		SoundPlayer.play("ui_error")
		popup.comingSoonNotice.Text = if typeof(emblemId) == "string" and emblem == nil
			then emblemId
			else "CAN'T ROLL RIGHT NOW"
		popup.comingSoonNotice.TextColor3 = COLORS.CrimsonLight
	end
	refresh(popup)
end

-- Whether an INSTANT CREST ROLL is waiting for the server.
function EmblemAutoModal.instantBusy(popup: EmblemAutoModal): boolean
	return popup.instantBusy
end

function EmblemAutoModal.setData(popup: EmblemAutoModal, view: PlayerView)
	popup.view = view
	if popup.modal.shade.Visible then
		refresh(popup)
	end
end

return EmblemAutoModal
