--!strict
-- The arena's FIGHT tab: three gates with a rival's team standing in each, what they're worth and FIGHT; the bars
-- are down while rivals are looked for. Under them the attack team, AUTO or tapping the ultimates yourself, and
-- NEW RIVALS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local ART = UiIcons.Arena
local at = UDim2.fromScale
local STRETCH = Enum.ScaleType.Stretch
-- Seconds without an answer before FIGHT can be pressed again.
local PATIENCE = 4

-- A gate: how much of its card the picture has, where its heroes stand by place (the front two ahead of the others)
-- and how tall, and the bars up and down.
local SCENE = 0.72
local STANDS = {
	{ x = 0.385, feet = 0.955, z = 6 },
	{ x = 0.615, feet = 0.955, z = 6 },
	{ x = 0.19, feet = 0.895, z = 5 },
	{ x = 0.81, feet = 0.895, z = 5 },
}
local HERO_HEIGHT = 0.31
local BARS_UP, BARS_DOWN = at(0.07, -0.69), at(0.07, 0.07)
local RAISE = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local DROP = TweenInfo.new(0.32, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)

local RivalsPage = {}

type Card = {
	set: (rival: ArenaTeams.Rival?, looking: boolean, tickets: number, season: number) -> (),
	animate: (elapsed: number) -> (),
}

local function buildCard(parent: Frame, index: number, onFight: () -> ()): Card
	local width, gap = 0.325, 0.0125
	local card = ArenaTheme.card(`Rival{index}`, at((index - 1) * (width + gap), 0), at(width, 0.79), parent, 6, 0.36)

	-- The gate: tunnel, heroes, bars, and the wall in front of them.
	local scene = MoreKit.frame("Gate", at(0.012, 0.012), at(0.976, SCENE), card, 6)
	scene.ClipsDescendants = true
	ArenaTheme.picture("Tunnel", ART.GateBack, at(0, 0), at(1, 1), scene, 1, STRETCH)
	local figures: { ArenaKit.Figure } = {}
	for slot, stand in STANDS do
		figures[slot] = ArenaKit.figure(
			scene,
			TeamSlots.SHORT[slot],
			stand.x,
			stand.feet,
			HERO_HEIGHT,
			stand.z,
			stand.x > 0.5,
			slot * 0.6 + index
		)
	end
	local bars = ArenaTheme.picture("Bars", ART.Portcullis, BARS_DOWN, at(0.86, 0.86), scene, 8, STRETCH)
	bars.ResampleMode = Enum.ResamplerMode.Pixelated
	ArenaTheme.picture("Wall", ART.GateFront, at(0, 0), at(1, 1), scene, 9, STRETCH)
	local shade = MoreKit.frame("Shade", at(0.12, 0.13), at(0.76, 0.24), scene, 10)
	local name = ArenaKit.text(shade, "Name", "", C.White, 0.02, 0.1, 0.96, 0.52, nil, 11)
	local line = ArenaKit.text(shade, "Line", "", LOOK.Sand, 0.02, 0.62, 0.96, 0.36, nil, 11)

	-- The tier's sign over the arch.
	local listed = ArenaConfig.TIERS[index]
	local sign = ArenaTheme.picture("Sign", ART.Title, at(0.5, -0.03), at(0.62, 0.115), card, 12)
	sign.AnchorPoint = Vector2.new(0.5, 0)
	sign.ResampleMode = Enum.ResamplerMode.Pixelated
	sign.ScaleType = Enum.ScaleType.Slice
	sign.SliceCenter = Rect.new(42, 24, 102, 48)
	sign.SliceScale = 0.36
	local enamel = Instance.new("UIGradient")
	enamel.Rotation = 90
	enamel.Parent = sign
	local tier = ArenaKit.text(sign, "Label", "", C.White, 0.13, 0.2, 0.74, 0.58, nil, 13)

	-- The stone under the gate: each hero's origin and level under them, what it's worth and FIGHT.
	local tags: { (hero: PlayerDataTypes.CardHero?) -> () } = {}
	for slot, stand in STANDS do
		tags[slot] = ArenaKit.tag(card, stand.x, SCENE + 0.022, 0.19, 0.068, 8)
	end
	local power = ArenaKit.text(card, "Power", "", LOOK.Gold, 0.045, 0.803, 0.475, 0.08, ArenaKit.LEFT)
	local points = ArenaKit.text(card, "Points", "", LOOK.Sand, 0.045, 0.887, 0.265, 0.076, ArenaKit.LEFT)
	local token = ArenaKit.icon(card, "Token", ART.Token, 0.35, 0.924, 0.082)
	local tokens = ArenaKit.text(card, "Tokens", "", LOOK.Sand, 0.392, 0.887, 0.13, 0.076, ArenaKit.LEFT)
	local fight = SuperheroTheme.arcadeButton({
		name = "Fight",
		text = "FIGHT",
		position = at(0.535, 0.805),
		size = at(0.43, 0.162),
		parent = card,
		palette = BUTTONS.Red,
		icon = ART.Ticket,
		zIndex = 9,
	})
	fight.root.Activated:Connect(function()
		onFight()
	end)

	local open = false
	local function bar(up: boolean)
		if up ~= open then
			open = up
			TweenService:Create(bars, if up then RAISE else DROP, { Position = if up then BARS_UP else BARS_DOWN })
				:Play()
		end
	end
	return {
		animate = function(elapsed: number)
			for _, figure in figures do
				figure.animate(elapsed)
			end
		end,
		set = function(rival: ArenaTeams.Rival?, looking: boolean, tickets: number, season: number)
			local shown = rival ~= nil
			fight.root.Visible = shown
			token.Visible = shown
			bar(shown)
			-- A gate nobody comes to has no tier.
			sign.Visible = shown or looking
			local look = ArenaKit.TIERS[if rival then rival.tier else listed]
			tier.Text = look.label
			enamel.Color = ColorSequence.new(C.White:Lerp(look.light, 0.5), C.White:Lerp(look.deep, 0.35))
			local heroes: { [number]: PlayerDataTypes.CardHero } = {}
			if rival then
				for _, placed in rival.team.heroes do
					heroes[placed.slot] = placed.hero
				end
			end
			for slot, figure in figures do
				figure.show(heroes[slot])
				tags[slot](heroes[slot])
			end
			if rival == nil then
				name.Text = if looking then "LOOKING..." else "NO RIVAL YET"
				line.Text = if looking then "" else "CHECK BACK SOON"
				line.TextColor3 = LOOK.Sand
				power.Text, points.Text, tokens.Text = "", "", ""
				return
			end
			local worth = ArenaConfig.RULES[rival.tier]
			points.Text = `+{worth.points} PTS`
			name.Text = rival.name
			local player = rival.card
			local rank = if player.season == season
				then `  •  {ArenaRules.rankAt(ArenaRules.rankFor(player.points)).name}`
				else ""
			line.Text = `LEVEL {player.level}{rank}`
			line.TextColor3 = LOOK.Sand
			power.Text = `POWER {SuperheroTheme.powerText(rival.power, true)}`
			tokens.Text = `+{worth.tokens}`
			fight.setText(if tickets > 0 then "FIGHT" else "GET MORE")
			fight.setPalette(if tickets > 0 then BUTTONS.Red else BUTTONS.Gold)
		end,
	}
end

function RivalsPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Rivals", at(0, 0), at(1, 1), parent, 6)
	local update: () -> ()
	-- When a fight was last asked for.
	local askedAt = -math.huge

	-- With the bought ones and the event's, which are used once the ones that come back are gone.
	local function ticketsNow(): number
		local view = context.view
		if view == nil then
			return 0
		end
		return (ArenaRules.tickets(view.arena.tickets, view.arena.ticketAt, context.now())) + view.arenaTickets
	end

	local cards: { Card } = {}
	for index in ArenaConfig.TIERS do
		cards[index] = buildCard(frame, index, function()
			local now = os.clock()
			if now - askedAt < PATIENCE then
				return
			elseif ticketsNow() < 1 then
				SoundPlayer.play("ui_click")
				context.getTickets()
				return
			end
			askedAt = now
			SoundPlayer.play("ui_click")
			context.send("Fight", index, context.auto)
		end)
	end

	local bar = ArenaTheme.card("Attack", at(0, 0.815), at(1, 0.185), frame, 6)
	ArenaKit.text(bar, "Title", "YOUR ATTACK TEAM", LOOK.Gold, 0.02, 0.17, 0.195, 0.28, ArenaKit.LEFT)
	local power = ArenaKit.text(bar, "Power", "", C.White, 0.02, 0.52, 0.195, 0.32, ArenaKit.LEFT)
	local showTeam = ArenaKit.teamRow(bar, at(0.232, 0.13), at(0.235, 0.74), 8)
	local edit = SuperheroTheme.arcadeButton({
		name = "Edit",
		text = "EDIT",
		position = at(0.475, 0.16),
		size = at(0.105, 0.68),
		parent = bar,
		palette = BUTTONS.Cyan,
		zIndex = 9,
	})
	edit.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.go("Teams")
	end)
	local auto = SuperheroTheme.arcadeButton({
		name = "Auto",
		text = "",
		position = at(0.595, 0.16),
		size = at(0.18, 0.68),
		parent = bar,
		palette = BUTTONS.Green,
		zIndex = 9,
	})
	auto.root.Activated:Connect(function()
		context.setAuto(not context.auto)
	end)
	local renew = SuperheroTheme.arcadeButton({
		name = "NewRivals",
		text = "NEW RIVALS",
		position = at(0.79, 0.16),
		size = at(0.195, 0.68),
		parent = bar,
		palette = BUTTONS.Cyan,
		zIndex = 9,
	})
	local function renewIn(): number
		local view = context.view
		return if view then view.arena.refreshedAt + ArenaConfig.REFRESH_SECONDS - context.now() else 0
	end
	renew.root.Activated:Connect(function()
		if renewIn() > 0 then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_click")
		if context.state then
			context.state.rivals = nil
		end
		update()
		context.send("Refresh")
	end)

	-- Whether the cards say FIGHT: they're drawn again when a ticket comes back or the last one goes.
	local ready = false
	local function clock()
		if (ticketsNow() > 0) ~= ready then
			update()
			return
		end
		local left = renewIn()
		renew.setText(if left > 0 then `NEW IN {ArenaKit.time(left)}` else "NEW RIVALS")
		renew.setPalette(if left > 0 then BUTTONS.Disabled else BUTTONS.Cyan)
	end

	update = function()
		local state, view = context.state, context.view
		local rivals = if state then state.rivals else nil
		local tickets = ticketsNow()
		ready = tickets > 0
		for index, card in cards do
			card.set(if rivals then rivals[index] else nil, rivals == nil, tickets, if state then state.season else 0)
		end
		if view then
			showTeam(ArenaTeams.build(view :: any, view.arena.attack))
		end
		power.Text = if state then `POWER {SuperheroTheme.powerText(state.attackPower, true)}` else ""
		auto.setText(if context.auto then "AUTO: ON" else "AUTO: OFF")
		auto.setPalette(if context.auto then BUTTONS.Green else BUTTONS.Slate)
		clock()
	end
	return {
		frame = frame,
		update = update,
		clock = clock,
		animate = function(elapsed: number)
			for _, card in cards do
				card.animate(elapsed)
			end
		end,
		opened = function()
			askedAt = -math.huge
		end,
	}
end

return RivalsPage
