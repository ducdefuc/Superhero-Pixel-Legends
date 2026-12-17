--!strict
-- The PLAYERS button beside the battle (top-right, under the gems) and its drop-down: IN THIS
-- SERVER (n), a row for everyone here (you first) with their team's lead hero, name, level and team
-- power. Tapping a row opens it: INSPECT shows the player's card (PlayerCard). The TRADE button sends an invite.
-- The cards come from
-- the server (PlayersService) when the list opens, and again every few seconds while it's open.
-- Under it, the FRIENDS button: the friends bonus (+5% gems for every friend in the server, up to
-- +25%, FriendBonus on the server) with Roblox's invite-friends prompt on a tap.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.Parent.Battle.BattleLayout)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local DuelMenu = require(script.Parent.DuelMenu)
local TradeMenu = require(script.Parent.TradeMenu)
local PlayerCard = require(script.Parent.PlayerCard)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerCardData = PlayerDataTypes.PlayerCard

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

-- Seconds between fresh lists while the drop-down is open.
local REFRESH_EVERY = 5
-- Where the drop-down may reach down to, as a share of the screen's height (above the hero cards).
local PANEL_BOTTOM = 0.79

local ROW_COLOR = Color3.fromRGB(46, 34, 92)
local VIP_GOLD = "#FFD24A"
local MINE_COLOR = Color3.fromRGB(74, 50, 30)
local OPEN_COLOR = Color3.fromRGB(40, 56, 120)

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

-- The FRIENDS button's bonus: green with friends here, grey without.
local BONUS_ON = COLORS.EmeraldLight:ToHex()
local BONUS_OFF = "B4B4C8"

export type PlayersList = {
	remote: RemoteEvent,
	button: SuperheroTheme.ArcadeButton,
	friends: SuperheroTheme.ArcadeButton,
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
	list.button.setText(`PLAYERS  {count()}`)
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
		UDim2.fromScale(-0.5, -0.9),
		UDim2.fromScale(2, 0.7),
		parent,
		{ strokeThickness = 2, zIndex = 14 }
	)
	local fade = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(note, fade, { Position = UDim2.fromScale(-0.5, -1.3), TextTransparency = 1 }):Play()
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

-- "FRIENDS +n%" with the bonus green while it's on; the label pops when it rises.
local function showFriends(list: PlayersList, shown: number?): number
	local here = friendsHere()
	local percent = math.round(here * ShopConfig.FRIEND_GEMS * 100)
	local color = if here > 0 then BONUS_ON else BONUS_OFF
	list.friends.setText(`FRIENDS <font color="#{color}">+{percent}%</font>`)
	if shown and here > shown then
		SoundPlayer.play("ui_click")
		local pop = list.friends.label:FindFirstChildOfClass("UIScale")
		if pop then
			pop.Scale = 1.25
			TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	return here
end

-- The FRIENDS button: the players icon, "FRIENDS +n%" and a gem.
local function buildFriends(hudLayer: Frame): SuperheroTheme.ArcadeButton
	local button = SuperheroTheme.arcadeButton({
		name = "FriendsButton",
		text = "FRIENDS",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(1, 1),
		parent = hudLayer,
		palette = PALETTES.PauseIdle,
		icon = UiIcons.Players,
		zIndex = 4,
	})
	-- Sized like the PLAYERS button's icon, with room on the right for the gem.
	if button.icon then
		button.icon.Size = UDim2.fromScale(0.24, 0.72)
	end
	button.label.RichText = true
	button.label.Position = UDim2.fromScale(0.3, 0.12)
	button.label.Size = UDim2.fromScale(0.55, 0.64)
	Instance.new("UIScale").Parent = button.label
	local gem = SuperheroTheme.icon(
		"Gem",
		UiIcons.Gem,
		UDim2.fromScale(0.86, 0.44),
		UDim2.fromScale(0.1, 0.62),
		button.face,
		true
	)
	gem.AnchorPoint = Vector2.new(0, 0.5)
	gem.ZIndex = 4
	return button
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
			toast(list.friends.root, "INVITES AREN'T AVAILABLE")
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
			if mine then MINE_COLOR elseif isOpen then OPEN_COLOR else ROW_COLOR,
			UDim2.fromScale(0, 0),
			UDim2.new(1, -8, 0, height),
			list.list
		)
		row.LayoutOrder = index
		row.ZIndex = 4
		SuperheroTheme.stroke(row, if isOpen then COLORS.CyanLight else COLORS.Ink, 2)

		local top = Instance.new("Frame")
		top.Name = "Top"
		top.BackgroundTransparency = 1
		top.Size = UDim2.new(1, 0, 0, list.rowH)
		top.ZIndex = 4
		top.Parent = row

		local lead = data.team[1]
		local picture = MenuKit.portrait("Picture", UDim2.new(0, 4, 0.1, 0), UDim2.fromScale(0.8, 0.8), top, true)
		picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
		picture.ZIndex = 5
		PlayerCard.showPortrait(picture, lead)

		local name = string.upper(data.displayName) .. (if mine then "  (YOU)" else "")
		-- VIP's gold tag in front of the name.
		local vip = if data.vip then `<font color="{VIP_GOLD}">[VIP]</font> ` else ""
		local nameLabel = SuperheroTheme.text(
			"Name",
			vip .. name,
			COLORS.White,
			UDim2.new(0, list.rowH + 6, 0.1, 0),
			UDim2.new(1, -list.rowH - 14, 0.42, 0),
			top,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
		)
		nameLabel.TextScaled = true
		nameLabel.RichText = true
		SuperheroTheme.text(
			"Numbers",
			`LV {data.level}     POWER {PlayerCard.short(data.power)}`,
			COLORS.GoldLight,
			UDim2.new(0, list.rowH + 6, 0.56, 0),
			UDim2.new(1, -list.rowH - 14, 0.32, 0),
			top,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
		)

		if isOpen then
			local locked = tradeLocked(list, data)
			local buttons: { { text: string, palette: SuperheroTheme.ButtonPalette } } = {}
			if not mine then
				table.insert(buttons, { text = "CHALLENGE", palette = CHALLENGE_PALETTE })
				table.insert(buttons, { text = "TRADE", palette = TRADE_PALETTE })
			end
			table.insert(buttons, { text = "INSPECT", palette = INSPECT_PALETTE })
			local slots = 3
			local width = 1 / slots
			for slot, choice in buttons do
				local column = if #buttons == 1 then slots else slot
				local button = SuperheroTheme.arcadeButton({
					name = choice.text,
					text = if choice.text == "TRADE" and locked then TradeMenu.LOCK_TEXT else choice.text,
					position = UDim2.new((column - 1) * width + 0.015, 0, 0, list.rowH),
					size = UDim2.new(width - 0.03, 0, 0, list.openExtra - 6),
					parent = row,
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
	local x, y, width, height = BattleLayout.rightColumnRow(layout, 1)
	list.button.root.Position = UDim2.fromOffset(x, y)
	list.button.root.Size = UDim2.fromOffset(width, height)
	local fx, fy, fw, fh = BattleLayout.rightColumnRow(layout, 2)
	list.friends.root.Position = UDim2.fromOffset(fx, fy)
	list.friends.root.Size = UDim2.fromOffset(fw, fh)

	local panelW = math.round(math.min(viewH * 0.62, viewW * 0.46))
	local panelTop = y + height + math.max(4, math.round(viewH * 0.009))
	local panelH = math.max(math.round(viewH * 0.3), math.round(viewH * PANEL_BOTTOM) - panelTop)
	list.panel.root.Position = UDim2.fromOffset(layout.gemsRightX - panelW, panelTop)
	list.panel.root.Size = UDim2.fromOffset(panelW, panelH)

	list.rowH = math.max(30, math.round(viewH * 0.085))
	list.openExtra = math.max(24, math.round(viewH * 0.065))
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
	-- As tall as the label (arcadeButton's default is 0.58): the HUD button is short, and smaller
	-- than its 20 px grid the icon drops pixel rows.
	if button.icon then
		button.icon.Size = UDim2.fromScale(0.24, 0.72)
	end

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
	scroll.Size = UDim2.fromScale(0.95, 0.86)
	scroll.CanvasSize = UDim2.fromScale(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = COLORS.PurpleLight
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ZIndex = 4
	scroll.Parent = panel.body
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 5)
	layout.Parent = scroll

	local list: PlayersList = {
		remote = remote,
		button = button,
		friends = buildFriends(hudLayer),
		holder = holder,
		panel = panel,
		header = header,
		hint = hint,
		list = scroll,
		card = PlayerCard.create(menuLayer),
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
	list.friends.root.Activated:Connect(function()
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

	remote.OnClientEvent:Connect(function(kind: string, cards: any)
		if kind == "List" and typeof(cards) == "table" then
			list.cards = cards :: { PlayerCardData }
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
