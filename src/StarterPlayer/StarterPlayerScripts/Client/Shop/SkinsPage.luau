--!strict
-- The shop's SKINS tab (docs/SKINS.md), always there: the skins that are on sale for good. A row of portraits
-- along the bottom has every one of them; the one that's picked has its banner (OfferBanner) above it, with BUY
-- and GIFT. A portrait says if the player has the skin already, or a copy in the BAG.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local OfferBanner = require(script.Parent.OfferBanner)
local OfferLooks = require(script.Parent.OfferLooks)

type PlayerView = PlayerDataTypes.PlayerView
type Offer = EventOffers.Offer

local COLORS = SuperheroTheme.COLORS
local CENTER = Vector2.new(0.5, 0.5)
local scale = UDim2.fromScale

-- How much of the page the banner gets, and where the portraits begin.
local STAGE_HEIGHT, ROW_TOP = 0.775, 0.795
-- How many portraits fit in the row; with more it scrolls.
local IN_SIGHT, GAP = 6, 0.1

export type SkinsPage = {
	-- Shows the latest data; `priceOf` gives an offer's Robux price.
	refresh: (view: PlayerView?, priceOf: (offer: Offer) -> number) -> (),
	-- Moves the banner, each frame the shop is open on this tab.
	step: (dt: number) -> (),
	-- The tab was just opened: `offerId`'s banner (the last one looked at if nil) makes its entrance.
	enter: (offerId: string?) -> (),
}

type Portrait = {
	root: TextButton,
	stroke: UIStroke,
	art: ImageLabel,
	mark: Frame,
	markText: TextLabel,
	line: Color3,
}

local SkinsPage = {}

local function portrait(offer: Offer, order: number, count: number, row: ScrollingFrame): Portrait
	local skinId = offer.skin :: string
	local look = OfferLooks[skinId]
	local cell = 1 / math.max(count, IN_SIGHT)
	local root = Instance.new("TextButton")
	root.Name = skinId
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Position = scale((order - 1 + GAP / 2) * cell, 0.04)
	root.Size = scale(cell * (1 - GAP), 0.9)
	root.ZIndex = 8
	root.Parent = row
	SuperheroTheme.corner(root, 4)
	SuperheroTheme.gradient(root, look.rowTop, look.rowDeep, 90)
	local stroke = SuperheroTheme.stroke(root, COLORS.Ink, 2)

	local glow =
		SuperheroTheme.icon("Glow", "rbxasset://textures/glow.png", scale(0.5, 0.42), scale(1.7, 1.7), root, false)
	glow.AnchorPoint = CENTER
	glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glow.ResampleMode = Enum.ResamplerMode.Default
	glow.ImageColor3 = look.name[2]
	glow.ImageTransparency = 0.55
	glow.ZIndex = 8
	local art = SuperheroTheme.icon(
		"Art",
		SpriteSheets.heroes[look.sheet].icon.image,
		scale(0.5, 0.4),
		scale(0.86, 0.86),
		root,
		false
	)
	art.AnchorPoint = CENTER
	art.SizeConstraint = Enum.SizeConstraint.RelativeYY
	art.ZIndex = 9
	local foot = MoreKit.frame("Foot", scale(0, 0.72), scale(1, 0.28), root, 10)
	foot.BackgroundColor3 = COLORS.Ink
	foot.BackgroundTransparency = 0.25
	local name = string.upper(SkinDefinitions[skinId].name)
	SuperheroTheme.text("Name", name, look.name[1], scale(0.04, 0.12), scale(0.92, 0.76), foot, {
		strokeThickness = 1.5,
		zIndex = 11,
	})

	local mark = MoreKit.frame("Mark", scale(0, 0), scale(0.5, 0.24), root, 12)
	mark.BackgroundTransparency = 0
	mark.BackgroundColor3 = COLORS.Ink
	mark.Visible = false
	local markText = SuperheroTheme.text("Text", "", COLORS.White, scale(0.08, 0.1), scale(0.84, 0.8), mark, {
		strokeThickness = 1,
		zIndex = 13,
	})
	return { root = root, stroke = stroke, art = art, mark = mark, markText = markText, line = look.rowLine }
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

	local portraits: { Portrait } = {}
	-- Each banner is made the first time it's looked at.
	local banners: { [number]: OfferBanner.Banner } = {}
	local chosen = 1
	local latest: PlayerView? = nil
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
			OfferBanner.refresh(banner, latest, priceNow(offer))
		end
		for other, made in banners do
			made.root.Visible = other == index
		end
		for other, made in portraits do
			local picked = other == index
			made.stroke.Color = if picked then COLORS.GoldLight else made.line:Lerp(COLORS.Ink, 0.45)
			made.stroke.Thickness = if picked then 3.5 else 2
			made.art.ImageColor3 = if picked then COLORS.White else Color3.fromRGB(190, 190, 200)
		end
		OfferBanner.enter(banner)
	end

	for index, offer in offers do
		local made = portrait(offer, index, #offers, row)
		made.root.Activated:Connect(function()
			if index ~= chosen then
				SoundPlayer.play("ui_tab")
				choose(index)
			end
		end)
		table.insert(portraits, made)
	end

	local function refresh(view: PlayerView?, priceOf: (offer: Offer) -> number)
		latest, priceNow = view, priceOf
		for index, banner in banners do
			OfferBanner.refresh(banner, view, priceOf(offers[index]))
		end
		for index, made in portraits do
			local skinId = offers[index].skin :: string
			local used = view ~= nil and view.skins[skinId] == true
			local copies = if view then view.skinItems[skinId] or 0 else 0
			made.mark.Visible = used or copies > 0
			made.markText.Text = if used then "OWNED" else "IN BAG"
			made.markText.TextColor3 = if used then COLORS.EmeraldLight else COLORS.GoldLight
		end
	end

	local elapsed = 0
	local function step(dt: number)
		elapsed += dt
		local banner = banners[chosen]
		if banner then
			OfferBanner.animate(banner, elapsed, Rainbow.flow(0))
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
