--!strict
-- The BAG's CRAFT MYTHIC screen, opened by USE on mythic tokens when the player has
-- SummonConfig.CRAFT_TOKENS or more (owner, 2026-12-16: no menu button of its own). Its back arrow
-- goes back to the BAG.
-- - Top: the tokens, how many the player has and what a craft costs.
-- - Every Mythic hero in the game (event heroes too), as the Heroes menu orders them: in its corner
--   NEW for one the player doesn't have, or its grade. One at the top grade is greyed out with MAX
--   and can't be picked, so tokens are never spent for nothing.
-- - Tapping a hero picks it; the bar at the bottom says what the craft gives (a new hero at +0, or
--   +1 grade) and has CRAFT. The server checks and spends the tokens (Summon remote's "Craft"); the
--   BAG plays the summon reveal for the hero it gives, and this screen then shows the new numbers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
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
local RARITY = SummonConfig.TOKEN_RARITY
local MAX_GRADE = SummonConfig.MAX_GRADE
local COST = SummonConfig.CRAFT_TOKENS

local GRID_COLUMNS = 7
local GRID_GAP = 8
local TILE_ASPECT = 0.86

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

export type Callbacks = {
	onBack: () -> (),
	onClose: () -> (),
	-- CRAFT on the picked hero. answered passes the server's answer back.
	onCraft: (heroId: string) -> (),
}

type Tile = {
	button: TextButton,
	stroke: UIStroke,
	tag: Frame,
	tagText: TextLabel,
	status: TextLabel,
	maxed: Frame,
	maxLabel: TextLabel,
}

export type MythicCrafter = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	picture: BagArt.Picture,
	countLabel: TextLabel,
	list: ScrollingFrame,
	grid: UIGridLayout,
	tiles: { [string]: Tile },
	barName: TextLabel,
	barGain: TextLabel,
	barCost: TextLabel,
	craftButton: ArcadeButton,
	entry: Entry?,
	view: PlayerView?,
	-- The hero CRAFT is for.
	selected: string?,
	-- Waiting for the server's answer to a CRAFT.
	busy: boolean,
}

local MythicCrafter = {}

-- Every hero that can be crafted, as the Heroes menu orders them (by name).
local function mythics(): { string }
	local list: { string } = {}
	for _, heroId in MenuKit.heroOrder() do
		if HeroDefinitions[heroId].rarity == RARITY then
			table.insert(list, heroId)
		end
	end
	return list
end

local function tokens(crafter: MythicCrafter): number
	return if crafter.entry then crafter.entry.count else 0
end

local function isMaxed(view: PlayerView, heroId: string): boolean
	local hero = view.heroes[heroId]
	return hero ~= nil and hero.grade >= MAX_GRADE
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
	local rimGradient = SuperheroTheme.gradient(button, COLORS.White, COLORS.White, 90)
	SuperheroTheme.styleRarityRim(rimGradient, RARITY)
	local stroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)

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
	SuperheroTheme.styleRarityPlate(plateGradient, RARITY)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	-- Mythic's light rising from the bottom of the tile.
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = COLORS.Rarity[RARITY] or COLORS.Steel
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
	SuperheroTheme.styleRarityGlow(glow, RARITY, true)

	-- In full color whether the player has it or not: they're picking who to make.
	local art = MenuKit.portrait("Art", UDim2.fromScale(0.08, 0.05), UDim2.fromScale(0.84, 0.6), plate, false)
	art.ZIndex = 8
	MenuKit.showArt(art, heroId, true, false)

	SuperheroTheme.text(
		"Name",
		BagArt.heroName(heroId),
		COLORS.White,
		UDim2.fromScale(0.04, 0.67),
		UDim2.fromScale(0.92, 0.13),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	local status = SuperheroTheme.text(
		"Status",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.82),
		UDim2.fromScale(0.92, 0.12),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	-- Top left: NEW, or the grade the player has it at.
	local tag = Instance.new("Frame")
	tag.Name = "Tag"
	tag.Position = UDim2.fromScale(0.04, 0.03)
	tag.Size = UDim2.fromScale(0.4, 0.13)
	tag.BackgroundColor3 = COLORS.Gold
	tag.BorderSizePixel = 0
	tag.ZIndex = 10
	tag.Parent = plate
	SuperheroTheme.corner(tag, 2)
	SuperheroTheme.stroke(tag, COLORS.Ink, 1.2)
	local tagText = SuperheroTheme.text(
		"Word",
		"",
		COLORS.White,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		tag,
		{ strokeThickness = 1.2, zIndex = 11 }
	)

	-- Over the hero: MAX, when a craft can't help it.
	local maxed = Instance.new("Frame")
	maxed.Name = "Maxed"
	maxed.BackgroundColor3 = COLORS.Ink
	maxed.BackgroundTransparency = 0.35
	maxed.BorderSizePixel = 0
	maxed.Size = UDim2.fromScale(1, 1)
	maxed.ZIndex = 12
	maxed.Parent = button
	SuperheroTheme.corner(maxed, 4)
	local maxLabel = SuperheroTheme.text(
		"Word",
		`MAX +{MAX_GRADE}`,
		COLORS.GoldLight,
		UDim2.fromScale(0.1, 0.3),
		UDim2.fromScale(0.8, 0.18),
		maxed,
		{ strokeThickness = 1.8, zIndex = 13 }
	)

	return {
		button = button,
		stroke = stroke,
		tag = tag,
		tagText = tagText,
		status = status,
		maxed = maxed,
		maxLabel = maxLabel,
	}
end

-- Tiles as wide as GRID_COLUMNS allow, but short enough that every row fits without scrolling (on
-- wide phone screens the list is short for its width).
local function sizeGrid(crafter: MythicCrafter)
	local list = crafter.list
	local scale = BagArt.scaleAbove(list)
	local width = list.AbsoluteSize.X / scale - list.ScrollBarThickness - GRID_GAP * (GRID_COLUMNS + 1)
	local rows = math.max(math.ceil(#mythics() / GRID_COLUMNS), 1)
	local height = list.AbsoluteSize.Y / scale - GRID_GAP * (rows + 1) - 2
	if width <= 0 or height <= 0 then
		return
	end
	local cellH = math.min(width / GRID_COLUMNS / TILE_ASPECT, height / rows)
	crafter.grid.CellSize = UDim2.fromOffset(math.floor(cellH * TILE_ASPECT), math.floor(cellH))
end

local function setButton(button: ArcadeButton, text: string, enabled: boolean)
	button.setText(text)
	button.setPalette(if enabled then GOLD else SLATE)
end

local function refreshBar(crafter: MythicCrafter, view: PlayerView)
	local heroId = crafter.selected
	local have = tokens(crafter)
	crafter.barCost.Text = `COSTS {COST}  •  YOU HAVE {MenuKit.withCommas(have)}`
	crafter.barCost.TextColor3 = if have >= COST then COLORS.GoldLight else COLORS.CrimsonLight
	local hero = if heroId then view.heroes[heroId] else nil
	SuperheroTheme.styleHeroGrade(crafter.barGain, if hero then hero.grade + 1 else 0, COLORS.EmeraldLight)
	if heroId == nil then
		crafter.barName.Text = "PICK A MYTHIC"
		crafter.barGain.Text = "A NEW ONE JOINS AT +0  •  ONE YOU HAVE GETS +1 GRADE"
		crafter.barGain.TextColor3 = COLORS.Muted
		setButton(crafter.craftButton, "CRAFT", false)
		return
	end
	crafter.barName.Text = BagArt.heroName(heroId)
	if hero == nil then
		crafter.barGain.Text = "NEW HERO!  JOINS YOUR COLLECTION AT +0"
		crafter.barGain.TextColor3 = COLORS.GoldLight
	else
		local gain = math.round(HeroStats.GRADE_BONUS[RARITY] * 100)
		crafter.barGain.Text = `GRADE +{hero.grade} → +{hero.grade + 1}  (+{gain}% HP AND ATTACK)`
	end
	if crafter.busy then
		setButton(crafter.craftButton, "CRAFTING...", false)
	elseif have < COST then
		setButton(crafter.craftButton, `NEED {COST}`, false)
	else
		setButton(crafter.craftButton, "CRAFT", true)
	end
end

local function refresh(crafter: MythicCrafter)
	local view = crafter.view
	if view == nil then
		return
	end
	local entry = crafter.entry
	if entry then
		BagArt.showEntry(crafter.picture, entry)
	end
	crafter.countLabel.Text = `{MenuKit.withCommas(tokens(crafter))} TOKENS`
	-- A hero picked before it reached the top grade can't be crafted any more.
	if crafter.selected and isMaxed(view, crafter.selected) and not crafter.busy then
		crafter.selected = nil
	end

	-- The heroes: the ones that can be crafted first, then the maxed ones.
	local order: { string } = {}
	local maxedOnes: { string } = {}
	for _, heroId in mythics() do
		table.insert(if isMaxed(view, heroId) then maxedOnes else order, heroId)
	end
	table.move(maxedOnes, 1, #maxedOnes, #order + 1, order)
	for index, heroId in order do
		local tile = crafter.tiles[heroId]
		if tile == nil then
			tile = buildTile(heroId, crafter.list)
			local id = heroId
			tile.button.Activated:Connect(function()
				local current = crafter.view
				if current == nil or crafter.busy then
					return
				end
				if isMaxed(current, id) then
					SoundPlayer.play("ui_error")
					BagArt.popUp(crafter.modal.content, `ALREADY +{MAX_GRADE}`, COLORS.GoldLight, 0.8, MAX_GRADE)
					return
				end
				if crafter.selected ~= id then
					SoundPlayer.play("ui_click")
				end
				crafter.selected = id
				refresh(crafter)
			end)
			crafter.tiles[heroId] = tile
		end
		local hero = view.heroes[heroId]
		local maxed = hero ~= nil and hero.grade >= MAX_GRADE
		tile.button.LayoutOrder = index
		tile.maxed.Visible = maxed
		SuperheroTheme.styleHeroGrade(tile.maxLabel, if maxed then MAX_GRADE else 0)
		tile.tag.Visible = not maxed
		if hero == nil then
			tile.tagText.Text = "NEW"
			tile.tag.BackgroundColor3 = COLORS.Gold
			tile.status.Text = "NEW HERO"
			tile.status.TextColor3 = COLORS.GoldLight
		else
			tile.tagText.Text = `+{hero.grade}`
			tile.tag.BackgroundColor3 = COLORS.Emerald
			tile.status.Text = if maxed then "MAXED" else `+{hero.grade} → +{hero.grade + 1}`
			tile.status.TextColor3 = if maxed then COLORS.Muted else COLORS.EmeraldLight
		end
		SuperheroTheme.styleHeroGrade(
			tile.status,
			if hero and not maxed then hero.grade + 1 else 0,
			tile.status.TextColor3
		)
		local picked = crafter.selected == heroId
		tile.stroke.Color = if picked then COLORS.GoldLight else COLORS.Ink
		tile.stroke.Thickness = if picked then 3.5 else 2
	end

	refreshBar(crafter, view)
end

function MythicCrafter.create(menuLayer: Frame, callbacks: Callbacks): MythicCrafter
	local modal = SuperheroTheme.modal({
		name = "CraftMythic",
		title = "CRAFT MYTHIC",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
		showBack = true,
	})
	local content = modal.content

	-- The header: the tokens.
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
	SuperheroTheme.text(
		"Title",
		"CRAFT A MYTHIC HERO",
		COLORS.White,
		UDim2.fromScale(0.13, 0.12),
		UDim2.fromScale(0.6, 0.42),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	SuperheroTheme.text(
		"Hint",
		`{COST} MYTHIC TOKENS MAKE ANY MYTHIC YOU PICK`,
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
	list.Name = "Mythics"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0, 0.195)
	list.Size = UDim2.fromScale(1, 0.625)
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
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP)
	grid.Parent = list

	-- The bar at the bottom: the picked hero, what the craft gives, the cost and CRAFT.
	local bar = Instance.new("Frame")
	bar.Name = "CraftBar"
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
		UDim2.fromScale(0.02, 0.1),
		UDim2.fromScale(0.42, 0.4),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)
	local barGain = SuperheroTheme.text(
		"Gain",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.02, 0.56),
		UDim2.fromScale(0.7, 0.3),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local barCost = SuperheroTheme.text(
		"Cost",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.44, 0.14),
		UDim2.fromScale(0.3, 0.3),
		bar,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)
	local craftButton = SuperheroTheme.arcadeButton({
		name = "Craft",
		text = "CRAFT",
		position = UDim2.fromScale(0.76, 0.12),
		size = UDim2.fromScale(0.22, 0.76),
		parent = bar,
		palette = GOLD,
		zIndex = 7,
	})

	local crafter: MythicCrafter = {
		callbacks = callbacks,
		modal = modal,
		picture = picture,
		countLabel = countLabel,
		list = list,
		grid = grid,
		tiles = {},
		barName = barName,
		barGain = barGain,
		barCost = barCost,
		craftButton = craftButton,
		entry = nil,
		view = nil,
		selected = nil,
		busy = false,
	}

	craftButton.root.Activated:Connect(function()
		local view = crafter.view
		local heroId = crafter.selected
		if crafter.busy then
			return
		end
		if view == nil or heroId == nil then
			SoundPlayer.play("ui_error")
			BagArt.popUp(content, "PICK A MYTHIC FIRST", COLORS.CrimsonLight, 0.8)
			return
		end
		if tokens(crafter) < COST then
			SoundPlayer.play("ui_error")
			BagArt.popUp(content, `NEED {COST} TOKENS`, COLORS.CrimsonLight, 0.8)
			return
		end
		if isMaxed(view, heroId) then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("prog_craft")
		crafter.busy = true
		refresh(crafter)
		callbacks.onCraft(heroId)
	end)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		sizeGrid(crafter)
	end)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(callbacks.onBack)
	end
	modal.closeButton.root.Activated:Connect(callbacks.onClose)
	modal.shade.Activated:Connect(callbacks.onClose)

	return crafter
end

-- Shows the screen for `entry` (the mythic tokens).
function MythicCrafter.show(crafter: MythicCrafter, entry: Entry, view: PlayerView)
	if crafter.entry == nil then
		crafter.list.CanvasPosition = Vector2.zero
	end
	crafter.entry = entry
	crafter.view = view
	refresh(crafter)
	sizeGrid(crafter)
end

-- New numbers: `entry` is the tokens as they are now (nil once there are none left).
function MythicCrafter.setData(crafter: MythicCrafter, view: PlayerView, entry: Entry?)
	crafter.view = view
	if entry then
		crafter.entry = entry
	elseif crafter.entry then
		local gone = table.clone(crafter.entry)
		gone.count = 0
		crafter.entry = gone
	end
	refresh(crafter)
end

-- The server's answer to CRAFT: "Crafted" (the BAG plays the reveal) or "CraftRefused".
function MythicCrafter.answered(crafter: MythicCrafter, kind: string)
	crafter.busy = false
	if kind == "CraftRefused" and crafter.modal.shade.Visible then
		SoundPlayer.play("ui_error")
		BagArt.popUp(crafter.modal.content, "CAN'T CRAFT THAT", COLORS.CrimsonLight, 0.8)
	end
	refresh(crafter)
end

return MythicCrafter
