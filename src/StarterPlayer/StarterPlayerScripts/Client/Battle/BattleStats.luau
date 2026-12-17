--!strict
-- The STATS button beside the battle (top-right, under PLAYERS) and its drop-down (PLAN.md, "Stats
-- panel"): this wave's damage dealt, damage taken and healing, with a bar for each hero and the pet,
-- and the team's damage per second and its peak. It's all added up here from the battle's events
-- (BattleView passes each one in), so the server sends nothing extra:
-- - Dealt: a Hit's damage goes to the hero whose id is its source, or to the pet (`pet`, source 0).
-- - Taken: a Hit on a hero.
-- - Healed: the HP a hero gained in a Heal (the event says the HP after, so it's measured from the
--   HP the hero had).
-- Damage per second is over the wave's battle time (game seconds, so 2x speed doesn't double it,
-- and pauses and the break between waves don't count). The peak is the most dealt in one of those
-- seconds. A new wave (or a restart) starts it all over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type BattleEvent = BattleTypes.BattleEvent
type Snapshot = BattleTypes.Snapshot
type FighterInfo = BattleTypes.FighterInfo

local COLORS = SuperheroTheme.COLORS

-- The key the pet's numbers are kept under.
local PET = "pet"
-- How often the open drop-down redraws, in seconds.
local REDRAW_EVERY = 0.25
-- Where the drop-down may reach down to, as a share of the screen's height (above the hero cards).
local PANEL_BOTTOM = 0.79

export type Tab = "Dealt" | "Taken" | "Healed"
local TABS: { Tab } = { "Dealt", "Taken", "Healed" }
local TAB_TEXT: { [Tab]: string } = { Dealt = "DEALT", Taken = "TAKEN", Healed = "HEALED" }
-- Each tab's bar color (light, main).
local BAR_COLORS: { [Tab]: { Color3 } } = {
	Dealt = { COLORS.CrimsonLight, COLORS.Crimson },
	Taken = { COLORS.CobaltLight, COLORS.Cobalt },
	Healed = { COLORS.EmeraldLight, COLORS.Emerald },
}
local TAB_ON: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(255, 198, 66),
	mid = Color3.fromRGB(232, 134, 18),
	deep = COLORS.AmberDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Gold,
}
local TAB_OFF: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.OffWhite,
	slice = UiIcons.Slices.Buttons.Slate,
}

-- One hero's (or the pet's) numbers this wave.
type Tally = {
	-- A hero id, or PET.
	key: string,
	-- Team slot (the pet after the heroes).
	order: number,
	Dealt: number,
	Taken: number,
	Healed: number,
}

type Row = {
	root: Frame,
	picture: ImageLabel,
	name: TextLabel,
	value: TextLabel,
	fill: Frame,
	fillGradient: UIGradient,
}

export type BattleStats = {
	button: SuperheroTheme.ArcadeButton,
	panel: SuperheroTheme.Panel,
	waveLabel: TextLabel,
	summary: TextLabel,
	tabButtons: { [Tab]: SuperheroTheme.ArcadeButton },
	rowsFrame: Frame,
	rows: { Row },
	tab: Tab,
	-- The battle's speed and whether it's paused (BattleView's), for the wave's battle time.
	clock: () -> (number, boolean),
	-- This wave so far.
	wave: number,
	running: boolean,
	seconds: number,
	-- Damage dealt in the battle second under way, and the most in any one second.
	bucket: number,
	bucketEnd: number,
	peak: number,
	-- By fighter id: which hero it is; the HP each hero had last.
	heroOf: { [number]: string },
	hpOf: { [number]: number },
	tallies: { [string]: Tally },
	petId: string?,
	sinceDraw: number,
	onOpened: () -> (),
}

local BattleStats = {}

local function short(value: number): string
	if value >= 1e6 then
		return string.format("%.1fM", value / 1e6)
	elseif value >= 1e4 then
		return string.format("%.1fK", value / 1e3)
	end
	return MenuKit.withCommas(math.floor(value + 0.5))
end

local function tallyFor(stats: BattleStats, key: string, order: number): Tally
	local tally = stats.tallies[key]
	if tally == nil then
		tally = { key = key, order = order, Dealt = 0, Taken = 0, Healed = 0 }
		stats.tallies[key] = tally
	end
	return tally
end

local function addHero(stats: BattleStats, fighter: FighterInfo)
	if fighter.side ~= "Hero" then
		return
	end
	stats.heroOf[fighter.id] = fighter.defId
	stats.hpOf[fighter.id] = fighter.hp
	tallyFor(stats, fighter.defId, fighter.slot)
end

-- Starts the numbers over for a new wave (the heroes and pet stay listed at 0).
local function startWave(stats: BattleStats, wave: number)
	stats.wave = wave
	stats.running = true
	stats.seconds = 0
	stats.bucket = 0
	stats.bucketEnd = 1
	stats.peak = 0
	for _, tally in stats.tallies do
		tally.Dealt = 0
		tally.Taken = 0
		tally.Healed = 0
	end
end

-- A new battle (a snapshot: a restart, a team change, a story stage): who's fighting, from zero.
function BattleStats.load(stats: BattleStats, snapshot: Snapshot)
	table.clear(stats.heroOf)
	table.clear(stats.hpOf)
	table.clear(stats.tallies)
	for _, fighter in snapshot.fighters do
		addHero(stats, fighter)
	end
	local pet = snapshot.pet
	stats.petId = if pet then pet.petId else nil
	if pet then
		tallyFor(stats, PET, 99)
	end
	startWave(stats, snapshot.wave)
end

-- One battle event (BattleView's handle passes each one).
function BattleStats.event(stats: BattleStats, event: BattleEvent)
	if event.kind == "Hit" then
		local hero = stats.heroOf[event.source]
		if event.pet == true and stats.petId then
			tallyFor(stats, PET, 99).Dealt += event.damage
			stats.bucket += event.damage
		elseif hero and stats.heroOf[event.target] == nil then
			local tally = stats.tallies[hero]
			if tally then
				tally.Dealt += event.damage
				stats.bucket += event.damage
			end
		end
		local target = stats.heroOf[event.target]
		if target then
			local tally = stats.tallies[target]
			if tally then
				tally.Taken += event.damage
			end
			stats.hpOf[event.target] = event.hp
		end
	elseif event.kind == "Heal" then
		local hero = stats.heroOf[event.id]
		if hero then
			local before = stats.hpOf[event.id] or event.hp
			local tally = stats.tallies[hero]
			if tally and event.hp > before and not event.revived then
				tally.Healed += event.hp - before
			end
			stats.hpOf[event.id] = event.hp
		end
	elseif event.kind == "HeroLevel" then
		-- A level-up's extra HP isn't healing.
		if stats.heroOf[event.id] then
			stats.hpOf[event.id] = event.hp
		end
	elseif event.kind == "Spawn" then
		addHero(stats, event.fighter)
	elseif event.kind == "WaveStart" then
		startWave(stats, event.wave)
	elseif event.kind == "WaveCleared" or event.kind == "Defeat" or event.kind == "StageOver" then
		stats.running = false
	end
end

local function ordered(stats: BattleStats): { Tally }
	local list: { Tally } = {}
	for _, tally in stats.tallies do
		table.insert(list, tally)
	end
	table.sort(list, function(a: Tally, b: Tally): boolean
		return a.order < b.order
	end)
	return list
end

local function makeRow(parent: Frame, index: number): Row
	local root = Instance.new("Frame")
	root.Name = `Row{index}`
	root.BackgroundColor3 = MenuKit.BOX_COLOR
	root.BorderSizePixel = 0
	root.ZIndex = 5
	root.Parent = parent
	SuperheroTheme.stroke(root, COLORS.Ink, 2)

	local picture = MenuKit.portrait("Picture", UDim2.fromScale(0.015, 0.08), UDim2.fromScale(0.84, 0.84), root, true)
	picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
	picture.ZIndex = 6

	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.17, 0.06),
		UDim2.fromScale(0.5, 0.44),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 6 }
	)
	local value = SuperheroTheme.text(
		"Value",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.6, 0.06),
		UDim2.fromScale(0.38, 0.44),
		root,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 6 }
	)

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = MenuKit.TRACK_COLOR
	track.BorderSizePixel = 0
	track.Position = UDim2.fromScale(0.17, 0.58)
	track.Size = UDim2.fromScale(0.81, 0.3)
	track.ZIndex = 6
	track.Parent = root
	SuperheroTheme.stroke(track, COLORS.Ink, 1)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = COLORS.White
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 7
	fill.Parent = track
	local fillGradient = SuperheroTheme.gradient(fill, COLORS.CrimsonLight, COLORS.Crimson, 90)

	return { root = root, picture = picture, name = name, value = value, fill = fill, fillGradient = fillGradient }
end

local function draw(stats: BattleStats)
	local tab = stats.tab
	local list = ordered(stats)
	local total, most = 0, 0
	for _, tally in list do
		total += tally[tab]
		most = math.max(most, tally[tab])
	end
	local dealt = 0
	for _, tally in list do
		dealt += tally.Dealt
	end
	local seconds = math.max(stats.seconds, 1)
	stats.waveLabel.Text = if stats.wave > 0 then `WAVE {stats.wave}` else "THIS WAVE"
	stats.summary.Text =
		`DPS {short(dealt / seconds)}   PEAK {short(math.max(stats.peak, stats.bucket))}   {TAB_TEXT[tab]} {short(total)}`

	local count = #list
	local gap = 0.02
	local height = if count > 0 then math.min(0.2, (1 - gap * (count - 1)) / count) else 0.2
	for index, tally in list do
		local row = stats.rows[index]
		if row == nil then
			row = makeRow(stats.rowsFrame, index)
			stats.rows[index] = row
		end
		row.root.Visible = true
		row.root.Position = UDim2.fromScale(0, (index - 1) * (height + gap))
		row.root.Size = UDim2.fromScale(1, height)
		if tally.key == PET then
			local petId = stats.petId or ""
			local definition = PetDefinitions[petId]
			local art = SpriteSheets.pets[petId]
			row.picture.Image = if art then art.portrait.image else ""
			row.picture.BackgroundTransparency = 1
			row.name.Text = if definition then `PET: {string.upper(definition.name)}` else "PET"
		else
			MenuKit.showArt(row.picture, tally.key, true, false)
			local definition = HeroDefinitions[tally.key]
			row.name.Text = if definition then string.upper(definition.name) else string.upper(tally.key)
		end
		local amount = tally[tab]
		local share = if total > 0 then math.floor(amount / total * 100 + 0.5) else 0
		row.value.Text = `{short(amount)}  {share}%`
		row.fill.Size = UDim2.fromScale(if most > 0 then amount / most else 0, 1)
		local colors = BAR_COLORS[tab]
		row.fillGradient.Color = ColorSequence.new(colors[1], colors[2])
	end
	for index = count + 1, #stats.rows do
		stats.rows[index].root.Visible = false
	end
end

local function setTab(stats: BattleStats, tab: Tab)
	stats.tab = tab
	for name, button in stats.tabButtons do
		button.setPalette(if name == tab then TAB_ON else TAB_OFF)
	end
	draw(stats)
end

local function place(stats: BattleStats, viewW: number, viewH: number, topbarRightPx: number, topbarBottomPx: number)
	local layout = BattleLayout.adaptiveHudLayout(viewW, viewH, topbarRightPx, topbarBottomPx)
	local x, y, width, height = BattleLayout.rightColumnRow(layout, 3)
	stats.button.root.Position = UDim2.fromOffset(x, y)
	stats.button.root.Size = UDim2.fromOffset(width, height)

	local panelW = math.round(math.min(viewH * 0.6, viewW * 0.44))
	local panelTop = y + height + math.max(4, math.round(viewH * 0.009))
	local panelH = math.max(
		math.round(viewH * 0.3),
		math.min(math.round(viewH * 0.52), math.round(viewH * PANEL_BOTTOM) - panelTop)
	)
	stats.panel.root.Position = UDim2.fromOffset(layout.gemsRightX - panelW, panelTop)
	stats.panel.root.Size = UDim2.fromOffset(panelW, panelH)
end

local function close(stats: BattleStats)
	if not stats.panel.root.Visible then
		return
	end
	stats.panel.root.Visible = false
	stats.button.setPalette(SuperheroTheme.PALETTES.PauseIdle)
	SoundPlayer.play("ui_modal_close")
end

local function open(stats: BattleStats)
	stats.panel.root.Visible = true
	stats.button.setPalette(TAB_ON)
	SoundPlayer.play("ui_modal_open")
	stats.onOpened()
	draw(stats)
end

-- `clock` gives the battle's speed and whether it's paused; `onOpened` is called when the drop-down
-- opens (the PLAYERS drop-down closes then).
function BattleStats.create(hudLayer: Frame, clock: () -> (number, boolean), onOpened: () -> ()): BattleStats
	local button = SuperheroTheme.arcadeButton({
		name = "StatsButton",
		text = "STATS",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(1, 1),
		parent = hudLayer,
		palette = SuperheroTheme.PALETTES.PauseIdle,
		icon = UiIcons.Stats,
		zIndex = 4,
	})
	-- As tall as the label (arcadeButton's default is 0.58): the HUD button is short, and smaller
	-- than its 20 px grid the icon drops pixel rows.
	if button.icon then
		button.icon.Size = UDim2.fromScale(0.24, 0.72)
	end

	local holder = Instance.new("Frame")
	holder.Name = "StatsDropDown"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 29
	holder.Parent = hudLayer

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(1, 1),
		parent = holder,
		rimLight = COLORS.PurpleLight,
		rimMid = COLORS.Purple,
		rimDeep = COLORS.PurpleDeep,
		bodyTop = Color3.fromRGB(34, 26, 74),
		bodyBottom = Color3.fromRGB(18, 14, 42),
		rivets = true,
	})
	panel.root.Visible = false
	panel.root.Active = true

	local waveLabel = SuperheroTheme.text(
		"Wave",
		"THIS WAVE",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.02),
		UDim2.fromScale(0.5, 0.08),
		panel.body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)
	local summary = SuperheroTheme.text(
		"Summary",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.115),
		UDim2.fromScale(0.92, 0.06),
		panel.body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)

	local tabButtons: { [Tab]: SuperheroTheme.ArcadeButton } = {}
	for index, tab in TABS do
		local tabButton = SuperheroTheme.arcadeButton({
			name = `{tab}Tab`,
			text = TAB_TEXT[tab],
			position = UDim2.fromScale(0.04 + (index - 1) * 0.31, 0.195),
			size = UDim2.fromScale(0.29, 0.1),
			parent = panel.body,
			palette = TAB_OFF,
			zIndex = 6,
		})
		tabButtons[tab] = tabButton
	end

	local rowsFrame = Instance.new("Frame")
	rowsFrame.Name = "Rows"
	rowsFrame.BackgroundTransparency = 1
	rowsFrame.Position = UDim2.fromScale(0.04, 0.33)
	rowsFrame.Size = UDim2.fromScale(0.92, 0.64)
	rowsFrame.ZIndex = 5
	rowsFrame.Parent = panel.body

	local stats: BattleStats = {
		button = button,
		panel = panel,
		waveLabel = waveLabel,
		summary = summary,
		tabButtons = tabButtons,
		rowsFrame = rowsFrame,
		rows = {},
		tab = "Dealt",
		clock = clock,
		wave = 0,
		running = false,
		seconds = 0,
		bucket = 0,
		bucketEnd = 1,
		peak = 0,
		heroOf = {},
		hpOf = {},
		tallies = {},
		petId = nil,
		sinceDraw = 0,
		onOpened = onOpened,
	}

	for tab, tabButton in tabButtons do
		tabButton.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			setTab(stats, tab)
		end)
	end
	setTab(stats, "Dealt")

	button.root.Activated:Connect(function()
		if panel.root.Visible then
			close(stats)
		else
			open(stats)
		end
	end)

	-- The wave's battle time, and the drop-down redrawn while it's open.
	RunService.Heartbeat:Connect(function(dt: number)
		local speed, paused = stats.clock()
		if stats.running and not paused then
			stats.seconds += dt * speed
			while stats.seconds >= stats.bucketEnd do
				stats.peak = math.max(stats.peak, stats.bucket)
				stats.bucket = 0
				stats.bucketEnd += 1
			end
		end
		if panel.root.Visible then
			stats.sinceDraw += dt
			if stats.sinceDraw >= REDRAW_EVERY then
				stats.sinceDraw = 0
				draw(stats)
			end
		end
	end)

	PixelCanvas.onHudMetricsChanged(hudLayer, function(viewW: number, viewH: number, right: number, bottom: number)
		place(stats, viewW, viewH, right, bottom)
	end)
	return stats
end

function BattleStats.close(stats: BattleStats)
	close(stats)
end

return BattleStats
