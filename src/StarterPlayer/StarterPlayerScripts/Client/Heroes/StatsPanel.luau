--!strict
-- The STATS panel, opened from the ALL STATS button on a hero's details (HeroDetailView), like the
-- owner's prototype (2026-12-10). It shows every stat the hero fights with (HeroStats.sheet):
-- - the value, then "/ cap" in grey (green once the hero is there),
-- - the green +number: what gear and the pet add on top of the hero,
-- - the gold +number: how far past its cap a stat is (overcap, which gives ATK or HP instead).
-- HOW STATS WORK swaps the grid for the help: what the colors mean, overcap, and each stat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type Sheet = HeroStats.Sheet
type StatLine = HeroStats.StatLine

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

-- Over the hero's details, whose own pieces go up to ZIndex 14.
local PANEL_Z = 30
local ROWS = 6
local GREY = "#8c93ad"

local CYAN: SuperheroTheme.ButtonPalette = {
	top = COLORS.CyanLight,
	mid = COLORS.Cyan,
	deep = COLORS.Cobalt,
	text = COLORS.White,
	slice = SLICES.Buttons.Cyan,
}

-- The stats in the grid, left then right, row by row.
local CELLS: { { key: string, name: string, icon: string } } = {
	{ key = "hp", name = "HP", icon = UiIcons.Hp },
	{ key = "attack", name = "ATK", icon = UiIcons.Atk },
	{ key = "speed", name = "SPEED", icon = UiIcons.Speed },
	{ key = "critChance", name = "CRIT", icon = UiIcons.Crit },
	{ key = "critDamage", name = "CRIT DMG", icon = UiIcons.CritDmg },
	{ key = "energyGain", name = "ENERGY", icon = UiIcons.Power },
	{ key = "special", name = "SPECIAL", icon = UiIcons.Spark },
	{ key = "lifesteal", name = "LIFESTEAL", icon = UiIcons.Hp },
	{ key = "defense", name = "DEFENSE", icon = UiIcons.Roles.Tank },
	{ key = "dodge", name = "DODGE", icon = UiIcons.Speed },
	{ key = "grade", name = "GRADE", icon = UiIcons.Star },
	{ key = "power", name = "POWER", icon = UiIcons.Power },
}

-- The help, one box each. Gold for the rules, green for the bonus, white for the stats.
local HELP: { { text: string, color: Color3 } } = {
	{
		text = "THE GREY NUMBER AFTER A STAT (LIKE / 60%) IS THE MOST THAT STAT CAN REACH. IT TURNS GREEN ONCE YOU ARE THERE.",
		color = COLORS.GoldLight,
	},
	{
		text = "THE GREEN +NUMBER IS WHAT GEAR, YOUR PET AND A TEAM-UP ADD ON TOP OF THE HERO.",
		color = COLORS.EmeraldLight,
	},
	{
		text = "OVERCAP: A STAT PAST ITS CAP ISN'T WASTED. THE GOLD +NUMBER IS HOW FAR OVER IT IS. EVERY 10% OVER GIVES +1% ATK (CRIT, CRIT DMG, SPEED, ENERGY) OR +1% HP (LIFESTEAL, DEFENSE, DODGE), UP TO +10% EACH.",
		color = COLORS.GoldLight,
	},
	{ text = "HP: HOW MUCH DAMAGE THE HERO CAN TAKE.", color = COLORS.White },
	{ text = "ATK: HOW HARD ITS ATTACKS AND ULTIMATES HIT.", color = COLORS.White },
	{ text = "SPEED: ATTACKS PER SECOND. FASTER ATTACKS ALSO CHARGE THE ULTIMATE FASTER.", color = COLORS.White },
	{ text = "CRIT: THE CHANCE AN ATTACK IS A CRITICAL HIT.", color = COLORS.White },
	{ text = "CRIT DMG: HOW HARD A CRITICAL HIT HITS (150% IS 1.5 TIMES).", color = COLORS.White },
	{ text = "ENERGY: HOW MUCH FASTER THE ULTIMATE CHARGES.", color = COLORS.White },
	{ text = "SPECIAL: HOW HARD THE ULTIMATE HITS (100% IS NORMAL).", color = COLORS.White },
	{ text = "LIFESTEAL: THE SHARE OF THE DAMAGE IT DEALS THAT HEALS IT.", color = COLORS.White },
	{ text = "DEFENSE: HOW MUCH LESS DAMAGE IT TAKES.", color = COLORS.White },
	{ text = "DODGE: THE CHANCE AN ENEMY'S ATTACK MISSES IT.", color = COLORS.White },
	{ text = "GRADE: +1 FOR EACH DUPLICATE RECRUITED, UP TO +5. EACH RAISES HP AND ATK.", color = COLORS.White },
}

type Cell = {
	value: TextLabel,
	bonus: TextLabel,
	over: TextLabel,
}

export type StatsPanel = {
	modal: SuperheroTheme.Modal,
	heroLabel: TextLabel,
	helpButton: SuperheroTheme.ArcadeButton,
	grid: Frame,
	help: ScrollingFrame,
	overLabel: TextLabel,
	cells: { [string]: Cell },
	showingHelp: boolean,
}

local StatsPanel = {}

local function percent(share: number): string
	return `{string.format("%g", math.round(share * 1000) / 10)}%`
end

local function buildCell(parent: Frame, index: number, name: string, icon: string): Cell
	local column = (index - 1) % 2
	local row = (index - 1) // 2
	local cell = Instance.new("Frame")
	cell.Name = name
	cell.BackgroundColor3 = COLORS.Inset
	cell.BackgroundTransparency = 0.15
	cell.BorderSizePixel = 0
	cell.Position = UDim2.fromScale(column * 0.505, row / ROWS)
	cell.Size = UDim2.new(0.495, 0, 1 / ROWS, -6)
	cell.ZIndex = 6
	cell.Parent = parent
	SuperheroTheme.stroke(cell, COLORS.Ink, 1.6)

	local image = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.02, 0.5), UDim2.fromScale(0.12, 0.7), cell, true)
	image.AnchorPoint = Vector2.new(0, 0.5)
	image.ZIndex = 7
	SuperheroTheme.text(
		"Name",
		name,
		COLORS.OffWhite,
		UDim2.fromScale(0.12, 0.26),
		UDim2.fromScale(0.28, 0.48),
		cell,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local value = SuperheroTheme.text(
		"Value",
		"",
		COLORS.White,
		UDim2.fromScale(0.44, 0.22),
		UDim2.fromScale(0.34, 0.56),
		cell,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 7 }
	)
	value.RichText = true
	local bonus = SuperheroTheme.text(
		"Bonus",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.8, 0.1),
		UDim2.fromScale(0.18, 0.42),
		cell,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 7 }
	)
	local over = SuperheroTheme.text(
		"Over",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.8, 0.5),
		UDim2.fromScale(0.18, 0.42),
		cell,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 7 }
	)
	return { value = value, bonus = bonus, over = over }
end

-- "20% / 60%" with the cap grey, or green once the stat is there.
local function withCap(text: string, capText: string, reached: boolean): string
	local color = if reached then `#{COLORS.EmeraldLight:ToHex()}` else GREY
	return `{text} <font color="{color}">/ {capText}</font>`
end

local function showLine(cell: Cell, line: StatLine, format: (number) -> string, prefix: string?)
	local text = (prefix or "") .. format(line.value)
	local cap = line.cap
	cell.value.Text = if cap then withCap(text, format(cap), line.value >= cap - 1e-6) else text
	cell.bonus.Text = if line.bonus > 1e-6 then `+{format(line.bonus)}` else ""
	cell.over.Text = if line.over > 1e-6 then `+{format(line.over)}` else ""
end

local function buildHelp(parent: Frame): ScrollingFrame
	local help = Instance.new("ScrollingFrame")
	help.Name = "Help"
	help.BackgroundTransparency = 1
	help.BorderSizePixel = 0
	help.Position = UDim2.fromScale(0, 0.1)
	help.Size = UDim2.fromScale(1, 0.9)
	help.ScrollingDirection = Enum.ScrollingDirection.Y
	help.ScrollBarThickness = 8
	help.ScrollBarImageColor3 = COLORS.Gold
	help.AutomaticCanvasSize = Enum.AutomaticSize.Y
	help.CanvasSize = UDim2.new()
	help.Visible = false
	help.ZIndex = 6
	help.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = help
	for index, entry in HELP do
		local box = Instance.new("TextLabel")
		box.Name = `Help{index}`
		box.LayoutOrder = index
		box.AutomaticSize = Enum.AutomaticSize.Y
		box.Size = UDim2.new(1, -14, 0, 0)
		box.BackgroundColor3 = COLORS.PlateTop
		box.BorderSizePixel = 0
		box.Font = Enum.Font.Arcade
		box.TextSize = 22
		box.TextWrapped = true
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.TextColor3 = entry.color
		box.Text = entry.text
		box.ZIndex = 7
		box.Parent = help
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 14)
		padding.PaddingRight = UDim.new(0, 14)
		padding.PaddingTop = UDim.new(0, 10)
		padding.PaddingBottom = UDim.new(0, 10)
		padding.Parent = box
		SuperheroTheme.stroke(box, COLORS.Ink, 1.6)
	end
	return help
end

local function setHelp(panel: StatsPanel, showing: boolean)
	panel.showingHelp = showing
	panel.grid.Visible = not showing
	panel.overLabel.Visible = not showing
	panel.help.Visible = showing
	panel.helpButton.setText(if showing then "BACK TO STATS" else "HOW STATS WORK")
end

-- Builds the panel (hidden) inside `parent`, the hero's details, over everything else in them.
function StatsPanel.create(parent: GuiObject): StatsPanel
	local modal = SuperheroTheme.modal({
		name = "StatsPanel",
		title = "STATS",
		parent = parent,
		size = UDim2.fromScale(0.78, 0.8),
	})
	modal.shade.ZIndex = PANEL_Z
	local content = modal.content

	local heroLabel = SuperheroTheme.text(
		"Hero",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.005),
		UDim2.fromScale(0.6, 0.07),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	local helpButton = SuperheroTheme.arcadeButton({
		name = "HelpButton",
		text = "HOW STATS WORK",
		position = UDim2.fromScale(0.68, 0),
		size = UDim2.fromScale(0.32, 0.08),
		parent = content,
		palette = CYAN,
		zIndex = 7,
	})

	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0, 0.1)
	grid.Size = UDim2.fromScale(1, 0.8)
	grid.ZIndex = 6
	grid.Parent = content
	local cells: { [string]: Cell } = {}
	for index, entry in CELLS do
		cells[entry.key] = buildCell(grid, index, entry.name, entry.icon)
	end

	local overLabel = SuperheroTheme.text(
		"Overcap",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0.92),
		UDim2.fromScale(1, 0.07),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)

	local help = buildHelp(content)

	local panel: StatsPanel = {
		modal = modal,
		heroLabel = heroLabel,
		helpButton = helpButton,
		grid = grid,
		help = help,
		overLabel = overLabel,
		cells = cells,
		showingHelp = false,
	}

	helpButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_tab")
		setHelp(panel, not panel.showingHelp)
	end)
	modal.closeButton.root.Activated:Connect(function()
		StatsPanel.close(panel)
	end)
	modal.shade.Activated:Connect(function()
		StatsPanel.close(panel)
	end)
	return panel
end

-- Shows `heroId`'s sheet (HeroStats.sheet, with its gear and the pet) and its grade, under its
-- ascended name if `ascended`.
function StatsPanel.show(
	panel: StatsPanel,
	heroId: string,
	sheet: Sheet,
	grade: number,
	power: number,
	ascended: boolean?
)
	panel.heroLabel.Text = string.upper(HeroStats.displayName(heroId, ascended))
	local cells = panel.cells

	cells.hp.value.Text = SuperheroTheme.withCommas(sheet.maxHp)
	cells.hp.bonus.Text = if sheet.hpBonus > 0 then `+{SuperheroTheme.withCommas(sheet.hpBonus)}` else ""
	cells.hp.over.Text = ""
	cells.attack.value.Text = SuperheroTheme.withCommas(sheet.attack)
	cells.attack.bonus.Text = if sheet.attackBonus > 0 then `+{SuperheroTheme.withCommas(sheet.attackBonus)}` else ""
	cells.attack.over.Text = ""

	-- Speed in attacks a second; its bonus and overcap as shares of the hero's own speed.
	local speed = sheet.speed
	local speedCap = speed.cap or speed.value
	local speedText = string.format("%.2f", speed.value)
	cells.speed.value.Text = withCap(speedText, string.format("%.2f", speedCap), speed.value >= speedCap - 1e-6)
	cells.speed.bonus.Text = if speed.bonus > 1e-6 then `+{percent(speed.bonus / speed.base)}` else ""
	cells.speed.over.Text = if speed.over > 1e-6 then `+{percent(speed.over / speed.base)}` else ""

	showLine(cells.critChance, sheet.critChance, percent)
	showLine(cells.critDamage, sheet.critDamage, percent)
	showLine(cells.energyGain, sheet.energyGain, percent, "+")
	showLine(cells.special, sheet.special, percent)
	showLine(cells.lifesteal, sheet.lifesteal, percent)
	showLine(cells.defense, sheet.defense, percent)
	showLine(cells.dodge, sheet.dodge, percent)

	local cap = SummonConfig.MAX_GRADE
	cells.grade.value.Text = if grade >= cap then `+{grade} / +{cap}` else withCap(`+{grade}`, `+{cap}`, false)
	SuperheroTheme.styleHeroGrade(cells.grade.value, grade)
	cells.grade.bonus.Text = ""
	cells.grade.over.Text = ""
	cells.power.value.Text = SuperheroTheme.withCommas(power)
	cells.power.bonus.Text = ""
	cells.power.over.Text = ""

	panel.overLabel.Text = `THIS HERO'S OVERCAP:   +{percent(sheet.overAttack)} ATK    +{percent(sheet.overHp)} HP`
end

function StatsPanel.open(panel: StatsPanel)
	setHelp(panel, false)
	panel.modal.shade.Visible = true
	panel.modal.panelScale.Scale = 0.92
	TweenService:Create(panel.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function StatsPanel.close(panel: StatsPanel)
	if panel.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	panel.modal.shade.Visible = false
end

function StatsPanel.isOpen(panel: StatsPanel): boolean
	return panel.modal.shade.Visible
end

return StatsPanel
