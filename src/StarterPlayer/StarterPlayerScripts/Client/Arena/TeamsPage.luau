--!strict
-- The arena's TEAMS tab: the ATTACK or the DEFENSE team, apart from the main team, standing on the arena's floor as it
-- does in a fight, and beside it which origin beats which. EDIT or a tap on the team opens its editor (TeamEditor).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local OriginRing = require(script.Parent.Parent.UI.OriginRing)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local LOOK = ArenaTheme.COLORS
local at = UDim2.fromScale
-- The team's width; the counter chart has the rest.
local WIDE, GAP = 0.575, 0.012
-- Where each place's feet are on the floor: the front at the right, places 1 and 3 on the upper row.
local STANDS = {
	{ x = 0.84, feet = 0.67 },
	{ x = 0.62, feet = 0.94 },
	{ x = 0.38, feet = 0.67 },
	{ x = 0.16, feet = 0.94 },
}
local HERO_HEIGHT = 0.25
local KINDS: { ArenaKit.TeamKind } = { "Attack", "Defense" }
local ABOUT = {
	Attack = "THE TEAM YOU ATTACK WITH",
	Defense = "OTHERS FIGHT THIS TEAM WHILE YOU'RE AWAY",
}

local TeamsPage = {}

-- The team on the colosseum's sand, with a + where nobody stands.
local function buildFloor(parent: Frame): (Frame, { ArenaKit.Figure }, { TextLabel })
	local floor = MoreKit.frame("Floor", at(0.01, 0.145), at(0.98, 0.64), parent, 7)
	floor.ClipsDescendants = true
	-- The map from its gates down.
	local map = SpriteSheets.backgrounds.ArenaColosseum
	local ground = ArenaTheme.picture("Colosseum", map.image, at(0, 0), at(1, 1), floor, 1, Enum.ScaleType.Crop)
	ground.ImageRectOffset = Vector2.new(map.size.X * 0.2, map.size.Y * 0.4)
	ground.ImageRectSize = map.size * Vector2.new(0.6, 0.6)
	local figures: { ArenaKit.Figure } = {}
	local open: { TextLabel } = {}
	for slot, stand in STANDS do
		-- The upper row stands behind the lower one.
		local z = 9 + math.floor(stand.feet * 4)
		figures[slot] = ArenaKit.figure(floor, "Hero" .. slot, stand.x, stand.feet, HERO_HEIGHT, z, false, slot * 0.6)
		open[slot] = ArenaKit.text(floor, "Open" .. slot, "+", LOOK.Sand, stand.x - 0.08, stand.feet - 0.24, 0.16, 0.2)
	end
	return floor, figures, open
end

function TeamsPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Teams", at(0, 0), at(1, 1), parent, 6)
	local kind: ArenaKit.TeamKind = "Attack"
	local update: () -> ()

	local tabs = MoreKit.tabBar(frame, { "ATTACK", "DEFENSE" }, at(0, 0), at(WIDE, 0.13), function(index: number)
		SoundPlayer.play("ui_tab")
		kind = KINDS[index]
		update()
	end, "Stone")
	tabs.select(1)

	local side = ArenaTheme.card("Team", at(0, 0.16), at(WIDE, 0.84), frame, 6)
	local about = ArenaKit.text(side, "About", "", LOOK.Dust, 0.04, 0.04, 0.92, 0.075)
	local floor, figures, open = buildFloor(side)
	local power = ArenaKit.text(side, "Power", "", LOOK.Gold, 0.045, 0.83, 0.5, 0.105, ArenaKit.LEFT)
	local tap = MenuKit.blankButton("Tap", LOOK.Pit, at(0, 0), at(1, 1), floor)
	tap.BackgroundTransparency = 1
	tap.ZIndex = 20
	local change = MoreKit.button("Edit", "EDIT", at(0.6, 0.81), at(0.36, 0.155), side, "Blue", 9)
	for _, button in { tap, change.root } do
		button.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			context.editTeam(kind)
		end)
	end

	local chart = ArenaTheme.card("Counters", at(WIDE + GAP, 0), at(1 - WIDE - GAP, 1), frame, 6)
	ArenaKit.text(chart, "Title", "ORIGIN COUNTER CHART", LOOK.Gold, 0.05, 0.035, 0.9, 0.07)
	local ring = OriginRing.chart(chart, at(0.5, 0.125), at(0.78, 0.69), 8)
	-- Only the sentence under the ring says what the picked origin beats; the red arrow shows what beats it.
	ring.titleLabel.Position = at(0.5, 0.5)
	ring.beatsLabel.Visible = false
	ring.weakLabel.Visible = false
	local rule = ring.ruleLabel
	rule.Position = at(0.5, 0.895)
	rule.Size = at(0.92, 0.1)
	rule.TextColor3 = LOOK.Sand
	rule.TextWrapped = true
	rule.Parent = chart

	update = function()
		local view = context.view
		if view == nil or not frame.Visible then
			return
		end
		local team = ArenaTeams.build(view :: any, if kind == "Attack" then view.arena.attack else view.arena.defense)
		about.Text = ABOUT[kind]
		local heroes = ArenaKit.heroesByPlace(team)
		for slot, figure in figures do
			figure.show(heroes[slot])
			open[slot].Visible = heroes[slot] == nil
		end
		power.Text = `POWER {SuperheroTheme.withCommas(ArenaTeams.power(team))}`
	end
	return {
		frame = frame,
		update = update,
		animate = function(elapsed: number)
			for _, figure in figures do
				figure.animate(elapsed)
			end
		end,
		opened = update,
	}
end

return TeamsPage
