--!strict
-- The AUTO ROLL sub-screen popped up from the EMBLEMS screen when tapping AUTO.
-- Two sub-menus matching the Superhero Pixel Legends comic-arcade theme:
-- - ROLL UNTIL: pick a target rarity (Epic+, Legendary+, Mythic+, Secret), or one emblem on the picker
--   behind PICK ONE EMBLEM (owner, 2026-12-28), and start auto-rolling.
-- - INSTANT CREST ROLL: many rolls at once (a preset, or any number typed in the count box), the rarest
--   one kept, or stopping on one emblem picked with STOP ON ONE EMBLEM (the Instant Emblem Roll pass;
--   without it the tab points at the pass in the shop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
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

-- The PICK ONE EMBLEM button before one is picked (INSTANT's says STOP ON ONE EMBLEM), and what an emblem no
-- rarity button shows (a Rare) looks like once it is.
local PICK_DEF: TargetDef = {
	rarity = "",
	label = "PICK ONE EMBLEM",
	textColor = COLORS.OffWhite,
	activeTop = COLORS.SteelLight,
	activeBottom = COLORS.SteelDeep,
}
local RARE_DEF: TargetDef = {
	rarity = "Rare",
	label = "RARE",
	textColor = COLORS.Rarity.Rare,
	activeTop = COLORS.Rarity.Rare,
	activeBottom = COLORS.CobaltDeep,
}

local BY_RARITY = EmblemStats.byRarity()
-- The picker's emblems, rarest first.
local PICKS: { string } = {}
for index = #EmblemConfig.RARITIES, 1, -1 do
	for _, emblemId in BY_RARITY[EmblemConfig.RARITIES[index]] do
		table.insert(PICKS, emblemId)
	end
end
local PICK_COLUMNS = 7
local PICK_GAP = 0.012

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

-- PICK ONE EMBLEM: shows the emblem picked with its chance, and opens the picker. `emptyText` is what it
-- says before one is.
type EmblemButton = {
	target: TargetButton,
	art: ImageLabel,
	chance: TextLabel,
	emptyText: string,
}

type PickTile = {
	emblemId: string,
	button: TextButton,
	stroke: UIStroke,
	name: TextLabel,
}

type PresetButton = {
	def: PresetDef,
	button: ArcadeButton,
}

export type Callbacks = {
	-- `target`: a rarity (it or better) or an emblem id (only that one).
	onStartRollUntil: (heroId: string, target: string) -> (),
	-- INSTANT CREST ROLL: `count` rolls at once, or until `target` (an emblem id) lands (instantAnswered
	-- passes the answer back).
	onInstantRoll: (heroId: string, count: number, target: string?) -> (),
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
	emblemButton: EmblemButton,
	-- The picker, which both tabs' emblem buttons open.
	pickPage: Frame,
	pickTiles: { PickTile },
	pickBack: ArcadeButton,
	pickAny: ArcadeButton,
	costLabel: TextLabel,
	tokensHaveLabel: TextLabel,
	startButton: ArcadeButton,
	instantPrompt: TextLabel,
	countInput: TextBox,
	presetButtons: { PresetButton },
	instantEmblemButton: EmblemButton,
	instantCostLabel: TextLabel,
	instantHint: TextLabel,
	comingSoonNotice: TextLabel,
	comingSoonButton: ArcadeButton,
	-- State
	activeTab: TabKey,
	-- The picker is open, for the tab shown.
	picking: boolean,
	-- A rarity (it or better) or an emblem id (only that one).
	selectedTarget: string,
	-- The emblem INSTANT CREST ROLL stops on, if one is picked, and the one the roll being answered had.
	instantTarget: string?,
	instantAsked: string?,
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

local function targetDef(rarity: string): TargetDef
	for _, def in TARGETS do
		if def.rarity == rarity then
			return def
		end
	end
	return RARE_DEF
end

-- Shows `target` on an emblem button, if it's an emblem (ROLL UNTIL's can be a rarity).
local function refreshEmblemButton(emblemButton: EmblemButton, target: string?)
	local item = emblemButton.target
	local emblem = if target then EmblemDefinitions[target] else nil
	item.def = if emblem then targetDef(emblem.rarity) else PICK_DEF
	styleTargetButton(item, emblem ~= nil)
	MenuKit.showEmblem(emblemButton.art, if emblem then target else nil)
	emblemButton.chance.Visible = emblem ~= nil
	if emblem then
		item.label.Text = emblem.name
		item.label.TextXAlignment = Enum.TextXAlignment.Left
		item.label.Position = UDim2.fromScale(0.115, 0.18)
		item.label.Size = UDim2.fromScale(0.5, 0.64)
		local odds = (EmblemConfig.ODDS[emblem.rarity] or 0) / math.max(#BY_RARITY[emblem.rarity], 1)
		emblemButton.chance.Text = `CHANCE: {MenuKit.percent(odds)}`
	else
		item.label.Text = emblemButton.emptyText
		item.label.TextXAlignment = Enum.TextXAlignment.Center
		item.label.Position = UDim2.fromScale(0.06, 0.18)
		item.label.Size = UDim2.fromScale(0.88, 0.64)
	end
end

-- The hero already wears `target`, the one emblem picked.
local function wears(popup: EmblemAutoModal, target: string?): boolean
	local view, heroId = popup.view, popup.heroId
	return view ~= nil and heroId ~= nil and target ~= nil and view.emblems[heroId] == target
end

local function canRoll(popup: EmblemAutoModal, target: string?): boolean
	return popup.heroId ~= nil and popup.view ~= nil and popup.view.emblemTokens > 0 and not wears(popup, target)
end

-- Rolling for one emblem also stops on a rarer one (none is rarer than a Secret): going on for a THANOS
-- after an X-MEN would swap it away.
local function stopsOnRarer(target: string?): boolean
	return target ~= nil and EmblemDefinitions[target] ~= nil and EmblemStats.rank(target) < #EmblemConfig.RARITIES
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
	popup.rollUntilPage.Visible = isRollUntil and not popup.picking
	popup.instantPage.Visible = not isRollUntil and not popup.picking
	popup.pickPage.Visible = popup.picking
	popup.rollUntilTab.setPalette(if isRollUntil then TAB_BLUE_PALETTE else TAB_IDLE_PALETTE)
	popup.instantTab.setPalette(if not isRollUntil then TAB_PURPLE_PALETTE else TAB_IDLE_PALETTE)

	-- Roll Until sub-menu
	popup.rollPrompt.Text = `ROLL {heroName}'S EMBLEM UNTIL YOU GET:`
	for _, item in popup.targetButtons do
		styleTargetButton(item, item.def.rarity == popup.selectedTarget)
	end
	refreshEmblemButton(popup.emblemButton, popup.selectedTarget)
	popup.costLabel.Text = if stopsOnRarer(popup.selectedTarget)
		then "1 TOKEN A ROLL  •  ALSO STOPS ON A RARER ONE"
		else "1 TOKEN A ROLL"
	popup.tokensHaveLabel.Text = `YOU HAVE {SuperheroTheme.withCommas(tokens)} EMBLEM TOKENS`
	local canStart = canRoll(popup, popup.selectedTarget)
	popup.startButton.setPalette(if canStart then START_PALETTE else DISABLED_PALETTE)
	popup.startButton.setText(if canStart then "START" elseif tokens < 1 then "NO TOKENS" else "ALREADY EQUIPPED")

	-- The picker. ANY EMBLEM takes INSTANT's pick off again (on ROLL UNTIL the rarities do).
	local pickedId = if isRollUntil then popup.selectedTarget else popup.instantTarget
	for _, tile in popup.pickTiles do
		local picked = tile.emblemId == pickedId
		tile.stroke.Color = if picked then COLORS.White else COLORS.Ink
		tile.stroke.Thickness = if picked then 3 else 1.8
	end
	local canClear = not isRollUntil and popup.instantTarget ~= nil
	popup.pickAny.root.Visible = canClear
	popup.pickBack.root.Position = UDim2.fromScale(if canClear then 0.17 else 0.34, 0.845)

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
	refreshEmblemButton(popup.instantEmblemButton, popup.instantTarget)
	-- Stopping early leaves the other tokens unspent.
	popup.instantCostLabel.Text = `{if popup.instantTarget then "UP TO" else "COSTS"} {SuperheroTheme.withCommas(
		desired
	)} TOKEN{if desired == 1 then "" else "S"}  •  YOU HAVE {SuperheroTheme.withCommas(tokens)}`
	popup.instantHint.Text = if popup.instantTarget == nil
		then "EVERY ROLL HAPPENS AT ONCE  •  THE BEST EMBLEM IS KEPT"
		elseif stopsOnRarer(popup.instantTarget) then "STOPS WHEN YOU GET IT, OR A RARER ONE"
		else "STOPS WHEN YOU GET IT"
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
	elseif wears(popup, popup.instantTarget) then
		popup.comingSoonButton.setText("ALREADY EQUIPPED")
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
	local function buildTarget(
		name: string,
		def: TargetDef,
		position: UDim2,
		size: UDim2,
		page: Frame
	): (TargetButton, Frame)
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = COLORS.White
		button.BorderSizePixel = 0
		button.Position = position
		button.Size = size
		button.ZIndex = 7
		button.Parent = page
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

		return {
			def = def,
			button = button,
			rimGradient = rimGradient,
			rimStroke = rimStroke,
			plateGradient = plateGradient,
			label = label,
		},
			plate
	end

	local targetButtons: { TargetButton } = {}
	for idx, def in TARGETS do
		local x = if idx % 2 == 1 then 0 else 0.515
		local y = 0.13 + (idx - 1) // 2 * 0.163
		local item =
			buildTarget(`Target_{def.rarity}`, def, UDim2.fromScale(x, y), UDim2.fromScale(0.485, 0.143), rollUntilPage)
		table.insert(targetButtons, item)
		item.button.Activated:Connect(function()
			if popup.selectedTarget ~= def.rarity then
				SoundPlayer.play("ui_filter")
			end
			popup.selectedTarget = def.rarity
			refresh(popup)
		end)
	end

	local function buildEmblemButton(emptyText: string, y: number, page: Frame): EmblemButton
		local target, plate =
			buildTarget("Target_Emblem", PICK_DEF, UDim2.fromScale(0, y), UDim2.fromScale(1, 0.143), page)
		local art = MenuKit.portrait("Art", UDim2.fromScale(0.06, 0.5), UDim2.fromScale(0.09, 0.9), plate, true)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.ZIndex = 9
		local chance = SuperheroTheme.text(
			"Chance",
			"",
			COLORS.White,
			UDim2.fromScale(0.64, 0.27),
			UDim2.fromScale(0.33, 0.46),
			plate,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 9 }
		)
		target.button.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			popup.picking = true
			refresh(popup)
		end)
		return { target = target, art = art, chance = chance, emptyText = emptyText }
	end
	local emblemButton = buildEmblemButton(PICK_DEF.label, 0.456, rollUntilPage)

	local costLabel = SuperheroTheme.text(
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

	-- === The picker: every emblem, for both tabs ===
	local pickPage = Instance.new("Frame")
	pickPage.Name = "PickPage"
	pickPage.BackgroundTransparency = 1
	pickPage.Position = UDim2.fromScale(0, 0.145)
	pickPage.Size = UDim2.fromScale(1, 0.855)
	pickPage.Visible = false
	pickPage.ZIndex = 6
	pickPage.Parent = content
	SuperheroTheme.text(
		"Prompt",
		"WHICH EMBLEM DO YOU WANT?",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.015),
		UDim2.fromScale(0.96, 0.085),
		pickPage,
		{ strokeThickness = 1.6, zIndex = 7 }
	)
	-- Picks `emblemId` for the tab shown, and goes back to it. Nil (INSTANT only) is any emblem.
	local function pick(emblemId: string?)
		SoundPlayer.play("ui_filter")
		if popup.activeTab == "Instant" then
			popup.instantTarget = emblemId
			instantNotice(popup)
		elseif emblemId then
			popup.selectedTarget = emblemId
		end
		popup.picking = false
		refresh(popup)
	end
	local pickTiles: { PickTile } = {}
	local pickNames: { TextLabel } = {}
	local tileWidth = (1 - PICK_GAP * (PICK_COLUMNS - 1)) / PICK_COLUMNS
	for idx, emblemId in PICKS do
		local definition = EmblemDefinitions[emblemId]
		local column, row = (idx - 1) % PICK_COLUMNS, (idx - 1) // PICK_COLUMNS
		local button = Instance.new("TextButton")
		button.Name = `Pick_{emblemId}`
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = COLORS.White
		button.BorderSizePixel = 0
		button.Position = UDim2.fromScale(column * (tileWidth + PICK_GAP), 0.13 + row * 0.345)
		button.Size = UDim2.fromScale(tileWidth, 0.32)
		button.ZIndex = 7
		button.Parent = pickPage
		SuperheroTheme.corner(button, 4)
		SuperheroTheme.styleRarityRim(
			SuperheroTheme.gradient(button, COLORS.SteelLight, COLORS.SteelDeep, 90),
			definition.rarity
		)
		local stroke = SuperheroTheme.stroke(button, COLORS.Ink, 1.8)

		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = COLORS.White
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromOffset(3, 3)
		plate.Size = UDim2.new(1, -6, 1, -6)
		plate.ZIndex = 8
		plate.Parent = button
		SuperheroTheme.corner(plate, 3)
		SuperheroTheme.styleRarityPlate(
			SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90),
			definition.rarity
		)

		local art = MenuKit.portrait("Art", UDim2.fromScale(0.5, 0.35), UDim2.fromScale(0.8, 0.6), plate, true)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.ZIndex = 9
		MenuKit.showEmblem(art, emblemId)
		local name = SuperheroTheme.text(
			"Name",
			definition.name,
			-- White on Secret's purple, where its own purple is hard to read.
			if definition.rarity == "Secret" then COLORS.White else targetDef(definition.rarity).textColor,
			-- As wide as its plate: on the smallest phone the longest names only just fit.
			UDim2.fromScale(0, 0.67),
			UDim2.fromScale(1, 0.3),
			plate,
			{ strokeThickness = 1.4, zIndex = 9 }
		)
		-- Sized with the others below.
		name.TextScaled = false
		name.TextWrapped = true
		table.insert(pickNames, name)
		table.insert(pickTiles, { emblemId = emblemId, button = button, stroke = stroke, name = name })
		button.Activated:Connect(function()
			pick(emblemId)
		end)
	end
	local function fitNames()
		local tile = pickTiles[1].button.AbsoluteSize
		MenuKit.fitShared(pickNames, tile.X - 6, tile.Y - 6, 3, true)
	end
	pickTiles[1].button:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitNames)
	fitNames()
	local pickBack = SuperheroTheme.arcadeButton({
		name = "PickBack",
		text = "BACK",
		position = UDim2.fromScale(0.34, 0.845),
		size = UDim2.fromScale(0.32, 0.135),
		parent = pickPage,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 7,
	})
	local pickAny = SuperheroTheme.arcadeButton({
		name = "PickAny",
		text = "ANY EMBLEM",
		position = UDim2.fromScale(0.51, 0.845),
		size = UDim2.fromScale(0.32, 0.135),
		parent = pickPage,
		palette = SuperheroTheme.BUTTONS.Slate,
		zIndex = 7,
	})
	pickAny.root.Activated:Connect(function()
		pick(nil)
	end)
	pickBack.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		popup.picking = false
		refresh(popup)
	end)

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
	countBox.Position = UDim2.fromScale(0, 0.13)
	countBox.Size = UDim2.fromScale(0.41, 0.19)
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
			position = UDim2.fromScale(0.435 + (idx - 1) * 0.145, 0.13),
			size = UDim2.fromScale(0.13, 0.19),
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

	local instantEmblemButton = buildEmblemButton("STOP ON ONE EMBLEM", 0.345, instantPage)

	local instantCostLabel = SuperheroTheme.text(
		"Cost",
		"COSTS 100 TOKENS  •  YOU HAVE 0",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.512),
		UDim2.fromScale(0.92, 0.068),
		instantPage,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	local instantHint = SuperheroTheme.text(
		"InstantHint",
		"EVERY ROLL HAPPENS AT ONCE  •  THE BEST EMBLEM IS KEPT",
		COLORS.CyanLight,
		UDim2.fromScale(0.04, 0.592),
		UDim2.fromScale(0.92, 0.068),
		instantPage,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local comingSoonNotice = SuperheroTheme.text(
		"ComingSoonNotice",
		"NEEDS THE INSTANT EMBLEM ROLL GAMEPASS",
		COLORS.Amber,
		UDim2.fromScale(0.04, 0.683),
		UDim2.fromScale(0.92, 0.078),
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
		emblemButton = emblemButton,
		pickPage = pickPage,
		pickTiles = pickTiles,
		pickBack = pickBack,
		pickAny = pickAny,
		costLabel = costLabel,
		tokensHaveLabel = tokensHaveLabel,
		startButton = startButton,
		instantPrompt = instantPrompt,
		countInput = countInput,
		presetButtons = presetButtons,
		instantEmblemButton = instantEmblemButton,
		instantCostLabel = instantCostLabel,
		instantHint = instantHint,
		comingSoonNotice = comingSoonNotice,
		comingSoonButton = comingSoonButton,
		activeTab = "RollUntil",
		picking = false,
		selectedTarget = "Mythic",
		instantTarget = nil,
		instantAsked = nil,
		selectedPresetIdx = 2,
		typedCount = nil,
		heroId = nil,
		view = nil,
		instantBusy = false,
	}

	rollUntilTab.root.Activated:Connect(function()
		if popup.activeTab ~= "RollUntil" or popup.picking then
			SoundPlayer.play("ui_tab")
		end
		popup.activeTab = "RollUntil"
		popup.picking = false
		refresh(popup)
	end)
	instantTab.root.Activated:Connect(function()
		if popup.activeTab ~= "Instant" or popup.picking then
			SoundPlayer.play("ui_tab")
		end
		popup.activeTab = "Instant"
		popup.picking = false
		instantNotice(popup)
		refresh(popup)
	end)
	startButton.root.Activated:Connect(function()
		local heroId = popup.heroId
		if heroId and canRoll(popup, popup.selectedTarget) then
			popup.modal.shade.Visible = false
			callbacks.onStartRollUntil(heroId, popup.selectedTarget)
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
		if popup.instantBusy or heroId == nil or not canRoll(popup, popup.instantTarget) then
			SoundPlayer.play("ui_error")
			return
		end
		popup.instantBusy = true
		SoundPlayer.play("ui_click")
		popup.instantAsked = popup.instantTarget
		callbacks.onInstantRoll(heroId, instantCount(popup), popup.instantTarget)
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
	popup.picking = false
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

-- The server's answer to an INSTANT CREST ROLL: "InstantRolled" with the best emblem (or the one it was
-- rolling for), whether the hero now wears it and how many rolls it did, or "Refused" with why.
function EmblemAutoModal.instantAnswered(popup: EmblemAutoModal, kind: string, emblemId: any, kept: any, rolls: any)
	if not popup.instantBusy then
		return
	end
	popup.instantBusy = false
	local emblem = if typeof(emblemId) == "string" then EmblemDefinitions[emblemId] else nil
	if kind == "InstantRolled" and emblem then
		local count = SuperheroTheme.withCommas(if typeof(rolls) == "number" then rolls else 0)
		local rolled = `{count} ROLL{if rolls == 1 then "" else "S"}`
		local rarity = string.upper(emblem.rarity)
		local asked = popup.instantAsked
		local wanted = if asked then EmblemDefinitions[asked] else nil
		if kept == true and wanted and EmblemStats.hitsTarget(asked :: string, emblemId) then
			SoundPlayer.play("prog_auto_best")
			popup.comingSoonNotice.Text = `GOT {emblem.name} IN {rolled}!  •  EQUIPPED!`
			popup.comingSoonNotice.TextColor3 = COLORS.EmeraldLight
		elseif kept == true and wanted and EmblemStats.rank(emblemId) > EmblemStats.rank(asked) then
			SoundPlayer.play("prog_auto_best")
			popup.comingSoonNotice.Text = `EVEN RARER: {emblem.name} IN {rolled}!  •  EQUIPPED!`
			popup.comingSoonNotice.TextColor3 = COLORS.EmeraldLight
		elseif wanted then
			SoundPlayer.play("ui_click")
			popup.comingSoonNotice.Text = if kept == true
				then `{rolled}, NO {wanted.name}  •  BEST: {emblem.name}, EQUIPPED`
				else `{rolled}, NO {wanted.name}  •  YOU KEEP YOURS`
			popup.comingSoonNotice.TextColor3 = COLORS.GoldLight
		elseif kept == true then
			SoundPlayer.play("prog_auto_best")
			popup.comingSoonNotice.Text = `{rolled}  •  BEST: {emblem.name} ({rarity})  •  EQUIPPED!`
			popup.comingSoonNotice.TextColor3 = COLORS.EmeraldLight
		else
			SoundPlayer.play("ui_click")
			popup.comingSoonNotice.Text = `{rolled}  •  BEST: {emblem.name} ({rarity})  •  YOURS IS BETTER, KEPT`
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
