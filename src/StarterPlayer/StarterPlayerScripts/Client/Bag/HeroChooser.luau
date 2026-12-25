--!strict
-- The BAG's CHOOSE HERO screen, opened by EQUIP on a piece of gear or USE on a scroll or an emblem
-- token (owner, 2026-12-10). Its back arrow goes back to the BAG.
-- - Top: what's being used, and how many are left.
-- - The player's heroes, the team first: each with its level, and in its corner what it wears in
--   the piece's slot (gear) or its emblem (emblem tokens). A scroll shows each hero's XP, and MAX
--   on heroes at the top level.
-- - Gear: tapping a hero goes on to the compare screen (GearCompare). Emblem token: tapping a hero
--   opens EMBLEMS on it. Scroll: tapping a hero picks it, and the bar at the bottom shows its XP
--   and what the scroll adds, with USE (which can be pressed again and again).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local BagArt = require(script.Parent.BagArt)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type Entry = BagArt.Entry
type ArcadeButton = SuperheroTheme.ArcadeButton

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

local GRID_COLUMNS = 7
local GRID_GAP = 8
local TILE_ASPECT = 0.8
local SLOT_WORDS: { [string]: string } = { Weapon = "WEAPON", Armor = "ARMOR", Accessory = "ACCESSORY" }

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

export type Mode = "Scroll" | "Gear" | "Emblem"

export type Callbacks = {
	onBack: () -> (),
	onClose: () -> (),
	-- Gear and emblem tokens: a hero was tapped.
	onPick: (heroId: string) -> (),
	-- Scrolls: USE on the picked hero.
	onUse: (heroId: string) -> (),
}

type Tile = {
	button: TextButton,
	stroke: UIStroke,
	art: ImageLabel,
	level: TextLabel,
	team: Frame,
	cornerBox: Frame,
	corner: BagArt.Picture,
	xpMeter: SuperheroTheme.Meter,
	maxed: Frame,
}

export type HeroChooser = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	picture: BagArt.Picture,
	title: TextLabel,
	hint: TextLabel,
	countLabel: TextLabel,
	list: ScrollingFrame,
	grid: UIGridLayout,
	tiles: { [string]: Tile },
	bar: Frame,
	barName: TextLabel,
	barXp: TextLabel,
	barMeter: SuperheroTheme.Meter,
	useButton: ArcadeButton,
	mode: Mode,
	entry: Entry?,
	view: PlayerView?,
	-- The hero a scroll goes to.
	selected: string?,
}

local HeroChooser = {}

-- The heroes to show: the team in its order, then the rest the player owns, rarest first.
local function heroOrder(view: PlayerView): { string }
	local order: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, heroId in view.team do
		if view.heroes[heroId] and not seen[heroId] then
			table.insert(order, heroId)
			seen[heroId] = true
		end
	end
	for _, heroId in MenuKit.heroOrder() do
		if view.heroes[heroId] and not seen[heroId] then
			table.insert(order, heroId)
			seen[heroId] = true
		end
	end
	return order
end

local function slotOf(entry: Entry?): string?
	local piece = if entry then entry.piece else nil
	local definition = if piece then GearDefinitions[piece.gearId] else nil
	return if definition then definition.slot else nil
end

local function scrollXp(entry: Entry?): number
	local item = if entry then entry.item else nil
	local kind = if item then item.scroll else nil
	return if kind then HeroStats.SCROLL_XP[kind] or 0 else 0
end

local function buildTile(heroId: string, list: ScrollingFrame): Tile
	local button = Instance.new("TextButton")
	button.Name = heroId
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.ZIndex = 6
	button.Parent = list
	SuperheroTheme.corner(button, 4)
	SuperheroTheme.gradient(button, COLORS.PlateTop, COLORS.Inset, 90)
	local stroke = SuperheroTheme.stroke(button, COLORS.SteelDeep, 2)

	local art = MenuKit.portrait("Art", UDim2.fromScale(0.08, 0.04), UDim2.fromScale(0.84, 0.58), button, false)
	art.ZIndex = 7

	SuperheroTheme.text(
		"Name",
		BagArt.heroName(heroId),
		COLORS.White,
		UDim2.fromScale(0.04, 0.64),
		UDim2.fromScale(0.92, 0.12),
		button,
		{ strokeThickness = 1.3, zIndex = 8 }
	)
	local level = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.77),
		UDim2.fromScale(0.92, 0.1),
		button,
		{ strokeThickness = 1.3, zIndex = 8 }
	)
	local xpMeter = SuperheroTheme.meter({
		name = "Xp",
		position = UDim2.fromScale(0.08, 0.89),
		size = UDim2.fromScale(0.84, 0.06),
		parent = button,
		fillLight = COLORS.CyanLight,
		fillMain = COLORS.Cyan,
		zIndex = 8,
	})

	-- Top left: TEAM for heroes on the team.
	local team = Instance.new("Frame")
	team.Name = "Team"
	team.Position = UDim2.fromScale(0.04, 0.03)
	team.Size = UDim2.fromScale(0.46, 0.13)
	team.BackgroundColor3 = COLORS.Gold
	team.BorderSizePixel = 0
	team.ZIndex = 10
	team.Parent = button
	SuperheroTheme.corner(team, 2)
	SuperheroTheme.stroke(team, COLORS.Ink, 1.2)
	SuperheroTheme.text(
		"Word",
		"TEAM",
		COLORS.White,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		team,
		{ strokeThickness = 1.2, zIndex = 11 }
	)

	-- Top right: what it wears in the slot, or its emblem (icon only, no dark box or border).
	local cornerBox = Instance.new("Frame")
	cornerBox.Name = "Corner"
	cornerBox.AnchorPoint = Vector2.new(1, 0)
	cornerBox.Position = UDim2.fromScale(0.96, 0.03)
	cornerBox.Size = UDim2.fromScale(0.36, 0.36)
	cornerBox.SizeConstraint = Enum.SizeConstraint.RelativeXX
	cornerBox.BackgroundTransparency = 1
	cornerBox.BorderSizePixel = 0
	cornerBox.ZIndex = 10
	cornerBox.Parent = button
	local corner = BagArt.buildPicture(cornerBox, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.95, 0.95), 11)

	-- Over the hero: MAX, when a scroll can't help it.
	local maxed = Instance.new("Frame")
	maxed.Name = "Maxed"
	maxed.BackgroundColor3 = COLORS.Ink
	maxed.BackgroundTransparency = 0.35
	maxed.BorderSizePixel = 0
	maxed.Size = UDim2.fromScale(1, 1)
	maxed.ZIndex = 12
	maxed.Parent = button
	SuperheroTheme.corner(maxed, 4)
	SuperheroTheme.text(
		"Word",
		"MAX",
		COLORS.GoldLight,
		UDim2.fromScale(0.1, 0.32),
		UDim2.fromScale(0.8, 0.2),
		maxed,
		{ strokeThickness = 1.8, zIndex = 13 }
	)

	return {
		button = button,
		stroke = stroke,
		art = art,
		level = level,
		team = team,
		cornerBox = cornerBox,
		corner = corner,
		xpMeter = xpMeter,
		maxed = maxed,
	}
end

local function sizeGrid(chooser: HeroChooser)
	local list = chooser.list
	local scale = BagArt.scaleAbove(list)
	local width = list.AbsoluteSize.X / scale - list.ScrollBarThickness - GRID_GAP * (GRID_COLUMNS + 1)
	if width <= 0 then
		return
	end
	local cellW = math.floor(width / GRID_COLUMNS)
	chooser.grid.CellSize = UDim2.fromOffset(cellW, math.floor(cellW / TILE_ASPECT))
end

local function setButton(button: ArcadeButton, text: string, enabled: boolean)
	button.setText(text)
	button.setPalette(if enabled then GOLD else SLATE)
end

local function refreshBar(chooser: HeroChooser, view: PlayerView)
	local heroId = chooser.selected
	local hero = if heroId then view.heroes[heroId] else nil
	local count = if chooser.entry then chooser.entry.count else 0
	local gain = scrollXp(chooser.entry)
	if heroId == nil or hero == nil then
		chooser.barName.Text = "PICK A HERO"
		chooser.barXp.Text = `+{MenuKit.withCommas(gain)} XP A SCROLL`
		chooser.barMeter.setValue(0)
		setButton(chooser.useButton, "USE", false)
		return
	end
	local maxed = hero.level >= HeroStats.MAX_LEVEL
	local toNext = HeroStats.xpToNext(hero.level)
	chooser.barName.Text = `{BagArt.heroName(heroId)}  LV {hero.level}`
	if maxed then
		chooser.barXp.Text = "MAX LEVEL"
		chooser.barMeter.setValue(1)
	else
		chooser.barXp.Text =
			`{MenuKit.withCommas(hero.xp)} / {MenuKit.withCommas(toNext)} XP  (+{MenuKit.withCommas(gain)})`
		chooser.barMeter.setValue(math.clamp(hero.xp / math.max(toNext, 1), 0, 1), 0.2)
	end
	if count <= 0 then
		setButton(chooser.useButton, "NONE LEFT", false)
	elseif maxed then
		setButton(chooser.useButton, "MAX", false)
	else
		setButton(chooser.useButton, "USE", true)
	end
end

local function refresh(chooser: HeroChooser)
	local view = chooser.view
	local entry = chooser.entry
	if view == nil then
		return
	end
	local mode = chooser.mode
	local slot = slotOf(entry)

	-- The header.
	if entry then
		BagArt.showEntry(chooser.picture, entry)
	end
	local name = if entry then string.upper(entry.name) else ""
	if mode == "Gear" then
		chooser.title.Text = `EQUIP {name}`
		chooser.hint.Text = `PICK A HERO TO COMPARE. THE CORNER SHOWS THE {SLOT_WORDS[slot or ""] or "PIECE"} THEY WEAR`
		local piece = if entry then entry.piece else nil
		local grade = if piece then GearStats.grade(piece.quality) else ""
		chooser.countLabel.Text = `GRADE {grade}`
	elseif mode == "Scroll" then
		chooser.title.Text = `USE {name}`
		chooser.hint.Text = "PICK A HERO, THEN USE: IT LEVELS UP WHEN ITS XP IS FULL"
		chooser.countLabel.Text = `YOU HAVE {MenuKit.withCommas(if entry then entry.count else 0)}`
	else
		chooser.title.Text = `USE {name}`
		chooser.hint.Text = "PICK THE HERO TO ROLL AN EMBLEM FOR"
		chooser.countLabel.Text = `YOU HAVE {MenuKit.withCommas(if entry then entry.count else 0)}`
	end

	-- The heroes.
	local order = heroOrder(view)
	local inTeam: { [string]: boolean } = {}
	for _, heroId in view.team do
		inTeam[heroId] = true
	end
	local worn: { [string]: string } = {}
	if slot then
		for _, piece in view.gear do
			local definition = GearDefinitions[piece.gearId]
			if piece.hero ~= "" and definition and definition.slot == slot then
				worn[piece.hero] = piece.gearId
			end
		end
	end
	local shown: { [string]: number } = {}
	for index, heroId in order do
		shown[heroId] = index
	end
	for heroId, tile in chooser.tiles do
		tile.button.Visible = shown[heroId] ~= nil
	end
	for index, heroId in order do
		local tile = chooser.tiles[heroId]
		if tile == nil then
			tile = buildTile(heroId, chooser.list)
			local id = heroId
			tile.button.Activated:Connect(function()
				local current = chooser.view
				local hero = if current then current.heroes[id] else nil
				if chooser.mode == "Scroll" then
					if hero and hero.level >= HeroStats.MAX_LEVEL then
						SoundPlayer.play("ui_error")
						BagArt.popUp(chooser.modal.content, "MAX LEVEL", COLORS.GoldLight, 0.8)
						return
					end
					if chooser.selected ~= id then
						SoundPlayer.play("ui_click")
					end
					chooser.selected = id
					refresh(chooser)
				else
					SoundPlayer.play("ui_click")
					chooser.callbacks.onPick(id)
				end
			end)
			chooser.tiles[heroId] = tile
		end
		local hero = view.heroes[heroId]
		local maxed = hero.level >= HeroStats.MAX_LEVEL
		tile.button.Visible = true
		tile.button.LayoutOrder = index
		MenuKit.showArt(tile.art, heroId, true, false, hero.skin)
		tile.level.Text = `LV {hero.level}`
		tile.team.Visible = inTeam[heroId] == true
		tile.xpMeter.track.Visible = mode == "Scroll"
		tile.xpMeter.setValue(
			if maxed then 1 else math.clamp(hero.xp / math.max(HeroStats.xpToNext(hero.level), 1), 0, 1)
		)
		tile.maxed.Visible = mode == "Scroll" and maxed
		if mode == "Gear" then
			tile.cornerBox.Visible = worn[heroId] ~= nil
			BagArt.showGear(tile.corner, worn[heroId])
		elseif mode == "Emblem" then
			local emblemId = view.emblems[heroId]
			tile.cornerBox.Visible = emblemId ~= nil
			tile.corner.standIn.Visible = false
			MenuKit.showEmblem(tile.corner.image, emblemId)
		else
			tile.cornerBox.Visible = false
		end
		local picked = mode == "Scroll" and chooser.selected == heroId
		tile.stroke.Color = if picked then COLORS.GoldLight else COLORS.SteelDeep
		tile.stroke.Thickness = if picked then 3 else 2
	end

	-- The bar (scrolls only) and the list's room.
	chooser.bar.Visible = mode == "Scroll"
	chooser.list.Size = if mode == "Scroll" then UDim2.fromScale(1, 0.63) else UDim2.fromScale(1, 0.8)
	if mode == "Scroll" then
		refreshBar(chooser, view)
	end
end

function HeroChooser.create(menuLayer: Frame, callbacks: Callbacks): HeroChooser
	local modal = SuperheroTheme.modal({
		name = "ChooseHero",
		title = "CHOOSE HERO",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
		showBack = true,
	})
	local content = modal.content

	-- The header: what's being used.
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundColor3 = COLORS.Track
	header.BackgroundTransparency = 0.2
	header.BorderSizePixel = 0
	header.Size = UDim2.fromScale(1, 0.17)
	header.ZIndex = 6
	header.Parent = content
	SuperheroTheme.corner(header, 3)
	SuperheroTheme.stroke(header, COLORS.Steel, 1.8)
	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "IconHolder"
	iconHolder.BackgroundTransparency = 1
	iconHolder.BorderSizePixel = 0
	iconHolder.Position = UDim2.fromScale(0.012, 0.08)
	iconHolder.Size = UDim2.fromScale(0.84, 0.84)
	iconHolder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	iconHolder.ZIndex = 7
	iconHolder.Parent = header
	local picture = BagArt.buildPicture(iconHolder, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.92), 8)
	local title = SuperheroTheme.text(
		"Title",
		"",
		COLORS.White,
		UDim2.fromScale(0.13, 0.12),
		UDim2.fromScale(0.6, 0.42),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.13, 0.6),
		UDim2.fromScale(0.6, 0.26),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local countLabel = SuperheroTheme.text(
		"Count",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.74, 0.28),
		UDim2.fromScale(0.24, 0.42),
		header,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 7 }
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Heroes"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0, 0.195)
	list.Size = UDim2.fromScale(1, 0.8)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 6
	list.Parent = content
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

	-- The scroll bar at the bottom: the picked hero, its XP, and USE.
	local bar = Instance.new("Frame")
	bar.Name = "UseBar"
	bar.BackgroundColor3 = COLORS.Track
	bar.BackgroundTransparency = 0.2
	bar.BorderSizePixel = 0
	bar.Position = UDim2.fromScale(0, 0.84)
	bar.Size = UDim2.fromScale(1, 0.16)
	bar.ZIndex = 6
	bar.Parent = content
	SuperheroTheme.corner(bar, 3)
	SuperheroTheme.stroke(bar, COLORS.Steel, 1.8)
	local barName = SuperheroTheme.text(
		"Hero",
		"",
		COLORS.White,
		UDim2.fromScale(0.02, 0.14),
		UDim2.fromScale(0.66, 0.36),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)
	local barXp = SuperheroTheme.text(
		"Xp",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.36, 0.14),
		UDim2.fromScale(0.36, 0.3),
		bar,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)
	local barMeter = SuperheroTheme.meter({
		name = "XpMeter",
		position = UDim2.fromScale(0.02, 0.6),
		size = UDim2.fromScale(0.7, 0.24),
		parent = bar,
		fillLight = COLORS.CyanLight,
		fillMain = COLORS.Cyan,
		zIndex = 7,
	})
	local useButton = SuperheroTheme.arcadeButton({
		name = "Use",
		text = "USE",
		position = UDim2.fromScale(0.76, 0.12),
		size = UDim2.fromScale(0.22, 0.76),
		parent = bar,
		palette = GOLD,
		zIndex = 7,
	})

	local chooser: HeroChooser = {
		callbacks = callbacks,
		modal = modal,
		picture = picture,
		title = title,
		hint = hint,
		countLabel = countLabel,
		list = list,
		grid = grid,
		tiles = {},
		bar = bar,
		barName = barName,
		barXp = barXp,
		barMeter = barMeter,
		useButton = useButton,
		mode = "Scroll",
		entry = nil,
		view = nil,
		selected = nil,
	}

	useButton.root.Activated:Connect(function()
		local view = chooser.view
		local heroId = chooser.selected
		local entry = chooser.entry
		if view == nil or heroId == nil or entry == nil or entry.count <= 0 then
			SoundPlayer.play("ui_error")
			return
		end
		local hero = view.heroes[heroId]
		if hero == nil or hero.level >= HeroStats.MAX_LEVEL then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("prog_scroll_use")
		callbacks.onUse(heroId)
		BagArt.popUp(content, `+{MenuKit.withCommas(scrollXp(entry))} XP`, COLORS.CyanLight, 0.8)
	end)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		sizeGrid(chooser)
	end)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(callbacks.onBack)
	end
	modal.closeButton.root.Activated:Connect(callbacks.onClose)
	modal.shade.Activated:Connect(callbacks.onClose)

	return chooser
end

-- Shows the screen for `entry` (the piece or item being used) in `mode`.
function HeroChooser.show(chooser: HeroChooser, mode: Mode, entry: Entry, view: PlayerView)
	if chooser.mode ~= mode or chooser.entry == nil or chooser.entry.key ~= entry.key then
		chooser.selected = nil
		chooser.list.CanvasPosition = Vector2.zero
	end
	chooser.mode = mode
	chooser.entry = entry
	chooser.view = view
	refresh(chooser)
	sizeGrid(chooser)
end

-- New numbers: `entry` is the same thing as it is now (nil once there's none left). A hero that
-- levelled up gets a pop-up.
function HeroChooser.setData(chooser: HeroChooser, view: PlayerView, entry: Entry?)
	local before = chooser.view
	local heroId = chooser.selected
	chooser.view = view
	if entry then
		chooser.entry = entry
	elseif chooser.entry then
		local gone = table.clone(chooser.entry)
		gone.count = 0
		chooser.entry = gone
	end
	refresh(chooser)
	local was = if before and heroId then before.heroes[heroId] else nil
	local now = if heroId then view.heroes[heroId] else nil
	if chooser.modal.shade.Visible and was and now and now.level > was.level then
		local gained = now.level - was.level
		SoundPlayer.play("prog_level_up")
		BagArt.popUp(
			chooser.modal.content,
			if gained > 1 then `+{gained} LEVELS!` else "LEVEL UP!",
			COLORS.GoldLight,
			0.7
		)
	end
end

return HeroChooser
