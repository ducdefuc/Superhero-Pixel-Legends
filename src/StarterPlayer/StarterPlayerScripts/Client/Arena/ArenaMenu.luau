--!strict
-- The ARENA (docs/ARENA.md), opened from the PLAY menu: your standard with your rank, tickets and tokens on the left,
-- the week's rule on top, and under it FIGHT, TEAMS, LOG, RANKS, SHOP and LADDER, each its own module here, as are the
-- windows over them (TeamEditor, PlayerWindow, SkinWindow, ChestWindow, TicketsWindow). It also shows what a claim gave, how last
-- season ended, and the fights (ArenaFight). What happened comes on the Arena remote (ArenaService lists
-- its messages); points, tokens, tickets and the log come with the save's view (setData).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local ArenaWeeks = require(ReplicatedStorage.Features.Arena.ArenaWeeks)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaFight = require(script.Parent.ArenaFight)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)
local ChestWindow = require(script.Parent.ChestWindow)
local LadderPage = require(script.Parent.LadderPage)
local LogPage = require(script.Parent.LogPage)
local PlayerWindow = require(script.Parent.PlayerWindow)
local RanksPage = require(script.Parent.RanksPage)
local RivalsPage = require(script.Parent.RivalsPage)
local ShopPage = require(script.Parent.ShopPage)
local SkinWindow = require(script.Parent.SkinWindow)
local TeamEditor = require(script.Parent.TeamEditor)
local TeamsPage = require(script.Parent.TeamsPage)
local TicketsWindow = require(script.Parent.TicketsWindow)

type PlayerView = PlayerDataTypes.PlayerView

local C = SuperheroTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local LOOK = ArenaTheme.COLORS
local at = UDim2.fromScale
-- Seconds a message stays.
local NOTE_TIME = 3
-- Seconds the server's clock can be off ours before it counts: only Studio's SKIP moves it that far.
local CLOCK_SLACK = 60
-- The standard's width, and where the pages start.
local SIDE = 0.2
local BODY_Y = 0.268
-- Seconds between two looks at the standing heroes' poses.
local POSE_TIME = 0.1

local TABS: { { id: string, label: string } } = {
	{ id = "Fight", label = "FIGHT" },
	{ id = "Teams", label = "TEAMS" },
	{ id = "Log", label = "LOG" },
	{ id = "Ranks", label = "RANKS" },
	{ id = "Shop", label = "SHOP" },
	{ id = "Ladder", label = "LADDER" },
}

type Menu = {
	open: () -> (),
	close: () -> (),
	setData: (view: PlayerView) -> (),
}

local ArenaMenu = {}

-- The one there is. The functions below reach it, so the battle screen needn't hold on to it (BattleView.start is at
-- Luau's limit of locals).
local menu: Menu? = nil

function ArenaMenu.open()
	if menu then
		menu.open()
	end
end

-- Without a word: another menu opens over it.
function ArenaMenu.close()
	if menu then
		menu.close()
	end
end

function ArenaMenu.setData(view: PlayerView)
	if menu then
		menu.setData(view)
	end
end

-- What keeps this player out ("OPENS SOON"), or nil.
function ArenaMenu.locked(): string?
	local clock = ArenaRules.clock(workspace:GetServerTimeNow())
	if not clock.open and Players.LocalPlayer:GetAttribute("ArenaTester") ~= true then
		return "OPENS SOON"
	end
	return nil
end

-- `onStart`: a fight comes up, so every other menu closes. `onClose` and `onBack`: the X and BACK. `onOffer`: a button
-- that needs a gamepass was pressed without it.
function ArenaMenu.create(
	menuLayer: Frame,
	callbacks: { onStart: () -> (), onClose: () -> (), onBack: () -> (), onOffer: (passId: string) -> () }
)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Arena") :: RemoteEvent
	local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
	local modal = SuperheroTheme.modal({
		name = "ArenaMenu",
		title = "ARENA",
		parent = menuLayer,
		size = at(0.9, 0.86),
		showBack = true,
	})
	ArenaTheme.dress(modal, true)
	local content = modal.content

	-- A message over everything, for a few seconds.
	local note = SuperheroTheme.text("ArenaNotice", "", C.GoldLight, at(0.135, 0.12), at(0.73, 0.065), menuLayer, {
		strokeThickness = 1.6,
		zIndex = 75,
	})
	note.BackgroundColor3 = LOOK.Pit
	note.BackgroundTransparency = 0.04
	note.Visible = false
	local notes = 0
	local function toast(text: string, good: boolean)
		notes += 1
		local mine = notes
		note.Text = text
		note.TextColor3 = if good then LOOK.Gold else C.CrimsonLight
		note.Visible = true
		task.delay(NOTE_TIME, function()
			if mine == notes then
				note.Visible = false
			end
		end)
	end

	local ticketsWindow = TicketsWindow.create(menuLayer, function(packId: string)
		shopRemote:FireServer("BuyTickets", packId)
	end, toast)

	local offset = 0
	local shownPage = 1
	local pages: { ArenaKit.Page } = {}
	local tabs: MoreKit.TabBar
	local refresh: () -> ()
	local context: ArenaKit.Context
	local teamEditor: ArenaKit.Window, skinWindow: ArenaKit.Window, chestWindow: ArenaKit.Window
	local playerWindow: ArenaKit.Window
	local editTeam: (kind: ArenaKit.TeamKind) -> ()
	local showPlayer: (player: ArenaKit.Scouted) -> ()
	-- The free tickets held, the ones on top of them (bought or from the event), and seconds until the next free one.
	local function ticketsNow(): (number, number, number?)
		local view = context.view
		if view == nil then
			return 0, 0, nil
		end
		local now = context.now()
		local held, nextAt = ArenaRules.tickets(view.arena.tickets, view.arena.ticketAt, now)
		return held, view.arenaTickets, if nextAt then nextAt - now else nil
	end
	local function choose(index: number)
		shownPage = index
		tabs.select(index)
		for other, page in pages do
			page.frame.Visible = other == index
		end
		local page = pages[index]
		if page.opened then
			page.opened()
		end
		page.update()
	end
	context = {
		view = nil :: PlayerView?,
		state = nil :: ArenaTeams.State?,
		send = function(action: string, value: any?, extra: any?)
			remote:FireServer(action, value, extra)
		end,
		now = function(): number
			return workspace:GetServerTimeNow() + offset
		end,
		auto = true,
		setAuto = function(on: boolean)
			context.auto = on
			SoundPlayer.play(if on then "ui_toggle_on" else "ui_toggle_off")
			refresh()
		end,
		toast = toast,
		getTickets = function()
			local held, extra, nextIn = ticketsNow()
			ticketsWindow.open(held + extra, nextIn)
		end,
		tickets = function(): number
			local held, extra = ticketsNow()
			return held + extra
		end,
		editTeam = function(kind: ArenaKit.TeamKind)
			editTeam(kind)
		end,
		showPlayer = function(player: ArenaKit.Scouted)
			showPlayer(player)
		end,
		showSkin = function()
			skinWindow.show()
		end,
		showChest = function()
			chestWindow.show()
		end,
		offerPass = callbacks.onOffer,
		scale = modal.panelScale,
	}
	teamEditor, editTeam = TeamEditor.create(menuLayer, context)
	playerWindow, showPlayer = PlayerWindow.create(menuLayer, context)
	skinWindow = SkinWindow.create(menuLayer, context)
	chestWindow = ChestWindow.create(menuLayer, context)
	local windows = { teamEditor, playerWindow, skinWindow, chestWindow }

	-- Your standard on the left, in your rank's color: its crest, the way to the next one, tickets and tokens.
	local standard, dye = ArenaTheme.standard(at(-0.004, -0.045), at(SIDE, 1.055), content, 6)
	local rankCrest, showCrest = ArenaKit.rankBadge(standard, at(0.5, 0.072), at(0.74, 0.29), 9)
	rankCrest.AnchorPoint = Vector2.new(0.5, 0)
	local rankName = ArenaKit.text(standard, "Name", "", C.White, 0.15, 0.372, 0.7, 0.062)
	local rankMeter = SuperheroTheme.meter({
		name = "Points",
		position = at(0.14, 0.448),
		size = at(0.72, 0.054),
		parent = standard,
		fillLight = LOOK.Gold,
		fillMain = LOOK.Bronze,
		text = "",
		zIndex = 9,
	})
	local rankNext = ArenaKit.text(standard, "Next", "", LOOK.Sand, 0.13, 0.512, 0.74, 0.036)
	local purse = MoreKit.frame("Purse", at(0.13, 0.575), at(0.74, 0.255), standard, 8)
	purse.BackgroundColor3 = C.Ink
	purse.BackgroundTransparency = 0.52
	SuperheroTheme.corner(purse, 4)
	ArenaKit.icon(purse, "Ticket", UiIcons.Arena.Ticket, 0.2, 0.22, 0.4, 10)
	local tickets = ArenaKit.text(purse, "Tickets", "", C.White, 0.4, 0.09, 0.35, 0.26, ArenaKit.LEFT, 10)
	-- More for Robux: the + shows it, and the tickets' whole half of the purse takes the tap.
	local more = MoreKit.button("GetTickets", "+", at(0.775, 0.06), at(0.2, 0.32), purse, "Green", 10)
	local tapTickets = Instance.new("TextButton")
	tapTickets.Name = "TapTickets"
	tapTickets.Text = ""
	tapTickets.BackgroundTransparency = 1
	tapTickets.Size = at(1, 0.62)
	tapTickets.ZIndex = 9
	tapTickets.Parent = purse
	for _, button in { more.root, tapTickets } do
		button.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			context.getTickets()
		end)
	end
	local nextTicket = ArenaKit.text(purse, "NextTicket", "", LOOK.Sand, 0.05, 0.41, 0.9, 0.17, nil, 10)
	ArenaKit.icon(purse, "Token", UiIcons.Arena.Token, 0.2, 0.8, 0.36, 10)
	local tokens = ArenaKit.text(purse, "Tokens", "", LOOK.Gold, 0.4, 0.675, 0.56, 0.25, ArenaKit.LEFT, 10)

	-- The week's rule on a tablet over the tabs.
	local right = MoreKit.frame("Right", at(SIDE + 0.012, 0), at(1 - SIDE - 0.012, 1), content, 5)
	local week = ArenaTheme.card("Week", at(0, 0.004), at(1, 0.146), right, 6, 0.3)
	local ruleIcon = ArenaKit.icon(week, "Origin", "", 0.043, 0.5, 0.62)
	local ruleName = ArenaKit.text(week, "Rule", "", LOOK.Gold, 0.085, 0.13, 0.5, 0.38, ArenaKit.LEFT)
	local seasonLine = ArenaKit.text(week, "Season", "", LOOK.Sand, 0.56, 0.14, 0.42, 0.34, ArenaKit.RIGHT)
	local ruleText = ArenaKit.text(week, "Text", "", C.OffWhite, 0.085, 0.555, 0.895, 0.29, ArenaKit.LEFT)

	local labels: { string } = {}
	for index, tab in TABS do
		labels[index] = tab.label
	end
	tabs = MoreKit.tabBar(right, labels, at(0, 0.163), at(1, 0.088), function(index: number)
		SoundPlayer.play("ui_tab")
		choose(index)
	end, "Stone")
	local body = MoreKit.frame("Body", at(0, BODY_Y), at(1, 1 - BODY_Y), right, 5)
	local ladder = LadderPage.create(body, context)
	pages = {
		RivalsPage.create(body, context),
		TeamsPage.create(body, context),
		LogPage.create(body, context),
		RanksPage.create(body, context),
		ShopPage.create(body, context),
		ladder,
	}
	for index, page in pages do
		page.frame.Visible = index == 1
	end
	tabs.select(1)

	-- What a claim or a purchase gave.
	local gift = SuperheroTheme.modal({ name = "ArenaPrize", title = "", parent = menuLayer, size = at(0.5, 0.44) })
	gift.shade.ZIndex = 40
	ArenaTheme.dress(gift)
	local giftStrip: Frame? = nil
	local function closeGift()
		SoundPlayer.play("ui_modal_close")
		gift.shade.Visible = false
	end
	gift.closeButton.root.Activated:Connect(closeGift)
	gift.shade.Activated:Connect(closeGift)
	local take = MoreKit.button("Take", "NICE!", at(0.25, 0.7), at(0.5, 0.24), gift.content, "Green", 9)
	take.root.Activated:Connect(closeGift)
	local function showGift(title: string, prize: ArenaConfig.Prize)
		gift.titleLabel.Text = title
		if giftStrip then
			giftStrip:Destroy()
		end
		giftStrip = ArenaKit.prizeStrip(gift.content, prize, at(0.08, 0.16), at(0.84, 0.42), 9, true)
		gift.shade.Visible = true
		SoundPlayer.play("ui_modal_open")
	end

	-- How last season ended, once.
	local finale = SuperheroTheme.modal({
		name = "ArenaSeasonEnd",
		title = "SEASON OVER",
		parent = menuLayer,
		size = at(0.54, 0.62),
	})
	finale.shade.ZIndex = 41
	ArenaTheme.dress(finale)
	local finaleSeason = ArenaKit.text(finale.content, "Season", "", LOOK.Sand, 0.05, 0.03, 0.9, 0.09)
	local finaleBadge, showFinaleBadge = ArenaKit.rankBadge(finale.content, at(0.5, 0.13), at(0.5, 0.36), 8)
	finaleBadge.AnchorPoint = Vector2.new(0.5, 0)
	local finaleRank = ArenaKit.text(finale.content, "Rank", "", C.White, 0.05, 0.5, 0.9, 0.12)
	local finaleLine = ArenaKit.text(finale.content, "Line", "", C.OffWhite, 0.05, 0.63, 0.9, 0.07)
	local finaleNow = ArenaKit.text(finale.content, "Now", "", LOOK.Gold, 0.05, 0.71, 0.9, 0.07)
	local onward = MoreKit.button("Onward", "NEW SEASON", at(0.25, 0.815), at(0.5, 0.165), finale.content, "Green", 9)
	-- Closed until the server's next view no longer has it.
	local endSeen = false
	local function closeFinale()
		SoundPlayer.play("ui_modal_close")
		finale.shade.Visible = false
		endSeen = true
		context.send("SeenEnd")
	end
	onward.root.Activated:Connect(closeFinale)
	finale.closeButton.root.Activated:Connect(closeFinale)
	local function showFinale(view: PlayerView)
		local ended = view.arena.ended
		if ended == nil then
			endSeen = false
			return
		elseif endSeen or finale.shade.Visible or not modal.shade.Visible then
			return
		end
		local rank = ArenaRules.rankAt(ended.rank)
		finaleSeason.Text = `{ArenaRules.seasonName(ended.season)} IS OVER`
		showFinaleBadge(ended.rank)
		finaleRank.Text = rank.name
		finaleRank.TextColor3 = rank.color:Lerp(C.White, 0.3)
		finaleLine.Text = if ended.tokens > 0
			then `{SuperheroTheme.withCommas(ended.points)} POINTS  •  +{SuperheroTheme.withCommas(ended.tokens)} ARENA TOKENS`
			else `{SuperheroTheme.withCommas(ended.points)} POINTS`
		finaleNow.Text = `EVERYONE STARTS OVER ON {ArenaRules.rankAt(1).name}`
		finale.shade.Visible = true
		SoundPlayer.play("battle_level_up")
	end

	local function clocks()
		local view, state = context.view, context.state
		if view then
			local held, extra, nextIn = ticketsNow()
			-- The ones on top get a line of their own.
			tickets.Text = `{held}/{ArenaConfig.TICKETS}` .. (if extra > 0 then `\n+{extra}` else "")
			tickets.Position = at(0.4, if extra > 0 then 0.015 else 0.09)
			tickets.Size = at(0.35, if extra > 0 then 0.39 else 0.26)
			tickets.TextColor3 = if held + extra > 0 then C.White else C.CrimsonLight
			nextTicket.Text = if nextIn then `NEXT IN {ArenaKit.time(nextIn)}` else "FULL"
			if ticketsWindow.isOpen() then
				ticketsWindow.set(held + extra, nextIn)
			end
		end
		if state then
			seasonLine.Text =
				`{ArenaRules.seasonName(state.season)} ENDS IN {ArenaKit.time(state.endsAt - context.now())}`
		end
		local page = pages[shownPage]
		if page.clock then
			page.clock()
		end
	end

	refresh = function()
		local view, state = context.view, context.state
		if view then
			local arena = view.arena
			local rank = ArenaRules.rankAt(arena.rank)
			showCrest(arena.rank)
			dye(rank.color:Lerp(C.Ink, 0.34))
			rankName.Text = rank.name
			rankName.TextColor3 = rank.color:Lerp(C.White, 0.3)
			local following, share = ArenaRules.nextRank(arena.points, arena.rank)
			rankMeter.setFillColor(rank.color:Lerp(C.White, 0.3), rank.color:Lerp(C.Ink, 0.25))
			rankMeter.setValue(share)
			if rankMeter.label then
				local points = SuperheroTheme.withCommas(arena.points)
				rankMeter.label.Text = if following
					then `{points} / {SuperheroTheme.withCommas(following.from)}`
					else `{points} POINTS`
			end
			rankNext.Text = if following then `NEXT: {following.name}` else "THE HIGHEST RANK"
			tokens.Text = SuperheroTheme.withCommas(arena.tokens)
			tabs.setNotify(3, arena.log[1] ~= nil and arena.log[1].at > arena.logSeen)
			tabs.setNotify(4, arena.claimable)
			showFinale(view)
		end
		if state then
			local rule = ArenaWeeks.rule(state.season, state.week)
			ruleName.Text = `WEEK {state.week}: {rule.name}`
			ruleIcon.Image = UiIcons.Origins[rule.origin or ""] or UiIcons.Bond
			ruleText.Text = string.upper(rule.text)
		end
		pages[shownPage].update()
		for _, window in windows do
			if window.update and window.isOpen() then
				window.update()
			end
		end
		clocks()
	end

	local function hide()
		modal.shade.Visible = false
		gift.shade.Visible = false
		finale.shade.Visible = false
		ticketsWindow.hide()
		for _, window in windows do
			window.hide()
		end
	end
	local function open()
		modal.shade.Visible = true
		modal.panelScale.Scale = 0.92
		TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SoundPlayer.play("ui_modal_open")
		choose(1)
		refresh()
		context.send("Open")
	end
	local function close()
		if modal.shade.Visible then
			hide()
			SoundPlayer.play("ui_modal_close")
			callbacks.onClose()
		end
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	local back = modal.backButton
	if back then
		back.setPalette(BUTTONS.Cyan)
		back.root.Activated:Connect(function()
			hide()
			SoundPlayer.play("ui_click")
			callbacks.onBack()
		end)
	end

	local fight = ArenaFight.create(menuLayer, function(action: string, value: any?)
		remote:FireServer(action, value)
	end, function()
		hide()
		-- A fight uses up the list.
		if context.state then
			context.state.rivals = nil
		end
		callbacks.onStart()
	end, function(message: string?)
		if message then
			toast(message, false)
		end
		open()
	end, function(on: boolean)
		context.auto = on
	end, function()
		-- Only told: the shop would open over the fight.
		SoundPlayer.play("ui_error")
		toast("3X SPEED NEEDS THE 3X SPEED PASS", false)
	end)

	local connection = remote.OnClientEvent:Connect(function(kind: string, value: any, extra: any)
		if fight.event(kind, value) then
			return
		elseif kind == "State" then
			local off = value.now - workspace:GetServerTimeNow()
			offset = if math.abs(off) > CLOCK_SLACK then off else 0
			-- Without rivals it's what holds until they're found; the list on screen stays that long.
			if value.rivals == nil and context.state then
				value.rivals = context.state.rivals
			end
			context.state = value
			if modal.shade.Visible then
				refresh()
			end
		elseif kind == "Notice" then
			SoundPlayer.play("ui_error")
			toast(value, false)
		elseif kind == "Prize" then
			showGift(value, extra)
		elseif kind == "Ladder" then
			ladder.show(value)
		elseif kind == "Attacked" then
			toast(
				if value.held
					then `YOUR DEFENSE HELD AGAINST @{value.name}!` .. (if value.tokens > 0
						then ` +{value.tokens} ARENA TOKENS`
						else "")
					else `@{value.name} BEAT YOUR DEFENSE. REVENGE IS IN THE ARENA'S LOG`,
				value.held
			)
		end
	end)
	-- Tickets bought, or why the shop didn't sell them.
	local shopConnection = shopRemote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "TicketsGot" then
			SoundPlayer.play("prog_gems_clink")
			SoundPlayer.play("battle_drop_special")
			ticketsWindow.hide()
			toast(`+{tostring(value)} ARENA TICKETS!`, true)
		elseif kind == "Refused" and ticketsWindow.isOpen() and typeof(value) == "string" then
			toast(value, false)
		end
	end)
	task.spawn(function()
		while modal.shade.Parent do
			if modal.shade.Visible then
				clocks()
			end
			task.wait(0.5)
		end
	end)
	local posedAt = 0
	local poses = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if not modal.shade.Visible or now - posedAt < POSE_TIME then
			return
		end
		posedAt = now
		local page = pages[shownPage]
		if page.animate then
			page.animate(now)
		end
		for _, window in windows do
			if window.animate and window.isOpen() then
				window.animate(now)
			end
		end
	end)
	menuLayer.Destroying:Connect(function()
		connection:Disconnect()
		shopConnection:Disconnect()
		poses:Disconnect()
	end)

	menu = {
		open = open,
		close = function()
			if modal.shade.Visible then
				hide()
			end
		end,
		setData = function(view: PlayerView)
			context.view = view
			if modal.shade.Visible then
				refresh()
			end
		end,
	}
end

return ArenaMenu
