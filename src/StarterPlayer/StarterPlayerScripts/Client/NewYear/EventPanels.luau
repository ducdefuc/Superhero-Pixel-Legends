--!strict
-- The two cards over the FIREWORKS page (docs/NEW_YEAR_EVENT.md): PRIZES, with what a firework can hold and each one's
-- chance, each of them there to tap; and MORE FIREWORKS, the packs for Robux. The packs' card shows the lucky chances
-- too, since to Roblox a pack is a paid random item.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NewYearConfig = require(ReplicatedStorage.Features.Events.NewYearConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PageParts = require(script.Parent.PageParts)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)
local LAYER = 40
-- The heroes or skins behind a lucky prize: how many beside each other, and how many rows fit.
local COLUMNS, ROWS = 6, 2.6

type RewardId = NewYearConfig.RewardId

export type Panels = {
	prizes: (reward: RewardId) -> (),
	packs: () -> (),
	close: () -> (),
	step: (dt: number) -> (),
}

export type Callbacks = {
	-- Gets the pack's id.
	onBuy: (packId: string) -> (),
	-- Another reward picked, on PRIZES.
	onPick: (reward: RewardId) -> (),
	-- A hero's skills and numbers, or with `skin` in it, and the words on its art.
	showDetails: (heroId: string, words: string, skin: string?) -> (),
}

local EventPanels = {}

EventPanels.REWARD_ICONS = {
	gems = Icons.Gem,
	ore = Icons.Ore,
	emblemTokens = Icons.Emblem,
} :: { [RewardId]: string }

-- A chance as a percentage without needless zeros: "17%", "0.01%", "0.0001%".
local function percent(chance: number): string
	local digits = string.format(if chance < 1e-4 then "%.5f" else "%.2f", chance * 100)
	return `{(digits:gsub("%.?0+$", ""))}%`
end

local function oneIn(chance: number): string
	return `1 IN {Theme.withCommas(math.round(1 / chance))}`
end

type Card = { shade: TextButton, plate: Frame, zoom: UIScale, title: TextLabel }

local function card(page: Frame, name: string, position: UDim2, size: UDim2): Card
	local shade = Instance.new("TextButton")
	shade.Name = name
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.Ink
	shade.BackgroundTransparency = 0.4
	shade.BorderSizePixel = 0
	shade.Size = at(1, 1)
	shade.Visible = false
	shade.ZIndex = LAYER
	shade.Parent = page
	-- Catches taps on the card's empty spots, which would otherwise reach the shade and close it.
	local catcher = Instance.new("TextButton")
	catcher.Name = "TapCatcher"
	catcher.Text = ""
	catcher.AutoButtonColor = false
	catcher.BackgroundTransparency = 1
	catcher.Position, catcher.Size = position, size
	catcher.ZIndex = LAYER
	catcher.Parent = shade
	local plate = MoreKit.card("Plate", position, size, shade, LAYER + 1)
	Theme.cardBevel(plate, Icons.Slices.Raid.Gold, LAYER + 2, 0.6)
	plate.Active = true
	local zoom = Instance.new("UIScale")
	zoom.Parent = plate
	local title = Theme.text(
		"Title",
		"",
		C.GoldLight,
		at(0.16, 0.03),
		at(0.68, 0.1),
		plate,
		{ strokeThickness = 2.4, zIndex = LAYER + 4 }
	)
	local x = MoreKit.button("Close", "X", at(0.985, 0.025), at(0.1, 0.13), plate, "Red", LAYER + 6)
	x.root.AnchorPoint = Vector2.new(1, 0)
	x.root.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local function close()
		SoundPlayer.play("ui_modal_close")
		shade.Visible = false
	end
	x.root.Activated:Connect(close)
	shade.Activated:Connect(close)
	return { shade = shade, plate = plate, zoom = zoom, title = title }
end

local function open(made: Card)
	SoundPlayer.play("ui_modal_open")
	made.shade.Visible = true
	made.zoom.Scale = 0.9
	TweenService:Create(made.zoom, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- A tap anywhere on `plate`, which gives a little.
local function tappable(plate: Frame, onTap: () -> ())
	local zoom = Instance.new("UIScale")
	zoom.Parent = plate
	local button = Instance.new("TextButton")
	button.Name = "Tap"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Size = at(1, 1)
	button.ZIndex = plate.ZIndex + 9
	button.Parent = plate
	button.MouseButton1Down:Connect(function()
		zoom.Scale = 0.97
	end)
	local function up()
		zoom.Scale = 1
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
	button.Activated:Connect(function()
		up()
		SoundPlayer.play("ui_click")
		onTap()
	end)
end

local function picture(parent: Instance, image: string, x: number, size: number): ImageLabel
	local made = Theme.icon("Picture", image, at(x, 0.5), at(size, size), parent, false)
	made.AnchorPoint = CENTER
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.ZIndex = LAYER + 5
	return made
end

type Prizes = { open: (reward: RewardId) -> (), close: () -> (), step: (flow: ColorSequence) -> () }

-- PRIZES: the lucky ones as big tiles, then the three sizes of the picked reward. A tap shows what's behind each: the
-- event's hero or his skin, every skin or Mythic hero it can be, or what else that size could pay.
local function createPrizes(page: Frame, callbacks: Callbacks): Prizes
	local prizes = card(page, "PrizesCard", at(0.12, 0.06), at(0.76, 0.88))
	local rainbows: { UIGradient } = {}
	local reward: RewardId = NewYearConfig.REWARDS[1]
	local line = Theme.text(
		"Line",
		"",
		C.OffWhite,
		at(0.2, 0.125),
		at(0.6, 0.05),
		prizes.plate,
		{ strokeThickness = 1.4, zIndex = LAYER + 4 }
	)
	local views: { [string]: Frame } = {}
	for _, name in { "All", "List", "Size" } do
		views[name] = MoreKit.frame(name, at(0, 0), at(1, 1), prizes.plate, LAYER + 3)
	end
	local back = MoreKit.button("Back", "BACK", at(0.015, 0.025), at(0.13, 0.115), prizes.plate, "Cobalt", LAYER + 6)
	local function show(name: string, title: string, words: string)
		for other, view in views do
			view.Visible = other == name
		end
		back.root.Visible = name ~= "All"
		prizes.title.Text = title
		line.Text = words
	end
	local function showAll()
		show("All", "WHAT'S IN A FIREWORK?", "TAP A PRIZE TO SEE IT")
	end
	back.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		showAll()
	end)

	-- Everything a lucky one can be: `entries` are heroes, or skins.
	local list = Instance.new("ScrollingFrame")
	list.Name = "Heroes"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = at(0.03, 0.195)
	list.Size = at(0.945, 0.77)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = C.Gold
	list.ZIndex = LAYER + 3
	list.Parent = views.List
	local function fill(entries: { { hero: string, skin: string?, name: string, color: Color3 } }, words: string)
		for _, child in list:GetChildren() do
			child:Destroy()
		end
		local rows = math.ceil(#entries / COLUMNS)
		list.CanvasSize = at(0, rows / ROWS)
		list.CanvasPosition = Vector2.zero
		for index, entry in entries do
			local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
			-- (Shares of the canvas, which is as tall as all rows.)
			local plate, stroke = MoreKit.plate(
				entry.skin or entry.hero,
				at((column + 0.04) / COLUMNS * 0.985, (row + 0.04) / rows),
				at(0.92 / COLUMNS * 0.985, 0.92 / rows),
				list,
				LAYER + 3
			)
			stroke.Color = entry.color
			-- (As wide as its tile, which is taller than wide.)
			local art = picture(plate, "", 0.5, 0.96)
			art.SizeConstraint = Enum.SizeConstraint.RelativeXX
			art.Position = at(0.5, 0.4)
			MenuKit.showArt(art, entry.hero, true, false, entry.skin)
			Theme.text("Name", string.upper(entry.name), C.White, at(0.04, 0.77), at(0.92, 0.2), plate, {
				strokeThickness = 1.4,
				zIndex = LAYER + 6,
			})
			tappable(plate, function()
				callbacks.showDetails(entry.hero, words, entry.skin)
			end)
		end
	end
	local function showSkins()
		local entries = {}
		for _, offer in EventOffers.inTab(EventOffers.NEW_YEAR_TAB) do
			local id = offer.skin
			if id and id ~= NewYearConfig.HERO_SKIN then
				local skin = SkinDefinitions[id]
				table.insert(entries, { hero = skin.hero, skin = id, name = skin.name, color = skin.color })
			end
		end
		fill(entries, "LIMITED SKIN")
		show("List", "LIMITED SKINS", `ONE OF THESE, AT RANDOM: {oneIn(NewYearConfig.SKIN_CHANCE)}`)
	end
	local function showMythics()
		local entries = {}
		for _, id in SummonOdds.heroesByRarity()[SummonConfig.TOKEN_RARITY] do
			table.insert(entries, { hero = id, name = HeroStats.displayName(id), color = C.Rarity.Mythic })
		end
		table.sort(entries, function(one, two)
			return one.name < two.name
		end)
		fill(entries, "MYTHIC HERO")
		show("List", "MYTHIC HEROES", `ONE OF THESE, AT RANDOM: {oneIn(NewYearConfig.MYTHIC_CHANCE)}`)
	end

	-- The lucky ones.
	local function lucky(x: number, y: number, name: string, image: string, chance: number, onTap: () -> ())
		local plate, stroke = MoreKit.plate(name, at(x, y), at(0.463, 0.25), views.All, LAYER + 3)
		picture(plate, image, 0.17, 0.92)
		local label = Theme.text("Name", name, C.White, at(0.34, 0.16), at(0.63, 0.36), plate, {
			strokeThickness = 2,
			zIndex = LAYER + 5,
		})
		Theme.text("Chance", oneIn(chance), C.GoldLight, at(0.34, 0.55), at(0.63, 0.28), plate, {
			strokeThickness = 1.8,
			zIndex = LAYER + 5,
		})
		tappable(plate, onTap)
		return stroke, label
	end
	local function icon(sheet: string): string
		return (SpriteSheets.heroes[sheet].icon :: any).image
	end
	local hero, heroSkin = NewYearConfig.HERO, NewYearConfig.HERO_SKIN
	local heroStroke = lucky(
		0.03,
		0.195,
		string.upper(HeroStats.displayName(hero)),
		icon(hero),
		NewYearConfig.HERO_CHANCE,
		function()
			callbacks.showDetails(hero, oneIn(NewYearConfig.HERO_CHANCE), nil)
		end
	)
	Theme.rarityStroke(heroStroke, HeroDefinitions[hero].look)
	local dressedStroke, dressedLabel = lucky(
		0.507,
		0.195,
		string.upper(SkinDefinitions[heroSkin].name),
		icon(SkinDefinitions[heroSkin].art),
		NewYearConfig.HERO_SKIN_CHANCE,
		function()
			callbacks.showDetails(hero, oneIn(NewYearConfig.HERO_SKIN_CHANCE), heroSkin)
		end
	)
	local skinStroke, skinLabel =
		lucky(0.03, 0.46, "LIMITED SKIN", icon("JeanGravyNewYear"), NewYearConfig.SKIN_CHANCE, showSkins)
	dressedStroke.Color, skinStroke.Color = C.White, C.White
	for _, object in { dressedStroke, dressedLabel, skinStroke, skinLabel } :: { Instance } do
		table.insert(rainbows, Rainbow.paint(object))
	end
	local mythicStroke, mythicLabel =
		lucky(0.507, 0.46, "MYTHIC HERO", icon("ThunderHero"), NewYearConfig.MYTHIC_CHANCE, showMythics)
	mythicStroke.Color, mythicLabel.TextColor3 = C.Rarity.Mythic, C.Rarity.Mythic

	-- What a size pays: the three rewards, and the one the player gets now in gold.
	local rest = 1 - NewYearConfig.LUCKY_CHANCE
	local size = 1
	local options: { [RewardId]: { plate: Frame, stroke: UIStroke, label: TextLabel, picked: TextLabel } } = {}
	local tiles: { { icon: ImageLabel, label: TextLabel, times: number } } = {}
	local function paint()
		for _, made in tiles do
			made.icon.Image = EventPanels.REWARD_ICONS[reward]
			local amount = Theme.withCommas(NewYearConfig.AMOUNT[reward] * made.times)
			made.label.Text = `{amount} {NewYearConfig.NAME[reward]}`
		end
		for id, option in options do
			local mine = id == reward
			option.label.Text = Theme.withCommas(NewYearConfig.AMOUNT[id] * NewYearConfig.SIZES[size].times)
			option.stroke.Color = if mine then C.Gold else C.Steel
			option.stroke.Thickness = if mine then 4 else 2
			option.picked.Text = if mine then "YOUR REWARD" else "TAP TO PICK"
			option.picked.TextColor3 = if mine then C.GoldLight else C.OffWhite
		end
	end
	for index, id in NewYearConfig.REWARDS do
		local plate, stroke =
			MoreKit.plate(id, at(0.03 + (index - 1) * 0.317, 0.24), at(0.306, 0.66), views.Size, LAYER + 3)
		local art = picture(plate, EventPanels.REWARD_ICONS[id], 0.5, 0.42)
		art.Position = at(0.5, 0.28)
		local function words(name: string, text: string, y: number, h: number, stroked: number): TextLabel
			return Theme.text(name, text, C.White, at(0.05, y), at(0.9, h), plate, {
				strokeThickness = stroked,
				zIndex = LAYER + 5,
			})
		end
		local label = words("Amount", "", 0.52, 0.17, 2.4)
		words("Name", NewYearConfig.NAME[id], 0.69, 0.09, 1.6)
		options[id] = { plate = plate, stroke = stroke, label = label, picked = words("Picked", "", 0.84, 0.08, 1.4) }
		tappable(plate, function()
			reward = id
			callbacks.onPick(id)
			paint()
		end)
	end
	for place = 1, #NewYearConfig.SIZES do
		-- The biggest first.
		local index = #NewYearConfig.SIZES + 1 - place
		local made = NewYearConfig.SIZES[index]
		local plate =
			MoreKit.plate(made.name, at(0.03 + (place - 1) * 0.317, 0.725), at(0.306, 0.24), views.All, LAYER + 3)
		local art = picture(plate, "", 0.17, 0.62)
		local label = Theme.text("Name", "", C.White, at(0.32, 0.16), at(0.64, 0.36), plate, {
			strokeThickness = 1.8,
			zIndex = LAYER + 5,
		})
		local chance = percent(made.chance * rest)
		Theme.text("Chance", chance, C.GoldLight, at(0.32, 0.55), at(0.64, 0.28), plate, {
			strokeThickness = 1.6,
			zIndex = LAYER + 5,
		})
		table.insert(tiles, { icon = art, label = label, times = made.times })
		tappable(plate, function()
			size = index
			paint()
			show("Size", `{made.name} FIREWORK`, `{chance} OF ALL FIREWORKS`)
		end)
	end

	return {
		open = function(id: RewardId)
			reward = id
			paint()
			showAll()
			open(prizes)
		end,
		close = function()
			prizes.shade.Visible = false
		end,
		step = function(flow: ColorSequence)
			if prizes.shade.Visible and views.All.Visible then
				for _, gradient in rainbows do
					gradient.Color = flow
				end
			end
		end,
	}
end

function EventPanels.create(page: Frame, callbacks: Callbacks): Panels
	local prizes = createPrizes(page, callbacks)

	-- MORE FIREWORKS.
	local packs = card(page, "PacksCard", at(0.1, 0.13), at(0.8, 0.74))
	packs.title.Text = "MORE FIREWORKS"
	local count = #NewYearConfig.PACKS
	local gap = 0.018
	local wide = (0.94 - gap * (count - 1)) / count
	local prices: { [string]: Theme.ArcadeButton } = {}
	for index, pack in NewYearConfig.PACKS do
		local best = pack.tag == "BEST VALUE"
		local tile =
			MoreKit.card(pack.id, at(0.03 + (index - 1) * (wide + gap), 0.17), at(wide, 0.67), packs.plate, LAYER + 3)
		MoreKit.trim(tile, best)
		local glow = picture(tile, "rbxasset://textures/glow.png", 0.5, 0.9)
		glow.ResampleMode = Enum.ResamplerMode.Default
		glow.Position = at(0.5, 0.38)
		glow.ImageColor3 = if best then C.Gold else C.Purple
		glow.ZIndex = LAYER + 4
		local box = picture(tile, Icons.NewYear.Packs[pack.id], 0.5, 0.5)
		box.Position = at(0.5, 0.38)
		local amount = `{Theme.withCommas(pack.fireworks)}`
		Theme.text(
			"Amount",
			amount,
			C.White,
			at(0.05, 0.6),
			at(0.9, 0.15),
			tile,
			{ strokeThickness = 2.4, zIndex = LAYER + 6 }
		)
		if pack.tag then
			local tag = MoreKit.frame("Tag", at(0.12, 0.03), at(0.76, 0.1), tile, LAYER + 6)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = if best then C.Crimson else C.PurpleDeep
			Theme.corner(tag, 3)
			Theme.stroke(tag, C.Ink, 1.8)
			Theme.text(
				"Text",
				pack.tag,
				C.White,
				at(0.05, 0.05),
				at(0.9, 0.9),
				tag,
				{ strokeThickness = 1.4, zIndex = LAYER + 7 }
			)
		end
		local price = `R$ {Theme.withCommas(pack.price)}`
		local buy = MoreKit.button("Buy", price, at(0.08, 0.785), at(0.84, 0.175), tile, "Green", LAYER + 6)
		buy.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			callbacks.onBuy(pack.id)
		end)
		prices[pack.id] = buy
	end
	local mythic, skin = percent(NewYearConfig.MYTHIC_CHANCE), percent(NewYearConfig.SKIN_CHANCE)
	local hero = string.upper(HeroStats.displayName(NewYearConfig.HERO))
	local heroSkin = string.upper(SkinDefinitions[NewYearConfig.HERO_SKIN].name)
	local both = NewYearConfig.HERO_CHANCE == NewYearConfig.HERO_SKIN_CHANCE
	assert(both, "the packs' odds say one chance for the hero and his skin")
	local odds = `EACH ONE: MYTHIC HERO {mythic}, LIMITED SKIN {skin}, {hero} OR THE {heroSkin} SKIN {percent(
		NewYearConfig.HERO_CHANCE
	)} EACH`
	Theme.text("Odds", odds, C.OffWhite, at(0.03, 0.865), at(0.94, 0.085), packs.plate, {
		strokeThickness = 1.5,
		zIndex = LAYER + 4,
	})

	-- The real prices, once Roblox has them.
	local asked = false
	local function loadPrices()
		if asked then
			return
		end
		asked = true
		for _, pack in NewYearConfig.PACKS do
			PageParts.askPrice(pack.productId, function(robux: number)
				prices[pack.id].setText(`R$ {Theme.withCommas(robux)}`)
			end)
		end
	end

	local phase = 0
	return {
		prizes = prizes.open,
		packs = function()
			loadPrices()
			open(packs)
		end,
		close = function()
			prizes.close()
			packs.shade.Visible = false
		end,
		step = function(dt: number)
			phase = (phase + dt * 0.28) % 1
			prizes.step(Rainbow.flow(phase))
		end,
	}
end

return EventPanels
