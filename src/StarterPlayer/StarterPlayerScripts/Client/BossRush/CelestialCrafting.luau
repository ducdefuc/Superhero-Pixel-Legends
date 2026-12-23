--!strict
-- CELESTIAL CRAFTING (owner, 2026-12-23): the window BOSS RUSH's button opens over the Celestial Rush
-- menu, where CELESTIAL SEEDS become the Divine piece the player picks.
--   • Top: how it works in three steps (clear all ten, save up the seeds, craft).
--   • Left: the ten Divines, one per Celestial, with how many of each the player owns.
--   • Right: the picked Divine (stats, passive and ability at grade S), the seeds as sockets that
--     fill up, and CRAFT. CRAFT asks first, since five seeds are five days of full clears.
-- "<" goes back to the Celestial Rush menu. The server does the crafting (BossRushProgress.craft);
-- BossRushMenu passes its answers on to crafted and refused.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local CelestialTheme = require(script.Parent.CelestialTheme)

type PlayerView = PlayerDataTypes.PlayerView
type Boss = BossRushDefinitions.Boss

local COLORS = CelestialTheme.COLORS
local BASE_COLORS = SuperheroTheme.COLORS
local LEFT = Enum.TextXAlignment.Left
local NEED = BossRushConfig.CRAFT_SEEDS

-- The ten Divines stand in COLUMNS columns, in the order the bosses are fought.
local COLUMNS = 5
-- Seconds without an answer from the server before CRAFT can be pressed again.
local ANSWER_WAIT = 6
-- Seconds a refusal stays on the seed line.
local NOTICE = 3

export type Callbacks = {
	-- CRAFT, confirmed, on boss `number`'s Divine piece.
	onCraft: (number: number) -> (),
	-- "<": back to the Celestial Rush menu.
	onBack: () -> (),
	onClose: () -> (),
}

type Card = {
	number: number,
	gearId: string,
	rim: UIStroke,
	name: TextLabel,
	owned: Frame,
	ownedLabel: TextLabel,
}

-- One of the seeds a craft costs: its slot's rim, and the seed that shows in it once earned.
type Socket = {
	rim: UIStroke,
	seed: ImageLabel,
}

export type CelestialCrafting = {
	callbacks: Callbacks,
	layer: Frame,
	modal: SuperheroTheme.Modal,
	view: PlayerView?,
	-- The boss whose Divine is picked.
	selected: number,
	-- Set while the server's answer to a CRAFT is awaited; `ask` tells one request from the next.
	waiting: boolean,
	ask: number,
	-- What the seed line says instead for a moment (a refusal).
	notice: string?,
	noticeVersion: number,
	-- Closes the dialog that's open (CRAFT's question, or what was crafted).
	dismiss: (() -> ())?,
	cards: { Card },
	stepSeeds: TextLabel,
	icon: CelestialTheme.RarityCard,
	badge: SuperheroTheme.RarityBadge,
	source: TextLabel,
	name: TextLabel,
	stats: TextLabel,
	passive: TextLabel,
	ability: TextLabel,
	sockets: { Socket },
	seedCount: TextLabel,
	seedLine: TextLabel,
	craft: SuperheroTheme.ArcadeButton,
}

local CelestialCrafting = {}

local function seedsOf(menu: CelestialCrafting): number
	local view = menu.view
	return if view then view.bossRush.seeds else 0
end

local function bagFull(menu: CelestialCrafting): boolean
	local view = menu.view
	return view ~= nil and #view.gear >= Passes.gearBag(view)
end

local function ownedOf(menu: CelestialCrafting, gearId: string): number
	local count = 0
	if menu.view then
		for _, piece in menu.view.gear do
			if piece.gearId == gearId then
				count += 1
			end
		end
	end
	return count
end

local function picked(menu: CelestialCrafting): (Boss, string)
	local boss = BossRushDefinitions.get(menu.selected) :: Boss
	return boss, BossRushRules.divine(boss) :: string
end

local function refreshCards(menu: CelestialCrafting)
	for _, card in menu.cards do
		local isPicked = card.number == menu.selected
		card.rim.Color = if isPicked then COLORS.GoldLight else COLORS.Ink
		card.rim.Thickness = if isPicked then 3 else 1.8
		card.name.TextColor3 = if isPicked then COLORS.GoldLight else COLORS.OffWhite
		local count = ownedOf(menu, card.gearId)
		card.owned.Visible = count > 0
		card.ownedLabel.Text = if count > 1 then `OWNED x{count}` else "OWNED"
	end
end

local function refreshDetails(menu: CelestialCrafting)
	local boss, gearId = picked(menu)
	local definition = GearDefinitions[gearId]
	CelestialTheme.showOnCard(menu.icon, gearId)
	SuperheroTheme.setRarityBadge(menu.badge, definition.rarity)
	menu.badge.label.Text = `{string.upper(definition.rarity)} {string.upper(definition.slot)}`
	menu.source.Text = `{boss.name}'S DIVINE`
	menu.source.TextColor3 = CelestialTheme.styleFor(boss.id).accent
	menu.name.Text = string.upper(definition.name)
	menu.stats.Text = "AT GRADE S:  " .. string.upper(table.concat(GearStats.preview(gearId), "   •   "))

	local passiveName, passiveText = GearStats.describePassive(gearId, 1)
	menu.passive.Text = if passiveName
		then `PASSIVE — {StatusEffects.escape(string.upper(passiveName))}\n{StatusEffects.richText(passiveText or "")}`
		else "NO PASSIVE"
	local abilityName, abilityText, cooldown = GearStats.describeAbility(gearId, 1)
	local abilityHead = if abilityName then StatusEffects.escape(string.upper(abilityName)) else ""
	menu.ability.Text = if abilityName
		then `ACTIVE ABILITY — {abilityHead} (EVERY {cooldown}S)\n{StatusEffects.richText(abilityText or "")}`
		else "NO ACTIVE ABILITY"
end

local function refreshSeeds(menu: CelestialCrafting)
	local have = seedsOf(menu)
	local missing = math.max(NEED - have, 0)
	local full = bagFull(menu)
	for index, socket in menu.sockets do
		local filled = index <= have
		socket.seed.ImageColor3 = if filled then COLORS.White else COLORS.AstralBorder
		socket.seed.ImageTransparency = if filled then 0 else 0.55
		socket.rim.Color = if filled then COLORS.Gold else COLORS.AstralBorder
	end
	menu.stepSeeds.Text = `YOU HAVE {have}`
	menu.seedCount.Text = if missing == 0 then `SEEDS: {have}` else `SEEDS: {have} / {NEED}`
	menu.seedCount.TextColor3 = if missing == 0 then COLORS.EmeraldLight else COLORS.AstralBright

	if menu.notice then
		menu.seedLine.Text = menu.notice
		menu.seedLine.TextColor3 = COLORS.CrimsonLight
	elseif missing > 0 then
		menu.seedLine.Text = "CLEAR ALL 10 BOSSES FOR MORE"
		menu.seedLine.TextColor3 = COLORS.Muted
	elseif full then
		menu.seedLine.Text = "SELL SOME GEAR TO MAKE ROOM"
		menu.seedLine.TextColor3 = COLORS.CrimsonLight
	else
		menu.seedLine.Text = "READY TO CRAFT!"
		menu.seedLine.TextColor3 = COLORS.EmeraldLight
	end

	if menu.waiting then
		menu.craft.setText("CRAFTING...")
		menu.craft.setPalette(CelestialTheme.LOCKED_PALETTE)
	elseif missing > 0 then
		menu.craft.setText(`NEED {missing} MORE SEED{if missing == 1 then "" else "S"}`)
		menu.craft.setPalette(CelestialTheme.LOCKED_PALETTE)
	elseif full then
		menu.craft.setText("YOUR BAG IS FULL")
		menu.craft.setPalette(CelestialTheme.LOCKED_PALETTE)
	else
		menu.craft.setText(`CRAFT FOR {NEED} SEEDS`)
		menu.craft.setPalette(SuperheroTheme.PALETTES.Summon)
	end
end

local function refresh(menu: CelestialCrafting)
	refreshCards(menu)
	refreshDetails(menu)
	refreshSeeds(menu)
end

local function pick(menu: CelestialCrafting, number: number)
	menu.selected = number
	menu.notice = nil
	refresh(menu)
end

local function closeDialog(menu: CelestialCrafting)
	local dismiss = menu.dismiss
	menu.dismiss = nil
	if dismiss then
		dismiss()
	end
end

-- Sends the CRAFT, once: the button waits for the answer.
local function send(menu: CelestialCrafting, number: number)
	menu.waiting = true
	menu.ask += 1
	local ask = menu.ask
	refreshSeeds(menu)
	menu.callbacks.onCraft(number)
	task.delay(ANSWER_WAIT, function()
		if menu.waiting and menu.ask == ask then
			menu.waiting = false
			refreshSeeds(menu)
		end
	end)
end

local function askToCraft(menu: CelestialCrafting)
	if menu.waiting or seedsOf(menu) < NEED or bagFull(menu) then
		SoundPlayer.play("ui_error")
		return
	end
	SoundPlayer.play("ui_click")
	local boss, gearId = picked(menu)
	local have = seedsOf(menu)
	local function stay()
		menu.dismiss = nil
	end
	menu.dismiss = ResultKit.dialog(menu.layer, "CRAFT THIS DIVINE?", function(body, modal)
		CelestialTheme.dressModal(modal)
		local at = UDim2.fromScale
		local _, art = ResultKit.tile(
			body,
			"Piece",
			at(0.03, 0.05),
			at(0.94, 0.34),
			"",
			`{boss.name}'S DIVINE`,
			string.upper(GearDefinitions[gearId].name),
			COLORS.GoldLight
		)
		MenuKit.showGear(art, gearId)
		local seed = UiIcons.CelestialSeed
		ResultKit.tile(body, "Cost", at(0.03, 0.43), at(0.46, 0.2), seed, "COSTS", `{NEED} SEEDS`, COLORS.AstralBright)
		ResultKit.tile(
			body,
			"Left",
			at(0.51, 0.43),
			at(0.46, 0.2),
			seed,
			"SEEDS LEFT AFTER",
			tostring(have - NEED),
			COLORS.CyanLight
		)
		SuperheroTheme.text(
			"Grade",
			"ITS GRADE IS RANDOM, AS FOR A DROP",
			COLORS.Muted,
			at(0.03, 0.665),
			at(0.94, 0.075),
			body,
			{ strokeThickness = 1.3, zIndex = 23 }
		)
	end, {
		{ label = "BACK", palette = SuperheroTheme.PALETTES.SpeedNormal, go = stay },
		{
			label = "CRAFT",
			palette = SuperheroTheme.PALETTES.Summon,
			go = function()
				stay()
				send(menu, boss.number)
			end,
		},
	}, stay)
end

-- Gives `labels` one text size, the largest that fits them all, and keeps it so as the window's size
-- changes. Left to itself each label fills its own box, so a short name comes out larger than a long
-- one beside it.
local function sameSize(menu: CelestialCrafting, labels: { TextLabel })
	local first = labels[1]
	for _, label in labels do
		label.TextScaled = false
	end
	local function fit()
		-- The opening bounce scales the text too, so it's sized for the window at rest.
		local size = first.AbsoluteSize / menu.modal.panelScale.Scale
		MenuKit.fitShared(labels, size.X / first.Size.X.Scale, size.Y / first.Size.Y.Scale, 1)
	end
	first:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- How it works: three numbered steps along the top.
local function buildSteps(menu: CelestialCrafting, content: Frame)
	local _, bar = CelestialTheme.plate("Steps", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.158), content, 6)
	local steps = {
		{
			icon = UiIcons.Boss,
			title = "CLEAR ALL 10 BOSSES",
			line = `+{BossRushConfig.SEEDS_PER_CLEAR} SEED  •  1 CLEAR A DAY`,
			color = COLORS.CrimsonLight,
		},
		{ icon = UiIcons.CelestialSeed, title = `SAVE UP {NEED} SEEDS`, line = "", color = COLORS.AstralBright },
		{
			icon = UiIcons.Bag,
			title = "CRAFT ANY DIVINE",
			line = "YOU PICK  •  RANDOM GRADE",
			color = COLORS.GoldLight,
		},
	}
	local width = 1 / #steps
	local titles: { TextLabel }, lines: { TextLabel } = {}, {}
	for index, step in steps do
		local x = (index - 1) * width
		local icon = SuperheroTheme.icon(
			`Icon{index}`,
			step.icon,
			UDim2.fromScale(x + 0.012, 0.1),
			UDim2.fromScale(0.06, 0.8),
			bar
		)
		icon.ZIndex = 8
		local title = SuperheroTheme.text(
			`Title{index}`,
			`{index}. {step.title}`,
			step.color,
			UDim2.fromScale(x + 0.068, 0.12),
			UDim2.fromScale(width - 0.095, 0.4),
			bar,
			{ align = LEFT, strokeThickness = 1.6, zIndex = 8 }
		)
		local line = SuperheroTheme.text(
			`Line{index}`,
			step.line,
			COLORS.OffWhite,
			UDim2.fromScale(x + 0.068, 0.56),
			UDim2.fromScale(width - 0.095, 0.32),
			bar,
			{ align = LEFT, strokeThickness = 1.2, zIndex = 8 }
		)
		table.insert(titles, title)
		table.insert(lines, line)
		if index == 2 then
			menu.stepSeeds = line
		end
		if index < #steps then
			SuperheroTheme.text(
				`Arrow{index}`,
				">",
				COLORS.Gold,
				UDim2.fromScale(x + width - 0.024, 0.2),
				UDim2.fromScale(0.024, 0.6),
				bar,
				{ strokeThickness = 2, zIndex = 8 }
			)
		end
	end
	sameSize(menu, titles)
	sameSize(menu, lines)
end

local function buildCard(menu: CelestialCrafting, boss: Boss, gearId: string, parent: Frame): (TextLabel, TextLabel)
	local rows = math.ceil(#BossRushDefinitions.BOSSES / COLUMNS)
	local column = (boss.number - 1) % COLUMNS
	local row = (boss.number - 1) // COLUMNS
	local width, height = 1 / COLUMNS, 1 / rows

	local button = Instance.new("TextButton")
	button.Name = `Divine{boss.number}`
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = BASE_COLORS.Inset
	button.BorderSizePixel = 0
	button.Position = UDim2.fromScale((column + 0.05) * width, (row + 0.03) * height)
	button.Size = UDim2.fromScale(width * 0.9, height * 0.93)
	button.ZIndex = 9
	button.Parent = parent
	SuperheroTheme.corner(button, 4)
	local rim = SuperheroTheme.stroke(button, COLORS.Ink, 1.8)

	local holder =
		CelestialTheme.box("Art", UDim2.fromScale(0.5, 0.04), UDim2.fromScale(0.9, 0.5), button, 10, COLORS.Ink)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = holder
	CelestialTheme.showOnCard(CelestialTheme.rarityCard(holder, 10, 0.06), gearId)

	local name = SuperheroTheme.text(
		"Boss",
		boss.name,
		COLORS.OffWhite,
		UDim2.fromScale(0.03, 0.53),
		UDim2.fromScale(0.94, 0.15),
		button,
		{ strokeThickness = 1.6, zIndex = 11 }
	)
	local slot = SuperheroTheme.text(
		"Slot",
		string.upper(GearDefinitions[gearId].slot),
		COLORS.CyanLight,
		UDim2.fromScale(0.03, 0.685),
		UDim2.fromScale(0.94, 0.12),
		button,
		{ strokeThickness = 1.2, zIndex = 11 }
	)
	local owned = CelestialTheme.box(
		"Owned",
		UDim2.fromScale(0.08, 0.83),
		UDim2.fromScale(0.84, 0.13),
		button,
		12,
		BASE_COLORS.EmeraldDeep
	)
	local ownedLabel = SuperheroTheme.text(
		"Label",
		"OWNED",
		COLORS.White,
		UDim2.fromScale(0.04, 0.04),
		UDim2.fromScale(0.92, 0.92),
		owned,
		{ strokeThickness = 1.2, zIndex = 13 }
	)

	button.MouseEnter:Connect(function()
		SoundPlayer.play("ui_hover")
	end)
	button.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		pick(menu, boss.number)
	end)
	table.insert(menu.cards, {
		number = boss.number,
		gearId = gearId,
		rim = rim,
		name = name,
		owned = owned,
		ownedLabel = ownedLabel,
	})
	return name, slot
end

local function buildPicker(menu: CelestialCrafting, content: Frame)
	local _, plate =
		CelestialTheme.plate("Picker", UDim2.fromScale(0, 0.172), UDim2.fromScale(0.478, 0.828), content, 6)
	SuperheroTheme.text(
		"Header",
		"PICK A DIVINE",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.01),
		UDim2.fromScale(0.94, 0.08),
		plate,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0.005, 0.1)
	grid.Size = UDim2.fromScale(0.99, 0.9)
	grid.ZIndex = 8
	grid.Parent = plate
	menu.cards = {}
	local names: { TextLabel }, slots: { TextLabel } = {}, {}
	for _, boss in BossRushDefinitions.BOSSES do
		local gearId = BossRushRules.divine(boss)
		if gearId then
			local name, slot = buildCard(menu, boss, gearId, grid)
			table.insert(names, name)
			table.insert(slots, slot)
		end
	end
	sameSize(menu, names)
	sameSize(menu, slots)
end

-- A dark box of wrapped text on the picked Divine's plate.
local function detailBox(name: string, y: number, height: number, color: Color3, max: number, parent: Frame): TextLabel
	local holder =
		CelestialTheme.box(name, UDim2.fromScale(0.015, y), UDim2.fromScale(0.97, height), parent, 8, BASE_COLORS.Inset)
	SuperheroTheme.stroke(holder, COLORS.Ink, 1.8)
	local label = CelestialTheme.wrapped(
		SuperheroTheme.text(
			"Text",
			"",
			color,
			UDim2.fromScale(0.02, 0.07),
			UDim2.fromScale(0.96, 0.86),
			holder,
			{ align = LEFT, strokeThickness = 1.1, zIndex = 9 }
		),
		max
	)
	label.RichText = true
	return label
end

local function buildDetails(menu: CelestialCrafting, content: Frame)
	local _, plate =
		CelestialTheme.plate("Details", UDim2.fromScale(0.49, 0.172), UDim2.fromScale(0.51, 0.828), content, 6)

	local holder =
		CelestialTheme.box("Art", UDim2.fromScale(0.015, 0.015), UDim2.fromScale(0.2, 0.22), plate, 8, COLORS.Ink)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = holder
	menu.icon = CelestialTheme.rarityCard(holder, 8, 0.06)

	menu.badge = SuperheroTheme.rarityBadge({
		name = "Badge",
		position = UDim2.fromScale(0.225, 0.02),
		size = UDim2.fromScale(0.34, 0.07),
		parent = plate,
		zIndex = 8,
	})
	menu.source = SuperheroTheme.text(
		"Source",
		"",
		COLORS.AstralBright,
		UDim2.fromScale(0.585, 0.022),
		UDim2.fromScale(0.4, 0.062),
		plate,
		{ align = LEFT, strokeThickness = 1.4, zIndex = 8 }
	)
	menu.name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.225, 0.11),
		UDim2.fromScale(0.76, 0.115),
		plate,
		{ align = LEFT, strokeThickness = 2.2, zIndex = 8 }
	)

	menu.stats = detailBox("Stats", 0.255, 0.075, COLORS.EmeraldLight, 18, plate)
	menu.passive = detailBox("Passive", 0.345, 0.17, COLORS.OffWhite, 17, plate)
	menu.passive.TextYAlignment = Enum.TextYAlignment.Top
	menu.ability = detailBox("Ability", 0.53, 0.19, COLORS.AmberLight, 17, plate)
	menu.ability.TextYAlignment = Enum.TextYAlignment.Top
	StatusTip.attach(menu.passive)
	StatusTip.attach(menu.ability)

	-- The seeds as sockets, dark until earned.
	menu.sockets = {}
	local gap = 0.01
	local width = (0.455 - gap * (NEED - 1)) / NEED
	for index = 1, NEED do
		local slot = CelestialTheme.box(
			`Socket{index}`,
			UDim2.fromScale(0.015 + (index - 1) * (width + gap), 0.738),
			UDim2.fromScale(width, 0.108),
			plate,
			8,
			BASE_COLORS.Track
		)
		local rim = SuperheroTheme.stroke(slot, COLORS.AstralBorder, 1.8)
		local seed = CelestialTheme.seedCrystal(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.86), slot, 9)
		seed.AnchorPoint = Vector2.new(0.5, 0.5)
		table.insert(menu.sockets, { rim = rim, seed = seed })
	end
	menu.seedCount = SuperheroTheme.text(
		"SeedCount",
		"",
		COLORS.AstralBright,
		UDim2.fromScale(0.49, 0.735),
		UDim2.fromScale(0.495, 0.062),
		plate,
		{ align = LEFT, strokeThickness = 1.6, zIndex = 8 }
	)
	menu.seedLine = SuperheroTheme.text(
		"SeedLine",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.49, 0.8),
		UDim2.fromScale(0.495, 0.048),
		plate,
		{ align = LEFT, strokeThickness = 1.2, zIndex = 8 }
	)

	menu.craft = SuperheroTheme.arcadeButton({
		name = "Craft",
		text = "",
		position = UDim2.fromScale(0.015, 0.865),
		size = UDim2.fromScale(0.97, 0.13),
		parent = plate,
		palette = CelestialTheme.LOCKED_PALETTE,
		zIndex = 9,
	})
	menu.craft.root.Activated:Connect(function()
		askToCraft(menu)
	end)
end

function CelestialCrafting.create(layer: Frame, callbacks: Callbacks): CelestialCrafting
	local modal = SuperheroTheme.modal({
		name = "CelestialCrafting",
		title = "CELESTIAL CRAFTING",
		parent = layer,
		size = UDim2.fromScale(0.92, 0.87),
		showBack = true,
	})
	CelestialTheme.dressModal(modal)
	local menu = {
		callbacks = callbacks,
		layer = layer,
		modal = modal,
		view = nil,
		selected = 1,
		waiting = false,
		ask = 0,
		notice = nil,
		noticeVersion = 0,
		dismiss = nil,
	} :: any
	buildSteps(menu, modal.content)
	buildPicker(menu, modal.content)
	buildDetails(menu, modal.content)

	local function close()
		if not modal.shade.Visible then
			return
		end
		CelestialCrafting.hide(menu)
		SoundPlayer.play("ui_modal_close")
		callbacks.onClose()
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(function()
			if not modal.shade.Visible then
				return
			end
			CelestialCrafting.hide(menu)
			SoundPlayer.play("ui_click")
			callbacks.onBack()
		end)
	end
	refresh(menu)
	return menu
end

-- Opens the window on boss `number`'s Divine, or on the one last picked.
function CelestialCrafting.open(menu: CelestialCrafting, number: number?)
	pick(menu, number or menu.selected)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Hides the window and any dialog over it, without telling anyone (onClose isn't called).
function CelestialCrafting.hide(menu: CelestialCrafting)
	closeDialog(menu)
	menu.modal.shade.Visible = false
end

function CelestialCrafting.isOpen(menu: CelestialCrafting): boolean
	return menu.modal.shade.Visible
end

function CelestialCrafting.setData(menu: CelestialCrafting, view: PlayerView)
	menu.view = view
	refreshCards(menu)
	refreshSeeds(menu)
end

-- The server crafted the piece: shows it with its grade. False if the window is closed.
function CelestialCrafting.crafted(menu: CelestialCrafting, gearId: string, quality: number): boolean
	menu.waiting = false
	refreshSeeds(menu)
	if not CelestialCrafting.isOpen(menu) then
		return false
	end
	closeDialog(menu)
	local function done()
		menu.dismiss = nil
	end
	menu.dismiss = ResultKit.dialog(menu.layer, "DIVINE CRAFTED!", function(body, modal)
		CelestialTheme.dressModal(modal)
		local at = UDim2.fromScale
		local _, art = ResultKit.tile(
			body,
			"Piece",
			at(0.03, 0.05),
			at(0.94, 0.38),
			"",
			"ADDED TO YOUR BAG",
			string.upper(GearDefinitions[gearId].name),
			COLORS.EmeraldLight
		)
		MenuKit.showGear(art, gearId)
		ResultKit.tile(
			body,
			"Grade",
			at(0.2, 0.48),
			at(0.6, 0.24),
			UiIcons.CelestialSeed,
			"GRADE",
			GearStats.grade(quality),
			COLORS.GoldLight
		)
	end, { { label = "DONE", palette = CelestialTheme.START_PALETTE, go = done } }, done)
	return true
end

-- The server wouldn't craft: says why on the seed line. False if the window is closed.
function CelestialCrafting.refused(menu: CelestialCrafting, reason: string): boolean
	menu.waiting = false
	menu.notice = reason
	menu.noticeVersion += 1
	local version = menu.noticeVersion
	refreshSeeds(menu)
	task.delay(NOTICE, function()
		if menu.noticeVersion == version then
			menu.notice = nil
			refreshSeeds(menu)
		end
	end)
	return CelestialCrafting.isOpen(menu)
end

return CelestialCrafting
