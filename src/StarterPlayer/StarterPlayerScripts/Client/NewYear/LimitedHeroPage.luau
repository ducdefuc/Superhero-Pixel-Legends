--!strict
-- LIMITED HERO, the New Year window's third page (docs/NEW_YEAR_EVENT.md): the event's own hero in the ring by
-- the river, as he is and in his New Year skin, and beside him everything in his bundle. A tap on either shows his
-- skills and numbers (Summon/HeroPreviewModal). Hero and skin come sealed, as BAG items (Shop/EventOffers).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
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

-- Under the ring's two lights, and its floor, in its picture (tools/ui/make_new_year_art.py).
local LEFT_X, RIGHT_X, FLOOR = 0.143, 0.352, 0.8
-- Each of them: a box as tall as this share of the page holds a cell of the sheet.
local HERO_TALL = 0.6
-- Every so many seconds they strike the ultimate's pose, one after the other, for as long.
local POSE_EVERY, POSE_TIME = 7, 1.2

export type Page = {
	show: () -> (),
	hide: () -> (),
	step: (dt: number) -> (),
}

local LimitedHeroPage = {}

-- `showHero`: his skills and numbers, with `skin` in it.
function LimitedHeroPage.create(
	parent: Frame,
	offer: EventOffers.Offer,
	onBuy: (offer: EventOffers.Offer) -> (),
	showHero: (skin: string?) -> ()
): Page
	local heroId, skinId = offer.hero :: string, offer.skin :: string
	local hero, skin = HeroDefinitions[heroId], SkinDefinitions[skinId]
	local heroColor = C.Rarity[hero.look]
	local page = MoreKit.frame("LimitedHero", at(0, 0), at(1, 1), parent, 1)
	page.ClipsDescendants = true
	page.Visible = false
	local ring = Theme.icon("Ring", Icons.NewYear.Ring, at(0, 0), at(1, 1), page, false)
	ring.ScaleType = Enum.ScaleType.Stretch
	ring.ZIndex = 1

	local function figure(name: string, sheet: string, x: number, phase: number, rim: Color3): IdleSprite.AnimatedSprite
		local glow = Theme.icon("Glow", "rbxasset://textures/glow.png", at(x, 0.52), at(0.95, 0.95), page, false)
		glow.AnchorPoint = CENTER
		glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
		glow.ResampleMode = Enum.ResamplerMode.Default
		glow.ImageColor3 = rim
		glow.ImageTransparency = 0.45
		glow.ZIndex = 2
		local sprite = IdleSprite.make(
			name,
			page,
			at(x, FLOOR - HERO_TALL / 2),
			at(0.4, HERO_TALL),
			3,
			false,
			0.004,
			2,
			phase,
			rim:Lerp(C.White, 0.3)
		)
		IdleSprite.setHero(sprite, sheet)
		return sprite
	end
	local base = figure("Hero", heroId, LEFT_X, 0, heroColor)
	local dressed = figure("Skin", skin.art, RIGHT_X, 1.3, skin.color)
	local drift = PageParts.confetti(page, FLOOR, 6)

	local name = Theme.text(
		"Name",
		string.upper(HeroStats.displayName(heroId)),
		C.White,
		at(0.03, 0.065),
		at(0.42, 0.105),
		page,
		{ strokeThickness = 3, zIndex = 8 }
	)
	local nameFill = Instance.new("UIGradient")
	nameFill.Rotation = 90
	nameFill.Color = ColorSequence.new(C.White, C.GoldLight)
	nameFill.Parent = name
	Theme.text(
		"Kind",
		`{string.upper(hero.look)} {string.upper(hero.role)}`,
		C.GoldLight,
		at(0.03, 0.165),
		at(0.42, 0.05),
		page,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	local skills = MoreKit.button("Skills", "SEE HIS SKILLS", at(0.09, 0.845), at(0.3, 0.115), page, "Cobalt", 9)

	-- What's in the bundle.
	local ribbon = PageParts.ribbon(page, 7)
	local box = MoreKit.card("Bundle", at(0.47, 0.158), at(0.512, 0.655), page, 7)
	MoreKit.trim(box, true)
	Theme.text(
		"Title",
		offer.name,
		C.GoldLight,
		at(0.05, 0.035),
		at(0.9, 0.105),
		box,
		{ strokeThickness = 2.4, zIndex = 10 }
	)
	local function tile(id: string, sheet: string, x: number, color: Color3, title: string, about: string): UIStroke
		local root = Instance.new("TextButton")
		root.Name = id
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundColor3 = C.White
		root.BorderSizePixel = 0
		root.ClipsDescendants = true
		root.Position = at(x, 0.165)
		root.Size = at(0.46, 0.5)
		root.ZIndex = 9
		root.Parent = box
		Theme.corner(root, 4)
		Theme.gradient(root, color:Lerp(C.Ink, 0.5), Color3.fromRGB(18, 12, 34), 90)
		local rim = Theme.stroke(root, C.White, 2.4)
		local halo = Theme.icon("Glow", "rbxasset://textures/glow.png", at(0.5, 0.45), at(1.7, 1.7), root, false)
		halo.AnchorPoint = CENTER
		halo.SizeConstraint = Enum.SizeConstraint.RelativeYY
		halo.ResampleMode = Enum.ResamplerMode.Default
		halo.ImageColor3 = color
		halo.ImageTransparency = 0.3
		halo.ZIndex = 1
		-- From the head down; the rest is behind the name and past the edge.
		local card = SpriteSheets.heroes[sheet].card :: any
		local art =
			Theme.icon("Art", card.image, at(0.5, 0.05), at(1.62 * card.size.X / card.size.Y, 1.62), root, false)
		art.AnchorPoint = Vector2.new(0.5, 0)
		art.SizeConstraint = Enum.SizeConstraint.RelativeYY
		art.ZIndex = 2
		local foot = MoreKit.frame("Foot", at(0, 0.64), at(1, 0.36), root, 3)
		foot.BackgroundTransparency = 0.12
		foot.BackgroundColor3 = C.Ink
		Theme.text("Name", title, C.White, at(0.04, 0.07), at(0.92, 0.5), foot, { strokeThickness = 1.8, zIndex = 4 })
		Theme.text(
			"About",
			about,
			C.GoldLight,
			at(0.04, 0.58),
			at(0.92, 0.34),
			foot,
			{ strokeThickness = 1.3, zIndex = 4 }
		)
		root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			showHero(if sheet == skin.art then skinId else nil)
		end)
		return rim
	end
	local heroRim = tile(
		"HeroTile",
		heroId,
		0.03,
		heroColor,
		string.upper(HeroStats.displayName(heroId)),
		`{string.upper(hero.look)} HERO`
	)
	Theme.rarityStroke(heroRim, hero.look)
	local skinRim = tile(
		"SkinTile",
		skin.art,
		0.51,
		skin.color,
		string.upper(skin.name),
		`SKIN  •  +{math.round(skin.bonus * 100)}% HP AND ATTACK`
	)
	local skinRainbow = Rainbow.paint(skinRim, 35)
	local extras = {
		{ amount = offer.gems, name = "GEMS", icon = Icons.Gem },
		{ amount = offer.ore, name = "ORE", icon = Icons.Ore },
		{ amount = offer.emblemTokens, name = "EMBLEM TOKENS", icon = Icons.Emblem },
	}
	for index, extra in extras do
		local plate = MoreKit.plate(extra.name, at(0.03 + (index - 1) * 0.317, 0.7), at(0.306, 0.26), box, 9)
		local icon = Theme.icon("Icon", extra.icon, at(0.165, 0.5), at(0.58, 0.58), plate, true)
		icon.AnchorPoint = CENTER
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.ZIndex = 10
		local amount = Theme.withCommas(extra.amount)
		Theme.text("Amount", amount, C.White, at(0.35, 0.2), at(0.61, 0.32), plate, {
			align = Enum.TextXAlignment.Left,
			strokeThickness = 1.8,
			zIndex = 10,
		})
		Theme.text("Name", extra.name, C.GoldLight, at(0.35, 0.56), at(0.61, 0.22), plate, {
			align = Enum.TextXAlignment.Left,
			strokeThickness = 1.2,
			zIndex = 10,
		})
	end
	local buy =
		MoreKit.button("Buy", `R$ {Theme.withCommas(offer.price)}`, at(0.47, 0.835), at(0.512, 0.135), page, "Green", 9)
	buy.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onBuy(offer)
	end)
	skills.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		showHero(nil)
	end)

	local elapsed = 0
	local asked = false
	return {
		show = function()
			page.Visible = true
			for index, sprite in { base, dressed } do
				sprite.scale.Scale = 0.7
				local info =
					TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, index * 0.08)
				TweenService:Create(sprite.scale, info, { Scale = 1 }):Play()
			end
			if not asked then
				asked = true
				task.spawn(function()
					AssetLoader.need({
						SpriteSheets.heroes[heroId].images[1],
						SpriteSheets.heroes[skin.art].images[1],
					}, 3)
				end)
				PageParts.askPrice(offer.productId, function(robux: number)
					buy.setText(`R$ {Theme.withCommas(robux)}`)
				end)
			end
		end,
		hide = function()
			page.Visible = false
		end,
		step = function(dt: number)
			elapsed += dt
			for index, sprite in { base, dressed } do
				local posing = (elapsed + (index - 1) * POSE_EVERY / 2) % POSE_EVERY
				local art = SpriteSheets.heroes[if index == 1 then heroId else skin.art]
				-- (Not at once: he comes in standing.)
				local pose = posing > POSE_EVERY - POSE_TIME
				IdleSprite.tick(sprite, elapsed, if pose then art.ultimate else nil)
			end
			local flow = Rainbow.flow(elapsed * 0.28)
			ribbon(flow)
			skinRainbow.Color = flow
			drift(dt, elapsed)
		end,
	}
end

return LimitedHeroPage
