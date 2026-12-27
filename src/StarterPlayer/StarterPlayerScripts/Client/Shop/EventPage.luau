--!strict
-- The shop's LIMITED tab: what a limited event sells while it runs (docs/EMPEROR_GOD.md, "Prices and what they
-- buy") and the weekly bundle (docs/SKINS.md). Every offer has a banner (OfferBanner) as big as the page, one
-- under the other. Scrolling stops at a whole banner, and the blue bar under them goes to the next. When an
-- event ends or the week turns, the banners change by themselves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local OfferBanner = require(script.Parent.OfferBanner)

type PlayerView = PlayerDataTypes.PlayerView
type Offer = EventOffers.Offer
type Banner = OfferBanner.Banner

local COLORS = SuperheroTheme.COLORS
local CENTER = Vector2.new(0.5, 0.5)
local scale = UDim2.fromScale

-- How much of the page the banners get while there's more than one; the bar to the next one has the rest.
local BANNERS_HEIGHT = 0.904
-- Scrolling settles on a banner after this long without moving. Less than SLIP of a banner goes back.
local SETTLE_SECONDS, SLIP = 0.16, 0.04

export type EventPage = {
	-- Shows the latest data; `priceOf` gives an offer's Robux price.
	refresh: (view: PlayerView?, priceOf: (offer: Offer) -> number) -> (),
	-- Moves everything and counts down, each frame the shop is open on this tab.
	step: (dt: number) -> (),
	-- The tab was just opened: `offerId`'s banner (the first if nil) makes its entrance.
	enter: (offerId: string?) -> (),
}

local EventPage = {}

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

function EventPage.create(page: Frame, callbacks: OfferBanner.Callbacks): EventPage
	-- The canvas is measured in the size of what holds the scroll, so that's exactly one banner.
	local window = MoreKit.frame("Window", scale(0, 0), scale(1, BANNERS_HEIGHT), page, 6)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Banners"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = scale(1, 1)
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = COLORS.Gold
	scroll.ZIndex = 6
	scroll.Parent = window

	local banners: { Banner } = {}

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
		countText.Text = `{settled}/{#banners}`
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
			OfferBanner.enter(banners[index])
		end
	end
	nextBar.root.Activated:Connect(function()
		SoundPlayer.play("ui_tab")
		goTo(if settled < #banners then settled + 1 else 1)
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
			goTo(math.clamp(settled + by, 1, #banners))
		end
	end

	local latest: PlayerView? = nil
	local priceNow = function(offer: Offer): number
		return offer.price
	end
	local function refresh(view: PlayerView?, priceOf: (offer: Offer) -> number)
		latest, priceNow = view, priceOf
		for _, banner in banners do
			OfferBanner.refresh(banner, view, priceOf(banner.offer))
		end
	end

	-- What the banners are for, to see when that changes.
	local shown = ""
	-- Makes the banners again if what's on sale has changed. The one being looked at stays in sight if it's
	-- still sold; else the one in its place does (the new week's bundle).
	local function sync()
		local offers = EventOffers.inTab(EventOffers.TAB)
		local ids = {}
		for _, offer in offers do
			table.insert(ids, offer.id)
		end
		local now = table.concat(ids, " ")
		if now == shown then
			return
		end
		shown = now
		local looking = if banners[settled] then banners[settled].offer.id else nil
		for _, banner in banners do
			banner.root:Destroy()
		end
		table.clear(banners)
		if slide then
			slide:Cancel()
		end
		local count = #offers
		for index, offer in offers do
			-- Clear of the scroll bar and of the next banner. The hero changes sides from one to the next.
			local at, size = scale(0, (index - 1) / count), UDim2.new(1, -9, 1 / count, -5)
			table.insert(banners, OfferBanner.create(scroll, offer, at, size, index, index % 2 == 0, callbacks))
		end
		settled = table.find(ids, looking or "") or math.clamp(settled, 1, math.max(1, count))
		scroll.CanvasSize = scale(0, count)
		nextBar.root.Visible = count > 1
		window.Size = scale(1, if count > 1 then BANNERS_HEIGHT else 1)
		scroll.CanvasPosition = Vector2.new(0, (settled - 1) * scroll.AbsoluteWindowSize.Y)
		showNext()
		refresh(latest, priceNow)
	end

	local elapsed, waited = 0, 0
	local function step(dt: number)
		elapsed += dt
		settle(dt)
		local flow = Rainbow.flow(elapsed * 0.28)
		local nod = 0.42 + 0.08 * math.sin(elapsed * 5)
		for _, arrow in arrows do
			arrow.Position = scale(arrow.Position.X.Scale, nod)
		end
		local top = scroll.CanvasPosition.Y / math.max(1, scroll.AbsoluteWindowSize.Y)
		for index, banner in banners do
			-- Only what's in sight.
			if math.abs(index - 1 - top) < 1 then
				OfferBanner.animate(banner, elapsed, flow)
			end
		end
		waited += dt
		if waited >= 0.25 then
			waited = 0
			sync()
			for _, banner in banners do
				OfferBanner.tick(banner)
			end
		end
	end

	local function enter(offerId: string?)
		sync()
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
		if banners[settled] then
			OfferBanner.enter(banners[settled])
		end
	end

	sync()
	return { refresh = refresh, step = step, enter = enter }
end

return EventPage
