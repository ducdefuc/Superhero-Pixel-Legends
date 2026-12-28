--!strict
-- The MORE menu, opened from the left rail's MORE tile. It opens on a grid of five tiles: REWARDS
-- (RewardsPage: the login calendar, daily quests and achievements), CODES, LEADERBOARD
-- (LeaderboardPage), AUCTION HOUSE, and GUILD, which shows a coming-soon panel. Each tile opens its
-- page in the same window, with "<" back to the grid. SETTINGS (SettingsPage) opens in this window
-- too, but only from the HUD's gear (owner, 2026-12-23), so it has no "<".
-- Built on SuperheroTheme's Comic-Tech Arcade modal.
--
-- It talks to the server itself, on the "Rewards" remote (Server/Rewards/RewardsService): claims and
-- codes go up, and "Claimed" or "Refused" come back. The numbers come with the player's data
-- (setData), and so do the working codes, shown as buttons under REDEEM that fill in the box
-- (owner, 2026-12-18).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local ClientSettings = require(script.Parent.ClientSettings)
local AuctionPage = require(script.Parent.AuctionPage)
local AuctionConfig = require(ReplicatedStorage.Features.Auction.AuctionConfig)
local AuctionKit = require(script.Parent.AuctionKit)
local player = game:GetService("Players").LocalPlayer
local LeaderboardPage = require(script.Parent.LeaderboardPage)
local MoreKit = require(script.Parent.MoreKit)
local RewardsPage = require(script.Parent.RewardsPage)
local SettingsPage = require(script.Parent.SettingsPage)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

export type Callbacks = {
	onClose: () -> (),
}

export type Page = "Hub" | "Rewards" | "Codes" | "Settings" | "Leaderboard" | "Auction" | "Guild"

type TileSpec = {
	page: Page,
	title: string,
	subtitle: string,
	icon: string,
	top: Color3,
	deep: Color3,
	live: boolean,
}

-- The grid's tiles, left to right, top to bottom.
local TILES: { TileSpec } = {
	{
		page = "Rewards",
		title = "REWARDS",
		subtitle = "LOGIN CALENDAR, QUESTS, ACHIEVEMENTS",
		icon = UiIcons.MoreMenu.Rewards,
		top = Color3.fromRGB(150, 44, 64),
		deep = Color3.fromRGB(70, 16, 34),
		live = true,
	},
	{
		page = "Codes",
		title = "CODES",
		subtitle = "REDEEM A CODE FOR FREE REWARDS",
		icon = UiIcons.MoreMenu.Codes,
		top = Color3.fromRGB(132, 52, 160),
		deep = Color3.fromRGB(58, 20, 82),
		live = true,
	},
	{
		page = "Leaderboard",
		title = "LEADERBOARD",
		subtitle = "THE TOP PLAYERS OF EVERY SERVER",
		icon = UiIcons.MoreMenu.Leaderboard,
		top = Color3.fromRGB(26, 122, 112),
		deep = Color3.fromRGB(10, 50, 58),
		live = true,
	},
	{
		page = "Auction",
		title = "AUCTION HOUSE",
		subtitle = "LIST ITEMS AND BID WITH GEMS",
		icon = UiIcons.MoreMenu.Auction,
		top = Color3.fromRGB(142, 80, 22),
		deep = Color3.fromRGB(73, 32, 14),
		live = true,
	},
	{
		page = "Guild",
		title = "GUILD",
		subtitle = "COMING SOON",
		icon = UiIcons.MoreMenu.Guild,
		top = COLORS.Slate,
		deep = COLORS.SlateDeep,
		live = false,
	},
}

-- The coming-soon pages: their title and what they'll be (Claude's proposal for the blurbs).
local SOON: { [string]: { title: string, text: string } } = {
	Guild = {
		title = "GUILD",
		text = "TEAM UP WITH OTHER HEROES, FIGHT GUILD BOSSES AND EARN GUILD REWARDS.",
	},
}

local TITLES: { [string]: string } = {
	Hub = "MORE",
	Rewards = "REWARDS",
	Codes = "CODES",
	Settings = "SETTINGS",
	Leaderboard = "LEADERBOARD",
	Auction = "AUCTION HOUSE",
	Guild = "GUILD",
}

export type MoreMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	remote: RemoteEvent?,
	page: Page,
	pages: { [string]: Frame },
	auction: any,
	updateAuction: () -> (),
	leaderboard: LeaderboardPage.LeaderboardPage,
	rewards: RewardsPage.RewardsPage,
	settings: SettingsPage.SettingsPage,
	rewardsBadge: Frame,
	rewardsBadgeLabel: TextLabel,
	soonTitle: TextLabel,
	soonText: TextLabel,
	soonIcon: ImageLabel,
	codeBox: TextBox,
	codeStatus: TextLabel,
	-- The working codes' buttons under REDEEM (a tap fills the box), and the list they were made for.
	codeRow: Frame,
	codeButtons: { SuperheroTheme.ArcadeButton },
	codeKey: string,
	toast: TextLabel,
	toastVersion: number,
	view: PlayerView?,
	-- The day a Refresh was last asked for, so it's asked once when the day turns.
	refreshedDay: number,
}

local MoreMenu = {}

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function showToast(menu: MoreMenu, text: string, good: boolean)
	menu.toastVersion += 1
	local version = menu.toastVersion
	menu.toast.Text = text
	menu.toast.TextColor3 = if good then COLORS.EmeraldLight else COLORS.CrimsonLight
	menu.toast.Visible = true
	task.delay(2.6, function()
		if menu.toastVersion == version then
			menu.toast.Visible = false
		end
	end)
end

local function showPage(menu: MoreMenu, page: Page)
	menu.page = page
	menu.auction.setOpen(page == "Auction")
	menu.leaderboard.setOpen(page == "Leaderboard")
	for name, frame in menu.pages do
		frame.Visible = name == page or (SOON[page] ~= nil and name == "Soon")
	end
	menu.modal.titleLabel.Text = TITLES[page] or "MORE"
	if menu.modal.backButton then
		menu.modal.backButton.root.Visible = page ~= "Hub" and page ~= "Settings"
	end
	local soon = SOON[page]
	if soon then
		menu.soonTitle.Text = soon.title
		menu.soonText.Text = soon.text
		for _, spec in TILES do
			if spec.page == page then
				menu.soonIcon.Image = spec.icon
			end
		end
	end
	if page == "Rewards" then
		RewardsPage.showTab(menu.rewards, RewardsPage.bestTab(menu.rewards))
		RewardsPage.tick(menu.rewards, serverNow())
	elseif page == "Settings" then
		menu.settings.refresh()
	end
end

local function buildTile(menu: MoreMenu, spec: TileSpec, index: number, parent: Frame)
	local columns = 3
	local column = (index - 1) % columns
	local rowIndex = (index - 1) // columns
	local gap = 0.025
	local width = (1 - gap * (columns - 1)) / columns
	local height = 0.47
	local tile = Instance.new("TextButton")
	tile.Name = `{spec.page}Tile`
	tile.Text = ""
	tile.AutoButtonColor = false
	tile.BackgroundColor3 = COLORS.White
	tile.BorderSizePixel = 0
	tile.Position = UDim2.fromScale(column * (width + gap), rowIndex * (height + 0.04))
	tile.Size = UDim2.fromScale(width, height)
	tile.ZIndex = 7
	tile.Parent = parent
	SuperheroTheme.corner(tile, 4)
	SuperheroTheme.gradient(tile, spec.top, spec.deep, 90)
	local stroke = SuperheroTheme.stroke(tile, if spec.live then COLORS.Gold else COLORS.SlateLight, 2.5)
	local trim = SuperheroTheme.cardBevel(tile, UiIcons.Slices.Raid.Steel, 8, 0.5)
	SuperheroTheme.setTrim(trim, spec.live)
	local scale = Instance.new("UIScale")
	scale.Parent = tile

	local icon = SuperheroTheme.icon("Icon", spec.icon, UDim2.fromScale(0.5, 0.33), UDim2.fromScale(0.5, 0.44), tile)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 8
	icon.ImageColor3 = if spec.live then COLORS.White else Color3.fromRGB(186, 194, 214)
	if not spec.live or spec.page == "Auction" then
		local lock =
			SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.94, 0.06), UDim2.fromScale(0.16, 0.18), tile)
		lock.AnchorPoint = Vector2.new(1, 0)
		lock.ZIndex = 9
	end
	SuperheroTheme.text(
		"Title",
		spec.title,
		if spec.live then COLORS.White else COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.6),
		UDim2.fromScale(0.9, 0.16),
		tile,
		{ strokeThickness = 2, zIndex = 8 }
	)
	local subtitle = SuperheroTheme.text(
		"Subtitle",
		spec.subtitle,
		if spec.live then COLORS.GoldLight else COLORS.Muted,
		UDim2.fromScale(0.06, 0.79),
		UDim2.fromScale(0.88, 0.11),
		tile,
		{ strokeThickness = 1.3, zIndex = 8 }
	)

	local lockReason: string? = nil
	if spec.page == "Auction" then
		local dot = AuctionKit.dot(tile)
		dot.Position = UDim2.fromScale(0.88, 0.04)
		dot.Size = UDim2.fromScale(0.096, 0.14)
		menu.updateAuction = function()
			local data = menu.view
			local n = if data then data.auctionMail else 0
			dot.Visible = n > 0
			menu.auction.setMail(n, if data then data.gems else 0)
			lockReason = if not data or data.level < AuctionConfig.LEVEL
				then "REACH LV " .. AuctionConfig.LEVEL
				elseif not player:GetAttribute("AuctionAllowed") and n == 0 then "NOT AVAILABLE IN YOUR REGION"
				else nil
			subtitle.Text = lockReason or (if n > 0 then "MAIL WAITING  •  " .. n else spec.subtitle)
			local iconLock = tile:FindFirstChild("Lock") :: ImageLabel
			iconLock.Visible = lockReason ~= nil
		end
		player:GetAttributeChangedSignal("AuctionAllowed"):Connect(menu.updateAuction)
		menu.updateAuction()
	end
	tile.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.03 }):Play()
		stroke.Color = COLORS.GoldLight
		SuperheroTheme.setTrim(trim, true)
		SoundPlayer.play("ui_hover")
	end)
	tile.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		stroke.Color = if spec.live then COLORS.Gold else COLORS.SlateLight
		SuperheroTheme.setTrim(trim, spec.live)
	end)
	tile.Activated:Connect(function()
		SoundPlayer.play(if spec.live then "ui_click" else "ui_tab")
		if lockReason then
			showToast(menu, lockReason, false)
			return
		end
		showPage(menu, spec.page)
	end)

	if spec.page == "Rewards" then
		local badge = Instance.new("Frame")
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromScale(0.95, 0.06)
		badge.Size = UDim2.fromScale(0.15, 0.15)
		badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
		badge.BackgroundColor3 = COLORS.Crimson
		badge.BorderSizePixel = 0
		badge.Visible = false
		badge.ZIndex = 10
		badge.Parent = tile
		SuperheroTheme.corner(badge, 999)
		local badgeStroke = SuperheroTheme.stroke(badge, COLORS.Ink, 2)
		badgeStroke.LineJoinMode = Enum.LineJoinMode.Round
		menu.rewardsBadge = badge
		menu.rewardsBadgeLabel = SuperheroTheme.text(
			"Count",
			"",
			COLORS.White,
			-- Compensate for the low baseline of the Arcade digits.
			UDim2.fromScale(0.15, 0.09),
			UDim2.fromScale(0.7, 0.7),
			badge,
			{ strokeThickness = 1.4, zIndex = 11 }
		)
	end
end

local function buildCodes(menu: MoreMenu, parent: Frame)
	local card = MoreKit.card("Card", UDim2.fromScale(0.12, 0.06), UDim2.fromScale(0.76, 0.84), parent, 6)
	SuperheroTheme.text(
		"Title",
		"GOT A CODE? TYPE IT IN FOR FREE REWARDS!",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.12),
		card,
		{ strokeThickness = 2, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Rule",
		"NEW CODES COME WITH UPDATES. EACH CODE WORKS ONCE PER PLAYER.",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.2),
		UDim2.fromScale(0.9, 0.07),
		card,
		{ strokeThickness = 1.2, zIndex = 8 }
	)
	local boxFrame = Instance.new("Frame")
	boxFrame.Name = "BoxFrame"
	boxFrame.BackgroundColor3 = COLORS.Inset
	boxFrame.BorderSizePixel = 0
	boxFrame.Position = UDim2.fromScale(0.08, 0.31)
	boxFrame.Size = UDim2.fromScale(0.84, 0.18)
	boxFrame.ZIndex = 8
	boxFrame.Parent = card
	SuperheroTheme.corner(boxFrame, 3)
	SuperheroTheme.stroke(boxFrame, COLORS.Steel, 2)
	local box = Instance.new("TextBox")
	box.Name = "Code"
	box.BackgroundTransparency = 1
	box.ClearTextOnFocus = false
	box.Font = Enum.Font.Arcade
	box.PlaceholderText = "ENTER CODE"
	box.PlaceholderColor3 = COLORS.SlateLight
	box.Text = ""
	box.TextColor3 = COLORS.White
	box.TextScaled = true
	box.Position = UDim2.fromScale(0.04, 0.18)
	box.Size = UDim2.fromScale(0.92, 0.64)
	box.ZIndex = 9
	box.Parent = boxFrame
	menu.codeBox = box
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > 32 then
			box.Text = box.Text:sub(1, 32)
		end
	end)
	local redeem =
		MoreKit.button("Redeem", "REDEEM", UDim2.fromScale(0.3, 0.53), UDim2.fromScale(0.4, 0.15), card, "Green", 9)
	local function send()
		local remote = menu.remote
		if remote == nil then
			return
		end
		if box.Text:gsub("%s", "") == "" then
			SoundPlayer.play("ui_error")
			menu.codeStatus.Text = "TYPE A CODE FIRST!"
			menu.codeStatus.TextColor3 = COLORS.CrimsonLight
			return
		end
		SoundPlayer.play("ui_click")
		remote:FireServer("Redeem", box.Text)
	end
	redeem.root.Activated:Connect(send)
	box.FocusLost:Connect(function(enterPressed: boolean)
		if enterPressed then
			send()
		end
	end)
	menu.codeStatus = SuperheroTheme.text(
		"Status",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.05, 0.7),
		UDim2.fromScale(0.9, 0.07),
		card,
		{ strokeThickness = 1.5, zIndex = 8 }
	)
	-- The working codes, one button each (made in setCodes).
	menu.codeRow = MoreKit.frame("CodeButtons", UDim2.fromScale(0.05, 0.79), UDim2.fromScale(0.9, 0.15), card, 8)
end

-- The CODES page's buttons, one per working code, five to a row: a tap fills the box. Used codes
-- are grey.
local CODE_COLUMNS = 5
local CODE_GAP = 0.02
local function setCodes(menu: MoreMenu, codes: { { code: string, used: boolean } })
	local parts = {}
	for _, entry in codes do
		table.insert(parts, `{entry.code}={entry.used}`)
	end
	local key = table.concat(parts, ",")
	if key == menu.codeKey then
		return
	end
	menu.codeKey = key
	for _, button in menu.codeButtons do
		button.root:Destroy()
	end
	table.clear(menu.codeButtons)
	local count = #codes
	if count == 0 then
		return
	end
	local columns = math.min(count, CODE_COLUMNS)
	local rows = math.ceil(count / CODE_COLUMNS)
	local width = (1 - CODE_GAP * (CODE_COLUMNS - 1)) / CODE_COLUMNS
	local height = (1 - CODE_GAP * 2 * (rows - 1)) / rows
	for index, entry in codes do
		local column = (index - 1) % CODE_COLUMNS
		local row = (index - 1) // CODE_COLUMNS
		-- A short last row (or a single row) sits in the middle.
		local inRow = if row == rows - 1 then count - row * CODE_COLUMNS else columns
		local left = (1 - inRow * width - (inRow - 1) * CODE_GAP) / 2
		local button = MoreKit.button(
			`Code{entry.code}`,
			entry.code,
			UDim2.fromScale(left + column * (width + CODE_GAP), row * (height + CODE_GAP * 2)),
			UDim2.fromScale(width, height),
			menu.codeRow,
			if entry.used then "Slate" else "Gold",
			9
		)
		local code = entry.code
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			menu.codeBox.Text = code
			menu.codeStatus.Text = ""
		end)
		table.insert(menu.codeButtons, button)
	end
end

local function buildSoon(menu: MoreMenu, parent: Frame)
	local card = MoreKit.card("Card", UDim2.fromScale(0.15, 0.08), UDim2.fromScale(0.7, 0.8), parent, 6)
	menu.soonIcon =
		SuperheroTheme.icon("Icon", UiIcons.Lock, UDim2.fromScale(0.5, 0.24), UDim2.fromScale(0.3, 0.26), card)
	menu.soonIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.soonIcon.ZIndex = 8
	local lock =
		SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.6, 0.32), UDim2.fromScale(0.12, 0.13), card)
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.ZIndex = 9
	menu.soonTitle = SuperheroTheme.text(
		"Title",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.42),
		UDim2.fromScale(0.9, 0.13),
		card,
		{ strokeThickness = 2, zIndex = 8 }
	)
	local stamp = SuperheroTheme.text(
		"Stamp",
		"COMING SOON!",
		COLORS.GoldLight,
		UDim2.fromScale(0.2, 0.58),
		UDim2.fromScale(0.6, 0.12),
		card,
		{ strokeThickness = 2.2, zIndex = 8 }
	)
	stamp.Rotation = -4
	menu.soonText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.76),
		UDim2.fromScale(0.84, 0.14),
		card,
		{ strokeThickness = 1.3, zIndex = 8 }
	)
end

function MoreMenu.create(menuLayer: Frame, callbacks: Callbacks): MoreMenu
	local modal = SuperheroTheme.modal({
		name = "MoreMenu",
		title = "MORE",
		parent = menuLayer,
		size = UDim2.fromScale(0.86, 0.84),
		showBack = true,
	})
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Rewards", 10) :: RemoteEvent?

	local menu: MoreMenu
	local pages: { [string]: Frame } = {}
	for _, name in { "Hub", "Rewards", "Codes", "Settings", "Leaderboard", "Auction", "Soon" } do
		local frame = MoreKit.frame(name, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), modal.content, 6)
		frame.Visible = name == "Hub"
		pages[name] = frame
	end

	local function claim(action: string, id: string?)
		if menu.remote then
			menu.remote:FireServer(action, id)
		end
	end

	menu = {
		callbacks = callbacks,
		modal = modal,
		remote = remote,
		page = "Hub",
		pages = pages,
		auction = AuctionPage.create(pages.Auction, menuLayer, modal.panelScale, function()
			showPage(menu, "Hub")
		end),
		updateAuction = function() end,
		leaderboard = LeaderboardPage.create(pages.Leaderboard, menuLayer, modal.panelScale),
		rewards = RewardsPage.create(pages.Rewards, modal.panelScale, claim),
		settings = SettingsPage.create(pages.Settings, modal.panelScale),
		rewardsBadge = nil :: any,
		rewardsBadgeLabel = nil :: any,
		soonTitle = nil :: any,
		soonText = nil :: any,
		soonIcon = nil :: any,
		codeBox = nil :: any,
		codeStatus = nil :: any,
		codeRow = nil :: any,
		codeButtons = {},
		codeKey = "",
		toast = nil :: any,
		toastVersion = 0,
		view = nil,
		refreshedDay = 0,
	}

	local grid = MoreKit.frame("Grid", UDim2.fromScale(0.02, 0.04), UDim2.fromScale(0.96, 0.92), pages.Hub, 6)
	for index, spec in TILES do
		buildTile(menu, spec, index, grid)
	end
	buildCodes(menu, pages.Codes)
	buildSoon(menu, pages.Soon)

	menu.toast = SuperheroTheme.text(
		"Toast",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.1, 0.93),
		UDim2.fromScale(0.8, 0.07),
		modal.content,
		{ strokeThickness = 2, zIndex = 20 }
	)
	menu.toast.Visible = false

	local function closeMenu()
		MoreMenu.close(menu)
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			showPage(menu, "Hub")
		end)
	end

	if remote then
		remote.OnClientEvent:Connect(function(kind: string, value: any, action: any)
			if kind == "Claimed" then
				SoundPlayer.play("prog_gems_clink")
				local text = MoreKit.rewardText(value)
				showToast(menu, text, true)
				if action == "Redeem" then
					menu.codeStatus.Text = `CODE REDEEMED!  {text}`
					menu.codeStatus.TextColor3 = COLORS.EmeraldLight
					menu.codeBox.Text = ""
				end
			elseif kind == "Refused" then
				SoundPlayer.play("ui_error")
				local reason = if typeof(value) == "string" then value else "CAN'T DO THAT RIGHT NOW"
				if action == "Redeem" then
					menu.codeStatus.Text = reason
					menu.codeStatus.TextColor3 = COLORS.CrimsonLight
				else
					showToast(menu, reason, false)
				end
			end
		end)
	end

	-- The countdowns, once a second while open, and a fresh look at the quests when the day turns.
	local last = 0
	RunService.Heartbeat:Connect(function()
		if not modal.shade.Visible then
			return
		end
		local now = serverNow()
		if now - last < 1 then
			return
		end
		last = now
		menu.auction.tick()
		RewardsPage.tick(menu.rewards, now)
		local view = menu.view
		local today = RewardsConfig.dayOf(now)
		if view and view.rewards.day < today and menu.refreshedDay < today and menu.remote then
			menu.refreshedDay = today
			menu.remote:FireServer("Refresh")
		end
	end)

	showPage(menu, "Hub")
	return menu
end

-- Opens on `page` (the gear's "Settings"), or on the hub.
function MoreMenu.open(menu: MoreMenu, page: Page?)
	showPage(menu, page or "Hub")
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function MoreMenu.close(menu: MoreMenu)
	if not menu.modal.shade.Visible then
		return
	end
	menu.auction.setOpen(false)
	menu.leaderboard.setOpen(false)
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function MoreMenu.isOpen(menu: MoreMenu): boolean
	return menu.modal.shade.Visible
end

function MoreMenu.setData(menu: MoreMenu, view: PlayerView)
	menu.view = view
	menu.updateAuction()
	ClientSettings.load(view.settings)
	local rewards = view.rewards
	if rewards == nil then
		return
	end
	RewardsPage.setData(menu.rewards, rewards)
	if MoreMenu.isOpen(menu) then
		-- The countdown's words change with the claim, not a second later.
		RewardsPage.tick(menu.rewards, serverNow())
	end
	setCodes(menu, rewards.codes or {})
	menu.rewardsBadge.Visible = rewards.claimable > 0
	menu.rewardsBadgeLabel.Text = tostring(math.min(rewards.claimable, 99))
end

return MoreMenu
