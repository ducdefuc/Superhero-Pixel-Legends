--!strict
-- CHOOSE YOUR LOOK, opened from your own player card (PlayerCard): the picture other players see
-- beside your name. Three tabs: HERO (any hero you own, or your team's lead hero), and for VIPs
-- BORDER and CROWN (any level's up to your own; picking your own level's keeps following it as you
-- level up). The VIP seasons' ones you have (VipSeason) come before the levels'. The left side shows them together. What you can pick comes from the server with your
-- card (PlayersService), which checks every pick before anyone sees it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local VipCrown = require(script.Parent.Parent.UI.VipCrown)

type CardIcon = PlayerDataTypes.CardIcon
type IconChoices = PlayerDataTypes.IconChoices

local COLORS = SuperheroTheme.COLORS
local LEVELS = VipConfig.LEVELS

-- The hero grid: pixels between tiles, and kept free around the grid for their outlines.
local COLUMNS = 6
local GAP = 7
local EDGE = 4
-- The BORDER and CROWN grids, like the shop's VIP tab: as many rows as fit, the rest scrolls.
local LEVEL_COLUMNS = 5
local LEVEL_ROWS = 3
-- Where the window is split: the tabs, then the preview on the left and the open tab on the right.
local BODY_Y = 0.125
local PREVIEW_W = 0.27
local PAGE_X = 0.29
local PAGE_H = 0.795
-- Seconds a note on a locked tile stays.
local NOTE_TIME = 2.5

-- What was picked, as the server's Players remote calls it.
export type Pick = "Icon" | "Border" | "Crown"

local TABS: { { pick: Pick, label: string } } = {
	{ pick = "Icon", label = "HERO" },
	{ pick = "Border", label = "BORDER" },
	{ pick = "Crown", label = "CROWN" },
}

type Tile = {
	stroke: UIStroke,
	trim: ImageLabel,
	check: ImageLabel,
	-- The hero's rarity, nil for the TEAM LEADER tile.
	rarity: string?,
}

-- A border's or crown's: a level's, or a season's.
type LevelTile = {
	root: TextButton,
	stroke: UIStroke,
	label: TextLabel,
	check: ImageLabel,
	-- Over a level that isn't reached, with its lock.
	shade: Frame,
	-- The BORDER tab's picture of the player in this border.
	portrait: PlayerPortrait.PlayerPortrait?,
}

export type HeroIconPicker = {
	-- What can be picked and what is, from the server's latest answer.
	update: (choices: IconChoices) -> (),
	open: () -> (),
	close: () -> (),
}

-- One of those tabs: its tiles by their level or season's look.
type LookGrid = { scroll: ScrollingFrame, tiles: { [number]: LevelTile } }

local HeroIconPicker = {}

-- What a border or crown is called, and its color.
local function lookName(id: number): (string, Color3)
	local info = LEVELS[id]
	if info then
		return `VIP {id}`, info.light
	end
	local kind, season = VipSeason.lookOf(id)
	return if kind and kind.place then `S{season} #{kind.place}` else `SEASON {season}`, VipSeason.colorOf(id)
end

-- The check on a picked tile's corner.
local function checkOn(tile: GuiObject, size: number): ImageLabel
	local check = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.96, 0.04),
		UDim2.fromScale(size, size),
		tile,
		true
	)
	check.AnchorPoint = Vector2.new(1, 0)
	check.ZIndex = 13
	check.Visible = false
	return check
end

-- `onPick` gets what was picked: a hero's id ("" to follow the team's lead hero), or the VIP level
-- whose border or crown it is.
function HeroIconPicker.create(menuLayer: Frame, onPick: (pick: Pick, value: string | number) -> ()): HeroIconPicker
	local modal = SuperheroTheme.modal({
		name = "HeroIconPicker",
		title = "CHOOSE YOUR LOOK",
		parent = menuLayer,
		size = UDim2.fromScale(0.7, 0.76),
		showBack = true,
	})
	-- Above the player card, like its INSPECT window.
	modal.shade.ZIndex = 20
	SuperheroTheme.cardBevel(modal.panel.root, UiIcons.Slices.Raid.Gold, 8, 0.8)
	local content = modal.content

	local choices: IconChoices =
		{ picked = "", heroes = {}, leader = nil, vip = 0, border = 0, crown = 0, borders = {}, crowns = {} }
	local shownTab = 1
	local refresh: () -> ()

	-- The preview: the picture as others see it, and what it's made of.
	local preview =
		MoreKit.card("Preview", UDim2.fromScale(0.01, BODY_Y), UDim2.fromScale(PREVIEW_W, 0.98 - BODY_Y), content, 6)
	local function previewText(name: string, text: string, color: Color3, y: number, height: number): TextLabel
		return SuperheroTheme.text(
			name,
			text,
			color,
			UDim2.fromScale(0.08, y),
			UDim2.fromScale(0.84, height),
			preview,
			{ strokeThickness = 1.5, zIndex = 9 }
		)
	end
	previewText("Title", "YOUR PICTURE", COLORS.GoldLight, 0.045, 0.06)
	local portrait = PlayerPortrait.create(UDim2.fromScale(0.5, 0.15), UDim2.fromScale(0.7, 0.42), preview, 0.45)
	portrait.root.AnchorPoint = Vector2.new(0.5, 0)
	portrait.root.ZIndex = 8
	previewText("Seen", "EVERYONE SEES IT", COLORS.Muted, 0.6, 0.04)
	local values: { TextLabel } = {}
	for index, tab in TABS do
		local y = 0.665 + (index - 1) * 0.103
		local row = MoreKit.plate(tab.label, UDim2.fromScale(0.07, y), UDim2.fromScale(0.86, 0.09), preview, 8)
		SuperheroTheme.text(
			"Label",
			tab.label,
			COLORS.Muted,
			UDim2.fromScale(0.05, 0.24),
			UDim2.fromScale(0.34, 0.52),
			row,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 9 }
		)
		values[index] = SuperheroTheme.text(
			"Value",
			"",
			COLORS.White,
			UDim2.fromScale(0.4, 0.2),
			UDim2.fromScale(0.55, 0.6),
			row,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 9 }
		)
	end

	-- The line under the open tab: what can be picked, or for a moment why a tile can't be.
	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.Muted,
		UDim2.fromScale(PAGE_X, 0.935),
		UDim2.fromScale(0.99 - PAGE_X, 0.045),
		content,
		{ strokeThickness = 1.3, zIndex = 7 }
	)
	local noted = 0
	local function showHint()
		noted += 1
		hint.TextColor3 = COLORS.Muted
		if shownTab == 1 then
			hint.Text = "PICK ANY HERO YOU OWN"
		elseif choices.vip == 0 then
			hint.TextColor3 = COLORS.GoldLight
			hint.Text = `GET THE VIP PASS IN THE SHOP TO WEAR A {TABS[shownTab].label}`
		elseif choices.vip == 1 then
			hint.Text = `YOU'RE VIP 1. EVERY LEVEL ADDS A {TABS[shownTab].label}`
		elseif choices.vip == #LEVELS then
			hint.Text = `EVERY {TABS[shownTab].label} IS YOURS TO PICK`
		else
			hint.Text = `ANY UP TO YOUR LEVEL. VIP {choices.vip}'S UPGRADES WITH YOU`
		end
	end
	local function note(text: string)
		SoundPlayer.play("ui_error")
		noted += 1
		local mine = noted
		hint.TextColor3 = COLORS.CrimsonLight
		hint.Text = text
		task.delay(NOTE_TIME, function()
			if noted == mine then
				showHint()
			end
		end)
	end

	local pages: { Frame } = {}
	for index, tab in TABS do
		pages[index] = MoreKit.frame(
			`{tab.label}Page`,
			UDim2.fromScale(PAGE_X, BODY_Y),
			UDim2.fromScale(0.99 - PAGE_X, PAGE_H),
			content,
			6
		)
	end
	local tabs = MoreKit.tabBar(
		content,
		{ TABS[1].label, TABS[2].label, TABS[3].label },
		UDim2.fromScale(0.01, 0.02),
		UDim2.fromScale(0.98, 0.085),
		function(index: number)
			SoundPlayer.play("ui_tab")
			shownTab = index
			refresh()
		end
	)

	-- A page's scrolling grid: `columns` across, and `rows` that fit its height (nil: square tiles).
	local function gridOn(page: Frame, name: string, columns: number, rows: number?): ScrollingFrame
		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = name
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.Size = UDim2.fromScale(1, 1)
		scroll.CanvasSize = UDim2.new()
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollBarThickness = 6
		scroll.ScrollBarImageColor3 = COLORS.Gold
		scroll.ZIndex = 6
		scroll.Parent = page
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, EDGE)
		padding.PaddingBottom = UDim.new(0, EDGE)
		padding.PaddingLeft = UDim.new(0, EDGE)
		padding.Parent = scroll
		local grid = Instance.new("UIGridLayout")
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.CellPadding = UDim2.fromOffset(GAP, GAP)
		grid.Parent = scroll

		local function layout()
			local size = scroll.AbsoluteSize / math.max(modal.panelScale.Scale, 0.01)
			local free = size.X - scroll.ScrollBarThickness - EDGE * 2 - GAP * (columns - 1)
			local wide = math.max(math.floor(free / columns), 1)
			local tall = if rows then math.max(math.floor((size.Y - EDGE * 2 - GAP * (rows - 1)) / rows), 1) else wide
			grid.CellSize = UDim2.fromOffset(wide, tall)
		end
		scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
		layout()
		return scroll
	end

	-- HERO.
	local scroll = gridOn(pages[1], "Heroes", COLUMNS)

	local tiles: { [string]: Tile } = {}
	-- The owned heroes the tiles were built for: a fresh list with the same ones keeps them (and the
	-- scroll position).
	local built = ""

	local function addTile(heroId: string, order: number, image: string, rarity: string?)
		local tile = MenuKit.blankButton(
			if heroId == "" then "TeamLeader" else heroId,
			COLORS.White,
			UDim2.new(),
			UDim2.fromOffset(1, 1),
			scroll
		)
		tile.LayoutOrder = order
		tile.ZIndex = 6
		local gradient = SuperheroTheme.gradient(tile, COLORS.PlateTop, COLORS.PlateBottom, 90)
		if rarity then
			SuperheroTheme.styleRarityPlate(gradient, rarity)
		end
		local stroke = SuperheroTheme.stroke(tile, COLORS.Ink, 2)
		local picture = MenuKit.portrait(
			"Picture",
			if rarity then UDim2.fromScale(0.08, 0.08) else UDim2.fromScale(0.27, 0.1),
			if rarity then UDim2.fromScale(0.84, 0.84) else UDim2.fromScale(0.46, 0.46),
			tile,
			true
		)
		picture.Image = image
		picture.ZIndex = 7
		local trim = SuperheroTheme.cardBevel(tile, UiIcons.Slices.Raid.Steel, 8, 0.3)
		if rarity == nil then
			SuperheroTheme.text(
				"Label",
				"TEAM\nLEADER",
				COLORS.White,
				UDim2.fromScale(0.08, 0.55),
				UDim2.fromScale(0.84, 0.36),
				tile,
				{ strokeThickness = 1.3, zIndex = 9 }
			)
		end
		local check = checkOn(tile, 0.34)
		tile.MouseEnter:Connect(function()
			SoundPlayer.play("ui_hover")
			stroke.Color = COLORS.White
		end)
		tile.MouseLeave:Connect(function()
			stroke.Color = if choices.picked == heroId then COLORS.GoldLight else COLORS.Ink
		end)
		tile.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			if choices.picked ~= heroId then
				choices.picked = heroId
				refresh()
				onPick("Icon", heroId)
			end
		end)
		tiles[heroId] = { stroke = stroke, trim = trim, check = check, rarity = rarity }
	end

	local function build()
		local owned: { [string]: CardIcon } = {}
		for _, hero in choices.heroes do
			owned[hero.heroId] = hero
		end
		local order: { CardIcon } = {}
		local keys: { string } = {}
		for _, heroId in MenuKit.heroOrder() do
			local hero = owned[heroId]
			if hero then
				table.insert(order, hero)
				table.insert(keys, HeroArt.id(heroId, hero.ascended, hero.skin))
			end
		end
		local key = table.concat(keys, ",")
		if key == built and next(tiles) ~= nil then
			return
		end
		built = key
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(tiles)
		addTile("", 0, UiIcons.Players, nil)
		for index, hero in order do
			local art = HeroArt.of(hero.heroId, hero.ascended, hero.skin)
			addTile(hero.heroId, index, if art then art.icon.image else "", HeroDefinitions[hero.heroId].rarity)
		end
	end

	-- BORDER and CROWN: the level whose one is shown, 0 without VIP.
	local function shownLevel(pick: Pick): number
		local picked = if pick == "Border" then choices.border else choices.crown
		return if picked > 0 then picked else choices.vip
	end

	-- `level`: a VIP level, or a season's look (only the ones they have are there).
	local function pickLevel(pick: Pick, level: number)
		if LEVELS[level] and level > choices.vip then
			local what = if pick == "Border" then "BORDER" else "CROWN"
			note(if choices.vip == 0 then `THIS {what} NEEDS THE VIP PASS` else `REACH VIP {level} TO WEAR THIS {what}`)
			return
		end
		SoundPlayer.play("ui_click")
		if level == shownLevel(pick) then
			return
		end
		-- The player's own level is followed (0), as the server saves it (VipRules.setLook).
		local picked = if level == choices.vip then 0 else level
		if pick == "Border" then
			choices.border = picked
		else
			choices.crown = picked
		end
		refresh()
		onPick(pick, level)
	end

	local grids: { [Pick]: LookGrid } = {}
	local function addLevel(grid: LookGrid, pick: Pick, level: number, order: number)
		local tile = MenuKit.blankButton(`Look{level}`, COLORS.White, UDim2.new(), UDim2.fromOffset(1, 1), grid.scroll)
		tile.LayoutOrder = order
		tile.ZIndex = 6
		SuperheroTheme.corner(tile, 4)
		SuperheroTheme.gradient(tile, COLORS.PlateTop, COLORS.PlateBottom, 90)
		local stroke = SuperheroTheme.stroke(tile, COLORS.Ink, 2)
		local worn: PlayerPortrait.PlayerPortrait? = nil
		if pick == "Border" then
			local framed = PlayerPortrait.create(UDim2.fromScale(0.5, 0.07), UDim2.fromScale(0.86, 0.66), tile, 0.3)
			framed.root.AnchorPoint = Vector2.new(0.5, 0)
			worn = framed
		else
			VipCrown.create(level, UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.86, 0.6), tile, 7)
		end
		local name, color = lookName(level)
		local label = SuperheroTheme.text(
			"Level",
			name,
			color,
			UDim2.fromScale(0.08, 0.78),
			UDim2.fromScale(0.84, 0.16),
			tile,
			{ strokeThickness = 1.5, zIndex = 11 }
		)
		local shade = MenuKit.frame("Shade", COLORS.Ink, UDim2.new(), UDim2.fromScale(1, 1), tile)
		shade.BackgroundTransparency = 0.5
		shade.ZIndex = 10
		SuperheroTheme.corner(shade, 4)
		local lock = SuperheroTheme.icon(
			"Lock",
			UiIcons.Lock,
			UDim2.fromScale(0.95, 0.05),
			UDim2.fromScale(0.26, 0.26),
			shade,
			true
		)
		lock.AnchorPoint = Vector2.new(1, 0)
		lock.ZIndex = 11
		local check = checkOn(tile, 0.28)
		tile.MouseEnter:Connect(function()
			SoundPlayer.play("ui_hover")
			stroke.Color = COLORS.White
		end)
		tile.MouseLeave:Connect(function()
			stroke.Color = if shownLevel(pick) == level then COLORS.GoldLight else COLORS.Ink
		end)
		tile.Activated:Connect(function()
			pickLevel(pick, level)
		end)
		grid.tiles[level] =
			{ root = tile, stroke = stroke, label = label, check = check, shade = shade, portrait = worn }
	end

	-- The tab's tiles: the seasons' looks they have now, then every level's.
	local function levelsFor(pick: Pick, page: Frame): { [number]: LevelTile }
		local grid = grids[pick]
		if grid == nil then
			grid = { scroll = gridOn(page, "Looks", LEVEL_COLUMNS, LEVEL_ROWS), tiles = {} }
			grids[pick] = grid
			for level in LEVELS do
				addLevel(grid, pick, level, level)
			end
		end
		local seasons = if pick == "Border" then choices.borders else choices.crowns
		for id, tile in grid.tiles do
			if LEVELS[id] == nil and table.find(seasons, id) == nil then
				tile.root:Destroy()
				grid.tiles[id] = nil
			end
		end
		for index, id in seasons do
			if grid.tiles[id] == nil then
				addLevel(grid, pick, id, 0)
			end
			grid.tiles[id].root.LayoutOrder = index - #seasons
		end
		return grid.tiles
	end

	-- Shows the choices in the preview and on the open tab, whose tiles are made when it's first opened.
	function refresh()
		local shown = choices.leader
		for _, hero in choices.heroes do
			if hero.heroId == choices.picked then
				shown = hero
			end
		end
		local border, crown = shownLevel("Border"), shownLevel("Crown")
		portrait.show(shown, border, crown)
		values[1].Text = if shown then string.upper(HeroStats.displayName(shown.heroId, shown.ascended)) else "NONE"
		for index, level in { border, crown } do
			local name, color = "NONE", COLORS.Muted
			if level > 0 then
				name, color = lookName(level)
			end
			values[index + 1].Text = name
			values[index + 1].TextColor3 = color
		end

		tabs.select(shownTab)
		showHint()
		for index, page in pages do
			page.Visible = index == shownTab
		end
		local pick = TABS[shownTab].pick
		if pick == "Icon" then
			build()
			for heroId, tile in tiles do
				local picked = heroId == choices.picked
				tile.check.Visible = picked
				tile.stroke.Color = if picked then COLORS.GoldLight else COLORS.Ink
				tile.stroke.Thickness = if picked then 3 else 2
				if picked then
					SuperheroTheme.setTrim(tile.trim, true)
				elseif tile.rarity then
					SuperheroTheme.rarityTrim(tile.trim, tile.rarity)
				else
					SuperheroTheme.setTrim(tile.trim, false)
				end
			end
			return
		end
		local worn = shownLevel(pick)
		for level, tile in levelsFor(pick, pages[shownTab]) do
			local picked = level == worn
			local locked = LEVELS[level] ~= nil and level > choices.vip
			local _, color = lookName(level)
			tile.check.Visible = picked
			tile.stroke.Color = if picked then COLORS.GoldLight else COLORS.Ink
			tile.stroke.Thickness = if picked then 3 else 2
			tile.shade.Visible = locked
			tile.label.TextColor3 = if locked then COLORS.Muted else color
			if tile.portrait then
				tile.portrait.show(shown, level, 0)
			end
		end
	end

	local function close()
		if not modal.shade.Visible then
			return
		end
		modal.shade.Visible = false
		SoundPlayer.play("ui_modal_close")
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(close)
	end

	return {
		update = function(latest: IconChoices)
			choices = latest
			if modal.shade.Visible then
				refresh()
			end
		end,
		open = function()
			refresh()
			modal.panelScale.Scale = 0.92
			modal.shade.Visible = true
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			SoundPlayer.play("ui_modal_open")
		end,
		close = close,
	}
end

return HeroIconPicker
