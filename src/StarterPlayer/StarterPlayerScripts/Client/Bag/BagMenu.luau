--!strict
-- The BAG, opened from the left rail's BAG tile: everything the player owns that isn't a hero or a
-- pet. The owner asked (2026-12-10) for the tabs ALL, EGGS, SCROLLS, GEAR and MISC, then for USE on
-- items and EQUIP on gear.
-- - Left: a search box, rarest first, and a grid. Items that stack (BagItems: eggs, scrolls, emblem
--   tokens) are one tile each with how many you have, shown only when you have some; gear is one
--   tile a piece, with its grade and who wears it.
-- - Right: the chosen tile's details: its picture, name, rarity and kind, what it does (a piece's
--   stats), where it's found, how many you have (or who wears the piece), and its button:
--   - USE on an egg hatches one (the PETS hatch reveal);
--   - USE on a scroll or an emblem token, and EQUIP on gear, open CHOOSE HERO (HeroChooser): a
--     scroll's XP goes to the hero picked there, an emblem token opens EMBLEMS on it, and gear goes
--     on to the compare screen (GearCompare), whose EQUIP puts it on;
--   - OPEN on ore or a chapter's crafting material opens Heroes > UPGRADE > GEAR on REFORGE, or on
--     CRAFT with that chapter's pieces (owner, 2026-12-11).
-- - The GEAR tab's AUTO SELL opens the AUTO SELL screen: the rarity-by-grade grid (AutoSellGrid) of
--   story drops sold the moment they drop (owner, 2026-12-11: "auto sell should ... be in bag").
-- Back arrows go one screen back; X closes the BAG. Items without art yet show a letter on their
-- rarity's color.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BagItems = require(ReplicatedStorage.Features.Bag.BagItems)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local AutoSellGrid = require(script.Parent.Parent.Gear.AutoSellGrid)
local BagArt = require(script.Parent.BagArt)
local GearCompare = require(script.Parent.GearCompare)
local HeroChooser = require(script.Parent.HeroChooser)

type PlayerView = PlayerDataTypes.PlayerView
type Tab = BagItems.Tab
type TabName = "All" | Tab
type Entry = BagArt.Entry
type Picture = BagArt.Picture
-- The BAG's screens: the BAG itself, CHOOSE HERO, the gear compare and AUTO SELL. One shows at a time.
type Screen = "Bag" | "Choose" | "Compare" | "AutoSell"

local COLORS = SuperheroTheme.COLORS
local GRADE_COLORS = MenuKit.GRADE_COLORS

-- The grid: tiles across, the gap between them in pixels, and a tile's width over its height.
local GRID_COLUMNS = 5
local GRID_GAP = 8
local TILE_ASPECT = 0.82
-- The details' paragraphs' text size, as a share of the details panel's height.
local PARAGRAPH_SIZE = 0.038

local TABS: { { key: TabName, title: string } } = {
	{ key = "All", title = "ALL" },
	{ key = "Eggs", title = "EGGS" },
	{ key = "Scrolls", title = "SCROLLS" },
	{ key = "Gear", title = "GEAR" },
	{ key = "Misc", title = "MISC" },
}
-- Within a rarity, the ALL tab lists the tabs' things in this order.
local TAB_ORDER: { [string]: number } = { Eggs = 1, Scrolls = 2, Gear = 3, Misc = 4 }
local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local SLOT_WORDS: { [string]: string } = { Weapon = "WEAPON", Armor = "ARMOR", Accessory = "ACCESSORY" }

local TAB_ACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
}
local TAB_IDLE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(78, 134, 242),
	mid = COLORS.Cobalt,
	deep = COLORS.CobaltDeep,
	text = COLORS.OffWhite,
}
local ACTION: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Gold,
}
local ACTION_OFF: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = UiIcons.Slices.Buttons.Slate,
}

export type Callbacks = {
	-- The BAG closed: the battle picks up new levels and gear (SetTeam).
	onClose: () -> (),
	-- USE on an egg: hatch one. petsAnswered passes the server's answer back.
	onHatch: () -> (),
	-- USE on a scroll: one `kind` scroll's XP to the hero.
	onUseScroll: (heroId: string, kind: string) -> (),
	-- EQUIP on the compare screen. gearAnswered passes the server's answer back.
	onEquip: (pieceId: number, heroId: string) -> (),
	-- USE on an emblem token, then a hero: open EMBLEMS on it (the BAG hides; resume shows it again).
	onEmblems: (heroId: string) -> (),
	-- OPEN on ore or a crafting material: open GEAR on `tab` (and `act`'s `chapter`'s pieces) (the BAG
	-- hides; resume shows it again).
	onGear: (tab: "Reforge" | "Craft", act: number?, chapter: number?) -> (),
	-- AUTO SELL's ticked boxes changed: every ticked box. autoSellAnswered passes the answer back.
	onAutoSell: (keys: { string }) -> (),
}

type Tile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	count: TextLabel,
	wornBy: TextLabel,
	rarity: string,
	rarityColor: Color3,
	-- A piece's grade badge and letter (a reforge can change them).
	gradeBadge: Frame?,
	gradeLetter: TextLabel?,
}

type Details = {
	filled: Frame,
	empty: TextLabel,
	glow: Frame,
	picture: Picture,
	gradeBadge: Frame,
	gradeText: TextLabel,
	name: TextLabel,
	info: TextLabel,
	aboutTitle: TextLabel,
	about: TextLabel,
	found: TextLabel,
	owned: TextLabel,
	action: SuperheroTheme.ArcadeButton,
	paragraphs: { TextLabel },
	body: Frame,
}

export type BagMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	tabs: { [TabName]: SuperheroTheme.ArcadeButton },
	tab: TabName,
	search: TextBox,
	countLabel: TextLabel,
	list: ScrollingFrame,
	grid: UIGridLayout,
	listEmpty: TextLabel,
	tiles: { [string]: Tile },
	details: Details,
	chooser: HeroChooser.HeroChooser,
	compare: GearCompare.GearCompare,
	-- AUTO SELL: the GEAR tab's button, its screen and grid, and the changes sent and not answered
	-- yet (the grid waits for them all, so quick taps don't flicker back).
	sortLabel: TextLabel,
	autoSellButton: SuperheroTheme.ArcadeButton,
	autoSellModal: SuperheroTheme.Modal,
	autoSell: AutoSellGrid.AutoSellGrid,
	autoSellPending: number,
	view: PlayerView?,
	-- The chosen tile's key.
	selected: string?,
	-- The screen showing (nil while the BAG is closed), and the one `resume` goes back to.
	screen: Screen?,
	resumeScreen: Screen,
	-- The entry CHOOSE HERO and the compare screen are for.
	using: Entry?,
	-- Waiting for the server: a hatch, or an EQUIP.
	hatching: boolean,
	equipping: boolean,
}

local BagMenu = {}

-- Everything to show, rarest first: within a rarity eggs, scrolls, gear then the rest, gear by
-- grade, then by name.
local function entries(view: PlayerView): { Entry }
	local list: { Entry } = {}
	for _, item in BagItems do
		local count = item.count(view)
		if count > 0 then
			table.insert(list, {
				key = `item:{item.id}`,
				name = item.name,
				rarity = item.rarity,
				tab = item.tab,
				item = item,
				piece = nil,
				count = count,
			})
		end
	end
	for _, piece in view.gear do
		local definition = GearDefinitions[piece.gearId]
		if definition then
			table.insert(list, {
				key = `gear:{piece.id}`,
				name = definition.name,
				rarity = definition.rarity,
				tab = "Gear",
				item = nil,
				piece = piece,
				count = 1,
			})
		end
	end
	local function grade(entry: Entry): number
		local piece = entry.piece
		return if piece then GRADE_RANK[GearStats.grade(piece.quality)] else 0
	end
	table.sort(list, function(a: Entry, b: Entry): boolean
		local aRarity = MenuKit.RARITY_RANK[a.rarity] or 0
		local bRarity = MenuKit.RARITY_RANK[b.rarity] or 0
		if aRarity ~= bRarity then
			return aRarity > bRarity
		end
		if a.tab ~= b.tab then
			return TAB_ORDER[a.tab] < TAB_ORDER[b.tab]
		end
		if grade(a) ~= grade(b) then
			return grade(a) > grade(b)
		end
		-- Crafting materials in story order.
		local aChapter = if a.item then a.item.chapter else nil
		local bChapter = if b.item then b.item.chapter else nil
		if aChapter and bChapter and aChapter ~= bChapter then
			return aChapter < bChapter
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		local aPiece, bPiece = a.piece, b.piece
		if aPiece and bPiece and aPiece.quality ~= bPiece.quality then
			return aPiece.quality > bPiece.quality
		end
		return a.key < b.key
	end)
	return list
end

-- The entries the current tab and search show.
local function shown(menu: BagMenu, all: { Entry }): { Entry }
	local query = string.lower(menu.search.Text)
	local list = {}
	for _, entry in all do
		local inTab = menu.tab == "All" or entry.tab == menu.tab
		local matches = query == "" or string.find(string.lower(entry.name), query, 1, true) ~= nil
		if inTab and matches then
			table.insert(list, entry)
		end
	end
	return list
end

local function buildTile(entry: Entry, list: ScrollingFrame): Tile
	local rarityColor = COLORS.Rarity[entry.rarity] or COLORS.Steel

	local button = Instance.new("TextButton")
	button.Name = entry.key
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.ZIndex = 6
	button.Parent = list
	SuperheroTheme.corner(button, 4)
	local rimGradient = SuperheroTheme.gradient(button, COLORS.White, COLORS.White, 90)
	local rimStroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 7
	plate.Parent = button
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.styleRarityPlate(plateGradient, entry.rarity)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	-- The rarity's light rising from the bottom of the tile.
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = rarityColor
	glow.BackgroundTransparency = 0.55
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate
	local glowFade = Instance.new("UIGradient")
	glowFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.95),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	glowFade.Rotation = 90
	glowFade.Parent = glow
	SuperheroTheme.styleRarityGlow(glow, entry.rarity, true)

	local picture = BagArt.buildPicture(plate, UDim2.fromScale(0.5, 0.37), UDim2.fromScale(0.68, 0.48), 8)
	BagArt.showEntry(picture, entry)

	-- Top left: a piece's grade.
	local piece = entry.piece
	local tileGrade: Frame? = nil
	local tileLetter: TextLabel? = nil
	if piece then
		local grade = GearStats.grade(piece.quality)
		local gradeBadge = Instance.new("Frame")
		tileGrade = gradeBadge
		gradeBadge.Name = "Grade"
		gradeBadge.Position = UDim2.fromScale(0.04, 0.03)
		gradeBadge.Size = UDim2.fromScale(0.26, 0.19)
		gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
		gradeBadge.BorderSizePixel = 0
		gradeBadge.ZIndex = 10
		gradeBadge.Parent = plate
		SuperheroTheme.corner(gradeBadge, 2)
		SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.4)
		tileLetter = SuperheroTheme.text(
			"Letter",
			grade,
			COLORS.White,
			UDim2.fromScale(0.05, 0.06),
			UDim2.fromScale(0.9, 0.88),
			gradeBadge,
			{ strokeThickness = 1.4, zIndex = 11 }
		)
	end

	-- How many (a stack), or who wears it (a piece).
	local count = SuperheroTheme.text(
		"Count",
		"",
		COLORS.White,
		UDim2.fromScale(0.3, 0.635),
		UDim2.fromScale(0.66, 0.14),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 10 }
	)
	local wornBy = SuperheroTheme.text(
		"WornBy",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.04, 0.66),
		UDim2.fromScale(0.92, 0.11),
		plate,
		{ strokeThickness = 1.3, zIndex = 10 }
	)
	SuperheroTheme.text(
		"Name",
		string.upper(entry.name),
		COLORS.White,
		UDim2.fromScale(0.04, 0.8),
		UDim2.fromScale(0.92, 0.15),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	return {
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		count = count,
		wornBy = wornBy,
		rarity = entry.rarity,
		rarityColor = rarityColor,
		gradeBadge = tileGrade,
		gradeLetter = tileLetter,
	}
end

local function styleTile(tile: Tile, entry: Entry, selected: boolean)
	local piece = entry.piece
	-- A piece shows its power-up level (+0 shows nothing); a stack, how many.
	tile.count.Text = if piece
		then (if piece.level > 0 then `+{piece.level}` else "")
		else `x{MenuKit.withCommas(entry.count)}`
	tile.count.TextColor3 = if piece then COLORS.GoldLight else COLORS.White
	local gradeBadge = tile.gradeBadge
	local gradeLetter = tile.gradeLetter
	if piece and gradeBadge and gradeLetter then
		local grade = GearStats.grade(piece.quality)
		gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
		gradeLetter.Text = grade
	end
	tile.wornBy.Text = if piece and piece.hero ~= "" then `ON {BagArt.heroName(piece.hero)}` else ""
	if selected then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	else
		SuperheroTheme.styleRarityRim(tile.rimGradient, tile.rarity)
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	end
end

-- The grid's cells fill the list's width: GRID_COLUMNS across.
local function sizeGrid(menu: BagMenu)
	local list = menu.list
	local scale = BagArt.scaleAbove(list)
	local width = list.AbsoluteSize.X / scale - list.ScrollBarThickness - GRID_GAP * (GRID_COLUMNS + 1)
	if width <= 0 then
		return
	end
	local cellW = math.floor(width / GRID_COLUMNS)
	menu.grid.CellSize = UDim2.fromOffset(cellW, math.floor(cellW / TILE_ASPECT))
end

local function sectionTitle(name: string, text: string, y: number, parent: Instance): TextLabel
	return SuperheroTheme.text(
		name,
		text,
		COLORS.Gold,
		UDim2.fromScale(0.06, y),
		UDim2.fromScale(0.88, 0.036),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
	)
end

-- A paragraph: wrapped, top-left, its text size set by fitParagraphs.
local function paragraph(name: string, y: number, height: number, color: Color3, parent: Instance): TextLabel
	local label = SuperheroTheme.text(
		name,
		"",
		color,
		UDim2.fromScale(0.06, y),
		UDim2.fromScale(0.88, height),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)
	label.TextScaled = false
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	return label
end

local function buildDetails(parent: Frame): Details
	local panel = SuperheroTheme.panel({
		name = "Details",
		position = UDim2.fromScale(0.635, 0.102),
		size = UDim2.fromScale(0.365, 0.898),
		parent = parent,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = COLORS.PlateTop,
		bodyBottom = COLORS.Inset,
		rimPixels = 3,
		rivets = true,
		zIndex = 6,
	})
	local body = panel.body

	local empty = SuperheroTheme.text(
		"Empty",
		"PICK SOMETHING TO SEE IT HERE",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.4),
		UDim2.fromScale(0.84, 0.12),
		body,
		{ strokeThickness = 1.6, zIndex = 8 }
	)
	empty.TextWrapped = true

	local filled = Instance.new("Frame")
	filled.Name = "Filled"
	filled.BackgroundTransparency = 1
	filled.Size = UDim2.fromScale(1, 1)
	filled.ZIndex = 7
	filled.Parent = body

	-- The picture on a comic backdrop lit in the rarity's color.
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = COLORS.Track
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromScale(0.04, 0.025)
	stage.Size = UDim2.fromScale(0.92, 0.25)
	stage.ClipsDescendants = true
	stage.ZIndex = 7
	stage.Parent = filled
	SuperheroTheme.corner(stage, 3)
	SuperheroTheme.stroke(stage, COLORS.Ink, 1.8)
	SuperheroTheme.addHalftoneStrip(stage, 14, true, 0.82)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.55)
	glow.Size = UDim2.fromScale(0.9, 0.9)
	glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glow.BackgroundColor3 = COLORS.Rarity.Rare
	glow.BackgroundTransparency = 0.45
	glow.BorderSizePixel = 0
	glow.ZIndex = 7
	glow.Parent = stage
	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(0.5, 0)
	glowCorner.Parent = glow
	local glowFade = Instance.new("UIGradient")
	glowFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	glowFade.Rotation = 90
	glowFade.Parent = glow

	local picture = BagArt.buildPicture(stage, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.8, 0.8), 8)

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.03, 0.05)
	gradeBadge.Size = UDim2.fromScale(0.14, 0.2)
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

	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.288),
		UDim2.fromScale(0.9, 0.052),
		filled,
		{ strokeThickness = 2, zIndex = 8 }
	)
	local info = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.346),
		UDim2.fromScale(0.9, 0.036),
		filled,
		{ strokeThickness = 1.4, zIndex = 8 }
	)
	info.RichText = true

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BackgroundColor3 = COLORS.Steel
	divider.BackgroundTransparency = 0.3
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromScale(0.06, 0.395)
	divider.Size = UDim2.new(0.88, 0, 0, 2)
	divider.ZIndex = 8
	divider.Parent = filled

	local aboutTitle = sectionTitle("AboutTitle", "ABOUT", 0.41, filled)
	local about = paragraph("About", 0.45, 0.16, COLORS.White, filled)
	sectionTitle("FoundTitle", "FOUND IN", 0.62, filled)
	local found = paragraph("Found", 0.66, 0.13, COLORS.OffWhite, filled)
	local owned = SuperheroTheme.text(
		"Owned",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.05, 0.8),
		UDim2.fromScale(0.9, 0.045),
		filled,
		{ strokeThickness = 1.6, zIndex = 8 }
	)
	-- USE, or EQUIP for gear.
	local action = SuperheroTheme.arcadeButton({
		name = "Action",
		text = "USE",
		position = UDim2.fromScale(0.1, 0.855),
		size = UDim2.fromScale(0.8, 0.115),
		parent = filled,
		palette = ACTION,
		zIndex = 8,
	})

	return {
		filled = filled,
		empty = empty,
		glow = glow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		name = name,
		info = info,
		aboutTitle = aboutTitle,
		about = about,
		found = found,
		owned = owned,
		action = action,
		paragraphs = { about, found },
		body = body,
	}
end

-- The paragraphs' text size: a share of the details panel's height, so long and short texts match.
local function fitParagraphs(details: Details)
	local height = details.body.AbsoluteSize.Y / BagArt.scaleAbove(details.body)
	local size = math.max(8, math.floor(height * PARAGRAPH_SIZE))
	for _, label in details.paragraphs do
		label.TextSize = size
	end
end

local function refreshDetails(menu: BagMenu, entry: Entry?)
	local details = menu.details
	if entry == nil then
		details.filled.Visible = false
		details.empty.Visible = true
		return
	end
	details.filled.Visible = true
	details.empty.Visible = false

	local rarityColor = COLORS.Rarity[entry.rarity] or COLORS.Steel
	local rarityWord = `<font color="#{rarityColor:ToHex()}">{string.upper(entry.rarity)}</font>`
	BagArt.showEntry(details.picture, entry)
	details.glow.BackgroundColor3 = rarityColor
	details.name.Text = if entry.piece then GearStats.title(entry.piece) else string.upper(entry.name)

	local piece = entry.piece
	local item = entry.item
	if piece then
		local definition = GearDefinitions[piece.gearId]
		local grade = GearStats.grade(piece.quality)
		details.gradeBadge.Visible = true
		details.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
		details.gradeText.Text = grade
		details.info.Text = table.concat({
			rarityWord,
			SLOT_WORDS[definition.slot] or "",
			`GRADE <font color="#{GRADE_COLORS[grade]:ToHex()}">{grade}</font>`,
		}, "   ")
		details.aboutTitle.Text = "STATS"
		details.about.Text = table.concat(GearStats.describePiece(piece), "\n")
		details.found.Text = if definition.act < 1
			then "Boss Rush's Celestials. POWER UP and REFORGE it in HEROES > UPGRADE > GEAR."
			else `Story chapter {definition.act}'s enemies. POWER UP, REFORGE and CRAFT it in HEROES > UPGRADE > GEAR.`
		details.owned.Text = if piece.hero ~= "" then `WORN BY {BagArt.heroName(piece.hero)}` else "IN THE BAG"
		details.action.setText("EQUIP")
		details.action.setPalette(ACTION)
	elseif item then
		details.gradeBadge.Visible = false
		details.info.Text = `{rarityWord}   {string.upper(item.tab)}`
		details.aboutTitle.Text = "ABOUT"
		details.about.Text = item.about
		details.found.Text = item.found
		details.owned.Text = `YOU HAVE {MenuKit.withCommas(entry.count)}`
		local waiting = item.use == "Hatch" and menu.hatching
		details.action.setText(if waiting then "..." elseif item.use == "Gear" then "OPEN" else "USE")
		details.action.setPalette(if waiting then ACTION_OFF else ACTION)
	end
end

-- The entry with this key in the player's things now (nil once it's gone).
local function findEntry(view: PlayerView, key: string): Entry?
	for _, entry in entries(view) do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

-- Shows one of the BAG's screens and hides the others (nil hides them all).
local function showScreen(menu: BagMenu, screen: Screen?)
	local modals: { [Screen]: SuperheroTheme.Modal } = {
		Bag = menu.modal,
		Choose = menu.chooser.modal,
		Compare = menu.compare.modal,
		AutoSell = menu.autoSellModal,
	}
	for name, modal in modals do
		local isShown = name == screen
		if isShown and not modal.shade.Visible then
			modal.panelScale.Scale = 0.92
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			SoundPlayer.play("ui_modal_open")
		end
		modal.shade.Visible = isShown
	end
	menu.screen = screen
end

local function refresh(menu: BagMenu)
	for key, btn in menu.tabs do
		btn.setPalette(if key == menu.tab then TAB_ACTIVE else TAB_IDLE)
	end
	-- The GEAR tab has AUTO SELL where the others say how they're sorted.
	local gearTab = menu.tab == "Gear"
	menu.autoSellButton.root.Visible = gearTab
	menu.sortLabel.Visible = not gearTab
	local view = menu.view
	if view == nil then
		return
	end

	local all = entries(view)
	local list = shown(menu, all)

	-- Tiles for new things, none for things gone.
	local present: { [string]: boolean } = {}
	for _, entry in all do
		present[entry.key] = true
		if menu.tiles[entry.key] == nil then
			local tile = buildTile(entry, menu.list)
			local key = entry.key
			tile.button.Activated:Connect(function()
				if menu.selected ~= key then
					SoundPlayer.play("ui_click")
				end
				menu.selected = key
				refresh(menu)
			end)
			menu.tiles[entry.key] = tile
		end
	end
	for key, tile in menu.tiles do
		if not present[key] then
			tile.button:Destroy()
			menu.tiles[key] = nil
		end
	end

	-- The chosen tile stays chosen while it's shown; otherwise the first one is.
	local chosen: Entry? = nil
	for _, entry in list do
		if entry.key == menu.selected then
			chosen = entry
		end
	end
	if chosen == nil then
		chosen = list[1]
		menu.selected = if chosen then chosen.key else nil
	end

	local visible: { [string]: number } = {}
	for index, entry in list do
		visible[entry.key] = index
	end
	for _, entry in all do
		local tile = menu.tiles[entry.key]
		local index = visible[entry.key]
		tile.button.Visible = index ~= nil
		tile.button.LayoutOrder = index or 0
		styleTile(tile, entry, entry.key == menu.selected)
	end
	menu.listEmpty.Visible = #list == 0
	menu.listEmpty.Text = if menu.search.Text ~= "" then "NOTHING MATCHES" else "NOTHING HERE YET"

	if menu.tab == "All" or menu.tab == "Gear" then
		menu.countLabel.Text = `GEAR {#view.gear} / {GearConfig.BAG}`
	else
		local total = 0
		for _, entry in list do
			total += entry.count
		end
		menu.countLabel.Text = `{MenuKit.withCommas(total)} IN ALL`
	end

	refreshDetails(menu, chosen)
end

function BagMenu.create(menuLayer: Frame, callbacks: Callbacks): BagMenu
	local modal = SuperheroTheme.modal({
		name = "Bag",
		title = "BAG",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
	})
	local content = modal.content

	local tabBar = Instance.new("Frame")
	tabBar.Name = "TabBar"
	tabBar.BackgroundTransparency = 1
	tabBar.Position = UDim2.fromScale(0, 0.004)
	tabBar.Size = UDim2.fromScale(1, 0.082)
	tabBar.ZIndex = 6
	tabBar.Parent = content
	local tabs: { [TabName]: SuperheroTheme.ArcadeButton } = {}
	local tabGap = 0.014
	local tabWidth = (1 - tabGap * (#TABS - 1)) / #TABS
	for index, def in TABS do
		tabs[def.key] = SuperheroTheme.arcadeButton({
			name = `{def.key}Tab`,
			text = def.title,
			position = UDim2.fromScale((index - 1) * (tabWidth + tabGap), 0),
			size = UDim2.fromScale(tabWidth, 1),
			parent = tabBar,
			palette = if def.key == "All" then TAB_ACTIVE else TAB_IDLE,
			zIndex = 6,
		})
	end

	-- Left: search, sort, the count and the grid.
	local left = Instance.new("Frame")
	left.Name = "Left"
	left.BackgroundTransparency = 1
	left.Position = UDim2.fromScale(0, 0.102)
	left.Size = UDim2.fromScale(0.62, 0.898)
	left.ZIndex = 5
	left.Parent = content

	local searchWrap = Instance.new("Frame")
	searchWrap.Name = "SearchWrap"
	searchWrap.BackgroundColor3 = COLORS.Track
	searchWrap.BorderSizePixel = 0
	searchWrap.Size = UDim2.fromScale(0.42, 0.075)
	searchWrap.ZIndex = 6
	searchWrap.Parent = left
	SuperheroTheme.corner(searchWrap, 3)
	SuperheroTheme.stroke(searchWrap, COLORS.Steel, 1.8)
	local search = Instance.new("TextBox")
	search.Name = "Search"
	search.BackgroundTransparency = 1
	search.Position = UDim2.fromScale(0.05, 0.12)
	search.Size = UDim2.fromScale(0.9, 0.76)
	search.Font = Enum.Font.Arcade
	search.Text = ""
	search.PlaceholderText = "SEARCH..."
	search.PlaceholderColor3 = COLORS.Muted
	search.TextColor3 = COLORS.White
	search.TextScaled = true
	search.ClearTextOnFocus = false
	search.TextXAlignment = Enum.TextXAlignment.Left
	search.ZIndex = 7
	search.Parent = searchWrap

	local sortLabel = SuperheroTheme.text(
		"Sort",
		"RAREST FIRST",
		COLORS.Muted,
		UDim2.fromScale(0.45, 0.018),
		UDim2.fromScale(0.25, 0.04),
		left,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 6 }
	)
	local autoSellButton = SuperheroTheme.arcadeButton({
		name = "AutoSell",
		text = "AUTO SELL",
		position = UDim2.fromScale(0.44, 0),
		size = UDim2.fromScale(0.27, 0.075),
		parent = left,
		palette = {
			top = COLORS.CrimsonLight,
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
			slice = UiIcons.Slices.Buttons.Crimson,
		},
		icon = UiIcons.Gem,
		zIndex = 6,
	})
	autoSellButton.root.Visible = false
	local countLabel = SuperheroTheme.text(
		"Count",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.7, 0.014),
		UDim2.fromScale(0.3, 0.048),
		left,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 6 }
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Grid"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0, 0.09)
	list.Size = UDim2.fromScale(1, 0.91)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 6
	list.Parent = left
	SuperheroTheme.corner(list, 3)
	SuperheroTheme.stroke(list, COLORS.Ink, 1.8)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, GRID_GAP)
	padding.PaddingBottom = UDim.new(0, GRID_GAP)
	padding.PaddingLeft = UDim.new(0, GRID_GAP)
	padding.PaddingRight = UDim.new(0, GRID_GAP)
	padding.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP)
	grid.Parent = list

	local listEmpty = SuperheroTheme.text(
		"Empty",
		"NOTHING HERE YET",
		COLORS.Muted,
		UDim2.fromScale(0.1, 0.4),
		UDim2.fromScale(0.8, 0.08),
		left,
		{ strokeThickness = 1.6, zIndex = 8 }
	)
	listEmpty.Visible = false

	local details = buildDetails(content)

	local menu: BagMenu
	local function backToBag()
		showScreen(menu, "Bag")
		refresh(menu)
	end
	local function close()
		BagMenu.close(menu)
	end
	local chooser = HeroChooser.create(menuLayer, {
		onBack = backToBag,
		onClose = close,
		onPick = function(heroId: string)
			local using = menu.using
			local view = menu.view
			if using == nil or view == nil then
				return
			end
			local piece = using.piece
			if piece then
				showScreen(menu, "Compare")
				GearCompare.show(menu.compare, piece, heroId, view)
			else
				callbacks.onEmblems(heroId)
			end
		end,
		onUse = function(heroId: string)
			local using = menu.using
			local item = if using then using.item else nil
			if item and item.scroll then
				callbacks.onUseScroll(heroId, item.scroll)
			end
		end,
	})
	local compare = GearCompare.create(menuLayer, {
		onBack = function()
			local view = menu.view
			local using = menu.using
			showScreen(menu, "Choose")
			if view and using then
				HeroChooser.setData(menu.chooser, view, findEntry(view, using.key))
			end
		end,
		onClose = close,
		onEquip = function(pieceId: number, heroId: string)
			menu.equipping = true
			callbacks.onEquip(pieceId, heroId)
		end,
	})

	-- AUTO SELL: its own screen, with a back arrow to the BAG.
	local autoSellModal = SuperheroTheme.modal({
		name = "BagAutoSell",
		title = "AUTO SELL",
		parent = menuLayer,
		size = UDim2.fromScale(0.8, 0.74),
		showBack = true,
	})
	local autoSell = AutoSellGrid.create(autoSellModal.content, function(keys: { string })
		menu.autoSellPending += 1
		callbacks.onAutoSell(keys)
	end)
	-- The window's plaque already says AUTO SELL.
	local gridTitle = autoSell.root:FindFirstChild("Title")
	if gridTitle and gridTitle:IsA("GuiObject") then
		gridTitle.Visible = false
	end

	menu = {
		callbacks = callbacks,
		modal = modal,
		tabs = tabs,
		tab = "All",
		search = search,
		countLabel = countLabel,
		list = list,
		grid = grid,
		listEmpty = listEmpty,
		tiles = {},
		details = details,
		chooser = chooser,
		compare = compare,
		sortLabel = sortLabel,
		autoSellButton = autoSellButton,
		autoSellModal = autoSellModal,
		autoSell = autoSell,
		autoSellPending = 0,
		view = nil,
		selected = nil,
		screen = nil,
		resumeScreen = "Bag",
		using = nil,
		hatching = false,
		equipping = false,
	}

	for key, btn in tabs do
		btn.root.Activated:Connect(function()
			if menu.tab ~= key then
				SoundPlayer.play("ui_tab")
			end
			menu.tab = key
			menu.list.CanvasPosition = Vector2.zero
			refresh(menu)
		end)
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		refresh(menu)
	end)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		sizeGrid(menu)
	end)
	details.body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitParagraphs(details)
	end)
	details.action.root.Activated:Connect(function()
		local view = menu.view
		local entry = if view and menu.selected then findEntry(view, menu.selected) else nil
		if view == nil or entry == nil then
			return
		end
		local item = entry.item
		if item and item.use == "Hatch" then
			if menu.hatching then
				return
			end
			if #view.pets >= PetConfig.STORAGE then
				SoundPlayer.play("ui_error")
				BagArt.popUp(details.body, "PET STORAGE FULL", COLORS.CrimsonLight, 0.8)
				return
			end
			SoundPlayer.play("ui_click")
			menu.hatching = true
			refreshDetails(menu, entry)
			callbacks.onHatch()
			return
		end
		if item and item.use == "Gear" then
			callbacks.onGear(item.gearTab or "Reforge", item.act, item.chapter)
			return
		end
		local mode: HeroChooser.Mode = if entry.piece
			then "Gear"
			elseif item and item.use == "Scroll" then "Scroll"
			else "Emblem"
		menu.using = entry
		showScreen(menu, "Choose")
		HeroChooser.show(chooser, mode, entry, view)
	end)
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)

	autoSellButton.root.Activated:Connect(function()
		local view = menu.view
		if view == nil then
			return
		end
		SoundPlayer.play("ui_click")
		if menu.autoSellPending == 0 then
			AutoSellGrid.setData(autoSell, view.gearAutoSell)
		end
		showScreen(menu, "AutoSell")
	end)
	if autoSellModal.backButton then
		autoSellModal.backButton.root.Activated:Connect(backToBag)
	end
	autoSellModal.closeButton.root.Activated:Connect(close)
	autoSellModal.shade.Activated:Connect(close)

	return menu
end

function BagMenu.open(menu: BagMenu)
	showScreen(menu, "Bag")
	refresh(menu)
	sizeGrid(menu)
	fitParagraphs(menu.details)
end

function BagMenu.close(menu: BagMenu)
	if menu.screen == nil then
		return
	end
	SoundPlayer.play("ui_modal_close")
	showScreen(menu, nil)
	menu.equipping = false
	menu.callbacks.onClose()
end

function BagMenu.isOpen(menu: BagMenu): boolean
	return menu.screen ~= nil
end

-- Hides the BAG without closing it, for EMBLEMS (an emblem token's USE); resume shows it again.
function BagMenu.hide(menu: BagMenu)
	menu.resumeScreen = menu.screen or "Bag"
	showScreen(menu, nil)
end

-- Shows the screen the BAG was hidden on, with the numbers as they are now.
function BagMenu.resume(menu: BagMenu)
	local view = menu.view
	local using = menu.using
	if menu.resumeScreen == "Choose" and view and using then
		showScreen(menu, "Choose")
		HeroChooser.setData(menu.chooser, view, findEntry(view, using.key))
	else
		BagMenu.open(menu)
	end
end

-- New numbers from the server: the screen showing follows them.
function BagMenu.setData(menu: BagMenu, view: PlayerView)
	menu.view = view
	local using = menu.using
	local entry = if using then findEntry(view, using.key) else nil
	if entry then
		menu.using = entry
	end
	if menu.screen == "Bag" then
		refresh(menu)
	elseif menu.screen == "Choose" and using then
		HeroChooser.setData(menu.chooser, view, entry)
	elseif menu.screen == "Compare" then
		GearCompare.setData(menu.compare, view, if entry then entry.piece else nil)
	elseif menu.screen == "AutoSell" and menu.autoSellPending == 0 then
		AutoSellGrid.setData(menu.autoSell, view.gearAutoSell)
	end
end

-- The server's answer to an AUTO SELL change ("AutoSellSet" or "Refused"): once every change is in,
-- the grid shows the save's boxes.
function BagMenu.autoSellAnswered(menu: BagMenu)
	menu.autoSellPending = math.max(menu.autoSellPending - 1, 0)
	local view = menu.view
	if menu.screen == "AutoSell" and menu.autoSellPending == 0 and view then
		AutoSellGrid.setData(menu.autoSell, view.gearAutoSell)
	end
end

-- The server's answer to a hatch the BAG asked for (the reveal is the PETS menu's).
function BagMenu.petsAnswered(menu: BagMenu, kind: string)
	if not menu.hatching then
		return
	end
	menu.hatching = false
	if menu.screen == "Bag" then
		refresh(menu)
		if kind == "Refused" then
			SoundPlayer.play("ui_error")
			BagArt.popUp(menu.details.body, "CAN'T HATCH NOW", COLORS.CrimsonLight, 0.8)
		end
	end
end

-- The server's answer to the compare screen's EQUIP: back to the BAG, on the piece.
function BagMenu.gearAnswered(menu: BagMenu, kind: string)
	if not menu.equipping then
		return
	end
	menu.equipping = false
	if kind == "Equipped" then
		if menu.screen ~= nil then
			SoundPlayer.play("prog_equip")
			showScreen(menu, "Bag")
			refresh(menu)
			BagArt.popUp(menu.details.body, "EQUIPPED!", COLORS.EmeraldLight, 0.8)
		end
	else
		SoundPlayer.play("ui_error")
		GearCompare.refused(menu.compare)
	end
end

return BagMenu
