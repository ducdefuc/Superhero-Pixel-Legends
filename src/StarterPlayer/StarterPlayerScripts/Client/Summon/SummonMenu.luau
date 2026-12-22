--!strict
-- The Comic-Tech Arcade Recruit Vault modal, opened from the HUD's Cosmic Portal Gate.
-- The battle keeps running live behind it. Four tabs:
-- - LIMITED: 2-week dual-Mythic banner (Thunder Hero vs Hellene, 50/50 when Mythic hits;
--   excluded from all other banners until the 2-week timer ends).
-- - FEATURED: Rotating Featured Mythic banner (new Mythic every 20 minutes, never twice in a row,
--   NEXT UP preview + countdown, 50/50 between featured Mythic and another eligible Mythic).
-- - STANDARD: Cosmic Recruit banner with dynamic animated V-formation trio & live tier drop-rate
--   chips (equal odds per rarity, excluding active event-exclusive heroes).
-- - DROP RATES: Live hero-by-hero odds for the selected banner & Normal/Gold/Diamond tier, plus
--   the Vault Rules dossier.
-- Normal / Gold / Diamond tier buttons sit cleanly above the x1 / x10 / x50 recruit deck and apply
-- across all three recruit tabs, sharing one 5,000 Mythic pity gauge. A fourth, INFINITY, offers x1 and x10
-- paid in Infinity Gems (docs/MONETIZATION.md), shown only where paid random items aren't restricted.
-- A brand-new player first receives the Comic-Tech Welcome Recruit screen for their free team.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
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
local SummonReveal = require(script.Parent.SummonReveal)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type SummonResult = SummonTypes.SummonResult

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local BTN_SLICE_CENTER = Rect.new(21, 18, 51, 51)

-- The DROP RATES list row height as a share of the list's width.
local ROW_HEIGHT = 0.088
-- A star's width in a DROP RATES header, as a share of its star box.
local STAR_WIDTH = 0.15

local TAB_ACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}

local EVENT_TAB_ACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.CrimsonLight,
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Crimson,
}

local TAB_INACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.CobaltLight,
	mid = COLORS.Cobalt,
	deep = COLORS.CobaltDeep,
	text = COLORS.OffWhite,
	slice = SLICES.Buttons.Cobalt,
}

local TIER_PALETTES: { [string]: SuperheroTheme.ButtonPalette } = {
	Standard = {
		top = COLORS.CyanLight,
		mid = COLORS.Cyan,
		deep = COLORS.CyanDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Cyan,
	},
	Gold = {
		top = COLORS.GoldLight,
		mid = COLORS.Gold,
		deep = COLORS.GoldDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Gold,
	},
	Diamond = {
		top = COLORS.PurpleLight,
		mid = COLORS.Purple,
		deep = COLORS.PurpleDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Purple,
	},
	-- Paid in Infinity Gems: deep blue under the rainbow label.
	Infinity = {
		top = COLORS.CobaltLight,
		mid = COLORS.Cobalt,
		deep = COLORS.CobaltDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Cobalt,
	},
}

-- Infinity Gems' rainbow (the HUD counter's and the shop's).
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 120)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 170, 64)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 236, 92)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 240, 120)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(80, 220, 255)),
	ColorSequenceKeypoint.new(0.84, Color3.fromRGB(120, 140, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 92, 120)),
})

local TIER_INACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.OffWhite,
	slice = SLICES.Buttons.Slate,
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
	Featured = "FEATURED",
	Standard = "STANDARD",
}

export type Callbacks = {
	onSummon: (count: number, banner: string, pool: string) -> (),
	onFreeRecruits: () -> (),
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
	-- AUTO RECRUIT is about to recruit again: true to wait instead, until SummonMenu.release (an
	-- idle player is about to be rejoined).
	holdAuto: (() -> boolean)?,
}

type SummonActionButton = {
	root: TextButton,
	face: ImageLabel,
	label: TextLabel,
	-- The label's rainbow, on for the INFINITY tier.
	rainbow: UIGradient,
	tray: Frame,
	gemIcon: ImageLabel,
	price: TextLabel,
	count: number,
	cost: number,
	activeSlice: string,
	affordable: boolean,
	-- Restore these dimensions when leaving the two-button Infinity tier.
	home: UDim2,
	homeSize: UDim2,
}

type OddsView = {
	title: TextLabel,
	list: ScrollingFrame,
	rows: { Frame },
	layout: () -> (),
	lastKey: string,
}

export type SummonMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	gems: TextLabel,
	tabs: { [string]: SuperheroTheme.ArcadeButton },
	recruitPage: Frame,
	oddsPage: Frame,
	-- Active top tab ("Event", "Featured", "Standard", or "AllHeroes") and last-selected summon pool.
	activeTab: string,
	pool: string,
	-- Selected summon tier ("Standard" = Normal, "Gold", "Diamond") and its selector buttons.
	banner: string,
	bannerButtons: { [string]: SuperheroTheme.ArcadeButton },
	tierRateLabel: TextLabel,
	tierPityLabel: TextLabel,
	banners: SummonBanners.BannerDeck,
	pityText: TextLabel,
	pityCounter: TextLabel,
	pityMeter: SuperheroTheme.Meter,
	summonButtons: { SummonActionButton },
	skipToggle: SuperheroTheme.ArcadeButton,
	autoToggle: SuperheroTheme.ArcadeButton,
	oddsView: OddsView,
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
	-- The recruit AUTO RECRUIT repeats (its count, tier and pool), nil while it isn't running.
	autoRun: { count: number, banner: string, pool: string }?,
	-- AUTO RECRUIT waits between two recruits (Callbacks.holdAuto).
	held: boolean,
	-- Asks for autoRun's recruit again; false when it can't (no gems, the event ended).
	recruitAgain: () -> boolean,
	-- Paid random items are restricted for the player (PolicyService, via the shop's "State"), so
	-- the INFINITY tier is hidden. True until the server says otherwise.
	restricted: boolean,
	animConn: RBXScriptConnection?,
	animStart: number,
}

local SummonMenu = {}

-- Builds a chunky 16-bit 9-slice RECRUIT x1 / x10 / x50 button with title + recessed Gem price pill.
local function buildSummonButton(
	parent: Frame,
	count: number,
	cost: number,
	pos: UDim2,
	size: UDim2,
	activeSlice: string
): SummonActionButton
	local root = Instance.new("TextButton")
	root.Name = `Summon{count}`
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Position = pos
	root.Size = size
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

	local label = SuperheroTheme.text(
		"Text",
		`RECRUIT x{count}`,
		COLORS.White,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.40),
		face,
		{ strokeThickness = 2.4, zIndex = 4 }
	)
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = RAINBOW
	rainbow.Enabled = false
	rainbow.Parent = label

	local priceTray = Instance.new("Frame")
	priceTray.Name = "PriceTray"
	priceTray.AnchorPoint = Vector2.new(0.5, 0)
	priceTray.Position = UDim2.fromScale(0.5, 0.51)
	priceTray.Size = UDim2.fromScale(0.62, 0.32)
	priceTray.BackgroundColor3 = COLORS.Ink
	priceTray.BackgroundTransparency = 0.34
	priceTray.BorderSizePixel = 0
	priceTray.ZIndex = 4
	priceTray.Parent = face
	SuperheroTheme.corner(priceTray, 3)

	local gemIcon = SuperheroTheme.icon(
		"Gem",
		UiIcons.Gem,
		UDim2.fromScale(0.08, 0.5),
		UDim2.fromScale(0.24, 0.80),
		priceTray,
		true
	)
	gemIcon.AnchorPoint = Vector2.new(0, 0.5)
	gemIcon.ZIndex = 5

	local price = SuperheroTheme.text(
		"Price",
		SuperheroTheme.withCommas(cost),
		COLORS.White,
		UDim2.fromScale(0.32, 0.08),
		UDim2.fromScale(0.62, 0.84),
		priceTray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 5 }
	)

	local button: SummonActionButton = {
		root = root,
		face = face,
		label = label,
		rainbow = rainbow,
		tray = priceTray,
		gemIcon = gemIcon,
		price = price,
		count = count,
		cost = cost,
		activeSlice = activeSlice,
		affordable = false,
		home = pos,
		homeSize = size,
	}

	root.MouseEnter:Connect(function()
		if button.affordable then
			face.ImageColor3 = COLORS.White
		end
	end)
	root.MouseLeave:Connect(function()
		face.ImageColor3 = if button.affordable then Color3.fromRGB(244, 244, 250) else Color3.fromRGB(178, 182, 198)
		face.Position = UDim2.fromOffset(0, 0)
	end)
	root.MouseButton1Down:Connect(function()
		if button.affordable then
			face.Position = UDim2.fromOffset(0, 2)
		end
	end)
	root.MouseButton1Up:Connect(function()
		face.Position = UDim2.fromOffset(0, 0)
	end)

	return button
end

-- Builds the shared Recruit page: oversized showcase host + sleek pity gauge + tier selector
-- (Normal / Gold / Diamond + live Mythic % & pity boost) + flush x1 / x10 / x50 + Skip deck.
local function buildRecruitPage(
	page: Frame,
	onRotationChanged: () -> (),
	onInspectHero: (heroId: string) -> ()
): (SummonBanners.BannerDeck, TextLabel, TextLabel, SuperheroTheme.Meter, {
	[string]: SuperheroTheme.ArcadeButton,
}, TextLabel, TextLabel, { SummonActionButton }, SuperheroTheme.ArcadeButton)
	-- 1. Dynamic Banner Showcase container (expanded for dramatic hero framing)
	local showcaseHost = Instance.new("Frame")
	showcaseHost.Name = "ShowcaseHost"
	showcaseHost.BackgroundTransparency = 1
	showcaseHost.Position = UDim2.fromScale(0, 0)
	showcaseHost.Size = UDim2.fromScale(1, 0.618)
	showcaseHost.ZIndex = 5
	showcaseHost.Parent = page

	local banners = SummonBanners.create(showcaseHost, onRotationChanged, onInspectHero)
	-- The cards' gold trim around whichever banner shows, over its art.
	SuperheroTheme.cardBevel(showcaseHost, SLICES.Raid.Gold, 20, 0.5)

	-- 2. Sleek Shared Mythic Pity Bar (minimal text, wide super-meter)
	local pityPanel = SuperheroTheme.panel({
		name = "PityStrip",
		position = UDim2.fromScale(0, 0.628),
		size = UDim2.fromScale(1, 0.068),
		parent = page,
		rimLight = COLORS.PurpleLight,
		rimMid = COLORS.Purple,
		rimDeep = COLORS.PurpleDeep,
		bodyTop = Color3.fromRGB(28, 22, 62),
		bodyBottom = Color3.fromRGB(14, 14, 38),
		rimPixels = 2,
		rivets = false,
		zIndex = 6,
	})
	local pityBody = pityPanel.body

	local sparkIcon = SuperheroTheme.icon(
		"PityIcon",
		UiIcons.Spark,
		UDim2.fromScale(0.010, 0.5),
		UDim2.fromScale(0.036, 0.76),
		pityBody,
		true
	)
	sparkIcon.AnchorPoint = Vector2.new(0, 0.5)
	sparkIcon.ZIndex = 7

	local pityText = SuperheroTheme.text(
		"Text",
		"MYTHIC PITY",
		COLORS.White,
		UDim2.fromScale(0.048, 0.14),
		UDim2.fromScale(0.165, 0.72),
		pityBody,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)

	local pityMeter = SuperheroTheme.meter({
		name = "PityMeter",
		position = UDim2.fromScale(0.220, 0.22),
		size = UDim2.fromScale(0.585, 0.56),
		parent = pityBody,
		fillLight = Color3.fromRGB(255, 168, 236),
		fillMain = Color3.fromRGB(224, 62, 168),
		zIndex = 7,
	})
	pityMeter.setValue(0, 0)

	local pityCounter = SuperheroTheme.text(
		"Counter",
		`0 / {SuperheroTheme.withCommas(SummonConfig.PITY_SUMMONS)}`,
		COLORS.PurpleLight,
		UDim2.fromScale(0.818, 0.14),
		UDim2.fromScale(0.170, 0.72),
		pityBody,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)

	-- 3. Clean Tier Selector Strip: NORMAL / GOLD / DIAMOND + compact Mythic % & Pity pills
	local tierBar = Instance.new("Frame")
	tierBar.Name = "TierBar"
	tierBar.Position = UDim2.fromScale(0, 0.706)
	tierBar.Size = UDim2.fromScale(1, 0.074)
	tierBar.BackgroundColor3 = COLORS.Inset
	tierBar.BackgroundTransparency = 0.16
	tierBar.BorderSizePixel = 0
	tierBar.ZIndex = 6
	tierBar.Parent = page
	SuperheroTheme.corner(tierBar, 4)
	SuperheroTheme.stroke(tierBar, COLORS.SteelDeep, 1.6)
	SuperheroTheme.cardBevel(tierBar, SLICES.Raid.Steel, 7, 0.3)

	SuperheroTheme.text(
		"TierLabel",
		"TIER",
		COLORS.GoldLight,
		UDim2.fromScale(0.012, 0.16),
		UDim2.fromScale(0.056, 0.68),
		tierBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)

	local bannerButtons: { [string]: SuperheroTheme.ArcadeButton } = {}
	for index, name in SummonConfig.BANNER_ORDER do
		local button = SuperheroTheme.arcadeButton({
			name = `{name}Tier`,
			text = SummonConfig.BANNERS[name].label,
			position = UDim2.fromScale(0.074 + (index - 1) * 0.121, 0.10),
			size = UDim2.fromScale(0.115, 0.80),
			parent = tierBar,
			palette = if name == "Standard" then TIER_PALETTES[name] else TIER_INACTIVE,
			zIndex = 7,
		})
		if name == SummonConfig.INFINITY_BANNER then
			local rainbow = Instance.new("UIGradient")
			rainbow.Color = RAINBOW
			rainbow.Parent = button.label
			-- Hidden until the server says paid random items aren't restricted for the player.
			button.root.Visible = false
		end
		bannerButtons[name] = button
	end

	local ratePill = Instance.new("Frame")
	ratePill.Name = "MythicRatePill"
	ratePill.Position = UDim2.fromScale(0.562, 0.12)
	ratePill.Size = UDim2.fromScale(0.252, 0.76)
	ratePill.BackgroundColor3 = COLORS.Ink
	ratePill.BackgroundTransparency = 0.24
	ratePill.BorderSizePixel = 0
	ratePill.ZIndex = 7
	ratePill.Parent = tierBar
	SuperheroTheme.corner(ratePill, 3)
	SuperheroTheme.stroke(ratePill, COLORS.Rarity.Mythic, 1.4)

	local tierRateLabel = SuperheroTheme.text(
		"Rate",
		"MYTHIC 0.02%",
		COLORS.Rarity.Mythic:Lerp(COLORS.White, 0.35),
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		ratePill,
		{ strokeThickness = 1.4, zIndex = 8 }
	)

	local pityPill = Instance.new("Frame")
	pityPill.Name = "PityBoostPill"
	pityPill.Position = UDim2.fromScale(0.824, 0.12)
	pityPill.Size = UDim2.fromScale(0.166, 0.76)
	pityPill.BackgroundColor3 = COLORS.Ink
	pityPill.BackgroundTransparency = 0.24
	pityPill.BorderSizePixel = 0
	pityPill.ZIndex = 7
	pityPill.Parent = tierBar
	SuperheroTheme.corner(pityPill, 3)
	SuperheroTheme.stroke(pityPill, COLORS.PurpleLight, 1.4)

	local tierPityLabel = SuperheroTheme.text(
		"Boost",
		"+1 PITY",
		COLORS.PurpleLight,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		pityPill,
		{ strokeThickness = 1.4, zIndex = 8 }
	)

	-- 4. Flush Bottom Summon Action Deck (RECRUIT x1, x10, x50 + full-height SKIP toggle)
	local buttons: { SummonActionButton } = {}
	table.insert(
		buttons,
		buildSummonButton(
			page,
			1,
			SummonConfig.COST_ONE,
			UDim2.fromScale(0.0, 0.792),
			UDim2.fromScale(0.236, 0.204),
			SLICES.Buttons.Cyan
		)
	)
	table.insert(
		buttons,
		buildSummonButton(
			page,
			10,
			SummonConfig.COST_TEN,
			UDim2.fromScale(0.248, 0.792),
			UDim2.fromScale(0.238, 0.204),
			SLICES.Buttons.Gold
		)
	)
	table.insert(
		buttons,
		buildSummonButton(
			page,
			50,
			SummonConfig.COST_FIFTY,
			UDim2.fromScale(0.498, 0.792),
			UDim2.fromScale(0.238, 0.204),
			SLICES.Buttons.Gold
		)
	)

	-- The last column is split: SKIP on top, AUTO RECRUIT under it.
	local skipToggle = SuperheroTheme.arcadeButton({
		name = "SkipReveal",
		text = "SKIP: OFF",
		position = UDim2.fromScale(0.748, 0.792),
		size = UDim2.fromScale(0.252, 0.098),
		parent = page,
		palette = SKIP_OFF,
		zIndex = 7,
	})
	local autoToggle = SuperheroTheme.arcadeButton({
		name = "AutoRecruit",
		text = "AUTO RECRUIT: OFF",
		position = UDim2.fromScale(0.748, 0.898),
		size = UDim2.fromScale(0.252, 0.098),
		parent = page,
		palette = SKIP_OFF,
		zIndex = 7,
	})

	return banners,
		pityText,
		pityCounter,
		pityMeter,
		bannerButtons,
		tierRateLabel,
		tierPityLabel,
		buttons,
		skipToggle,
		autoToggle
end

-- Builds the DROP RATES tab left column (rebuilt dynamically for the selected pool, tier, and rotation).
local function buildOddsView(page: Frame, panelScale: UIScale): OddsView
	local listPanel = SuperheroTheme.panel({
		name = "OddsPanel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.585, 1),
		parent = page,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 3,
		rivets = false,
		zIndex = 5,
	})

	local headerBar = Instance.new("Frame")
	headerBar.Name = "OddsContext"
	headerBar.Position = UDim2.fromScale(0.015, 0.014)
	headerBar.Size = UDim2.fromScale(0.970, 0.068)
	headerBar.BackgroundColor3 = COLORS.PlateTop
	headerBar.BackgroundTransparency = 0.10
	headerBar.BorderSizePixel = 0
	headerBar.ZIndex = 7
	headerBar.Parent = listPanel.body
	SuperheroTheme.corner(headerBar, 3)
	SuperheroTheme.stroke(headerBar, COLORS.Gold, 1.4)

	local title = SuperheroTheme.text(
		"Title",
		"SHOWING: STANDARD • NORMAL TIER",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.12),
		UDim2.fromScale(0.94, 0.76),
		headerBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Odds"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.012, 0.094)
	list.Size = UDim2.fromScale(0.976, 0.892)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 7
	list.ScrollBarImageColor3 = COLORS.Gold
	list.ZIndex = 6
	list.Parent = listPanel.body

	local rows: { Frame } = {}

	local function layout()
		local scale = math.max(panelScale.Scale, 0.01)
		local width = (list.AbsoluteSize.X - list.ScrollBarThickness - 4) / scale
		if width <= 0 then
			return
		end
		local height = math.max(26, width * ROW_HEIGHT)
		local gap = math.max(3, math.floor(height * 0.10))
		for index, made in rows do
			made.Position = UDim2.fromOffset(0, (index - 1) * (height + gap))
			made.Size = UDim2.fromOffset(width, height)
		end
		list.CanvasSize = UDim2.fromOffset(0, #rows * (height + gap))
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	return {
		title = title,
		list = list,
		rows = rows,
		layout = layout,
		lastKey = "",
	}
end

local function rebuildOddsList(
	oddsView: OddsView,
	pool: string,
	tier: string,
	now: number,
	lucky: boolean,
	onInspectHero: (heroId: string) -> ()
)
	local ev = SummonOdds.eventState(now)
	local feat = SummonOdds.featuredState(now)
	local featId = if pool == "Featured" then (feat.current or "") else ""
	local key = `{pool}:{tier}:{if ev.active then "1" else "0"}:{featId}:{if lucky then "L" else ""}`
	if oddsView.lastKey == key then
		return
	end
	oddsView.lastKey = key

	for _, row in oddsView.rows do
		row:Destroy()
	end
	table.clear(oddsView.rows)

	local tierLabel = if SummonConfig.BANNERS[tier] then SummonConfig.BANNERS[tier].label else "NORMAL"
	local poolLabel = POOL_LABELS[pool] or "STANDARD"
	oddsView.title.Text = `SHOWING: {poolLabel} BANNER • {tierLabel} TIER{if lucky then " • 2X LUCK" else ""}`

	local rarityOdds = SummonOdds.rarityOdds(tier, pool, now, lucky)
	local heroOdds = SummonOdds.heroOdds(tier, pool, now, lucky)
	local byRarity = SummonOdds.heroesByRarity(pool, now)
	local excluded = SummonOdds.eventExcluded(now)

	local function makeRow(name: string, color: Color3, alpha: number): Frame
		local made = Instance.new("Frame")
		made.Name = name
		made.BackgroundColor3 = color
		made.BackgroundTransparency = alpha
		made.BorderSizePixel = 0
		made.ZIndex = 7
		made.Parent = oddsView.list
		table.insert(oddsView.rows, made)
		return made
	end

	for index = #SummonConfig.RARITY_ORDER, 1, -1 do
		local rarity = SummonConfig.RARITY_ORDER[index]
		local color = COLORS.Rarity[rarity] or COLORS.White
		local isDual = rarity == "Secret" or rarity == "Divine"
		local headerAccent = if rarity == "Divine"
			then Color3.fromRGB(255, 224, 88)
			elseif rarity == "Secret" then Color3.fromRGB(212, 84, 255)
			else color
		local header = makeRow(rarity, if isDual then COLORS.White else COLORS.PlateTop, 0.05)
		SuperheroTheme.stroke(header, headerAccent, if isDual then 1.8 else 1.5)
		SuperheroTheme.rarityTrim(SuperheroTheme.cardBevel(header, SLICES.Raid.Steel, 8, 0.25), rarity)
		if rarity == "Secret" then
			local hg = Instance.new("UIGradient")
			hg.Rotation = 10
			hg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 5, 18)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(28, 10, 52)),
				ColorSequenceKeypoint.new(0.82, Color3.fromRGB(132, 26, 212)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(186, 54, 255)),
			})
			hg.Parent = header
		elseif rarity == "Divine" then
			local hg = Instance.new("UIGradient")
			hg.Rotation = 10
			hg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(218, 158, 22)),
				ColorSequenceKeypoint.new(0.36, Color3.fromRGB(142, 98, 20)),
				ColorSequenceKeypoint.new(0.60, Color3.fromRGB(24, 108, 224)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(52, 204, 255)),
			})
			hg.Parent = header
		end

		local headerStripe = Instance.new("Frame")
		headerStripe.Name = "Stripe"
		headerStripe.BackgroundColor3 = if isDual then COLORS.White else headerAccent
		if rarity == "Secret" then
			SuperheroTheme.gradient(headerStripe, Color3.fromRGB(224, 72, 255), Color3.fromRGB(8, 4, 14), 90)
		elseif rarity == "Divine" then
			SuperheroTheme.gradient(headerStripe, Color3.fromRGB(255, 228, 86), Color3.fromRGB(48, 208, 255), 90)
		end
		headerStripe.BorderSizePixel = 0
		headerStripe.Size = UDim2.new(0, 4, 1, 0)
		headerStripe.ZIndex = 8
		headerStripe.Parent = header

		local starCount = HeroStats.STARS[rarity] or 0
		local starsBox = Instance.new("Frame")
		starsBox.Name = "Stars"
		starsBox.BackgroundTransparency = 1
		starsBox.Position = UDim2.fromScale(0.025, 0.16)
		starsBox.Size = UDim2.fromScale(0.24, 0.68)
		starsBox.ZIndex = 8
		starsBox.Parent = header

		local starsLayout = Instance.new("UIListLayout")
		starsLayout.FillDirection = Enum.FillDirection.Horizontal
		starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		starsLayout.Padding = UDim.new(0, 2)
		starsLayout.Parent = starsBox

		for sIdx = 1, starCount do
			local star = SuperheroTheme.icon(
				`Star{sIdx}`,
				UiIcons.Star,
				UDim2.new(),
				UDim2.fromScale(STAR_WIDTH, 0.90),
				starsBox,
				true
			)
			MenuKit.configureStar(star, rarity, STAR_WIDTH)
			star.ZIndex = 9
		end

		local headerTextColor = if rarity == "Divine"
			then Color3.fromRGB(255, 246, 186)
			elseif rarity == "Secret" then Color3.fromRGB(242, 188, 255)
			else color

		local rarityTitle = string.upper(rarity)
		if rarity == SummonConfig.PITY_RARITY then
			if pool == "Event" then
				rarityTitle = "MYTHIC (50/50 SPLIT)"
			elseif pool == "Featured" then
				rarityTitle = "MYTHIC (50/50 FEATURED)"
			end
		end

		SuperheroTheme.text(
			"Rarity",
			rarityTitle,
			headerTextColor,
			UDim2.fromScale(0.27, 0.14),
			UDim2.fromScale(0.45, 0.72),
			header,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
		)

		SuperheroTheme.text(
			"Chance",
			MenuKit.percent(rarityOdds[rarity] or 0),
			headerTextColor,
			UDim2.fromScale(0.73, 0.14),
			UDim2.fromScale(0.24, 0.72),
			header,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 8 }
		)

		local heroes = table.clone(byRarity[rarity] or {})
		table.sort(heroes, function(a: string, b: string): boolean
			if pool == "Featured" and rarity == SummonConfig.PITY_RARITY then
				if a == featId then
					return true
				elseif b == featId then
					return false
				end
			end
			return HeroDefinitions[a].name < HeroDefinitions[b].name
		end)

		if #heroes == 0 then
			local empty = makeRow(`{rarity}Empty`, COLORS.NavyBottom, 0.25)
			SuperheroTheme.text(
				"Text",
				`NO {string.upper(rarity)} HEROES YET — {MenuKit.percent(SummonConfig.ODDS[rarity])} SHARED TO OTHERS`,
				COLORS.Muted,
				UDim2.fromScale(0.04, 0.18),
				UDim2.fromScale(0.92, 0.64),
				empty,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
			)
		end

		for hIdx, heroId in heroes do
			local isFeatured = pool == "Featured" and rarity == SummonConfig.PITY_RARITY and heroId == featId
			local isEventHero = pool == "Event" and rarity == SummonConfig.PITY_RARITY
			local rowColor = if isFeatured
				then Color3.fromRGB(58, 42, 24)
				elseif hIdx % 2 == 0 then COLORS.PlateBottom
				else COLORS.NavyBottom
			local heroRow = makeRow(heroId, rowColor, if isFeatured then 0.08 else 0.18)
			if isFeatured or isEventHero then
				SuperheroTheme.stroke(heroRow, COLORS.Gold, 1.3)
			end

			local accent = Instance.new("Frame")
			accent.Name = "Accent"
			accent.BackgroundColor3 = if isFeatured or isEventHero then COLORS.Gold else color
			accent.BackgroundTransparency = if isFeatured or isEventHero then 0 else 0.25
			accent.BorderSizePixel = 0
			accent.Size = UDim2.new(0, 3, 1, 0)
			accent.ZIndex = 8
			accent.Parent = heroRow

			local icon =
				MenuKit.portrait("Icon", UDim2.fromScale(0.03, 0.08), UDim2.fromScale(0.11, 0.84), heroRow, true)
			icon.ZIndex = 8
			MenuKit.showArt(icon, heroId, true, false)

			local definition = HeroDefinitions[heroId]
			local displayName = string.upper(definition.name)
			if isFeatured or isEventHero then
				displayName ..= " ★ 50%"
			end
			SuperheroTheme.text(
				"HeroName",
				displayName,
				if isFeatured or isEventHero then COLORS.GoldLight else COLORS.White,
				UDim2.fromScale(0.145, 0.18),
				UDim2.fromScale(0.41, 0.64),
				heroRow,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
			)

			local roleIcon = SuperheroTheme.icon(
				"RoleIcon",
				UiIcons.Roles[definition.role] or UiIcons.Roles.Tank,
				UDim2.fromScale(0.56, 0.5),
				UDim2.fromScale(0.058, 0.60),
				heroRow,
				true
			)
			roleIcon.AnchorPoint = Vector2.new(0, 0.5)
			roleIcon.ZIndex = 8

			SuperheroTheme.text(
				"Role",
				string.upper(definition.role),
				COLORS.Muted,
				UDim2.fromScale(0.625, 0.26),
				UDim2.fromScale(0.14, 0.48),
				heroRow,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 8 }
			)

			SuperheroTheme.text(
				"Chance",
				MenuKit.percent(heroOdds[heroId] or 0),
				if isFeatured or isEventHero then COLORS.GoldLight else COLORS.OffWhite,
				UDim2.fromScale(0.77, 0.18),
				UDim2.fromScale(0.20, 0.64),
				heroRow,
				{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
			)

			local hit = Instance.new("TextButton")
			hit.Name = "InspectHit"
			hit.Text = ""
			hit.AutoButtonColor = false
			hit.BackgroundTransparency = 1
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 9
			hit.Parent = heroRow
			local baseAlpha = heroRow.BackgroundTransparency
			hit.MouseEnter:Connect(function()
				heroRow.BackgroundTransparency = math.max(0, baseAlpha - 0.10)
			end)
			hit.MouseLeave:Connect(function()
				heroRow.BackgroundTransparency = baseAlpha
			end)
			hit.Activated:Connect(function()
				onInspectHero(heroId)
			end)
		end

		if rarity == SummonConfig.PITY_RARITY and pool ~= "Event" and next(excluded) ~= nil then
			local names = {}
			for _, exId in ev.heroes do
				local def = HeroDefinitions[exId]
				if def then
					table.insert(names, string.upper(def.name))
				end
			end
			local noteRow = makeRow("EventExclusiveNote", COLORS.Inset, 0.10)
			SuperheroTheme.text(
				"Text",
				`{table.concat(names, " & ")}: LIMITED BANNER EXCLUSIVE UNTIL TIMER ENDS`,
				COLORS.CrimsonLight,
				UDim2.fromScale(0.03, 0.18),
				UDim2.fromScale(0.94, 0.64),
				noteRow,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
			)
		end
	end

	oddsView.layout()
end

-- Builds the DROP RATES tab right column: structured Comic-Tech Vault Rules dossier.
local function buildRules(page: Frame)
	local panel = SuperheroTheme.panel({
		name = "RulesPanel",
		position = UDim2.fromScale(0.602, 0),
		size = UDim2.fromScale(0.398, 1),
		parent = page,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(26, 36, 70),
		bodyBottom = Color3.fromRGB(13, 19, 40),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local box = panel.body

	local header = Instance.new("Frame")
	header.Name = "RulesTag"
	header.Position = UDim2.fromScale(0.04, 0.03)
	header.Size = UDim2.fromScale(0.46, 0.075)
	header.BackgroundColor3 = COLORS.White
	header.BorderSizePixel = 0
	header.ZIndex = 6
	header.Parent = box
	SuperheroTheme.corner(header, 3)
	SuperheroTheme.gradient(header, COLORS.CrimsonLight, COLORS.CrimsonDeep, 90)
	SuperheroTheme.stroke(header, COLORS.Ink, 1.5)

	SuperheroTheme.text(
		"Title",
		"VAULT RULES",
		COLORS.White,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		header,
		{ strokeThickness = 1.5, zIndex = 7 }
	)

	local cards = {
		{
			title = "LIMITED BANNER",
			color = COLORS.CrimsonLight,
			body = "50/50 THUNDER HERO OR HELLENE • 2-WEEK EXCLUSIVE",
		},
		{
			title = "FEATURED ROTATION",
			color = COLORS.GoldLight,
			body = "NEW MYTHIC EVERY 20M • 50% CHANCE ON MYTHIC",
		},
		{
			title = "SHARED PITY",
			color = Color3.fromRGB(255, 148, 224),
			body = `{SuperheroTheme.withCommas(SummonConfig.PITY_SUMMONS)} ACROSS ALL BANNERS • +1 / +15 / +75 PER TIER`,
		},
		{
			title = "SECRET & DIVINE",
			color = COLORS.CyanLight,
			body = "EVERY COPY GOES TO BAG > HEROES. USE TO UNLOCK OR GRADE UP.",
		},
		{
			title = "OTHER DUPLICATES",
			color = COLORS.EmeraldLight,
			body = `+1 GRADE (+{math.round(HeroStats.GRADE_BONUS.Mythic * 100)}-{math.round(
				HeroStats.GRADE_BONUS.Rare * 100
			)}% STATS, MAX +{SummonConfig.MAX_GRADE}) • MAXED MYTHIC: +1 MYTHIC TOKEN`,
		},
	}

	local y = 0.128
	local cardGap = 0.014
	local cardH = (0.974 - y - (#cards - 1) * cardGap) / #cards
	for idx, entry in cards do
		local card = Instance.new("Frame")
		card.Name = `Rule{idx}`
		card.Position = UDim2.fromScale(0.04, y)
		card.Size = UDim2.fromScale(0.92, cardH)
		card.BackgroundColor3 = COLORS.Inset
		card.BackgroundTransparency = 0.14
		card.BorderSizePixel = 0
		card.ZIndex = 6
		card.Parent = box
		SuperheroTheme.corner(card, 3)
		SuperheroTheme.stroke(card, COLORS.SteelDeep, 1.5)
		SuperheroTheme.cardBevel(card, SLICES.Raid.Steel, 7, 0.3)

		local accent = Instance.new("Frame")
		accent.Name = "Accent"
		accent.BackgroundColor3 = entry.color
		accent.BorderSizePixel = 0
		accent.Size = UDim2.new(0, 4, 1, 0)
		accent.ZIndex = 7
		accent.Parent = card

		SuperheroTheme.text(
			"Heading",
			entry.title,
			entry.color,
			UDim2.fromScale(0.05, 0.10),
			UDim2.fromScale(0.91, 0.28),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
		)

		local bodyLabel = SuperheroTheme.text(
			"Body",
			string.upper(entry.body),
			COLORS.OffWhite,
			UDim2.fromScale(0.05, 0.40),
			UDim2.fromScale(0.91, 0.52),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
		)
		bodyLabel.TextWrapped = true
		bodyLabel.TextYAlignment = Enum.TextYAlignment.Center
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 18
		limit.Parent = bodyLabel

		y += cardH + cardGap
	end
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

local function inspectHero(menu: SummonMenu, heroId: string)
	local now = SummonOdds.now()
	local heroOdds = SummonOdds.heroOdds(menu.banner, menu.pool, now, Passes.has(menu.view, "DoubleLuck"))
	local chance = heroOdds[heroId]
	local poolLabel = POOL_LABELS[menu.pool] or "STANDARD"
	local oddsLabel = if chance and chance > 0
		then `{poolLabel} RATE • {MenuKit.percent(chance)}`
		else `{poolLabel} BANNER`
	HeroPreviewModal.open(menu.heroPreview, heroId, oddsLabel)
end

local function refresh(menu: SummonMenu)
	local now = SummonOdds.now()
	-- INFINITY isn't offered where paid random items are restricted (docs/MONETIZATION.md).
	local infinityButton = menu.bannerButtons[SummonConfig.INFINITY_BANNER]
	if infinityButton then
		infinityButton.root.Visible = not menu.restricted
	end
	if menu.restricted and menu.banner == SummonConfig.INFINITY_BANNER then
		menu.banner = "Standard"
	end
	-- 2x RECRUIT LUCK: every rate the menu shows is the lucky one the server rolls with.
	local lucky = Passes.has(menu.view, "DoubleLuck")
	SummonBanners.refresh(menu.banners, menu.pool, menu.banner, now, lucky)

	for tabName, tab in menu.tabs do
		local selected = tabName == menu.activeTab
		if selected then
			tab.setPalette(if tabName == "Event" then EVENT_TAB_ACTIVE else TAB_ACTIVE)
		else
			tab.setPalette(TAB_INACTIVE)
		end
	end

	local onOdds = menu.activeTab == "AllHeroes"
	menu.recruitPage.Visible = not onOdds
	menu.oddsPage.Visible = onOdds
	if onOdds then
		rebuildOddsList(menu.oddsView, menu.pool, menu.banner, now, lucky, function(heroId: string)
			inspectHero(menu, heroId)
		end)
	end

	local banner = SummonConfig.BANNERS[menu.banner]
	for name, button in menu.bannerButtons do
		button.setPalette(if name == menu.banner then (TIER_PALETTES[name] or TAB_ACTIVE) else TIER_INACTIVE)
	end
	local poolOdds = SummonOdds.rarityOdds(menu.banner, menu.pool, now, lucky)
	local mythicRate = poolOdds[SummonConfig.PITY_RARITY] or 0
	menu.tierRateLabel.Text = `MYTHIC {MenuKit.percent(mythicRate)}`
	menu.tierPityLabel.Text = `+{banner.pity} PITY`

	local view = menu.view
	if view == nil then
		return
	end
	menu.gems.Text = SuperheroTheme.withCommas(view.gems)

	local best = SummonOdds.pityRarity(menu.pool, now) or SummonConfig.PITY_RARITY
	menu.pityText.Text = `{string.upper(best)} PITY`
	menu.pityCounter.Text =
		`{SuperheroTheme.withCommas(view.pity)} / {SuperheroTheme.withCommas(SummonConfig.PITY_SUMMONS)}`
	menu.pityMeter.setValue(math.clamp(view.pity / SummonConfig.PITY_SUMMONS, 0, 1), 0.3)

	local eventBlocked = menu.pool == "Event" and not SummonOdds.eventState(now).active
	-- Infinity uses the same deck width and gutter as the regular tiers.
	local infinity = menu.banner == SummonConfig.INFINITY_BANNER
	for _, summon in menu.summonButtons do
		local slot = table.find(SummonConfig.INFINITY_COUNTS, summon.count)
		summon.root.Visible = not infinity or slot ~= nil
		summon.rainbow.Enabled = infinity
		if infinity then
			if not slot then
				continue
			end
			local stride = (0.736 + 0.012) / #SummonConfig.INFINITY_COUNTS
			summon.root.Position = UDim2.fromScale((slot - 1) * stride, summon.home.Y.Scale)
			summon.root.Size = UDim2.fromScale(stride - 0.012, summon.homeSize.Y.Scale)
			summon.label.Text = `INFINITY RECRUIT x{summon.count}`
			summon.tray.Size = UDim2.fromScale(0.47, 0.32)
			summon.gemIcon.Image = UiIcons.InfinityGem
			summon.cost = ShopConfig.INFINITY_RECRUIT_COST * summon.count
		else
			summon.root.Position = summon.home
			summon.root.Size = summon.homeSize
			summon.label.Text = `RECRUIT x{summon.count}`
			summon.tray.Size = UDim2.fromScale(0.62, 0.32)
			summon.gemIcon.Image = UiIcons.Gem
			summon.cost = banner.cost * summon.count
		end
		summon.price.Text = SuperheroTheme.withCommas(summon.cost)
		local hasGems = (if infinity then view.infinityGems else view.gems) >= summon.cost
		local affordable = hasGems and not menu.busy and not eventBlocked
		summon.affordable = affordable
		local active = if infinity then SLICES.Buttons.Cobalt else summon.activeSlice
		summon.face.Image = if affordable then active else SLICES.Buttons.Slate
		summon.face.ImageColor3 = if affordable then Color3.fromRGB(244, 244, 250) else Color3.fromRGB(178, 182, 198)
		summon.price.TextColor3 = if eventBlocked
			then COLORS.Muted
			elseif hasGems then COLORS.White
			else COLORS.CrimsonLight
	end

	-- SKIP needs the Skip Recruit Animation pass: without it the toggle says so and points at it.
	if not Passes.has(view, "SkipReveal") then
		menu.skipToggle.setText("SKIP: LOCKED")
		menu.skipToggle.setPalette(SKIP_OFF)
	else
		menu.skipToggle.setText(if menu.skipReveal then "SKIP: ON" else "SKIP: OFF")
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

local function setTab(menu: SummonMenu, name: string)
	menu.activeTab = name
	if table.find(SummonConfig.POOL_ORDER, name) then
		menu.pool = name
	end
	refresh(menu)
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
		if menu.activeTab ~= "AllHeroes" then
			SummonBanners.tick(menu.banners, os.clock() - menu.animStart, SummonOdds.now())
		end
	end)
end

local function open(menu: SummonMenu)
	if menu.view == nil then
		return
	end
	local defaultTab = if SummonOdds.eventState().active then "Event" else "Featured"
	setTab(menu, defaultTab)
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

	-- Top 4-tab strip (LIMITED, FEATURED, STANDARD, DROP RATES) + live Gems counter pill
	local tabs: { [string]: SuperheroTheme.ArcadeButton } = {
		Event = SuperheroTheme.arcadeButton({
			name = "EventTab",
			text = POOL_LABELS.Event,
			position = UDim2.fromScale(0.0, 0.0),
			size = UDim2.fromScale(0.174, 0.082),
			parent = content,
			palette = EVENT_TAB_ACTIVE,
			zIndex = 6,
		}),
		Featured = SuperheroTheme.arcadeButton({
			name = "FeaturedTab",
			text = "FEATURED",
			position = UDim2.fromScale(0.182, 0.0),
			size = UDim2.fromScale(0.178, 0.082),
			parent = content,
			palette = TAB_INACTIVE,
			zIndex = 6,
		}),
		Standard = SuperheroTheme.arcadeButton({
			name = "StandardTab",
			text = "STANDARD",
			position = UDim2.fromScale(0.368, 0.0),
			size = UDim2.fromScale(0.178, 0.082),
			parent = content,
			palette = TAB_INACTIVE,
			zIndex = 6,
		}),
		AllHeroes = SuperheroTheme.arcadeButton({
			name = "AllHeroesTab",
			text = "DROP RATES",
			position = UDim2.fromScale(0.554, 0.0),
			size = UDim2.fromScale(0.176, 0.082),
			parent = content,
			palette = TAB_INACTIVE,
			zIndex = 6,
		}),
	}

	local gemsPanel = SuperheroTheme.panel({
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

	local gemIcon = SuperheroTheme.icon(
		"GemIcon",
		UiIcons.Gem,
		UDim2.fromScale(0.06, 0.5),
		UDim2.fromScale(0.22, 0.78),
		gemsPanel.body,
		true
	)
	gemIcon.AnchorPoint = Vector2.new(0, 0.5)
	gemIcon.ZIndex = 7

	local gems = SuperheroTheme.text(
		"Count",
		"0",
		COLORS.White,
		UDim2.fromScale(0.28, 0.10),
		UDim2.fromScale(0.66, 0.80),
		gemsPanel.body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 7 }
	)

	-- Shared Recruit Page (hosts Event, Featured, and Standard showcases + shared deck)
	local recruitPage = Instance.new("Frame")
	recruitPage.Name = "RecruitPage"
	recruitPage.BackgroundTransparency = 1
	recruitPage.Position = UDim2.fromScale(0, 0.098)
	recruitPage.Size = UDim2.fromScale(1, 0.902)
	recruitPage.ZIndex = 5
	recruitPage.Parent = content

	-- Drop Rates Page
	local oddsPage = Instance.new("Frame")
	oddsPage.Name = "AllHeroesPage"
	oddsPage.BackgroundTransparency = 1
	oddsPage.Position = UDim2.fromScale(0, 0.098)
	oddsPage.Size = UDim2.fromScale(1, 0.902)
	oddsPage.Visible = false
	oddsPage.ZIndex = 5
	oddsPage.Parent = content

	local menu: SummonMenu
	local banners, pityText, pityCounter, pityMeter, bannerButtons, tierRateLabel, tierPityLabel, summonButtons, skipToggle, autoToggle = buildRecruitPage(
		recruitPage,
		function()
			if menu then
				refresh(menu)
			end
		end,
		function(heroId: string)
			if menu then
				inspectHero(menu, heroId)
			end
		end
	)

	local oddsView = buildOddsView(oddsPage, modal.panelScale)
	buildRules(oddsPage)
	local heroPreview = HeroPreviewModal.create(menuLayer)
	local welcome, welcomeScale, recruit = buildWelcome(menuLayer)

	menu = {
		callbacks = callbacks,
		modal = modal,
		gems = gems,
		tabs = tabs,
		recruitPage = recruitPage,
		oddsPage = oddsPage,
		activeTab = "Event",
		pool = "Event",
		banner = "Standard",
		bannerButtons = bannerButtons,
		tierRateLabel = tierRateLabel,
		tierPityLabel = tierPityLabel,
		banners = banners,
		pityText = pityText,
		pityCounter = pityCounter,
		pityMeter = pityMeter,
		summonButtons = summonButtons,
		skipToggle = skipToggle,
		autoToggle = autoToggle,
		oddsView = oddsView,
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
	setTab(menu, if SummonOdds.eventState().active then "Event" else "Featured")

	for name, tab in tabs do
		tab.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			setTab(menu, name)
		end)
	end

	for name, button in bannerButtons do
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			menu.banner = name
			refresh(menu)
		end)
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
		local infinity = menu.banner == SummonConfig.INFINITY_BANNER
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
		refresh(menu)
		callbacks.onSummon(summon.count, menu.banner, menu.pool)
		return true
	end
	menu.recruitAgain = function(): boolean
		local run = menu.autoRun
		if run == nil then
			return false
		end
		menu.banner = run.banner
		menu.pool = run.pool
		refresh(menu)
		for _, summon in summonButtons do
			if summon.count == run.count and summon.root.Visible then
				return recruitWith(summon)
			end
		end
		return false
	end

	for _, summon in summonButtons do
		summon.root.Activated:Connect(function()
			if recruitWith(summon) and menu.autoRecruit then
				menu.autoRun = { count = summon.count, banner = menu.banner, pool = menu.pool }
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
-- the INFINITY tier shows only when they aren't.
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

-- AUTO RECRUIT goes on after a hold (Callbacks.holdAuto): the player is back.
function SummonMenu.release(menu: SummonMenu)
	if menu.held then
		menu.held = false
		goOn(menu)
	end
end

-- AUTO RECRUIT as it was before an idle rejoin: opens the menu and repeats `run`, if it can still be
-- paid for. Returns whether it does.
function SummonMenu.resumeAuto(menu: SummonMenu, run: { count: number, banner: string, pool: string }): boolean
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
function SummonMenu.autoState(menu: SummonMenu): ({ count: number, banner: string, pool: string }?, boolean)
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
