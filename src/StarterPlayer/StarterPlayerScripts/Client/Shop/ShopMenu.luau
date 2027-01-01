--!strict
-- The SHOP menu (docs/MONETIZATION.md, owner 2026-12-16), opened from the left rail's SHOP tile and
-- the + on the currency panel. Its tabs:
-- - LIMITED: a limited event's offers while it runs, and the weekly bundle (EventPage). A tag on the tab counts down.
-- - SKINS: the skins that are always on sale (SkinsPage), with a NEW SKINS! tag on the tab. VIP's says NEW INCENTIVES!
-- - INFINITY GEMS: the balance, what Infinity Gems are for, and the five packs (the first buy of
--   each doubled).
-- - GAMEPASSES: a card per pass with its badge, what it does, BUY (USE IN BAG while a sealed copy waits there, OWNED
--   once it's on; VIP's opens the VIP tab) and GIFT, which opens a picker of the other players here. A pass with
--   upgrades (ShopConfig.UPGRADES) shows its total, the next one and a light for each upgrade once it's owned, and
--   BUY buys the next. The HERO PASS and the GUILD PASS lead them (owner, 2026-12-31: the guild's too), each opening its
--   own page.
-- - VIP: the 15 VIP levels, their rewards and the daily gift, and the VIP seasons (VipTab).
--
-- It talks to the server itself on the "Shop" remote (Server/Shop/ShopService): every purchase is
-- prompted by the server, which checks it first (a pass already owned, a paid random item where
-- they're restricted, a thing not on sale yet). Prices come from Roblox once the ids are set
-- (MarketplaceService:GetProductInfo), ShopConfig's until then. What lands in the BAG (passes, skins, heroes) opens
-- CHECK YOUR BAG! (ItemWindow), whose OPEN BAG goes to it (owner, 2026-12-31).

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DoomTokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local ItemWindow = require(script.Parent.Parent.Bag.ItemWindow)
local AuctionKit = require(script.Parent.Parent.More.AuctionKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local HopTag = require(script.Parent.Parent.UI.HopTag)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local RainbowEdge = require(script.Parent.Parent.UI.RainbowEdge)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local EventPage = require(script.Parent.EventPage)
local GiftPicker = require(script.Parent.GiftPicker)
local OfferBanner = require(script.Parent.OfferBanner)
local HeroPassMenu = require(script.Parent.HeroPassMenu)
local PassLook = require(script.Parent.PassLook)
local SkinsPage = require(script.Parent.SkinsPage)
local VipTab = require(script.Parent.VipTab)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS
local RAID_SLICES = UiIcons.Slices.Raid

export type Callbacks = {
	onClose: () -> (),
	-- The server said whether paid random items are restricted for the player (PolicyService), so
	-- other menus (the recruit menu's INFINITY tier) can hide them too.
	onState: ((restricted: boolean) -> ())?,
	-- A hero bought in LIMITED is in the BAG.
	onHero: (heroId: string) -> (),
	-- Why the server wouldn't sell something, while the shop is closed (the event screen's refill).
	onRefused: (why: string) -> (),
	-- The HERO PASS, a tab of ROUTINES, from its card in GAMEPASSES.
	onHeroPass: () -> (),
	-- The GUILD PASS, a room of the guild's own screen, from its card beside that one.
	onGuildPass: () -> (),
	-- Opens the BAG at one of its items (BagItems' id): a sealed pass, skin or hero.
	onBag: (itemId: string) -> (),
	-- The server's answer to a sealed pass's USE: the pass that's on now, or why it isn't.
	onPassUsed: (passId: string?, why: string?) -> (),
	-- The menus' layer and the reveals', which a window that opens by itself waits for (a VIP season's results).
	layers: { Frame },
}

type PackCard = {
	root: Frame,
	first: Frame,
	amount: TextLabel,
	usually: TextLabel,
	button: SuperheroTheme.ArcadeButton,
}

-- An upgradeable pass's part of its card (ShopConfig.UPGRADES).
type UpgradePart = {
	-- What the player has now, large, in the blurb's place once they own the pass.
	total: TextLabel,
	-- What the next upgrade makes it, and the total with VIP, side by side ("UPGRADES TO 6X" before that).
	next: TextLabel,
	vip: TextLabel,
	lights: { Frame },
}

type PassCard = {
	root: Frame,
	trim: ImageLabel,
	blurb: TextLabel,
	buy: SuperheroTheme.ArcadeButton,
	gift: SuperheroTheme.ArcadeButton,
	upgrade: UpgradePart?,
}

-- LIMITED's own tab: rainbow text always, a rainbow around it while it's open, and a tag with the time left.
type LimitedTab = {
	button: SuperheroTheme.ArcadeButton,
	text: UIGradient,
	edge: RainbowEdge.RainbowEdge,
	tag: HopTag.Tag,
}

export type ShopMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	remote: RemoteEvent?,
	tab: string,
	-- The tabs there are now (EventOffers.tabs), and their buttons.
	tabIds: { string },
	tabs: MoreKit.TabBar,
	pages: { [string]: Frame },
	balance: TextLabel,
	packs: { [string]: PackCard },
	passes: { [string]: PassCard },
	-- The HERO PASS card's red dot: a tier waits to be claimed.
	heroPassDot: Frame,
	-- The GUILD PASS's card: its red dot, and `show` for the season's hero and skin.
	guildPass: { root: Frame, dot: Frame, show: (season: number) -> () },
	vip: VipTab.VipTab,
	event: EventPage.EventPage,
	skins: SkinsPage.SkinsPage,
	-- What only LIMITED shows: the rainbow around the window and on its title, and on the tab itself.
	limitedRim: UIStroke,
	limitedTitle: UIGradient,
	limitedPlaque: RainbowEdge.RainbowEdge,
	limitedTab: LimitedTab?,
	-- NEW SKINS! on the SKINS tab.
	skinsTag: HopTag.Tag?,
	-- NEW INCENTIVES! on the VIP tab.
	vipTag: HopTag.Tag?,
	gifts: GiftPicker.GiftPicker,
	toast: TextLabel,
	toastVersion: number,
	view: PlayerView?,
	restricted: boolean,
	-- Real Robux prices read from Roblox, by "Pass:<id>", "Pack:<id>", "Offer:<id>" or "Upgrade:<pass id>".
	prices: { [string]: number },
	gradients: { UIGradient },
}

local ShopMenu = {}

local TAB_LABELS = {
	[EventOffers.TAB] = "LIMITED",
	Infinity = "INFINITY GEMS",
	Passes = "GAMEPASSES",
	[EventOffers.SKINS_TAB] = "SKINS",
	Vip = "VIP",
}

-- The tags on LIMITED, SKINS and VIP (owner, 2026-12-28), on their top edge: between the window's title and their
-- words. They hop in turns.
local TAG_PLACE, TAG_TILT = UDim2.fromScale(0.56, -0.16), -3
local LIMITED_TAG: HopTag.Look = {
	name = "TimeLeft",
	place = TAG_PLACE,
	size = UDim2.fromScale(0.96, 0.52),
	tilt = TAG_TILT,
	lines = { { text = "", color = COLORS.White } },
	rainbow = true,
}
local SKINS_TAG: HopTag.Look = {
	name = "NewSkins",
	place = TAG_PLACE,
	size = UDim2.fromScale(0.84, 0.52),
	tilt = TAG_TILT,
	lines = { { text = "NEW SKINS!", color = COLORS.GoldLight } },
	after = 1.4,
}
-- For the VIP seasons' rewards and prizes. Longer than its tab, over the free place on the right, so its letters are as
-- big as the others'.
local VIP_TAG: HopTag.Look = {
	name = "NewIncentives",
	place = UDim2.fromScale(0.64, -0.16),
	size = UDim2.fromScale(1.34, 0.52),
	tilt = TAG_TILT,
	lines = { { text = "NEW INCENTIVES!", color = COLORS.GoldLight } },
	after = 0.7,
}

local function rainbow(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 120)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 170, 64)),
		ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 236, 92)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 240, 120)),
		ColorSequenceKeypoint.new(0.67, Color3.fromRGB(80, 220, 255)),
		ColorSequenceKeypoint.new(0.84, Color3.fromRGB(120, 140, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 92, 120)),
	})
end

-- Paints `object` (a label's text or a stroke) with the drifting rainbow.
local function addRainbow(menu: ShopMenu, object: Instance)
	local gradient = Instance.new("UIGradient")
	gradient.Color = rainbow()
	gradient.Parent = object
	table.insert(menu.gradients, gradient)
end

local function showToast(menu: ShopMenu, text: string, good: boolean)
	menu.toastVersion += 1
	local version = menu.toastVersion
	menu.toast.Text = text
	menu.toast.TextColor3 = if good then COLORS.EmeraldLight else COLORS.CrimsonLight
	menu.toast.Visible = true
	task.delay(3, function()
		if menu.toastVersion == version then
			menu.toast.Visible = false
		end
	end)
end

-- A big message over the battle for news that comes while the shop is closed (a gift).
local function announce(menu: ShopMenu, text: string)
	local layer: Instance = menu.modal.shade:FindFirstAncestorWhichIsA("ScreenGui") or menu.modal.shade
	local label = SuperheroTheme.text(
		"ShopNews",
		text,
		Color3.fromRGB(255, 186, 236),
		UDim2.fromScale(0.5, 0.3),
		UDim2.fromScale(0.6, 0.12),
		layer,
		{ strokeThickness = 3, zIndex = 60 }
	)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	local fade = TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 3.5)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(4.5, label.Destroy, label)
end

-- Tells the player something: in the menu's toast while it's open, over the battle otherwise.
local function tell(menu: ShopMenu, text: string, good: boolean)
	if menu.modal.shade.Visible then
		showToast(menu, text, good)
	elseif good then
		announce(menu, text)
	end
end

-- CHECK YOUR BAG! with what just landed there, over whatever is open and after a bought hero's reveal. `extra`: what
-- came with it.
local function checkBag(menu: ShopMenu, kind: "Pass" | "Skin" | "Hero", id: string, extra: string?)
	local item = ItemWindow.item(kind, id)
	if item == nil then
		return
	end
	local lines = { "IT'S IN YOUR BAG: USE IT, OR KEEP IT TO TRADE" }
	if extra then
		table.insert(lines, extra)
	end
	ItemWindow.show(menu.callbacks.layers[2], {
		title = "CHECK YOUR BAG!",
		item = item,
		lines = lines,
		buttons = {
			{ text = "LATER", color = "Blue" },
			{
				text = "OPEN BAG",
				color = "Green",
				run = function()
					menu.callbacks.onBag(item.id)
				end,
			},
		},
	})
end

-- What an offer gives on top of its skin or hero, or nil.
local function extrasText(given: { [string]: number }): string?
	local parts = {}
	for _, extra in
		{
			{ given.infinityGems, "INFINITY GEMS" },
			{ given.gems, "GEMS" },
			{ given.ore, "ORE" },
			{ given.emblemTokens, "EMBLEM TOKENS" },
		} :: { { any } }
	do
		if (tonumber(extra[1]) or 0) > 0 then
			table.insert(parts, `+{SuperheroTheme.withCommas(extra[1])} {extra[2]}`)
		end
	end
	return if #parts > 0 then table.concat(parts, "  •  ") else nil
end

local function priceText(robux: number): string
	return `R$ {SuperheroTheme.withCommas(robux)}`
end

local function price(menu: ShopMenu, key: string, fallback: number): number
	return menu.prices[key] or fallback
end

-- What a gift is called: a pass or an event offer.
local function giftName(id: unknown): string
	local pass = ShopConfig.pass(id)
	local offer = EventOffers.get(id)
	return if pass then pass.name elseif offer then offer.name else "A GIFT"
end

local function wrapped(label: TextLabel): TextLabel
	label.TextWrapped = true
	return label
end

local function card(
	name: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	top: Color3,
	deep: Color3
): (Frame, UIStroke, ImageLabel)
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = position
	root.Size = size
	root.ZIndex = 7
	root.Parent = parent
	SuperheroTheme.corner(root, 4)
	SuperheroTheme.gradient(root, top, deep, 90)
	local stroke = SuperheroTheme.stroke(root, COLORS.Gold, 2.5)
	-- The hero cards' metal trim: gold for something on sale.
	local trim = SuperheroTheme.cardBevel(root, RAID_SLICES.Gold, 8, 0.4)
	return root, stroke, trim
end

-- An upgradeable pass's total as the shop writes it: "2.4X", or "320 SLOTS" for a bag.
local function totalText(passId: string, total: number): string
	return if Passes.countsSlots(passId) then `{total} SLOTS` else `{math.round(total * 100) / 100}X`
end

-- The same without its unit, for a bag's small line under the total.
local function shortTotal(passId: string, total: number): string
	return if Passes.countsSlots(passId) then `{total}` else totalText(passId, total)
end

local function refreshUpgrade(menu: ShopMenu, passId: string, passCard: PassCard, part: UpgradePart)
	local count, most = Passes.upgrades(menu.view, passId), ShopConfig.UPGRADES_MOST
	local owned = Passes.has(menu.view, passId)
	local now = Passes.totalOf(menu.view, passId)
	passCard.blurb.Visible = not owned
	part.total.Visible = owned
	part.total.Text = `TOTAL {totalText(passId, now)}`
	for index, light in part.lights do
		light.BackgroundColor3 = if index <= count then COLORS.EmeraldLight else COLORS.Steel
	end
	local vip = if owned then Passes.totalWithVip(menu.view, passId) else nil
	part.vip.Text = if vip then `VIP: {shortTotal(passId, vip)}` else ""
	part.next.Size = UDim2.fromScale(if vip then 0.44 else 0.92, part.next.Size.Y.Scale)
	part.next.Text = if owned and count >= most
		then "MAXED!"
		elseif
			owned
		then `NEXT {shortTotal(passId, Passes.total(passId, count + 1))}` -- Upgrades without their pass still count (Passes.totalOf).

		elseif count > 0 then `{shortTotal(passId, now)} NOW, {shortTotal(passId, Passes.total(passId, count))} WITH IT`
		else `UPGRADES TO {totalText(passId, Passes.total(passId, most))}`
end

-- Refreshes every button from the latest data.
local function refresh(menu: ShopMenu)
	local view = menu.view
	local infinity = if view then view.infinityGems or 0 else 0
	menu.balance.Text = SuperheroTheme.withCommas(infinity)

	for _, pack in ShopConfig.PACKS do
		local packCard = menu.packs[pack.id]
		local first = view == nil or table.find(view.packsBought or {}, pack.id) == nil
		packCard.first.Visible = first
		packCard.amount.Text =
			`+{SuperheroTheme.withCommas(pack.gems * (if first then ShopConfig.FIRST_BUY_TIMES else 1))}`
		packCard.usually.Text = if first then `USUALLY {SuperheroTheme.withCommas(pack.gems)}` else ""
		packCard.button.setText(priceText(price(menu, `Pack:{pack.id}`, pack.price)))
	end

	for _, passId in ShopConfig.PASS_ORDER do
		local pass = ShopConfig.PASSES[passId]
		local passCard = menu.passes[passId]
		local owned = Passes.has(view, passId)
		local blocked = pass.randomItem == true and menu.restricted
		local upgrade = ShopConfig.UPGRADES[passId]
		local canUpgrade = owned
			and not blocked
			and upgrade ~= nil
			and Passes.upgrades(view, passId) < ShopConfig.UPGRADES_MOST
		if passId == "VIP" and owned then
			passCard.buy.setText("OPEN VIP")
			passCard.buy.setPalette(MoreKit.PALETTES.Gold)
		elseif canUpgrade then
			passCard.buy.setText(`UPGRADE\n{priceText(price(menu, `Upgrade:{passId}`, upgrade.price))}`)
			passCard.buy.setPalette(MoreKit.PALETTES.Green)
		elseif owned and upgrade and not blocked then
			passCard.buy.setText("MAXED")
			passCard.buy.setPalette(MoreKit.PALETTES.Slate)
		elseif owned then
			passCard.buy.setText("OWNED")
			passCard.buy.setPalette(MoreKit.PALETTES.Slate)
		elseif Passes.sealed(view, passId) > 0 then
			passCard.buy.setText("USE IN BAG")
			passCard.buy.setPalette(MoreKit.PALETTES.Gold)
		elseif blocked then
			passCard.buy.setText("NOT IN YOUR REGION")
			passCard.buy.setPalette(MoreKit.PALETTES.Slate)
		else
			passCard.buy.setText(priceText(price(menu, `Pass:{passId}`, pass.price)))
			passCard.buy.setPalette(MoreKit.PALETTES.Green)
		end
		passCard.gift.root.Visible = not blocked
		-- Gold while it's on sale (or something waits in the VIP tab), steel tinted green once it's theirs.
		if owned and not canUpgrade and not (passId == "VIP" and Passes.vipWaiting(view)) then
			SuperheroTheme.setTrim(passCard.trim, false, COLORS.EmeraldLight)
		else
			SuperheroTheme.setTrim(passCard.trim, not blocked)
		end
		if passCard.upgrade then
			refreshUpgrade(menu, passId, passCard, passCard.upgrade)
		end
	end

	menu.vip.refresh(view, price(menu, "Pass:VIP", ShopConfig.PASSES.VIP.price))
	local function priceOf(offer: EventOffers.Offer): number
		return price(menu, `Offer:{offer.id}`, offer.price)
	end
	menu.event.refresh(priceOf)
	menu.skins.refresh(priceOf)
	menu.tabs.setNotify(table.find(menu.tabIds, "Vip") or 0, Passes.vipWaiting(view))
	local passWaiting = view ~= nil and HeroPassRules.waiting(view.heroPass) > 0
	-- The guild's, while its season is on; after the last one there's nothing left to see there.
	local season = GuildRules.clock(VipSeason.now())
	local guildWaiting = view ~= nil
		and view.guild.id ~= ""
		and season.open
		and view.guild.season == season.season
		and GuildClaims.passWaiting(view.guild) > 0
	menu.tabs.setNotify(table.find(menu.tabIds, "Passes") or 0, passWaiting or guildWaiting)
	menu.heroPassDot.Visible = passWaiting
	menu.guildPass.dot.Visible = guildWaiting
	menu.guildPass.root.Visible = not season.over
	menu.guildPass.show(season.season)
end

-- Shows `tab`, or the first one if it isn't there.
local function showTab(menu: ShopMenu, wanted: string)
	local tab = if table.find(menu.tabIds, wanted) then wanted else menu.tabIds[1]
	menu.tab = tab
	menu.modal.shade:SetAttribute("Page", tab) -- For the analytics (Analytics/ScreenReport).
	for name, page in menu.pages do
		page.Visible = name == tab
	end
	menu.tabs.select(table.find(menu.tabIds, tab) or 1)
	-- LIMITED has the rainbow around the window, its title and its tab, both near-black so every color shows
	-- (owner, 2026-12-25). Its page and SKINS' go on to the window's foot, where the toast needs a ground to
	-- stand on.
	local limited, skins = tab == EventOffers.TAB, tab == EventOffers.SKINS_TAB
	menu.modal.titleLabel.Text = if limited then "LIMITED" else "SHOP"
	local plaque, black = menu.modal.titleLabel.Parent :: ImageLabel, SuperheroTheme.BUTTONS.Black
	plaque.Image = if limited then UiIcons.Slices.Buttons.Slate else UiIcons.Slices.Buttons.Gold
	plaque.ImageColor3 = if limited and black.tint then black.tint else COLORS.White
	menu.limitedPlaque.root.Visible = limited
	menu.limitedTitle.Enabled = limited
	menu.limitedRim.Enabled = limited
	menu.toast.BackgroundTransparency = if limited or skins then 0 else 1
	if menu.limitedTab then
		menu.limitedTab.edge.rim.Enabled = limited
		menu.limitedTab.button.setPalette(SuperheroTheme.BUTTONS.Black)
	end
	if limited then
		menu.event.enter()
	elseif skins then
		menu.skins.enter()
	end
	if tab == "Vip" then
		menu.vip.focus()
	end
end

-- The time on LIMITED's tag.
local function countDown(menu: ShopMenu)
	local left = EventOffers.limitedLeft()
	if menu.limitedTab and left then
		menu.limitedTab.tag.lines[1].Text = `{EventClock.short(left)} LEFT`
	end
end

-- Builds the row of tabs again if LIMITED has come or gone since. Returns whether it did.
local function syncTabs(menu: ShopMenu): boolean
	local ids = EventOffers.tabs()
	if menu.tabs and #ids == #menu.tabIds then
		return false
	end
	if menu.tabs then
		menu.tabs.root:Destroy()
	end
	local labels = {}
	for _, id in ids do
		table.insert(labels, TAB_LABELS[id])
	end
	menu.tabIds = ids
	menu.tabs = MoreKit.tabBar(
		menu.modal.content,
		labels,
		UDim2.fromScale(0.11, 0.015),
		UDim2.fromScale(0.78, 0.085),
		function(index: number)
			SoundPlayer.play("ui_tab")
			showTab(menu, ids[index])
		end
	)
	local limited = table.find(ids, EventOffers.TAB)
	menu.limitedTab = nil
	if limited then
		local button = menu.tabs.buttons[limited]
		menu.limitedTab = {
			button = button,
			text = Rainbow.paint(button.label),
			edge = RainbowEdge.create(button.face),
			tag = HopTag.add(button.root, LIMITED_TAG),
		}
		countDown(menu)
	end
	local skins = table.find(ids, EventOffers.SKINS_TAB)
	menu.skinsTag = if skins then HopTag.add(menu.tabs.buttons[skins].root, SKINS_TAG) else nil
	local vip = table.find(ids, "Vip")
	menu.vipTag = if vip then HopTag.add(menu.tabs.buttons[vip].root, VIP_TAG) else nil
	return true
end

local function buildInfinity(menu: ShopMenu, page: Frame)
	local header = MoreKit.card("Header", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), page, 6)
	local icon = SuperheroTheme.icon(
		"Gem",
		UiIcons.InfinityGem,
		UDim2.fromScale(0.012, 0.5),
		UDim2.fromScale(0.1, 0.8),
		header,
		false
	)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.ZIndex = 8
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 18 / 16
	aspect.Parent = icon
	SuperheroTheme.text(
		"Title",
		"INFINITY GEMS",
		COLORS.GoldLight,
		UDim2.fromScale(0.1, 0.1),
		UDim2.fromScale(0.25, 0.38),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 8 }
	)
	menu.balance = SuperheroTheme.text(
		"Balance",
		"0",
		COLORS.White,
		UDim2.fromScale(0.1, 0.5),
		UDim2.fromScale(0.25, 0.42),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 8 }
	)
	addRainbow(menu, menu.balance)
	wrapped(
		SuperheroTheme.text(
			"Blurb",
			"INFINITY GEMS ONLY COME FROM ROBUX. SPEND THEM ON INFINITY RECRUITS, REVIVES AND BEAT FLOOR. THE FIRST BUY OF EVERY PACK IS DOUBLED!",
			COLORS.OffWhite,
			UDim2.fromScale(0.37, 0.1),
			UDim2.fromScale(0.61, 0.8),
			header,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
		)
	)

	local count = #ShopConfig.PACKS
	local gap = 0.014
	local width = (1 - gap * (count - 1)) / count
	for index, pack in ShopConfig.PACKS do
		local root, stroke, trim = card(
			pack.id,
			UDim2.fromScale((index - 1) * (width + gap), 0.27),
			UDim2.fromScale(width, 0.72),
			page,
			Color3.fromRGB(56, 40, 104),
			Color3.fromRGB(20, 14, 44)
		)
		if pack.tag then
			addRainbow(menu, stroke)
			stroke.Color = COLORS.White
			stroke.Thickness = 3
			-- Its trim in the drifting rainbow too: steel, so the colors come through.
			SuperheroTheme.setTrim(trim, false)
			addRainbow(menu, trim)
			local tag = Instance.new("Frame")
			tag.Name = "Tag"
			tag.BackgroundColor3 = COLORS.Ink
			tag.BorderSizePixel = 0
			tag.AnchorPoint = Vector2.new(0.5, 0.5)
			tag.Position = UDim2.fromScale(0.5, 0.01)
			tag.Size = UDim2.fromScale(0.78, 0.085)
			tag.ZIndex = 10
			tag.Parent = root
			SuperheroTheme.corner(tag, 3)
			SuperheroTheme.stroke(tag, COLORS.Gold, 1.5)
			SuperheroTheme.text(
				"Text",
				pack.tag,
				COLORS.GoldLight,
				UDim2.fromScale(0.05, 0.12),
				UDim2.fromScale(0.9, 0.76),
				tag,
				{ strokeThickness = 1.4, zIndex = 11 }
			)
		end
		local art = SuperheroTheme.icon(
			"Art",
			UiIcons.ShopArt.Packs[pack.id] or UiIcons.InfinityGem,
			UDim2.fromScale(0.5, 0.26),
			UDim2.fromScale(0.86, 0.34),
			root,
			false
		)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.ZIndex = 8
		local artAspect = Instance.new("UIAspectRatioConstraint")
		artAspect.AspectRatio = 40 / 32
		artAspect.Parent = art

		local first = Instance.new("Frame")
		first.Name = "FirstBuy"
		first.BackgroundColor3 = COLORS.White
		first.BorderSizePixel = 0
		first.Position = UDim2.fromScale(0.06, 0.45)
		first.Size = UDim2.fromScale(0.88, 0.085)
		first.ZIndex = 8
		first.Parent = root
		SuperheroTheme.corner(first, 2)
		SuperheroTheme.gradient(first, COLORS.Emerald, COLORS.EmeraldDeep, 90)
		SuperheroTheme.stroke(first, COLORS.Ink, 1.5)
		SuperheroTheme.text(
			"Text",
			"2X FIRST BUY!",
			COLORS.White,
			UDim2.fromScale(0.04, 0.12),
			UDim2.fromScale(0.92, 0.76),
			first,
			{ strokeThickness = 1.4, zIndex = 9 }
		)

		local amount = SuperheroTheme.text(
			"Amount",
			"",
			COLORS.White,
			UDim2.fromScale(0.04, 0.55),
			UDim2.fromScale(0.92, 0.12),
			root,
			{ strokeThickness = 2.2, zIndex = 8 }
		)
		addRainbow(menu, amount)
		local usually = SuperheroTheme.text(
			"Usually",
			"",
			COLORS.Muted,
			UDim2.fromScale(0.04, 0.675),
			UDim2.fromScale(0.92, 0.055),
			root,
			{ strokeThickness = 1.2, zIndex = 8 }
		)
		SuperheroTheme.text(
			"Name",
			pack.name,
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.74),
			UDim2.fromScale(0.92, 0.06),
			root,
			{ strokeThickness = 1.3, zIndex = 8 }
		)
		local button = MoreKit.button(
			"Buy",
			priceText(pack.price),
			UDim2.fromScale(0.08, 0.83),
			UDim2.fromScale(0.84, 0.13),
			root,
			"Green",
			9
		)
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			if menu.remote then
				menu.remote:FireServer("BuyPack", pack.id)
			end
		end)
		menu.packs[pack.id] = { root = root, first = first, amount = amount, usually = usually, button = button }
	end
end

-- Each pass texture is a 40x40 pixel badge exported at 4x. Lay out its icon and
-- caption as one centered stack, regardless of the padding in the source art.
local PASS_ART: { [string]: { x: number, y: number, w: number, h: number, caption: number } } = {
	VIP = { x = 12, y = 11, w = 18, h = 11, caption = 15 },
	DoubleGems = { x = 12, y = 10, w = 16, h = 13, caption = 9 },
	DoublePlaytime = { x = 10, y = 6, w = 21, h = 20, caption = 9 },
	DoubleLuck = { x = 13, y = 9, w = 15, h = 15, caption = 9 },
	TripleSpeed = { x = 13, y = 10, w = 15, h = 12, caption = 9 },
	SkipReveal = { x = 13, y = 11, w = 15, h = 11, caption = 17 },
	DoubleHeroXp = { x = 10, y = 7, w = 20, h = 17, caption = 9 },
	DoubleDrops = { x = 11, y = 9, w = 17, h = 14, caption = 9 },
	SkipFight = { x = 12, y = 9, w = 16, h = 14, caption = 17 },
	AutoEquip = { x = 12, y = 10, w = 21, h = 13, caption = 17 },
	InstantEmblem = { x = 8, y = 5, w = 24, h = 24, caption = 0 },
	BiggerBag = { x = 12, y = 7, w = 16, h = 18, caption = 17 },
	BiggerPetBag = { x = 12, y = 6, w = 16, h = 19, caption = 17 },
	AutoSell = { x = 11, y = 7, w = 21, h = 20, caption = 17 },
	MultiSell = { x = 12, y = 7, w = 20, h = 19, caption = 17 },
}

-- The wider crops, whose corners would show the badge's ring.
local TRIMMED_ART = { "AutoEquip", "BiggerPetBag", "AutoSell", "MultiSell", "InstantEmblem", "DoublePlaytime" }

local function centerPassArt(badge: ImageLabel, passId: string)
	local art, colors = PASS_ART[passId], ShopConfig.PASSES[passId]
	local image = badge.Image
	if not art or image == UiIcons.Shop then
		return
	end
	badge.Image = ""
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = COLORS.White
	badge.BorderSizePixel = 0
	SuperheroTheme.corner(badge, 999)
	SuperheroTheme.gradient(badge, colors.top:Lerp(COLORS.White, 0.6), colors.deep, 90)
	SuperheroTheme.stroke(badge, COLORS.Ink, 2).LineJoinMode = Enum.LineJoinMode.Round
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Position = UDim2.fromScale(0.055, 0.055)
	face.Size = UDim2.fromScale(0.89, 0.89)
	face.BackgroundColor3 = colors.deep:Lerp(Color3.new(0, 0, 0), 0.24)
	face.BorderSizePixel = 0
	face.ZIndex = 9
	face.Parent = badge
	SuperheroTheme.corner(face, 999)
	SuperheroTheme.stroke(face, COLORS.Ink, 2).LineJoinMode = Enum.LineJoinMode.Round

	local function crop(name: string, x: number, y: number, w: number, h: number, centerY: number)
		local part = SuperheroTheme.icon(
			name,
			image,
			UDim2.fromScale(0.5, centerY),
			UDim2.fromScale(w / 40, h / 40),
			badge,
			false
		)
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.ScaleType = Enum.ScaleType.Stretch
		part.ImageRectOffset = Vector2.new(x * 4, y * 4)
		part.ImageRectSize = Vector2.new(w * 4, h * 4)
		part.ZIndex = 10
		return part
	end
	-- The caption spans five pixel rows with a four-pixel gap above it.
	local gap, labelHeight = 4, 5
	local iconY = if art.caption > 0 then 0.5 - (gap + labelHeight) / 80 else 0.5
	local icon = crop("Icon", art.x, art.y, art.w, art.h, iconY)
	if table.find(TRIMMED_ART, passId) then
		-- Trim the original ring at the corners of the wider crops.
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(if passId == "InstantEmblem" then 0.36 else 0.28, 0)
		corner.Parent = icon
	end
	if art.caption > 0 then
		local labelY = 0.5 + (art.h + gap) / 80
		local caption = crop("Caption", (41 - art.caption) / 2, 29, art.caption, labelHeight, labelY)
		SuperheroTheme.stroke(caption, COLORS.Ink, 2).LineJoinMode = Enum.LineJoinMode.Round
	end
end

-- The part of an upgradeable pass's card under its name: the total, the next one, and the lights.
local function buildUpgradePart(root: Frame): UpgradePart
	local total = SuperheroTheme.text(
		"Total",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.54),
		UDim2.fromScale(0.92, 0.11),
		root,
		{ strokeThickness = 2, zIndex = 8 }
	)
	local function small(name: string, x: number, color: Color3): TextLabel
		return SuperheroTheme.text(
			name,
			"",
			color,
			UDim2.fromScale(x, 0.665),
			UDim2.fromScale(0.44, 0.055),
			root,
			{ strokeThickness = 1.4, zIndex = 8 }
		)
	end
	local lights = {}
	local gap = 0.024
	local width = (0.88 - gap * (ShopConfig.UPGRADES_MOST - 1)) / ShopConfig.UPGRADES_MOST
	for index = 1, ShopConfig.UPGRADES_MOST do
		local light = Instance.new("Frame")
		light.Name = `Light{index}`
		light.BorderSizePixel = 0
		light.Position = UDim2.fromScale(0.06 + (index - 1) * (width + gap), 0.738)
		light.Size = UDim2.fromScale(width, 0.032)
		light.ZIndex = 8
		light.Parent = root
		SuperheroTheme.stroke(light, COLORS.Ink, 1)
		lights[index] = light
	end
	return {
		total = total,
		next = small("Next", 0.04, COLORS.White),
		vip = small("Vip", 0.52, COLORS.EmeraldLight),
		lights = lights,
	}
end

local function buildPassCard(menu: ShopMenu, passId: string, order: number, parent: Instance)
	local pass = ShopConfig.PASSES[passId]
	local upgrade = ShopConfig.UPGRADES[passId]
	local root, _, trim = card(passId, UDim2.new(), UDim2.new(), parent, pass.top, pass.deep)
	root.LayoutOrder = order
	local badge = SuperheroTheme.icon(
		"Badge",
		UiIcons.ShopArt.Passes[passId] or UiIcons.Shop,
		UDim2.fromScale(0.5, 0.23),
		UDim2.fromScale(0.8, 0.38),
		root
	)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.ZIndex = 8
	centerPassArt(badge, passId)
	SuperheroTheme.text(
		"Name",
		pass.name,
		COLORS.White,
		UDim2.fromScale(0.04, 0.43),
		UDim2.fromScale(0.92, 0.1),
		root,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	local blurb = wrapped(
		SuperheroTheme.text(
			"Blurb",
			pass.blurb,
			COLORS.OffWhite,
			UDim2.fromScale(0.06, 0.54),
			UDim2.fromScale(0.88, if upgrade then 0.12 else 0.23),
			root,
			{ strokeThickness = 1.2, zIndex = 8 }
		)
	)
	local buy = MoreKit.button(
		"Buy",
		priceText(pass.price),
		UDim2.fromScale(0.05, 0.8),
		UDim2.fromScale(0.6, 0.15),
		root,
		"Green",
		9
	)
	local gift =
		MoreKit.button("Gift", "GIFT", UDim2.fromScale(0.67, 0.8), UDim2.fromScale(0.28, 0.15), root, "Purple", 9)
	buy.root.Activated:Connect(function()
		local view = menu.view
		if passId == "VIP" and Passes.has(view, "VIP") then
			SoundPlayer.play("ui_tab")
			showTab(menu, "Vip")
		elseif Passes.has(view, passId) then
			if upgrade and Passes.upgrades(view, passId) < ShopConfig.UPGRADES_MOST then
				SoundPlayer.play("ui_click")
				if menu.remote then
					menu.remote:FireServer("BuyUpgrade", passId)
				end
			else
				SoundPlayer.play("ui_tab")
			end
		else
			SoundPlayer.play("ui_click")
			ShopMenu.buyPass(menu, passId)
		end
	end)
	gift.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		menu.gifts.open(passId, giftName(passId))
	end)
	menu.passes[passId] = {
		root = root,
		trim = trim,
		blurb = blurb,
		buy = buy,
		gift = gift,
		upgrade = if upgrade then buildUpgradePart(root) else nil,
	}
end

-- A pass with a page of its own among the gamepasses, before them, with the room `image` behind it. Its button leads to that
-- page, which shows everything in it and sells it. Returns the card, its words and its red dot.
local function buildPageCard(
	parent: Instance,
	id: string,
	order: number,
	name: string,
	image: string,
	onSee: () -> ()
): (Frame, TextLabel, Frame)
	local root = card(id, UDim2.new(), UDim2.new(), parent, Color3.fromRGB(78, 34, 118), Color3.fromRGB(20, 12, 42))
	root.LayoutOrder = order
	PassLook.backdrop(root, image, 4, 7)
	SuperheroTheme.text(
		"Name",
		name,
		COLORS.White,
		UDim2.fromScale(0.04, 0.43),
		UDim2.fromScale(0.92, 0.1),
		root,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	local blurb = wrapped(
		SuperheroTheme.text(
			"Blurb",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.06, 0.54),
			UDim2.fromScale(0.88, 0.23),
			root,
			{ strokeThickness = 1.2, zIndex = 8 }
		)
	)
	local see =
		MoreKit.button("See", "SEE THE PASS", UDim2.fromScale(0.05, 0.8), UDim2.fromScale(0.9, 0.15), root, "Blue", 9)
	see.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onSee()
	end)
	local dot = AuctionKit.dot(root)
	dot.Position = UDim2.fromScale(0.86, 0.03)
	dot.Size = UDim2.fromScale(0.11, 0.09)
	return root, blurb, dot
end

-- The HERO PASS (HeroPassMenu) and the GUILD PASS (Guild/TrophyRoom), first of the gamepasses.
local function buildPageCards(menu: ShopMenu, parent: Instance)
	local place, size = UDim2.fromScale(0.5, 0.225), UDim2.fromScale(0.9, 0.41)
	local pass = HeroPassRules.current()
	local root, blurb, dot = buildPageCard(parent, "HeroPass", -1, "HERO PASS", UiIcons.HeroPass.Hall, function()
		menu.callbacks.onHeroPass()
	end)
	PassLook.heroBadge(root, place, size, 7)
	blurb.Text =
		`{string.upper(HeroDefinitions[pass.hero].name)} RIGHT AWAY, THEN {#pass.tiers} TIERS OF REWARDS UP TO THE {string.upper(
			SkinDefinitions[pass.skin].name
		)} SKIN`
	menu.heroPassDot = dot

	local guildRoot, guildBlurb, guildDot = buildPageCard(
		parent,
		"GuildPass",
		0,
		"GUILD PASS",
		UiIcons.Guild.Rooms.Trophy,
		function()
			menu.callbacks.onGuildPass()
		end
	)
	local showSkin = PassLook.guildBadge(guildRoot, place, size, 7)
	local shown: number? = nil
	menu.guildPass = {
		root = guildRoot,
		dot = guildDot,
		show = function(season: number)
			if season == shown then
				return
			end
			shown = season
			local rewards = GuildRules.season(season)
			-- A season's hero and skin can come before their art.
			local hero, skin = HeroDefinitions[rewards.hero], SkinDefinitions[rewards.skin]
			local art = if skin then SpriteSheets.heroes[skin.art] else nil
			showSkin(if art then art.card.image else UiIcons.Guild.SecretSkin, if art then rewards.skinGrow else nil)
			guildBlurb.Text = `{GuildClaims.TIERS} TIERS UP TO {if hero
				then string.upper(hero.name)
				else "A SECRET CHARACTER"}. ELITE HAS {GuildClaims.TIERS} MORE, UP TO {if skin
				then `THE {string.upper(skin.name)} SKIN`
				else "A SECRET SKIN"}`
		end,
	}
end

local function buildPasses(menu: ShopMenu, page: Frame)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Grid"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = COLORS.Gold
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ZIndex = 6
	scroll.Parent = page
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 3)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = scroll
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellPadding = UDim2.new(0.012, 0, 0, 8)
	grid.Parent = scroll
	local function layout()
		local width = scroll.AbsoluteSize.X / math.max(menu.modal.panelScale.Scale, 0.01)
			- scroll.ScrollBarThickness
			- 8
		local cell = math.max(40, math.floor(width * 0.236))
		grid.CellSize = UDim2.fromOffset(cell, math.floor(cell * 1.34))
		grid.CellPadding = UDim2.fromOffset(math.floor(width * 0.012), math.floor(width * 0.014))
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	buildPageCards(menu, scroll)
	for order, passId in ShopConfig.PASS_ORDER do
		buildPassCard(menu, passId, order, scroll)
	end
	layout()
end

-- Reads the real Robux prices from Roblox for everything that has an id.
local function loadPrices(menu: ShopMenu)
	local function read(key: string, id: number, infoType: Enum.InfoType)
		if id == 0 then
			return
		end
		task.spawn(function()
			local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, infoType)
			if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
				menu.prices[key] = info.PriceInRobux
				refresh(menu)
			end
		end)
	end
	for _, pack in ShopConfig.PACKS do
		read(`Pack:{pack.id}`, pack.productId, Enum.InfoType.Product)
	end
	for passId, pass in ShopConfig.PASSES do
		read(`Pass:{passId}`, pass.productId, Enum.InfoType.Product)
	end
	for _, offer in EventOffers.LIST do
		read(`Offer:{offer.id}`, offer.productId, Enum.InfoType.Product)
	end
	for passId, upgrade in ShopConfig.UPGRADES do
		read(`Upgrade:{passId}`, upgrade.productId, Enum.InfoType.Product)
	end
	read("Refill", EventOffers.REFILL.productId, Enum.InfoType.Product)
	for _, pack in DoomTokens.PACKS do
		read(`Tokens:{pack.id}`, pack.productId, Enum.InfoType.Product)
	end
end

local function onServer(menu: ShopMenu, kind: string, a: any, b: any, c: any)
	if kind == "State" then
		menu.restricted = typeof(a) == "table" and a.restricted == true
		refresh(menu)
		local onState = menu.callbacks.onState
		if onState then
			onState(menu.restricted)
		end
	elseif kind == "Bought" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		local gems = if typeof(b) == "number" then b else 0
		tell(menu, `+{SuperheroTheme.withCommas(gems)} INFINITY GEMS!{if c then " (2X FIRST BUY)" else ""}`, true)
	elseif kind == "PassGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		checkBag(menu, "Pass", a)
	elseif kind == "PassOn" then
		-- The gamepass, bought on Roblox itself: it's on at once.
		SoundPlayer.play("battle_drop_special")
		local pass = ShopConfig.pass(a)
		if pass then
			tell(menu, `{pass.name} UNLOCKED!{if b then " YOUR OTHER COPY IS BACK IN YOUR BAG" else ""}`, true)
		end
	elseif kind == "PassUsed" then
		menu.callbacks.onPassUsed(a, nil)
	elseif kind == "PassUseRefused" then
		menu.callbacks.onPassUsed(nil, a)
	elseif kind == "OfferGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		local offer = EventOffers.get(a)
		if offer then
			local extra = extrasText(if typeof(b) == "table" then b else {})
			if offer.hero then
				menu.callbacks.onHero(offer.hero)
				-- (A bundle with his skin too says what came on top after that one, on the last window.)
				checkBag(menu, "Hero", offer.hero, if offer.skin then nil else extra)
			end
			if offer.skin then
				checkBag(menu, "Skin", offer.skin, extra)
			end
		end
	elseif kind == "HeroPassGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		if typeof(a) == "string" then
			menu.callbacks.onHero(a)
			checkBag(menu, "Hero", a)
		else
			tell(menu, `+{SuperheroTheme.withCommas(tonumber(b) or 0)} INFINITY GEMS: THE PASS WAS YOURS ALREADY`, true)
		end
	elseif kind == "HeroPassSkipped" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		if typeof(a) == "number" then
			if not HeroPassMenu.isOpen() then
				tell(menu, `HERO PASS TIER {a} REACHED!`, true)
			end
		else
			tell(menu, `NO TIER LEFT TO SKIP: +{SuperheroTheme.withCommas(tonumber(b) or 0)} INFINITY GEMS`, true)
		end
	elseif kind == "LuckGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		tell(menu, `+{tostring(a)} SUPER LUCK FIGHTS!`, true)
	elseif kind == "TokensGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		local tokens, gems = tonumber(a) or 0, tonumber(b) or 0
		if tokens > 0 then
			tell(menu, `+{SuperheroTheme.withCommas(tokens)} DOOM TOKENS!`, true)
		else
			tell(menu, `THE EVENT IS OVER: +{SuperheroTheme.withCommas(gems)} INFINITY GEMS INSTEAD`, true)
		end
	elseif kind == "FireworksGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		local fireworks, gems = tonumber(a) or 0, tonumber(b) or 0
		if fireworks > 0 then
			tell(menu, `+{SuperheroTheme.withCommas(fireworks)} FIREWORKS!`, true)
		else
			tell(menu, `THE EVENT IS OVER: +{SuperheroTheme.withCommas(gems)} INFINITY GEMS INSTEAD`, true)
		end
	elseif kind == "UpgradeGot" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		local pass, count, gems = ShopConfig.pass(a), tonumber(b) or 0, tonumber(c) or 0
		if pass == nil then
			return
		elseif gems > 0 then
			tell(menu, `YOUR {pass.name} WAS MAXED: +{SuperheroTheme.withCommas(gems)} INFINITY GEMS`, true)
		else
			local now = totalText(pass.id, Passes.total(pass.id, count))
			tell(menu, `{pass.name} UPGRADE {count}/{ShopConfig.UPGRADES_MOST}: {now} IN TOTAL!`, true)
		end
	elseif kind == "GiftSent" then
		SoundPlayer.play("battle_drop_special")
		tell(menu, `YOU GIFTED {giftName(a)} TO {string.upper(tostring(b))}!`, true)
	elseif kind == "GiftReceived" then
		SoundPlayer.play("battle_drop_special")
		-- Just a message: it may come in the middle of a fight. The BAG's red dot stays (BagMenu).
		tell(menu, `{string.upper(tostring(b))} GIFTED YOU {giftName(a)}!\nCHECK YOUR BAG`, true)
	elseif kind == "VipClaimed" then
		SoundPlayer.play("prog_gems_clink")
		tell(menu, `VIP GIFT: +{SuperheroTheme.withCommas(tonumber(a) or 0)} GEMS, +{tostring(b)} INFINITY GEMS`, true)
	elseif kind == "VipLevel" then
		-- After the purchase's own message.
		task.delay(3.1, function()
			local info = VipConfig.LEVELS[a]
			if info then
				SoundPlayer.play("battle_drop_special")
				tell(menu, `VIP {a} {info.name}! REWARD IN SHOP > VIP`, true)
			end
		end)
	elseif kind == "VipLevelClaimed" then
		SoundPlayer.play("prog_gems_clink")
		SoundPlayer.play("battle_drop_special")
		tell(menu, `VIP {tostring(a)} REWARD: +{SuperheroTheme.withCommas(tonumber(b) or 0)} INFINITY GEMS!`, true)
		menu.vip.levelClaimed()
	elseif kind == "Refused" then
		SoundPlayer.play("ui_error")
		local why = if typeof(a) == "string" then a else "CAN'T DO THAT RIGHT NOW"
		showToast(menu, why, false)
		if not menu.modal.shade.Visible then
			menu.callbacks.onRefused(why)
		end
	end
end

function ShopMenu.create(menuLayer: Frame, callbacks: Callbacks): ShopMenu
	local modal = SuperheroTheme.modal({
		name = "ShopMenu",
		title = "SHOP",
		parent = menuLayer,
		size = UDim2.fromScale(0.86, 0.84),
	})
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Shop", 10) :: RemoteEvent?

	local menu: ShopMenu
	local pages: { [string]: Frame } = {}
	for name in TAB_LABELS do
		local page = MoreKit.frame(name, UDim2.fromScale(0, 0.12), UDim2.fromScale(1, 0.82), modal.content, 6)
		page.Visible = false
		pages[name] = page
	end
	pages[EventOffers.TAB].Size = UDim2.fromScale(1, 0.875)
	pages[EventOffers.SKINS_TAB].Size = UDim2.fromScale(1, 0.875)

	menu = {
		callbacks = callbacks,
		modal = modal,
		remote = remote,
		tab = "",
		tabIds = {},
		tabs = nil :: any,
		pages = pages,
		balance = nil :: any,
		packs = {},
		passes = {},
		heroPassDot = nil :: any,
		guildPass = nil :: any,
		vip = nil :: any,
		event = nil :: any,
		skins = nil :: any,
		limitedRim = nil :: any,
		limitedTitle = nil :: any,
		limitedPlaque = nil :: any,
		limitedTab = nil,
		skinsTag = nil,
		vipTag = nil,
		gifts = nil :: any,
		toast = nil :: any,
		toastVersion = 0,
		view = nil,
		restricted = true,
		prices = {},
		gradients = {},
	}
	menu.limitedTitle = Rainbow.paint(modal.titleLabel)
	menu.limitedPlaque = RainbowEdge.create(modal.titleLabel.Parent :: ImageLabel)
	menu.limitedRim = SuperheroTheme.stroke(modal.panel.root, COLORS.White, 5)
	local limitedRim = Rainbow.paint(menu.limitedRim)
	syncTabs(menu)
	buildInfinity(menu, pages.Infinity)
	buildPasses(menu, pages.Passes)
	menu.vip = VipTab.create(pages.Vip, modal.content, {
		buyPass = function()
			ShopMenu.buyPass(menu, "VIP")
		end,
		claimDaily = function()
			if remote then
				remote:FireServer("ClaimVip")
			end
		end,
		claimLevel = function(level: number)
			if remote then
				remote:FireServer("ClaimVipLevel", level)
			end
		end,
		tell = function(text: string, good: boolean)
			tell(menu, text, good)
		end,
		inBag = function(skinId: string)
			checkBag(menu, "Skin", skinId)
		end,
		hint = function(text: string)
			showToast(menu, text, true)
		end,
		layers = callbacks.layers,
	})
	local offerCallbacks: OfferBanner.Callbacks = {
		buy = function(offerId: string)
			if menu.view and remote then
				remote:FireServer("BuyOffer", offerId)
			end
		end,
		gift = function(offerId: string)
			-- Nothing to pick a player for while it can't be sold.
			local offer = EventOffers.get(offerId)
			local refusal = if offer then EventOffers.refusal(offer, nil, true) else nil
			if refusal then
				SoundPlayer.play("ui_error")
				showToast(menu, refusal, false)
			else
				menu.gifts.open(offerId, giftName(offerId))
			end
		end,
	}
	menu.event = EventPage.create(pages[EventOffers.TAB], offerCallbacks)
	menu.skins = SkinsPage.create(pages[EventOffers.SKINS_TAB], offerCallbacks)
	menu.gifts = GiftPicker.create(modal.content, function(id: string, userId: number)
		if menu.remote then
			menu.remote:FireServer("Gift", id, userId)
		end
	end)

	menu.toast = SuperheroTheme.text(
		"Toast",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.05, 0.945),
		UDim2.fromScale(0.9, 0.05),
		modal.content,
		{ strokeThickness = 2, zIndex = 30 }
	)
	menu.toast.BackgroundColor3 = COLORS.Ink
	menu.toast.Visible = false

	local function closeMenu()
		ShopMenu.close(menu)
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)

	if remote then
		remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
			onServer(menu, kind, a, b, c)
		end)
		remote:FireServer("State")
	end

	-- The rainbows drift while the menu is open.
	local drift, elapsed = 0, 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not modal.shade.Visible then
			return
		end
		elapsed += dt
		drift = (drift + dt * 0.25) % 1
		local offset = Vector2.new(drift * 2 - 1, 0)
		for _, gradient in menu.gradients do
			gradient.Offset = offset
		end
		local flow = Rainbow.flow(drift)
		if menu.limitedTab then
			menu.limitedTab.text.Color = flow
			for _, gradient in menu.limitedTab.edge.gradients do
				gradient.Color = flow
			end
			local tag = menu.limitedTab.tag
			HopTag.step(tag, elapsed)
			if tag.rainbow then
				tag.rainbow.Color = flow
			end
		end
		if menu.skinsTag then
			HopTag.step(menu.skinsTag, elapsed)
		end
		if menu.vipTag then
			HopTag.step(menu.vipTag, elapsed)
		end
		if menu.tab == EventOffers.TAB then
			menu.limitedTitle.Color = flow
			for _, gradient in menu.limitedPlaque.gradients do
				gradient.Color = flow
			end
			limitedRim.Color = flow
			limitedRim.Rotation = drift * 360
			menu.event.step(dt)
		elseif menu.tab == EventOffers.SKINS_TAB then
			menu.skins.step(dt)
		end
	end)
	-- LIMITED comes and goes while the shop is open, with what it has to sell.
	task.spawn(function()
		while true do
			task.wait(1)
			if modal.shade.Visible then
				if syncTabs(menu) then
					menu.gifts.close()
					showTab(menu, menu.tab)
					refresh(menu)
				end
				countDown(menu)
			end
		end
	end)

	loadPrices(menu)
	showTab(menu, menu.tabIds[1])
	refresh(menu)
	return menu
end

-- Opens the shop on `tab` ("Event", "Infinity", "Passes", "Skins" or "Vip"; the last one shown if nil).
function ShopMenu.open(menu: ShopMenu, tab: string?)
	syncTabs(menu)
	countDown(menu)
	showTab(menu, tab or menu.tab)
	menu.gifts.close()
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

-- The banner that sells this skin, in LIMITED or SKINS, once the shop is open.
function ShopMenu.showSkin(menu: ShopMenu, skinId: string)
	local offer = EventOffers.ofSkin(skinId)
	if offer == nil or not menu.modal.shade.Visible then
		return
	end
	local tab = EventOffers.tabOf(offer)
	if menu.tab ~= tab then
		showTab(menu, tab)
	end
	if tab == EventOffers.TAB then
		menu.event.enter(offer.id)
	else
		menu.skins.enter(offer.id)
	end
end

function ShopMenu.close(menu: ShopMenu)
	if not menu.modal.shade.Visible then
		return
	end
	menu.modal.shade.Visible = false
	menu.vip.close()
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

-- With a sealed copy of `passId` in the BAG and the pass not on: opens the BAG at it, or says where it is while a
-- reveal fills the screen. Returns whether there is one.
function ShopMenu.useSealed(menu: ShopMenu, passId: string): boolean
	if Passes.has(menu.view, passId) or Passes.sealed(menu.view, passId) == 0 then
		return false
	end
	for _, child in menu.callbacks.layers[2]:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			announce(menu, `{ShopConfig.PASSES[passId].name} IS IN YOUR BAG: USE IT THERE`)
			return true
		end
	end
	menu.callbacks.onBag(`Pass:{passId}`)
	return true
end

-- Opens Roblox's purchase for `passId`, from the shop or without it (SKIP ROLL during a recruit,
-- AUTO SELL in the Pets menu and in the BAG, 2X GEMS in PLAYTIME STREAK).
function ShopMenu.buyPass(menu: ShopMenu, passId: string)
	if not ShopMenu.useSealed(menu, passId) and menu.remote then
		menu.remote:FireServer("BuyPass", passId)
	end
end

-- USE on a sealed pass in the BAG. Callbacks.onPassUsed gets the answer.
function ShopMenu.usePass(menu: ShopMenu, passId: string)
	if menu.remote then
		menu.remote:FireServer("UsePass", passId)
	end
end

-- `passId`'s price, as Roblox has it once it's read.
function ShopMenu.passPrice(menu: ShopMenu, passId: string): number
	return price(menu, `Pass:{passId}`, ShopConfig.PASSES[passId].price)
end

function ShopMenu.isOpen(menu: ShopMenu): boolean
	return menu.modal.shade.Visible
end

-- Whether paid random items are restricted for the player (true until the server says).
function ShopMenu.restricted(menu: ShopMenu): boolean
	return menu.restricted
end

-- SUPER LUCK's refill, which the event screen sells (RaidsMenu): the server checks and prompts it.
function ShopMenu.buyRefill(menu: ShopMenu)
	if menu.remote then
		menu.remote:FireServer("BuyLuck")
	end
end

function ShopMenu.refillPrice(menu: ShopMenu): number
	return price(menu, "Refill", EventOffers.REFILL.price)
end

-- The Doom Token packs, which the event screen sells the same way (DoomPages).
function ShopMenu.buyTokens(menu: ShopMenu, packId: string)
	if menu.remote then
		menu.remote:FireServer("BuyTokens", packId)
	end
end

function ShopMenu.tokenPrice(menu: ShopMenu, pack: DoomTokens.Pack): number
	return price(menu, `Tokens:{pack.id}`, pack.price)
end

-- What `skinId` costs on its own, or nil while the shop can't sell it.
function ShopMenu.skinPrice(menu: ShopMenu, skinId: string): number?
	local offer = EventOffers.ofSkin(skinId)
	if offer == nil or EventOffers.refusal(offer, nil, false) then
		return nil
	end
	return price(menu, `Offer:{offer.id}`, offer.price)
end

-- Opens the shop at `passId`'s card and makes it flash: a locked button elsewhere (3X, SKIP, EQUIP
-- BEST, INSTANT) points here.
function ShopMenu.offer(menu: ShopMenu, passId: string)
	ShopMenu.open(menu, "Passes")
	local passCard = menu.passes[passId]
	if passCard == nil then
		return
	end
	task.defer(function()
		local grid = passCard.root.Parent
		if grid and grid:IsA("ScrollingFrame") then
			local y = passCard.root.AbsolutePosition.Y - grid.AbsolutePosition.Y + grid.CanvasPosition.Y
			grid.CanvasPosition = Vector2.new(0, math.max(0, y - grid.AbsoluteSize.Y * 0.05))
		end
		local glow = Instance.new("Frame")
		glow.Name = "Offer"
		glow.BackgroundColor3 = Color3.new(1, 1, 1)
		glow.BackgroundTransparency = 0.35
		glow.BorderSizePixel = 0
		glow.Size = UDim2.fromScale(1, 1)
		glow.ZIndex = 50
		glow.Parent = passCard.root
		local blink = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 2)
		TweenService:Create(glow, blink, { BackgroundTransparency = 1 }):Play()
		task.delay(1.3, glow.Destroy, glow)
	end)
end

-- A short message (a locked button saying which pass it needs, or what it costs): in the shop's
-- toast while it's open, over the battle otherwise.
function ShopMenu.hint(menu: ShopMenu, text: string)
	if menu.modal.shade.Visible then
		showToast(menu, text, false)
	else
		announce(menu, text)
	end
end

function ShopMenu.setData(menu: ShopMenu, view: PlayerView)
	menu.view = view
	refresh(menu)
end

return ShopMenu
