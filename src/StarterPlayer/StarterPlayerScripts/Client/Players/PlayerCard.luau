--!strict
-- A player's card, opened from the PLAYERS list's INSPECT (PlayersList), from a leaderboard row
-- (LeaderboardPage, as it was when they were last here) and from a guild's MEMBERS (MemberCard, the same
-- with the leader's buttons): their name, level and
-- @username; their team power, best wave and time played; their team (each hero's picture, grade,
-- stars, level, gear and emblem) and their pet with its passive. Another player's card has
-- CHALLENGE and TRADE. Your own card says it's yours, and tapping its portrait changes your picture:
-- the hero, and a VIP's border and crown (HeroIconPicker).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local DuelMenu = require(script.Parent.DuelMenu)
local TradeMenu = require(script.Parent.TradeMenu)
local HeroIconPicker = require(script.Parent.HeroIconPicker)
local PlayerInspect = require(script.Parent.PlayerInspect)
local ItemTile = require(script.Parent.Parent.UI.ItemTile)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)

type PlayerCardData = PlayerDataTypes.PlayerCard
type CardHero = PlayerDataTypes.CardHero

local COLORS = SuperheroTheme.COLORS

local CHALLENGE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(255, 192, 84),
	mid = COLORS.Amber,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Gold,
}
local TRADE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(98, 236, 150),
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Emerald,
}

-- The widest a star may be in a hero card's row of stars (MenuKit.showStars).
local STAR_WIDEST = 0.14

-- Shared top edge for the portrait and team, and bottom edge for stats and actions.
local CARD_TOP = 0.07
local FOOTER_BOTTOM = 0.96
local STAT_HEIGHT = 0.085
local STAT_GAP = 0.018

export type PlayerCard = {
	modal: SuperheroTheme.Modal,
	-- Everything that shows one player; rebuilt for each card.
	body: Frame,
	inspect: PlayerInspect.Inspector,
	picker: HeroIconPicker.HeroIconPicker,
}

-- A button of whoever opened the card, in CHALLENGE and TRADE's place (three at most).
export type Act = { text: string, palette: SuperheroTheme.ButtonPalette, run: () -> () }

local PlayerCardModule = {}

-- A number the way the list and card show power: 135.8K, 2.1M.
function PlayerCardModule.short(value: number): string
	if value >= 1e6 then
		return string.format("%.1fM", value / 1e6)
	elseif value >= 1e4 then
		return string.format("%.1fK", value / 1e3)
	end
	return MenuKit.withCommas(value)
end

-- Seconds played as hours and minutes: 38H 45M (or just minutes under an hour).
local function playtimeText(seconds: number): string
	local minutes = math.floor(seconds / 60)
	local hours = minutes // 60
	if hours > 0 then
		return `{hours}H {minutes % 60}M`
	end
	return `{minutes}M`
end

local function text(
	name: string,
	content: string,
	color: Color3,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	align: Enum.TextXAlignment?
): TextLabel
	return SuperheroTheme.text(name, content, color, position, size, parent, {
		align = align,
		strokeThickness = 1.5,
		zIndex = 7,
	})
end

local function box(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance, edge: Color3): Frame
	local made = MenuKit.frame(name, color, position, size, parent)
	made.ZIndex = 6
	SuperheroTheme.stroke(made, edge, 2)
	return made
end

-- A row of star pictures for a hero's rarity.
local function starRow(rarity: string, position: UDim2, size: UDim2, parent: Instance)
	local row = Instance.new("Frame")
	row.Name = "Stars"
	row.BackgroundTransparency = 1
	row.Position = position
	row.Size = size
	row.ZIndex = 7
	row.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = row
	local stars: { ImageLabel } = {}
	for index = 1, HeroStats.MAX_STARS do
		local star = Instance.new("ImageLabel")
		star.Name = `Star{index}`
		star.BackgroundTransparency = 1
		star.ScaleType = Enum.ScaleType.Fit
		star.ResampleMode = Enum.ResamplerMode.Pixelated
		star.LayoutOrder = index
		star.ZIndex = 7
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = star
		star.Parent = row
		table.insert(stars, star)
	end
	MenuKit.showStars(stars, rarity, STAR_WIDEST)
end

-- Keep the crest and the three gear buttons separate from the hero hit area.
local function tap(parent: GuiObject, name: string, callback: () -> (), height: number?)
	local button = MenuKit.blankButton(name, COLORS.White, UDim2.new(), UDim2.fromScale(1, height or 1), parent)
	button.BackgroundTransparency = 1
	button.ZIndex = 10
	button.MouseEnter:Connect(function()
		button.BackgroundTransparency = 0.9
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundTransparency = 1
	end)
	button.Activated:Connect(callback)
end

local function heroCard(
	hero: CardHero,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	inspect: PlayerInspect.Inspector
)
	local id = hero.heroId
	local rarity = HeroDefinitions[id].rarity
	local card = box("Hero", COLORS.White, position, size, parent, COLORS.Ink)
	SuperheroTheme.styleRarityPlate(SuperheroTheme.gradient(card, COLORS.White, COLORS.White), rarity)
	local glow = MenuKit.frame("Glow", COLORS.White, UDim2.new(), UDim2.fromScale(1, 1), card)
	glow.ZIndex = 3
	local picture = MenuKit.portrait("Picture", UDim2.fromScale(0.5, 0.035), UDim2.fromScale(0.9, 0.45), card, true)
	picture.AnchorPoint = Vector2.new(0.5, 0)
	picture.ZIndex = 7
	PlayerPortrait.showHero(picture, { heroId = id, ascended = hero.ascended, skin = hero.skin })
	SuperheroTheme.styleRarityGlow(glow, rarity, true)
	SuperheroTheme.styleCard(glow, picture, rarity, "Team")
	local setGrade = SuperheroTheme.heroGradeBadge(card, UDim2.fromScale(0.59, 0.368), UDim2.fromScale(0.35, 0.102), 9)
	setGrade(hero.grade)
	tap(card, "InspectHero", function()
		inspect.open({ heroId = id })
	end, 0.75)

	local emblem = hero.emblem
	if emblem then
		local crest = MenuKit.portrait("Emblem", UDim2.fromScale(0.045, 0.48), UDim2.fromScale(0.34, 0.19), card, true)
		crest.AnchorPoint = Vector2.new(0, 1)
		crest.ZIndex = 11
		MenuKit.showEmblem(crest, emblem)
		tap(crest, "InspectEmblem", function()
			inspect.open({ heroId = id, emblem = emblem })
		end)
	end

	local name = string.upper(HeroStats.displayName(id, hero.ascended))
	text("Name", name, COLORS.White, UDim2.fromScale(0.04, 0.495), UDim2.fromScale(0.92, 0.084), card)
	starRow(rarity, UDim2.fromScale(0.05, 0.588), UDim2.fromScale(0.9, 0.066), card)
	text("Level", `LV {hero.level}`, COLORS.GoldLight, UDim2.fromScale(0.1, 0.665), UDim2.fromScale(0.8, 0.069), card)

	local worn = GearStats.worn(hero.gear, id)
	local cell = 0.92 / #GearConfig.SLOTS
	for index, slot in GearConfig.SLOTS do
		local piece = worn[slot]
		local tile = ItemTile.create(
			slot,
			UDim2.fromScale(0.04 + (index - 1) * cell + cell * 0.055, 0.786),
			UDim2.fromScale(cell * 0.89, 0.17),
			card,
			6
		)
		tile.showGear(piece)
		if piece then
			tap(tile.root, "InspectGear", function()
				inspect.open({ heroId = id, pieceId = piece.id })
			end)
		end
	end
end

-- The pet's row: its picture, name and stars, grade, and what its passive gives the team.
local function petRow(
	pet: PlayerCardData,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	inspect: PlayerInspect.Inspector
)
	local owned = pet.pet
	local row = box("Pet", MenuKit.BOX_COLOR, position, size, parent, COLORS.PurpleLight)
	if owned == nil then
		text(
			"None",
			"NO PET EQUIPPED",
			MenuKit.MUTED,
			UDim2.fromScale(0.04, 0.3),
			UDim2.fromScale(0.92, 0.4),
			row,
			Enum.TextXAlignment.Left
		)
		return
	end
	local definition = PetDefinitions[owned.petId]
	local trim = SuperheroTheme.cardBevel(row, UiIcons.Slices.Raid.Steel, 6, 0.4)
	SuperheroTheme.rarityTrim(trim, definition.rarity)
	tap(row, "InspectPet", function()
		inspect.open({ petId = owned.id })
	end)
	local art = SpriteSheets.pets[owned.petId]
	local picture = MenuKit.portrait("Picture", UDim2.fromScale(0.015, 0.08), UDim2.fromScale(0.12, 0.84), row, true)
	picture.ZIndex = 7
	picture.Image = if art then art.portrait.image else ""
	local name = if definition then string.upper(definition.name) else string.upper(owned.petId)
	local stars = string.rep("★", owned.stars or 0)
	text(
		"Name",
		`PET: {name} {stars}`,
		COLORS.White,
		UDim2.fromScale(0.16, 0.1),
		UDim2.fromScale(0.62, 0.36),
		row,
		Enum.TextXAlignment.Left
	)
	local grade = PetStats.grade(owned.quality)
	text(
		"Grade",
		`GRADE {grade}`,
		MenuKit.GRADE_COLORS[grade] or COLORS.White,
		UDim2.fromScale(0.78, 0.1),
		UDim2.fromScale(0.2, 0.36),
		row,
		Enum.TextXAlignment.Right
	)
	local passive = string.upper(PetStats.describePassive(owned.petId, owned.quality, owned.stars))
	local line = text(
		"Passive",
		passive,
		COLORS.OffWhite,
		UDim2.fromScale(0.16, 0.52),
		UDim2.fromScale(0.82, 0.38),
		row,
		Enum.TextXAlignment.Left
	)
	line.TextWrapped = true
	local stroke = line:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 1
	end
end

-- A line on the left: icon, what it is, and its value.
local function statRow(icon: string, label: string, value: string, index: number, parent: Instance)
	local y = FOOTER_BOTTOM - STAT_HEIGHT - (4 - index) * (STAT_HEIGHT + STAT_GAP)
	local row =
		box("Stat", MenuKit.BOX_COLOR, UDim2.fromScale(0, y), UDim2.fromScale(1, STAT_HEIGHT), parent, COLORS.Ink)
	local image = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.09, 0.5), UDim2.fromScale(0.12, 0.68), row)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.ZIndex = 7
	text(
		"Label",
		label,
		MenuKit.MUTED,
		UDim2.fromScale(0.17, 0.22),
		UDim2.fromScale(0.435, 0.56),
		row,
		Enum.TextXAlignment.Left
	)
	text(
		"Value",
		value,
		COLORS.GoldLight,
		UDim2.fromScale(0.62, 0.22),
		UDim2.fromScale(0.345, 0.56),
		row,
		Enum.TextXAlignment.Right
	)
end

local function close(card: PlayerCard)
	if not card.modal.shade.Visible then
		return
	end
	card.inspect.close()
	card.picker.close()
	card.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
end

-- `onPick` gets what the local player picks for their own picture (HeroIconPicker).
function PlayerCardModule.create(
	menuLayer: Frame,
	onPick: (pick: HeroIconPicker.Pick, value: string | number) -> ()
): PlayerCard
	local modal = SuperheroTheme.modal({
		name = "PlayerCard",
		title = "PLAYER",
		parent = menuLayer,
		size = UDim2.fromScale(0.74, 0.8),
	})
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromScale(0.01, 0.06)
	body.Size = UDim2.fromScale(0.98, 0.92)
	body.ZIndex = 5
	body.Parent = modal.content

	SuperheroTheme.cardBevel(modal.panel.root, UiIcons.Slices.Raid.Gold, 8, 0.85)
	local card: PlayerCard = {
		modal = modal,
		body = body,
		inspect = PlayerInspect.create(menuLayer),
		picker = HeroIconPicker.create(menuLayer, onPick),
	}
	modal.closeButton.root.Activated:Connect(function()
		close(card)
	end)
	modal.shade.Activated:Connect(function()
		close(card)
	end)
	return card
end

-- Shows `data`'s card. `mine` says it's the local player's own. `seen` is for a card from a
-- leaderboard, whoever's it is: that line about their last visit takes the buttons' place, since the
-- player may not be here. `extra.acts` go there instead of the line. `extra.bare`: only their name, level, picture
-- and power are known.
function PlayerCardModule.open(
	card: PlayerCard,
	data: PlayerCardData,
	mine: boolean,
	locked: boolean?,
	seen: string?,
	extra: { acts: { Act }?, bare: boolean? }?
)
	local acts = if extra then extra.acts or {} else {}
	local bare = extra ~= nil and extra.bare == true
	card.inspect.update(data)
	local body = card.body
	body:ClearAllChildren()
	card.modal.titleLabel.Text = string.upper(data.displayName)

	-- Left: who they are and their numbers.
	local left = Instance.new("Frame")
	left.Name = "Left"
	left.BackgroundTransparency = 1
	left.Size = UDim2.fromScale(0.28, 1)
	left.ZIndex = 5
	left.Parent = body

	-- A VIP's heading is their own level (VIP 15's title), whatever border and crown they picked.
	-- One that's hidden from others (you see your own, admins everyone's) says so instead of the level's name.
	local vip = VipConfig.LEVELS[data.vip]
	local heading = if vip == nil
		then "PROFILE"
		elseif data.vipHidden then `VIP {data.vip}  (HIDDEN)`
		elseif data.vip == #VipConfig.LEVELS then VipConfig.TITLE
		else `VIP {data.vip}  {vip.name}`
	local headingColor = if vip then vip.light else COLORS.GoldLight
	text("ProfileTitle", heading, headingColor, UDim2.new(), UDim2.fromScale(1, 0.055), left)
	-- The best of their VIP seasons gets a line of its own under the name, from the picture's height.
	local season = if data.vipTitle then VipSeason.titleText(data.vipTitle) else nil
	local lift = if season then 0.045 else 0
	local shown = data.icon
	local portrait =
		PlayerPortrait.create(UDim2.fromScale(0.5, CARD_TOP), UDim2.fromScale(0.62, 0.32 - lift), left, 0.45)
	local portraitBox = portrait.root
	portraitBox.AnchorPoint = Vector2.new(0.5, 0)
	portrait.show(shown, data.vipBorder or data.vip, data.vipCrown or data.vip)
	if mine and seen == nil then
		-- A strip along the bottom of the picture, under a VIP's metal trim.
		local strip =
			MenuKit.frame("Change", COLORS.Ink, UDim2.fromScale(0.05, 0.78), UDim2.fromScale(0.9, 0.18), portraitBox)
		strip.BackgroundTransparency = 0.2
		strip.ZIndex = 7
		text("Label", "CHANGE LOOK", COLORS.GoldLight, UDim2.fromScale(0.05, 0.12), UDim2.fromScale(0.9, 0.66), strip)
		tap(portraitBox, "ChangeLook", card.picker.open)
	elseif shown then
		-- Only a hero on the team has a build to inspect.
		for _, hero in data.team do
			if hero.heroId == shown.heroId then
				tap(portraitBox, "InspectHero", function()
					card.inspect.open({ heroId = shown.heroId })
				end)
				break
			end
		end
	end

	text(
		"Name",
		string.upper(data.displayName),
		COLORS.White,
		UDim2.fromScale(0, 0.408 - lift),
		UDim2.fromScale(1, 0.07),
		left
	)
	text(
		"Who",
		if bare then `LEVEL {data.level}` else `LEVEL {data.level}   @{string.upper(data.name)}`,
		MenuKit.MUTED,
		UDim2.fromScale(0, 0.484 - lift),
		UDim2.fromScale(1, 0.045),
		left
	)
	if season then
		local color = VipSeason.colorOf(data.vipTitle :: number)
		text("Season", season, color, UDim2.fromScale(0, 0.49), UDim2.fromScale(1, 0.04), left)
	end
	statRow(UiIcons.Power, "TEAM POWER", PlayerCardModule.short(data.power), 1, left)
	statRow(UiIcons.Boss, "BEST WAVE", if bare then "?" else MenuKit.withCommas(data.bestWave), 2, left)
	statRow(UiIcons.Speed, "PLAYTIME", if bare then "?" else playtimeText(data.playtime), 3, left)
	statRow(UiIcons.Emblem, "RAIDS WON", if bare then "?" else MenuKit.withCommas(data.raidsWon), 4, left)
	-- The arena rank they ended last season on: its crest beside the picture, and its name.
	if data.arena then
		local rank = ArenaRules.rankAt(data.arena.rank)
		local crest = SuperheroTheme.icon(
			"ArenaCrest",
			UiIcons.Arena.Ranks[data.arena.rank] or "",
			UDim2.fromScale(0.925, CARD_TOP + 0.18),
			UDim2.fromScale(0.3, 0.15),
			left,
			true
		)
		crest.AnchorPoint = Vector2.new(0.5, 0.5)
		crest.ResampleMode = Enum.ResamplerMode.Default
		crest.ZIndex = 12
		text(
			"ArenaRank",
			`ARENA {rank.name}`,
			rank.color:Lerp(COLORS.White, 0.25),
			UDim2.fromScale(0, 0.532),
			UDim2.fromScale(1, 0.032),
			left
		)
	end

	-- Right: the team, the pet, and what you can do with them.
	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.Position = UDim2.fromScale(0.31, 0)
	right.Size = UDim2.fromScale(0.69, 1)
	right.ZIndex = 5
	right.Parent = body

	text(
		"TeamTitle",
		"TEAM",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0.0),
		UDim2.fromScale(0.2, 0.055),
		right,
		Enum.TextXAlignment.Left
	)
	text(
		"Hint",
		if bare then "" else "TAP A HERO, ITEM, EMBLEM OR PET TO INSPECT",
		COLORS.Muted,
		UDim2.fromScale(0.20, 0.006),
		UDim2.fromScale(0.80, 0.042),
		right,
		Enum.TextXAlignment.Right
	)
	local slots = 4
	local gap = 0.015
	local width = (1 - gap * (slots - 1)) / slots
	for index = 1, slots do
		local hero = data.team[index]
		local position = UDim2.fromScale((index - 1) * (width + gap), CARD_TOP)
		local size = UDim2.fromScale(width, 0.56)
		if hero then
			heroCard(hero, position, size, right, card.inspect)
		else
			local empty = box("Empty", MenuKit.LOCKED_COLOR, position, size, right, COLORS.Ink)
			text(
				"Text",
				if bare then "?" else "EMPTY",
				MenuKit.MUTED,
				UDim2.fromScale(0.1, 0.45),
				UDim2.fromScale(0.8, 0.1),
				empty
			)
		end
	end

	if bare then
		local sorry = "COULDN'T LOAD THEIR TEAM. TRY AGAIN LATER"
		text("Sorry", sorry, COLORS.CrimsonLight, UDim2.fromScale(0, 0.7), UDim2.fromScale(1, 0.055), right)
	else
		petRow(data, UDim2.fromScale(0, 0.66), UDim2.fromScale(1, 0.15), right, card.inspect)
	end

	if #acts > 0 then
		for index, act in acts do
			local button = SuperheroTheme.arcadeButton({
				name = `Act{index}`,
				text = act.text,
				position = UDim2.fromScale((index - 1) * 0.34, FOOTER_BOTTOM - 0.11),
				size = UDim2.fromScale(0.32, 0.11),
				parent = right,
				palette = act.palette,
				zIndex = 8,
			})
			button.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				act.run()
			end)
		end
	elseif seen then
		text("Seen", seen, COLORS.CyanLight, UDim2.fromScale(0, 0.85), UDim2.fromScale(1, 0.055), right)
		text(
			"SeenHint",
			if bare then "" else "TEAM, GEAR AND PET AS OF THEIR LAST VISIT",
			MenuKit.MUTED,
			UDim2.fromScale(0, 0.915),
			UDim2.fromScale(1, 0.038),
			right
		)
	elseif mine then
		text(
			"Mine",
			"THIS IS YOUR CARD - EVERYONE IN THE SERVER CAN SEE IT IN PLAYERS",
			MenuKit.MUTED,
			UDim2.fromScale(0, 0.86),
			UDim2.fromScale(1, 0.05),
			right
		)
	else
		for index, which in { "CHALLENGE", "TRADE" } do
			local button = SuperheroTheme.arcadeButton({
				name = which,
				text = if which == "TRADE" and locked then TradeMenu.LOCK_TEXT else which,
				position = UDim2.fromScale(0.02 + (index - 1) * 0.36, FOOTER_BOTTOM - 0.11),
				size = UDim2.fromScale(0.32, 0.11),
				parent = right,
				palette = if which == "CHALLENGE"
					then CHALLENGE_PALETTE
					elseif locked then SuperheroTheme.PALETTES.AutoOff
					else TRADE_PALETTE,
				zIndex = 8,
			})
			button.root.Activated:Connect(function()
				if which == "TRADE" then
					TradeMenu.request(data.userId)
				else
					DuelMenu.request(data.userId)
				end
			end)
		end
	end

	local modal = card.modal
	if not modal.shade.Visible then
		modal.panelScale.Scale = 0.92
		modal.shade.Visible = true
		TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SoundPlayer.play("ui_modal_open")
	end
end

function PlayerCardModule.close(card: PlayerCard)
	close(card)
end

function PlayerCardModule.isOpen(card: PlayerCard): boolean
	return card.modal.shade.Visible
end

return PlayerCardModule
