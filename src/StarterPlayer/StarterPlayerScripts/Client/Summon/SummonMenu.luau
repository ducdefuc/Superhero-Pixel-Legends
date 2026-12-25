--!strict
-- The Comic-Tech Arcade Recruit Vault modal, opened from the HUD's Cosmic Portal Gate.
-- The battle keeps running live behind it. Laid out like the reference game's summon menu (owner's
-- recording, 2026-12-23), one tab a banner (SummonConfig.POOL_ORDER):
-- - LIMITED, under its own title: the event's banner (SummonConfig.EVENT_BANNERS), until its timer
--   ends. The next event's takes over by itself, in an open menu too.
-- - STANDARD: every other hero, with a featured Mythic (a new one every 20 minutes, never twice in a
--   row, NEXT UP preview) that is half of its Mythics.
-- Each banner fills the page (SummonBanners), with its title top left and its timer and the shared
-- 5,000 Mythic pity top right. Over its floor lie:
-- - LUCK: the Normal / Gold / Diamond tier the gem recruits use, and SHOW ODDS: every hero's chance.
--   Both open a panel over the heroes (SummonPanels).
-- - x1 / x10 / x50 for gems, and beside them the INFINITY card: its x1 and x10, paid in Infinity Gems
--   (docs/MONETIZATION.md) and shown only where paid random items aren't restricted.
-- SKIP ANIMATION and AUTO RECRUIT are under the page.
-- A brand-new player first receives the Comic-Tech Welcome Recruit screen for their free team.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local HeroPreviewModal = require(script.Parent.HeroPreviewModal)
local SummonBanners = require(script.Parent.SummonBanners)
local SummonPanels = require(script.Parent.SummonPanels)
local SummonReveal = require(script.Parent.SummonReveal)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type SummonResult = SummonTypes.SummonResult

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local BTN_SLICE_CENTER = Rect.new(21, 18, 51, 51)
local TIER_PALETTES = SummonPanels.TIER_PALETTES

-- The deck over the banner's floor, in the page's scale: the LUCK row, and the recruit buttons under
-- it. The INFINITY card is as tall as both, so its buttons line up with the gem recruits'.
local DECK = {
	left = 0.011,
	right = 0.989,
	-- Where the gem recruits end and the INFINITY card starts.
	gemRight = 0.621,
	infinityLeft = 0.633,
	rowTop = 0.715,
	rowHeight = 0.074,
	plateTop = 0.803,
	bottom = 0.986,
	buttonTop = 0.818,
	buttonHeight = 0.155,
	-- Between two buttons, and between a button and its plate's side.
	gap = 0.008,
	oddsWidth = 0.150,
	luckWidth = 0.225,
}
-- How wide a character of the Arcade font is, as a share of its height (every one is the same).
local ARCADE_CHAR = 0.57

local TAB_ACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}

-- LIMITED's tab, by banner; the others' is TAB_ACTIVE.
local EVENT_TAB_ACTIVE: { [string]: SuperheroTheme.ButtonPalette } = {
	AsgardianRivals = {
		top = COLORS.CrimsonLight,
		mid = COLORS.Crimson,
		deep = COLORS.CrimsonDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Crimson,
	},
}

local TAB_INACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.CobaltLight,
	mid = COLORS.Cobalt,
	deep = COLORS.CobaltDeep,
	text = COLORS.OffWhite,
	slice = SLICES.Buttons.Cobalt,
}

local SKIP_ON: SuperheroTheme.ButtonPalette = {
	top = COLORS.EmeraldLight,
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Emerald,
}

local SKIP_OFF: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.OffWhite,
	slice = SLICES.Buttons.Slate,
}

local POOL_LABELS: { [string]: string } = {
	Event = "LIMITED",
	Standard = "STANDARD",
}

export type Callbacks = {
	-- `event`: on LIMITED, the banner shown (SummonConfig.EVENT_BANNERS).
	onSummon: (count: number, banner: string, pool: string, event: string?) -> (),
	onFreeRecruits: () -> (),
	-- The reveal has shown a Secret or Divine: the server may announce it now.
	onCinematicShown: () -> (),
	-- LET'S GO! on a new player's welcome: points them at the RECRUIT portal (Tutorial), whose tap
	-- calls `recruit`, which asks for the free recruits.
	onWelcome: (recruit: () -> ()) -> (),
	-- The menu closed. Heroes it gave may have new grades, which the battle should get.
	onClose: () -> (),
	-- The free recruits' reveal closed: the player has their team now.
	-- After COLLECT on the free recruits, before the lineup closes: may wait (for the first
	-- fight's art).
	beforeFirstFight: (() -> ())?,
	onRecruited: () -> (),
	-- A locked button was tapped: the shop opens at the pass it needs (SKIP: Skip Recruit Animation).
	onOffer: (passId: string) -> (),
	-- The locked SKIP ROLL during a recruit was tapped: opens the pass's Roblox purchase right there.
	onBuyPass: (passId: string) -> (),
	-- INFINITY RECRUIT without enough Infinity Gems: the shop's Infinity Gems tab.
	onGetInfinity: ((cost: number) -> ())?,
	-- LIMITED's skin card: the shop where that skin (SkinDefinitions) is sold.
	onSkin: (skinId: string) -> (),
	-- AUTO RECRUIT is about to recruit again: true to wait instead, until SummonMenu.release (an
	-- idle player is about to be rejoined).
	holdAuto: (() -> boolean)?,
}

type SummonActionButton = {
	root: TextButton,
	face: ImageLabel,
	price: TextLabel,
	-- Keeps the price as wide as its text, so the gem and the price are centered together.
	priceShape: UIAspectRatioConstraint,
	count: number,
	-- Paid in Infinity Gems, on the INFINITY tier; the others use the picked gem tier.
	infinity: boolean,
	cost: number,
	activeSlice: string,
	-- A tap does something: recruits, or opens the shop for more Infinity Gems.
	usable: boolean,
}

-- What lies over the banner's floor: the LUCK row and the recruit buttons.
type Deck = {
	luckButton: SuperheroTheme.ArcadeButton,
	hint: TextLabel,
	oddsButton: SuperheroTheme.ArcadeButton,
	-- The gem recruits' plate: the page's full width while the INFINITY card is hidden.
	gemPlate: Frame,
	infinityBox: Frame,
	infinityTag: TextLabel,
	-- The INFINITY card's border, which sways while the menu is open.
	rainbows: { UIGradient },
	gemSummons: { SummonActionButton },
	-- The gem and the INFINITY recruits.
	summons: { SummonActionButton },
}

-- A recruit AUTO RECRUIT repeats: its count, tier and pool, and on LIMITED the banner it was started
-- on (SummonConfig.EVENT_BANNERS).
type AutoRun = { count: number, banner: string, pool: string, event: string? }

export type SummonMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	gems: TextLabel,
	infinityGems: Frame,
	infinityCount: TextLabel,
	tabs: { [string]: SuperheroTheme.ArcadeButton },
	-- The open banner ("Event" or "Standard").
	pool: string,
	-- The gem recruits' tier ("Standard" = Normal, "Gold" or "Diamond").
	banner: string,
	banners: SummonBanners.BannerDeck,
	panels: SummonPanels.Panels,
	pityTitle: TextLabel,
	pityMeter: SuperheroTheme.Meter,
	deck: Deck,
	skipToggle: SuperheroTheme.ArcadeButton,
	autoToggle: SuperheroTheme.ArcadeButton,
	heroPreview: HeroPreviewModal.HeroPreviewModal,
	welcome: TextButton,
	welcomeScale: UIScale,
	revealLayer: Frame,
	view: PlayerView?,
	-- A summon was asked for and its results haven't come yet, or they're being revealed.
	busy: boolean,
	-- The free recruits were asked for: their results open the battle once revealed.
	recruiting: boolean,
	skipReveal: boolean,
	-- SKIP has been switched on for the player the first time they had its pass.
	skipDefaulted: boolean,
	-- AUTO RECRUIT is switched on: the next recruit tapped repeats by itself.
	autoRecruit: boolean,
	-- The recruit AUTO RECRUIT repeats, nil while it isn't running.
	autoRun: AutoRun?,
	-- AUTO RECRUIT waits between two recruits (Callbacks.holdAuto).
	held: boolean,
	-- Asks for autoRun's recruit again; false when it can't (no gems, the event ended or changed).
	recruitAgain: () -> boolean,
	-- Paid random items are restricted for the player (PolicyService, via the shop's "State"), so
	-- the INFINITY recruits are hidden. True until the server says otherwise.
	restricted: boolean,
	animConn: RBXScriptConnection?,
	animStart: number,
}

local SummonMenu = {}

-- Builds a chunky 16-bit 9-slice recruit button: how many heroes, over a recessed price tray.
local function buildSummonButton(
	parent: Frame,
	count: number,
	infinity: boolean,
	activeSlice: string
): SummonActionButton
	local root = Instance.new("TextButton")
	root.Name = if infinity then `Infinity{count}` else `Summon{count}`
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.ZIndex = 7
	root.Parent = parent

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.42
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(3, 4)
	shadow.Size = UDim2.new(1, -2, 1, -2)
	shadow.ZIndex = 1
	shadow.Parent = root

	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Image = activeSlice
	face.ResampleMode = Enum.ResamplerMode.Pixelated
	face.ScaleType = Enum.ScaleType.Slice
	face.SliceCenter = BTN_SLICE_CENTER
	face.SliceScale = 0.65
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = 2
	face.Parent = root

	SuperheroTheme.text(
		"Text",
		`x{count}`,
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.36),
		face,
		{ strokeThickness = 2.4, zIndex = 4 }
	)

	local priceTray = Instance.new("Frame")
	priceTray.Name = "PriceTray"
	priceTray.AnchorPoint = Vector2.new(0.5, 0)
	priceTray.Position = UDim2.fromScale(0.5, 0.46)
	priceTray.Size = UDim2.fromScale(0.84, 0.38)
	priceTray.BackgroundColor3 = COLORS.Ink
	priceTray.BackgroundTransparency = 0.34
	priceTray.BorderSizePixel = 0
	priceTray.ZIndex = 4
	priceTray.Parent = face
	SuperheroTheme.corner(priceTray, 3)

	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0.04, 0)
	row.Parent = priceTray

	local gemIcon = SuperheroTheme.icon(
		"Gem",
		if infinity then UiIcons.InfinityGem else UiIcons.Gem,
		UDim2.new(),
		UDim2.fromScale(1, 0.84),
		priceTray,
		true
	)
	gemIcon.LayoutOrder = 1
	gemIcon.ZIndex = 5

	local price = SuperheroTheme.text(
		"Price",
		"",
		COLORS.White,
		UDim2.new(),
		UDim2.fromScale(1, 0.80),
		priceTray,
		{ strokeThickness = 1.6, zIndex = 5 }
	)
	price.LayoutOrder = 2
	local priceShape = Instance.new("UIAspectRatioConstraint")
	priceShape.Parent = price

	local button: SummonActionButton = {
		root = root,
		face = face,
		price = price,
		priceShape = priceShape,
		count = count,
		infinity = infinity,
		cost = 0,
		activeSlice = activeSlice,
		usable = false,
	}

	root.MouseEnter:Connect(function()
		if button.usable then
			face.ImageColor3 = COLORS.White
		end
	end)
	root.MouseLeave:Connect(function()
		face.ImageColor3 = if button.usable then Color3.fromRGB(244, 244, 250) else Color3.fromRGB(178, 182, 198)
		face.Position = UDim2.fromOffset(0, 0)
	end)
	root.MouseButton1Down:Connect(function()
		if button.usable then
			face.Position = UDim2.fromOffset(0, 2)
		end
	end)
	root.MouseButton1Up:Connect(function()
		face.Position = UDim2.fromOffset(0, 0)
	end)

	return button
end

-- Lays `buttons` out side by side in `plate`, which covers `left` to `right` and starts at `top`.
local function layOutSummons(plate: Frame, buttons: { SummonActionButton }, left: number, right: number, top: number)
	local width = right - left
	local height = DECK.bottom - top
	plate.Position = UDim2.fromScale(left, top)
	plate.Size = UDim2.fromScale(width, height)
	local each = (width - DECK.gap * (#buttons + 1)) / #buttons
	for index, button in buttons do
		button.root.Position =
			UDim2.fromScale((DECK.gap + (index - 1) * (each + DECK.gap)) / width, (DECK.buttonTop - top) / height)
		button.root.Size = UDim2.fromScale(each / width, DECK.buttonHeight / height)
	end
end

-- Builds the LUCK row and the recruit buttons over the banner's floor (placed by layOutDeck).
local function buildDeck(page: Frame): Deck
	local luckButton = SuperheroTheme.arcadeButton({
		name = "Luck",
		text = "LUCK: NORMAL",
		position = UDim2.fromScale(DECK.left, DECK.rowTop),
		size = UDim2.fromScale(DECK.luckWidth, DECK.rowHeight),
		parent = page,
		palette = TIER_PALETTES.Standard,
		zIndex = 22,
	})
	local oddsButton = SuperheroTheme.arcadeButton({
		name = "Odds",
		text = "SHOW ODDS",
		position = UDim2.fromScale(DECK.right - DECK.oddsWidth, DECK.rowTop),
		size = UDim2.fromScale(DECK.oddsWidth, DECK.rowHeight),
		parent = page,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 22,
	})
	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(DECK.left + DECK.luckWidth + DECK.gap, 0.730),
		UDim2.fromScale(0.21, 0.044),
		page,
		{ strokeThickness = 1.5, zIndex = 22 }
	)

	local gemPlate = Instance.new("Frame")
	gemPlate.Name = "GemRecruits"
	gemPlate.BackgroundColor3 = COLORS.Inset
	gemPlate.BackgroundTransparency = 0.16
	gemPlate.BorderSizePixel = 0
	gemPlate.ZIndex = 22
	gemPlate.Parent = page
	SuperheroTheme.corner(gemPlate, 4)
	SuperheroTheme.stroke(gemPlate, COLORS.SteelDeep, 1.6)
	SuperheroTheme.cardBevel(gemPlate, SLICES.Raid.Steel, 6, 0.3)

	local gemSummons: { SummonActionButton } = {}
	for index, count in SummonConfig.COUNTS do
		table.insert(
			gemSummons,
			buildSummonButton(gemPlate, count, false, if index == 1 then SLICES.Buttons.Cyan else SLICES.Buttons.Gold)
		)
	end

	-- Hidden until the server says paid random items aren't restricted for the player.
	local infinityBox = Instance.new("Frame")
	infinityBox.Name = "InfinityRecruits"
	infinityBox.BackgroundColor3 = COLORS.Inset
	infinityBox.BackgroundTransparency = 0.08
	infinityBox.BorderSizePixel = 0
	infinityBox.Visible = false
	infinityBox.ZIndex = 22
	infinityBox.Parent = page
	SuperheroTheme.corner(infinityBox, 4)

	-- The gem plate's border, in Infinity Gems' colors.
	local rainbows: { UIGradient } = {}
	local function rainbow(target: Instance): UIGradient
		local gradient = Instance.new("UIGradient")
		gradient.Color = SummonPanels.RAINBOW
		gradient.Parent = target
		return gradient
	end
	table.insert(rainbows, rainbow(SuperheroTheme.stroke(infinityBox, COLORS.White, 1.6)))
	table.insert(rainbows, rainbow(SuperheroTheme.cardBevel(infinityBox, SLICES.Raid.Silver, 6, 0.3)))

	local infinitySummons: { SummonActionButton } = {}
	for _, count in SummonConfig.INFINITY_COUNTS do
		table.insert(
			infinitySummons,
			buildSummonButton(infinityBox, count, true, TIER_PALETTES.Infinity.slice :: string)
		)
	end
	layOutSummons(infinityBox, infinitySummons, DECK.infinityLeft, DECK.right, DECK.rowTop)

	-- The card's title, and what the tier is worth, over its buttons.
	local title = SuperheroTheme.text(
		"Title",
		"INFINITY",
		COLORS.White,
		UDim2.fromScale(0.035, 0.10),
		UDim2.fromScale(0.33, 0.21),
		infinityBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 8 }
	)
	rainbow(title)
	local infinityTag = SuperheroTheme.text(
		"Tag",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.40, 0.125),
		UDim2.fromScale(0.565, 0.16),
		infinityBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 8 }
	)

	local summons = table.clone(gemSummons)
	table.move(infinitySummons, 1, #infinitySummons, #summons + 1, summons)

	return {
		luckButton = luckButton,
		hint = hint,
		oddsButton = oddsButton,
		gemPlate = gemPlate,
		infinityBox = infinityBox,
		infinityTag = infinityTag,
		rainbows = rainbows,
		gemSummons = gemSummons,
		summons = summons,
	}
end

-- Places the gem recruits and the row over them: beside the INFINITY card, or over the page's full
-- width while it's hidden.
local function layOutDeck(deck: Deck, restricted: boolean)
	local right = if restricted then DECK.right else DECK.gemRight
	deck.infinityBox.Visible = not restricted
	layOutSummons(deck.gemPlate, deck.gemSummons, DECK.left, right, DECK.plateTop)
	local odds = right - DECK.oddsWidth
	deck.oddsButton.root.Position = UDim2.fromScale(odds, DECK.rowTop)
	local hintLeft = DECK.left + DECK.luckWidth + DECK.gap
	deck.hint.Size = UDim2.fromScale(odds - DECK.gap - hintLeft, deck.hint.Size.Y.Scale)
end

-- The Mythic pity both banners share, under their timer.
local function buildPity(page: Frame): (TextLabel, SuperheroTheme.Meter)
	local box = SummonBanners.infoBox(page, "Pity", "GUARANTEED MYTHIC", 0.174, COLORS.Purple)
	-- The timer sits inside the banner's rim (3 pixels a side) and this box over it: lines them up.
	box.Position += UDim2.fromOffset(-3, 0)
	box.Size += UDim2.fromOffset(-1, -1)
	local meter = SuperheroTheme.meter({
		name = "PityMeter",
		position = UDim2.fromScale(0.05, 0.50),
		size = UDim2.fromScale(0.90, 0.38),
		parent = box,
		fillLight = Color3.fromRGB(255, 168, 236),
		fillMain = Color3.fromRGB(224, 62, 168),
		text = "",
		zIndex = 12,
	})
	meter.setValue(0, 0)
	return box:FindFirstChild("Caption") :: TextLabel, meter
end

-- The window's gems and Infinity Gems, right of the tabs.
local function buildWallet(content: Frame): (TextLabel, Frame, TextLabel)
	local panel = SuperheroTheme.panel({
		name = "GemsBox",
		position = UDim2.fromScale(0.742, 0.002),
		size = UDim2.fromScale(0.258, 0.078),
		parent = content,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 2,
		rivets = false,
		zIndex = 6,
	})
	local function counter(name: string, image: string, x: number, width: number): (Frame, TextLabel)
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.BackgroundTransparency = 1
		holder.Position = UDim2.fromScale(x, 0)
		holder.Size = UDim2.fromScale(width, 1)
		holder.ZIndex = 7
		holder.Parent = panel.body
		local icon =
			SuperheroTheme.icon("Icon", image, UDim2.fromScale(0, 0.5), UDim2.fromScale(0.3, 0.74), holder, true)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.ZIndex = 7
		local count = SuperheroTheme.text(
			"Count",
			"0",
			COLORS.White,
			UDim2.fromScale(0.27, 0.16),
			UDim2.fromScale(0.71, 0.68),
			holder,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
		)
		return holder, count
	end
	local _, gems = counter("Gems", UiIcons.Gem, 0.03, 0.52)
	local infinityGems, infinityCount = counter("InfinityGems", UiIcons.InfinityGem, 0.57, 0.41)
	return gems, infinityGems, infinityCount
end

-- Comic-Tech Arcade first-time welcome screen for new players' 10 free recruits.
local function buildWelcome(menuLayer: Frame): (TextButton, UIScale, SuperheroTheme.ArcadeButton)
	local shade = Instance.new("TextButton")
	shade.Name = "Welcome"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.26
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.Visible = false
	shade.ZIndex = 10
	shade.Parent = menuLayer

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1 / 3, 1 / 3)
	stage.ZIndex = 11
	stage.Parent = shade

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.56, 0.68)
	holder.Active = true
	holder.ZIndex = 11
	holder.Parent = stage

	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = holder,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(26, 36, 70),
		bodyBottom = Color3.fromRGB(12, 18, 38),
		rimPixels = 4,
		rivets = true,
		halftone = true,
		zIndex = 11,
	})
	local body = panel.body

	local heroBanner = Instance.new("ImageLabel")
	heroBanner.Name = "CosmicBanner"
	heroBanner.BackgroundTransparency = 1
	heroBanner.Image = UiIcons.SummonBannerBg
	heroBanner.ResampleMode = Enum.ResamplerMode.Pixelated
	heroBanner.ScaleType = Enum.ScaleType.Crop
	heroBanner.Position = UDim2.fromScale(0.03, 0.04)
	heroBanner.Size = UDim2.fromScale(0.94, 0.28)
	heroBanner.ZIndex = 12
	heroBanner.Parent = body
	SuperheroTheme.stroke(heroBanner, COLORS.Ink, 2)

	local orb = SuperheroTheme.icon(
		"Orb",
		UiIcons.Summon,
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.24, 0.80),
		heroBanner,
		true
	)
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.ZIndex = 13

	SuperheroTheme.text(
		"Title",
		"WELCOME, HERO!",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.35),
		UDim2.fromScale(0.88, 0.11),
		body,
		{ strokeThickness = 2.4, zIndex = 12 }
	)

	SuperheroTheme.text(
		"Line1",
		"THE CITY NEEDS A SUPERHERO SQUAD!",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.47),
		UDim2.fromScale(0.88, 0.065),
		body,
		{ strokeThickness = 1.4, zIndex = 12 }
	)

	local countPill = Instance.new("Frame")
	countPill.Name = "CountPill"
	countPill.AnchorPoint = Vector2.new(0.5, 0)
	countPill.Position = UDim2.fromScale(0.5, 0.555)
	countPill.Size = UDim2.fromScale(0.68, 0.115)
	countPill.BackgroundColor3 = COLORS.Inset
	countPill.BorderSizePixel = 0
	countPill.ZIndex = 12
	countPill.Parent = body
	SuperheroTheme.corner(countPill, 4)
	SuperheroTheme.stroke(countPill, COLORS.Cyan, 2)

	SuperheroTheme.text(
		"Count",
		`{SummonConfig.FREE_RECRUITS} FREE RECRUITS`,
		COLORS.CyanLight,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		countPill,
		{ strokeThickness = 1.8, zIndex = 13 }
	)

	local line2 = SuperheroTheme.text(
		"Line2",
		`AT LEAST {SummonConfig.FREE_RECRUITS_DIFFERENT} DIFFERENT HEROES — YOUR STRONGEST {SummonConfig.FREE_RECRUITS_DIFFERENT} FORM YOUR STARTING TEAM.`,
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.685),
		UDim2.fromScale(0.84, 0.095),
		body,
		{ strokeThickness = 1.2, zIndex = 12 }
	)
	line2.TextWrapped = true

	local recruit = SuperheroTheme.arcadeButton({
		name = "Recruit",
		text = "LET'S GO!",
		position = UDim2.fromScale(0.5, 0.805),
		size = UDim2.fromScale(0.58, 0.155),
		anchor = Vector2.new(0.5, 0),
		parent = body,
		palette = TAB_ACTIVE,
		zIndex = 13,
	})

	return shade, scale, recruit
end

-- `tier`: the tier whose chance the details quote.
local function inspectHero(menu: SummonMenu, heroId: string, tier: string)
	local now = SummonOdds.now()
	local heroOdds = SummonOdds.heroOdds(tier, menu.pool, now, Passes.has(menu.view, "DoubleLuck"))
	local chance = heroOdds[heroId]
	local poolLabel = POOL_LABELS[menu.pool] or "STANDARD"
	local tierLabel = if tier == "Standard" then "" else ` {SummonConfig.BANNERS[tier].label}`
	local oddsLabel = if chance and chance > 0
		then `{poolLabel}{tierLabel} RATE • {MenuKit.percent(chance)}`
		else `{poolLabel} BANNER`
	HeroPreviewModal.open(menu.heroPreview, heroId, oddsLabel)
end

local function refresh(menu: SummonMenu)
	local now = SummonOdds.now()
	-- 2x RECRUIT LUCK: every rate the menu shows is the lucky one the server rolls with.
	local lucky = Passes.has(menu.view, "DoubleLuck")
	SummonBanners.refresh(menu.banners, menu.pool, now, menu.banner, lucky)

	local event = SummonOdds.eventState(now)
	menu.tabs.Event.setText(event.banner.title)
	for name, tab in menu.tabs do
		tab.setPalette(
			if name ~= menu.pool
				then TAB_INACTIVE
				elseif name == "Event" then EVENT_TAB_ACTIVE[event.banner.id] or TAB_ACTIVE
				else TAB_ACTIVE
		)
	end

	local view = menu.view
	local panels = menu.panels
	SummonPanels.refresh(panels, {
		pool = menu.pool,
		banner = menu.banner,
		now = now,
		lucky = lucky,
		restricted = menu.restricted,
		pity = if view then view.pity else 0,
	})
	SummonBanners.setCovered(menu.banners, panels.open ~= nil)

	local deck = menu.deck
	local banner = SummonConfig.BANNERS[menu.banner]
	local eventBlocked = menu.pool == "Event" and not event.active
	deck.luckButton.setText(`LUCK: {banner.label}  {if panels.open == "Luck" then "v" else "^"}`)
	deck.luckButton.setPalette(TIER_PALETTES[menu.banner])
	deck.oddsButton.setText(if panels.open == "Odds" then "HIDE ODDS" else "SHOW ODDS")
	deck.hint.Text = if eventBlocked
		then "THIS BANNER HAS ENDED"
		elseif panels.open == "Luck" then "PICK YOUR LUCK"
		elseif menu.autoRecruit then "AUTO ON: TAP A RECRUIT"
		else "TAP A HERO FOR DETAILS"
	deck.hint.TextColor3 = if menu.autoRecruit then COLORS.EmeraldLight else COLORS.GoldLight

	-- INFINITY isn't offered where paid random items are restricted (docs/MONETIZATION.md).
	layOutDeck(deck, menu.restricted)
	menu.infinityGems.Visible = not menu.restricted
	local infinityMythic = SummonOdds.rarityOdds(SummonConfig.INFINITY_BANNER, menu.pool, now, lucky).Mythic
	local normalMythic = SummonOdds.rarityOdds("Standard", menu.pool, now, lucky).Mythic
	deck.infinityTag.Text = if normalMythic > 0
		then `{math.round(infinityMythic / normalMythic)}X LUCK! MYTHIC {MenuKit.percent(infinityMythic)}`
		else `MYTHIC {MenuKit.percent(infinityMythic)}`

	if view == nil then
		return
	end
	menu.gems.Text = SuperheroTheme.withCommas(view.gems)
	menu.infinityCount.Text = SuperheroTheme.withCommas(view.infinityGems)

	local best = SummonOdds.pityRarity(menu.pool, now) or SummonConfig.PITY_RARITY
	menu.pityTitle.Text = `GUARANTEED {string.upper(best)}`
	if menu.pityMeter.label then
		menu.pityMeter.label.Text =
			`{SuperheroTheme.withCommas(view.pity)} / {SuperheroTheme.withCommas(SummonConfig.PITY_SUMMONS)}`
	end
	menu.pityMeter.setValue(math.clamp(view.pity / SummonConfig.PITY_SUMMONS, 0, 1), 0.3)

	for _, summon in deck.summons do
		summon.cost = summon.count * (if summon.infinity then ShopConfig.INFINITY_RECRUIT_COST else banner.cost)
		summon.price.Text = SuperheroTheme.withCommas(summon.cost)
		summon.priceShape.AspectRatio = #summon.price.Text * ARCADE_CHAR
		local hasGems = (if summon.infinity then view.infinityGems else view.gems) >= summon.cost
		local affordable = hasGems and not menu.busy and not eventBlocked
		-- An INFINITY recruit the player can't pay for yet opens the shop's Infinity Gems, so it stays lit.
		local usable = affordable
			or (summon.infinity and menu.callbacks.onGetInfinity ~= nil and not menu.busy and not eventBlocked)
		summon.usable = usable
		summon.face.Image = if usable then summon.activeSlice else SLICES.Buttons.Slate
		summon.face.ImageColor3 = if usable then Color3.fromRGB(244, 244, 250) else Color3.fromRGB(178, 182, 198)
		summon.price.TextColor3 = if eventBlocked
			then COLORS.Muted
			elseif hasGems then COLORS.White
			else COLORS.CrimsonLight
	end

	-- SKIP needs the Skip Recruit Animation pass: without it the toggle says so and points at it.
	if not Passes.has(view, "SkipReveal") then
		menu.skipToggle.setText("SKIP ANIMATION: GET THE PASS")
		menu.skipToggle.setPalette(SuperheroTheme.BUTTONS.Purple)
	else
		menu.skipToggle.setText(if menu.skipReveal then "SKIP ANIMATION: ON" else "SKIP ANIMATION: OFF")
		menu.skipToggle.setPalette(if menu.skipReveal then SKIP_ON else SKIP_OFF)
	end
	menu.autoToggle.setText(if menu.autoRecruit then "AUTO RECRUIT: ON" else "AUTO RECRUIT: OFF")
	menu.autoToggle.setPalette(if menu.autoRecruit then SKIP_ON else SKIP_OFF)

	local showWelcome = view.freeRecruits and not menu.recruiting
	if showWelcome and not menu.welcome.Visible then
		menu.welcome.Visible = true
		menu.welcomeScale.Scale = 0.92
		TweenService:Create(menu.welcomeScale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif not showWelcome then
		menu.welcome.Visible = false
	end
end

-- Opens the "Luck" or "Odds" panel over the banner, or closes them with nil.
local function showPanel(menu: SummonMenu, name: string?)
	SummonPanels.show(menu.panels, name)
	refresh(menu)
end

-- Opens the banner of `pool`.
local function setTab(menu: SummonMenu, pool: string)
	if table.find(SummonConfig.POOL_ORDER, pool) then
		menu.pool = pool
	end
	showPanel(menu, nil)
end

local function defaultPool(): string
	return if SummonOdds.eventState().active then "Event" else "Standard"
end

local function stopAnimating(menu: SummonMenu)
	if menu.animConn then
		menu.animConn:Disconnect()
		menu.animConn = nil
	end
end

local function startAnimating(menu: SummonMenu)
	stopAnimating(menu)
	menu.animStart = os.clock()
	menu.animConn = RunService.RenderStepped:Connect(function()
		if not menu.modal.shade.Visible then
			stopAnimating(menu)
			return
		end
		local elapsed = os.clock() - menu.animStart
		SummonBanners.tick(menu.banners, elapsed, SummonOdds.now())
		for _, rainbow in menu.deck.rainbows do
			rainbow.Rotation = math.sin(elapsed * 1.6) * 24
		end
	end)
end

local function open(menu: SummonMenu)
	if menu.view == nil then
		return
	end
	setTab(menu, defaultPool())
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	startAnimating(menu)
	SoundPlayer.play("ui_modal_open")
end

local function close(menu: SummonMenu)
	if not menu.modal.shade.Visible or menu.busy then
		return
	end
	stopAnimating(menu)
	HeroPreviewModal.close(menu.heroPreview)
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

-- Builds the Summon Vault modal (hidden) on menuLayer and the reveal on revealLayer (over everything).
-- Opened via SummonMenu.open from the HUD's Cosmic Portal Gate.
function SummonMenu.create(_hudLayer: Frame, menuLayer: Frame, revealLayer: Frame, callbacks: Callbacks): SummonMenu
	local modal = SuperheroTheme.modal({
		name = "Summon",
		title = "RECRUIT VAULT",
		parent = menuLayer,
		size = UDim2.fromScale(0.88, 0.84),
	})
	local content = modal.content

	local tabs: { [string]: SuperheroTheme.ArcadeButton } = {}
	for index, pool in SummonConfig.POOL_ORDER do
		tabs[pool] = SuperheroTheme.arcadeButton({
			name = `{pool}Tab`,
			text = if pool == "Event" then SummonOdds.eventBanner().title else POOL_LABELS[pool],
			position = UDim2.fromScale((index - 1) * 0.371, 0),
			size = UDim2.fromScale(0.363, 0.082),
			parent = content,
			palette = TAB_INACTIVE,
			zIndex = 6,
		})
	end
	local gems, infinityGems, infinityCount = buildWallet(content)

	-- The open banner, and everything over it.
	local page = Instance.new("Frame")
	page.Name = "RecruitPage"
	page.BackgroundTransparency = 1
	page.Position = UDim2.fromScale(0, 0.096)
	page.Size = UDim2.fromScale(1, 0.812)
	page.ZIndex = 5
	page.Parent = content

	local menu: SummonMenu
	local banners = SummonBanners.create(page, function()
		if menu then
			refresh(menu)
		end
	end, function(heroId: string)
		if menu then
			inspectHero(menu, heroId, menu.banner)
		end
	end, function(skinId: string)
		-- Not away from a recruit that's being asked for or repeated.
		if menu and not menu.busy and not menu.autoRun then
			SoundPlayer.play("ui_click")
			callbacks.onSkin(skinId)
		end
	end)
	-- The cards' gold trim around whichever banner shows, over its art.
	SuperheroTheme.cardBevel(page, SLICES.Raid.Gold, 20, 0.5)
	local pityTitle, pityMeter = buildPity(page)
	local deck = buildDeck(page)
	local panels = SummonPanels.create(page, modal.panelScale, function(tier: string)
		menu.banner = tier
		showPanel(menu, nil)
	end, function(heroId: string, tier: string)
		inspectHero(menu, heroId, tier)
	end)

	local skipToggle = SuperheroTheme.arcadeButton({
		name = "SkipReveal",
		text = "SKIP ANIMATION: OFF",
		position = UDim2.fromScale(0, 0.918),
		size = UDim2.fromScale(0.496, 0.082),
		parent = content,
		palette = SKIP_OFF,
		zIndex = 7,
	})
	local autoToggle = SuperheroTheme.arcadeButton({
		name = "AutoRecruit",
		text = "AUTO RECRUIT: OFF",
		position = UDim2.fromScale(0.504, 0.918),
		size = UDim2.fromScale(0.496, 0.082),
		parent = content,
		palette = SKIP_OFF,
		zIndex = 7,
	})

	local heroPreview = HeroPreviewModal.create(menuLayer)
	local welcome, welcomeScale, recruit = buildWelcome(menuLayer)

	menu = {
		callbacks = callbacks,
		modal = modal,
		gems = gems,
		infinityGems = infinityGems,
		infinityCount = infinityCount,
		tabs = tabs,
		pool = "Standard",
		banner = "Standard",
		banners = banners,
		panels = panels,
		pityTitle = pityTitle,
		pityMeter = pityMeter,
		deck = deck,
		skipToggle = skipToggle,
		autoToggle = autoToggle,
		heroPreview = heroPreview,
		welcome = welcome,
		welcomeScale = welcomeScale,
		revealLayer = revealLayer,
		view = nil,
		busy = false,
		recruiting = false,
		skipReveal = false,
		skipDefaulted = false,
		autoRecruit = false,
		autoRun = nil,
		held = false,
		recruitAgain = function(): boolean
			return false
		end,
		restricted = true,
		animConn = nil,
		animStart = 0,
	}
	setTab(menu, defaultPool())

	for name, tab in tabs do
		tab.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			setTab(menu, name)
		end)
	end

	local function toggles(button: SuperheroTheme.ArcadeButton, name: string)
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			showPanel(menu, if menu.panels.open == name then nil else name)
		end)
	end
	toggles(deck.luckButton, "Luck")
	toggles(deck.oddsButton, "Odds")

	local function tierOf(summon: SummonActionButton): string
		return if summon.infinity then SummonConfig.INFINITY_BANNER else menu.banner
	end
	-- Asks for `summon`'s recruit; false (with the error sound) when it can't go ahead.
	local function recruitWith(summon: SummonActionButton): boolean
		local view = menu.view
		if view == nil or menu.busy then
			return false
		end
		if menu.pool == "Event" and not SummonOdds.eventState().active then
			SoundPlayer.play("ui_error")
			refresh(menu)
			return false
		end
		local infinity = summon.infinity
		if (if infinity then view.infinityGems else view.gems) < summon.cost then
			SoundPlayer.play("ui_error")
			local getInfinity = callbacks.onGetInfinity
			if infinity and getInfinity then
				getInfinity(summon.cost)
			end
			return false
		end
		SoundPlayer.play("summon_open")
		menu.busy = true
		showPanel(menu, nil)
		local event = if menu.pool == "Event" then menu.banners.event.id else nil
		callbacks.onSummon(summon.count, tierOf(summon), menu.pool, event)
		return true
	end
	menu.recruitAgain = function(): boolean
		local run = menu.autoRun
		if run == nil then
			return false
		end
		local infinity = run.banner == SummonConfig.INFINITY_BANNER
		if infinity and menu.restricted then
			return false
		end
		-- Another event took over: the player never chose to recruit on its banner.
		if run.pool == "Event" and run.event ~= SummonOdds.eventBanner().id then
			return false
		end
		if not infinity then
			menu.banner = run.banner
		end
		setTab(menu, run.pool)
		for _, summon in deck.summons do
			if summon.count == run.count and summon.infinity == infinity then
				return recruitWith(summon)
			end
		end
		return false
	end

	for _, summon in deck.summons do
		summon.root.Activated:Connect(function()
			if recruitWith(summon) and menu.autoRecruit then
				menu.autoRun = {
					count = summon.count,
					banner = tierOf(summon),
					pool = menu.pool,
					event = if menu.pool == "Event" then SummonOdds.eventBanner().id else nil,
				}
			end
		end)
	end

	autoToggle.root.Activated:Connect(function()
		menu.autoRecruit = not menu.autoRecruit
		if not menu.autoRecruit then
			menu.autoRun = nil
		end
		SoundPlayer.play(if menu.autoRecruit then "ui_toggle_on" else "ui_toggle_off")
		refresh(menu)
	end)

	skipToggle.root.Activated:Connect(function()
		if not Passes.has(menu.view, "SkipReveal") then
			SoundPlayer.play("ui_error")
			callbacks.onOffer("SkipReveal")
			return
		end
		menu.skipReveal = not menu.skipReveal
		SoundPlayer.play(if menu.skipReveal then "ui_toggle_on" else "ui_toggle_off")
		refresh(menu)
	end)

	recruit.root.Activated:Connect(function()
		if menu.busy or menu.recruiting then
			return
		end
		SoundPlayer.play("ui_click")
		-- Keeps the welcome down from here on (refresh), unless the server refuses.
		menu.recruiting = true
		welcome.Visible = false
		callbacks.onWelcome(function()
			if menu.busy then
				return
			end
			SoundPlayer.play("summon_open")
			menu.busy = true
			callbacks.onFreeRecruits()
		end)
	end)

	modal.closeButton.root.Activated:Connect(function()
		close(menu)
	end)
	modal.shade.Activated:Connect(function()
		close(menu)
	end)

	return menu
end

function SummonMenu.open(menu: SummonMenu)
	open(menu)
end

function SummonMenu.close(menu: SummonMenu)
	close(menu)
end

function SummonMenu.isOpen(menu: SummonMenu): boolean
	return menu.modal.shade.Visible
end

-- The player's latest data from the server.
function SummonMenu.setData(menu: SummonMenu, view: PlayerView)
	menu.view = view
	-- Skip Recruit Animation: SKIP starts on the first time the pass is there.
	if not Passes.has(view, "SkipReveal") then
		menu.skipReveal = false
	elseif not menu.skipDefaulted then
		menu.skipReveal = true
		menu.skipDefaulted = true
	end
	refresh(menu)
end

-- Whether paid random items are restricted for the player (the shop's "State" from the server):
-- the INFINITY recruits show only when they aren't.
function SummonMenu.setRestricted(menu: SummonMenu, restricted: boolean)
	if menu.restricted ~= restricted then
		menu.restricted = restricted
		refresh(menu)
	end
end

-- AUTO RECRUIT's next recruit; it ends if that can't be done.
local function goOn(menu: SummonMenu)
	if menu.autoRun and not menu.recruitAgain() then
		menu.autoRun = nil
	end
end

-- The server's results for the summon asked for: reveals them.
function SummonMenu.showResults(menu: SummonMenu, results: { SummonResult })
	local recruiting = menu.recruiting
	local view = menu.view
	local auto = menu.autoRun ~= nil and not recruiting
	-- A new player's first heroes are always shown one by one, even with the pass (owner, 2026-12-22).
	local canSkip = not recruiting and Passes.has(view, "SkipReveal")
	SummonReveal.play(menu.revealLayer, results, {
		skip = menu.skipReveal and canSkip,
		canSkip = canSkip,
		-- Nor do they open with something to buy.
		skipPass = if recruiting
			then nil
			else {
				owned = function()
					return Passes.has(menu.view, "SkipReveal")
				end,
				buy = function()
					menu.callbacks.onBuyPass("SkipReveal")
				end,
			},
		auto = auto,
		onCancelAuto = function()
			menu.autoRun = nil
		end,
		title = if recruiting then "YOUR FIRST RECRUITS" else "RECRUIT RESULTS",
		team = if recruiting and view then view.team else nil,
		beforeCollect = if recruiting then menu.callbacks.beforeFirstFight else nil,
		onCinematicShown = menu.callbacks.onCinematicShown,
	}, function()
		menu.busy = false
		menu.recruiting = false
		refresh(menu)
		if recruiting then
			menu.callbacks.onRecruited()
		end
		-- AUTO RECRUIT: the same recruit again, until it's cancelled or can't be paid for.
		if auto and menu.autoRun then
			local holdAuto = menu.callbacks.holdAuto
			if holdAuto and holdAuto() then
				menu.held = true
			else
				goOn(menu)
			end
		end
	end)
end

-- A hero bought in the shop comes in like a recruited one, over whatever is open. `grade`: what they reached
-- if the player had them. Not during a recruit, whose own reveal comes; the shop's message does then.
function SummonMenu.showBought(menu: SummonMenu, heroId: string, grade: number)
	if menu.busy or menu.recruiting then
		return
	end
	menu.busy = true
	local result: SummonResult =
		{ heroId = heroId, outcome = if grade > 0 then "Grade" else "New", grade = grade, pity = false }
	SummonReveal.play(
		menu.revealLayer,
		{ result },
		{ skip = false, canSkip = true, title = "YOUR NEW HERO" },
		function()
			menu.busy = false
			refresh(menu)
		end
	)
end

-- AUTO RECRUIT goes on after a hold (Callbacks.holdAuto): the player is back.
function SummonMenu.release(menu: SummonMenu)
	if menu.held then
		menu.held = false
		goOn(menu)
	end
end

-- AUTO RECRUIT as it was before an idle rejoin: opens the menu and repeats `run`, if it can still be
-- paid for. Returns whether it does.
function SummonMenu.resumeAuto(menu: SummonMenu, run: AutoRun): boolean
	local view = menu.view
	local banner = SummonConfig.BANNERS[run.banner]
	if view == nil or banner == nil or menu.busy or view.gems < banner.cost * run.count then
		return false
	end
	open(menu)
	setTab(menu, run.pool)
	menu.autoRecruit = true
	menu.autoRun = run
	goOn(menu)
	return menu.autoRun ~= nil
end

-- What AUTO RECRUIT repeats (nil while it isn't running), and whether a recruit is being asked for
-- or revealed.
function SummonMenu.autoState(menu: SummonMenu): (AutoRun?, boolean)
	return menu.autoRun, menu.busy
end

-- The server turned the summon down (not enough gems, say): the buttons work again.
function SummonMenu.refused(menu: SummonMenu)
	SoundPlayer.play("ui_error")
	menu.autoRun = nil
	menu.busy = false
	if menu.recruiting then
		menu.recruiting = false
	end
	refresh(menu)
end

return SummonMenu
