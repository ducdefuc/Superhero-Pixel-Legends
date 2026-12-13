--!strict
-- The BOSS RUSH menu (PLAY > BOSS RUSH), the owner's layout (2026-12-13): the CELESTIAL RUSH tab,
-- its four rules, the ten Celestials in a 2x5 grid (art, level, a check once beaten), the picked
-- boss's dossier (TRAIT, SPECIAL, MORE INFO, its RECOMMENDED POWER against YOUR TEAM's, the four
-- pieces a win against it may rarely drop, each tappable for its stats, passive and ability, with
-- CRAFT on its Divine, and what a win adds to the pile), BEST RUN, the FIRST CLEAR bonus, the
-- CELESTIAL SEEDS the player has and START RUSH. Also the run's result (showResult), when it ends. Numbers come from BossRushConfig, BossRushDefinitions and
-- BossRushRules; the run itself is the server's (BattleService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type BossRushResult = PlayerDataTypes.BossRushResult
type Boss = BossRushDefinitions.Boss

local COLORS = SuperheroTheme.COLORS

-- Celestial violet for the menu's accents.
local CELESTIAL = Color3.fromRGB(178, 114, 255)
local CELESTIAL_DEEP = Color3.fromRGB(64, 26, 126)
local START_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(196, 140, 255),
	mid = Color3.fromRGB(132, 66, 224),
	deep = CELESTIAL_DEEP,
	text = COLORS.White,
}
local INFO_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SteelLight,
	mid = COLORS.Steel,
	deep = COLORS.SteelDeep,
	text = COLORS.White,
}
local LEAVE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(86, 198, 255),
	mid = Color3.fromRGB(36, 136, 224),
	deep = Color3.fromRGB(18, 76, 152),
	text = COLORS.White,
}

local FOOTER = "QUIT & BANK AFTER A WIN — DEFEAT KEEPS HALF"
local RULES = {
	`{#BossRushDefinitions.BOSSES} CELESTIALS`,
	`CELESTIAL MODE AT {math.round(BossRushConfig.CELESTIAL_AT * 100)}% HP`,
	`FURY AFTER {BossRushConfig.FURY_AFTER}S`,
	`SURVIVORS HEAL {math.round(BossRushConfig.SURVIVOR_HEAL * 100)}%`,
}
-- The grid: columns and rows.
local COLUMNS = 5

export type Callbacks = {
	-- START RUSH (or back to the run that's on).
	onStart: () -> (),
	onClose: () -> (),
	-- The result's LEAVE: back to the Infinite run.
	onLeave: () -> (),
	-- CRAFT on boss `number`'s Divine piece (the server answers: crafted, craftRefused).
	onCraft: (number: number) -> (),
}

type Tile = {
	button: TextButton,
	stroke: UIStroke,
	check: ImageLabel,
}

-- A gear picture framed like the hero and bag cards (SuperheroTheme's rarity rim, plate and glow):
-- Secret's black and purple and Divine's gold and blue, with the rim's shimmer.
type RarityCard = {
	plate: Frame,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
}

type DropSlot = {
	button: TextButton,
	card: RarityCard,
	chance: TextLabel,
}

export type BossRushMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	tiles: { Tile },
	selected: number,
	view: PlayerView?,
	-- Whether a Boss Rush run is being fought (START RUSH then goes back to it).
	running: boolean,
	nameLabel: TextLabel,
	titleLabel: TextLabel,
	card: ImageLabel,
	traitLabel: TextLabel,
	specialLabel: TextLabel,
	recommendedLabel: TextLabel,
	teamLabel: TextLabel,
	drops: { DropSlot },
	infoShade: TextButton,
	infoLabel: TextLabel,
	itemShade: TextButton,
	itemName: TextLabel,
	itemKind: TextLabel,
	itemStats: TextLabel,
	itemPassive: TextLabel,
	itemAbility: TextLabel,
	itemChance: TextLabel,
	-- The open popup's piece, and CRAFT (shown on a Divine).
	itemGearId: string?,
	craft: SuperheroTheme.ArcadeButton,
	pileLabel: TextLabel,
	bestLabel: TextLabel,
	firstClearLabel: TextLabel,
	seedLabel: TextLabel,
	start: SuperheroTheme.ArcadeButton,
	footer: TextLabel,
	toastVersion: number,
	result: SuperheroTheme.Modal,
	resultTitle: TextLabel,
	resultLines: TextLabel,
	itemCard: RarityCard,
	resultGear: { RarityCard },
}

local BossRushMenu = {}

local function box(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number, color: Color3?): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color or COLORS.Inset
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = zIndex
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	return made
end

-- Turns `holder` into a rarity card: the rim on `holder` itself, and inside it the plate, the glow
-- and the picture (`iconInset` of the plate on each side).
local function buildRarityCard(holder: GuiObject, zIndex: number, iconInset: number): RarityCard
	holder.BackgroundColor3 = COLORS.White
	holder.BackgroundTransparency = 0
	local rimGradient = SuperheroTheme.gradient(holder, COLORS.White, COLORS.White, 90)
	SuperheroTheme.stroke(holder, COLORS.Ink, 2)
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 1
	plate.Parent = holder
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = zIndex + 1
	glow.Parent = plate
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(iconInset, iconInset)
	icon.Size = UDim2.fromScale(1 - iconInset * 2, 1 - iconInset * 2)
	icon.ZIndex = zIndex + 2
	icon.Parent = plate
	return { plate = plate, rimGradient = rimGradient, plateGradient = plateGradient, glow = glow, icon = icon }
end

-- Shows `gearId` on the card, in its rarity's rim, plate and glow.
local function showOnCard(card: RarityCard, gearId: string)
	MenuKit.showGear(card.icon, gearId)
	local definition = GearDefinitions[gearId]
	local rarity = if definition then definition.rarity else "Rare"
	SuperheroTheme.styleRarityRim(card.rimGradient, rarity)
	SuperheroTheme.styleRarityPlate(card.plateGradient, rarity)
	SuperheroTheme.styleRarityGlow(card.glow, rarity, true)
end

local function wrapped(label: TextLabel, maxSize: number): TextLabel
	label.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

local function percentText(chance: number): string
	return `{string.format("%g", math.round(chance * 1000) / 10)}%`
end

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

local function showToast(menu: BossRushMenu, message: string, color: Color3?)
	menu.toastVersion += 1
	local version = menu.toastVersion
	menu.footer.Text = message
	menu.footer.TextColor3 = color or COLORS.CrimsonLight
	task.delay(2.6, function()
		if menu.toastVersion == version then
			menu.footer.Text = FOOTER
			menu.footer.TextColor3 = COLORS.Muted
		end
	end)
end

local function seeds(menu: BossRushMenu): number
	local view = menu.view
	return if view then view.bossRush.seeds else 0
end

local function refreshSeeds(menu: BossRushMenu)
	local have = seeds(menu)
	menu.seedLabel.Text =
		`CELESTIAL SEEDS: {have}\n+{BossRushConfig.SEEDS_PER_CLEAR} PER FULL CLEAR\n{BossRushConfig.CRAFT_SEEDS} SEEDS CRAFT A DIVINE`
	menu.seedLabel.TextColor3 = if have >= BossRushConfig.CRAFT_SEEDS then COLORS.EmeraldLight else CELESTIAL
end

local function refreshDossier(menu: BossRushMenu)
	local boss = BossRushDefinitions.get(menu.selected) :: Boss
	menu.nameLabel.Text = `{boss.number}. {boss.name}`
	menu.titleLabel.Text = `{boss.title}  •  LV. {boss.level}`
	local sprite = SpriteSheets.enemies[boss.id]
	menu.card.Image = if sprite then sprite.card.image else ""
	menu.traitLabel.Text = string.upper(boss.trait)
	menu.specialLabel.Text = string.upper(boss.special)
	menu.infoLabel.Text = string.upper(boss.info)
	menu.recommendedLabel.Text = `RECOMMENDED POWER  {SuperheroTheme.withCommas(boss.power)}`
	local view = menu.view
	local power = if view then teamPower(view) else 0
	menu.teamLabel.Text = `YOUR TEAM  {SuperheroTheme.withCommas(power)}`
	menu.teamLabel.TextColor3 = if power >= boss.power then COLORS.EmeraldLight else COLORS.CrimsonLight
	local added = BossRushRules.bossPile(boss.number)
	menu.pileLabel.Text =
		`+{SuperheroTheme.withCommas(added.gems)} GEMS\n+{added.ore} ORE\n+{added.emblemTokens} EMBLEM {if added.emblemTokens
				== 1
			then "TOKEN"
			else "TOKENS"}`
	local chances = BossRushRules.dropChances(boss)
	for index, slot in menu.drops do
		local gearId = boss.items[index]
		slot.button.Visible = gearId ~= nil
		if gearId then
			showOnCard(slot.card, gearId)
			slot.chance.Text = percentText(chances[index])
		end
	end
	for number, tile in menu.tiles do
		tile.stroke.Color = if number == menu.selected then COLORS.GoldLight else COLORS.Ink
		tile.stroke.Thickness = if number == menu.selected then 3 else 2
	end
end

local function refresh(menu: BossRushMenu)
	local view = menu.view
	local best = if view then view.bossRush.best else 0
	local total = #BossRushDefinitions.BOSSES
	for number, tile in menu.tiles do
		tile.check.Visible = number <= best
	end
	menu.bestLabel.Text = `BEST RUN: {best} / {total}`
	local bonus = BossRushConfig.FIRST_CLEAR
	if view and view.bossRush.firstCleared then
		menu.firstClearLabel.Text = "FIRST CLEAR: CLAIMED"
		menu.firstClearLabel.TextColor3 = COLORS.Muted
	else
		menu.firstClearLabel.Text =
			`FIRST CLEAR: +{SuperheroTheme.withCommas(bonus.gems)} GEMS  +{bonus.emblemTokens} EMBLEM TOKENS  +{bonus.ore} ORE`
		menu.firstClearLabel.TextColor3 = COLORS.GoldLight
	end
	menu.start.setText(if menu.running then "BACK TO RUSH" else "START RUSH")
	refreshSeeds(menu)
	refreshDossier(menu)
end

local function buildTile(menu: BossRushMenu, boss: Boss, grid: Frame): Tile
	local index = boss.number - 1
	local column = index % COLUMNS
	local row = index // COLUMNS
	local width = 1 / COLUMNS
	local button = Instance.new("TextButton")
	button.Name = `Boss{boss.number}`
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.Inset
	button.BorderSizePixel = 0
	button.Position = UDim2.fromScale(column * width + 0.006, row * 0.5 + 0.01)
	button.Size = UDim2.fromScale(width - 0.012, 0.48)
	button.ZIndex = 6
	button.Parent = grid
	SuperheroTheme.corner(button, 3)
	SuperheroTheme.gradient(button, Color3.fromRGB(58, 34, 104), Color3.fromRGB(18, 12, 40), 90)
	local stroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)

	local sprite = SpriteSheets.enemies[boss.id]
	local art = SuperheroTheme.icon(
		"Art",
		if sprite then sprite.icon.image else "",
		UDim2.fromScale(0.1, 0.16),
		UDim2.fromScale(0.8, 0.62),
		button
	)
	art.ZIndex = 7
	SuperheroTheme.text(
		"Number",
		tostring(boss.number),
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.02),
		UDim2.fromScale(0.3, 0.16),
		button,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Name",
		boss.name,
		COLORS.White,
		UDim2.fromScale(0.04, 0.76),
		UDim2.fromScale(0.92, 0.11),
		button,
		{ strokeThickness = 1.4, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Level",
		`LV. {boss.level}`,
		CELESTIAL,
		UDim2.fromScale(0.04, 0.87),
		UDim2.fromScale(0.92, 0.1),
		button,
		{ strokeThickness = 1.3, zIndex = 8 }
	)
	local check =
		SuperheroTheme.icon("Check", UiIcons.Check, UDim2.fromScale(0.68, 0.03), UDim2.fromScale(0.28, 0.2), button)
	check.ZIndex = 9
	check.Visible = false

	button.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		menu.selected = boss.number
		refreshDossier(menu)
	end)
	return { button = button, stroke = stroke, check = check }
end

local function openItem(menu: BossRushMenu, gearId: string, chance: number)
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return
	end
	SoundPlayer.play("ui_click")
	showOnCard(menu.itemCard, gearId)
	local rimColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	menu.itemName.Text = string.upper(definition.name)
	menu.itemName.TextColor3 = rimColor
	menu.itemKind.Text = `{string.upper(definition.rarity)} {string.upper(definition.slot)}  •  BOSS RUSH`
	menu.itemStats.Text = "AT GRADE S: " .. string.upper(table.concat(GearStats.describe(gearId, 1), "   "))
	local passiveName, passiveText = GearStats.describePassive(gearId, 1)
	menu.itemPassive.Text = if passiveName
		then `PASSIVE — {string.upper(passiveName)}: {string.upper(passiveText)}`
		else ""
	local abilityName, abilityText, cooldown = GearStats.describeAbility(gearId, 1)
	menu.itemAbility.Text = if abilityName
		then `ABILITY — {string.upper(abilityName)} (EVERY {cooldown}S): {string.upper(abilityText)}`
		else ""
	local divine = definition.rarity == "Divine"
	menu.itemChance.Text = if divine
		then `DROP CHANCE {percentText(chance)}  •  OR CRAFT IT WITH CELESTIAL SEEDS`
		else `DROP CHANCE {percentText(chance)}`
	menu.itemGearId = gearId
	menu.craft.root.Visible = divine
	if divine then
		local have = seeds(menu)
		menu.craft.setText(`CRAFT: {BossRushConfig.CRAFT_SEEDS} SEEDS (YOU HAVE {have})`)
		menu.craft.setPalette(if have >= BossRushConfig.CRAFT_SEEDS then START_PALETTE else INFO_PALETTE)
	end
	menu.itemShade.Visible = true
end

local function buildDossier(menu: BossRushMenu, content: Frame)
	local panel = box(
		"Dossier",
		UDim2.fromScale(0.49, 0.165),
		UDim2.fromScale(0.51, 0.64),
		content,
		5,
		Color3.fromRGB(20, 16, 44)
	)
	SuperheroTheme.stroke(panel, CELESTIAL, 2)

	menu.nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.03, 0.02),
		UDim2.fromScale(0.6, 0.09),
		panel,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	menu.titleLabel = SuperheroTheme.text(
		"Title",
		"",
		CELESTIAL,
		UDim2.fromScale(0.03, 0.11),
		UDim2.fromScale(0.6, 0.06),
		panel,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local cardFrame = box("CardFrame", UDim2.fromScale(0.68, 0.02), UDim2.fromScale(0.29, 0.36), panel, 6, COLORS.Ink)
	SuperheroTheme.stroke(cardFrame, CELESTIAL_DEEP, 2)
	menu.card =
		SuperheroTheme.icon("Card", "", UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.92), cardFrame, false)
	menu.card.ZIndex = 7

	SuperheroTheme.text(
		"TraitHeader",
		"TRAIT",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.19),
		UDim2.fromScale(0.3, 0.05),
		panel,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	menu.traitLabel = wrapped(
		SuperheroTheme.text(
			"Trait",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.03, 0.24),
			UDim2.fromScale(0.63, 0.09),
			panel,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 7 }
		),
		16
	)
	SuperheroTheme.text(
		"SpecialHeader",
		"SPECIAL",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.34),
		UDim2.fromScale(0.3, 0.05),
		panel,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	menu.specialLabel = wrapped(
		SuperheroTheme.text(
			"Special",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.03, 0.39),
			UDim2.fromScale(0.63, 0.1),
			panel,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 7 }
		),
		16
	)
	local moreInfo = SuperheroTheme.arcadeButton({
		name = "MoreInfo",
		text = "MORE INFO",
		position = UDim2.fromScale(0.68, 0.4),
		size = UDim2.fromScale(0.29, 0.09),
		parent = panel,
		palette = INFO_PALETTE,
		zIndex = 7,
	})

	menu.recommendedLabel = SuperheroTheme.text(
		"Recommended",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.51),
		UDim2.fromScale(0.46, 0.06),
		panel,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	menu.teamLabel = SuperheroTheme.text(
		"Team",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.51, 0.51),
		UDim2.fromScale(0.46, 0.06),
		panel,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)

	SuperheroTheme.text(
		"DropsHeader",
		"A WIN MAY DROP ONE OF THESE (TAP):",
		COLORS.White,
		UDim2.fromScale(0.03, 0.6),
		UDim2.fromScale(0.94, 0.055),
		panel,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	menu.drops = {}
	local count = 4
	local width = 0.134
	for index = 1, count do
		local button = Instance.new("TextButton")
		button.Name = `Drop{index}`
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = COLORS.Ink
		button.BorderSizePixel = 0
		button.Position = UDim2.fromScale(0.03 + (index - 1) * width + 0.006, 0.675)
		button.Size = UDim2.fromScale(width - 0.012, 0.22)
		button.ZIndex = 7
		button.Parent = panel
		SuperheroTheme.corner(button, 4)
		local rarityCard = buildRarityCard(button, 7, 0.07)
		local chance = SuperheroTheme.text(
			"Chance",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.03 + (index - 1) * width, 0.9),
			UDim2.fromScale(width, 0.07),
			panel,
			{ strokeThickness = 1.3, zIndex = 7 }
		)
		local slot = { button = button, card = rarityCard, chance = chance }
		if index == count then
			-- What every win adds to the pile, beside the pieces.
			local pileBox = box(
				"PerWin",
				UDim2.fromScale(0.03 + count * width + 0.02, 0.675),
				UDim2.fromScale(0.94 - count * width - 0.02, 0.29),
				panel,
				7,
				Color3.fromRGB(30, 22, 62)
			)
			SuperheroTheme.stroke(pileBox, CELESTIAL_DEEP, 1.6)
			SuperheroTheme.text(
				"Header",
				"EVERY WIN, ON THE PILE:",
				COLORS.GoldLight,
				UDim2.fromScale(0.05, 0.04),
				UDim2.fromScale(0.9, 0.22),
				pileBox,
				{ strokeThickness = 1.3, zIndex = 8 }
			)
			menu.pileLabel = SuperheroTheme.text(
				"Pile",
				"",
				COLORS.OffWhite,
				UDim2.fromScale(0.05, 0.28),
				UDim2.fromScale(0.9, 0.68),
				pileBox,
				{ strokeThickness = 1.3, zIndex = 8 }
			)
		end
		table.insert(menu.drops, slot)
		button.Activated:Connect(function()
			local boss = BossRushDefinitions.get(menu.selected) :: Boss
			local gearId = boss.items[index]
			if gearId then
				openItem(menu, gearId, BossRushRules.dropChances(boss)[index])
			end
		end)
	end

	-- MORE INFO's page over the dossier; a tap closes it.
	local infoShade = Instance.new("TextButton")
	infoShade.Name = "InfoShade"
	infoShade.Text = ""
	infoShade.AutoButtonColor = false
	infoShade.BackgroundColor3 = COLORS.Ink
	infoShade.BackgroundTransparency = 0.08
	infoShade.BorderSizePixel = 0
	infoShade.Size = UDim2.fromScale(1, 1)
	infoShade.ZIndex = 20
	infoShade.Visible = false
	infoShade.Parent = panel
	SuperheroTheme.corner(infoShade, 3)
	SuperheroTheme.text(
		"Header",
		"MORE INFO",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.05),
		UDim2.fromScale(0.9, 0.08),
		infoShade,
		{ strokeThickness = 1.6, zIndex = 21 }
	)
	menu.infoLabel = wrapped(
		SuperheroTheme.text(
			"Info",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.06, 0.17),
			UDim2.fromScale(0.88, 0.5),
			infoShade,
			{ strokeThickness = 1, zIndex = 21 }
		),
		20
	)
	local rulesText = string.format(
		"AT %d%% HP IT TURNS CELESTIAL: +%d%% DAMAGE, +%d%% ATTACK SPEED. AFTER %dS, FURY: +%d%% DAMAGE, MORE EVERY %dS.",
		math.round(BossRushConfig.CELESTIAL_AT * 100),
		math.round(BossRushConfig.CELESTIAL_ATTACK * 100),
		math.round(BossRushConfig.CELESTIAL_SPEED * 100),
		BossRushConfig.FURY_AFTER,
		math.round(BossRushConfig.FURY_ATTACK * 100),
		BossRushConfig.FURY_STEP
	)
	wrapped(
		SuperheroTheme.text(
			"Rules",
			rulesText,
			CELESTIAL,
			UDim2.fromScale(0.06, 0.7),
			UDim2.fromScale(0.88, 0.2),
			infoShade,
			{ strokeThickness = 1.2, zIndex = 21 }
		),
		18
	)
	infoShade.Activated:Connect(function()
		infoShade.Visible = false
	end)
	menu.infoShade = infoShade
	moreInfo.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		infoShade.Visible = true
	end)
end

local function buildItemPopup(menu: BossRushMenu, content: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "ItemShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.ZIndex = 40
	shade.Visible = false
	shade.Parent = content
	local card =
		box("Card", UDim2.fromScale(0.16, 0.1), UDim2.fromScale(0.68, 0.8), shade, 41, Color3.fromRGB(20, 26, 54))
	SuperheroTheme.stroke(card, CELESTIAL, 3)
	local iconFrame = box("IconFrame", UDim2.fromScale(0.03, 0.04), UDim2.fromScale(0.2, 0.3), card, 42, COLORS.Ink)
	SuperheroTheme.corner(iconFrame, 4)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = iconFrame
	menu.itemCard = buildRarityCard(iconFrame, 42, 0.06)
	menu.itemName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.26, 0.05),
		UDim2.fromScale(0.71, 0.1),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 42 }
	)
	menu.itemKind = SuperheroTheme.text(
		"Kind",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.26, 0.16),
		UDim2.fromScale(0.71, 0.06),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 42 }
	)
	menu.itemChance = SuperheroTheme.text(
		"Chance",
		"",
		CELESTIAL,
		UDim2.fromScale(0.26, 0.24),
		UDim2.fromScale(0.71, 0.06),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 42 }
	)
	local function body(name: string, y: number, height: number, color: Color3): TextLabel
		local label = wrapped(
			SuperheroTheme.text(
				name,
				"",
				color,
				UDim2.fromScale(0.04, y),
				UDim2.fromScale(0.92, height),
				card,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 42 }
			),
			18
		)
		label.TextYAlignment = Enum.TextYAlignment.Top
		return label
	end
	menu.itemStats = body("Stats", 0.37, 0.1, COLORS.EmeraldLight)
	menu.itemPassive = body("Passive", 0.48, 0.2, COLORS.OffWhite)
	menu.itemAbility = body("Ability", 0.69, 0.22, COLORS.AmberLight)
	SuperheroTheme.text(
		"Hint",
		"TAP TO CLOSE",
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.92),
		UDim2.fromScale(0.4, 0.05),
		card,
		{ strokeThickness = 1.2, zIndex = 42 }
	)
	local craft = SuperheroTheme.arcadeButton({
		name = "Craft",
		text = "CRAFT",
		position = UDim2.fromScale(0.56, 0.9),
		size = UDim2.fromScale(0.41, 0.09),
		parent = card,
		palette = START_PALETTE,
		zIndex = 43,
	})
	craft.root.Visible = false
	craft.root.Activated:Connect(function()
		if menu.itemGearId == nil or seeds(menu) < BossRushConfig.CRAFT_SEEDS then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_click")
		menu.callbacks.onCraft(menu.selected)
	end)
	menu.craft = craft
	shade.Activated:Connect(function()
		shade.Visible = false
	end)
	menu.itemShade = shade
end

local function buildResult(menu: BossRushMenu, menuLayer: Frame)
	local result = SuperheroTheme.modal({
		name = "BossRushResult",
		title = "CELESTIAL RUSH",
		parent = menuLayer,
		size = UDim2.fromScale(0.56, 0.66),
	})
	local content = result.content
	menu.resultTitle = SuperheroTheme.text(
		"Ending",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.02),
		UDim2.fromScale(0.9, 0.14),
		content,
		{ strokeThickness = 2.4, zIndex = 6 }
	)
	menu.resultLines = SuperheroTheme.text(
		"Lines",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.18),
		UDim2.fromScale(0.88, 0.42),
		content,
		{ strokeThickness = 1.2, zIndex = 6 }
	)
	menu.resultLines.TextWrapped = true
	menu.resultLines.TextYAlignment = Enum.TextYAlignment.Top
	menu.resultGear = {}
	local count = #BossRushDefinitions.BOSSES
	for index = 1, count do
		local holder = box(
			`Gear{index}`,
			UDim2.fromScale(0.05 + (index - 1) * 0.09, 0.62),
			UDim2.fromScale(0.08, 0.13),
			content,
			6,
			COLORS.Ink
		)
		holder.Visible = false
		table.insert(menu.resultGear, buildRarityCard(holder, 6, 0.05))
	end
	local again = SuperheroTheme.arcadeButton({
		name = "Again",
		text = "RUSH AGAIN",
		position = UDim2.fromScale(0.06, 0.8),
		size = UDim2.fromScale(0.42, 0.15),
		parent = content,
		palette = START_PALETTE,
		zIndex = 6,
	})
	local leave = SuperheroTheme.arcadeButton({
		name = "Leave",
		text = "LEAVE",
		position = UDim2.fromScale(0.52, 0.8),
		size = UDim2.fromScale(0.42, 0.15),
		parent = content,
		palette = LEAVE_PALETTE,
		zIndex = 6,
	})
	local function leaveRush()
		if not result.shade.Visible then
			return
		end
		result.shade.Visible = false
		SoundPlayer.play("ui_click")
		menu.callbacks.onLeave()
	end
	again.root.Activated:Connect(function()
		result.shade.Visible = false
		SoundPlayer.play("ui_click")
		menu.running = false
		BossRushMenu.open(menu)
	end)
	leave.root.Activated:Connect(leaveRush)
	result.closeButton.root.Activated:Connect(leaveRush)
	result.shade.Activated:Connect(leaveRush)
	menu.result = result
end

function BossRushMenu.create(menuLayer: Frame, callbacks: Callbacks): BossRushMenu
	local modal = SuperheroTheme.modal({
		name = "BossRushMenu",
		title = "BOSS RUSH",
		parent = menuLayer,
		size = UDim2.fromScale(0.92, 0.88),
	})
	local content = modal.content
	local menu = {
		callbacks = callbacks,
		modal = modal,
		tiles = {},
		selected = 1,
		view = nil,
		running = false,
		toastVersion = 0,
	} :: any

	-- The CELESTIAL RUSH tab.
	local tab = box("Tab", UDim2.fromScale(0, 0), UDim2.fromScale(0.24, 0.07), content, 5, CELESTIAL_DEEP)
	SuperheroTheme.stroke(tab, CELESTIAL, 2)
	SuperheroTheme.text(
		"Text",
		"CELESTIAL RUSH",
		COLORS.White,
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.9, 0.76),
		tab,
		{ strokeThickness = 1.8, zIndex = 6 }
	)

	-- The four rules.
	for index, rule in RULES do
		local pill = box(
			`Rule{index}`,
			UDim2.fromScale((index - 1) * 0.25 + 0.004, 0.085),
			UDim2.fromScale(0.242, 0.06),
			content,
			5,
			Color3.fromRGB(30, 22, 62)
		)
		SuperheroTheme.stroke(pill, CELESTIAL_DEEP, 1.6)
		SuperheroTheme.text(
			"Text",
			rule,
			COLORS.OffWhite,
			UDim2.fromScale(0.05, 0.14),
			UDim2.fromScale(0.9, 0.72),
			pill,
			{ strokeThickness = 1.4, zIndex = 6 }
		)
	end

	-- The ten Celestials.
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0, 0.165)
	grid.Size = UDim2.fromScale(0.475, 0.64)
	grid.ZIndex = 5
	grid.Parent = content
	for _, boss in BossRushDefinitions.BOSSES do
		table.insert(menu.tiles, buildTile(menu, boss, grid))
	end

	buildDossier(menu, content)

	menu.bestLabel = SuperheroTheme.text(
		"BestRun",
		"BEST RUN: 0 / 10",
		COLORS.White,
		UDim2.fromScale(0.005, 0.82),
		UDim2.fromScale(0.47, 0.055),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 6 }
	)
	menu.firstClearLabel = SuperheroTheme.text(
		"FirstClear",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.005, 0.885),
		UDim2.fromScale(0.47, 0.05),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 6 }
	)
	menu.seedLabel = wrapped(
		SuperheroTheme.text(
			"Seeds",
			"",
			CELESTIAL,
			UDim2.fromScale(0.49, 0.825),
			UDim2.fromScale(0.255, 0.11),
			content,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 6 }
		),
		22
	)
	menu.start = SuperheroTheme.arcadeButton({
		name = "StartRush",
		text = "START RUSH",
		position = UDim2.fromScale(0.755, 0.82),
		size = UDim2.fromScale(0.245, 0.12),
		parent = content,
		palette = START_PALETTE,
		zIndex = 6,
	})
	menu.footer = SuperheroTheme.text(
		"Footer",
		FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.955),
		UDim2.fromScale(0.92, 0.045),
		content,
		{ strokeThickness = 1.4, zIndex = 6 }
	)

	buildItemPopup(menu, content)
	buildResult(menu, menuLayer)

	local function closeMenu()
		if not modal.shade.Visible then
			return
		end
		modal.shade.Visible = false
		SoundPlayer.play("ui_modal_close")
		callbacks.onClose()
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)
	menu.start.root.Activated:Connect(function()
		if menu.view and #menu.view.team == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, "RECRUIT YOUR TEAM FIRST")
			return
		end
		modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		callbacks.onStart()
	end)

	refresh(menu)
	return menu :: BossRushMenu
end

function BossRushMenu.open(menu: BossRushMenu)
	menu.itemShade.Visible = false
	menu.infoShade.Visible = false
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function BossRushMenu.close(menu: BossRushMenu)
	if not menu.modal.shade.Visible then
		return
	end
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function BossRushMenu.isOpen(menu: BossRushMenu): boolean
	return menu.modal.shade.Visible
end

function BossRushMenu.setData(menu: BossRushMenu, view: PlayerView)
	menu.view = view
	refresh(menu)
end

-- Whether a Boss Rush run is being fought (START RUSH then says BACK TO RUSH).
function BossRushMenu.setRunning(menu: BossRushMenu, running: boolean)
	menu.running = running
	menu.start.setText(if running then "BACK TO RUSH" else "START RUSH")
end

-- The server wouldn't start a run: the menu opens again with why.
function BossRushMenu.refused(menu: BossRushMenu, reason: string)
	BossRushMenu.open(menu)
	SoundPlayer.play("ui_error")
	showToast(menu, reason)
end

-- A CRAFT went through: the piece is in the bag.
function BossRushMenu.crafted(menu: BossRushMenu, gearId: string, quality: number)
	menu.itemShade.Visible = false
	local definition = GearDefinitions[gearId]
	SoundPlayer.play("prog_craft", { force = true })
	showToast(
		menu,
		`CRAFTED {if definition then string.upper(definition.name) else gearId} (GRADE {GearStats.grade(quality)}): IN YOUR BAG`,
		COLORS.EmeraldLight
	)
end

-- A CRAFT was refused (why: not enough seeds, a full bag).
function BossRushMenu.craftRefused(menu: BossRushMenu, reason: string)
	SoundPlayer.play("ui_error")
	showToast(menu, reason)
end

-- How the run ended and what it paid.
function BossRushMenu.showResult(menu: BossRushMenu, shown: BossRushResult)
	local total = #BossRushDefinitions.BOSSES
	if shown.ending == "Cleared" then
		menu.resultTitle.Text = "ALL CELESTIALS DOWN!"
		menu.resultTitle.TextColor3 = COLORS.GoldLight
	elseif shown.ending == "Banked" then
		menu.resultTitle.Text = "BANKED!"
		menu.resultTitle.TextColor3 = COLORS.EmeraldLight
	else
		menu.resultTitle.Text = "DEFEATED"
		menu.resultTitle.TextColor3 = COLORS.CrimsonLight
	end
	local kept = shown.kept
	local lines = {
		`BOSSES BEATEN: {shown.beaten} / {total}` .. (if shown.improved then "  (NEW BEST!)" else ""),
		`PILE KEPT: +{SuperheroTheme.withCommas(kept.gems)} GEMS  +{kept.ore} ORE  +{kept.emblemTokens} EMBLEM {if kept.emblemTokens
				== 1
			then "TOKEN"
			else "TOKENS"}` .. (if shown.ending == "Defeated" then "  (HALF)" else ""),
	}
	if shown.firstClear then
		table.insert(
			lines,
			`FIRST CLEAR: +{SuperheroTheme.withCommas(shown.firstClearGems)} GEMS  +{shown.firstClearTokens} EMBLEM TOKENS  +{shown.firstClearOre} ORE`
		)
	end
	if shown.seeds > 0 then
		table.insert(lines, `CELESTIAL SEED: +{shown.seeds}  (YOU HAVE {shown.seedsOwned})`)
	else
		table.insert(lines, `CELESTIAL SEED: BEAT ALL {total} FOR ONE`)
	end
	if #shown.gear == 0 and shown.gearSold == 0 then
		table.insert(lines, "NO GEAR DROPPED THIS RUN")
	end
	if shown.gearSold > 0 then
		table.insert(
			lines,
			`{shown.gearSold} PIECE(S) SOLD (BAG FULL / AUTO SELL): +{SuperheroTheme.withCommas(shown.gearSoldGems)} GEMS`
		)
	end
	menu.resultLines.Text = table.concat(lines, "\n")
	for index, rarityCard in menu.resultGear do
		local drop = shown.gear[index]
		local holder = rarityCard.plate.Parent :: Frame
		holder.Visible = drop ~= nil
		if drop then
			showOnCard(rarityCard, drop.gearId)
		end
	end
	menu.running = false
	menu.modal.shade.Visible = false
	menu.result.shade.Visible = true
	menu.result.panelScale.Scale = 0.92
	TweenService:Create(menu.result.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play(if shown.ending == "Defeated" then "ui_error" else "ui_modal_open")
end

function BossRushMenu.resultOpen(menu: BossRushMenu): boolean
	return menu.result.shade.Visible
end

function BossRushMenu.hideResult(menu: BossRushMenu)
	menu.result.shade.Visible = false
end

return BossRushMenu
