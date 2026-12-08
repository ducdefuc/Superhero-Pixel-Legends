--!strict
-- The Heroes menu, opened with the HEROES button under the level panel. The battle keeps going
-- behind it. It has:
-- - the team: four slots, front first. Tap a slot, then a hero the player owns, to put that hero
--   there (a hero already in the team swaps places with the one in the slot).
-- - the index: every hero in the game, best rarity first, like a collector's index. Heroes the
--   player doesn't own yet are dark silhouettes with their name and rarity.
-- - the details of the hero last tapped: picture, rarity, level and XP, stats, ultimate, and LEVEL
--   UP, which spends XP scrolls. The server does the levelling; the menu shows the new numbers
--   when they come.
-- Team changes stay here until the menu closes. Then the team goes to the server, which restarts
-- the wave with it if it or its heroes' levels changed (BattleView shows TEAM UPDATED).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

type PlayerView = PlayerDataTypes.PlayerView
type HeroSave = PlayerDataTypes.HeroSave

local PANEL_COLOR = Color3.fromRGB(28, 18, 50)
local BOX_COLOR = Color3.fromRGB(40, 28, 70)
local TILE_COLOR = Color3.fromRGB(56, 38, 96)
local LOCKED_COLOR = Color3.fromRGB(32, 28, 42)
local TRACK_COLOR = Color3.fromRGB(16, 10, 28)
local GOLD = Color3.fromRGB(240, 196, 70)
local XP_COLOR = Color3.fromRGB(90, 230, 170)
local MUTED = Color3.fromRGB(150, 140, 170)
local DARK_TEXT = Color3.fromRGB(52, 30, 90)
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local RARITY_COLORS: { [string]: Color3 } = {
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 100, 255),
	Legendary = Color3.fromRGB(255, 170, 40),
	Mythic = Color3.fromRGB(255, 70, 110),
}
local RARITY_RANK: { [string]: number } = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4 }
local SCROLL_COLORS: { [string]: Color3 } = {
	small = Color3.fromRGB(120, 220, 120),
	medium = Color3.fromRGB(80, 170, 255),
	large = Color3.fromRGB(200, 110, 255),
}
local SCROLL_LETTERS: { [string]: string } = { small = "S", medium = "M", large = "L" }

local TEAM_SIZE = #BattleConfig.HERO_HOME_X

-- The panel, in canvas fractions, and the index inside it, in panel fractions.
local PANEL_SIZE = Vector2.new(0.94, 0.9)
local INDEX_POSITION = Vector2.new(0.02, 0.415)
local INDEX_SIZE = Vector2.new(0.58, 0.565)
local INDEX_COLUMNS = 5
-- The gap between the index's tiles, as a share of the index's width, and a tile's width over its
-- height.
local TILE_GAP = 0.014
local TILE_ASPECT = 0.8

local LEVEL_UP_POP_TIME = 1.2

export type Callbacks = {
	onLevelUp: (heroId: string) -> (),
	-- The menu closed; `team` is the team it shows, front first.
	onClose: (team: { string }) -> (),
}

type Slot = {
	button: TextButton,
	stroke: UIStroke,
	icon: ImageLabel,
	name: TextLabel,
	level: TextLabel,
}

type Tile = {
	button: TextButton,
	stroke: UIStroke,
	icon: ImageLabel,
	name: TextLabel,
	stars: TextLabel,
	level: TextLabel,
	badge: TextLabel,
}

type Detail = {
	picture: ImageLabel,
	name: TextLabel,
	stars: TextLabel,
	kind: TextLabel,
	level: TextLabel,
	xpFill: Frame,
	xpText: TextLabel,
	stats: { TextLabel },
	ultimateName: TextLabel,
	ultimateText: TextLabel,
	levelUp: TextButton,
	cost: TextLabel,
}

export type HeroesMenu = {
	callbacks: Callbacks,
	openButton: TextButton,
	shade: TextButton,
	panelScale: UIScale,
	collected: TextLabel,
	teamPower: TextLabel,
	scrolls: { [string]: TextLabel },
	hint: TextLabel,
	slots: { Slot },
	order: { string },
	tiles: { [string]: Tile },
	detail: Detail,
	view: PlayerView?,
	-- The team as the menu shows it; it goes to the server when the menu closes.
	draft: { string },
	selectedSlot: number?,
	selectedHero: string?,
	-- Whether LEVEL UP can be pressed for the hero shown.
	canLevelUp: boolean,
}

local HeroesMenu = {}

local function frame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

local function label(
	name: string,
	text: string,
	color: Color3,
	position: UDim2,
	size: UDim2,
	parent: Instance
): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Font = Enum.Font.Arcade
	made.Text = text
	made.TextScaled = true
	made.TextColor3 = color
	made.TextStrokeColor3 = BLACK
	made.TextStrokeTransparency = 0
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local made = Instance.new("UIStroke")
	made.Color = color
	made.Thickness = thickness
	made.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	made.Parent = parent
	return made
end

local function corner(parent: Instance, radius: number)
	local made = Instance.new("UICorner")
	made.CornerRadius = UDim.new(radius, 0)
	made.Parent = parent
end

local function blankButton(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): TextButton
	local made = Instance.new("TextButton")
	made.Name = name
	made.Text = ""
	made.AutoButtonColor = false
	made.BackgroundColor3 = color
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

local function textButton(name: string, text: string, position: UDim2, size: UDim2, parent: Instance): TextButton
	local made = blankButton(name, BOX_COLOR, position, size, parent)
	made.AutoButtonColor = true
	made.Font = Enum.Font.Arcade
	made.Text = text
	made.TextScaled = true
	made.TextColor3 = GOLD
	corner(made, 0.15)
	stroke(made, GOLD, 3)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.2, 0)
	padding.PaddingBottom = UDim.new(0.2, 0)
	padding.PaddingLeft = UDim.new(0.08, 0)
	padding.PaddingRight = UDim.new(0.08, 0)
	padding.Parent = made
	return made
end

-- A square picture of a hero (its head icon, or its card picture), fitted inside its box.
local function portrait(name: string, position: UDim2, size: UDim2, parent: Instance, square: boolean): ImageLabel
	local made = Instance.new("ImageLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.ResampleMode = Enum.ResamplerMode.Pixelated
	made.ScaleType = Enum.ScaleType.Fit
	made.Position = position
	made.Size = size
	made.Parent = parent
	if square then
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = made
	end
	return made
end

-- Shows the hero's art in `image`: in color if the player owns the hero, a dark silhouette if not.
local function showArt(image: ImageLabel, heroId: string?, owned: boolean, card: boolean)
	if heroId == nil then
		image.Image = ""
		image.BackgroundTransparency = 1
		return
	end
	local art = SpriteSheets.heroes[heroId]
	local source = if art == nil then "" elseif card then art.card.image else art.icon.image
	image.Image = source
	-- A hero without art yet shows as a block of its color.
	image.BackgroundTransparency = if source == "" then 0 else 1
	image.BackgroundColor3 = if owned then HeroDefinitions[heroId].color else LOCKED_COLOR
	image.ImageColor3 = if owned then WHITE else BLACK
end

local function withCommas(value: number): string
	local text = tostring(math.floor(value))
	local result = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (result:gsub("^,", ""))
end

local function stars(heroId: string): string
	return string.rep("★", HeroStats.STARS[HeroDefinitions[heroId].rarity] or 0)
end

-- Every hero id, best rarity first, then by name.
local function heroOrder(): { string }
	local ids = {}
	for heroId in HeroDefinitions do
		table.insert(ids, heroId)
	end
	table.sort(ids, function(a: string, b: string): boolean
		local rankA = RARITY_RANK[HeroDefinitions[a].rarity] or 0
		local rankB = RARITY_RANK[HeroDefinitions[b].rarity] or 0
		if rankA ~= rankB then
			return rankA > rankB
		end
		return HeroDefinitions[a].name < HeroDefinitions[b].name
	end)
	return ids
end

local function owned(menu: HeroesMenu, heroId: string): HeroSave?
	local view = menu.view
	return if view then view.heroes[heroId] else nil
end

local function buildHeader(panel: Frame): (TextLabel, TextLabel, { [string]: TextLabel }, TextButton)
	label("Title", "HEROES", GOLD, UDim2.fromScale(0.02, 0.025), UDim2.fromScale(0.14, 0.065), panel)
	local collected = label("Collected", "", WHITE, UDim2.fromScale(0.17, 0.037), UDim2.fromScale(0.2, 0.042), panel)
	local teamPower = label("TeamPower", "", GOLD, UDim2.fromScale(0.38, 0.037), UDim2.fromScale(0.22, 0.042), panel)

	local scrolls: { [string]: TextLabel } = {}
	for index, kind in HeroStats.SCROLL_ORDER do
		local chip = frame(
			`Scroll_{kind}`,
			BOX_COLOR,
			UDim2.fromScale(0.62 + (index - 1) * 0.095, 0.03),
			UDim2.fromScale(0.085, 0.058),
			panel
		)
		chip.BackgroundTransparency = 1
		local mark = frame("Mark", SCROLL_COLORS[kind], UDim2.fromScale(0, 0.5), UDim2.fromScale(0.4, 0.8), chip)
		mark.AnchorPoint = Vector2.new(0, 0.5)
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.Parent = mark
		corner(mark, 0.2)
		stroke(mark, BLACK, 2)
		local letter =
			label("Letter", SCROLL_LETTERS[kind], DARK_TEXT, UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8), mark)
		letter.TextStrokeTransparency = 1
		letter.TextXAlignment = Enum.TextXAlignment.Center
		scrolls[kind] = label("Count", "0", WHITE, UDim2.fromScale(0.42, 0.15), UDim2.fromScale(0.58, 0.7), chip)
	end

	local close = textButton("Close", "X", UDim2.fromScale(0.985, 0.022), UDim2.fromScale(0.045, 0.08), panel)
	close.AnchorPoint = Vector2.new(1, 0)
	return collected, teamPower, scrolls, close
end

local function buildSlot(index: number, panel: Frame): Slot
	local button = blankButton(
		`Slot{index}`,
		BOX_COLOR,
		UDim2.fromScale(0.02 + (index - 1) * 0.147, 0.17),
		UDim2.fromScale(0.14, 0.17),
		panel
	)
	corner(button, 0.1)
	local edge = stroke(button, MUTED, 2)
	local icon = portrait("Icon", UDim2.fromScale(0.04, 0.5), UDim2.fromScale(0.42, 0.84), button, true)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	local name = label("Name", "", WHITE, UDim2.fromScale(0.52, 0.1), UDim2.fromScale(0.45, 0.46), button)
	name.TextWrapped = true
	local level = label("Level", "", GOLD, UDim2.fromScale(0.52, 0.6), UDim2.fromScale(0.45, 0.28), button)
	-- The slot's place in the line: 1 is the front.
	local number =
		label("Number", tostring(index), MUTED, UDim2.fromScale(0.02, 0.02), UDim2.fromScale(0.14, 0.26), button)
	number.ZIndex = 2
	return { button = button, stroke = edge, icon = icon, name = name, level = level }
end

-- A tile in the index. layoutIndex places it.
local function buildTile(heroId: string, list: ScrollingFrame): Tile
	local button = blankButton(heroId, TILE_COLOR, UDim2.new(), UDim2.new(), list)
	corner(button, 0.08)
	local edge = stroke(button, MUTED, 2)
	local icon = portrait("Icon", UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.8, 0.6), button, true)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	local name = label("Name", "", WHITE, UDim2.fromScale(0.05, 0.62), UDim2.fromScale(0.9, 0.17), button)
	name.TextXAlignment = Enum.TextXAlignment.Center
	name.TextWrapped = true
	local starLabel =
		label("Stars", stars(heroId), WHITE, UDim2.fromScale(0.05, 0.79), UDim2.fromScale(0.9, 0.1), button)
	starLabel.Font = Enum.Font.GothamBlack
	starLabel.TextXAlignment = Enum.TextXAlignment.Center
	local level = label("Level", "", GOLD, UDim2.fromScale(0.05, 0.89), UDim2.fromScale(0.9, 0.09), button)
	level.TextXAlignment = Enum.TextXAlignment.Center
	-- The hero's slot number while it's in the team.
	local badge = label("Badge", "", DARK_TEXT, UDim2.fromScale(0.04, 0.03), UDim2.fromScale(0.22, 0.17), button)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = GOLD
	badge.TextStrokeTransparency = 1
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.ZIndex = 2
	corner(badge, 0.3)
	return {
		button = button,
		stroke = edge,
		icon = icon,
		name = name,
		stars = starLabel,
		level = level,
		badge = badge,
	}
end

local function buildDetail(panel: Frame): Detail
	local box = frame("Detail", BOX_COLOR, UDim2.fromScale(0.62, 0.115), UDim2.fromScale(0.36, 0.865), panel)
	corner(box, 0.03)
	stroke(box, GOLD, 2)
	local picture = portrait("Picture", UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.9, 0.33), box, false)
	picture.AnchorPoint = Vector2.new(0.5, 0)
	local name = label("Name", "", WHITE, UDim2.fromScale(0.04, 0.36), UDim2.fromScale(0.92, 0.06), box)
	name.TextXAlignment = Enum.TextXAlignment.Center
	local starLabel = label("Stars", "", WHITE, UDim2.fromScale(0.04, 0.422), UDim2.fromScale(0.92, 0.045), box)
	starLabel.Font = Enum.Font.GothamBlack
	starLabel.TextXAlignment = Enum.TextXAlignment.Center
	local kind = label("Kind", "", MUTED, UDim2.fromScale(0.04, 0.472), UDim2.fromScale(0.92, 0.035), box)
	kind.TextXAlignment = Enum.TextXAlignment.Center

	local level = label("Level", "", GOLD, UDim2.fromScale(0.05, 0.525), UDim2.fromScale(0.25, 0.05), box)
	local track = frame("Xp", TRACK_COLOR, UDim2.fromScale(0.32, 0.53), UDim2.fromScale(0.63, 0.03), box)
	stroke(track, BLACK, 1)
	local xpFill = frame("Fill", XP_COLOR, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), track)
	local xpText = label("XpText", "", MUTED, UDim2.fromScale(0.32, 0.565), UDim2.fromScale(0.63, 0.03), box)

	local statLabels = {}
	for index = 1, 6 do
		local column = (index - 1) % 2
		local row = (index - 1) // 2
		local stat = label(
			`Stat{index}`,
			"",
			WHITE,
			UDim2.fromScale(0.05 + column * 0.47, 0.615 + row * 0.045),
			UDim2.fromScale(0.43, 0.036),
			box
		)
		table.insert(statLabels, stat)
	end

	local ultimateName = label("UltimateName", "", GOLD, UDim2.fromScale(0.05, 0.755), UDim2.fromScale(0.9, 0.04), box)
	local ultimateText = label("UltimateText", "", WHITE, UDim2.fromScale(0.05, 0.798), UDim2.fromScale(0.9, 0.07), box)
	ultimateText.TextWrapped = true
	ultimateText.TextYAlignment = Enum.TextYAlignment.Top

	local levelUp = textButton("LevelUp", "LEVEL UP", UDim2.fromScale(0.05, 0.885), UDim2.fromScale(0.42, 0.085), box)
	local cost = label("Cost", "", MUTED, UDim2.fromScale(0.5, 0.895), UDim2.fromScale(0.46, 0.065), box)
	cost.TextWrapped = true
	return {
		picture = picture,
		name = name,
		stars = starLabel,
		kind = kind,
		level = level,
		xpFill = xpFill,
		xpText = xpText,
		stats = statLabels,
		ultimateName = ultimateName,
		ultimateText = ultimateText,
		levelUp = levelUp,
		cost = cost,
	}
end

local function refreshHeader(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	local count = 0
	for heroId in view.heroes do
		if HeroDefinitions[heroId] then
			count += 1
		end
	end
	menu.collected.Text = `COLLECTED {count}/{#menu.order}`
	menu.teamPower.Text = `TEAM POWER {withCommas(HeroStats.teamPower(menu.draft, view.heroes))}`
	local scrolls = view.scrolls :: any
	for kind, countLabel in menu.scrolls do
		countLabel.Text = withCommas(scrolls[kind] or 0)
	end
	local slot = menu.selectedSlot
	menu.hint.Text = if slot then `PICK A HERO FOR SLOT {slot}` else "TAP A SLOT, THEN A HERO, TO CHANGE THE TEAM"
	menu.hint.TextColor3 = if slot then GOLD else MUTED
end

local function refreshSlots(menu: HeroesMenu)
	for index, slot in menu.slots do
		local heroId = menu.draft[index]
		local hero = if heroId then owned(menu, heroId) else nil
		showArt(slot.icon, heroId, true, false)
		slot.name.Text = if heroId then string.upper(HeroDefinitions[heroId].name) else "EMPTY"
		slot.name.TextColor3 = if heroId then WHITE else MUTED
		slot.level.Text = if hero then `LV {hero.level}` else ""
		local selected = menu.selectedSlot == index
		slot.stroke.Color = if selected
			then GOLD
			elseif heroId then RARITY_COLORS[HeroDefinitions[heroId].rarity]
			else MUTED
		slot.stroke.Thickness = if selected then 5 else 2
	end
end

local function refreshTiles(menu: HeroesMenu)
	for heroId, tile in menu.tiles do
		local hero = owned(menu, heroId)
		local definition = HeroDefinitions[heroId]
		local rarityColor = RARITY_COLORS[definition.rarity] or WHITE
		showArt(tile.icon, heroId, hero ~= nil, false)
		tile.button.BackgroundColor3 = if hero then TILE_COLOR else LOCKED_COLOR
		tile.name.Text = string.upper(definition.name)
		tile.name.TextColor3 = if hero then WHITE else MUTED
		tile.stars.TextColor3 = rarityColor
		tile.stars.TextTransparency = if hero then 0 else 0.5
		tile.level.Text = if hero then `LV {hero.level}` else "LOCKED"
		tile.level.TextColor3 = if hero then GOLD else MUTED
		local slot = table.find(menu.draft, heroId)
		tile.badge.Visible = slot ~= nil
		tile.badge.Text = if slot then tostring(slot) else ""
		local selected = menu.selectedHero == heroId
		tile.stroke.Color = if selected then GOLD elseif hero then rarityColor else MUTED
		tile.stroke.Thickness = if selected then 4 else 2
	end
end

local function refreshDetail(menu: HeroesMenu)
	local detail = menu.detail
	local view = menu.view
	local heroId = menu.selectedHero
	if view == nil or heroId == nil then
		return
	end
	local definition = HeroDefinitions[heroId]
	local hero = owned(menu, heroId)
	local level = if hero then hero.level else 1
	local grade = if hero then hero.grade else 0
	showArt(detail.picture, heroId, hero ~= nil, true)
	detail.name.Text = string.upper(definition.name)
	detail.stars.Text = if hero then `{stars(heroId)}  +{grade}` else stars(heroId)
	detail.stars.TextColor3 = RARITY_COLORS[definition.rarity] or WHITE
	detail.kind.Text = `{string.upper(definition.rarity)} {string.upper(definition.role)}`

	local maxed = level >= HeroStats.MAX_LEVEL
	local toNext = HeroStats.xpToNext(level)
	detail.level.Text = `LV {level}`
	local xp = if hero then hero.xp else 0
	local share = if maxed then 1 else math.clamp(xp / toNext, 0, 1)
	TweenService:Create(detail.xpFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(share, 1) }):Play()
	detail.xpText.Text = if not hero
		then "NOT RECRUITED YET"
		elseif maxed then "MAX LEVEL"
		else `XP {withCommas(xp)} / {withCommas(toNext)}`

	local stats = HeroStats.stats(heroId, level, grade)
	local lines = {
		`HP {withCommas(stats.maxHp)}`,
		`ATK {withCommas(stats.attack)}`,
		`SPEED {string.format("%.2f", 1 / stats.attackInterval)}/S`,
		`CRIT {math.round(stats.critChance * 100)}%`,
		`POWER {withCommas(HeroStats.power(heroId, level, grade))}`,
		if stats.range > BattleConfig.MELEE_RANGE then "RANGED" else "MELEE",
	}
	for index, stat in detail.stats do
		stat.Text = lines[index]
		stat.TextColor3 = if hero then WHITE else MUTED
	end
	detail.ultimateName.Text = `ULTIMATE: {string.upper(definition.ultimate.name)}`
	detail.ultimateText.Text = string.upper(HeroStats.describeUltimate(definition.ultimate))

	-- What the scrolls are worth together, to say whether they cover the next level.
	local scrolls = view.scrolls :: any
	local available = 0
	for _, kind in HeroStats.SCROLL_ORDER do
		available += (scrolls[kind] or 0) * HeroStats.SCROLL_XP[kind]
	end
	local needed = toNext - xp
	menu.canLevelUp = hero ~= nil and not maxed and available >= needed
	detail.levelUp.Text = if hero == nil then "LOCKED" elseif maxed then "MAX" else "LEVEL UP"
	detail.levelUp.AutoButtonColor = menu.canLevelUp
	detail.levelUp.BackgroundColor3 = if menu.canLevelUp then GOLD else BOX_COLOR
	detail.levelUp.TextColor3 = if menu.canLevelUp then DARK_TEXT else MUTED
	detail.cost.Text = if hero == nil
		then "SUMMON TO RECRUIT"
		elseif maxed then ""
		elseif menu.canLevelUp then `USES {withCommas(needed)} XP OF SCROLLS`
		else `NEEDS {withCommas(needed)} XP: NOT ENOUGH SCROLLS`
end

local function refresh(menu: HeroesMenu)
	refreshHeader(menu)
	refreshSlots(menu)
	refreshTiles(menu)
	refreshDetail(menu)
end

-- Puts the hero in the slot. A hero already in the team trades places with the one in the slot.
local function place(menu: HeroesMenu, slot: number, heroId: string)
	local draft = menu.draft
	local from = table.find(draft, heroId)
	if slot > #draft then
		-- An empty slot: the hero joins at the end of the line (if it isn't in the team yet).
		if from == nil then
			table.insert(draft, heroId)
		end
	else
		if from then
			draft[from] = draft[slot]
		end
		draft[slot] = heroId
	end
end

local function popUp(menu: HeroesMenu, text: string)
	local picture = menu.detail.picture
	local pop = label("PopUp", text, GOLD, UDim2.fromScale(0.5, 0.75), UDim2.fromScale(0.8, 0.2), picture)
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.TextXAlignment = Enum.TextXAlignment.Center
	pop.ZIndex = 3
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(LEVEL_UP_POP_TIME, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, 0.35),
	}):Play()
	local fade = TweenInfo.new(
		LEVEL_UP_POP_TIME * 0.4,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.In,
		0,
		false,
		LEVEL_UP_POP_TIME * 0.6
	)
	TweenService:Create(pop, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(LEVEL_UP_POP_TIME, pop.Destroy, pop)
end

local function open(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	menu.draft = table.clone(view.team)
	menu.selectedSlot = nil
	menu.selectedHero = menu.draft[1] or menu.order[1]
	refresh(menu)
	menu.shade.Visible = true
	menu.panelScale.Scale = 0.92
	TweenService:Create(menu.panelScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function close(menu: HeroesMenu)
	if not menu.shade.Visible then
		return
	end
	menu.shade.Visible = false
	menu.selectedSlot = nil
	menu.callbacks.onClose(table.clone(menu.draft))
end

-- Builds the menu (hidden) on menuLayer and its HEROES button on hudLayer. Both show once the
-- player's data has come (setData).
function HeroesMenu.create(hudLayer: Frame, menuLayer: Frame, callbacks: Callbacks): HeroesMenu
	local openButton =
		textButton("HeroesButton", "HEROES", UDim2.fromScale(0.015, 0.125), UDim2.fromScale(0.1, 0.06), hudLayer)
	openButton.Visible = false

	-- Darkens the battle and keeps taps from reaching it while the menu is open.
	local shade = blankButton("Heroes", BLACK, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), menuLayer)
	shade.BackgroundTransparency = 0.35
	shade.Visible = false
	local panel =
		frame("Panel", PANEL_COLOR, UDim2.fromScale(0.5, 0.51), UDim2.fromScale(PANEL_SIZE.X, PANEL_SIZE.Y), shade)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Active = true
	corner(panel, 0.02)
	stroke(panel, GOLD, 3)
	local panelScale = Instance.new("UIScale")
	panelScale.Parent = panel

	local collected, teamPower, scrolls, closeButton = buildHeader(panel)
	label("TeamTitle", "TEAM", GOLD, UDim2.fromScale(0.02, 0.115), UDim2.fromScale(0.08, 0.045), panel)
	local hint = label("Hint", "", MUTED, UDim2.fromScale(0.11, 0.122), UDim2.fromScale(0.49, 0.033), panel)
	local slots = {}
	for index = 1, TEAM_SIZE do
		table.insert(slots, buildSlot(index, panel))
	end

	label("IndexTitle", "INDEX", GOLD, UDim2.fromScale(0.02, 0.36), UDim2.fromScale(0.08, 0.045), panel)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Index"
	list.BackgroundColor3 = TRACK_COLOR
	list.BackgroundTransparency = 0.3
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(INDEX_POSITION.X, INDEX_POSITION.Y)
	list.Size = UDim2.fromScale(INDEX_SIZE.X, INDEX_SIZE.Y)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = GOLD
	list.Parent = panel

	local order = heroOrder()

	local menu: HeroesMenu = {
		callbacks = callbacks,
		openButton = openButton,
		shade = shade,
		panelScale = panelScale,
		collected = collected,
		teamPower = teamPower,
		scrolls = scrolls,
		hint = hint,
		slots = slots,
		order = order,
		tiles = {},
		detail = buildDetail(panel),
		view = nil,
		draft = {},
		selectedSlot = nil,
		selectedHero = nil,
		canLevelUp = false,
	}

	for _, heroId in order do
		local tile = buildTile(heroId, list)
		menu.tiles[heroId] = tile
		tile.button.Activated:Connect(function()
			local slot = menu.selectedSlot
			if slot and owned(menu, heroId) then
				place(menu, slot, heroId)
				menu.selectedSlot = nil
			end
			menu.selectedHero = heroId
			refresh(menu)
		end)
	end

	for index, slot in slots do
		slot.button.Activated:Connect(function()
			if menu.selectedSlot == index then
				menu.selectedSlot = nil
			elseif index <= #menu.draft + 1 then
				menu.selectedSlot = index
				menu.selectedHero = menu.draft[index] or menu.selectedHero
			end
			refresh(menu)
		end)
	end

	menu.detail.levelUp.Activated:Connect(function()
		local heroId = menu.selectedHero
		if heroId and menu.canLevelUp then
			callbacks.onLevelUp(heroId)
		end
	end)
	-- Lays the index's tiles out in rows. A scrolling list can't size its contents in shares of
	-- its own size, so this works in pixels, from the list's size on the screen (without the panel's
	-- opening zoom, which scales the pixels too).
	local function layoutIndex()
		local scale = math.max(panelScale.Scale, 0.01)
		local width = (list.AbsoluteSize.X - list.ScrollBarThickness) / scale
		if width <= 0 then
			return
		end
		local gap = width * TILE_GAP
		local tileWidth = (width - gap * (INDEX_COLUMNS + 1)) / INDEX_COLUMNS
		local tileHeight = tileWidth / TILE_ASPECT
		for index, heroId in order do
			local column = (index - 1) % INDEX_COLUMNS
			local row = (index - 1) // INDEX_COLUMNS
			local button = menu.tiles[heroId].button
			button.Position = UDim2.fromOffset(gap + column * (tileWidth + gap), gap + row * (tileHeight + gap))
			button.Size = UDim2.fromOffset(tileWidth, tileHeight)
		end
		local rows = math.ceil(#order / INDEX_COLUMNS)
		list.CanvasSize = UDim2.fromOffset(0, gap + rows * (tileHeight + gap))
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutIndex)
	layoutIndex()

	openButton.Activated:Connect(function()
		open(menu)
	end)
	closeButton.Activated:Connect(function()
		close(menu)
	end)
	return menu
end

-- The player's latest data from the server.
function HeroesMenu.setData(menu: HeroesMenu, view: PlayerView)
	local before = menu.view
	menu.view = view
	menu.openButton.Visible = true
	if not menu.shade.Visible then
		return
	end
	local heroId = menu.selectedHero
	if before and heroId then
		local was = before.heroes[heroId]
		local now = view.heroes[heroId]
		if was and now and now.level > was.level then
			popUp(menu, if now.level - was.level > 1 then `+{now.level - was.level} LEVELS!` else "LEVEL UP!")
		end
	end
	refresh(menu)
end

return HeroesMenu
