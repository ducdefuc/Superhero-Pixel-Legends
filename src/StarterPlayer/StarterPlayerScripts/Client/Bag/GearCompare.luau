--!strict
-- The BAG's compare screen, after EQUIP and CHOOSE HERO (owner, 2026-12-10): what the hero wears
-- in the piece's slot now next to the new piece, how the hero's stats change, and EQUIP (REPLACE
-- when it swaps a piece out). Its back arrow goes back to CHOOSE HERO.
-- The stats count the hero's gear, emblem and the equipped pet, as the hero details do.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local BagArt = require(script.Parent.BagArt)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type GearSave = GearTypes.GearSave
type Sheet = HeroStats.Sheet
type Bonus = GearTypes.Bonus

local COLORS = SuperheroTheme.COLORS
local GRADE_COLORS = MenuKit.GRADE_COLORS
local SLICES = UiIcons.Slices

local SLOT_WORDS: { [string]: string } = { Weapon = "WEAPON", Armor = "ARMOR", Accessory = "ACCESSORY" }
-- Up to this many stat rows take one wide column; more take two.
local COLUMN_ROWS = 4

local GOLD: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}
local SLATE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

local function percent(value: number): string
	return `{string.format("%g", math.round(value * 1000) / 10)}%`
end

-- The hero's stats the compare can show. The first four always show; the rest when they change.
-- `whole` rows are counts (HP, attack), rounded as the hero details round them.
type StatRow = { name: string, get: (sheet: Sheet) -> number, show: (value: number) -> string, whole: boolean? }
local STAT_ROWS: { StatRow } = {
	{
		name = "HEALTH",
		get = function(sheet)
			return sheet.maxHp
		end,
		show = SuperheroTheme.withCommas,
		whole = true,
	},
	{
		name = "ATTACK",
		get = function(sheet)
			return sheet.attack
		end,
		show = SuperheroTheme.withCommas,
		whole = true,
	},
	{
		name = "ATK SPEED",
		get = function(sheet)
			return sheet.speed.value
		end,
		show = function(value)
			return `{string.format("%.2f", value)}/S`
		end,
	},
	{
		name = "CRIT RATE",
		get = function(sheet)
			return sheet.critChance.value
		end,
		show = percent,
	},
	{
		name = "CRIT DMG",
		get = function(sheet)
			return sheet.critDamage.value
		end,
		show = percent,
	},
	{
		name = "DEFENSE",
		get = function(sheet)
			return sheet.defense.value
		end,
		show = percent,
	},
	{
		name = "DODGE",
		get = function(sheet)
			return sheet.dodge.value
		end,
		show = percent,
	},
	{
		name = "LIFESTEAL",
		get = function(sheet)
			return sheet.lifesteal.value
		end,
		show = percent,
	},
	{
		name = "ENERGY GAIN",
		get = function(sheet)
			return sheet.energyGain.value
		end,
		show = percent,
	},
	{
		name = "SPECIAL",
		get = function(sheet)
			return sheet.special.value
		end,
		show = percent,
	},
}
local ALWAYS_SHOWN = 4

export type Callbacks = {
	onBack: () -> (),
	onClose: () -> (),
	onEquip: (pieceId: number, heroId: string) -> (),
}

type Card = {
	frame: Frame,
	glow: Frame,
	picture: BagArt.Picture,
	gradeBadge: Frame,
	gradeText: TextLabel,
	name: TextLabel,
	info: TextLabel,
	stats: TextLabel,
	empty: TextLabel,
}

export type GearCompare = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	portrait: ImageLabel,
	heroName: TextLabel,
	heroInfo: TextLabel,
	power: TextLabel,
	now: Card,
	new: Card,
	rows: { TextLabel },
	note: TextLabel,
	equipButton: SuperheroTheme.ArcadeButton,
	view: PlayerView?,
	piece: GearSave?,
	heroId: string?,
	-- Waiting for the server's answer to EQUIP.
	busy: boolean,
}

local GearCompare = {}

-- What the hero's gear, emblem, the equipped pet and its team-up add, with `gear` as what everyone
-- wears.
local function bonusOf(view: PlayerView, gear: { GearSave }, heroId: string): Bonus
	local petPassive = nil
	for _, pet in view.pets do
		if pet.id == view.equippedPet then
			petPassive = PetStats.passive(pet.petId, pet.quality, pet.stars)
		end
	end
	local hero = view.heroes[heroId]
	local bondLevel = if hero then hero.bondLevel else nil
	local skin = if hero then hero.skin else nil
	return HeroStats.addBonuses(
		EmblemStats.heroBonus(gear, view.emblems, heroId, bondLevel, skin) :: any,
		petPassive :: any,
		TeamUps.bonus(view.team, heroId)
	)
end

-- Everyone's gear once `piece` is on `heroId`: what the hero wore in that slot goes back in the bag.
local function gearAfter(gear: { GearSave }, piece: GearSave, heroId: string): { GearSave }
	local slot = GearDefinitions[piece.gearId].slot
	local after: { GearSave } = {}
	for _, other in gear do
		local copy = table.clone(other)
		local definition = GearDefinitions[copy.gearId]
		if copy.id == piece.id then
			copy.hero = heroId
		elseif copy.hero == heroId and definition and definition.slot == slot then
			copy.hero = ""
		end
		table.insert(after, copy)
	end
	return after
end

local function buildCard(name: string, title: string, position: UDim2, parent: Instance): Card
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = COLORS.White
	frame.BorderSizePixel = 0
	frame.Position = position
	frame.Size = UDim2.fromScale(0.42, 0.5)
	frame.ZIndex = 6
	frame.Parent = parent
	SuperheroTheme.corner(frame, 4)
	SuperheroTheme.gradient(frame, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(frame, COLORS.SteelDeep, 2)

	SuperheroTheme.text(
		"Title",
		title,
		COLORS.Gold,
		UDim2.fromScale(0.05, 0.03),
		UDim2.fromScale(0.9, 0.09),
		frame,
		{ strokeThickness = 1.6, zIndex = 7 }
	)
	local stage, glow = BagArt.stage("Stage", UDim2.fromScale(0.05, 0.14), UDim2.fromScale(0.9, 0.42), frame, 7)
	local picture = BagArt.buildPicture(stage, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.8, 0.8), 8)

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.03, 0.06)
	gradeBadge.Size = UDim2.fromScale(0.24, 0.24)
	gradeBadge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	gradeBadge.BorderSizePixel = 0
	gradeBadge.ZIndex = 9
	gradeBadge.Parent = stage
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.6)
	local gradeText = SuperheroTheme.text(
		"Letter",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.6, zIndex = 10 }
	)

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.59),
		UDim2.fromScale(0.9, 0.09),
		frame,
		{ strokeThickness = 1.8, zIndex = 7 }
	)
	local info = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.69),
		UDim2.fromScale(0.9, 0.065),
		frame,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	info.RichText = true
	local stats = SuperheroTheme.text(
		"Stats",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.08, 0.78),
		UDim2.fromScale(0.84, 0.19),
		frame,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	stats.TextScaled = false
	stats.TextWrapped = true
	stats.TextYAlignment = Enum.TextYAlignment.Top

	local empty = SuperheroTheme.text(
		"Empty",
		"NOTHING IN THIS SLOT",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.66),
		UDim2.fromScale(0.84, 0.12),
		frame,
		{ strokeThickness = 1.6, zIndex = 7 }
	)
	empty.TextWrapped = true

	return {
		frame = frame,
		glow = glow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		name = nameLabel,
		info = info,
		stats = stats,
		empty = empty,
	}
end

local function showCard(card: Card, piece: GearSave?)
	local definition = if piece then GearDefinitions[piece.gearId] else nil
	card.empty.Visible = piece == nil
	card.gradeBadge.Visible = piece ~= nil
	card.glow.Visible = piece ~= nil
	if piece == nil or definition == nil then
		BagArt.showGear(card.picture, nil)
		card.name.Text = ""
		card.info.Text = ""
		card.stats.Text = ""
		return
	end
	local grade = GearStats.grade(piece.quality)
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	BagArt.showGear(card.picture, piece.gearId)
	card.glow.BackgroundColor3 = rarityColor
	card.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	card.gradeText.Text = grade
	card.name.Text = GearStats.title(piece)
	card.info.Text =
		`<font color="#{rarityColor:ToHex()}">{string.upper(definition.rarity)}</font>   GRADE <font color="#{GRADE_COLORS[grade]:ToHex()}">{grade}</font>`
	-- Three lines fit: more stats than that go two to a line.
	local lines = GearStats.describePiece(piece)
	if #lines > 3 then
		local pairs = {}
		for index = 1, #lines, 2 do
			table.insert(pairs, table.concat(lines, "   ", index, math.min(index + 1, #lines)))
		end
		lines = pairs
	end
	card.stats.Text = table.concat(lines, "\n")
end

-- "1,200 > 1,260 (+60)", the new number green when it's more and red when it's less; just the
-- number when the change is too small to show.
local function change(before: number, after: number, show: (number) -> string, whole: boolean): string
	local was, now = show(before), show(after)
	if was == now then
		return was
	end
	local color = if after > before then COLORS.EmeraldLight else COLORS.CrimsonLight
	local sign = if after > before then "+" else "-"
	local amount = if whole
		then SuperheroTheme.withCommas(math.abs(math.round(after) - math.round(before)))
		else (string.gsub(show(math.abs(after - before)), "/S$", ""))
	return `{was} > <font color="#{color:ToHex()}">{now} ({sign}{amount})</font>`
end

local function refresh(compare: GearCompare)
	local view = compare.view
	local piece = compare.piece
	local heroId = compare.heroId
	if view == nil or piece == nil or heroId == nil then
		return
	end
	local hero = view.heroes[heroId]
	local definition = GearDefinitions[piece.gearId]
	if hero == nil or definition == nil then
		return
	end
	local slot = definition.slot
	local wearing = GearStats.worn(view.gear, heroId)[slot]
	local already = wearing ~= nil and wearing.id == piece.id

	-- The hero.
	MenuKit.showArt(compare.portrait, heroId, true, false, hero.skin)
	compare.heroName.Text = BagArt.heroName(heroId)
	compare.heroInfo.Text = `LV {hero.level}   {SLOT_WORDS[slot] or ""} SLOT`

	-- The pieces.
	showCard(compare.now, wearing)
	showCard(compare.new, piece)

	-- The stats, before and after.
	local before = bonusOf(view, view.gear, heroId)
	local after = if already then before else bonusOf(view, gearAfter(view.gear, piece, heroId), heroId)
	local sheetBefore = HeroStats.sheet(heroId, hero.level, hero.grade, before, hero.ascended)
	local sheetAfter = HeroStats.sheet(heroId, hero.level, hero.grade, after, hero.ascended)
	local powerBefore = HeroStats.power(heroId, hero.level, hero.grade, before, hero.ascended)
	local powerAfter = HeroStats.power(heroId, hero.level, hero.grade, after, hero.ascended)
	compare.power.Text = `POWER {change(powerBefore, powerAfter, SuperheroTheme.withCommas, true)}`

	local lines: { string } = {}
	for index, row in STAT_ROWS do
		local a, b = row.get(sheetBefore), row.get(sheetAfter)
		if index <= ALWAYS_SHOWN or row.show(a) ~= row.show(b) then
			local text = change(a, b, row.show, row.whole == true)
			table.insert(lines, `<font color="#{COLORS.Muted:ToHex()}">{row.name}</font>  {text}`)
		end
	end
	-- One column across the box when the rows fit in it, two when there are more. Two pieces with six
	-- stats each can change all ten, and then the two columns have five closer rows.
	local wide = #lines <= COLUMN_ROWS
	local deep = math.max(COLUMN_ROWS, math.ceil(#lines / 2))
	local pitch = 0.88 / deep
	for index, label in compare.rows do
		local column = if wide then 0 else (index - 1) // deep
		local line = (index - 1) % deep
		label.Position = UDim2.fromScale(0.02 + column * 0.5, 0.07 + line * pitch)
		label.Size = UDim2.fromScale(if wide then 0.96 else 0.47, pitch * 0.82)
		label.TextScaled = not wide
		label.Text = lines[index] or ""
	end

	-- What happens, and the button.
	local notes: { string } = {}
	if already then
		table.insert(notes, `{BagArt.heroName(heroId)} WEARS IT ALREADY`)
	else
		if piece.hero ~= "" and HeroDefinitions[piece.hero] then
			table.insert(notes, `TAKES IT OFF {BagArt.heroName(piece.hero)}`)
		end
		if wearing then
			table.insert(notes, `THEIR OLD {SLOT_WORDS[slot] or "PIECE"} GOES IN THE BAG`)
		end
	end
	compare.note.Text = table.concat(notes, "\n")
	if compare.busy then
		compare.equipButton.setText("...")
		compare.equipButton.setPalette(SLATE)
	elseif already then
		compare.equipButton.setText("WORN")
		compare.equipButton.setPalette(SLATE)
	else
		compare.equipButton.setText(if wearing then "REPLACE" else "EQUIP")
		compare.equipButton.setPalette(GOLD)
	end
end

function GearCompare.create(menuLayer: Frame, callbacks: Callbacks): GearCompare
	local modal = SuperheroTheme.modal({
		name = "CompareGear",
		title = "EQUIP",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
		showBack = true,
	})
	local content = modal.content

	-- Top: the hero and its power.
	local banner = Instance.new("Frame")
	banner.Name = "Hero"
	banner.BackgroundColor3 = COLORS.Track
	banner.BackgroundTransparency = 0.2
	banner.BorderSizePixel = 0
	banner.Size = UDim2.fromScale(1, 0.17)
	banner.ZIndex = 6
	banner.Parent = content
	SuperheroTheme.corner(banner, 3)
	SuperheroTheme.stroke(banner, COLORS.Steel, 1.8)
	local portrait =
		MenuKit.portrait("Portrait", UDim2.fromScale(0.008, 0.08), UDim2.fromScale(0.84, 0.84), banner, true)
	portrait.SizeConstraint = Enum.SizeConstraint.RelativeYY
	portrait.ZIndex = 7
	local heroName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.11, 0.12),
		UDim2.fromScale(0.4, 0.42),
		banner,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	local heroInfo = SuperheroTheme.text(
		"Info",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.11, 0.6),
		UDim2.fromScale(0.4, 0.26),
		banner,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local power = SuperheroTheme.text(
		"Power",
		"",
		COLORS.White,
		UDim2.fromScale(0.5, 0.28),
		UDim2.fromScale(0.48, 0.42),
		banner,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 7 }
	)
	power.RichText = true

	-- Middle: what it wears now, and the new piece.
	local now = buildCard("Now", "NOW WEARING", UDim2.fromScale(0.03, 0.2), content)
	local new = buildCard("New", "NEW", UDim2.fromScale(0.55, 0.2), content)
	SuperheroTheme.text(
		"Arrow",
		">",
		COLORS.GoldLight,
		UDim2.fromScale(0.45, 0.38),
		UDim2.fromScale(0.1, 0.12),
		content,
		{ strokeThickness = 2.4, zIndex = 7 }
	)

	-- Bottom: the stats, and EQUIP.
	local statsBox = Instance.new("Frame")
	statsBox.Name = "Stats"
	statsBox.BackgroundColor3 = COLORS.Track
	statsBox.BackgroundTransparency = 0.2
	statsBox.BorderSizePixel = 0
	statsBox.Position = UDim2.fromScale(0, 0.73)
	statsBox.Size = UDim2.fromScale(0.7, 0.27)
	statsBox.ZIndex = 6
	statsBox.Parent = content
	SuperheroTheme.corner(statsBox, 3)
	SuperheroTheme.stroke(statsBox, COLORS.Steel, 1.8)
	local rows: { TextLabel } = {}
	-- A label for every stat; `refresh` places the ones it shows.
	for index = 1, #STAT_ROWS do
		local label = SuperheroTheme.text(
			`Row{index}`,
			"",
			COLORS.White,
			UDim2.fromScale(0.02, 0.07),
			UDim2.fromScale(0.96, 0.18),
			statsBox,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
		)
		label.RichText = true
		label.TextScaled = false
		label.TextWrapped = false
		table.insert(rows, label)
	end
	-- The rows and the cards' stats share one text size, set from the window's height.
	local function fitText()
		local height = content.AbsoluteSize.Y / BagArt.scaleAbove(content)
		for _, label in rows do
			label.TextSize = math.max(8, math.floor(height * 0.27 * 0.18 * 0.9))
		end
		for _, card in { now, new } do
			card.stats.TextSize = math.max(8, math.floor(height * 0.5 * 0.065 * 0.95))
		end
	end
	content:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitText)
	fitText()

	local note = SuperheroTheme.text(
		"Note",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.72, 0.73),
		UDim2.fromScale(0.28, 0.1),
		content,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	note.TextWrapped = true
	local equipButton = SuperheroTheme.arcadeButton({
		name = "Equip",
		text = "EQUIP",
		position = UDim2.fromScale(0.73, 0.85),
		size = UDim2.fromScale(0.26, 0.14),
		parent = content,
		palette = GOLD,
		zIndex = 7,
	})

	local compare: GearCompare = {
		callbacks = callbacks,
		modal = modal,
		portrait = portrait,
		heroName = heroName,
		heroInfo = heroInfo,
		power = power,
		now = now,
		new = new,
		rows = rows,
		note = note,
		equipButton = equipButton,
		view = nil,
		piece = nil,
		heroId = nil,
		busy = false,
	}

	equipButton.root.Activated:Connect(function()
		local view = compare.view
		local piece = compare.piece
		local heroId = compare.heroId
		if compare.busy or view == nil or piece == nil or heroId == nil then
			return
		end
		if piece.hero == heroId then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_click")
		compare.busy = true
		refresh(compare)
		callbacks.onEquip(piece.id, heroId)
	end)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(callbacks.onBack)
	end
	modal.closeButton.root.Activated:Connect(callbacks.onClose)
	modal.shade.Activated:Connect(callbacks.onClose)

	return compare
end

-- Shows `piece` going on `heroId`.
function GearCompare.show(compare: GearCompare, piece: GearSave, heroId: string, view: PlayerView)
	compare.piece = piece
	compare.heroId = heroId
	compare.view = view
	compare.busy = false
	refresh(compare)
end

-- New numbers: `piece` is the same piece as it is now (nil once it's gone).
function GearCompare.setData(compare: GearCompare, view: PlayerView, piece: GearSave?)
	compare.view = view
	if piece then
		compare.piece = piece
	end
	refresh(compare)
end

-- The server said no: EQUIP can be pressed again.
function GearCompare.refused(compare: GearCompare)
	compare.busy = false
	refresh(compare)
end

return GearCompare
