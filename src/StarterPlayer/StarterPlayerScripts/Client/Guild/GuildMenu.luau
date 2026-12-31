--!strict
-- GUILDS (docs/GUILDS.md), opened from MORE: a full screen in the night city. Without a guild it's the skyline
-- (Skyline, Founding); with one it's the guild's own tower (Headquarters), whose rooms are its pages. Each page and
-- window is a module here. What happens comes on the Guild remote (GuildService lists its messages); the player's own
-- part comes with the save's view (setData). It also shows how a fight against the guild boss went.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local BagWindow = require(script.Parent.BagWindow)
local BossWindow = require(script.Parent.BossWindow)
local EliteWindow = require(script.Parent.EliteWindow)
local Founding = require(script.Parent.Founding)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)
local GuildText = require(script.Parent.GuildText)
local HallRoom = require(script.Parent.HallRoom)
local Headquarters = require(script.Parent.Headquarters)
local InspectWindow = require(script.Parent.InspectWindow)
local LabRoom = require(script.Parent.LabRoom)
local LadderWindow = require(script.Parent.LadderWindow)
local LevelPage = require(script.Parent.LevelPage)
local MemberCard = require(script.Parent.MemberCard)
local MemberWindows = require(script.Parent.MemberWindows)
local MissionsRoom = require(script.Parent.MissionsRoom)
local ResultWindow = require(script.Parent.ResultWindow)
local Skyline = require(script.Parent.Skyline)
local TicketsWindow = require(script.Parent.TicketsWindow)
local TrophyRoom = require(script.Parent.TrophyRoom)
local ValorWindow = require(script.Parent.ValorWindow)
local VaultRoom = require(script.Parent.VaultRoom)
local WarRoom = require(script.Parent.WarRoom)

type PlayerView = PlayerDataTypes.PlayerView
type PageName = GuildKit.PageName

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
-- Seconds a message stays.
local NOTE_TIME = 3
-- Seconds between two looks at the standing heroes' poses.
local POSE_TIME = 0.1
-- How dark a room's picture is behind its page.
local ROOM_SHADE = Color3.fromRGB(92, 92, 118)

type Menu = {
	open: () -> (),
	close: () -> (),
	setData: (view: PlayerView) -> (),
	loaded: (guildFight: boolean) -> (),
	result: (result: ResultWindow.Result) -> (),
	refused: (reason: string) -> (),
	openBag: (bagId: string) -> (),
	openWar: () -> (),
	openPass: () -> (),
}

local GuildMenu = {}

-- When season 1 started, as the server knows it (GuildService).
local function readSeason()
	local first = workspace:GetAttribute("GuildSeasonOne")
	if typeof(first) == "number" then
		GuildConfig.SEASON_ONE = first
	end
end
workspace:GetAttributeChangedSignal("GuildSeasonOne"):Connect(readSeason)
readSeason()

-- The one there is. The functions below reach it, so the battle screen needn't hold on to it (BattleView.start is at
-- Luau's limit of locals).
local menu: Menu? = nil

function GuildMenu.open()
	if menu then
		menu.open()
	end
end

-- Without a word: another menu opens over it.
function GuildMenu.close()
	if menu then
		menu.close()
	end
end

function GuildMenu.setData(view: PlayerView)
	if menu then
		menu.setData(view)
	end
end

-- A battle came up; `guildFight`: the one against the guild boss.
function GuildMenu.loaded(guildFight: boolean)
	if menu then
		menu.loaded(guildFight)
	end
end

function GuildMenu.result(result: ResultWindow.Result)
	if menu then
		menu.result(result)
	end
end

function GuildMenu.refused(reason: string)
	if menu then
		menu.refused(reason)
	end
end

-- A loot bag of the guilds, to look into and open: the BAG's OPEN, wherever the player is. false for any other bag.
function GuildMenu.openBag(bagId: string): boolean
	if menu and GuildBag.byId[bagId] then
		menu.openBag(bagId)
		return true
	end
	return false
end

-- The WAR ROOM, where a boss ticket is used: the BAG's USE. Without a guild, the skyline.
function GuildMenu.openWar()
	if menu then
		menu.openWar()
	end
end

-- The GUILD PASS, from its card in the shop, where BACK leads again. Without a guild it can be looked at all the same.
function GuildMenu.openPass()
	if menu then
		menu.openPass()
	end
end

-- Whether the boss and the pass are open for this player (testers have them while the server doesn't know the season).
function GuildMenu.live(): boolean
	local clock = GuildRules.clock(VipSeason.now())
	return clock.open or (not clock.over and Players.LocalPlayer:GetAttribute("GuildTester") == true)
end

-- What the last guild view was, for the red dots outside this menu.
local latestGuild: GuildTypes.View? = nil

-- Whether something in the guild waits for this player: the dot on MORE and on its GUILD tile.
function GuildMenu.waiting(view: PlayerView): boolean
	return GuildClaims.waiting(view.guild, latestGuild, GuildMenu.live(), VipSeason.now()).any
end

-- `onStart`: a fight comes up, so every other menu closes. `onClose`: the player closed it. `restricted`: whether Roblox
-- keeps paid random items from them. `onVip`: the shop at the VIP pass, instead of this menu; `onShop`: at its passes.
function GuildMenu.create(
	menuLayer: Frame,
	callbacks: {
		onStart: () -> (),
		onClose: () -> (),
		restricted: () -> boolean,
		onVip: () -> (),
		onShop: () -> (),
	}
)
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Guild") :: RemoteEvent
	local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
	local battleRequest = remotes:WaitForChild("BattleRequest") :: RemoteEvent

	-- The whole screen, wider than the canvas; `stage` is the canvas again.
	local root = Instance.new("TextButton")
	root.Name = "GuildMenu"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = Color3.fromRGB(8, 10, 26)
	root.BorderSizePixel = 0
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = at(0.5, 0.5)
	root.Size = at(3, 3)
	root.ZIndex = 2
	root.Visible = false
	root.Parent = menuLayer
	local stage = MoreKit.frame("Stage", at(0.5, 0.5), at(1 / 3, 1 / 3), root, 3)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	local function wide(name: string, image: string, z: number): ImageLabel
		local picture = GuildTheme.picture(name, image, at(0.5, 0.5), at(1, 1), stage, z, Enum.ScaleType.Crop)
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		PixelCanvas.onViewportScaleChanged(menuLayer.Parent :: Frame, function(x: number, y: number)
			picture.Size = at(x, y)
		end)
		return picture
	end
	wide("Sky", UiIcons.Guild.Sky, 1)
	local roomPicture = wide("Room", "", 2)
	roomPicture.ImageColor3 = ROOM_SHADE
	local pagesFrame = MoreKit.frame("Pages", at(0, 0), at(1, 1), stage, 3)
	local scale = Instance.new("UIScale")
	scale.Parent = pagesFrame
	local loading = GuildKit.text(stage, "Loading", "OPENING THE DOORS...", LOOK.Words, 0.3, 0.46, 0.4, 0.06, nil, 4)
	local exit = MoreKit.button("Close", "X", at(0.93, 0.03), at(0.05, 0.085), stage, "Red", 20)
	local exitShape = Instance.new("UIAspectRatioConstraint")
	exitShape.AspectRatio = 1
	exitShape.Parent = exit.root

	-- A message over everything, for a few seconds.
	local note = SuperheroTheme.text("GuildNotice", "", C.GoldLight, at(0.19, 0.145), at(0.62, 0.075), menuLayer, {
		strokeThickness = 1.6,
		zIndex = 75,
	})
	note.BackgroundColor3 = LOOK.Pit
	note.BackgroundTransparency = 0
	local noteEdge = Instance.new("UIStroke")
	noteEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	noteEdge.LineJoinMode = Enum.LineJoinMode.Miter
	noteEdge.Thickness = 3
	noteEdge.Parent = note
	local noteAir = Instance.new("UIPadding")
	noteAir.PaddingTop, noteAir.PaddingBottom = UDim.new(0.2, 0), UDim.new(0.2, 0)
	noteAir.PaddingLeft, noteAir.PaddingRight = UDim.new(0.03, 0), UDim.new(0.03, 0)
	noteAir.Parent = note
	note.Visible = false
	local notes = 0
	local function toast(text: string, good: boolean)
		notes += 1
		local mine = notes
		note.Text = text
		note.TextColor3 = if good then LOOK.Gold else C.CrimsonLight
		noteEdge.Color = note.TextColor3
		note.Visible = true
		task.delay(NOTE_TIME, function()
			if mine == notes then
				note.Visible = false
			end
		end)
	end

	-- "Are you sure".
	local question = GuildKit.window(menuLayer, "GuildQuestion", "", at(0.48, 0.44), 48)
	local questionText = GuildKit.text(question.content, "Text", "", C.White, 0.06, 0.14, 0.88, 0.36)
	local no = MoreKit.button("No", "NO", at(0.06, 0.66), at(0.41, 0.27), question.content, "Blue", 9)
	local yes = MoreKit.button("Yes", "", at(0.53, 0.66), at(0.41, 0.27), question.content, "Green", 9)
	local onYes = function() end
	no.root.Activated:Connect(function()
		SoundPlayer.play("ui_modal_close")
		question.hide()
	end)
	yes.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		question.hide()
		onYes()
	end)

	-- What a claim or a purchase gave.
	local gift = GuildKit.window(menuLayer, "GuildPrize", "", at(0.52, 0.44), 47)
	local giftStrip: Frame? = nil
	-- A patrol's: what each of its heroes learned.
	local giftXp = GuildKit.text(gift.content, "Xp", "", C.CyanLight, 0.1, 0.56, 0.8, 0.09)
	local take = MoreKit.button("Take", "NICE!", at(0.28, 0.68), at(0.44, 0.26), gift.content, "Green", 9)
	take.root.Activated:Connect(function()
		SoundPlayer.play("ui_modal_close")
		gift.hide()
	end)
	-- With loot bags in it.
	local unpack = MoreKit.button("Bags", "OPEN BAGS", at(0.51, 0.68), at(0.42, 0.26), gift.content, "Green", 9)
	unpack.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		gift.hide()
		GuildMenu.openBag(GuildKit.bag().id)
	end)

	local current: PageName? = nil
	local pages: { [string]: GuildKit.Page } = {}
	local context: GuildKit.Context
	local founding: Founding.Founding
	local inspect: (id: string) -> ()
	local people: MemberWindows.MemberWindows
	local member: MemberCard.MemberCard
	local ladder: GuildKit.Window
	local bossInfo: GuildKit.Window
	local valorInfo: GuildKit.Window
	local eliteInfo: GuildKit.Window
	local tickets: GuildKit.Window
	local bags: BagWindow.BagWindow

	local function clocks()
		local page = if current then pages[current] else nil
		if page and page.clock then
			page.clock()
		end
	end
	-- The shop's card led to the pass.
	local fromShop = false
	local function show(name: PageName)
		fromShop = fromShop and name == "Trophy"
		current = name
		loading.Visible = false
		for other, page in pages do
			page.frame.Visible = other == name
		end
		local page = pages[name]
		roomPicture.Image = if page.room then UiIcons.Guild.Rooms[page.room] else ""
		roomPicture.Visible = page.room ~= nil
		scale.Scale = 0.97
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		page.update()
		if page.opened then
			page.opened()
		end
	end
	context = {
		view = nil :: PlayerView?,
		guild = nil :: GuildTypes.View?,
		send = function(action: string, value: any?, extra: any?)
			remote:FireServer(action, value, extra)
		end,
		now = VipSeason.now,
		live = GuildMenu.live,
		me = function(): GuildTypes.MemberView?
			local guild = context.guild
			for _, one in if guild then guild.members else {} do
				if one.userId == player.UserId then
					return one
				end
			end
			return nil
		end,
		toast = toast,
		go = function(page: PageName, tab: number?)
			if page == "Found" then
				founding.reset()
			end
			local pick = pages[page].tab
			if tab and pick then
				pick(tab)
			end
			show(page)
		end,
		ask = function(new: GuildKit.Question)
			question.titleLabel.Text = new.title
			questionText.Text = new.text
			yes.setText(new.yes)
			yes.setPalette(MoreKit.PALETTES[if new.danger then "Red" else "Green"])
			onYes = new.onYes
			question.show()
		end,
		inspect = function(id: string)
			inspect(id)
		end,
		manage = function(userId: number)
			member.open(userId)
		end,
		showRequests = function()
			people.requests.show()
		end,
		showInvites = function()
			people.setNearby({})
			people.invites.show()
			remote:FireServer("Nearby")
		end,
		showLog = function()
			people.log.show()
		end,
		showSettings = function()
			people.settings.show()
		end,
		showLadder = function()
			ladder.show()
		end,
		showBoss = function()
			bossInfo.show()
		end,
		showValor = function()
			valorInfo.show()
		end,
		showElite = function()
			eliteInfo.show()
		end,
		showTickets = function()
			tickets.show()
		end,
		showBag = function(bagId: string)
			bags.show(bagId)
		end,
		restricted = callbacks.restricted,
		changeBanner = function()
			local guild = context.guild
			if guild then
				founding.edit(guild.card.banner)
				show("Found")
			end
		end,
		fight = function()
			battleRequest:FireServer("StartGuildBoss")
		end,
		buyElite = function()
			shopRemote:FireServer("BuyElite")
		end,
		buyTickets = function(packId: string)
			shopRemote:FireServer("BuyBossTickets", packId)
		end,
		buyVip = callbacks.onVip,
		leavePass = function()
			if fromShop then
				callbacks.onShop()
			else
				show("Headquarters")
			end
		end,
		scale = scale,
	}
	local skyline = Skyline.create(pagesFrame, menuLayer, context)
	founding = Founding.create(pagesFrame, context)
	pages = {
		Skyline = skyline.page,
		Found = founding.page,
		Headquarters = Headquarters.create(pagesFrame, context),
		War = WarRoom.create(pagesFrame, context),
		Missions = MissionsRoom.create(pagesFrame, context),
		Level = LevelPage.create(pagesFrame, context),
		Lab = LabRoom.create(pagesFrame, context),
		Vault = VaultRoom.create(pagesFrame, context),
		Trophy = TrophyRoom.create(pagesFrame, context),
		Hall = HallRoom.create(pagesFrame, context),
	}
	local inspectWindow, inspected
	inspectWindow, inspect, inspected = InspectWindow.create(menuLayer, context)
	people = MemberWindows.create(menuLayer, context)
	member = MemberCard.create(menuLayer, context)
	local showLadder
	ladder, showLadder = LadderWindow.create(menuLayer, context)
	bossInfo = BossWindow.create(menuLayer, context)
	valorInfo = ValorWindow.create(menuLayer, context)
	eliteInfo = EliteWindow.create(menuLayer, context)
	tickets = TicketsWindow.create(menuLayer, context)
	bags = BagWindow.create(menuLayer, context)
	local windows = { question, gift, inspectWindow, ladder, bossInfo, valorInfo, eliteInfo, tickets, bags.window }
	for _, window in people.all do
		table.insert(windows, window)
	end

	local function refresh()
		local page = if current then pages[current] else nil
		if page then
			page.update()
		end
		for _, window in windows do
			if window.update and window.isOpen() then
				window.update()
			end
		end
		member.update()
	end
	local function hide()
		root.Visible = false
		member.close()
		for _, window in windows do
			window.hide()
		end
	end
	-- Where the player belongs: their guild's tower, or the skyline.
	local function home()
		local view = context.view
		if context.guild then
			show("Headquarters")
		elseif view and view.guild.id == "" then
			show("Skyline")
		else
			current = nil
			for _, page in pages do
				page.frame.Visible = false
			end
			roomPicture.Visible = false
			loading.Visible = true
		end
	end
	-- Done with a fight: back in the war room once the world is back behind it.
	local backToWar = false
	local result = ResultWindow.create(menuLayer, function()
		backToWar = true
		battleRequest:FireServer("LeaveStage")
	end, context.fight, context.showTickets)
	-- The boss fights the player has: the day's and their tickets.
	local function fightsLeft(): number
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return 0
		end
		return (GuildClaims.fights(view.guild, guild.perks, GuildRules.clock(VipSeason.now()).day)) + view.guild.tickets
	end

	local function open()
		fromShop = false
		root.Visible = true
		SoundPlayer.play("ui_modal_open")
		home()
		context.send("Open")
	end
	exit.root.Activated:Connect(function()
		hide()
		SoundPlayer.play("ui_modal_close")
		callbacks.onClose()
	end)

	local connection = remote.OnClientEvent:Connect(function(kind: string, value: any, extra: any, valor: number?)
		if kind == "Guild" then
			local before = context.guild
			context.guild = value
			latestGuild = value
			if value then
				GuildTheme.setAccent(value.card.banner.cloth)
			end
			if not root.Visible then
				return
			elseif (before == nil) ~= (value == nil) or current == nil then
				-- In or out of a guild: the other half of this menu.
				inspectWindow.hide()
				if value then
					show(if fromShop then "Trophy" else "Headquarters")
				else
					hide()
					root.Visible = true
					show("Skyline")
					context.send("Browse")
				end
			else
				refresh()
			end
		elseif kind == "Skyline" then
			skyline.show(value, extra == true)
		elseif kind == "Inspect" then
			inspected(value)
		elseif kind == "Ladder" then
			showLadder(value, extra)
		elseif kind == "Nearby" then
			people.setNearby(value)
		elseif kind == "Notice" then
			SoundPlayer.play(if extra then "ui_toggle_on" else "ui_error")
			toast(value, extra == true)
		elseif kind == "Prize" then
			gift.titleLabel.Text = value
			if giftStrip then
				giftStrip:Destroy()
			end
			local bonus = if valor and context.view then GuildClaims.bonus(context.view.guild, valor) else 0
			local parts = GuildKit.prizeParts(extra, valor, bonus)
			giftStrip = GuildKit.prizeStrip(gift.content, parts, at(0.07, 0.18), at(0.86, 0.36), 9, true)
			local packed = extra.bags ~= nil
			unpack.root.Visible = packed
			take.setText(if packed then "LATER" else "NICE!")
			take.setPalette(MoreKit.PALETTES[if packed then "Blue" else "Green"])
			take.root.Position = at(if packed then 0.07 else 0.28, 0.68)
			take.root.Size = at(if packed then 0.42 else 0.44, 0.26)
			giftXp.Text = if extra.heroXp then `EACH HERO GOT {SuperheroTheme.withCommas(extra.heroXp)} XP` else ""
			gift.show()
			SoundPlayer.play("prog_gems_clink")
		elseif kind == "BagOpened" then
			bags.opened(value)
		elseif kind == "BagRefused" then
			bags.refused(value)
		elseif kind == "RaceOver" then
			SoundPlayer.play("prog_gems_clink")
			toast(`{GuildText.raceOver(value)} YOUR PRIZE WAITS IN THE WAR ROOM`, true)
		elseif kind == "Founded" then
			SoundPlayer.play("battle_level_up")
			toast("YOUR GUILD STANDS!", true)
		elseif kind == "Joined" then
			SoundPlayer.play("battle_level_up")
			toast(`WELCOME TO {value}!`, true)
		elseif kind == "Lost" then
			toast(`YOU'RE NOT IN {value} ANYMORE`, false)
		elseif kind == "Invited" then
			SoundPlayer.play("prog_gems_clink")
			toast(`{extra} INVITES YOU TO {value}! SEE MORE > GUILD`, true)
			if root.Visible and context.guild == nil then
				context.send("Browse")
			end
		end
	end)
	-- ELITE or boss tickets bought, or why the shop didn't sell them.
	local shopConnection = shopRemote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "EliteGot" then
			SoundPlayer.play("battle_drop_special")
			-- What's on its row already, up to their tier.
			local waits = if context.view then (GuildClaims.tier(context.view.guild.valor)) else 0
			toast(
				if typeof(value) == "number" and value > 0
					then `+{SuperheroTheme.withCommas(value)} INFINITY GEMS`
					elseif waits > 0 then `ELITE IS YOURS! CLAIM {waits} REWARD{if waits == 1 then "" else "S"}`
					else "ELITE IS YOURS!",
				true
			)
		elseif kind == "BossTicketsGot" then
			SoundPlayer.play("prog_gems_clink")
			SoundPlayer.play("battle_drop_special")
			tickets.hide()
			toast(`+{tostring(value)} BOSS TICKETS!`, true)
		elseif kind == "Refused" and (root.Visible or tickets.isOpen()) and typeof(value) == "string" then
			SoundPlayer.play("ui_error")
			toast(value, false)
		end
	end)
	task.spawn(function()
		local wasLive = context.live()
		while root.Parent do
			if root.Visible then
				if context.live() ~= wasLive then
					-- The season began or ended with this menu open.
					wasLive = not wasLive
					refresh()
				end
				clocks()
			end
			task.wait(0.5)
		end
	end)
	local posedAt = 0
	local poses = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if not root.Visible or now - posedAt < POSE_TIME then
			return
		end
		posedAt = now
		local page = if current then pages[current] else nil
		if page and page.animate then
			page.animate(now)
		end
	end)
	menuLayer.Destroying:Connect(function()
		connection:Disconnect()
		shopConnection:Disconnect()
		member.stop()
		poses:Disconnect()
	end)

	menu = {
		open = open,
		close = function()
			if root.Visible then
				hide()
			end
		end,
		setData = function(view: PlayerView)
			context.view = view
			if not root.Visible and bags.window.isOpen() and bags.window.update then
				bags.window.update()
			end
			-- After a fight, with this menu closed.
			if result.isOpen() then
				result.setLeft(fightsLeft())
			end
			if not root.Visible and tickets.isOpen() and tickets.update then
				tickets.update()
			end
			if root.Visible then
				if current == nil and view.guild.id == "" then
					home()
				else
					refresh()
				end
			end
		end,
		loaded = function(guildFight: boolean)
			result.hide()
			if guildFight then
				hide()
				callbacks.onStart()
			elseif backToWar then
				open()
				if context.guild then
					show("War")
				end
			end
			backToWar = false
		end,
		result = function(new: ResultWindow.Result)
			local view = context.view
			result.show(new, fightsLeft(), if view then GuildClaims.bonus(view.guild, new.valor) else 0)
		end,
		refused = function(reason: string)
			SoundPlayer.play("ui_error")
			toast(reason, false)
		end,
		openBag = function(bagId: string)
			bags.show(bagId)
		end,
		openWar = function()
			open()
			if context.guild then
				show("War")
			end
		end,
		openPass = function()
			open()
			fromShop = true
			-- With a guild that isn't here yet the doors open first ("Guild" above).
			if context.guild or (context.view and context.view.guild.id == "") then
				show("Trophy")
			end
		end,
	}
end

return GuildMenu
