--!strict
-- The shop's VIP tab (docs/MONETIZATION.md, "VIP levels"; owner 2026-12-22): the player's VIP level
-- and XP with the daily gift on top, a tile for each of the 15 levels, and what the picked one gives,
-- with its Infinity Gems to claim. Without the VIP pass everything can be looked at, the XP is saved
-- up, and the top button sells the pass. The server checks every claim (ShopService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local VipCrown = require(script.Parent.Parent.UI.VipCrown)

type PlayerView = PlayerDataTypes.PlayerView
type Level = VipConfig.Level

local COLORS = SuperheroTheme.COLORS
local LEVELS = VipConfig.LEVELS
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right

local COLUMNS = 5
local ROWS = 3
-- Where the page is split: the header, then the tiles on the left and the picked level on the right.
local HEADER_H = 0.2
local BODY_Y = 0.225
local GRID_W = 0.51
local PANEL_X = 0.525

export type Callbacks = {
	buyPass: () -> (),
	claimDaily: () -> (),
	claimLevel: (level: number) -> (),
}

type Tile = {
	root: TextButton,
	stroke: UIStroke,
	trim: ImageLabel,
	shade: Frame,
	check: ImageLabel,
	dot: ImageLabel,
}

export type VipPage = {
	-- Shows the latest data; `price` is the VIP pass's Robux price.
	refresh: (view: PlayerView?, price: number) -> (),
	-- Picks the level to look at: one with a reward waiting, else the player's own (or the one the
	-- pass would open).
	focus: () -> (),
}

local VipPage = {}

local comma = SuperheroTheme.withCommas

local function percent(share: number): string
	return `+{math.round(share * 100)}%`
end

-- What a level gives, as the panel's rows: two a line, and VIP 15's title on its own.
local function benefits(level: number, info: Level): { { string } }
	local rows = {
		{ "GEMS", percent(info.gemsBoost) },
		{ "ORE", percent(info.ore) },
		{ "HERO XP", percent(info.heroXp) },
		{ "PLAYER XP", percent(info.playerXp) },
		{ "GEAR BAG", `+{info.gearBag}` },
		{ "PET BAG", `+{info.petBag}` },
		{ "GEMS/DAY", `+{comma(info.dailyGems)}` },
		{ "INFINITY GEMS/DAY", `+{info.dailyInfinity}` },
		{ "AUCTION SLOTS", `+{info.auctionSlots}` },
		{ "CROWN + TAG", `VIP {level}` },
	}
	if level == VipRules.MAX_LEVEL then
		table.insert(rows, { "TITLE", VipConfig.TITLE })
	end
	return rows
end

local function label(
	name: string,
	text: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	parent: Instance,
	align: Enum.TextXAlignment?,
	stroke: number?
): TextLabel
	return SuperheroTheme.text(name, text, color, UDim2.fromScale(x, y), UDim2.fromScale(w, h), parent, {
		align = align,
		strokeThickness = stroke or 1.5,
		zIndex = 9,
	})
end

function VipPage.create(page: Frame, callbacks: Callbacks): VipPage
	local view: PlayerView? = nil
	local picked = 1

	-- The header: who you are in VIP, how far to the next level, and the daily gift or the pass.
	local header = MoreKit.card("Header", UDim2.fromScale(0, 0), UDim2.fromScale(1, HEADER_H), page, 6)
	local myCrown = VipCrown.create(1, UDim2.fromScale(0.068, 0.48), UDim2.fromScale(0.11, 0.82), header, 9)
	local myTitle = label("Title", "", COLORS.GoldLight, 0.135, 0.14, 0.225, 0.4, header, LEFT, 2.2)
	local myStatus = label("Status", "", COLORS.OffWhite, 0.135, 0.58, 0.225, 0.25, header, LEFT, 1.3)
	local xpText = label("Xp", "", COLORS.White, 0.38, 0.1, 0.33, 0.25, header, LEFT, 1.5)
	local meter = SuperheroTheme.meter({
		name = "XpBar",
		position = UDim2.fromScale(0.38, 0.4),
		size = UDim2.fromScale(0.33, 0.22),
		parent = header,
		fillLight = COLORS.GoldLight,
		fillMain = COLORS.Amber,
		zIndex = 9,
	})
	local nextText = label("Next", "", COLORS.Muted, 0.38, 0.68, 0.33, 0.21, header, LEFT, 1.2)

	local giftTitle = label("GiftTitle", "DAILY GIFT", COLORS.GoldLight, 0.735, 0.1, 0.25, 0.2, header, nil, 1.4)
	local giftRow = MoreKit.frame("GiftAmounts", UDim2.fromScale(0.735, 0.3), UDim2.fromScale(0.25, 0.23), header, 9)
	local giftAmounts: { TextLabel } = {}
	for index, icon in { UiIcons.Gem, UiIcons.InfinityGem } do
		local x = if index == 1 then 0.06 else 0.57
		local picture =
			SuperheroTheme.icon("Icon", icon, UDim2.fromScale(x, 0.5), UDim2.fromScale(0.13, 1), giftRow, false)
		picture.AnchorPoint = Vector2.new(0, 0.5)
		picture.ZIndex = 9
		local color = if index == 1 then COLORS.CyanLight else COLORS.White
		giftAmounts[index] = label("Amount", "", color, x + 0.15, 0.06, 0.3, 0.88, giftRow, LEFT)
	end
	local top = MoreKit.button("Top", "", UDim2.fromScale(0.75, 0.56), UDim2.fromScale(0.22, 0.34), header, "Green", 9)

	-- The level tiles.
	local tiles: { Tile } = {}
	local grid = MoreKit.frame("Levels", UDim2.fromScale(0, BODY_Y), UDim2.fromScale(GRID_W, 1 - BODY_Y), page, 6)
	local gapX, gapY = 0.018, 0.026
	local width = (1 - gapX * (COLUMNS - 1)) / COLUMNS
	local height = (1 - gapY * (ROWS - 1)) / ROWS
	local pick: (level: number) -> ()
	for level, info in LEVELS do
		local column, row = (level - 1) % COLUMNS, math.floor((level - 1) / COLUMNS)
		local root = Instance.new("TextButton")
		root.Name = `Level{level}`
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundColor3 = COLORS.White
		root.BorderSizePixel = 0
		root.Position = UDim2.fromScale(column * (width + gapX), row * (height + gapY))
		root.Size = UDim2.fromScale(width, height)
		root.ZIndex = 7
		root.Parent = grid
		SuperheroTheme.corner(root, 4)
		SuperheroTheme.gradient(root, info.deep:Lerp(COLORS.White, 0.1), info.deep:Lerp(COLORS.Ink, 0.55), 90)
		local stroke = SuperheroTheme.stroke(root, COLORS.Ink, 2)
		local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, 10, 0.34)
		VipCrown.create(level, UDim2.fromScale(0.5, 0.41), UDim2.fromScale(0.86, 0.6), root, 8)
		label("Name", `VIP {level}`, info.light, 0.1, 0.72, 0.8, 0.17, root, nil, 1.6)
		-- Over a level that isn't reached.
		local shade = Instance.new("Frame")
		shade.Name = "Shade"
		shade.BackgroundColor3 = COLORS.Ink
		shade.BackgroundTransparency = 0.8
		shade.BorderSizePixel = 0
		shade.Size = UDim2.fromScale(1, 1)
		shade.ZIndex = 9
		shade.Parent = root
		SuperheroTheme.corner(shade, 4)
		local check =
			SuperheroTheme.icon("Claimed", UiIcons.Check, UDim2.fromScale(0.86, 0.15), UDim2.fromScale(0.2, 0.2), root)
		check.AnchorPoint = Vector2.new(0.5, 0.5)
		check.ZIndex = 11
		local dot = SuperheroTheme.icon(
			"NotifyDot",
			UiIcons.NotifyBadge,
			UDim2.fromScale(0.96, 0.05),
			UDim2.fromOffset(18, 18),
			root
		)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.ZIndex = 12
		tiles[level] = { root = root, stroke = stroke, trim = trim, shade = shade, check = check, dot = dot }
		root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			pick(level)
		end)
	end

	-- The picked level.
	local panel =
		MoreKit.card("Level", UDim2.fromScale(PANEL_X, BODY_Y), UDim2.fromScale(1 - PANEL_X, 1 - BODY_Y), page)
	local panelTrim = SuperheroTheme.cardBevel(panel, UiIcons.Slices.Raid.Steel, 10, 0.42)
	local banner = MoreKit.frame("Banner", UDim2.fromScale(0.018, 0.024), UDim2.fromScale(0.964, 0.235), panel, 7)
	banner.BackgroundTransparency = 0
	banner.BackgroundColor3 = COLORS.White
	local bannerColors = SuperheroTheme.gradient(banner, COLORS.White, COLORS.White, 0)
	local crown = VipCrown.create(1, UDim2.fromScale(0.135, 0.52), UDim2.fromScale(0.24, 0.94), banner, 9)
	local title = label("Title", "", COLORS.White, 0.275, 0.13, 0.69, 0.42, banner, LEFT, 2.2)
	local state = label("State", "", COLORS.OffWhite, 0.275, 0.6, 0.69, 0.26, banner, LEFT, 1.4)

	local reward = MoreKit.plate("Reward", UDim2.fromScale(0.035, 0.285), UDim2.fromScale(0.93, 0.145), panel, 8)
	local rewardIcon = SuperheroTheme.icon(
		"Gem",
		UiIcons.InfinityGem,
		UDim2.fromScale(0.025, 0.5),
		UDim2.fromScale(0.1, 0.72),
		reward,
		false
	)
	rewardIcon.AnchorPoint = Vector2.new(0, 0.5)
	rewardIcon.ZIndex = 9
	local rewardText = label("Text", "", Color3.fromRGB(255, 170, 236), 0.14, 0.2, 0.5, 0.6, reward, LEFT)
	local claim =
		MoreKit.button("Claim", "", UDim2.fromScale(0.67, 0.12), UDim2.fromScale(0.31, 0.76), reward, "Green", 9)
	local claimNote = label("Note", "", COLORS.Muted, 0.66, 0.24, 0.32, 0.52, reward, nil, 1.3)

	label("Perks", "WHILE THIS IS YOUR LEVEL", COLORS.GoldLight, 0.05, 0.45, 0.9, 0.062, panel, nil, 1.4)
	local list = MoreKit.frame("Benefits", UDim2.fromScale(0.035, 0.53), UDim2.fromScale(0.93, 0.435), panel, 8)

	local function showBenefits()
		list:ClearAllChildren()
		local info = LEVELS[picked]
		local rows = benefits(picked, info)
		local lines = math.ceil(#rows / 2)
		local gap = 0.02
		local tall = (1 - gap * (lines - 1)) / lines
		for index, row in rows do
			local line = math.floor((index - 1) / 2)
			local wide = index == #rows and #rows % 2 == 1
			local cell = MoreKit.frame(
				row[1],
				UDim2.fromScale(if (index - 1) % 2 == 0 then 0 else 0.507, line * (tall + gap)),
				UDim2.fromScale(if wide then 1 else 0.493, tall),
				list,
				8
			)
			cell.BackgroundTransparency = 0.35
			cell.BackgroundColor3 = COLORS.Inset
			-- A long name takes more of the row, so it stays as big as the others.
			local share = if wide then 0.4 elseif #row[1] > 14 then 0.74 else 0.55
			label("What", row[1], COLORS.OffWhite, 0.035, 0.2, share, 0.6, cell, LEFT, 1.2)
			local x = share + 0.05
			label("Value", row[2], COLORS.EmeraldLight, x, 0.2, 0.965 - x, 0.6, cell, RIGHT, 1.2)
		end
	end

	local function refreshPanel()
		local info = LEVELS[picked]
		local mine = VipRules.level(view)
		local reached = picked <= mine
		local claimed = VipRules.isClaimed(view, picked)
		bannerColors.Color = ColorSequence.new(info.deep:Lerp(info.light, 0.28), info.deep:Lerp(COLORS.Ink, 0.45))
		SuperheroTheme.setTrim(panelTrim, picked == mine, if picked == mine then nil else info.light)
		VipCrown.show(crown, picked)
		title.Text = `VIP {picked}  {info.name}`
		title.TextColor3 = info.light
		local xp = VipRules.xp(view)
		if picked == mine then
			state.Text = "YOUR LEVEL"
			state.TextColor3 = COLORS.EmeraldLight
		elseif reached then
			state.Text = "REACHED"
			state.TextColor3 = COLORS.EmeraldLight
		elseif xp >= info.xp then
			state.Text = "GET THE VIP PASS TO UNLOCK IT"
			state.TextColor3 = COLORS.GoldLight
		else
			state.Text = `NEEDS {comma(info.xp)} VIP XP`
			state.TextColor3 = COLORS.OffWhite
		end
		rewardText.Text = `+{comma(info.gems)} INFINITY GEMS`
		claim.root.Visible = reached and not claimed
		claim.setText("CLAIM")
		claimNote.Visible = not claim.root.Visible
		claimNote.Text = if claimed then "CLAIMED" else "LOCKED"
		claimNote.TextColor3 = if claimed then COLORS.EmeraldLight else COLORS.Muted
	end

	local function refreshTiles()
		local mine = VipRules.level(view)
		for level, tile in tiles do
			local reached = level <= mine
			local claimed = VipRules.isClaimed(view, level)
			tile.shade.Visible = not reached and level ~= picked
			tile.check.Visible = reached and claimed
			tile.dot.Visible = reached and not claimed
			SuperheroTheme.setTrim(tile.trim, level == mine, if level == mine then nil else LEVELS[level].light)
			tile.stroke.Color = if level == picked then COLORS.White else COLORS.Ink
			tile.stroke.Thickness = if level == picked then 3 else 2
		end
	end

	pick = function(level: number)
		picked = level
		refreshTiles()
		refreshPanel()
		showBenefits()
	end

	local function refreshHeader(price: number)
		local mine = VipRules.level(view)
		local xp = VipRules.xp(view)
		-- Without the pass, the crown, the bar and the daily gift are the ones it would open.
		local at = VipRules.levelFor(xp)
		VipCrown.show(myCrown, at)
		myCrown.ImageColor3 = if mine > 0 then COLORS.White else Color3.fromRGB(110, 116, 140)
		myTitle.Text = if mine > 0 then `VIP {mine}` else "VIP LOCKED"
		myTitle.TextColor3 = if mine > 0 then LEVELS[mine].light else COLORS.GoldLight
		myStatus.Text = if mine > 0 then LEVELS[mine].name else "THE VIP PASS OPENS IT"
		local following = LEVELS[at + 1]
		if following then
			xpText.Text = `{comma(xp)} / {comma(following.xp)} VIP XP`
			meter.setValue(xp / following.xp)
		else
			xpText.Text = `{comma(xp)} VIP XP`
			meter.setValue(1)
		end
		if mine == 0 then
			nextText.Text = if xp > 0 then `YOUR XP IS SAVED: VIP {at} WITH THE PASS` else "1 ROBUX SPENT = 1 VIP XP"
			nextText.TextColor3 = if xp > 0 then COLORS.EmeraldLight else COLORS.Muted
		else
			nextText.Text = if following then "1 ROBUX SPENT = 1 VIP XP" else "THE TOP LEVEL. THANK YOU!"
			nextText.TextColor3 = COLORS.Muted
		end

		local perks = LEVELS[at]
		giftTitle.Text = if mine > 0 then "DAILY GIFT" else "DAILY GIFT WITH VIP"
		giftAmounts[1].Text = comma(perks.dailyGems)
		giftAmounts[2].Text = comma(perks.dailyInfinity)
		if mine == 0 and Passes.sealed(view, "VIP") > 0 then
			top.setText("USE VIP IN BAG")
			top.setPalette(MoreKit.PALETTES.Gold)
		elseif mine == 0 then
			top.setText(`GET VIP  R$ {comma(price)}`)
			top.setPalette(MoreKit.PALETTES.Green)
		elseif view and view.vipGiftReady then
			top.setText("CLAIM")
			top.setPalette(MoreKit.PALETTES.Green)
		else
			top.setText("BACK TOMORROW")
			top.setPalette(MoreKit.PALETTES.Slate)
		end
	end

	top.root.Activated:Connect(function()
		if VipRules.level(view) == 0 then
			SoundPlayer.play("ui_click")
			callbacks.buyPass()
		elseif view and view.vipGiftReady then
			SoundPlayer.play("ui_click")
			callbacks.claimDaily()
		else
			SoundPlayer.play("ui_tab")
		end
	end)
	claim.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		callbacks.claimLevel(picked)
	end)

	local function refresh(newView: PlayerView?, price: number)
		view = newView
		refreshHeader(price)
		refreshTiles()
		refreshPanel()
	end
	local function focus()
		pick(VipRules.claimable(view) or VipRules.levelFor(VipRules.xp(view)))
	end
	showBenefits()
	return { refresh = refresh, focus = focus }
end

return VipPage
