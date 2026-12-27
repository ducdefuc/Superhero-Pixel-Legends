--!strict
-- One offer's banner in the shop (Shop/EventOffers): its hero alive in a moving scene (OfferLooks) on one side,
-- and on the other what it gives, how long it's still sold, and BUY and GIFT. A stamp on its picture says what
-- kind of thing it is. LIMITED (EventPage) shows a page of them and SKINS (SkinsPage) one at a time. A skin comes
-- as a BAG item, so it stays on sale; its banner says before the purchase if the player has it, or some copies,
-- already, or not the hero who wears it. The server checks every purchase (ShopService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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
local OfferLooks = require(script.Parent.OfferLooks)

type PlayerView = PlayerDataTypes.PlayerView
type Offer = EventOffers.Offer
type Look = OfferLooks.Look
type Picture = OfferLooks.Picture
type Row = OfferLooks.Row

local COLORS = SuperheroTheme.COLORS
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local CENTER = Vector2.new(0.5, 0.5)
local scale = UDim2.fromScale
local comma = SuperheroTheme.withCommas

-- Degrees a second the seals turn, seconds between two poses and how long one is held, and seconds
-- between two sweeps of light.
local SEAL_SPEED, POSE_EVERY, POSE_SECONDS, SWEEP_EVERY = 9, 4.6, 0.95, 3.4
local EMBERS = 14
-- How far the stamp in a picture's corner leans.
local STAMP_LEAN = 24

export type Callbacks = {
	buy: (offerId: string) -> (),
	gift: (offerId: string) -> (),
}

export type Banner = {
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
	-- What's limited has the rainbow around it.
	rainbows: { UIGradient },
	-- Set so the banners don't all move alike.
	phase: number,
}

local OfferBanner = {}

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

-- `flipped`: the hero on the right. `index` only sets apart how the banners of a page move.
function OfferBanner.create(
	parent: Instance,
	offer: Offer,
	position: UDim2,
	size: UDim2,
	index: number,
	flipped: boolean,
	callbacks: Callbacks
): Banner
	local look = OfferLooks[(offer.skin or offer.hero) :: string]
	local limited = EventOffers.tabOf(offer) == EventOffers.TAB
	local heroX = if flipped then 0.745 else 0.255
	local columnAt = scale(if flipped then 0.022 else 0.497, 0)
	local rainbows: { UIGradient } = {}
	local function rainbow(object: Instance)
		table.insert(rainbows, Rainbow.paint(object))
	end

	local root = MoreKit.frame(offer.id, position, size, parent, 7)
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = look.fog
	root.ClipsDescendants = true
	SuperheroTheme.corner(root, 4)
	local rim = SuperheroTheme.stroke(root, if limited then COLORS.White else look.rowLine, 2.5)
	local bevel = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Silver, 20, 0.5)
	if limited then
		rainbow(rim)
		rainbow(bevel)
	else
		bevel.ImageColor3 = look.rim
	end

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
	seal.ImageColor3 = look.sealLight or COLORS.White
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
	-- What's limited says so and until when; a skin that's always sold, whose it is.
	if limited then
		local tag = plate("Limited", scale(0, 0.045), scale(0.4, 0.09), column, look)
		tag.BackgroundColor3 = COLORS.Ink
		rainbow(tag:FindFirstChildOfClass("UIStroke") :: UIStroke)
		rainbow(SuperheroTheme.text("Text", "LIMITED", COLORS.White, scale(0.05, 0.12), scale(0.9, 0.76), tag, {
			strokeThickness = 2,
			zIndex = 9,
		}))
	else
		local badge = SuperheroTheme.rarityBadge({
			name = "Rarity",
			position = scale(0, 0.045),
			size = scale(0.4, 0.09),
			parent = column,
			cornerPixels = 4,
			strokeThickness = 2,
			textStrokeThickness = 2,
			zIndex = 8,
		})
		SuperheroTheme.setRarityBadge(badge, HeroDefinitions[EventOffers.heroOf(offer)].rarity)
	end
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
		pose = SpriteSheets.heroes[look.sheet].ultimate,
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
		rainbows = rainbows,
		phase = index * 1.7,
	}
end

-- The countdown.
function OfferBanner.tick(banner: Banner)
	local offer = banner.offer
	local left = EventOffers.left(offer)
	banner.clock.Text = if left == nil
		then `FOR {heroName(offer)}`
		elseif offer.event == nil then `NEW SKIN IN {EventClock.text(left)}`
		elseif left > 0 then `ENDS IN {EventClock.text(left)}`
		else "THE EVENT IS OVER"
end

-- Shows the latest data; `robux` is the offer's price on Roblox.
function OfferBanner.refresh(banner: Banner, view: PlayerView?, robux: number)
	local offer = banner.offer
	local owned = view ~= nil and EventOffers.owned(offer, view)
	banner.sells = not owned and offer.productId ~= 0
	local price = `R$ {comma(robux)}`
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
	OfferBanner.tick(banner)
end

-- Moves everything on it; `flow` is the rainbow now, for what's limited.
function OfferBanner.animate(banner: Banner, elapsed: number, flow: ColorSequence)
	for _, gradient in banner.rainbows do
		gradient.Color = flow
	end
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

function OfferBanner.enter(banner: Banner)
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

return OfferBanner
