--!strict
-- The shop's LIMITED tab (docs/EMPEROR_GOD.md, "Prices and what they buy"), there only while a limited event
-- runs. Every offer (EventOffers.LIST) has a banner as big as the page, one under the other: its hero alive in
-- a moving scene on one side, and on the other how long it's still sold, what it gives, and BUY and GIFT.
-- A stamp on its picture says what kind of thing it is. Scrolling stops at a whole banner, and the blue bar
-- under them goes to the next. A skin comes as a BAG item, so it stays on sale; its banner says before the
-- purchase if the player has it, or some copies, already, or not the hero who wears it. The server checks every
-- purchase (ShopService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView
type Offer = EventOffers.Offer
type Picture = { image: string, size: Vector2 }

local COLORS = SuperheroTheme.COLORS
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local CENTER = Vector2.new(0.5, 0.5)
local scale = UDim2.fromScale
local rgb = Color3.fromRGB
local comma = SuperheroTheme.withCommas

-- How much of the page the banners get; the bar to the next one has the rest.
local BANNERS_HEIGHT = 0.904
-- Degrees a second the seals turn, seconds between two poses and how long one is held, and seconds
-- between two sweeps of light.
local SEAL_SPEED, POSE_EVERY, POSE_SECONDS, SWEEP_EVERY = 9, 4.6, 0.95, 3.4
local EMBERS = 14
-- How far the stamp in a picture's corner leans.
local STAMP_LEAN = 24
-- Scrolling settles on a banner after this long without moving. Less than SLIP of a banner goes back.
local SETTLE_SECONDS, SLIP = 0.16, 0.04

export type Callbacks = {
	buy: (offerId: string) -> (),
	gift: (offerId: string) -> (),
}

-- What an offer's banner looks like, by the skin or hero it sells.
type Row = { icon: string, title: string, line: string }
type Look = {
	-- The hero's sheet (SpriteSheets.heroes) and the frame of the pose they strike.
	sheet: string,
	pose: number,
	map: string,
	light: Color3,
	-- Behind the texts, the name's three colors, and the rows.
	fog: Color3,
	name: { Color3 },
	rowTop: Color3,
	rowDeep: Color3,
	rowLine: Color3,
	rim: Color3,
	seal: Picture,
	burst: Picture,
	ember: Picture,
	rows: { Row },
}

type Banner = {
	offer: Offer,
	root: Frame,
	column: Frame,
	columnAt: UDim2,
	flash: Frame,
	arena: ImageLabel,
	seal: ImageLabel,
	burst: ImageLabel,
	stamp: Frame,
	stampScale: UIScale,
	stampLean: number,
	pose: number,
	sprite: IdleSprite.AnimatedSprite,
	embers: { ImageLabel },
	sweep: Frame,
	clock: TextLabel,
	buy: SuperheroTheme.ArcadeButton,
	buyScale: UIScale,
	-- BUY swells while it can be pressed.
	sells: boolean,
	gift: SuperheroTheme.ArcadeButton?,
	note: TextLabel,
	noteText: string,
	-- Set so the banners don't all move alike.
	phase: number,
}

export type EventPage = {
	-- Shows the latest data; `priceOf` gives an offer's Robux price.
	refresh: (view: PlayerView?, priceOf: (offer: Offer) -> number) -> (),
	-- Moves everything and counts down, each frame the shop is open on this tab.
	step: (dt: number) -> (),
	-- The tab was just opened: `offerId`'s banner (the first if nil) makes its entrance.
	enter: (offerId: string?) -> (),
}

local EventPage = {}

local demise = SpriteSheets.heroes.DrDemice.ultimateEffects
local emperor = SpriteSheets.heroes.EmperorGod.ultimateEffects
local emperorBoss = SpriteSheets.enemies.EmperorGodBoss.ultimateEffects :: { [string]: Picture }

local LOOKS: { [string]: Look } = {
	EmperorGod = {
		sheet = "EmperorGod",
		pose = SpriteSheets.heroes.EmperorGod.ultimate,
		map = "EmperorGodMap",
		light = rgb(206, 190, 160),
		fog = rgb(16, 11, 5),
		name = { rgb(255, 250, 214), COLORS.Gold, rgb(230, 134, 24) },
		rowTop = rgb(74, 55, 23),
		rowDeep = rgb(30, 22, 11),
		rowLine = COLORS.Gold,
		rim = COLORS.GoldLight,
		seal = emperorBoss.sealGrand,
		burst = emperor.nova,
		ember = emperorBoss.mote,
		rows = {
			{
				icon = UiIcons.Atk,
				title = `+{math.round(SkinDefinitions.EmperorGod.bonus * 100)}% HP AND ATTACK`,
				line = "WHILE DR DEMISE WEARS IT",
			},
			{ icon = UiIcons.Star, title = "WHITE AND GOLD", line = "HIS NEW LOOK IN EVERY MODE" },
			{ icon = UiIcons.Spark, title = "GOLDEN ULTIMATE", line = "DOOM'S JUDGEMENT IN GOLD" },
		},
	},
	DrDemice = {
		sheet = "DrDemice",
		pose = SpriteSheets.heroes.DrDemice.ultimate,
		map = "RaidDrDemiseMap",
		light = rgb(206, 232, 214),
		fog = rgb(4, 15, 14),
		name = { rgb(236, 255, 214), rgb(110, 246, 120), rgb(18, 158, 84) },
		rowTop = rgb(22, 74, 50),
		rowDeep = rgb(8, 30, 25),
		rowLine = COLORS.Emerald,
		rim = COLORS.EmeraldLight,
		seal = demise.innerRune,
		burst = demise.nova,
		ember = demise.ember,
		rows = {
			{ icon = UiIcons.DivineStar, title = "A DIVINE HERO, YOURS NOW", line = "NO RECRUITING, NO LUCK NEEDED" },
			{ icon = UiIcons.Atk, title = "DOOM'S JUDGEMENT", line = "HITS, WEAKENS AND SEALS EVERY ENEMY" },
			{ icon = UiIcons.Hp, title = "SORCERY AND SCIENCE", line = "NO DEBUFF WORKS ON HIM" },
		},
	},
}

local function heroName(offer: Offer): string
	return string.upper(HeroStats.displayName(EventOffers.heroOf(offer)))
end

local function picture(
	parent: Instance,
	name: string,
	art: Picture,
	at: UDim2,
	size: UDim2,
	z: number,
	byHeight: boolean?
): ImageLabel
	local made = SuperheroTheme.icon(name, art.image, at, size, parent, false)
	made.AnchorPoint = CENTER
	made.ZIndex = z
	if byHeight then
		made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	end
	return made
end

-- A dark wash that's `from` see-through on one side and `to` on the other.
local function wash(parent: Frame, color: Color3, rotation: number, from: number, to: number)
	local layer = MoreKit.frame("Wash", scale(0, 0), scale(1, 1), parent, 3)
	layer.BackgroundTransparency = 0
	layer.BackgroundColor3 = color
	local fade = Instance.new("UIGradient")
	fade.Rotation = rotation
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, from),
		NumberSequenceKeypoint.new(0.5, from + (to - from) * 0.42),
		NumberSequenceKeypoint.new(1, to),
	})
	fade.Parent = layer
end

local function plate(name: string, position: UDim2, size: UDim2, parent: Frame, look: Look): Frame
	local made = MoreKit.frame(name, position, size, parent, 8)
	made.BackgroundTransparency = 0
	made.BackgroundColor3 = COLORS.White
	SuperheroTheme.corner(made, 4)
	SuperheroTheme.gradient(made, look.rowTop, look.rowDeep, 90)
	SuperheroTheme.stroke(made, look.rowLine, 1.8)
	return made
end

-- A picture with a big and a small line beside it.
local function row(name: string, item: Row, position: UDim2, size: UDim2, icon: number, parent: Frame, look: Look)
	local made = plate(name, position, size, parent, look)
	local art = SuperheroTheme.icon("Icon", item.icon, scale(icon * 0.52, 0.5), scale(icon * 0.86, 0.8), made, false)
	art.AnchorPoint = CENTER
	art.ZIndex = 9
	SuperheroTheme.text("Title", item.title, COLORS.White, scale(icon, 0.1), scale(0.97 - icon, 0.48), made, {
		align = LEFT,
		strokeThickness = 1.8,
		zIndex = 9,
	})
	SuperheroTheme.text("Line", item.line, look.name[1], scale(icon, 0.61), scale(0.97 - icon, 0.28), made, {
		align = LEFT,
		strokeThickness = 1.3,
		zIndex = 9,
	})
end

-- A pixel arrow that points down (turned over, up): ink rows with white ones on them.
local function pixelArrow(name: string, x: number, parent: Instance): Frame
	local arrow = MoreKit.frame(name, scale(x, 0.42), scale(0.75, 0.55), parent, 12)
	arrow.AnchorPoint = CENTER
	arrow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local function row(y: number, width: number, height: number, color: Color3, z: number)
		local piece = MoreKit.frame("Row", scale(0.5 - width / 22, y / 7), scale(width / 11, height / 7), arrow, z)
		piece.BackgroundTransparency = 0
		piece.BackgroundColor3 = color
	end
	for index = 0, 4 do
		row(index, 11 - 2 * index, if index == 0 then 2 else 2.05, COLORS.Ink, 1)
	end
	for index = 0, 3 do
		row(index + 1, 9 - 2 * index, 1.05, COLORS.White, 2)
	end
	row(5, 1, 1, COLORS.White, 2)
	return arrow
end

-- What kind of thing an offer is, stamped on the outer corner of its picture. A hero's is in the colors of its
-- rarity.
local function kindStamp(offer: Offer, parent: Frame, flipped: boolean): (Frame, UIScale)
	local x = if offer.hero then 0.115 else 0.095
	local badge = SuperheroTheme.rarityBadge({
		name = "Kind",
		-- A longer one stands a little further in, clear of the banner's edges.
		position = scale(if flipped then 1 - x else x, if offer.hero then 0.185 else 0.15),
		size = scale(if offer.hero then 0.2 else 0.15, 0.095),
		parent = parent,
		cornerPixels = 4,
		strokeThickness = 2.4,
		textStrokeThickness = 2.2,
		zIndex = 13,
	})
	if offer.hero then
		local rarity = HeroDefinitions[offer.hero].rarity
		SuperheroTheme.setRarityBadge(badge, rarity)
		badge.label.Text = `{string.upper(rarity)} HERO`
	else
		local bundle = offer.infinityGems > 0
		badge.label.Text = if bundle then "BUNDLE" else "SKIN"
		badge.gradient.Color = if bundle
			then ColorSequence.new(COLORS.CrimsonLight, COLORS.CrimsonDeep)
			else ColorSequence.new(COLORS.PurpleLight, COLORS.PurpleDeep)
		badge.stroke.Color = COLORS.White
	end
	badge.root.AnchorPoint = CENTER
	local size = Instance.new("UIScale")
	size.Parent = badge.root
	return badge.root, size
end

function EventPage.create(page: Frame, callbacks: Callbacks): EventPage
	local count = #EventOffers.LIST
	local rainbows: { UIGradient } = {}
	local function rainbow(object: Instance)
		table.insert(rainbows, Rainbow.paint(object))
	end

	-- The canvas is measured in the size of what holds the scroll, so that's exactly one banner.
	local window = MoreKit.frame("Window", scale(0, 0), scale(1, BANNERS_HEIGHT), page, 6)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Banners"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = scale(1, 1)
	scroll.CanvasSize = scale(0, count)
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = COLORS.Gold
	scroll.ZIndex = 6
	scroll.Parent = window

	local function build(offer: Offer, index: number): Banner
		local look = LOOKS[(offer.skin or offer.hero) :: string]
		-- The hero changes sides from one banner to the next.
		local flipped = index % 2 == 0
		local heroX = if flipped then 0.745 else 0.255
		local columnAt = scale(if flipped then 0.022 else 0.497, 0)

		local root = MoreKit.frame(offer.id, scale(0, (index - 1) / count), scale(1, 1 / count), scroll, 7)
		-- Clear of the scroll bar and of the next banner.
		root.Size = UDim2.new(1, -9, 1 / count, -5)
		root.BackgroundTransparency = 0
		root.BackgroundColor3 = look.fog
		root.ClipsDescendants = true
		SuperheroTheme.corner(root, 4)
		local rim = SuperheroTheme.stroke(root, COLORS.White, 2.5)
		rainbow(rim)
		rainbow(SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Silver, 20, 0.5))

		local arena = SuperheroTheme.icon(
			"Arena",
			SpriteSheets.backgrounds[look.map].image,
			scale(0.5, 0.5),
			scale(1.08, 1.08),
			root,
			false
		)
		arena.AnchorPoint = CENTER
		arena.ScaleType = Enum.ScaleType.Crop
		arena.ImageColor3 = look.light
		arena.ZIndex = 2
		wash(root, look.fog, if flipped then 180 else 0, 0.94, 0.2)
		wash(root, look.fog, 90, 0.98, 0.45)

		local glow = picture(
			root,
			"Glow",
			{ image = "rbxasset://textures/glow.png", size = Vector2.one },
			scale(heroX, 0.5),
			scale(1.9, 1.9),
			4,
			true
		)
		glow.ResampleMode = Enum.ResamplerMode.Default
		glow.ImageColor3 = look.name[2]
		glow.ImageTransparency = 0.45
		local seal = picture(root, "Seal", look.seal, scale(heroX, 0.5), scale(1.12, 1.12), 5, true)
		local burst = picture(root, "Burst", look.burst, scale(heroX, 0.5), scale(1, 1), 6, true)
		burst.ImageTransparency = 1
		local sprite = IdleSprite.make(
			"Hero",
			root,
			scale(heroX, 0.525),
			scale(0.5, 0.94),
			8,
			flipped,
			0.012,
			2.1,
			index * 1.3,
			look.rim
		)
		IdleSprite.setHero(sprite, look.sheet)
		local stamp, stampScale = kindStamp(offer, root, flipped)
		local embers = {}
		for ember = 1, EMBERS do
			table.insert(embers, picture(root, `Ember{ember}`, look.ember, scale(0, 0), scale(0.07, 0.07), 11, true))
		end

		-- A band of light that crosses the banner.
		local sweep = MoreKit.frame("Sweep", scale(-0.4, 0.5), scale(0.13, 1.7), root, 18)
		sweep.AnchorPoint = CENTER
		sweep.Rotation = 17
		sweep.BackgroundTransparency = 0
		sweep.BackgroundColor3 = COLORS.White
		local beam = Instance.new("UIGradient")
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = sweep

		local column = MoreKit.frame("Texts", columnAt, scale(0.481, 1), root, 12)
		local tag = plate("Limited", scale(0, 0.045), scale(0.4, 0.09), column, look)
		tag.BackgroundColor3 = COLORS.Ink
		rainbow(tag:FindFirstChildOfClass("UIStroke") :: UIStroke)
		rainbow(SuperheroTheme.text("Text", "LIMITED", COLORS.White, scale(0.05, 0.12), scale(0.9, 0.76), tag, {
			strokeThickness = 2,
			zIndex = 9,
		}))
		local clock = SuperheroTheme.text("EndsIn", "", COLORS.White, scale(0.43, 0.058), scale(0.57, 0.064), column, {
			align = RIGHT,
			strokeThickness = 2,
			zIndex = 9,
		})
		local name = SuperheroTheme.text("Name", offer.name, COLORS.White, scale(0, 0.152), scale(1, 0.135), column, {
			strokeThickness = 3,
			zIndex = 9,
		})
		SuperheroTheme.triGradient(name, look.name[1], look.name[2], look.name[3])

		if offer.infinityGems > 0 and offer.skin then
			local skin = SkinDefinitions[offer.skin]
			row("Skin", {
				icon = UiIcons.Star,
				title = `{string.upper(skin.name)} SKIN`,
				line = `+{math.round(skin.bonus * 100)}% HP AND ATTACK FOR {heroName(offer)}`,
			}, scale(0, 0.31), scale(1, 0.145), 0.13, column, look)
			for part, item in
				{
					{ icon = UiIcons.InfinityGem, title = comma(offer.infinityGems), line = "INFINITY GEMS" },
					{ icon = UiIcons.Gem, title = comma(offer.gems), line = "GEMS" },
					{ icon = UiIcons.Ore, title = comma(offer.ore), line = "ORE" },
					{ icon = UiIcons.Emblem, title = comma(offer.emblemTokens), line = "EMBLEM TOKENS" },
				}
			do
				local at = scale((part - 1) % 2 * 0.51, 0.477 + (part - 1) // 2 * 0.15)
				row(`Part{part}`, item, at, scale(0.49, 0.133), 0.26, column, look)
			end
		else
			for line, item in look.rows do
				row(`Row{line}`, item, scale(0, 0.31 + (line - 1) * 0.151), scale(1, 0.137), 0.13, column, look)
			end
		end
		local noteText = if offer.hero
			then "THE EMPEROR GOD SKIN IS SOLD ON ITS OWN"
			elseif offer.infinityGems > 0 then "ALL OF THIS IN ONE BUY"
			else "GOES IN YOUR BAG: USE IT OR TRADE IT"
		local note = SuperheroTheme.text("Note", noteText, COLORS.White, scale(0, 0.777), scale(1, 0.05), column, {
			strokeThickness = 1.5,
			zIndex = 9,
		})

		local gift: SuperheroTheme.ArcadeButton? = nil
		if offer.gift then
			local button = MoreKit.button("Gift", "GIFT", scale(0.73, 0.842), scale(0.27, 0.125), column, "Purple", 15)
			button.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				callbacks.gift(offer.id)
			end)
			gift = button
		end
		local width = if gift then 0.71 else 1
		local buy = MoreKit.button("Buy", "", scale(width / 2, 0.9045), scale(width, 0.125), column, "Green", 15)
		buy.root.AnchorPoint = CENTER
		buy.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			callbacks.buy(offer.id)
		end)
		local buyScale = Instance.new("UIScale")
		buyScale.Parent = buy.root

		local flash = MoreKit.frame("Flash", scale(0, 0), scale(1, 1), root, 19)
		flash.BackgroundColor3 = look.name[1]
		return {
			offer = offer,
			root = root,
			column = column,
			columnAt = columnAt,
			flash = flash,
			arena = arena,
			seal = seal,
			burst = burst,
			stamp = stamp,
			stampScale = stampScale,
			stampLean = if flipped then STAMP_LEAN else -STAMP_LEAN,
			pose = look.pose,
			sprite = sprite,
			embers = embers,
			sweep = sweep,
			clock = clock,
			buy = buy,
			buyScale = buyScale,
			sells = false,
			gift = gift,
			note = note,
			noteText = noteText,
			phase = index * 1.7,
		}
	end

	local banners: { Banner } = {}
	for index, offer in EventOffers.LIST do
		table.insert(banners, build(offer, index))
	end

	-- The bar under the banners: what comes next, or back up from the last one. Blue, with arrows that point
	-- the way and which banner of how many this is, so it's plain that there are more.
	local nextBar = MoreKit.button("Next", "", scale(0, 0.916), scale(1, 0.084), page, "Blue", 9)
	local arrows = { pixelArrow("ArrowLeft", 0.29, nextBar.root), pixelArrow("ArrowRight", 0.71, nextBar.root) }
	local countText = SuperheroTheme.text("Count", "", COLORS.White, scale(0.9, 0.14), scale(0.08, 0.6), nextBar.root, {
		strokeThickness = 2,
		zIndex = 12,
	})

	-- The banner the scroll last settled on.
	local settled = 1
	local slide: Tween? = nil
	local function showNext()
		local coming = banners[settled + 1]
		nextBar.setText(if coming then `NEXT: {coming.offer.name}` else "BACK TO THE FIRST")
		for _, arrow in arrows do
			arrow.Rotation = if coming then 0 else 180
		end
		countText.Text = `{settled}/{count}`
	end
	-- A banner's entrance: a flash, the hero lands, the texts slide in and the stamp comes down.
	local function entrance(banner: Banner)
		banner.flash.BackgroundTransparency = 0.25
		TweenService:Create(banner.flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
		banner.sprite.scale.Scale = 0.72
		TweenService:Create(banner.sprite.scale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		banner.stampScale.Scale = 2.2
		TweenService:Create(banner.stampScale, TweenInfo.new(0.42, Enum.EasingStyle.Bounce), { Scale = 1 }):Play()
		local from = if banner.columnAt.X.Scale > 0.3 then 0.07 else -0.07
		banner.column.Position = banner.columnAt + scale(from, 0)
		TweenService:Create(banner.column, TweenInfo.new(0.35, Enum.EasingStyle.Quart), { Position = banner.columnAt })
			:Play()
	end
	local function goTo(index: number)
		local moved = index ~= settled
		settled = index
		showNext()
		local made = TweenService:Create(
			scroll,
			TweenInfo.new(0.32, Enum.EasingStyle.Quart),
			{ CanvasPosition = Vector2.new(0, (index - 1) * scroll.AbsoluteWindowSize.Y) }
		)
		slide = made
		made:Play()
		if moved then
			entrance(banners[index])
		end
	end
	nextBar.root.Activated:Connect(function()
		SoundPlayer.play("ui_tab")
		goTo(if settled < count then settled + 1 else 1)
	end)

	-- While a finger or the mouse holds the page or its scroll bar, it goes where they take it.
	local touches = 0
	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			touches += 1
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			touches = math.max(0, touches - 1)
		end
	end)
	local function held(): boolean
		return touches > 0 or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
	end
	local lastY, still, lastHeight = 0, 0, 0
	local function settle(dt: number)
		local height = scroll.AbsoluteWindowSize.Y
		if height ~= lastHeight then
			-- The window is still growing open, or the screen was resized.
			lastHeight = height
			if slide then
				slide:Cancel()
			end
			scroll.CanvasPosition = Vector2.new(0, (settled - 1) * height)
			return
		end
		if slide and slide.PlaybackState == Enum.PlaybackState.Playing then
			return
		end
		local y = scroll.CanvasPosition.Y
		if held() or math.abs(y - lastY) > 0.5 then
			lastY, still = y, 0
			return
		end
		still += dt
		if still < SETTLE_SECONDS or height < 1 then
			return
		end
		still = 0
		local off = y / height + 1 - settled
		if math.abs(off) * height > 1 then
			local by = math.sign(off) * math.floor(math.abs(off) + 1 - SLIP)
			goTo(math.clamp(settled + by, 1, count))
		end
	end

	local function tick()
		for _, banner in banners do
			local left = EventClock.left(banner.offer.event)
			banner.clock.Text = if left > 0 then `ENDS IN {EventClock.text(left)}` else "THE EVENT IS OVER"
		end
	end

	local function refresh(view: PlayerView?, priceOf: (offer: Offer) -> number)
		for _, banner in banners do
			local offer = banner.offer
			local owned = view ~= nil and EventOffers.owned(offer, view)
			banner.sells = not owned and offer.productId ~= 0
			local price = `R$ {comma(priceOf(offer))}`
			banner.buy.setText(if owned then "OWNED" elseif banner.sells then price else `{price} - NOT ON SALE YET`)
			banner.buy.setPalette(MoreKit.PALETTES[if banner.sells then "Green" else "Slate"])
			if banner.gift then
				banner.gift.setPalette(MoreKit.PALETTES[if offer.giftProductId == 0 then "Slate" else "Purple"])
			end
			local copies, used, waits = 0, false, false
			if view and offer.skin then
				copies = view.skinItems[offer.skin] or 0
				used = view.skins[offer.skin] == true
				waits = EventOffers.waits(offer, view.heroes)
			end
			banner.note.Text = if copies > 0
				then `YOU HAVE {comma(copies)} OF THIS SKIN IN YOUR BAG`
				elseif used then "YOU HAVE THIS SKIN: ONE MORE IS FOR TRADING"
				elseif waits then `YOU DON'T HAVE {heroName(offer)} YET: THE SKIN WAITS IN YOUR BAG`
				else banner.noteText
			banner.note.TextColor3 = if copies > 0 or used
				then COLORS.GoldLight
				elseif waits then COLORS.CrimsonLight
				else COLORS.White
		end
		tick()
	end

	local function animate(banner: Banner, elapsed: number)
		local at = elapsed + banner.phase
		banner.arena.Position = scale(0.5 + math.sin(at * 0.22) * 0.035, 0.5 + math.cos(at * 0.17) * 0.03)
		banner.seal.Rotation = at * SEAL_SPEED % 360
		banner.seal.ImageTransparency = 0.16 + 0.14 * math.sin(at * 1.6)
		banner.stamp.Rotation = banner.stampLean + math.sin(at * 2.4) * 2

		-- Now and then they strike their ultimate's pose, with a burst behind them.
		local since = at % POSE_EVERY
		local posing = since < POSE_SECONDS
		IdleSprite.tick(banner.sprite, elapsed, if posing then banner.pose else nil)
		local spread = math.min(1, since / POSE_SECONDS)
		local size = 0.5 + 1.1 * (1 - (1 - spread) ^ 3)
		banner.burst.Size = scale(size, size)
		banner.burst.ImageTransparency = if posing then 0.1 + 0.9 * spread else 1

		local heroX = banner.sprite.basePos.X.Scale
		for index, ember in banner.embers do
			local seed = index * 0.618 % 1
			local life = (at * (0.13 + 0.1 * seed) + index * 0.37) % 1
			local x = heroX + (seed - 0.5) * 0.52 + math.sin(at * 1.3 + index) * 0.012
			ember.Position = scale(x, 1.03 - life * 1.06)
			ember.ImageTransparency = 1 - 0.95 * math.sin(life * math.pi)
			ember.Rotation = at * 40 + index * 50
			local wide = 0.035 + 0.05 * seed
			ember.Size = scale(wide, wide)
		end

		local across = math.min(1, at % SWEEP_EVERY / 0.85)
		banner.sweep.Position = scale(-0.2 + 1.4 * across, 0.5)
		banner.sweep.Visible = across < 1
		banner.buyScale.Scale = if banner.sells then 1.015 + 0.02 * math.sin(at * 4) else 1
	end

	local elapsed, waited = 0, 0
	local function step(dt: number)
		elapsed += dt
		settle(dt)
		local flow = Rainbow.flow(elapsed * 0.28)
		for _, gradient in rainbows do
			gradient.Color = flow
		end
		local nod = 0.42 + 0.08 * math.sin(elapsed * 5)
		for _, arrow in arrows do
			arrow.Position = scale(arrow.Position.X.Scale, nod)
		end
		local top = scroll.CanvasPosition.Y / math.max(1, scroll.AbsoluteWindowSize.Y)
		for index, banner in banners do
			-- Only what's in sight.
			if math.abs(index - 1 - top) < 1 then
				animate(banner, elapsed)
			end
		end
		waited += dt
		if waited >= 0.25 then
			waited = 0
			tick()
		end
	end

	local function enter(offerId: string?)
		if slide then
			slide:Cancel()
		end
		settled = 1
		for index, banner in banners do
			if banner.offer.id == offerId then
				settled = index
			end
		end
		scroll.CanvasPosition = Vector2.new(0, (settled - 1) * scroll.AbsoluteWindowSize.Y)
		showNext()
		entrance(banners[settled])
	end

	showNext()
	return { refresh = refresh, step = step, enter = enter }
end

return EventPage
