--!strict
-- EDIT TEAM, over the arena: the ATTACK or the DEFENSE team's four places on the left, as they stand in a fight (the
-- front at the right), and the player's heroes on the right with a filter for each origin.
--
-- A tap on a hero in the list puts it on the team, in the first open place; a tap on one that's on the team takes it
-- off. With the team full, the new hero waits for a tap on the one it replaces. Heroes can be dragged too: onto a
-- place, from place to place to swap, and off the team. BEST fills the team by itself with the Auto Equip Best pass.
-- SAVE sends the team; closing the window leaves it as it was.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)
local HeroDrag = require(script.Parent.HeroDrag)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local at = UDim2.fromScale
-- The pass BEST needs.
local BEST_PASS = "AutoEquip"
local COLUMNS = 7
-- The team's width; the heroes have the rest.
local WIDE = 0.37
-- Where each place's box is: the back at the left, the front at the right, places 1 and 3 above.
local BOX = at(0.465, 0.265)
local BOXES = { at(0.51, 0.075), at(0.51, 0.35), at(0.025, 0.075), at(0.025, 0.35) }
-- How tall a hero stands in a box, as a share of its width.
local HERO_HEIGHT = 0.5
local GAP = 6
local EDGE = 4
-- Who stands further to the front in BEST.
local FRONT = { Tank = 1, Fighter = 2, Support = 3, Range = 4 } :: { [string]: number }

local TeamEditor = {}

type Tile = { root: TextButton, art: ImageLabel, check: Frame, stroke: UIStroke }

type Place = {
	root: Frame,
	tap: TextButton,
	show: (hero: PlayerDataTypes.CardHero?) -> (),
	-- `lit`: a hero is dragged over it; `swapping`: a hero waits for a tap on the one it replaces.
	mark: (lit: boolean, swapping: boolean) -> (),
	animate: (elapsed: number) -> (),
}

-- One place of the team: the hero standing in it with a red X to take it off, or a + where nobody stands. The whole
-- box takes the tap.
local function buildPlace(parent: Frame, slot: number): Place
	local root = ArenaTheme.card("Place" .. slot, BOXES[slot], BOX, parent, 7, 0.28)
	local scene = MoreKit.frame("Scene", at(0.02, 0.025), at(0.96, 0.95), root, 7)
	scene.ClipsDescendants = true
	scene.BackgroundColor3 = LOOK.Gold
	-- A piece of the colosseum, from its gates down.
	local map = SpriteSheets.backgrounds.ArenaColosseum
	local ground = ArenaTheme.picture("Colosseum", map.image, at(0, 0), at(1, 1), scene, 1, Enum.ScaleType.Crop)
	ground.ImageRectOffset = Vector2.new(map.size.X * 0.36, map.size.Y * 0.4)
	ground.ImageRectSize = map.size * Vector2.new(0.28, 0.5)
	local figure = ArenaKit.figure(scene, "Hero", 0.5, 0.84, HERO_HEIGHT, 3, false, slot * 0.6)
	local name = ArenaKit.text(scene, "Name", "", C.White, 0.04, 0.83, 0.92, 0.14, nil, 5)
	local plus = ArenaKit.text(scene, "Plus", "+", LOOK.Gold, 0.3, 0.16, 0.4, 0.44, nil, 5)
	local where = ArenaKit.text(scene, "Where", TeamSlots.NAMES[slot], LOOK.Sand, 0.06, 0.64, 0.88, 0.14, nil, 5)
	local tap = MenuKit.blankButton("Tap", C.White, at(0, 0), at(1, 1), root)
	tap.BackgroundTransparency = 1
	tap.ZIndex = 11
	-- These two only show what the tap does: they let it through.
	local function sign(id: string, text: string, position: UDim2, size: UDim2, color: Color3): Frame
		local made = ArenaTheme.plate(id, position, size, root, 12)
		local fill = made:FindFirstChildOfClass("UIGradient")
		if fill then
			fill.Color = ColorSequence.new(color:Lerp(C.White, 0.22), color)
		end
		SuperheroTheme.stroke(made, C.Ink, 2)
		ArenaKit.text(made, "Text", text, C.White, 0.1, 0.13, 0.8, 0.74, nil, 13)
		return made
	end
	local off = sign("Off", "X", at(0.955, 0.06), at(0.25, 0.25), C.Crimson)
	off.AnchorPoint = Vector2.new(1, 0)
	off.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local swap = sign("Swap", "SWAP", at(0.2, 0.74), at(0.6, 0.21), C.Emerald)

	local taken = false
	tap.MouseEnter:Connect(function()
		tap.BackgroundTransparency = 0.92
	end)
	tap.MouseLeave:Connect(function()
		tap.BackgroundTransparency = 1
	end)
	return {
		root = root,
		tap = tap,
		show = function(hero: PlayerDataTypes.CardHero?)
			taken = hero ~= nil
			figure.show(hero)
			name.Text = if hero then string.upper(HeroStats.displayName(hero.heroId, hero.ascended)) else ""
			plus.Visible, where.Visible = not taken, not taken
			ground.ImageColor3 = if taken then C.White else Color3.fromRGB(96, 78, 90)
		end,
		mark = function(lit: boolean, swapping: boolean)
			ArenaTheme.trim(root, lit or swapping)
			ground.ImageTransparency = if lit then 0.45 else 0
			scene.BackgroundTransparency = if lit then 0 else 1
			name.Visible = not swapping
			off.Visible = taken and not swapping
			swap.Visible = taken and swapping
		end,
		animate = figure.animate,
	}
end

local function inside(area: GuiObject, point: Vector2): boolean
	local corner, size = area.AbsolutePosition, area.AbsoluteSize
	return point.X >= corner.X and point.X <= corner.X + size.X and point.Y >= corner.Y and point.Y <= corner.Y + size.Y
end

function TeamEditor.create(layer: Frame, context: ArenaKit.Context): (ArenaKit.Window, (kind: ArenaKit.TeamKind) -> ())
	local kind: ArenaKit.TeamKind = "Attack"
	-- The team on show, whether it differs from the saved one, and the origin on show (nil: all).
	local team: { string } = {}
	local changed = false
	local filter: string? = nil
	-- A hero picked while the team was full: it waits for who it replaces.
	local waiting: string? = nil
	-- The hero being dragged, and the place under it.
	local held: HeroDrag.Held? = nil
	local target: number? = nil
	local drag: HeroDrag.HeroDrag
	local draw: () -> ()

	-- As large as the arena's own window, so it takes its place.
	local window = ArenaKit.window(layer, "ArenaTeamEditor", "", at(0.9, 0.86), function()
		drag.cancel()
		if changed then
			context.toast("THE TEAM WASN'T SAVED", false)
		end
	end)
	local content = window.content

	local side = ArenaTheme.card("Team", at(0, 0), at(WIDE, 1), content, 6)
	ArenaKit.text(side, "Back", "BACK", LOOK.Dust, 0.025, 0.02, 0.465, 0.045)
	ArenaKit.text(side, "Front", "FRONT", LOOK.Dust, 0.51, 0.02, 0.465, 0.045)
	local places: { Place } = {}
	for slot = 1, TeamSlots.SIZE do
		places[slot] = buildPlace(side, slot)
	end
	local hint = ArenaKit.text(side, "Hint", "", LOOK.Sand, 0.04, 0.63, 0.92, 0.05)
	local power = ArenaKit.text(side, "Power", "", LOOK.Gold, 0.05, 0.7, 0.9, 0.07)
	local best = SuperheroTheme.arcadeButton({
		name = "Best",
		text = "BEST",
		position = at(0.05, 0.8),
		size = at(0.42, 0.16),
		parent = side,
		palette = BUTTONS.Purple,
		icon = UiIcons.Lock,
		zIndex = 9,
	})
	local save = SuperheroTheme.arcadeButton({
		name = "Save",
		text = "SAVE",
		position = at(0.5, 0.8),
		size = at(0.45, 0.16),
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
	local left = WIDE + 0.014
	local width = (1 - left) / #names
	for index, name in names do
		local button = SuperheroTheme.arcadeButton({
			name = name,
			text = if index == 1 then "ALL" else "",
			position = at(left + (index - 1) * width, 0),
			size = at(width * 0.94, 0.115),
			parent = content,
			palette = BUTTONS.Stone,
			zIndex = 8,
		})
		if index > 1 then
			ArenaKit.icon(button.root, "Icon", UiIcons.Origins[name], 0.5, 0.46, 0.72, 12)
		end
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			filter = if index == 1 then nil else name
			draw()
		end)
		filters[name] = button
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Heroes"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = at(left, 0.14)
	scroll.Size = at(1 - left, 0.86)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = LOOK.Gold
	scroll.ZIndex = 6
	scroll.Parent = content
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
		local room = scroll.AbsoluteSize.X / math.max(window.scale.Scale, 0.01)
		local free = room - scroll.ScrollBarThickness - EDGE * 2 - GAP * (COLUMNS - 1)
		local cell = math.max(math.floor(free / COLUMNS), 1)
		grid.CellSize = UDim2.fromOffset(cell, cell)
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	-- Each owned hero's power as the menus count it, and the heroes from the strongest down.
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
	local function picture(heroId: string): string
		local hero = if context.view then context.view.heroes[heroId] else nil
		local art = if hero then HeroArt.of(heroId, hero.ascended, hero.skin) else nil
		return if art then art.icon.image else ""
	end

	local function put(heroId: string, slot: number)
		-- Whoever stood there takes the hero's old place, if it had one.
		local before = table.find(team, heroId)
		if before == slot then
			return
		elseif before then
			team[before] = team[slot]
		end
		team[slot] = heroId
		changed = true
		SoundPlayer.play("ui_drag_drop")
	end
	local function takeOff(slot: number)
		team[slot] = TeamSlots.OPEN
		changed = true
		SoundPlayer.play("prog_unequip")
	end
	local function tapPlace(slot: number)
		if drag.busy() then
			return
		elseif waiting then
			put(waiting, slot)
			waiting = nil
		elseif team[slot] ~= TeamSlots.OPEN then
			takeOff(slot)
		else
			SoundPlayer.play("ui_click")
		end
		draw()
	end
	local function tapHero(heroId: string)
		local slot = table.find(team, heroId)
		if slot then
			tapPlace(slot)
			return
		elseif drag.busy() then
			return
		end
		local open = TeamSlots.firstOpen(team)
		if open then
			put(heroId, open)
		else
			waiting = if waiting == heroId then nil else heroId
			SoundPlayer.play("ui_click")
		end
		draw()
	end

	-- What lights up and what the hint says, for the hero that waits or is dragged.
	local function mark()
		for slot, place in places do
			place.mark(slot == target, waiting ~= nil)
		end
		local open = TeamSlots.firstOpen(team) ~= nil
		hint.TextColor3 = if waiting or held then LOOK.Gold else LOOK.Sand
		if held then
			hint.Text = if target
				then "LET GO TO PUT IT HERE"
				elseif held.from then "DROP IT OUTSIDE TO TAKE IT OFF"
				else "DROP IT ON A PLACE"
		elseif waiting then
			local hero = if context.view then context.view.heroes[waiting] else nil
			local name = HeroStats.displayName(waiting, hero ~= nil and hero.ascended)
			hint.Text = `TAP WHO {string.upper(name)} REPLACES`
		else
			hint.Text = if open then "TAP OR DRAG A HERO TO ADD IT" else "TAP OR DRAG A HERO TO SWAP IT IN"
		end
	end
	drag = HeroDrag.create({
		window = content,
		list = scroll,
		picture = picture,
		moved = function(what: HeroDrag.Held, point: Vector2)
			local over: number? = nil
			for slot, place in places do
				if inside(place.root, point) then
					over = slot
				end
			end
			if held == what and over == target then
				return
			end
			held, target = what, over
			if waiting then
				waiting = nil
				draw()
			else
				mark()
			end
		end,
		dropped = function(what: HeroDrag.Held, point: Vector2)
			local over, from = target, what.from
			held, target = nil, nil
			if over then
				put(what.heroId, over)
			elseif from and not inside(side, point) then
				takeOff(from)
			end
			draw()
		end,
	})
	for slot, place in places do
		place.tap.Activated:Connect(function()
			tapPlace(slot)
		end)
		place.tap.InputBegan:Connect(function(input: InputObject)
			if team[slot] ~= TeamSlots.OPEN then
				drag.press(team[slot], slot, input)
			end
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
		-- On the team: dimmed under a check.
		local check = MoreKit.frame("OnTeam", at(0, 0), at(1, 1), root, 10)
		check.BackgroundColor3 = C.Ink
		check.BackgroundTransparency = 0.5
		ArenaKit.icon(check, "Check", UiIcons.Check, 0.5, 0.5, 0.62, 11)
		local stroke = SuperheroTheme.stroke(root, C.EmeraldLight, 4)
		root.Activated:Connect(function()
			tapHero(heroId)
		end)
		root.InputBegan:Connect(function(input: InputObject)
			drag.press(heroId, nil, input)
		end)
		local tile: Tile = { root = root, art = art, check = check, stroke = stroke }
		tiles[heroId] = tile
		return tile
	end

	best.root.Activated:Connect(function()
		if not Passes.has(context.view, BEST_PASS) then
			SoundPlayer.play("ui_error")
			context.offerPass(BEST_PASS)
			return
		end
		SoundPlayer.play("ui_click")
		local strongest = table.move(order, 1, math.min(#order, TeamSlots.SIZE), 1, {})
		table.sort(strongest, function(a: string, b: string): boolean
			local frontA, frontB = FRONT[HeroDefinitions[a].role] or 9, FRONT[HeroDefinitions[b].role] or 9
			return if frontA ~= frontB then frontA < frontB else powers[a] > powers[b]
		end)
		team = TeamSlots.padded(strongest)
		changed = true
		waiting = nil
		draw()
	end)
	save.root.Activated:Connect(function()
		if not changed then
			return
		elseif TeamSlots.count(team) == 0 then
			SoundPlayer.play("ui_error")
			context.toast("PICK AT LEAST ONE HERO", false)
			return
		end
		SoundPlayer.play("ui_click")
		context.send("SetTeam", kind, team)
		changed = false
		window.hide()
		context.toast(if kind == "Attack" then "ATTACK TEAM SAVED" else "DEFENSE TEAM SAVED", true)
	end)

	draw = function()
		local view = context.view
		if view == nil then
			return
		end
		local built = ArenaTeams.build(view :: any, team)
		local heroes = ArenaKit.heroesByPlace(built)
		for slot, place in places do
			place.show(heroes[slot])
		end
		mark()
		power.Text = `POWER {SuperheroTheme.withCommas(ArenaTeams.power(built))}`
		local owned = Passes.has(view, BEST_PASS)
		best.setPalette(if owned then BUTTONS.Cyan else BUTTONS.Purple)
		best.setIcon(if owned then "" else UiIcons.Lock)
		save.setPalette(if changed then BUTTONS.Green else BUTTONS.Disabled)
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
			local tile = tileOf(heroId)
			tile.art.Image = picture(heroId)
			tile.check.Visible = table.find(team, heroId) ~= nil
			-- The hero that waits for a place stands out from the others.
			tile.stroke.Enabled = heroId == waiting
			tile.art.ImageTransparency = if waiting and heroId ~= waiting then 0.55 else 0
			tile.root.LayoutOrder = index
			tile.root.Visible = true
		end
	end
	window.update = function()
		local view = context.view
		if view == nil then
			return
		end
		count()
		if not changed then
			team = TeamSlots.padded(if kind == "Attack" then view.arena.attack else view.arena.defense)
		end
		draw()
	end
	window.animate = function(elapsed: number)
		for _, place in places do
			place.animate(elapsed)
		end
	end
	local hide = window.hide
	window.hide = function()
		drag.cancel()
		hide()
	end
	return window,
		function(which: ArenaKit.TeamKind)
			kind = which
			changed, filter, waiting = false, nil, nil
			held, target = nil, nil
			window.titleLabel.Text = if which == "Attack" then "ATTACK TEAM" else "DEFENSE TEAM"
			scroll.CanvasPosition = Vector2.zero
			window.show()
		end
end

return TeamEditor
