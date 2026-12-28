--!strict
-- The shop's SKINS tab (docs/SKINS.md), always there: the skins that are on sale for good. A row of cards along
-- the bottom has every one of them; the one that's picked has its banner (OfferBanner) above it, with BUY and
-- GIFT. A card is its banner in small: the skin's own place, light and ring (OfferLooks) behind its hero. The
-- picked one stands out in gold, and a chip says if the player has the skin already, a copy in the BAG, or what
-- it costs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local OfferBanner = require(script.Parent.OfferBanner)
local OfferLooks = require(script.Parent.OfferLooks)

type Offer = EventOffers.Offer

local COLORS = SuperheroTheme.COLORS
local CENTER = Vector2.new(0.5, 0.5)
local scale = UDim2.fromScale

-- How much of the page the banner gets, and where the cards begin.
local STAGE_HEIGHT, ROW_TOP = 0.735, 0.745
-- How many cards fit in the row; with more it scrolls. The gap between two is a share of a card's place.
local IN_SIGHT, GAP = 7, 0.08
-- A card's height in the row, which leaves room for the picked one to grow.
local CARD_HEIGHT = 0.87
-- How big a card is when it's picked and when the mouse is on it, and how dark the ones not picked are.
local PICKED, HOVERED, RESTING = 1.07, 1.035, Color3.fromRGB(200, 200, 212)
-- Degrees a second the rings turn, and seconds between two runs of light along the row, over one card and to the
-- next.
local RING_SPEED, LIGHT_EVERY, LIGHT_SECONDS, LIGHT_STEP = 10, 4.2, 0.6, 0.13

export type SkinsPage = {
	-- Shows the prices; `priceOf` gives an offer's Robux price.
	refresh: (priceOf: (offer: Offer) -> number) -> (),
	-- Moves the banner, each frame the shop is open on this tab.
	step: (dt: number) -> (),
	-- The tab was just opened: `offerId`'s banner (the last one looked at if nil) makes its entrance.
	enter: (offerId: string?) -> (),
}

type Card = {
	root: TextButton,
	zoom: UIScale,
	frame: UIStroke,
	bevel: ImageLabel,
	-- What gets darker while it isn't picked, and what it's like when it is.
	lit: { { image: ImageLabel, color: Color3 } },
	ring: ImageLabel,
	art: ImageLabel,
	artAt: UDim2,
	beam: Frame,
	foot: UIGradient,
	price: TextLabel,
	rim: Color3,
}

local SkinsPage = {}

local FOOT_INK = ColorSequence.new(COLORS.Ink)
local FOOT_GOLD = ColorSequence.new(COLORS.Gold, COLORS.AmberDeep)

local function buildCard(offer: Offer, order: number, count: number, row: ScrollingFrame): Card
	local skinId = offer.skin :: string
	local look = OfferLooks[skinId]
	local cell = 1 / math.max(count, IN_SIGHT)
	local root = Instance.new("TextButton")
	root.Name = skinId
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AnchorPoint = CENTER
	root.Position = scale((order - 0.5) * cell, 0.5)
	root.Size = scale(cell * (1 - GAP), CARD_HEIGHT)
	root.ZIndex = 8
	root.Parent = row
	local zoom = Instance.new("UIScale")
	zoom.Parent = root

	-- Everything in it is cut at its edge; the chip on the root isn't.
	local body = MoreKit.frame("Body", scale(0, 0), scale(1, 1), root, 1)
	body.BackgroundTransparency = 0
	body.BackgroundColor3 = look.fog
	body.ClipsDescendants = true
	SuperheroTheme.corner(body, 4)
	local frame = SuperheroTheme.stroke(body, COLORS.Ink, 2)

	local lit = {}
	local function picture(name: string, image: string, at: UDim2, size: UDim2, z: number, color: Color3): ImageLabel
		local made = SuperheroTheme.icon(name, image, at, size, body, false)
		made.AnchorPoint = CENTER
		made.ImageColor3 = color
		made.ZIndex = z
		table.insert(lit, { image = made, color = color })
		return made
	end
	local map =
		picture("Map", SpriteSheets.backgrounds[look.map].image, scale(0.5, 0.5), scale(1.1, 1.1), 1, look.light)
	map.ScaleType = Enum.ScaleType.Crop
	local glow = picture("Glow", "rbxasset://textures/glow.png", scale(0.5, 0.42), scale(1.9, 1.9), 2, look.name[2])
	glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glow.ResampleMode = Enum.ResamplerMode.Default
	glow.ImageTransparency = 0.35
	local ringColor = look.sealLight or COLORS.White
	local ring = picture("Ring", look.seal.image, scale(0.5, 0.42), scale(1.15, 1.15), 3, ringColor)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.ImageTransparency = 0.35
	-- The hero from the head down, as wide as the card: the legs are behind the name and past the edge.
	local card = SpriteSheets.heroes[look.sheet].card
	local wide = 0.84
	local art =
		picture("Art", card.image, scale(0.5, 0.05), scale(wide, wide * card.size.Y / card.size.X), 4, COLORS.White)
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.SizeConstraint = Enum.SizeConstraint.RelativeXX

	local beam = MoreKit.frame("Beam", scale(-0.4, 0.5), scale(0.24, 1.8), body, 5)
	beam.AnchorPoint = CENTER
	beam.Rotation = 17
	beam.BackgroundTransparency = 0
	beam.BackgroundColor3 = COLORS.White
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = beam

	-- The name, on a dark foot that turns gold when it's picked, with a line in the skin's color over it.
	local foot = MoreKit.frame("Foot", scale(0, 0.74), scale(1, 0.26), body, 6)
	foot.BackgroundTransparency = 0.12
	foot.BackgroundColor3 = COLORS.White
	local footFill = Instance.new("UIGradient")
	footFill.Rotation = 90
	footFill.Color = FOOT_INK
	footFill.Parent = foot
	local line = MoreKit.frame("Line", scale(0, 0), UDim2.new(1, 0, 0, 2), foot, 1)
	line.BackgroundTransparency = 0
	line.BackgroundColor3 = look.rowLine
	local bevel = SuperheroTheme.cardBevel(body, UiIcons.Slices.Raid.Silver, 8, 0.36)
	-- Over the bevel: on the smallest phone a long name is as wide as the card, and the corners would cover its ends.
	local name = string.upper(SkinDefinitions[skinId].name)
	SuperheroTheme.text("Name", name, COLORS.White, scale(0.04, 0.775), scale(0.92, 0.185), body, {
		strokeThickness = 1.8,
		zIndex = 9,
	})

	-- The price in its corner, and no further out: the row would cut it on the picked card. Always the price, also
	-- for who has the skin (owner, 2026-12-28).
	local chip = MoreKit.frame("Price", scale(0, 0), scale(0.52, 0.21), root, 3)
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = COLORS.White
	SuperheroTheme.corner(chip, 3)
	SuperheroTheme.stroke(chip, COLORS.Ink, 1.8)
	SuperheroTheme.gradient(chip, COLORS.SlateDeep, COLORS.Ink, 90)
	local price = SuperheroTheme.text("Text", "", COLORS.White, scale(0.06, 0.06), scale(0.88, 0.88), chip, {
		strokeThickness = 1.4,
		zIndex = 2,
	})
	return {
		root = root,
		zoom = zoom,
		frame = frame,
		bevel = bevel,
		lit = lit,
		ring = ring,
		art = art,
		artAt = art.Position,
		beam = beam,
		foot = footFill,
		price = price,
		rim = look.rim,
	}
end

local function grow(card: Card, size: number)
	TweenService:Create(card.zoom, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = size }):Play()
end

-- Dresses the card as the picked one, or as one of the others.
local function showPicked(card: Card, picked: boolean)
	card.root.ZIndex = if picked then 9 else 8
	card.frame.Color = if picked then COLORS.GoldLight else COLORS.Ink
	card.frame.Thickness = if picked then 3 else 2
	card.bevel.Image = if picked then UiIcons.Slices.Raid.Gold else UiIcons.Slices.Raid.Silver
	card.bevel.ImageColor3 = if picked then COLORS.White else card.rim:Lerp(COLORS.Ink, 0.25)
	card.foot.Color = if picked then FOOT_GOLD else FOOT_INK
	for _, part in card.lit do
		local color = part.color
		part.image.ImageColor3 = if picked
			then color
			else Color3.new(color.R * RESTING.R, color.G * RESTING.G, color.B * RESTING.B)
	end
	grow(card, if picked then PICKED else 1)
end

function SkinsPage.create(page: Frame, callbacks: OfferBanner.Callbacks): SkinsPage
	local offers = EventOffers.inTab(EventOffers.SKINS_TAB)
	local stage = MoreKit.frame("Stage", scale(0, 0), scale(1, STAGE_HEIGHT), page, 6)
	local row = Instance.new("ScrollingFrame")
	row.Name = "Skins"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Position = scale(0, ROW_TOP)
	row.Size = scale(1, 1 - ROW_TOP)
	row.CanvasSize = scale(math.max(1, #offers / IN_SIGHT), 0)
	row.ScrollingDirection = Enum.ScrollingDirection.X
	row.ScrollBarThickness = if #offers > IN_SIGHT then 5 else 0
	row.ScrollBarImageColor3 = COLORS.Gold
	row.ZIndex = 7
	row.Parent = page

	local cards: { Card } = {}
	-- Each banner is made the first time it's looked at.
	local banners: { [number]: OfferBanner.Banner } = {}
	local chosen = 1
	local priceNow = function(offer: Offer): number
		return offer.price
	end

	local function choose(index: number)
		chosen = index
		local offer = offers[index]
		local banner = banners[index]
		if banner == nil then
			banner = OfferBanner.create(stage, offer, scale(0, 0), scale(1, 1), index, false, callbacks)
			banners[index] = banner
			OfferBanner.refresh(banner, priceNow(offer))
		end
		for other, made in banners do
			made.root.Visible = other == index
		end
		for other, card in cards do
			showPicked(card, other == index)
		end
		OfferBanner.enter(banner)
	end

	for index, offer in offers do
		local card = buildCard(offer, index, #offers, row)
		card.root.Activated:Connect(function()
			if index ~= chosen then
				SoundPlayer.play("ui_tab")
				choose(index)
			end
		end)
		card.root.MouseEnter:Connect(function()
			if index ~= chosen then
				SoundPlayer.play("ui_hover")
				grow(card, HOVERED)
			end
		end)
		card.root.MouseLeave:Connect(function()
			grow(card, if index == chosen then PICKED else 1)
		end)
		table.insert(cards, card)
	end

	local function refresh(priceOf: (offer: Offer) -> number)
		priceNow = priceOf
		for index, banner in banners do
			OfferBanner.refresh(banner, priceOf(offers[index]))
		end
		for index, card in cards do
			card.price.Text = `R$ {SuperheroTheme.withCommas(priceOf(offers[index]))}`
		end
	end

	local elapsed = 0
	local function step(dt: number)
		elapsed += dt
		local banner = banners[chosen]
		if banner then
			OfferBanner.animate(banner, elapsed, Rainbow.flow(0))
		end
		for index, card in cards do
			local picked = index == chosen
			card.ring.Rotation = (elapsed * RING_SPEED + index * 40) % 360
			local bob = if picked then 0.02 * math.sin(elapsed * 3) else 0
			card.art.Position = card.artAt + scale(0, bob)
			local across = math.min(1, (elapsed - index * LIGHT_STEP) % LIGHT_EVERY / LIGHT_SECONDS)
			card.beam.Position = scale(-0.3 + 1.6 * across, 0.5)
			card.beam.Visible = across < 1
			if picked then
				card.frame.Color = COLORS.Gold:Lerp(COLORS.White, 0.4 + 0.3 * math.sin(elapsed * 5))
			end
		end
	end

	local function enter(offerId: string?)
		for index, offer in offers do
			if offer.id == offerId then
				chosen = index
			end
		end
		choose(chosen)
	end

	return { refresh = refresh, step = step, enter = enter }
end

return SkinsPage
