--!strict
-- The PLAYERS button beside the battle (top-right, under the gems), with how many are here and the
-- friends bonus (+5% gems for every friend in the server, up to +25%, FriendBonus on the server), and
-- its drop-down: IN THIS
-- SERVER (n), a row for everyone here (you first) with their icon, name, level and team
-- power. Tapping a row opens it: INSPECT shows the player's card (PlayerCard). The TRADE button sends an invite.
-- The cards come from
-- the server (PlayersService) when the list opens, and again every few seconds while it's open.
-- INVITE FRIENDS under the rows opens Roblox's invite-friends prompt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.Parent.Battle.BattleLayout)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local DuelMenu = require(script.Parent.DuelMenu)
local TradeMenu = require(script.Parent.TradeMenu)
local PlayerCard = require(script.Parent.PlayerCard)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local VipCrown = require(script.Parent.Parent.UI.VipCrown)

type PlayerCardData = PlayerDataTypes.PlayerCard

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

-- Seconds between fresh lists while the drop-down is open.
local REFRESH_EVERY = 5
-- Where the drop-down may reach down to, as a share of the screen's height (above the hero cards).
local PANEL_BOTTOM = 0.79

-- A row's plate, top and bottom, and the open one's.
local ROW_TOP, ROW_BOTTOM = Color3.fromRGB(58, 48, 116), Color3.fromRGB(30, 25, 66)
local OPEN_TOP, OPEN_BOTTOM = Color3.fromRGB(72, 68, 152), Color3.fromRGB(36, 34, 88)
-- Pixels kept free at a row's sides.
local ROW_EDGE = 8

local INSPECT_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(94, 140, 255),
	mid = COLORS.Cobalt,
	deep = COLORS.CobaltDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Cobalt,
}
local CHALLENGE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(255, 192, 84),
	mid = COLORS.Amber,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Gold,
}
local TRADE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(98, 236, 150),
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Emerald,
}

export type PlayersList = {
	remote: RemoteEvent,
	button: SuperheroTheme.ArcadeButton,
	-- On the button: how many are here, and the friends bonus.
	countLabel: TextLabel,
	boostLabel: TextLabel,
	-- INVITE FRIENDS, at the drop-down's foot.
	inviteButton: SuperheroTheme.ArcadeButton,
	-- Holds the drop-down above the rest of the HUD.
	holder: Frame,
	panel: SuperheroTheme.Panel,
	header: TextLabel,
	hint: TextLabel,
	list: ScrollingFrame,
	card: PlayerCard.PlayerCard,
	cards: { PlayerCardData },
	-- The row that's open (its user id), or nil.
	openRow: number?,
	-- Whose card is showing (its user id): a fresh list shows their card again with it.
	inspecting: number?,
	-- Row sizes in pixels, from the screen's height.
	rowH: number,
	openExtra: number,
	-- Counts opens, so an old refresh loop stops.
	opened: number,
	onOpened: () -> (),
}

local PlayersList = {}

local function count(): number
	return #Players:GetPlayers()
end

local function showCount(list: PlayersList)
	list.countLabel.Text = tostring(count())
end

-- You first, then the strongest team first.
local function sorted(cards: { PlayerCardData }): { PlayerCardData }
	local me = Players.LocalPlayer.UserId
	local ordered = table.clone(cards)
	table.sort(ordered, function(a: PlayerCardData, b: PlayerCardData): boolean
		if (a.userId == me) ~= (b.userId == me) then
			return a.userId == me
		end
		if a.power ~= b.power then
			return a.power > b.power
		end
		return a.name < b.name
	end)
	return ordered
end

-- A small note that rises over a button and fades (COMING SOON).
local function toast(parent: GuiObject, message: string)
	local note = SuperheroTheme.text(
		"Toast",
		message,
		COLORS.GoldLight,
		UDim2.fromScale(0, -0.9),
		UDim2.fromScale(1, 0.7),
		parent,
		{ strokeThickness = 2, zIndex = 14 }
	)
	local fade = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(note, fade, { Position = UDim2.fromScale(0, -1.3), TextTransparency = 1 }):Play()
	local stroke = note:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(0.95, note.Destroy, note)
end

-- Friends here that count (FriendBonus puts the number on the Player).
local function friendsHere(): number
	local here = Players.LocalPlayer:GetAttribute("FriendsHere")
	return if typeof(here) == "number" then math.clamp(here, 0, ShopConfig.FRIEND_MAX) else 0
end

-- "+n% FRIEND BOOST" on the PLAYERS button; it pops when it rises.
local function showFriends(list: PlayersList, shown: number?): number
	local here = friendsHere()
	local percent = math.round(here * ShopConfig.FRIEND_GEMS * 100)
	list.boostLabel.Text = `+{percent}% FRIEND BOOST`
	if shown and here > shown then
		SoundPlayer.play("ui_click")
		local pop = list.boostLabel:FindFirstChildOfClass("UIScale")
		if pop then
			pop.Scale = 1.25
			TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	return here
end

-- The PLAYERS button: the players icon, its name over the friends bonus, and how many are here on a
-- gold plate.
local function buildButton(hudLayer: Frame): (SuperheroTheme.ArcadeButton, TextLabel, TextLabel)
	local button = SuperheroTheme.arcadeButton({
		name = "PlayersButton",
		text = "PLAYERS",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(1, 1),
		parent = hudLayer,
		palette = PALETTES.PauseIdle,
		icon = UiIcons.Players,
		zIndex = 4,
	})
	if button.icon then
		button.icon.Position = UDim2.fromScale(0.035, 0.46)
		button.icon.Size = UDim2.fromScale(0.2, 0.72)
	end
	button.label.Position = UDim2.fromScale(0.2, 0.1)
	button.label.Size = UDim2.fromScale(0.6, 0.37)
	local boost = SuperheroTheme.text(
		"FriendBoost",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.2, 0.49),
		UDim2.fromScale(0.6, 0.33),
		button.face,
		{ strokeThickness = 1.5, zIndex = 4 }
	)
	Instance.new("UIScale").Parent = boost

	local plate =
		MenuKit.frame("Count", COLORS.White, UDim2.fromScale(0.96, 0.45), UDim2.fromScale(0.15, 0.6), button.face)
	plate.AnchorPoint = Vector2.new(1, 0.5)
	plate.ZIndex = 4
	SuperheroTheme.gradient(plate, COLORS.Gold, COLORS.GoldDeep, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 2)
	local number = SuperheroTheme.text(
		"Number",
		"",
		COLORS.White,
		UDim2.fromScale(0.08, 0.14),
		UDim2.fromScale(0.86, 0.72),
		plate,
		{ strokeThickness = 2, zIndex = 5 }
	)
	return button, number, boost
end

-- Roblox's invite-friends prompt, or a note when it can't open (Studio, or invites are off).
local function invite(list: PlayersList)
	SoundPlayer.play("ui_click")
	local player = Players.LocalPlayer
	task.spawn(function()
		local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if ok and can then
			pcall(SocialService.PromptGameInvite, SocialService, player)
		else
			SoundPlayer.play("ui_error")
			toast(list.inviteButton.root, "INVITES AREN'T AVAILABLE")
		end
	end)
end

local function tradeLocked(list: PlayersList, data: PlayerCardData): boolean
	for _, card in list.cards do
		if card.userId == Players.LocalPlayer.UserId then
			return math.min(card.level, data.level) < TradeMenu.LEVEL
		end
	end
	return true
end

-- What a row says about its player: their picture in the border they picked, their crown and name,
-- their VIP level (VIP 15's title) and level, and their power on the right. Yours is tagged YOU.
local function fillRow(top: Frame, data: PlayerCardData, mine: boolean, rowH: number)
	local vip = VipConfig.LEVELS[data.vip]
	local picture = PlayerPortrait.create(UDim2.new(0, ROW_EDGE, 0.13, 0), UDim2.fromScale(0.5, 0.74), top, 0.24)
	-- The crown stands before the name instead, where it's large enough to see.
	picture.show(data.icon, data.vipBorder or data.vip, 0)

	local left = ROW_EDGE + math.round(rowH * 0.74) + 8
	local nameX = left
	if vip then
		local crownW = math.floor(rowH * 0.5)
		VipCrown.create(
			data.vipCrown or data.vip,
			UDim2.new(0, nameX + crownW / 2, 0.32, 0),
			UDim2.new(0, crownW, 0.42, 0),
			top,
			7
		)
		nameX += crownW + 4
	end

	local tagW = 0
	if mine then
		tagW = math.round(rowH * 0.72)
		local tag =
			MenuKit.frame("You", COLORS.White, UDim2.new(1, -ROW_EDGE, 0.16, 0), UDim2.new(0, tagW, 0.3, 0), top)
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.ZIndex = 7
		SuperheroTheme.gradient(tag, COLORS.Gold, COLORS.GoldDeep, 90)
		SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)
		SuperheroTheme.text(
			"Text",
			"YOU",
			COLORS.White,
			UDim2.fromScale(0.08, 0.12),
			UDim2.fromScale(0.86, 0.76),
			tag,
			{ strokeThickness = 1.3, zIndex = 8 }
		)
		tagW += 6
	end
	SuperheroTheme.text(
		"Name",
		string.upper(data.displayName),
		COLORS.White,
		UDim2.new(0, nameX, 0.13, 0),
		UDim2.new(1, -nameX - ROW_EDGE - tagW, 0.37, 0),
		top,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)

	local level = `<font color="#{COLORS.SteelLight:ToHex()}">LV {data.level}</font>`
	if vip then
		local called = if data.vip == #VipConfig.LEVELS then VipConfig.TITLE else `VIP {data.vip}`
		level = `<font color="#{vip.light:ToHex()}">{called}</font>   {level}`
	end
	local levels = SuperheroTheme.text(
		"Levels",
		level,
		COLORS.White,
		UDim2.new(0, left, 0.57, 0),
		UDim2.new(0.71, -left, 0.29, 0),
		top,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)
	levels.RichText = true

	-- The icon stands right before the number, however long that is.
	local power =
		MenuKit.frame("Power", COLORS.White, UDim2.new(0.73, 0, 0.55, 0), UDim2.new(0.27, -ROW_EDGE, 0.33, 0), top)
	power.BackgroundTransparency = 1
	power.ZIndex = 7
	local line = Instance.new("UIListLayout")
	line.FillDirection = Enum.FillDirection.Horizontal
	line.HorizontalAlignment = Enum.HorizontalAlignment.Right
	line.VerticalAlignment = Enum.VerticalAlignment.Center
	line.SortOrder = Enum.SortOrder.LayoutOrder
	line.Padding = UDim.new(0, 4)
	line.Parent = power
	local icon = SuperheroTheme.icon("Icon", UiIcons.Power, UDim2.new(), UDim2.fromScale(1, 1), power, true)
	icon.LayoutOrder = 1
	icon.ZIndex = 7
	local number = SuperheroTheme.text(
		"Number",
		PlayerCard.short(data.power),
		COLORS.GoldLight,
		UDim2.new(),
		UDim2.fromScale(0, 1),
		power,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 7 }
	)
	number.LayoutOrder = 2
	number.TextScaled = false
	number.TextSize = math.floor(rowH * 0.27)
	number.AutomaticSize = Enum.AutomaticSize.X
end

local function rebuild(list: PlayersList)
	for _, child in list.list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local me = Players.LocalPlayer.UserId
	local ordered = sorted(list.cards)
	list.header.Text = `IN THIS SERVER ({math.max(#ordered, count())})`
	for index, data in ordered do
		local mine = data.userId == me
		local isOpen = list.openRow == data.userId
		local height = list.rowH + (if isOpen then list.openExtra else 0)

		local row = MenuKit.blankButton(
			`Player{index}`,
			COLORS.White,
			UDim2.fromScale(0, 0),
			UDim2.new(1, -8, 0, height),
			list.list
		)
		row.LayoutOrder = index
		row.ZIndex = 4
		SuperheroTheme.gradient(
			row,
			if isOpen then OPEN_TOP else ROW_TOP,
			if isOpen then OPEN_BOTTOM else ROW_BOTTOM,
			90
		)
		-- A plain outline, no metal frame (owner, 2026-12-22). The open row's is lit.
		SuperheroTheme.stroke(row, if isOpen then COLORS.CyanLight else COLORS.Ink, 2)

		local top = Instance.new("Frame")
		top.Name = "Top"
		top.BackgroundTransparency = 1
		top.Size = UDim2.new(1, 0, 0, list.rowH)
		top.ZIndex = 6
		top.Parent = row
		fillRow(top, data, mine, list.rowH)

		if isOpen then
			local actions = MenuKit.frame(
				"Actions",
				COLORS.White,
				UDim2.new(0, ROW_EDGE, 0, list.rowH - 2),
				UDim2.new(1, -ROW_EDGE * 2, 0, list.openExtra - 6),
				row
			)
			actions.BackgroundTransparency = 1
			actions.ZIndex = 6
			local locked = tradeLocked(list, data)
			local buttons: { { text: string, palette: SuperheroTheme.ButtonPalette } } = {}
			if not mine then
				table.insert(buttons, { text = "CHALLENGE", palette = CHALLENGE_PALETTE })
				table.insert(buttons, { text = "TRADE", palette = TRADE_PALETTE })
			end
			table.insert(buttons, { text = "INSPECT", palette = INSPECT_PALETTE })
			-- Side by side across the row; your own row's one button takes all of it.
			local gap = 6
			local width = 1 / #buttons
			for slot, choice in buttons do
				local button = SuperheroTheme.arcadeButton({
					name = choice.text,
					text = if choice.text == "TRADE" and locked then TradeMenu.LOCK_TEXT else choice.text,
					position = UDim2.fromScale((slot - 1) * width, 0),
					size = UDim2.new(width, if slot < #buttons then -gap else 0, 1, 0),
					parent = actions,
					palette = if choice.text == "TRADE" and locked
						then SuperheroTheme.PALETTES.AutoOff
						else choice.palette,
					zIndex = 6,
				})
				button.root.Activated:Connect(function()
					if choice.text == "INSPECT" then
						SoundPlayer.play("ui_click")
						list.inspecting = data.userId
						PlayerCard.open(list.card, data, mine, locked)
						list.remote:FireServer("List")
					elseif choice.text == "TRADE" then
						TradeMenu.request(data.userId)
					else
						DuelMenu.request(data.userId)
					end
				end)
			end
		end

		row.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			list.openRow = if list.openRow == data.userId then nil else data.userId
			rebuild(list)
		end)
	end
end

local function place(list: PlayersList, viewW: number, viewH: number, topbarRightPx: number, topbarBottomPx: number)
	local layout = BattleLayout.adaptiveHudLayout(viewW, viewH, topbarRightPx, topbarBottomPx)
	local corner = BattleLayout.topRight(layout)
	BattleLayout.put(list.button.root, corner.players)

	local panelW = math.round(math.min(viewH * 0.62, viewW * 0.46))
	local panelTop = corner.below
	local panelH = math.max(math.round(viewH * 0.3), math.round(viewH * PANEL_BOTTOM) - panelTop)
	list.panel.root.Position = UDim2.fromOffset(layout.cornerRightX - panelW, panelTop)
	list.panel.root.Size = UDim2.fromOffset(panelW, panelH)

	list.rowH = math.max(34, math.round(viewH * 0.095))
	list.openExtra = math.max(30, math.round(viewH * 0.065))
	if list.panel.root.Visible then
		rebuild(list)
	end
end

local function close(list: PlayersList)
	if not list.panel.root.Visible then
		return
	end
	list.panel.root.Visible = false
	list.openRow = nil
	list.opened += 1
	SoundPlayer.play("ui_modal_close")
end

local function open(list: PlayersList)
	list.panel.root.Visible = true
	list.opened += 1
	SoundPlayer.play("ui_modal_open")
	list.onOpened()
	rebuild(list)
	local opened = list.opened
	task.spawn(function()
		while list.opened == opened do
			list.remote:FireServer("List")
			task.wait(REFRESH_EVERY)
		end
	end)
end

-- `onOpened` is called when the drop-down opens (the STATS drop-down closes then).
function PlayersList.create(hudLayer: Frame, menuLayer: Frame, onOpened: () -> ()): PlayersList
	TradeMenu.create(menuLayer)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Players") :: RemoteEvent

	local button, countLabel, boostLabel = buildButton(hudLayer)

	local holder = Instance.new("Frame")
	holder.Name = "PlayersDropDown"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 30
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

	local header = SuperheroTheme.text(
		"Header",
		"IN THIS SERVER",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.012),
		UDim2.fromScale(0.78, 0.055),
		panel.body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)
	local hint = SuperheroTheme.text(
		"Hint",
		"TAP A PLAYER TO INSPECT THEIR TEAM",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.04, 0.07),
		UDim2.fromScale(0.78, 0.035),
		panel.body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 5 }
	)

	local closeButton = SuperheroTheme.arcadeButton({
		name = "Close",
		text = "X",
		position = UDim2.fromScale(0.97, 0.012),
		size = UDim2.fromScale(0.11, 0.085),
		anchor = Vector2.new(1, 0),
		parent = panel.body,
		palette = {
			top = Color3.fromRGB(255, 110, 116),
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
			slice = UiIcons.Slices.Buttons.Crimson,
		},
		zIndex = 6,
	})
	local closeAspect = Instance.new("UIAspectRatioConstraint")
	closeAspect.AspectRatio = 1
	closeAspect.Parent = closeButton.root

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromScale(0.03, 0.12)
	scroll.Size = UDim2.fromScale(0.95, 0.755)
	scroll.CanvasSize = UDim2.fromScale(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = COLORS.PurpleLight
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ZIndex = 4
	scroll.Parent = panel.body
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 7)
	layout.Parent = scroll
	-- Room for the rows' outlines, which reach a little past them.
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 3)
	padding.PaddingBottom = UDim.new(0, 3)
	padding.PaddingLeft = UDim.new(0, 3)
	padding.Parent = scroll

	local inviteButton = SuperheroTheme.arcadeButton({
		name = "InviteFriends",
		text = `INVITE FRIENDS: +{math.round(ShopConfig.FRIEND_GEMS * 100)}% GEMS EACH`,
		position = UDim2.fromScale(0.03, 0.89),
		size = UDim2.fromScale(0.94, 0.09),
		parent = panel.body,
		palette = TRADE_PALETTE,
		zIndex = 6,
	})

	local list: PlayersList = {
		remote = remote,
		button = button,
		countLabel = countLabel,
		boostLabel = boostLabel,
		inviteButton = inviteButton,
		holder = holder,
		panel = panel,
		header = header,
		hint = hint,
		list = scroll,
		card = PlayerCard.create(menuLayer, function(pick, value)
			remote:FireServer(pick, value)
		end),
		cards = {},
		openRow = nil,
		inspecting = nil,
		rowH = 40,
		openExtra = 30,
		opened = 0,
		onOpened = onOpened,
	}

	DuelMenu.create(menuLayer, function()
		list.inspecting = nil
		PlayerCard.close(list.card)
		close(list)
	end)
	showCount(list)
	local shownFriends = showFriends(list)
	Players.LocalPlayer:GetAttributeChangedSignal("FriendsHere"):Connect(function()
		shownFriends = showFriends(list, shownFriends)
	end)
	list.inviteButton.root.Activated:Connect(function()
		invite(list)
	end)
	Players.PlayerAdded:Connect(function()
		showCount(list)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		if list.inspecting == player.UserId then
			PlayerCard.close(list.card)
			list.inspecting = nil
		end
		-- The count drops once they're gone.
		task.defer(showCount, list)
		for index, data in list.cards do
			if data.userId == player.UserId then
				table.remove(list.cards, index)
				break
			end
		end
		if list.panel.root.Visible then
			rebuild(list)
		end
	end)

	-- "List" brings everyone's cards, "Look" your own picture (CardLook) after you change it. Both
	-- bring what you can pick.
	remote.OnClientEvent:Connect(function(kind: string, value: any, choices: any)
		if typeof(choices) == "table" then
			list.card.picker.update(choices)
		end
		if kind == "Look" and typeof(value) == "table" then
			for _, data in list.cards do
				if data.userId == Players.LocalPlayer.UserId then
					data.icon = value.icon
					data.vipBorder = value.vipBorder
					data.vipCrown = value.vipCrown
				end
			end
		elseif kind == "List" and typeof(value) == "table" then
			list.cards = value :: { PlayerCardData }
		end
		if kind == "Look" or kind == "List" then
			if list.panel.root.Visible then
				rebuild(list)
			end
			-- The card on show gets the fresh numbers too.
			if list.inspecting and PlayerCard.isOpen(list.card) then
				for _, data in list.cards do
					if data.userId == list.inspecting then
						PlayerCard.open(
							list.card,
							data,
							data.userId == Players.LocalPlayer.UserId,
							tradeLocked(list, data)
						)
						break
					end
				end
			end
		end
	end)

	button.root.Activated:Connect(function()
		if list.panel.root.Visible then
			close(list)
		else
			open(list)
		end
	end)
	closeButton.root.Activated:Connect(function()
		close(list)
	end)

	PixelCanvas.onHudMetricsChanged(hudLayer, function(viewW: number, viewH: number, right: number, bottom: number)
		place(list, viewW, viewH, right, bottom)
	end)
	return list
end

function PlayersList.close(list: PlayersList)
	close(list)
end

function PlayersList.isOpen(list: PlayersList): boolean
	return list.panel.root.Visible
end

return PlayersList
