--!strict
-- MORE > LEADERBOARD (docs/LEADERBOARD.md): the six boards every server shares. The boards are a
-- column of buttons on the left. On the right the top 3 stand on a podium and places 4 to 100 follow
-- in the same scrolling list, 20 at a time as it scrolls. Your own row stays at the bottom. Tapping a
-- player opens their card (PlayerCard) as it was when they were last here, or their hero on the HERO
-- board.
--
-- It talks to the server on the "Leaderboard" remote (Server/Leaderboard/LeaderboardService).
-- LeaderboardList decides what to ask for and puts the answers together; this file only shows it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local LeaderboardConfig = require(ReplicatedStorage.Features.Leaderboard.LeaderboardConfig)
local LeaderboardList = require(ReplicatedStorage.Features.Leaderboard.LeaderboardList)
local LeaderboardRules = require(ReplicatedStorage.Features.Leaderboard.LeaderboardRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.MoreKit)
local PlayerCard = require(script.Parent.Parent.Players.PlayerCard)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type List = LeaderboardList.List

local COLORS = SuperheroTheme.COLORS

-- Seconds before an answer that hasn't come counts as failed, and before rows still without a name are
-- asked for again (at most NAME_TRIES times each time a board is opened).
local ANSWER_WAIT = 20
local NAME_WAIT = 10
local NAME_TRIES = 3
-- How long a message stands in the line over the list.
local MESSAGE_TIME = 2.6

-- Each board's button and the line over its list.
local LOOKS: { [string]: { tab: string, icon: string, note: string } } = {
	Power = { tab = "POWER", icon = UiIcons.Power, note = "TEAM POWER WITH GEAR, EMBLEMS, BOND AND PET" },
	Level = { tab = "LEVEL", icon = UiIcons.Boards.Level, note = "MORE XP WINS A TIE" },
	Wave = { tab = "WAVE", icon = UiIcons.Boards.Wave, note = "BEST INFINITE WAVE. FIRST TO GET THERE WINS A TIE" },
	Hero = { tab = "HERO", icon = UiIcons.Heroes, note = "EVERY PLAYER'S STRONGEST HERO" },
	Summons = { tab = "SUMMONS", icon = UiIcons.Summon, note = "HEROES SUMMONED ON EVERY BANNER" },
	Playtime = { tab = "PLAYTIME", icon = UiIcons.Boards.Playtime, note = "TIME SPENT IN THE GAME" },
}

-- The first three ranks: their frame, and their color for the frame and the number.
local METALS: { { slice: string, tint: Color3, light: Color3, deep: Color3 } } = {
	{
		slice = UiIcons.Slices.Raid.Gold,
		tint = COLORS.White,
		light = COLORS.Gold,
		deep = Color3.fromRGB(104, 62, 12),
	},
	{
		slice = UiIcons.Slices.Raid.Silver,
		tint = Color3.fromRGB(222, 234, 252),
		light = Color3.fromRGB(206, 222, 246),
		deep = Color3.fromRGB(62, 76, 108),
	},
	{
		slice = UiIcons.Slices.Raid.Silver,
		tint = Color3.fromRGB(236, 148, 88),
		light = Color3.fromRGB(240, 156, 96),
		deep = Color3.fromRGB(96, 46, 24),
	},
}

-- The podium, left to right: the place that stands there and how tall its step is.
local STEPS = { { place = 2, height = 0.9 }, { place = 1, height = 1 }, { place = 3, height = 0.82 } }

-- What a row or a podium step shows.
type Face = {
	rank: number?,
	name: string,
	-- A second, smaller line under the name.
	sub: string?,
	value: string,
	look: PlayerDataTypes.CardLook?,
	hero: LeaderboardRules.RowHero?,
	mine: boolean,
}

type Shown = {
	root: Frame,
	-- Who it shows, for a tap.
	userId: number?,
	set: (Face?) -> (),
}

export type LeaderboardPage = {
	setOpen: (open: boolean) -> (),
}

local LeaderboardPage = {}

local function text(
	name: string,
	parent: Instance,
	color: Color3,
	position: UDim2,
	size: UDim2,
	align: Enum.TextXAlignment?
): TextLabel
	return SuperheroTheme.text(name, "", color, position, size, parent, {
		align = align,
		strokeThickness = 1.6,
		zIndex = 9,
	})
end

-- The picture in a row or on a step: a player's own (PlayerPortrait), or on the HERO board their hero
-- in the frame of its rarity with its grade. `x` is where the picture is anchored, 0 to 1.
local function picture(parent: Frame, position: UDim2, size: UDim2, x: number, thickness: number): (Face?) -> ()
	local player = PlayerPortrait.create(position, size, parent, thickness)
	player.root.AnchorPoint = Vector2.new(x, 0)
	player.root.ZIndex = 8
	-- Made with the first hero: only the HERO board needs it.
	local box: Frame? = nil
	local showHero: ((LeaderboardRules.RowHero) -> ())? = nil
	local function makeHero()
		local made = MenuKit.frame("Hero", COLORS.White, position, size, parent)
		made.AnchorPoint = Vector2.new(x, 0)
		made.ZIndex = 8
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.Parent = made
		local back = SuperheroTheme.gradient(made, COLORS.SteelDeep, COLORS.Inset, 90)
		local art = MenuKit.portrait("Picture", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), made, true)
		art.ZIndex = 9
		local trim = SuperheroTheme.cardBevel(made, UiIcons.Slices.Raid.Steel, 10, thickness)
		local setGrade = SuperheroTheme.heroGradeBadge(made, UDim2.fromScale(0.5, 0.66), UDim2.fromScale(0.5, 0.34), 12)
		box = made
		showHero = function(hero: LeaderboardRules.RowHero)
			local rarity = HeroDefinitions[hero.heroId].rarity
			PlayerPortrait.showHero(art, hero)
			SuperheroTheme.styleRarityPlate(back, rarity)
			SuperheroTheme.rarityTrim(trim, rarity)
			setGrade(hero.grade)
		end
	end
	return function(face: Face?)
		local hero = if face then face.hero else nil
		if hero and showHero == nil then
			makeHero()
		end
		if box then
			box.Visible = hero ~= nil
		end
		if hero and showHero then
			showHero(hero)
		end
		player.root.Visible = face ~= nil and hero == nil
		if face and hero == nil then
			local look = face.look
			player.show(
				if look then look.icon else nil,
				if look then look.vipBorder else 0,
				if look then look.vipCrown else 0
			)
		end
	end
end

-- A see-through button over all of `parent`.
local function tap(parent: Frame, zIndex: number, callback: () -> ()): TextButton
	local button = MenuKit.blankButton("Tap", COLORS.White, UDim2.new(), UDim2.fromScale(1, 1), parent)
	button.BackgroundTransparency = 1
	button.ZIndex = zIndex
	button.MouseEnter:Connect(function()
		button.BackgroundTransparency = 0.92
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundTransparency = 1
	end)
	button.Activated:Connect(callback)
	return button
end

-- A row: rank, picture, name (and a line under it) and number. Your own has a gold trim.
local function makeRow(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	onTap: (userId: number) -> ()
): Shown
	local root = MoreKit.card(name, position, size, parent, 6)
	local rank = text("Rank", root, COLORS.OffWhite, UDim2.fromScale(0.014, 0.24), UDim2.fromScale(0.066, 0.5))
	local showPicture = picture(root, UDim2.fromScale(0.096, 0.1), UDim2.fromScale(0.2, 0.8), 0, 0.24)
	local label =
		text("Name", root, COLORS.White, UDim2.fromScale(0.18, 0), UDim2.fromScale(0.505, 0), Enum.TextXAlignment.Left)
	local sub = text(
		"Sub",
		root,
		COLORS.SteelLight,
		UDim2.fromScale(0.18, 0.53),
		UDim2.fromScale(0.505, 0.36),
		Enum.TextXAlignment.Left
	)
	local value = text(
		"Value",
		root,
		COLORS.GoldLight,
		UDim2.fromScale(0.7, 0.24),
		UDim2.fromScale(0.284, 0.5),
		Enum.TextXAlignment.Right
	)
	local shown: Shown
	shown = {
		root = root,
		userId = nil,
		set = function(face: Face?)
			root.Visible = face ~= nil
			if face == nil then
				return
			end
			rank.Text = if face.rank then tostring(face.rank) else "-"
			local metal = if face.rank then METALS[face.rank] else nil
			rank.TextColor3 = if metal then metal.light else COLORS.OffWhite
			label.Text = face.name
			-- Two lines share the row; one alone stands in its middle.
			label.Position = UDim2.fromScale(0.18, if face.sub then 0.1 else 0.26)
			label.Size = UDim2.fromScale(0.505, if face.sub then 0.4 else 0.46)
			sub.Text = face.sub or ""
			value.Text = face.value
			showPicture(face)
			MoreKit.trim(root, face.mine)
		end,
	}
	tap(root, 14, function()
		if shown.userId then
			onTap(shown.userId)
		end
	end)
	return shown
end

-- One step of the podium, for the player in place `place`: framed in the metal of their rank, so two
-- players who share first both stand in gold.
local function makeStep(parent: Frame, index: number, onTap: (userId: number) -> ()): Shown
	local step = STEPS[index]
	local width, gap = 0.322, 0.017
	local root = MenuKit.frame(
		`Place{step.place}`,
		COLORS.White,
		UDim2.fromScale((index - 1) * (width + gap), 1 - step.height),
		UDim2.fromScale(width, step.height),
		parent
	)
	root.ZIndex = 6
	local plate = SuperheroTheme.gradient(root, COLORS.PlateTop, COLORS.PlateBottom, 90)
	local glow = MenuKit.frame("Glow", COLORS.White, UDim2.new(), UDim2.fromScale(1, 1), root)
	glow.BackgroundTransparency = 1
	glow.ClipsDescendants = true
	glow.ZIndex = 6
	local rays = SuperheroTheme.icon(
		"Rays",
		UiIcons.Pets.Sunburst,
		UDim2.fromScale(0.5, 0.34),
		UDim2.fromScale(1.5, 1.5),
		glow,
		true
	)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.ImageTransparency = 0.78
	rays.ZIndex = 6
	local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, 7, 0.4)
	local showPicture = picture(root, UDim2.fromScale(0.5, 0.07), UDim2.fromScale(0.6, 0.49), 0.5, 0.36)

	local badge = MenuKit.frame("Rank", COLORS.White, UDim2.fromScale(0.045, 0.06), UDim2.fromScale(0.17, 0.2), root)
	badge.ZIndex = 9
	local badgeColor = SuperheroTheme.gradient(badge, COLORS.Slate, COLORS.SlateDeep, 90)
	SuperheroTheme.stroke(badge, COLORS.Ink, 2)
	local badgeSquare = Instance.new("UIAspectRatioConstraint")
	badgeSquare.AspectRatio = 1
	badgeSquare.Parent = badge
	local rank = text("Number", badge, COLORS.White, UDim2.fromScale(0.12, 0.1), UDim2.fromScale(0.8, 0.76))

	local label = text("Name", root, COLORS.White, UDim2.fromScale(0.05, 0.585), UDim2.fromScale(0.9, 0.13))
	local sub = text("Sub", root, COLORS.SteelLight, UDim2.fromScale(0.05, 0.715), UDim2.fromScale(0.9, 0.09))
	local value = text("Value", root, COLORS.GoldLight, UDim2.fromScale(0.05, 0.8), UDim2.fromScale(0.9, 0.14))

	local shown: Shown
	shown = {
		root = root,
		userId = nil,
		set = function(face: Face?)
			local metal = METALS[if face and face.rank then face.rank else step.place] or METALS[3]
			trim.Image = metal.slice
			trim.ImageColor3 = metal.tint
			plate.Color = ColorSequence.new(
				metal.deep:Lerp(COLORS.PlateTop, if face then 0.15 else 0.75),
				COLORS.PlateBottom:Lerp(COLORS.Ink, 0.3)
			)
			rays.ImageColor3 = metal.light
			rays.Visible = face ~= nil
			badgeColor.Color = ColorSequence.new(metal.light, metal.deep:Lerp(metal.light, 0.35))
			rank.Text = tostring(if face and face.rank then face.rank else step.place)
			showPicture(face)
			label.Text = if face then face.name else "NOBODY YET"
			label.TextColor3 = if face then COLORS.White else COLORS.Muted
			sub.Text = if face then face.sub or "" else ""
			value.Text = if face then face.value else ""
		end,
	}
	tap(root, 14, function()
		if shown.userId then
			onTap(shown.userId)
		end
	end)
	return shown
end

-- What a row shows, for the player `userId` (nil: your own row at the bottom).
local function faceOf(
	board: string,
	row: LeaderboardRules.RowView | LeaderboardRules.You,
	name: string,
	mine: boolean
): Face
	local hero = row.hero
	return {
		rank = row.rank,
		-- The HERO board is about the hero, with its owner under it.
		name = if hero then string.upper(HeroStats.displayName(hero.heroId, hero.ascended)) else name,
		sub = if hero then name else nil,
		value = LeaderboardRules.text(board, row.value),
		look = row.look,
		hero = hero,
		mine = mine,
	}
end

-- `root` is the page in the MORE window and `scale` that window's; `layer` holds the menus, for the
-- player card.
function LeaderboardPage.create(root: Frame, layer: Frame, scale: UIScale): LeaderboardPage
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Leaderboard") :: RemoteEvent
	local me = Players.LocalPlayer
	local active = false
	local current = LeaderboardConfig.BOARDS[1].id
	local lists: { [string]: List } = {}
	for _, board in LeaderboardConfig.BOARDS do
		lists[board.id] = LeaderboardList.new(board.id)
	end
	-- Counts each board's asks, so an old one's timeout does nothing, and its asks for names.
	local asks: { [string]: number } = {}
	local nameTries: { [string]: number } = {}
	local naming: { [string]: boolean } = {}
	-- Whose card was tapped, while it's on its way, and whether it's for their hero.
	local wanted: { userId: number, hero: boolean }? = nil
	-- The player card, made with the first tap.
	local card: PlayerCard.PlayerCard? = nil
	local messages = 0
	local render: () -> ()

	local buttons: { [string]: SuperheroTheme.ArcadeButton } = {}
	local column = MoreKit.frame("Boards", UDim2.fromScale(0.008, 0.004), UDim2.fromScale(0.212, 0.992), root, 7)
	local right = MoreKit.frame("Board", UDim2.fromScale(0.238, 0), UDim2.fromScale(0.758, 1), root, 7)
	local heading = text(
		"Title",
		right,
		COLORS.Gold,
		UDim2.fromScale(0.006, 0),
		UDim2.fromScale(0.36, 0.058),
		Enum.TextXAlignment.Left
	)
	local note = text(
		"Note",
		right,
		COLORS.SteelLight,
		UDim2.fromScale(0.39, 0.008),
		UDim2.fromScale(0.6, 0.042),
		Enum.TextXAlignment.Right
	)

	-- A message in the line over the list, for a moment.
	local function say(message: string)
		messages += 1
		local version = messages
		note.Text = message
		note.TextColor3 = COLORS.CrimsonLight
		SoundPlayer.play("ui_error")
		task.delay(MESSAGE_TIME, function()
			if messages == version then
				note.Text = LOOKS[current].note
				note.TextColor3 = COLORS.SteelLight
			end
		end)
	end

	local function failed(list: List)
		LeaderboardList.fail(list)
		if active and list.board == current then
			render()
			if #list.shown.rows > 0 then
				-- The old rows stay, so nothing else tells them.
				say("COULDN'T UPDATE THIS BOARD")
			end
		end
	end

	local function ask(list: List)
		local from = LeaderboardList.next(list)
		if from == nil then
			return
		end
		local serial = (asks[list.board] or 0) + 1
		asks[list.board] = serial
		remote:FireServer("Board", list.board, from)
		task.delay(ANSWER_WAIT, function()
			if asks[list.board] == serial and list.asked == from then
				failed(list)
			end
		end)
	end

	local function onTap(userId: number)
		SoundPlayer.play("ui_click")
		wanted = { userId = userId, hero = current == "Hero" }
		remote:FireServer("Card", userId)
	end

	local scroller = MoreKit.list(right, UDim2.fromScale(0, 0.066), UDim2.fromScale(1, 0.79), scale, 0.066, 34, 84)
	local podium = MoreKit.frame("Podium", UDim2.new(), UDim2.fromOffset(10, 10), scroller.frame, 6)
	podium.LayoutOrder = 0
	podium:SetAttribute("Rows", 4.3)
	local steps: { [number]: Shown } = {}
	for index, step in STEPS do
		steps[step.place] = makeStep(podium, index, onTap)
	end
	-- Rows for places 4 and on, made as they're needed and used by every board.
	local rows: { Shown } = {}
	local more = MoreKit.frame("More", UDim2.new(), UDim2.fromOffset(10, 10), scroller.frame, 6)
	more.LayoutOrder = LeaderboardConfig.SIZE + 1
	local moreText = text("Text", more, COLORS.Muted, UDim2.fromScale(0.2, 0.28), UDim2.fromScale(0.6, 0.44))
	moreText.Text = "LOADING MORE..."

	-- Over the empty list: LOADING, nobody yet, or a failure.
	local notice = MoreKit.frame("Notice", UDim2.fromScale(0.1, 0.24), UDim2.fromScale(0.8, 0.36), right, 8)
	local noticeText = text("Text", notice, COLORS.OffWhite, UDim2.fromScale(0, 0.1), UDim2.fromScale(1, 0.3))
	local noticeSub = text("Sub", notice, COLORS.Muted, UDim2.fromScale(0, 0.46), UDim2.fromScale(1, 0.15))

	local function retry()
		SoundPlayer.play("ui_click")
		LeaderboardList.retry(lists[current])
		ask(lists[current])
		render()
	end
	local again = MoreKit.button(
		"Again",
		"TRY AGAIN",
		UDim2.fromScale(0.34, 0.56),
		UDim2.fromScale(0.32, 0.3),
		notice,
		"Green",
		9
	)
	again.root.Activated:Connect(retry)
	local moreAgain =
		MoreKit.button("Again", "TRY AGAIN", UDim2.fromScale(0.36, 0.08), UDim2.fromScale(0.28, 0.84), more, "Green", 9)
	moreAgain.root.Activated:Connect(retry)

	local you = makeRow("You", right, UDim2.fromScale(0.002, 0.872), UDim2.fromScale(0.985, 0.12), onTap)
	you.userId = me.UserId

	local function renderYou(list: List)
		local own = list.you
		if own == nil then
			you.set({ name = "YOUR ROW IS LOADING...", value = "", mine = true })
			return
		end
		local face = faceOf(list.board, own, `{string.upper(me.DisplayName)}  (YOU)`, true)
		if own.rank == nil then
			local last = list.last
			face.sub = if last
				then `TOP {LeaderboardConfig.SIZE} STARTS AT {LeaderboardRules.text(list.board, last)}`
				else "NOT ON THIS BOARD YET"
		end
		you.set(face)
	end

	render = function()
		local list = lists[current]
		local shown = list.shown
		local empty = #shown.rows == 0
		notice.Visible = empty
		scroller.frame.Visible = not empty
		if empty then
			noticeText.Text = if list.failed
				then "COULDN'T LOAD"
				elseif list.loaded then "BE THE FIRST!"
				else "LOADING..."
			noticeSub.Text = if list.loaded and not list.failed then "NOBODY IS ON THIS BOARD YET" else ""
			again.root.Visible = list.failed
		end
		local waiting = (nameTries[current] or 0) < NAME_TRIES
		for place = 1, math.max(#shown.rows, #rows + 3) do
			local row = shown.rows[place]
			local view = if place <= 3 then steps[place] else rows[place - 3]
			if view == nil then
				view = makeRow(`Row{place}`, scroller.frame, UDim2.new(), UDim2.fromOffset(10, 10), onTap)
				view.root.LayoutOrder = place
				rows[place - 3] = view
			end
			if row then
				local mine = row.userId == me.UserId
				local name = if row.name then string.upper(row.name) elseif waiting then "LOADING..." else "PLAYER"
				view.userId = row.userId
				view.set(faceOf(current, row, name .. (if mine then "  (YOU)" else ""), mine))
			else
				view.userId = nil
				view.set(nil)
			end
		end
		more.Visible = shown.reached < shown.total
		moreText.Visible = not list.failed
		moreAgain.root.Visible = list.failed
		renderYou(list)
		scroller.layout()
	end

	-- Asks for more rows once the end of the list is near.
	local function reach()
		local frame = scroller.frame
		local list = lists[current]
		local window = frame.AbsoluteWindowSize.Y
		if
			active
			and list.loaded
			and window > 0
			and frame.CanvasPosition.Y + window * 1.6 >= frame.AbsoluteCanvasSize.Y
		then
			LeaderboardList.more(list)
			ask(list)
		end
	end
	scroller.frame:GetPropertyChangedSignal("CanvasPosition"):Connect(reach)

	-- Some rows can stay without a name when the server is short of reads: asks for those again.
	local function nameLater(list: List)
		local board = list.board
		if naming[board] or #LeaderboardList.nameless(list) == 0 then
			return
		end
		naming[board] = true
		task.delay(NAME_WAIT, function()
			naming[board] = false
			local places = LeaderboardList.nameless(list)
			local tries = nameTries[board] or 0
			if active and board == current and #places > 0 and tries < NAME_TRIES then
				nameTries[board] = tries + 1
				for _, from in places do
					remote:FireServer("Board", board, from)
				end
				-- The last try turns what's left from LOADING into PLAYER.
				nameLater(list)
				render()
			end
		end)
	end

	local function choose(board: string)
		current = board
		messages += 1
		heading.Text = (LeaderboardRules.board(board) :: LeaderboardConfig.Board).title
		note.Text = LOOKS[board].note
		note.TextColor3 = COLORS.SteelLight
		for id, button in buttons do
			button.setPalette(MoreKit.PALETTES[if id == board then "Gold" else "Slate"])
		end
		wanted = nil
		nameTries[board] = 0
		scroller.frame.CanvasPosition = Vector2.zero
		-- What came last time shows while the board is read again.
		LeaderboardList.refresh(lists[board])
		ask(lists[board])
		render()
	end

	local count = #LeaderboardConfig.BOARDS
	local gap = 0.014
	local height = (1 - gap * (count - 1)) / count
	for index, board in LeaderboardConfig.BOARDS do
		local look = LOOKS[board.id]
		local button = SuperheroTheme.arcadeButton({
			name = board.id,
			text = look.tab,
			position = UDim2.fromScale(0, (index - 1) * (height + gap)),
			size = UDim2.fromScale(1, height),
			parent = column,
			palette = MoreKit.PALETTES.Slate,
			icon = look.icon,
			zIndex = 8,
		})
		if button.icon then
			button.icon.Position = UDim2.fromScale(0.08, 0.45)
			button.icon.Size = UDim2.fromScale(0.26, 0.62)
		end
		button.label.Position = UDim2.fromScale(0.37, 0.24)
		button.label.Size = UDim2.fromScale(0.56, 0.4)
		button.label.TextXAlignment = Enum.TextXAlignment.Left
		button.root.Activated:Connect(function()
			if current ~= board.id then
				SoundPlayer.play("ui_tab")
				choose(board.id)
			end
		end)
		buttons[board.id] = button
	end

	local function openCard(found: LeaderboardRules.Card, hero: boolean)
		local made = card
		if made == nil then
			-- It never shows the icon picker: a card from a board is only a picture of the last visit.
			made = PlayerCard.create(layer, function() end)
			card = made
		end
		local player = found.player
		local strongest = found.hero
		if hero and strongest then
			-- The hero may not be on their team, which is all the inspector looks through.
			local alone = table.clone(player)
			alone.team = { strongest }
			made.inspect.update(alone)
			made.inspect.open({ heroId = strongest.heroId })
			return
		end
		local here = Players:GetPlayerByUserId(player.userId) ~= nil
		local ago = LeaderboardRules.ago(Workspace:GetServerTimeNow() - found.seen)
		PlayerCard.open(
			made,
			player,
			player.userId == me.UserId,
			nil,
			if here then "IN THIS SERVER NOW" else `LAST HERE {ago}`
		)
	end

	remote.OnClientEvent:Connect(function(kind: string, value: any, extra: any)
		if kind == "Board" then
			local view = value :: LeaderboardRules.BoardView
			local list = lists[view.board]
			local changed = LeaderboardList.answer(list, view)
			if not active or view.board ~= current then
				return
			end
			ask(list)
			nameLater(list)
			if changed then
				render()
				-- The new rows may not fill the list yet.
				task.defer(reach)
			end
		elseif kind == "Card" then
			local found = value :: LeaderboardRules.Card
			local want = wanted
			if active and want and found.player.userId == want.userId then
				wanted = nil
				openCard(found, want.hero)
			end
		elseif kind == "Failed" and value == "Board" then
			local list = lists[extra]
			if list and list.asked then
				failed(list)
			end
		elseif kind == "Failed" and value == "Card" and active and wanted and wanted.userId == extra then
			wanted = nil
			say("COULDN'T OPEN THAT PLAYER. TRY AGAIN")
		end
	end)

	return {
		setOpen = function(open: boolean)
			if open == active then
				return
			end
			active = open
			if open then
				choose(current)
			else
				wanted = nil
				if card then
					card.inspect.close()
					PlayerCard.close(card)
				end
			end
		end,
	}
end

return LeaderboardPage
