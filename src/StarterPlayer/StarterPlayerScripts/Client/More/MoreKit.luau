--!strict
-- The pieces the MORE menu's pages are built from (MoreMenu, RewardsPage, SettingsPage): its
-- buttons, tab bars, scrolling lists, list rows and reward strips, on SuperheroTheme's Comic-Tech
-- Arcade kit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

export type ButtonColor = "Green" | "Gold" | "Cobalt" | "Slate" | "Blue" | "Red" | "Purple" | "Stone"

export type TabBar = {
	root: Frame,
	buttons: { SuperheroTheme.ArcadeButton },
	select: (index: number) -> (),
	-- Shows or hides the red dot on a tab's corner (something in it can be claimed).
	setNotify: (index: number, visible: boolean) -> (),
}

export type List = {
	frame: ScrollingFrame,
	-- Sizes every row to the list's width (call after adding or removing rows).
	layout: () -> (),
}

local MoreKit = {}

-- By the names these pages use: Blue is the light blue of a small action, Cobalt an unchosen tab's.
MoreKit.PALETTES = {
	Green = SuperheroTheme.BUTTONS.Green,
	Gold = SuperheroTheme.BUTTONS.Gold,
	Cobalt = SuperheroTheme.BUTTONS.Cobalt,
	Slate = SuperheroTheme.BUTTONS.Slate,
	Blue = SuperheroTheme.BUTTONS.Cyan,
	Red = SuperheroTheme.BUTTONS.Red,
	Purple = SuperheroTheme.BUTTONS.Purple,
	Stone = SuperheroTheme.BUTTONS.Stone,
} :: { [string]: SuperheroTheme.ButtonPalette }

-- The picture each counter or measure shows with (quests and achievements).
MoreKit.MEASURE_ICONS = {
	waves = UiIcons.Play,
	bestWave = UiIcons.Play,
	bossWaves = UiIcons.Boss,
	enemies = UiIcons.Atk,
	summons = UiIcons.Summon,
	hatches = UiIcons.Pets.EggIcon,
	storyWins = UiIcons.Star,
	stars = UiIcons.Star,
	powerUps = UiIcons.Hammer,
	reforges = UiIcons.Flame,
	crafts = UiIcons.Forge,
	emblemRolls = UiIcons.Emblem,
	rushBosses = UiIcons.Boss,
	rushBest = UiIcons.Boss,
	dailyClaims = UiIcons.Check,
	level = UiIcons.Power,
	heroes = UiIcons.Heroes,
	bestGrade = UiIcons.Star,
	maxBonds = UiIcons.Bond,
	ultimates = UiIcons.Spark,
	hardWins = UiIcons.Boss,
	fuses = UiIcons.PetsNav,
	divineCrafts = UiIcons.Forge,
	seeds = UiIcons.CelestialSeed,
	secretEmblems = UiIcons.Emblem,
	chaptersNormal = UiIcons.Star,
	chaptersHard = UiIcons.Star,
	chaptersNightmare = UiIcons.Star,
	actTwoNormal = UiIcons.Star,
	actTwoHard = UiIcons.Star,
	actTwoNightmare = UiIcons.Star,
	actThreeNormal = UiIcons.Star,
	actThreeHard = UiIcons.Star,
	actThreeNightmare = UiIcons.Star,
	actOneStars = UiIcons.Star,
	actTwoStars = UiIcons.Star,
	actThreeStars = UiIcons.Star,
	mythicHeroes = UiIcons.Heroes,
	secretHeroes = UiIcons.SecretStar,
	divineHeroes = UiIcons.DivineStar,
	mythicGrade = UiIcons.Star,
	mythicGear = UiIcons.Hammer,
	secretGear = UiIcons.Hammer,
	divineGear = UiIcons.Hammer,
	mythicPets = UiIcons.PetsNav,
	secretPets = UiIcons.PetsNav,
	mythicCrafts = UiIcons.MythicToken,
	ascended = UiIcons.DivineStar,
	ascendedMythic = UiIcons.DivineStar,
	raidsWon = UiIcons.Boss,
	raidWins = UiIcons.Boss,
	raidBosses = UiIcons.Boss,
	raidTop = UiIcons.Boss,
	originBosses = UiIcons.Origins.Cosmic,
	originTop = UiIcons.Origins.Cosmic,
	originWins = UiIcons.Origins.Cosmic,
	worldBosses = UiIcons.WorldBossBags.CosmicLootBag,
	worldBossKills = UiIcons.WorldBossBags.CosmicLootBag,
	lootBags = UiIcons.WorldBossBags.CosmicLootBag,
} :: { [string]: string }

-- One part of a reward: its picture, its short amount and its name.
export type RewardPart = { icon: string, amount: string, name: string }

-- A reward's parts in a fixed order (Lucky Recruits first, then gems).
function MoreKit.rewardParts(reward: RewardsConfig.Reward): { RewardPart }
	local parts: { RewardPart } = {}
	local function add(value: number?, icon: string, name: string, plural: string)
		if value and value > 0 then
			table.insert(parts, {
				icon = icon,
				amount = if name == "GEMS" or name == "ORE" then SuperheroTheme.withCommas(value) else `x{value}`,
				name = if value == 1 then name else plural,
			})
		end
	end
	add(reward.luckyRecruits, UiIcons.LuckyRecruit, "LUCKY RECRUIT", "LUCKY RECRUITS")
	add(reward.gems, UiIcons.Gem, "GEMS", "GEMS")
	add(reward.eggs, UiIcons.Pets.EggIcon, "EGG", "EGGS")
	add(reward.large, UiIcons.Scrolls.large, "LARGE SCROLL", "LARGE SCROLLS")
	add(reward.medium, UiIcons.Scrolls.medium, "MEDIUM SCROLL", "MEDIUM SCROLLS")
	add(reward.small, UiIcons.Scrolls.small, "SMALL SCROLL", "SMALL SCROLLS")
	add(reward.emblemTokens, UiIcons.Emblem, "EMBLEM TOKEN", "EMBLEM TOKENS")
	add(reward.mythicTokens, UiIcons.MythicToken, "MYTHIC TOKEN", "MYTHIC TOKENS")
	add(reward.ore, UiIcons.Ore, "ORE", "ORE")
	return parts
end

-- A reward in words: "+500 GEMS  +2 EGGS".
function MoreKit.rewardText(reward: RewardsConfig.Reward): string
	local words = {}
	for _, part in MoreKit.rewardParts(reward) do
		local amount = part.amount:gsub("^x", "")
		table.insert(words, `+{amount} {part.name}`)
	end
	return table.concat(words, "  ")
end

-- Seconds as "3H 05M" (or "4M 10S" under an hour).
function MoreKit.duration(seconds: number): string
	local total = math.max(math.floor(seconds), 0)
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	if hours > 0 then
		return string.format("%dH %02dM", hours, minutes)
	end
	return string.format("%dM %02dS", minutes, total % 60)
end

function MoreKit.frame(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number?): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundTransparency = 1
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = zIndex or 6
	made.Parent = parent
	return made
end

-- A plate: a dark beveled box with an ink-and-steel outline.
function MoreKit.plate(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number?): (Frame, UIStroke)
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = COLORS.White
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = zIndex or 6
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	SuperheroTheme.gradient(made, COLORS.PlateTop, COLORS.PlateBottom, 90)
	local stroke = SuperheroTheme.stroke(made, COLORS.Steel, 2)
	return made, stroke
end

-- A card: a plate in the hero cards' metal trim (its "Bevel"; MoreKit.trim restyles it).
function MoreKit.card(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number?): (Frame, UIStroke)
	local made, stroke = MoreKit.plate(name, position, size, parent, zIndex)
	SuperheroTheme.cardBevel(made, SLICES.Raid.Steel, made.ZIndex + 1, 0.32)
	return made, stroke
end

-- A plate's trim: gold where it's picked or ready to claim, steel otherwise, with an optional tint.
function MoreKit.trim(plate: Frame, gold: boolean, tint: Color3?)
	local trim = plate:FindFirstChild("Bevel")
	if trim and trim:IsA("ImageLabel") then
		SuperheroTheme.setTrim(trim, gold, tint)
	end
end

function MoreKit.button(
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	color: ButtonColor,
	zIndex: number?
): SuperheroTheme.ArcadeButton
	return SuperheroTheme.arcadeButton({
		name = name,
		text = text,
		position = position,
		size = size,
		parent = parent,
		palette = MoreKit.PALETTES[color],
		zIndex = zIndex or 8,
	})
end

-- A row of tab buttons across `size`; the selected one is gold, the others dark blue or `idle`. `onSelect` gets
-- the tab's index.
function MoreKit.tabBar(
	parent: Instance,
	labels: { string },
	position: UDim2,
	size: UDim2,
	onSelect: (index: number) -> (),
	idle: ButtonColor?
): TabBar
	local idleColor: ButtonColor = idle or "Cobalt"
	local root = MoreKit.frame("Tabs", position, size, parent, 7)
	local buttons: { SuperheroTheme.ArcadeButton } = {}
	local dots: { ImageLabel } = {}
	local gap = 0.012
	local width = (1 - gap * (#labels - 1)) / #labels
	local function choose(index: number)
		for other, button in buttons do
			button.setPalette(MoreKit.PALETTES[if other == index then "Gold" else idleColor])
		end
	end
	for index, text in labels do
		local button = MoreKit.button(
			`Tab{index}`,
			text,
			UDim2.fromScale((index - 1) * (width + gap), 0),
			UDim2.fromScale(width, 1),
			root,
			idleColor,
			8
		)
		button.root.Activated:Connect(function()
			choose(index)
			onSelect(index)
		end)
		table.insert(buttons, button)
		-- The game's red dot, on the tab's left corner like the UPGRADE cards': a menu's X covers the
		-- last tab's right one.
		local dot = SuperheroTheme.icon(
			"NotifyDot",
			UiIcons.NotifyBadge,
			UDim2.fromOffset(4, 4),
			UDim2.fromOffset(16, 16),
			button.root,
			true
		)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Visible = false
		dot.ZIndex = 12
		table.insert(dots, dot)
	end
	local function setNotify(index: number, visible: boolean)
		local dot = dots[index]
		if dot then
			dot.Visible = visible
		end
	end
	return { root = root, buttons = buttons, select = choose, setNotify = setNotify }
end

-- A scrolling list whose rows are stacked by a UIListLayout and sized by `layout`: each row as tall
-- as `rowRatio` of the list's width (between `minHeight` and `maxHeight` pixels before `scale`), times
-- its "Rows" attribute (1 if unset; a category header sets less).
function MoreKit.list(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	scale: UIScale,
	rowRatio: number,
	minHeight: number,
	maxHeight: number
): List
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "List"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = position
	frame.Size = size
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.ScrollBarThickness = 6
	frame.ScrollBarImageColor3 = COLORS.Gold
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.CanvasSize = UDim2.new()
	frame.ZIndex = 6
	frame.Parent = parent
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 2)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 2)
	padding.Parent = frame
	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 4)
	listLayout.Parent = frame

	local function layout()
		local width = (frame.AbsoluteSize.X / math.max(scale.Scale, 0.01)) - frame.ScrollBarThickness - 6
		if width <= 0 then
			return
		end
		local height = math.clamp(math.floor(width * rowRatio), minHeight, maxHeight)
		listLayout.Padding = UDim.new(0, math.max(3, math.floor(height * 0.08)))
		for _, child in frame:GetChildren() do
			if child:IsA("GuiObject") then
				local rows = child:GetAttribute("Rows")
				local share = if typeof(rows) == "number" then rows else 1
				child.Size = UDim2.fromOffset(width, math.floor(height * share))
			end
		end
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	return { frame = frame, layout = layout }
end

-- A category header in a list: its name on the left and a count on the right.
function MoreKit.header(list: List, name: string, order: number): TextLabel
	local root = MoreKit.frame(`Header{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6)
	root.LayoutOrder = order
	root:SetAttribute("Rows", 0.55)
	SuperheroTheme.text(
		"Name",
		name,
		COLORS.Gold,
		UDim2.fromScale(0.005, 0.12),
		UDim2.fromScale(0.6, 0.8),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)
	return SuperheroTheme.text(
		"Count",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.6, 0.2),
		UDim2.fromScale(0.38, 0.65),
		root,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)
end

-- A row of a reward's parts, left to right, each its picture and amount. Four or more stand in two rows.
function MoreKit.rewardStrip(parent: Instance, reward: RewardsConfig.Reward, position: UDim2, size: UDim2): Frame
	local strip = MoreKit.frame("Reward", position, size, parent, 8)
	local parts = MoreKit.rewardParts(reward)
	local stacked = #parts > 3
	local share = 1 / math.max(if stacked then math.ceil(#parts / 2) else #parts, 2)
	if stacked then
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromScale(share - 0.03, 0.5)
		grid.CellPadding = UDim2.fromScale(0.03, 0)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = strip
	else
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0.03, 0)
		layout.Parent = strip
	end
	for index, part in parts do
		local item = MoreKit.frame(`Part{index}`, UDim2.new(), UDim2.fromScale(share - 0.03, 1), strip, 8)
		item.LayoutOrder = index
		local iconHeight = if stacked then 0.94 else 0.62
		local icon =
			SuperheroTheme.icon("Icon", part.icon, UDim2.fromScale(0, 0.5), UDim2.fromScale(1, iconHeight), item)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.ZIndex = 9
		SuperheroTheme.text(
			"Amount",
			part.amount,
			COLORS.OffWhite,
			UDim2.fromScale(0.36, if stacked then 0.1 else 0.26),
			UDim2.fromScale(0.64, if stacked then 0.8 else 0.48),
			item,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
		)
	end
	return strip
end

export type ProgressRow = {
	root: Frame,
	stroke: UIStroke,
	meter: SuperheroTheme.Meter,
	claim: SuperheroTheme.ArcadeButton,
	check: ImageLabel,
	percent: TextLabel,
	-- Shows `progress` of `goal`, and whether it's claimed.
	set: (progress: number, goal: number, claimed: boolean) -> (),
}

-- A quest or achievement row: its picture, its text, a progress meter, its reward and, on the right,
-- CLAIM (reached), a check (claimed) or how far along it is. `onClaim` runs on CLAIM.
function MoreKit.progressRow(
	list: List,
	order: number,
	icon: string,
	text: string,
	reward: RewardsConfig.Reward,
	onClaim: () -> ()
): ProgressRow
	local root, stroke = MoreKit.card(`Row{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6)
	root.LayoutOrder = order
	local picture = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.012, 0.5), UDim2.fromScale(0.09, 0.7), root)
	picture.AnchorPoint = Vector2.new(0, 0.5)
	picture.ZIndex = 8
	SuperheroTheme.text(
		"Text",
		text,
		COLORS.White,
		UDim2.fromScale(0.085, 0.1),
		UDim2.fromScale(0.45, 0.38),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
	)
	local meter = SuperheroTheme.meter({
		name = "Meter",
		position = UDim2.fromScale(0.085, 0.56),
		size = UDim2.fromScale(0.43, 0.3),
		parent = root,
		fillLight = COLORS.CyanLight,
		fillMain = COLORS.CobaltDeep,
		text = "0 / 0",
		zIndex = 8,
	})
	MoreKit.rewardStrip(root, reward, UDim2.fromScale(0.54, 0.14), UDim2.fromScale(0.27, 0.72))
	local claim =
		MoreKit.button("Claim", "CLAIM", UDim2.fromScale(0.83, 0.16), UDim2.fromScale(0.155, 0.68), root, "Green", 9)
	claim.root.Activated:Connect(onClaim)
	local check =
		SuperheroTheme.icon("Check", UiIcons.Check, UDim2.fromScale(0.905, 0.5), UDim2.fromScale(0.1, 0.62), root)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	check.ZIndex = 9
	local percent = SuperheroTheme.text(
		"Percent",
		"0%",
		COLORS.Muted,
		UDim2.fromScale(0.83, 0.25),
		UDim2.fromScale(0.155, 0.5),
		root,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	local function set(progress: number, goal: number, claimed: boolean)
		local done = progress >= goal
		meter.setValue(progress / math.max(goal, 1))
		if meter.label then
			meter.label.Text = `{SuperheroTheme.withCommas(progress)} / {SuperheroTheme.withCommas(goal)}`
		end
		if done then
			meter.setFillColor(COLORS.EmeraldLight, COLORS.EmeraldDeep)
		else
			meter.setFillColor(COLORS.CyanLight, COLORS.CobaltDeep)
		end
		claim.root.Visible = done and not claimed
		check.Visible = claimed
		percent.Visible = not done
		percent.Text = `{math.floor(progress / math.max(goal, 1) * 100)}%`
		stroke.Color = if done and not claimed then COLORS.Gold else COLORS.Steel
		MoreKit.trim(root, done and not claimed, if claimed then COLORS.EmeraldLight else nil)
		root.BackgroundTransparency = if claimed then 0.35 else 0
	end

	return {
		root = root,
		stroke = stroke,
		meter = meter,
		claim = claim,
		check = check,
		percent = percent,
		set = set,
	}
end

return MoreKit
