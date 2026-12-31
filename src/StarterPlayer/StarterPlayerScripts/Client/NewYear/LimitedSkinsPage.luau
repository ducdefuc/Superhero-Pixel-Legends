--!strict
-- LIMITED SKINS, the New Year window's second page (docs/NEW_YEAR_EVENT.md): the hall under the great clock. The picked
-- hero stands on the stage in their skin, with BUY and GIFT under them; every skin of the event is a card on the right.
-- They're sold sealed, as BAG items, so as often as a player likes (Shop/EventOffers).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PageParts = require(script.Parent.PageParts)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)

-- The stage's middle and its floor in the hall's picture (make_new_year_art.py).
local STAGE_X, FLOOR = 0.241, 0.79
-- The hero: a box as tall as this share of the page holds a cell of their sheet.
local HERO_TALL = 0.565
-- The cards: how many beside each other, how many rows fit, and the gap as a share of a card's place.
local COLUMNS, ROWS, GAP = 4, 2.85, 0.07
-- Every so many seconds the hero strikes their ultimate's pose, for as long.
local POSE_EVERY, POSE_TIME = 6, 1.1

export type Page = {
	-- With `skinId` picked.
	show: (skinId: string?) -> (),
	hide: () -> (),
	step: (dt: number) -> (),
}

type Card = { root: TextButton, zoom: UIScale, rim: UIStroke, rainbow: UIGradient, foot: Frame }

local LimitedSkinsPage = {}

function LimitedSkinsPage.create(
	parent: Frame,
	onBuy: (offer: EventOffers.Offer) -> (),
	onGift: (offer: EventOffers.Offer) -> ()
): Page
	local offers = {}
	for _, offer in EventOffers.LIST do
		if EventOffers.tabOf(offer) == EventOffers.NEW_YEAR_TAB then
			table.insert(offers, offer)
		end
	end
	local page = MoreKit.frame("LimitedSkins", at(0, 0), at(1, 1), parent, 1)
	page.ClipsDescendants = true
	page.Visible = false
	local hall = Theme.icon("Hall", Icons.NewYear.Hall, at(0, 0), at(1, 1), page, false)
	hall.ScaleType = Enum.ScaleType.Stretch
	hall.ZIndex = 1

	local function light(name: string, image: string, size: number, z: number, y: number): ImageLabel
		local made = Theme.icon(name, image, at(STAGE_X, y), at(size, size), page, false)
		made.AnchorPoint = CENTER
		made.SizeConstraint = Enum.SizeConstraint.RelativeYY
		made.ZIndex = z
		return made
	end
	local rays = light("Rays", Icons.Pets.Sunburst, 1, 2, 0.48)
	rays.ImageTransparency = 0.6
	local glow = light("Glow", "rbxasset://textures/glow.png", 1.25, 3, 0.48)
	glow.ResampleMode = Enum.ResamplerMode.Default
	local shine = light("Shine", "rbxasset://textures/glow.png", 0.2, 3, FLOOR)
	shine.ResampleMode = Enum.ResamplerMode.Default
	shine.ScaleType = Enum.ScaleType.Stretch
	shine.Size = at(0.75, 0.14)

	local drift = PageParts.confetti(page, FLOOR, 6)

	local sprite = IdleSprite.make(
		"Hero",
		page,
		at(STAGE_X, FLOOR - HERO_TALL / 2),
		at(0.42, HERO_TALL),
		4,
		false,
		0.004,
		2,
		0,
		C.GoldLight
	)

	-- Over the hero: the skin's name, and what it does.
	local name =
		Theme.text("Name", "", C.White, at(0.03, 0.065), at(0.42, 0.105), page, { strokeThickness = 3, zIndex = 8 })
	local nameFill = Instance.new("UIGradient")
	nameFill.Rotation = 90
	nameFill.Parent = name
	local bonus = Theme.text(
		"Bonus",
		"",
		C.GoldLight,
		at(0.03, 0.165),
		at(0.42, 0.05),
		page,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	local buy = MoreKit.button("Buy", "", at(0.03, 0.835), at(0.25, 0.125), page, "Green", 9)
	local gift = MoreKit.button("Gift", "GIFT", at(0.29, 0.835), at(0.16, 0.125), page, "Purple", 9)

	-- The cards' side.
	local ribbon = PageParts.ribbon(page, 7)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Skins"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = at(0.47, 0.155)
	list.Size = at(0.512, 0.815)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = C.Gold
	list.ZIndex = 7
	list.Parent = page
	local rows = math.ceil(#offers / COLUMNS)
	list.CanvasSize = at(0, rows / ROWS)

	local cards: { Card } = {}
	local chosen = 0
	local prices: { [number]: number } = {}
	local elapsed, pickedAt = 0, 0

	-- The sheets the stage needs, in the cards' order, so that a tapped hero is there at once: loaded ahead, then on screen
	-- as an all but see-through copy, because a picture's first showing takes a third of a second (Battle/WarmPictures).
	local warmed = false
	local function warm()
		if warmed then
			return
		end
		warmed = true
		task.spawn(function()
			for _, offer in offers do
				local art = SpriteSheets.heroes[SkinDefinitions[offer.skin :: string].art]
				local images: { string } = {}
				for _, frame in { art.idle[1], art.idle[#art.idle], art.ultimate } do
					local image = art.images[(frame - 1) // art.perImage + 1]
					if not table.find(images, image) then
						table.insert(images, image)
					end
				end
				AssetLoader.need(images, 3)
				for _, image in images do
					local copy = Theme.icon("Warm", image, at(0, 0), UDim2.fromOffset(1, 1), page, false)
					copy.ImageTransparency = 0.99
					task.delay(2, copy.Destroy, copy)
				end
			end
		end)
	end

	local function price()
		buy.setText(`R$ {Theme.withCommas(prices[chosen] or offers[chosen].price)}`)
	end
	local function loadPrice(index: number)
		if prices[index] then
			return
		end
		PageParts.askPrice(offers[index].productId, function(robux: number)
			prices[index] = robux
			if index == chosen then
				price()
			end
		end)
	end

	local function choose(index: number)
		chosen = index
		pickedAt = elapsed
		local skin = SkinDefinitions[offers[index].skin :: string]
		local color = skin.color
		IdleSprite.setHero(sprite, skin.art, color:Lerp(C.White, 0.35))
		sprite.scale.Scale = 0.7
		TweenService:Create(sprite.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		rays.ImageColor3 = color:Lerp(C.White, 0.2)
		glow.ImageColor3, shine.ImageColor3 = color, color:Lerp(C.White, 0.3)
		name.Text = string.upper(skin.name)
		nameFill.Color = ColorSequence.new(C.White, color:Lerp(C.White, 0.12))
		local wearer = string.upper(HeroStats.displayName(skin.hero))
		bonus.Text = `{wearer}  •  +{math.round(skin.bonus * 100)}% HP AND ATTACK`
		price()
		loadPrice(index)
		for other, card in cards do
			local picked = other == index
			card.root.ZIndex = if picked then 9 else 8
			card.rainbow.Enabled = not picked
			card.rim.Color = if picked then C.GoldLight else C.White
			card.rim.Thickness = if picked then 4 else 2
			card.foot.BackgroundColor3 = if picked then C.GoldDeep else C.Ink
			TweenService
				:Create(card.zoom, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = if picked then 1.045 else 1 })
				:Play()
		end
	end

	for index, offer in offers do
		local skin = SkinDefinitions[offer.skin :: string]
		local column, line = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		local root = Instance.new("TextButton")
		root.Name = offer.skin :: string
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundColor3 = C.White
		root.BorderSizePixel = 0
		root.AnchorPoint = CENTER
		root.ClipsDescendants = true
		-- (Shares of the canvas, which is as tall as all rows.)
		root.Position = at((column + 0.5) / COLUMNS * 0.985, (line + 0.5) / rows)
		root.Size = at((1 - GAP) / COLUMNS * 0.985, (1 - GAP) / rows)
		root.ZIndex = 8
		root.Parent = list
		Theme.corner(root, 4)
		Theme.gradient(root, skin.color:Lerp(C.Ink, 0.45), Color3.fromRGB(18, 12, 34), 90)
		local rim = Theme.stroke(root, C.White, 2)
		local rainbow = Rainbow.paint(rim, 35)
		local zoom = Instance.new("UIScale")
		zoom.Parent = root
		local halo = Theme.icon("Glow", "rbxasset://textures/glow.png", at(0.5, 0.42), at(1.5, 1.5), root, false)
		halo.AnchorPoint = CENTER
		halo.SizeConstraint = Enum.SizeConstraint.RelativeYY
		halo.ResampleMode = Enum.ResamplerMode.Default
		halo.ImageColor3 = skin.color
		halo.ImageTransparency = 0.25
		halo.ZIndex = 1
		-- From the head down; the legs are behind the name and past the edge.
		local picture = SpriteSheets.heroes[skin.art].card
		local wide = 0.92
		local art = Theme.icon(
			"Art",
			picture.image,
			at(0.5, 0.05),
			at(wide, wide * picture.size.Y / picture.size.X),
			root,
			false
		)
		art.AnchorPoint = Vector2.new(0.5, 0)
		art.SizeConstraint = Enum.SizeConstraint.RelativeXX
		art.ZIndex = 2
		local foot = MoreKit.frame("Foot", at(0, 0.77), at(1, 0.23), root, 3)
		foot.BackgroundTransparency = 0.1
		foot.BackgroundColor3 = C.Ink
		-- (A short name on one line is no bigger than the others.)
		local short = #skin.name < 10
		Theme.text(
			"Name",
			string.upper(skin.name),
			C.White,
			if short then at(0.12, 0.12) else at(0.04, 0.12),
			if short then at(0.76, 0.76) else at(0.92, 0.76),
			foot,
			{ strokeThickness = 1.5, zIndex = 4 }
		)
		root.Activated:Connect(function()
			if index ~= chosen then
				SoundPlayer.play("ui_tab")
				choose(index)
			end
		end)
		table.insert(cards, { root = root, zoom = zoom, rim = rim, rainbow = rainbow, foot = foot })
	end
	buy.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onBuy(offers[chosen])
	end)
	gift.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onGift(offers[chosen])
	end)

	return {
		show = function(skinId: string?)
			page.Visible = true
			warm()
			local index = math.max(chosen, 1)
			for number, offer in offers do
				if offer.skin == skinId then
					index = number
				end
			end
			choose(index)
			if skinId then
				-- So that its card is in sight too.
				local row = (index - 1) // COLUMNS
				local tall = list.AbsoluteSize.Y / ROWS
				list.CanvasPosition = Vector2.new(0, math.max(0, (row - 1) * tall))
			end
		end,
		hide = function()
			page.Visible = false
		end,
		step = function(dt: number)
			elapsed += dt
			local posing = (elapsed - pickedAt) % POSE_EVERY
			local art = SpriteSheets.heroes[SkinDefinitions[offers[chosen].skin :: string].art]
			IdleSprite.tick(sprite, elapsed, if posing < POSE_TIME then art.ultimate else nil)
			rays.Rotation = elapsed * 14 % 360
			glow.ImageTransparency = 0.3 + 0.12 * math.sin(elapsed * 2.2)
			local flow = Rainbow.flow(elapsed * 0.28)
			ribbon(flow)
			for _, card in cards do
				if card.rainbow.Enabled then
					card.rainbow.Color = flow
				end
			end
			drift(dt, elapsed)
		end,
	}
end

return LimitedSkinsPage
