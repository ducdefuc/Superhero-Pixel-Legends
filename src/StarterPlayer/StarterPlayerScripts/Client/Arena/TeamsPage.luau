--!strict
-- The arena's TEAMS tab: the ATTACK and the DEFENSE team, apart from the main team, standing on the arena's floor as
-- they do in a fight. Tap a hero to put it in the picked place, tap a place to pick it (again: to empty it). SAVE
-- sends the team; until then nothing changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

type Kind = "Attack" | "Defense"

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local at = UDim2.fromScale
local COLUMNS = 7
-- Where each place stands on the floor (the front at the right, places 1 and 3 on the upper row) and how tall.
local STANDS = {
	{ x = 0.83, feet = 0.63, z = 9 },
	{ x = 0.61, feet = 0.92, z = 11 },
	{ x = 0.39, feet = 0.63, z = 9 },
	{ x = 0.17, feet = 0.92, z = 11 },
}
local HERO_HEIGHT = 0.36
local GAP = 6
local EDGE = 4
local KINDS: { Kind } = { "Attack", "Defense" }
local ABOUT = {
	Attack = "THE TEAM YOU ATTACK WITH",
	Defense = "OTHERS FIGHT THIS TEAM WHILE YOU'RE AWAY. LOSING COSTS YOU NOTHING",
}
-- Who stands further to the front in BEST.
local FRONT = { Tank = 1, Fighter = 2, Support = 3, Range = 4 } :: { [string]: number }

local TeamsPage = {}

type Tile =
	{ root: TextButton, art: ImageLabel, level: TextLabel, badge: TextLabel, stroke: UIStroke, trim: ImageLabel }

function TeamsPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Teams", at(0, 0), at(1, 1), parent, 6)
	local kind: Kind = "Attack"
	-- The team being edited (nil: as saved), and the picked place.
	local edited: { [string]: { string } } = {}
	local picked = 1
	local filter: string? = nil
	local update: () -> ()

	local tabs = MoreKit.tabBar(frame, { "ATTACK", "DEFENSE" }, at(0, 0), at(0.36, 0.13), function(index: number)
		SoundPlayer.play("ui_tab")
		kind = KINDS[index]
		picked = 1
		update()
	end, "Stone")
	tabs.select(1)

	local side = ArenaTheme.card("Team", at(0, 0.16), at(0.36, 0.84), frame, 6)
	local about = ArenaKit.text(side, "About", "", LOOK.Dust, 0.05, 0.04, 0.9, 0.1)
	about.TextWrapped = true
	local floor = MoreKit.frame("Floor", at(0.012, 0.16), at(0.976, 0.54), side, 7)
	floor.ClipsDescendants = true
	-- The colosseum from its gates down, as deep as the box is.
	local map = SpriteSheets.backgrounds.ArenaColosseum
	local ground = ArenaTheme.picture("Colosseum", map.image, at(0, 0), at(1, 1), floor, 1, Enum.ScaleType.Crop)
	ground.ImageRectOffset = Vector2.new(map.size.X * 0.24, map.size.Y * 0.4)
	ground.ImageRectSize = map.size * Vector2.new(0.52, 0.6)
	local places: { { figure: ArenaKit.Figure, show: (hero: any) -> (), ring: UIStroke, open: TextLabel } } = {}
	for slot, stand in STANDS do
		-- A ring on the sand marks the place: gold where it's picked.
		local spot = MoreKit.frame("Spot" .. slot, at(stand.x, stand.feet - 0.01), at(0.27, 0.13), floor, 3)
		spot.AnchorPoint = Vector2.new(0.5, 0.5)
		spot.BackgroundColor3 = C.Ink
		spot.BackgroundTransparency = 0.6
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = spot
		local ring = SuperheroTheme.stroke(spot, LOOK.Gold, 3)
		ring.LineJoinMode = Enum.LineJoinMode.Round
		-- An open place's letters, and each hero's tag, are above every hero, so the lower row doesn't hide them.
		local open = ArenaKit.text(
			floor,
			"Open" .. slot,
			TeamSlots.SHORT[slot],
			LOOK.Sand,
			stand.x - 0.06,
			stand.feet - 0.065,
			0.12,
			0.11,
			nil,
			13
		)
		local figure =
			ArenaKit.figure(floor, TeamSlots.SHORT[slot], stand.x, stand.feet, HERO_HEIGHT, stand.z, false, slot * 0.6)
		local showTag = ArenaKit.tag(floor, stand.x, stand.feet - 0.045, 0.17, 0.085, 13)
		local tap = MenuKit.blankButton("Tap" .. slot, C.Ink, at(stand.x, stand.feet + 0.05), at(0.26, 0.5), floor)
		tap.AnchorPoint = Vector2.new(0.5, 1)
		tap.BackgroundTransparency = 1
		tap.ZIndex = stand.z + 4
		tap.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			if picked == slot then
				local view = context.view
				local team = edited[kind]
				if team == nil and view then
					team = TeamSlots.padded(if kind == "Attack" then view.arena.attack else view.arena.defense)
					edited[kind] = team
				end
				if team then
					team[slot] = TeamSlots.OPEN
				end
			end
			picked = slot
			update()
		end)
		places[slot] = {
			figure = figure,
			show = function(hero: any)
				figure.show(hero)
				showTag(hero)
				open.Visible = hero == nil
			end,
			ring = ring,
			open = open,
		}
	end
	local power = ArenaKit.text(side, "Power", "", LOOK.Gold, 0.05, 0.72, 0.9, 0.08)
	local best = SuperheroTheme.arcadeButton({
		name = "Best",
		text = "BEST",
		position = at(0.05, 0.82),
		size = at(0.35, 0.145),
		parent = side,
		palette = BUTTONS.Cyan,
		zIndex = 9,
	})
	local save = SuperheroTheme.arcadeButton({
		name = "Save",
		text = "SAVE",
		position = at(0.43, 0.82),
		size = at(0.52, 0.145),
		parent = side,
		palette = BUTTONS.Green,
		zIndex = 9,
	})

	-- The heroes, with a filter for each origin: a counter is picked by origin.
	local filters: { [string]: SuperheroTheme.ArcadeButton } = {}
	local names = { "ALL" }
	for _, origin in Origins.RING do
		table.insert(names, origin)
	end
	local width = 0.628 / #names
	for index, name in names do
		local button = SuperheroTheme.arcadeButton({
			name = name,
			text = if index == 1 then "ALL" else "",
			position = at(0.372 + (index - 1) * width, 0),
			size = at(width * 0.94, 0.13),
			parent = frame,
			palette = BUTTONS.Stone,
			zIndex = 8,
		})
		if index > 1 then
			ArenaKit.icon(button.root, "Icon", UiIcons.Origins[name], 0.5, 0.46, 0.72, 12)
		end
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			filter = if index == 1 then nil else name
			update()
		end)
		filters[name] = button
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Heroes"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = at(0.372, 0.16)
	scroll.Size = at(0.628, 0.84)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = LOOK.Gold
	scroll.ZIndex = 6
	scroll.Parent = frame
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
		local room = scroll.AbsoluteSize.X / math.max(context.scale.Scale, 0.01)
		local free = room - scroll.ScrollBarThickness - EDGE * 2 - GAP * (COLUMNS - 1)
		local cell = math.max(math.floor(free / COLUMNS), 1)
		grid.CellSize = UDim2.fromOffset(cell, cell)
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	-- The team as it's shown: edited, or saved.
	local function current(): { string }
		local view = context.view
		return edited[kind]
			or TeamSlots.padded(
				if view == nil then {} elseif kind == "Attack" then view.arena.attack else view.arena.defense
			)
	end

	-- Each owned hero's power as the menus count it.
	local powers: { [string]: number } = {}
	local order: { string } = {}
	local function count()
		local view = context.view
		table.clear(powers)
		table.clear(order)
		if view == nil then
			return
		end
		local passive = PetStats.equippedPassive(view.pets :: any, view.equippedPet)
		local bonuses = EmblemStats.heroBonuses(view.gear, view.emblems, view.heroes :: any, passive :: any)
		for heroId, hero in view.heroes do
			if HeroDefinitions[heroId] then
				powers[heroId] = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId] :: any, hero.ascended)
				table.insert(order, heroId)
			end
		end
		table.sort(order, function(a: string, b: string): boolean
			return if powers[a] ~= powers[b] then powers[a] > powers[b] else a < b
		end)
	end

	local tiles: { [string]: Tile } = {}
	local function tileOf(heroId: string): Tile
		local found = tiles[heroId]
		if found then
			return found
		end
		local root = MenuKit.blankButton(heroId, C.White, UDim2.new(), UDim2.new(), scroll)
		root.ZIndex = 7
		SuperheroTheme.gradient(root, LOOK.StoneTop, LOOK.Pit, 90)
		local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, 9, 0.3)
		SuperheroTheme.rarityTrim(trim, HeroDefinitions[heroId].rarity)
		local art = MenuKit.portrait("Art", at(0.07, 0.06), at(0.86, 0.86), root, false)
		art.ZIndex = 8
		local origin = SuperheroTheme.icon(
			"Origin",
			UiIcons.Origins[HeroDefinitions[heroId].origin],
			at(0, 0),
			at(0.36, 0.36),
			root
		)
		origin.ZIndex = 10
		local level = ArenaKit.text(root, "Level", "", C.White, 0.3, 0.74, 0.66, 0.24, ArenaKit.RIGHT, 10)
		local badge = ArenaKit.text(root, "Place", "", C.GoldLight, 0.5, 0.04, 0.46, 0.28, ArenaKit.RIGHT, 10)
		local stroke = SuperheroTheme.stroke(root, C.Gold, 3)
		root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			local team = table.clone(current())
			local before = table.find(team, heroId)
			if before and before == picked then
				team[before] = TeamSlots.OPEN
			else
				-- Whoever stood there takes the hero's old place, if it had one.
				if before then
					team[before] = team[picked]
				end
				team[picked] = heroId
				picked = TeamSlots.firstOpen(team) or picked
			end
			edited[kind] = team
			update()
		end)
		local tile: Tile = { root = root, art = art, level = level, badge = badge, stroke = stroke, trim = trim }
		tiles[heroId] = tile
		return tile
	end

	best.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		local team = table.move(order, 1, math.min(#order, TeamSlots.SIZE), 1, {})
		table.sort(team, function(a: string, b: string): boolean
			local frontA, frontB = FRONT[HeroDefinitions[a].role] or 9, FRONT[HeroDefinitions[b].role] or 9
			return if frontA ~= frontB then frontA < frontB else powers[a] > powers[b]
		end)
		edited[kind] = TeamSlots.padded(team)
		update()
	end)
	save.root.Activated:Connect(function()
		local team = edited[kind]
		if team == nil then
			return
		elseif TeamSlots.count(team) == 0 then
			SoundPlayer.play("ui_error")
			context.toast("PICK AT LEAST ONE HERO", false)
			return
		end
		SoundPlayer.play("ui_click")
		context.send("SetTeam", kind, team)
		edited[kind] = nil
		context.toast(if kind == "Attack" then "ATTACK TEAM SAVED" else "DEFENSE TEAM SAVED", true)
	end)

	-- The heroes on show, by id: tiles of ones that aren't are hidden.
	update = function()
		local view = context.view
		if view == nil or not frame.Visible then
			return
		end
		count()
		about.Text = ABOUT[kind]
		local team = current()
		local built = ArenaTeams.build(view :: any, team)
		local heroes: { [number]: any } = {}
		for _, placed in built.heroes do
			heroes[placed.slot] = placed.hero
		end
		for slot, place in places do
			place.show(heroes[slot])
			place.ring.Color = if slot == picked then LOOK.Gold else LOOK.StoneBottom
			place.ring.Thickness = if slot == picked then 3 else 1.5
		end
		power.Text = `POWER {SuperheroTheme.withCommas(ArenaTeams.power(built))}`
		save.setPalette(if edited[kind] then BUTTONS.Green else BUTTONS.Disabled)
		save.setText(if edited[kind] then "SAVE" else "SAVED")
		for name, button in filters do
			button.setPalette(if name == (filter or "ALL") then BUTTONS.Gold else BUTTONS.Stone)
		end
		for _, tile in tiles do
			tile.root.Visible = false
		end
		for index, heroId in order do
			if filter and HeroDefinitions[heroId].origin ~= filter then
				continue
			end
			local hero = view.heroes[heroId]
			local tile = tileOf(heroId)
			local art = HeroArt.of(heroId, hero.ascended, hero.skin)
			tile.art.Image = if art then art.icon.image else ""
			tile.level.Text = tostring(hero.level)
			local slot = table.find(team, heroId)
			tile.badge.Text = if slot then TeamSlots.SHORT[slot] else ""
			tile.stroke.Enabled = slot ~= nil
			tile.root.LayoutOrder = index
			tile.root.Visible = true
		end
	end
	return {
		frame = frame,
		update = update,
		animate = function(elapsed: number)
			for _, place in places do
				place.figure.animate(elapsed)
			end
		end,
		opened = update,
	}
end

return TeamsPage
