--!strict
-- A player's card, opened from the PLAYERS list's INSPECT (PlayersList): their name, level and
-- @username; their team power, best wave and time played; their team (each hero's picture, grade,
-- stars, level, gear and emblem) and their pet with its passive. Another player's card has
-- CHALLENGE and TRADE, which say COMING SOON until duels and trading are built (PLAN.md, "Other
-- players"); your own card says it's yours.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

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

export type PlayerCard = {
	modal: SuperheroTheme.Modal,
	-- Everything that shows one player; rebuilt for each card.
	body: Frame,
}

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

-- One of the team's heroes: picture with its grade, name, stars, level, and its gear and emblem.
local function heroCard(hero: CardHero, position: UDim2, size: UDim2, parent: Instance)
	local definition = HeroDefinitions[hero.heroId]
	local rarity = if definition then definition.rarity else "Rare"
	local rarityColor = MenuKit.RARITY_COLORS[rarity] or COLORS.Steel
	local card = box("Hero", MenuKit.TILE_COLOR, position, size, parent, rarityColor)

	local picture = MenuKit.portrait("Picture", UDim2.fromScale(0.5, 0.03), UDim2.fromScale(0.9, 0.46), card, true)
	picture.AnchorPoint = Vector2.new(0.5, 0)
	picture.ZIndex = 7
	MenuKit.showArt(picture, hero.heroId, true, false)
	if hero.grade > 0 then
		local grade =
			box("Grade", COLORS.EmeraldDeep, UDim2.fromScale(0.62, 0.36), UDim2.fromScale(0.34, 0.11), card, COLORS.Ink)
		grade.ZIndex = 8
		local label = text("Text", `+{hero.grade}`, COLORS.White, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), grade)
		label.ZIndex = 9
	end

	local name = if definition then string.upper(definition.name) else string.upper(hero.heroId)
	text("Name", name, COLORS.White, UDim2.fromScale(0.04, 0.5), UDim2.fromScale(0.92, 0.09), card)
	starRow(rarity, UDim2.fromScale(0.05, 0.6), UDim2.fromScale(0.9, 0.07), card)
	text("Level", `LV {hero.level}`, COLORS.GoldLight, UDim2.fromScale(0.1, 0.68), UDim2.fromScale(0.8, 0.07), card)

	-- Gear in slot order, then the emblem: one small box each.
	local bySlot: { [string]: GearTypes.GearSave } = {}
	for _, piece in hero.gear do
		local gearDefinition = GearDefinitions[piece.gearId]
		if gearDefinition then
			bySlot[gearDefinition.slot] = piece
		end
	end
	local count = #GearConfig.SLOTS + 1
	local cell = 0.9 / count
	for index = 1, count do
		local slot = GearConfig.SLOTS[index]
		local piece = if slot then bySlot[slot] else nil
		local gearDefinition = if piece then GearDefinitions[piece.gearId] else nil
		local edge = if gearDefinition then MenuKit.RARITY_COLORS[gearDefinition.rarity] or COLORS.Steel else COLORS.Ink
		local itemBox = box(
			if slot then slot else "Emblem",
			MenuKit.TRACK_COLOR,
			UDim2.fromScale(0.05 + (index - 1) * cell + cell * 0.06, 0.78),
			UDim2.fromScale(cell * 0.88, 0.19),
			card,
			edge
		)
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromScale(0.08, 0.08)
		icon.Size = UDim2.fromScale(0.84, 0.84)
		icon.ZIndex = 7
		icon.Parent = itemBox
		if slot == nil then
			MenuKit.showEmblem(icon, hero.emblem)
		elseif piece then
			MenuKit.showGear(icon, piece.gearId)
			if piece.level > 0 then
				local plus = text(
					"Level",
					`+{piece.level}`,
					COLORS.GoldLight,
					UDim2.fromScale(0.3, 0.58),
					UDim2.fromScale(0.7, 0.42),
					itemBox,
					Enum.TextXAlignment.Right
				)
				plus.ZIndex = 8
			end
			local grade = GearStats.grade(piece.quality)
			local gradeLabel = text(
				"Grade",
				grade,
				MenuKit.GRADE_COLORS[grade] or COLORS.White,
				UDim2.fromScale(0, 0),
				UDim2.fromScale(0.42, 0.42),
				itemBox,
				Enum.TextXAlignment.Left
			)
			gradeLabel.ZIndex = 8
		end
	end
end

-- The pet's row: its picture, name and stars, grade, and what its passive gives the team.
local function petRow(pet: PlayerCardData, position: UDim2, size: UDim2, parent: Instance)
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
local function statRow(icon: string, label: string, value: string, y: number, parent: Instance)
	local row = box("Stat", MenuKit.BOX_COLOR, UDim2.fromScale(0, y), UDim2.fromScale(1, 0.07), parent, COLORS.Ink)
	local image = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.03, 0.12), UDim2.fromScale(0.18, 0.76), row)
	image.ZIndex = 7
	text(
		"Label",
		label,
		MenuKit.MUTED,
		UDim2.fromScale(0.16, 0.18),
		UDim2.fromScale(0.44, 0.64),
		row,
		Enum.TextXAlignment.Left
	)
	text(
		"Value",
		value,
		COLORS.GoldLight,
		UDim2.fromScale(0.56, 0.16),
		UDim2.fromScale(0.41, 0.68),
		row,
		Enum.TextXAlignment.Right
	)
end

-- A small note that rises over a button and fades (COMING SOON).
local function toast(parent: GuiObject, message: string)
	local note = SuperheroTheme.text(
		"Toast",
		message,
		COLORS.GoldLight,
		UDim2.fromScale(0, -0.75),
		UDim2.fromScale(1, 0.6),
		parent,
		{ strokeThickness = 2, zIndex = 14 }
	)
	local fade = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(note, fade, { Position = UDim2.fromScale(0, -1.15), TextTransparency = 1 }):Play()
	local stroke = note:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(0.95, note.Destroy, note)
end

local function close(card: PlayerCard)
	if not card.modal.shade.Visible then
		return
	end
	card.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
end

function PlayerCardModule.create(menuLayer: Frame): PlayerCard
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

	local card: PlayerCard = { modal = modal, body = body }
	modal.closeButton.root.Activated:Connect(function()
		close(card)
	end)
	modal.shade.Activated:Connect(function()
		close(card)
	end)
	return card
end

-- Shows `data`'s card. `mine` says it's the local player's own.
function PlayerCardModule.open(card: PlayerCard, data: PlayerCardData, mine: boolean)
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

	local lead = data.team[1]
	local frameColor = if lead and HeroDefinitions[lead.heroId]
		then MenuKit.RARITY_COLORS[HeroDefinitions[lead.heroId].rarity] or COLORS.Crimson
		else COLORS.Crimson
	local portraitBox =
		box("Portrait", MenuKit.TILE_COLOR, UDim2.fromScale(0.5, 0.01), UDim2.fromScale(0.62, 0.36), left, frameColor)
	portraitBox.AnchorPoint = Vector2.new(0.5, 0)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = portraitBox
	local portrait =
		MenuKit.portrait("Picture", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), portraitBox, true)
	portrait.ZIndex = 7
	MenuKit.showArt(portrait, if lead then lead.heroId else nil, true, false)

	local nameLabel = text(
		"Name",
		string.upper(data.displayName),
		COLORS.White,
		UDim2.fromScale(0, 0.39),
		UDim2.fromScale(1, 0.07),
		left
	)
	if data.vip then
		-- VIP's gold tag in front of the name.
		nameLabel.RichText = true
		nameLabel.Text = `<font color="#FFD24A">[VIP]</font> {nameLabel.Text}`
	end
	text(
		"Who",
		`LEVEL {data.level}   @{string.upper(data.name)}`,
		MenuKit.MUTED,
		UDim2.fromScale(0, 0.465),
		UDim2.fromScale(1, 0.045),
		left
	)
	statRow(UiIcons.Power, "TEAM POWER", PlayerCardModule.short(data.power), 0.54, left)
	statRow(UiIcons.Boss, "BEST WAVE", MenuKit.withCommas(data.bestWave), 0.625, left)
	statRow(UiIcons.Speed, "PLAYTIME", playtimeText(data.playtime), 0.71, left)
	statRow(UiIcons.Emblem, "RAIDS WON", MenuKit.withCommas(data.raidsWon), 0.795, left)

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
	local slots = 4
	local gap = 0.015
	local width = (1 - gap * (slots - 1)) / slots
	for index = 1, slots do
		local hero = data.team[index]
		local position = UDim2.fromScale((index - 1) * (width + gap), 0.07)
		local size = UDim2.fromScale(width, 0.56)
		if hero then
			heroCard(hero, position, size, right)
		else
			local empty = box("Empty", MenuKit.LOCKED_COLOR, position, size, right, COLORS.Ink)
			text("Text", "EMPTY", MenuKit.MUTED, UDim2.fromScale(0.1, 0.45), UDim2.fromScale(0.8, 0.1), empty)
		end
	end

	petRow(data, UDim2.fromScale(0, 0.66), UDim2.fromScale(1, 0.15), right)

	if mine then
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
				text = which,
				position = UDim2.fromScale(0.02 + (index - 1) * 0.36, 0.85),
				size = UDim2.fromScale(0.32, 0.11),
				parent = right,
				palette = if which == "CHALLENGE" then CHALLENGE_PALETTE else TRADE_PALETTE,
				zIndex = 8,
			})
			button.root.Activated:Connect(function()
				SoundPlayer.play("ui_error")
				toast(button.root, if which == "CHALLENGE" then "DUELS: COMING SOON" else "TRADING: COMING SOON")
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
