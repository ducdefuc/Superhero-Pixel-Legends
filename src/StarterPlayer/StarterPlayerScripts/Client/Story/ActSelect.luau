--!strict
-- The story's act select (owner, 2026-12-24: "so its more obvious switching acts is possible"): what
-- PLAY STORY opens, before the campaign map (StoryMenu).
--   • Five comic covers side by side, one an act. The chosen one stands open: its map, its villains in
--     their ultimate poses, its stars on each difficulty, its next stage and ENTER ACT. The others are
--     narrow strips with their number and name, and a tap opens one as the last one closes.
--   • An act that isn't open yet shows its villains as dark shapes, and what opens it.
--   • The acts still to be made (up to the five in StoryConfig.ACT_POWER) are blacked out under hazard
--     tape: COMING SOON. An act gets its real cover by being added to COVERS and StoryDefinitions.ACTS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type Difficulty = StoryConfig.Difficulty

local COLORS = SuperheroTheme.COLORS

export type Callbacks = {
	-- ENTER ACT: the map opens on that act.
	onEnter: (act: number) -> (),
	-- The "<" tab on the left edge: back to the PLAY menu.
	onBack: () -> (),
	-- X, or a tap beside the window.
	onClose: () -> (),
}

-- What the covers show: the player's progress and team power, and the story stage being fought.
export type State = {
	progress: StoryRules.Progress,
	power: number,
	fighting: string?,
}

-- A villain on a cover: where its feet are (a share of the open cover), its size against the lead's,
-- and whether it's turned to look right (the ultimate poses look left).
type Figure = { id: string, x: number, y: number, size: number, right: boolean? }

type Cover = {
	background: string,
	accent: Color3,
	-- From the back to the front: the last one is the lead, whom the closed strip shows.
	cast: { Figure },
	-- Where the lead's face is across the open cover: the closed strip is centered on it.
	face: number,
}

type Drawn = { image: ImageLabel, home: UDim2, sway: number, phase: number }

type Chip = { root: Frame, stroke: UIStroke, name: TextLabel, icon: ImageLabel, text: TextLabel }

type Panel = {
	number: number,
	root: TextButton,
	-- The riveted metal frame: gold on the open cover, steel on the others.
	trim: ImageLabel,
	map: ImageLabel,
	shade: Frame,
	cast: Frame,
	figures: { Drawn },
	face: number,
	strip: Frame,
	stripIcon: ImageLabel,
	stripText: TextLabel,
	stripNew: Frame,
	open: Frame,
	embers: { Frame },
	-- Only on the acts that exist.
	chips: { [Difficulty]: Chip },
	stamp: TextLabel?,
	stampBox: Frame?,
	nextTop: TextLabel?,
	nextBottom: TextLabel?,
	enter: SuperheroTheme.ArcadeButton?,
}

export type ActSelect = {
	modal: SuperheroTheme.Modal,
	panels: { Panel },
	stars: TextLabel,
	chosen: number,
	state: State,
	loop: RBXScriptConnection?,
}

local ActSelect = {}

-- How many acts the story will have.
local ACT_COUNT = #StoryConfig.ACT_POWER

local COVERS: { Cover } = {
	{
		background = "HellsKitchen",
		accent = Color3.fromRGB(150, 74, 232),
		cast = {
			{ id = "Bosspin", x = 0.2, y = 0.685, size = 0.88, right = true },
			{ id = "Symbiote", x = 0.73, y = 0.69, size = 0.86 },
			{ id = "GreenImpBoss", x = 0.47, y = 0.72, size = 1.12 },
		},
		face = 0.387,
	},
	{
		background = "TenRingsTemple",
		accent = Color3.fromRGB(44, 206, 160),
		cast = {
			-- Low enough that the title is over his rocket racks and not his face.
			{ id = "MetalMonger", x = 0.2, y = 0.722, size = 0.84, right = true },
			{ id = "RedDynamo", x = 0.79, y = 0.69, size = 0.95 },
			{ id = "Canto", x = 0.5, y = 0.72, size = 1.06 },
		},
		face = 0.505,
	},
	-- Coming soon: only a dark place, nobody in it.
	{ background = "Infinite", accent = Color3.fromRGB(168, 96, 255), cast = {}, face = 0.5 },
	{ background = "CelestialNezzranMap", accent = Color3.fromRGB(64, 156, 255), cast = {}, face = 0.5 },
	{ background = "CelestialArishMap", accent = Color3.fromRGB(255, 116, 44), cast = {}, face = 0.5 },
}

-- The covers' row, in shares of the window's content.
local ROW_HEIGHT = 0.945
local OPEN_WIDTH = 0.5
local GAP = 0.011
local STRIP_WIDTH = (1 - OPEN_WIDTH - GAP * (ACT_COUNT - 1)) / (ACT_COUNT - 1)
-- An open cover's width over its height, and a strip's. Their insides keep these shapes while a cover
-- opens or closes, so it slides open like a curtain and nothing in it is squeezed.
local OPEN_ASPECT = 1.07
local STRIP_ASPECT = OPEN_ASPECT * STRIP_WIDTH / OPEN_WIDTH
-- The share of the cover's height one pixel of a villain's sheet takes, at size 1.
local PIXEL = 0.00205
-- The frames' pixels grow with the covers: their slice scale for each pixel of the row's height.
local TRIM_SCALE = 0.00115

local TURN = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local EMBERS = 14
local SHAPE_TINT = Color3.fromRGB(12, 10, 22)
local BACK_SHAPE_TINT = Color3.fromRGB(34, 30, 56)
local BACK_TINT = Color3.fromRGB(196, 190, 214)
local LOCKED_MAP = Color3.fromRGB(176, 176, 204)
local CLOSED_MAP = Color3.fromRGB(168, 164, 190)
local SOON_MAP = Color3.fromRGB(104, 100, 128)
-- The black over a COMING SOON act: how clear it is, and its frame's duller steel.
local BLACKOUT_CLEAR = 0.5
local SOON_TRIM = Color3.fromRGB(140, 142, 154)
local ENTER_PALETTE: SuperheroTheme.ButtonPalette =
	{ top = Color3.fromRGB(255, 110, 116), mid = COLORS.Crimson, deep = COLORS.CrimsonDeep, text = COLORS.White }
local LOOK_PALETTE: SuperheroTheme.ButtonPalette =
	{ top = COLORS.SlateLight, mid = COLORS.Slate, deep = COLORS.SlateDeep, text = COLORS.OffWhite }

local DIFFICULTY_COLORS: { [Difficulty]: Color3 } = {
	Normal = COLORS.EmeraldLight,
	Hard = COLORS.AmberLight,
	Nightmare = COLORS.CrimsonLight,
}

local function frame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance, zIndex: number): Frame
	local made = MenuKit.frame(name, color, position, size, parent)
	made.ZIndex = zIndex
	return made
end

-- A clear layer that keeps its shape by its height, whatever its cover's width is.
local function layer(name: string, aspect: number, anchorX: number, parent: Instance, zIndex: number): Frame
	local made = frame(name, COLORS.Ink, UDim2.fromScale(anchorX, 0), UDim2.fromScale(aspect, 1), parent, zIndex)
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.BackgroundTransparency = 1
	made.AnchorPoint = Vector2.new(anchorX, 0)
	return made
end

local function fade(parent: Frame, from: number, to: number, start: number?)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, from),
		NumberSequenceKeypoint.new(math.clamp(start or 0.5, 0.01, 0.99), from + (to - from) * 0.55),
		NumberSequenceKeypoint.new(1, to),
	})
	gradient.Parent = parent
end

-- A strip of yellow and black hazard tape.
local function tape(parent: Frame, y: number, height: number, bars: number, zIndex: number): Frame
	local made = frame("Tape", COLORS.Gold, UDim2.fromScale(0, y), UDim2.fromScale(1, height), parent, zIndex)
	made.ClipsDescendants = true
	for index = 0, bars do
		local bar = frame(
			"Bar",
			COLORS.Ink,
			UDim2.fromScale((index + 0.5) / bars, 0.5),
			UDim2.fromScale(0.5 / bars, 3),
			made,
			1
		)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Rotation = 35
	end
	return made
end

-- Draws the cast in their ultimate poses. Every cell of a sheet has the feet at its bottom middle.
local function drawCast(cast: Frame, figures: { Figure }): { Drawn }
	local drawn = {}
	for index, figure in figures do
		local art = SpriteSheets.enemies[figure.id]
		if art == nil then
			continue
		end
		local at = (art.ultimate or art.attack) - 1
		local inImage = at % art.perImage
		local cell = art.cellSize
		local corner = Vector2.new(inImage % art.columns * cell.X, inImage // art.columns * cell.Y)
		local image = Instance.new("ImageLabel")
		image.Name = figure.id
		image.BackgroundTransparency = 1
		image.AnchorPoint = Vector2.new(0.5, 1)
		image.Image = art.images[at // art.perImage + 1]
		image.ResampleMode = Enum.ResamplerMode.Pixelated
		image.ImageRectOffset = if figure.right then corner + Vector2.new(cell.X, 0) else corner
		image.ImageRectSize = if figure.right then Vector2.new(-cell.X, cell.Y) else cell
		image.Size = UDim2.fromScale(cell.X * PIXEL * figure.size / OPEN_ASPECT, cell.Y * PIXEL * figure.size)
		image.Position = UDim2.fromScale(figure.x, figure.y)
		image.ZIndex = index
		image.Parent = cast
		table.insert(drawn, {
			image = image,
			home = image.Position,
			sway = if index == #figures then 0.009 else 0.005,
			phase = index * 1.9,
		})
	end
	return drawn
end

-- The gold plate with the act's number, top left on an open cover.
local function numberPlate(number: number, parent: Frame)
	local plate = frame("Number", COLORS.White, UDim2.fromScale(0.035, 0.035), UDim2.fromScale(0.2, 0.082), parent, 3)
	SuperheroTheme.corner(plate, 3)
	SuperheroTheme.gradient(plate, COLORS.GoldLight, COLORS.Amber, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 2)
	SuperheroTheme.text(
		"Text",
		`ACT {number}`,
		COLORS.Ink,
		UDim2.fromScale(0.08, 0.12),
		UDim2.fromScale(0.84, 0.76),
		plate,
		{ strokeThickness = 0, zIndex = 4 }
	)
end

-- The cover's masthead: the act's name in two lines, all the letters one size.
local function masthead(name: string, color: Color3, parent: Frame)
	local first, second = string.match(name, "^(%S+)%s+(.+)$")
	local text = if first and second then `{first}\n{second}` else name
	local made = SuperheroTheme.text(
		"Masthead",
		text,
		color,
		UDim2.fromScale(0.035, 0.125),
		UDim2.fromScale(0.93, if first then 0.185 else 0.1),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 3, zIndex = 3 }
	)
	made.TextYAlignment = Enum.TextYAlignment.Top
	made.LineHeight = 0.94
end

local function buildChip(difficulty: Difficulty, index: number, parent: Frame): Chip
	local root = frame(
		difficulty,
		Color3.fromRGB(12, 17, 34),
		UDim2.fromScale(0.035 + (index - 1) * 0.3165, 0.735),
		UDim2.fromScale(0.297, 0.115),
		parent,
		3
	)
	root.BackgroundTransparency = 0.12
	SuperheroTheme.corner(root, 3)
	local stroke = SuperheroTheme.stroke(root, DIFFICULTY_COLORS[difficulty], 1.6)
	local name = SuperheroTheme.text(
		"Name",
		StoryConfig.RULES[difficulty].name,
		DIFFICULTY_COLORS[difficulty],
		UDim2.fromScale(0.05, 0.08),
		UDim2.fromScale(0.9, 0.4),
		root,
		{ strokeThickness = 1.5, zIndex = 4 }
	)
	local icon =
		SuperheroTheme.icon("Icon", UiIcons.Star, UDim2.fromScale(0.13, 0.73), UDim2.fromScale(0.16, 0.42), root)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.ZIndex = 4
	local text = SuperheroTheme.text(
		"Stars",
		"0/129",
		COLORS.White,
		UDim2.fromScale(0.31, 0.54),
		UDim2.fromScale(0.6, 0.38),
		root,
		{ strokeThickness = 1.5, zIndex = 4 }
	)
	return { root = root, stroke = stroke, name = name, icon = icon, text = text }
end

local function buildPanel(number: number, row: Frame, onChoose: () -> (), onEnter: () -> ()): Panel
	local cover = COVERS[number] or COVERS[#COVERS]
	local act = StoryDefinitions.ACTS[number]

	local root = Instance.new("TextButton")
	root.Name = `Act{number}`
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = COLORS.Ink
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.ZIndex = 6
	root.Parent = row
	SuperheroTheme.corner(root, 5)
	local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, 10, 0.4)
	-- The cover cuts off what's outside it, so the frame sits right on its edge.
	trim.Position = UDim2.fromScale(0, 0)
	trim.Size = UDim2.fromScale(1, 1)

	local map = Instance.new("ImageLabel")
	map.Name = "Map"
	map.BackgroundTransparency = 1
	map.AnchorPoint = Vector2.new(0.5, 0.5)
	map.Position = UDim2.fromScale(0.5, 0.5)
	map.Size = UDim2.fromScale(1.08, 1.08)
	map.Image = SpriteSheets.backgrounds[cover.background].image
	map.ScaleType = Enum.ScaleType.Crop
	map.ResampleMode = Enum.ResamplerMode.Pixelated
	map.ZIndex = 1
	map.Parent = root

	-- The act's color, rising from the floor behind its villains.
	local glow = frame("Glow", cover.accent, UDim2.fromScale(0, 0.18), UDim2.fromScale(1, 0.56), root, 2)
	fade(glow, 1, if act then 0.55 else 0.72)

	local castLayer = layer("Cast", OPEN_ASPECT, 0.5, root, 3)
	local figures = drawCast(castLayer, cover.cast)

	local embers = {}
	local emberLayer = layer("Embers", OPEN_ASPECT, 0.5, root, 4)
	for index = 1, EMBERS do
		local ember = frame(
			"Ember",
			if index % 3 == 0 then COLORS.White else cover.accent:Lerp(COLORS.White, 0.35),
			UDim2.fromScale(0, 0),
			UDim2.fromOffset(if index % 2 == 0 then 3 else 4, if index % 2 == 0 then 3 else 4),
			emberLayer,
			1
		)
		table.insert(embers, ember)
	end

	-- Dark at the top for the name and at the bottom for the rest.
	local top = frame("TopShade", COLORS.Ink, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.36), root, 5)
	fade(top, 0.12, 1)
	local shade = frame("Shade", COLORS.Ink, UDim2.fromScale(0, 0.52), UDim2.fromScale(1, 0.48), root, 5)
	fade(shade, 1, 0.02, 0.42)
	if act == nil then
		local blackout = frame("Blackout", Color3.new(0, 0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), root, 6)
		blackout.BackgroundTransparency = BLACKOUT_CLEAR
	end

	-- Closed: the number, the name running up the strip, and its stars or a lock.
	local strip = layer("Strip", STRIP_ASPECT, 0.5, root, 7)
	SuperheroTheme.text(
		"Number",
		tostring(number),
		if act then COLORS.GoldLight else COLORS.Muted,
		UDim2.fromScale(0.1, 0.025),
		UDim2.fromScale(0.8, 0.135),
		strip,
		{ strokeThickness = 3, zIndex = 2 }
	)
	local first, second = string.match(if act then act.name else "COMING SOON", "^(%S+)%s+(.+)$")
	local name = SuperheroTheme.text(
		"Name",
		if first and second then `{first}\n{second}` elseif act then act.name else "",
		if act then COLORS.White else COLORS.GoldLight,
		UDim2.fromScale(0.5, 0.62),
		UDim2.fromScale(0.46 / STRIP_ASPECT, 0.56 * STRIP_ASPECT),
		strip,
		{ strokeThickness = 2.4, zIndex = 2 }
	)
	name.AnchorPoint = Vector2.new(0.5, 0.5)
	name.Rotation = -90
	local stripIcon =
		SuperheroTheme.icon("Icon", UiIcons.Star, UDim2.fromScale(0.5, 0.893), UDim2.fromScale(0.27, 0.07), strip)
	stripIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	stripIcon.ZIndex = 2
	local stripText = SuperheroTheme.text(
		"Stars",
		"",
		COLORS.White,
		UDim2.fromScale(0.1, 0.929),
		UDim2.fromScale(0.8, 0.04),
		strip,
		{ strokeThickness = 1.5, zIndex = 2 }
	)
	local stripNew = frame("New", COLORS.Crimson, UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.78, 0.062), strip, 3)
	stripNew.AnchorPoint = Vector2.new(0.5, 0.5)
	stripNew.Visible = false
	SuperheroTheme.corner(stripNew, 3)
	SuperheroTheme.stroke(stripNew, COLORS.White, 1.6)
	SuperheroTheme.text(
		"Text",
		"NEW!",
		COLORS.White,
		UDim2.fromScale(0.08, 0.12),
		UDim2.fromScale(0.84, 0.76),
		stripNew,
		{ strokeThickness = 1.5, zIndex = 4 }
	)

	-- Open.
	local open = layer("Open", OPEN_ASPECT, 0, root, 8)
	open.Visible = false
	numberPlate(number, open)

	local panel: Panel = {
		number = number,
		root = root,
		trim = trim,
		map = map,
		shade = shade,
		cast = castLayer,
		figures = figures,
		face = cover.face,
		strip = strip,
		stripIcon = stripIcon,
		stripText = stripText,
		stripNew = stripNew,
		open = open,
		embers = embers,
		chips = {} :: any,
		stamp = nil,
		stampBox = nil,
		nextTop = nil,
		nextBottom = nil,
		enter = nil,
	}
	root.Activated:Connect(onChoose)
	root.MouseEnter:Connect(function()
		if panel.strip.Visible then
			SoundPlayer.play("ui_hover")
			TweenService:Create(map, TweenInfo.new(0.16), { Size = UDim2.fromScale(1.2, 1.2) }):Play()
		end
	end)
	root.MouseLeave:Connect(function()
		TweenService:Create(map, TweenInfo.new(0.2), { Size = UDim2.fromScale(1.08, 1.08) }):Play()
	end)

	if act == nil then
		-- Hazard tape across the cover, with COMING SOON on a plate in the middle of it.
		tape(strip, 0.185, 0.028, 5, 2)
		tape(open, 0.4, 0.04, 14, 3)
		tape(open, 0.62, 0.04, 14, 3)
		local plate = frame("Plate", COLORS.Ink, UDim2.fromScale(0, 0.44), UDim2.fromScale(1, 0.18), open, 3)
		plate.BackgroundTransparency = 0.08
		SuperheroTheme.text(
			"ComingSoon",
			"COMING SOON",
			COLORS.GoldLight,
			UDim2.fromScale(0.05, 0.12),
			UDim2.fromScale(0.9, 0.76),
			plate,
			{ strokeThickness = 3, zIndex = 4 }
		)
		SuperheroTheme.text(
			"Teaser",
			"NEW VILLAINS, MAPS AND GEAR\nARE ON THE WAY",
			COLORS.OffWhite,
			UDim2.fromScale(0.06, 0.74),
			UDim2.fromScale(0.88, 0.13),
			open,
			{ strokeThickness = 2, zIndex = 3 }
		)
		local mystery = SuperheroTheme.text(
			"Mystery",
			"???",
			COLORS.White,
			UDim2.fromScale(0.035, 0.14),
			UDim2.fromScale(0.5, 0.15),
			open,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 3, zIndex = 3 }
		)
		mystery.TextTransparency = 0.1
		stripIcon.Image = UiIcons.Lock
		return panel
	end

	masthead(act.name, COLORS.White, open)

	-- What the act is to the player now: NEXT UP, NEW!, LOCKED, COMPLETE...
	local stampBox =
		frame("Stamp", COLORS.EmeraldDeep, UDim2.fromScale(0.965, 0.035), UDim2.fromScale(0.34, 0.082), open, 3)
	stampBox.AnchorPoint = Vector2.new(1, 0)
	SuperheroTheme.corner(stampBox, 3)
	SuperheroTheme.stroke(stampBox, COLORS.Ink, 2)
	panel.stampBox = stampBox
	panel.stamp = SuperheroTheme.text(
		"Text",
		"",
		COLORS.White,
		UDim2.fromScale(0.06, 0.16),
		UDim2.fromScale(0.88, 0.68),
		stampBox,
		{ strokeThickness = 1.6, zIndex = 4 }
	)

	for index, difficulty in StoryConfig.DIFFICULTIES do
		panel.chips[difficulty] = buildChip(difficulty, index, open)
	end

	panel.nextTop = SuperheroTheme.text(
		"NextTop",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.035, 0.872),
		UDim2.fromScale(0.46, 0.052),
		open,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 3 }
	)
	panel.nextBottom = SuperheroTheme.text(
		"NextBottom",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.035, 0.929),
		UDim2.fromScale(0.46, 0.043),
		open,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 3 }
	)
	local enter = SuperheroTheme.arcadeButton({
		name = "Enter",
		text = `ENTER ACT {number}`,
		position = UDim2.fromScale(0.965, 0.866),
		size = UDim2.fromScale(0.44, 0.112),
		anchor = Vector2.new(1, 0),
		parent = open,
		palette = ENTER_PALETTE,
		zIndex = 5,
	})
	enter.root.Activated:Connect(onEnter)
	panel.enter = enter
	return panel
end

-- Where a cover sits in the row and how wide it is, with act `chosen` open.
local function place(number: number, chosen: number): (UDim2, UDim2)
	local x = (number - 1) * (STRIP_WIDTH + GAP) + (if number > chosen then OPEN_WIDTH - STRIP_WIDTH else 0)
	return UDim2.fromScale(x, 0), UDim2.fromScale(if number == chosen then OPEN_WIDTH else STRIP_WIDTH, 1)
end

-- Opens the chosen cover and closes the others, sliding (`slide`) or at once.
local function arrange(menu: ActSelect, slide: boolean)
	for _, panel in menu.panels do
		local position, size = place(panel.number, menu.chosen)
		local isOpen = panel.number == menu.chosen
		-- A strip shows its lead in the middle, an open cover the whole cast.
		local anchor = Vector2.new(if isOpen then 0.5 else panel.face, 0)
		if slide then
			TweenService:Create(panel.root, TURN, { Position = position, Size = size }):Play()
			TweenService:Create(panel.cast, TURN, { AnchorPoint = anchor }):Play()
		else
			panel.root.Position, panel.root.Size = position, size
			panel.cast.AnchorPoint = anchor
		end
		panel.open.Visible = isOpen
		panel.strip.Visible = not isOpen
		for _, ember in panel.embers do
			ember.Visible = isOpen
		end
	end
end

local function setStamp(panel: Panel, text: string, color: Color3?)
	local box, label = panel.stampBox, panel.stamp
	if box and label then
		box.Visible = color ~= nil
		box.BackgroundColor3 = color or COLORS.Ink
		label.Text = text
	end
end

-- Writes the player's progress on the covers.
local function refresh(menu: ActSelect)
	local progress = menu.state.progress
	for _, panel in menu.panels do
		local isOpen = panel.number == menu.chosen
		local soon = StoryDefinitions.ACTS[panel.number] == nil
		SuperheroTheme.setTrim(panel.trim, isOpen, if soon and not isOpen then SOON_TRIM else nil)
	end
	local nextKey = StoryRules.nextStage(progress)
	local nextAct = if nextKey then (StoryDefinitions.numbers(nextKey)) else 0
	local fighting = menu.state.fighting
	local fightingAct = if fighting then (StoryDefinitions.numbers(fighting)) else 0
	local allStars, allMost = 0, 0
	for _, panel in menu.panels do
		local number = panel.number
		local isOpen = number == menu.chosen
		if StoryDefinitions.ACTS[number] == nil then
			panel.map.ImageColor3 = SOON_MAP
			continue
		end
		local unlocked = StoryRules.actOpen(progress, number)
		panel.map.ImageColor3 = if not unlocked then LOCKED_MAP elseif isOpen then COLORS.White else CLOSED_MAP
		for index, figure in panel.figures do
			local lead = index == #panel.figures
			figure.image.ImageColor3 = if unlocked
				then (if lead then COLORS.White else BACK_TINT)
				else (if lead then SHAPE_TINT else BACK_SHAPE_TINT)
		end

		local stars, most = 0, 0
		for _, difficulty in StoryConfig.DIFFICULTIES do
			local have, max = StoryRules.actStars(progress, difficulty, number)
			stars += have
			most += max
			local chip = panel.chips[difficulty]
			local ready = StoryRules.difficultyOpen(progress, difficulty, number, 1)
			local done = StoryRules.difficultyCleared(progress, difficulty, number)
			local color = DIFFICULTY_COLORS[difficulty]
			chip.name.TextColor3 = if ready then color else COLORS.Muted
			chip.stroke.Color = if have >= max then COLORS.Gold elseif ready then color else COLORS.SteelDeep
			chip.icon.Image = if not ready
				then UiIcons.Lock
				elseif done and have < max then UiIcons.Check
				else UiIcons.Star
			chip.text.Text = if ready then `{have}/{max}` else "LOCKED"
			chip.text.TextColor3 = if have >= max then COLORS.GoldLight elseif ready then COLORS.White else COLORS.Muted
		end
		allStars += stars
		allMost += most

		local isNew = unlocked and stars == 0 and number > 1
		panel.stripIcon.Image = if unlocked then UiIcons.Star else UiIcons.Lock
		panel.stripText.Text = if unlocked then `{stars}/{most}` else "LOCKED"
		panel.stripText.TextColor3 = if stars >= most then COLORS.GoldLight else COLORS.White
		panel.stripNew.Visible = isNew

		if not unlocked then
			setStamp(panel, "LOCKED", COLORS.SlateDeep)
		elseif number == fightingAct then
			setStamp(panel, "IN BATTLE", COLORS.Crimson)
		elseif isNew then
			setStamp(panel, "NEW!", COLORS.Crimson)
		elseif stars >= most then
			setStamp(panel, "ALL STARS", COLORS.GoldDeep)
		elseif number == nextAct then
			setStamp(panel, "NEXT UP", COLORS.EmeraldDeep)
		else
			setStamp(panel, "", nil)
		end

		local nextTop, nextBottom, enter = panel.nextTop, panel.nextBottom, panel.enter
		if nextTop == nil or nextBottom == nil or enter == nil then
			continue
		end
		local key, difficulty = StoryRules.nextStage(progress, number)
		if not unlocked then
			nextTop.Text = `CLEAR ACT {number - 1}`
			nextTop.TextColor3 = COLORS.CrimsonLight
			nextBottom.Text = `ON {StoryConfig.RULES[StoryConfig.NEXT_ACT_AFTER].name} TO OPEN IT`
			nextBottom.TextColor3 = COLORS.OffWhite
		elseif key and difficulty then
			local power = StoryRules.recommendedPower(StoryRules.level(key, difficulty))
			nextTop.Text = `NEXT: {StoryDefinitions.label(key)} {StoryConfig.RULES[difficulty].name}`
			nextTop.TextColor3 = DIFFICULTY_COLORS[difficulty]
			nextBottom.Text = `POWER {SuperheroTheme.powerText(power, true)}`
			nextBottom.TextColor3 = if menu.state.power >= power
				then COLORS.EmeraldLight
				elseif menu.state.power >= power * 0.75 then COLORS.AmberLight
				else COLORS.CrimsonLight
		else
			nextTop.Text = "EVERY STAGE WON"
			nextTop.TextColor3 = COLORS.GoldLight
			nextBottom.Text = if stars < most then `{most - stars} STARS TO GO` else "AND EVERY STAR EARNED"
			nextBottom.TextColor3 = COLORS.OffWhite
		end
		enter.setText(if unlocked then `ENTER ACT {number}` else "LOOK INSIDE")
		enter.setPalette(if unlocked then ENTER_PALETTE else LOOK_PALETTE)
	end
	menu.stars.Text = `STORY STARS {allStars}/{allMost}`
end

-- The open cover breathes: its villains sway, its map drifts and embers rise.
local function animate(menu: ActSelect)
	if menu.loop then
		return
	end
	local start = os.clock()
	menu.loop = RunService.RenderStepped:Connect(function()
		local now = os.clock() - start
		local panel = menu.panels[menu.chosen]
		for _, figure in panel.figures do
			local lift = math.sin(now * 1.7 + figure.phase) * figure.sway
			figure.image.Position = figure.home + UDim2.fromScale(0, lift)
		end
		panel.map.Position = UDim2.fromScale(0.5 + math.sin(now * 0.32) * 0.03, 0.5)
		for index, ember in panel.embers do
			local life = (now * (0.1 + index % 5 * 0.024) + index * 0.377) % 1
			local x = (index * 0.618) % 1 + math.sin(now * 0.9 + index) * 0.018
			ember.Position = UDim2.fromScale(x, 0.78 - life * 0.66)
			ember.BackgroundTransparency = 0.15 + math.abs(life - 0.35) * 1.3
		end
		local pulse = 1 + math.sin(now * 5) * 0.05
		for _, other in menu.panels do
			if other.stripNew.Visible then
				other.stripNew.Size = UDim2.fromScale(0.78 * pulse, 0.062 * pulse)
			end
		end
	end)
end

local function hide(menu: ActSelect)
	menu.modal.shade.Visible = false
	if menu.loop then
		menu.loop:Disconnect()
		menu.loop = nil
	end
end

function ActSelect.create(menuLayer: Frame, callbacks: Callbacks): ActSelect
	local modal = SuperheroTheme.modal({
		name = "ActSelect",
		title = "CHOOSE YOUR ACT",
		parent = menuLayer,
		size = UDim2.fromScale(0.93, 0.87),
		showBack = true,
	})
	local menu: ActSelect

	local row = frame("Acts", COLORS.Ink, UDim2.fromScale(0, 0), UDim2.fromScale(1, ROW_HEIGHT), modal.content, 6)
	row.BackgroundTransparency = 1
	local panels = {}
	for number = 1, ACT_COUNT do
		table.insert(
			panels,
			buildPanel(number, row, function()
				if menu.chosen ~= number then
					SoundPlayer.play("ui_tab")
					menu.chosen = number
					arrange(menu, true)
					refresh(menu)
				end
			end, function()
				SoundPlayer.play("ui_click")
				hide(menu)
				callbacks.onEnter(number)
			end)
		)
	end

	SuperheroTheme.text(
		"Hint",
		"TAP AN ACT TO OPEN ITS COVER",
		COLORS.Muted,
		UDim2.fromScale(0, 0.962),
		UDim2.fromScale(0.6, 0.036),
		modal.content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local stars = SuperheroTheme.text(
		"StoryStars",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.6, 0.962),
		UDim2.fromScale(0.4, 0.036),
		modal.content,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)

	menu = {
		modal = modal,
		panels = panels,
		stars = stars,
		chosen = 1,
		state = { progress = {}, power = 0, fighting = nil },
		loop = nil,
	}
	arrange(menu, false)
	refresh(menu)
	local function scaleTrims()
		for _, panel in menu.panels do
			panel.trim.SliceScale = math.max(row.AbsoluteSize.Y * TRIM_SCALE, 0.2)
		end
	end
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(scaleTrims)
	scaleTrims()

	local function close()
		if ActSelect.isOpen(menu) then
			hide(menu)
			SoundPlayer.play("ui_modal_close")
			callbacks.onClose()
		end
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(function()
			if ActSelect.isOpen(menu) then
				hide(menu)
				SoundPlayer.play("ui_click")
				callbacks.onBack()
			end
		end)
	end
	return menu
end

-- Opens it on an act, or on the one with the stage being fought or the next stage to play (the newest
-- act once everything is won).
function ActSelect.open(menu: ActSelect, state: State, act: number?)
	menu.state = state
	local key = state.fighting or StoryRules.nextStage(state.progress)
	menu.chosen =
		math.clamp(act or (if key then (StoryDefinitions.numbers(key)) else #StoryDefinitions.ACTS), 1, ACT_COUNT)
	arrange(menu, false)
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	-- The covers land one after the other.
	for _, panel in menu.panels do
		local home = panel.root.Position
		panel.root.Position = home + UDim2.fromScale(0, 0.09)
		TweenService:Create(
			panel.root,
			TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, panel.number * 0.035),
			{ Position = home }
		):Play()
	end
	SoundPlayer.play("ui_modal_open")
	animate(menu)
end

-- New progress while it's open.
function ActSelect.update(menu: ActSelect, state: State)
	menu.state = state
	refresh(menu)
end

-- Closes it without a word to the callbacks (the caller goes somewhere else).
function ActSelect.close(menu: ActSelect)
	hide(menu)
end

function ActSelect.isOpen(menu: ActSelect): boolean
	return menu.modal.shade.Visible
end

return ActSelect
