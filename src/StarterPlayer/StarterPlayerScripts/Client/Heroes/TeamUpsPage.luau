--!strict
-- INDEX > TEAM-UPS (owner, 2026-12-22): every team-up on one page, so players can see which heroes
-- go together before they have them.
-- - Top: the COLLECTED bar (CollectionBar), one cell per team-up, lit when both its heroes are
--   recruited, in the rarer hero's color.
-- - Below: a comic poster for each, two a row (owner, 2026-12-22: the plain boxes were too lazy). The
--   two heroes strike their attack poses back to back in a place that suits them, over a burst in the
--   status effect's color, with the name, the stat and the effect under them. A hero who isn't
--   recruited is a silhouette with a "?". Gold trim: both are recruited; green with a shine: on the
--   team; steel: not yet. The ones on the team come first, then the ones the player has both heroes
--   for, then the rest.
-- As the page opens the posters pop in one after another, and each pair slides together and strikes.
-- They breathe while shown, and a pointer over one brings it closer.
-- A tap on a poster opens the TEAM-UP screen (TeamUpModal).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local CollectionBar = require(script.Parent.CollectionBar)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView
type TeamUp = TeamUpDefinitions.TeamUp

local COLORS = SuperheroTheme.COLORS
local RAID = UiIcons.Slices.Raid

local TeamUpsPage = {}

local COLUMNS = 2
local GAP = 0.012
local CARD_ASPECT = 2.35

-- Where each pair stands (SpriteSheets.backgrounds).
local PLACES: { [string]: string } = {
	ForceFamily = "OriginTheCreatorMap",
	HotRocks = "CelestialArishMap",
	BarkAndBlast = "CelestialTeflanMap",
	MastersOfTime = "CelestialNezzranMap",
	TribalMight = "CelestialScataanMap",
	CalmAndFury = "CelestialTiamoutMap",
	RoyalSiblings = "CelestialOnegeMap",
	OldComrades = "HydraBase",
	WildCards = "Midtown",
	BestFrenemies = "Chinatown",
	TitansEnforcers = "RaidGauntletTitanMap",
	TillDeath = "CelestialZyraanMap",
	ArmoredAllies = "RoboticsLab",
	ThunderAndLies = "OriginOdinMap",
	PsychicRapport = "CelestialGameonMap",
	MindStorm = "Infinite",
	UnstoppableForce = "Foundry",
	TwinChaos = "OriginMisterWickedMap",
	SelfRepair = "RaidMadRobotMap",
	SwampShock = "PowerStation",
	SkullAndCrossbones = "HydraLab",
	SmokeAndTalons = "NewYork",
	SinisterScience = "OscorpLab",
	RedRoomSisters = "WakandanGate",
	PerfectAim = "ArenaColosseum",
	FatherAndDaughter = "PymReactor",
	DevilsRomance = "HellsKitchen",
	GammaFamily = "CelestialEzzonMap",
	SymbioticBloodline = "OriginDormamaMap",
	AerialLegacy = "RaidDeceptiveGodMap",
	MarvelLegacy = "OriginElevatedEvolusionaryMap",
	CrimsonTitanium = "ArmsFactory",
	DarkAvengers = "EmperorGodMap",
	CriminalEmpire = "Docks",
	CosmicObsession = "BossRush",
	SiblingsOfSteel = "DroneFactory",
	QuantumConflict = "QuantumLab",
	MastersOfEvil = "JabariGate",
	Thunderbolts = "VibraniumVault",
	StaneLegacy = "ExtremisLab",
	StolenCosmicPower = "RaidDrDemiseMap",
	UltimateConnection = "CelestialHargenderMap",
	LethalLegion = "TurbinePlant",
	DominionOfDeath = "TenRingsTemple",
	MidnightSons = "OriginXuWenxuMap",
	SubterraneanDominion = "MoloidKingdom",
	SkrollEmpire = "SkrollShip",
	CouncilOfConquerors = "ChronalCitadel",
	BrotherhoodAssassins = "MutantHideout",
	HorsemanOfDeath = "EvolutionTemple",
	GammaBrotherhood = "GammaBase",
	GammaAbominations = "GammaRuins",
}
local ANYWHERE = "NewYork"

-- The heroes, as shares of the poster: how tall one stands, where its feet are, and where the left
-- one stands (the right one mirrors it).
local HERO = 0.72
local FEET = 0.765
local STAND = 0.355
local SILHOUETTE = Color3.fromRGB(8, 10, 18)

-- The opening: the wait between two posters, how long a pair takes to meet, how far out it starts
-- (a share of the poster's width), and how long the strike's flash lasts.
local STAGGER = 0.07
local MEET_TIME = 0.3
local MEET_FROM = 0.2
local FLASH_TIME = 0.35
-- How long a poster waits for its pictures before it pops in without them.
local PICTURE_WAIT = 1.2
-- The posters whose pictures load as INDEX opens: the ones TEAM-UPS shows first.
local FIRST = 4
-- How many pictures a poster has to load (picturesOf).
local PICTURES = 4
-- How far each hero jolts outward as it strikes, and how far it leans out under the pointer.
local JOLT = 0.03
local LEAN = 0.018
-- One run of the shine over a poster that's on the team, with the pause after it.
local SHINE_EVERY = 3.2
local SHINE_TIME = 0.9
-- Pictures are only set on posters this many of their heights outside the list, so the page doesn't
-- hold every pair's sheets and place at once.
local NEAR = 1.5
-- A poster that hasn't popped in yet waits outside the list, which clips it, instead of being made
-- invisible: a hidden one's first frame would still show its old size, and no pictures.
local HERE = UDim2.fromScale(0.5, 0.5)
local AWAY = UDim2.fromScale(0.5, -40)
-- The hint over the posters, from its top to its height, as shares of the page: on phones and small
-- tablets (a page under SMALL_PAGE pixels high) it takes all the room between the bar and the list.
local HINT_TOP, HINT_HEIGHT = 0.127, 0.036
local HINT_TOP_SMALL, HINT_HEIGHT_SMALL = 0.115, 0.055
local SMALL_PAGE = 378
-- The smallest text the heroes' names are worth showing at.
local LEAST_CAPTION = 8

local STAT_ICONS: { [string]: string } = {
	attack = UiIcons.Atk,
	maxHp = UiIcons.Hp,
	attackSpeed = UiIcons.Speed,
	energyGain = UiIcons.Power,
	special = UiIcons.Spark,
}

type State = "On" | "Ready" | "Missing"

-- The state tag's width by its words, as a share of the poster's, and its icon's.
local TAG_WIDTHS: { [State]: number } = { On = 0.25, Ready = 0.2, Missing = 0.15 }
local TAG_ICON = 0.052

-- One of the two heroes on a poster.
type Side = {
	-- -1 for the left one, who faces left, 1 for the right one.
	facing: number,
	stand: number,
	sprite: ImageLabel,
	shadow: Frame,
	unknown: TextLabel,
	caption: TextLabel,
	art: SpriteSheets.FighterSprite?,
	size: UDim2,
	pose: string?,
}

type Card = {
	teamUp: TeamUp,
	button: TextButton,
	face: Frame,
	pop: UIScale,
	place: ImageLabel,
	-- One-pixel copies of its pictures on the page, under the COLLECTED bar: a picture only gets ready
	-- where it's drawn, and the list doesn't draw a poster that's still below its edge.
	warm: { ImageLabel },
	burst: ImageLabel,
	shine: Frame,
	shineGradient: UIGradient,
	trim: ImageLabel,
	sides: { Side },
	nameLabel: TextLabel,
	nameGradient: UIGradient,
	tag: Frame,
	tagGradient: UIGradient,
	tagIcon: ImageLabel,
	tagLabel: TextLabel,
	statIcon: ImageLabel,
	statLabel: TextLabel,
	statusIcon: ImageLabel,
	statusLabel: TextLabel,
	state: State,
	-- Whether its pictures are set.
	loaded: boolean,
	-- When its pair starts sliding together (os.clock).
	entersAt: number,
	-- Whether it holds back for its pictures.
	waiting: boolean,
	hovered: boolean,
	-- 0 to 1, how far the pointer has brought it closer.
	near: number,
}

export type TeamUpsPage = {
	root: Frame,
	bar: CollectionBar.CollectionBar,
	hint: TextLabel,
	list: ScrollingFrame,
	cards: { Card },
	-- The cards as they're shown.
	order: { Card },
	-- One-pixel copies of the first posters' pictures on INDEX itself, under its tabs: a picture is only
	-- kept ready while it's drawn somewhere, and HEROES is the page INDEX opens on.
	ahead: { ImageLabel },
	-- The window's scale (it pops in), which the list's pixels go by.
	panelScale: UIScale,
}

local function rarityOf(heroId: string): string
	return HeroDefinitions[heroId].rarity
end

local function rarer(teamUp: TeamUp): string
	local best = rarityOf(teamUp.heroes[1])
	for _, heroId in teamUp.heroes do
		local rarity = rarityOf(heroId)
		if (MenuKit.RARITY_RANK[rarity] or 0) > (MenuKit.RARITY_RANK[best] or 0) then
			best = rarity
		end
	end
	return best
end

local function layer(name: string, color: Color3, z: number, parent: Instance): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color
	made.BorderSizePixel = 0
	made.Size = UDim2.fromScale(1, 1)
	made.ZIndex = z
	made.Parent = parent
	return made
end

local function picture(name: string, z: number, parent: Instance): ImageLabel
	local made = Instance.new("ImageLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.ZIndex = z
	made.Parent = parent
	return made
end

local function see(parent: Instance, points: { NumberSequenceKeypoint }, rotation: number): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new(points)
	gradient.Rotation = rotation
	gradient.Parent = parent
	return gradient
end

local point = NumberSequenceKeypoint.new

local function buildSide(index: number, heroId: string, art: Frame, face: Frame): Side
	local facing = if index == 1 then -1 else 1
	local stand = if index == 1 then STAND else 1 - STAND
	local color = COLORS.Rarity[rarityOf(heroId)] or COLORS.Steel

	-- The rarity's light from the hero's side of the poster.
	local light = layer(`Light{index}`, color, 2, art)
	see(light, { point(0, 0.5), point(0.2, 0.8), point(0.42, 1), point(1, 1) }, if index == 1 then 0 else 180)

	local shadow = layer(`Shadow{index}`, COLORS.Ink, 4, art)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundTransparency = 0.45
	shadow.Size = UDim2.fromScale(0.27, 0.075)
	shadow.Position = UDim2.fromScale(stand, FEET - 0.01)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = shadow

	local sprite = picture(`Hero{index}`, 5, art)
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(stand, FEET)
	sprite.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local unknown = SuperheroTheme.text(
		"Unknown",
		"?",
		COLORS.White,
		UDim2.fromScale(stand - 0.1, 0.26),
		UDim2.fromScale(0.2, 0.3),
		art,
		{ strokeThickness = 2.4, zIndex = 6 }
	)

	local caption = SuperheroTheme.text(
		`Caption{index}`,
		"",
		color:Lerp(COLORS.White, 0.35),
		UDim2.fromScale(if index == 1 then 0.03 else 0.62, 0.585),
		UDim2.fromScale(0.35, 0.075),
		face,
		{
			align = if index == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			strokeThickness = 1.4,
			zIndex = 9,
		}
	)
	caption.TextScaled = false
	return {
		facing = facing,
		stand = stand,
		sprite = sprite,
		shadow = shadow,
		unknown = unknown,
		caption = caption,
		art = nil,
		size = UDim2.new(),
		pose = nil,
	}
end

-- A dark plate at the poster's foot with an icon and a line: the stat, or the status effect.
local function buildChip(name: string, x: number, color: Color3, parent: Frame): (ImageLabel, TextLabel)
	local chip = layer(name, COLORS.White, 9, parent)
	chip.Position = UDim2.fromScale(x, 0.835)
	chip.Size = UDim2.fromScale(0.465, 0.125)
	SuperheroTheme.gradient(chip, color:Lerp(COLORS.Ink, 0.55), color:Lerp(COLORS.Ink, 0.82), 90)
	SuperheroTheme.stroke(chip, COLORS.Ink, 1.6)
	local edge = layer("Edge", color, 10, chip)
	edge.Size = UDim2.new(0, 3, 1, 0)
	local icon = SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.035, 0.08), UDim2.fromScale(0.84, 0.84), chip)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.ZIndex = 10
	local label = SuperheroTheme.text(
		"Label",
		"",
		COLORS.White,
		UDim2.fromScale(0.175, 0.08),
		UDim2.fromScale(0.81, 0.84),
		chip,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 10 }
	)
	label.TextScaled = false
	return icon, label
end

local function buildCard(teamUp: TeamUp, list: ScrollingFrame, onPick: (teamUp: TeamUp) -> ()): Card
	local effectColor = StatusEffects.DEFINITIONS[teamUp.status.effect].color

	local button = Instance.new("TextButton")
	button.Name = teamUp.id
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.ZIndex = 7
	button.Parent = list

	local warm: { ImageLabel } = {}
	for index = 1, PICTURES do
		local copy = picture(`Warm{index}`, 1, list.Parent :: Instance)
		copy.Position = UDim2.new(0.02, index, 0.05, 0)
		copy.Size = UDim2.fromOffset(1, 1)
		table.insert(warm, copy)
	end

	local face = layer("Poster", COLORS.Track, 1, button)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = AWAY
	local pop = Instance.new("UIScale")
	pop.Parent = face

	-- Nothing in here may turn (Rotation): a turned picture isn't clipped, so it would show outside
	-- the poster and the list.
	local art = layer("Art", COLORS.Track, 1, face)
	art.ClipsDescendants = true
	local place = picture("Place", 1, art)
	place.AnchorPoint = Vector2.new(0.5, 0.5)
	place.Position = UDim2.fromScale(0.5, 0.5)
	place.ScaleType = Enum.ScaleType.Crop
	local burst = picture("Burst", 3, art)
	burst.AnchorPoint = Vector2.new(0.5, 0.5)
	burst.Position = UDim2.fromScale(0.5, 0.42)
	burst.SizeConstraint = Enum.SizeConstraint.RelativeYY
	burst.Image = UiIcons.Pets.Sunburst
	burst.ImageColor3 = effectColor:Lerp(COLORS.White, 0.25)
	burst.ResampleMode = Enum.ResamplerMode.Pixelated
	-- The light the pair stands before.
	local glow = layer("Glow", effectColor:Lerp(COLORS.White, 0.45), 2, art)
	see(glow, { point(0, 1), point(0.2, 1), point(0.5, 0.58), point(0.8, 1), point(1, 1) }, 0)

	local sides = {
		buildSide(1, teamUp.heroes[1], art, face),
		buildSide(2, teamUp.heroes[2], art, face),
	}

	-- The floor darkens under the words.
	local fade = layer("Fade", COLORS.Track, 7, art)
	fade.Position = UDim2.fromScale(0, 0.56)
	fade.Size = UDim2.fromScale(1, 0.44)
	see(fade, { point(0, 1), point(0.42, 0.22), point(0.62, 0.04), point(1, 0) }, 90)

	local shine = layer("Shine", COLORS.White, 8, art)
	shine.Visible = false
	local shineGradient = see(shine, {
		point(0, 1),
		point(0.42, 1),
		point(0.47, 0.72),
		point(0.5, 0.45),
		point(0.53, 0.72),
		point(0.58, 1),
		point(1, 1),
	}, 24)

	local trim = SuperheroTheme.cardBevel(face, RAID.Steel, 8, 0.34)

	local nameLabel = SuperheroTheme.text(
		"Name",
		string.upper(teamUp.name),
		COLORS.White,
		UDim2.fromScale(0.03, 0.66),
		UDim2.fromScale(0.94, 0.16),
		face,
		{ strokeThickness = 2.6, zIndex = 9 }
	)
	-- One size for every poster (MenuKit.fitShared), so the page reads evenly.
	nameLabel.TextScaled = false
	local nameGradient = SuperheroTheme.gradient(nameLabel, COLORS.White, COLORS.Gold, 90)

	local statIcon, statLabel = buildChip("Stat", 0.027, COLORS.Cobalt, face)
	statIcon.Image = STAT_ICONS[teamUp.stat :: string] or UiIcons.Star
	statLabel.Text = TeamUps.statText(teamUp)
	local statusIcon, statusLabel = buildChip("Status", 0.508, effectColor, face)
	statusIcon.Image = UiIcons.Status[teamUp.status.effect] or ""
	statusLabel.Text = string.upper(StatusEffects.DEFINITIONS[teamUp.status.effect].name)

	local tag = layer("Tag", COLORS.White, 9, face)
	tag.Position = UDim2.fromScale(0.02, 0.045)
	tag.Size = UDim2.fromScale(TAG_WIDTHS.Missing, 0.115)
	SuperheroTheme.stroke(tag, COLORS.Ink, 1.6)
	local tagGradient = SuperheroTheme.gradient(tag, COLORS.SlateLight, COLORS.SlateDeep, 90)
	local tagIcon =
		SuperheroTheme.icon("Icon", UiIcons.Lock, UDim2.new(0, 4, 0.08, 0), UDim2.fromScale(0.84, 0.84), tag)
	tagIcon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	tagIcon.ZIndex = 10
	local tagLabel = SuperheroTheme.text(
		"Label",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.08),
		UDim2.fromScale(1, 0.84),
		tag,
		{ strokeThickness = 1.4, zIndex = 10 }
	)
	tagLabel.TextScaled = false

	local card: Card = {
		teamUp = teamUp,
		button = button,
		face = face,
		pop = pop,
		place = place,
		warm = warm,
		burst = burst,
		shine = shine,
		shineGradient = shineGradient,
		trim = trim,
		sides = sides,
		nameLabel = nameLabel,
		nameGradient = nameGradient,
		tag = tag,
		tagGradient = tagGradient,
		tagIcon = tagIcon,
		tagLabel = tagLabel,
		statIcon = statIcon,
		statLabel = statLabel,
		statusIcon = statusIcon,
		statusLabel = statusLabel,
		state = "Missing",
		loaded = false,
		entersAt = 0,
		waiting = false,
		hovered = false,
		near = 0,
	}
	button.MouseEnter:Connect(function()
		SoundPlayer.play("ui_hover")
		card.hovered = true
	end)
	button.MouseLeave:Connect(function()
		card.hovered = false
	end)
	-- A finger that lifts doesn't always leave.
	button.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			card.hovered = false
		end
	end)
	button.Activated:Connect(function()
		onPick(teamUp)
	end)
	return card
end

-- How many of the two heroes the player has recruited.
local function recruited(teamUp: TeamUp, view: PlayerView): number
	local count = 0
	for _, heroId in teamUp.heroes do
		if view.heroes[heroId] then
			count += 1
		end
	end
	return count
end

-- Shows the side's hero in one of its sheet's poses. The left one's cell is read from its right edge
-- with a negative width, which flips it (as in FighterView).
local function showPose(side: Side, pose: string?)
	if side.pose == pose then
		return
	end
	side.pose = pose
	local art = side.art
	if pose == nil or art == nil then
		side.sprite.Image = ""
		return
	end
	local frame = if pose == "Attack" then art.attack else art.idle[1]
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	local offset = Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y)
	local flipped = side.facing < 0
	side.sprite.Image = art.images[(frame - 1) // art.perImage + 1]
	side.sprite.ImageRectSize = if flipped then Vector2.new(-cell.X, cell.Y) else cell
	side.sprite.ImageRectOffset = if flipped then offset + Vector2.new(cell.X, 0) else offset
end

-- The poster's pictures: its place, each hero's sheet (the idle and attack poses are both on a
-- sheet's first picture) and the effect's icon.
local function picturesOf(card: Card): { string }
	local place = SpriteSheets.backgrounds[PLACES[card.teamUp.id] or ANYWHERE]
	local list = { if place then place.image else "" }
	for _, side in card.sides do
		table.insert(list, if side.art then side.art.images[1] else "")
	end
	table.insert(list, card.statusIcon.Image)
	return list
end

-- Sets the poster's pictures, or takes them off once it's far from view.
local function load(card: Card, wanted: boolean)
	card.loaded = wanted
	for index, image in picturesOf(card) do
		card.warm[index].Image = if wanted then image else ""
	end
	card.place.Image = card.warm[1].Image
	if not wanted then
		for _, side in card.sides do
			showPose(side, nil)
		end
	end
end

local function arrived(card: Card): boolean
	for _, copy in card.warm do
		if copy.Image ~= "" and not copy.IsLoaded then
			return false
		end
	end
	return true
end

local TAGS: { [State]: { icon: string, top: Color3, bottom: Color3 } } = {
	On = { icon = UiIcons.Check, top = COLORS.Emerald, bottom = COLORS.EmeraldDeep },
	Ready = { icon = UiIcons.Star, top = COLORS.Amber, bottom = COLORS.AmberDeep },
	Missing = { icon = UiIcons.Lock, top = COLORS.Slate, bottom = COLORS.SlateDeep },
}

local function styleCard(card: Card, view: PlayerView, team: { string })
	local teamUp = card.teamUp
	local has = recruited(teamUp, view)
	local on = TeamUps.activeFor(team, teamUp.heroes[1]) ~= nil
	local state: State = if on then "On" elseif has == 2 then "Ready" else "Missing"
	card.state = state

	for index, side in card.sides do
		local heroId = teamUp.heroes[index]
		local hero = view.heroes[heroId]
		local ascended = hero ~= nil and hero.ascended
		local art = HeroArt.of(heroId, ascended, if hero then hero.skin else nil)
		if art ~= side.art then
			side.art = art
			side.pose = nil
			card.loaded = false
			if art then
				-- Every cell has the feet at its bottom middle, and the body box is the first idle frame.
				local tall = HERO / art.bodySize.Y
				side.size = UDim2.fromScale(art.cellSize.X * tall, art.cellSize.Y * tall)
			end
		end
		side.sprite.ImageColor3 = if hero then COLORS.White else SILHOUETTE
		side.unknown.Visible = hero == nil
		side.caption.Text = string.upper(HeroStats.displayName(heroId, ascended))
		side.caption.TextTransparency = if hero then 0 else 0.12
	end

	-- A pair that isn't complete stands in the dark, its burst glowing behind the silhouettes.
	card.place.ImageColor3 = if state ~= "Missing"
		then Color3.fromRGB(205, 205, 220)
		elseif has == 1 then Color3.fromRGB(104, 112, 146)
		else Color3.fromRGB(66, 74, 108)
	card.nameGradient.Color = if on
		then ColorSequence.new(COLORS.White, COLORS.EmeraldLight)
		elseif state == "Ready" then ColorSequence.new(COLORS.White, COLORS.Gold)
		else ColorSequence.new(COLORS.OffWhite, COLORS.Muted)
	card.statLabel.TextColor3 = if state == "Missing" then COLORS.Muted else COLORS.White
	card.statusLabel.TextColor3 = if state == "Missing" then COLORS.Muted else COLORS.White

	if on then
		-- Gold's shape without its color, tinted green.
		card.trim.Image = RAID.Silver
		card.trim.ImageColor3 = COLORS.Emerald
	else
		SuperheroTheme.setTrim(card.trim, state == "Ready", if state == "Ready" then nil else COLORS.SteelLight)
	end
	card.shine.Visible = on

	local tag = TAGS[state]
	card.tagGradient.Color = ColorSequence.new(tag.top, tag.bottom)
	card.tagIcon.Image = tag.icon
	card.tagLabel.Text = if on then "ON TEAM" elseif has == 2 then "OWNED" else `{has}/2`
	-- The words go beside the icon, on a plate no wider than they need: it stays clear of the heads.
	local width = TAG_WIDTHS[state]
	card.tag.Size = UDim2.fromScale(width, card.tag.Size.Y.Scale)
	card.tagLabel.Position = UDim2.fromScale(TAG_ICON / width, 0.08)
	card.tagLabel.Size = UDim2.fromScale(1 - (TAG_ICON + 0.008) / width, 0.84)
end

local function layout(page: TeamUpsPage)
	local scale = math.max(page.panelScale.Scale, 0.01)
	local width = (page.list.AbsoluteSize.X - page.list.ScrollBarThickness) / scale
	if width <= 0 then
		return
	end
	local small = page.root.AbsoluteSize.Y / scale < SMALL_PAGE
	page.hint.Position = UDim2.fromScale(0.005, if small then HINT_TOP_SMALL else HINT_TOP)
	page.hint.Size = UDim2.fromScale(0.99, if small then HINT_HEIGHT_SMALL else HINT_HEIGHT)
	local gap = width * GAP
	local cardW = (width - gap * (COLUMNS + 1)) / COLUMNS
	local cardH = cardW / CARD_ASPECT
	for index, card in page.order do
		-- One left over on the last row goes in its middle.
		local column = if index == #page.order and index % COLUMNS == 1
			then (COLUMNS - 1) / 2
			else (index - 1) % COLUMNS
		local row = (index - 1) // COLUMNS
		card.button.Position = UDim2.fromOffset(gap + column * (cardW + gap), gap + row * (cardH + gap))
		card.button.Size = UDim2.fromOffset(cardW, cardH)
	end
	page.list.CanvasSize = UDim2.fromOffset(0, gap + math.ceil(#page.order / COLUMNS) * (cardH + gap))

	local names, stats, captions = {}, {}, {}
	local tagSize = math.huge
	for _, card in page.cards do
		table.insert(names, card.nameLabel)
		table.insert(stats, card.statLabel)
		table.insert(stats, card.statusLabel)
		MenuKit.fitShared({ card.tagLabel }, cardW * card.tag.Size.X.Scale, cardH * card.tag.Size.Y.Scale, 1)
		tagSize = math.min(tagSize, card.tagLabel.TextSize)
		for _, side in card.sides do
			table.insert(captions, side.caption)
			-- Drawn smaller than its sheet, blocky shrinking would drop whole rows of a sprite's pixels.
			local art = side.art
			side.sprite.ResampleMode = if art and cardH * scale * HERO >= art.bodySize.Y
				then Enum.ResamplerMode.Pixelated
				else Enum.ResamplerMode.Default
		end
	end
	MenuKit.fitShared(names, cardW, cardH, 1)
	MenuKit.fitShared(captions, cardW, cardH, 1)
	for _, caption in captions do
		caption.Visible = caption.TextSize * scale >= LEAST_CAPTION
	end
	for _, card in page.cards do
		card.tagLabel.TextSize = tagSize
	end
	-- The chips' words go by their own plates.
	local chip = page.cards[1].statLabel.Parent :: Frame
	MenuKit.fitShared(stats, cardW * chip.Size.X.Scale, cardH * chip.Size.Y.Scale, 1)
end

-- Whether anyone can see it: every window and page it's in is open.
local function isShown(gui: GuiObject): boolean
	local at: Instance? = gui
	while at do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		elseif at:IsA("ScreenGui") then
			return at.Enabled
		end
		at = at.Parent
	end
	return false
end

local function easeOut(t: number): number
	return 1 - (1 - t) ^ 3
end

-- Past 1 and back, for a pop.
local function easeBack(t: number): number
	local u = t - 1
	return 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end

-- One frame of a poster that's in view.
local function animate(card: Card, now: number, dt: number)
	if card.waiting and now >= card.entersAt and (arrived(card) or now > card.entersAt + PICTURE_WAIT) then
		card.waiting = false
		card.entersAt = now
	end
	local away = card.waiting or now < card.entersAt
	card.face.Position = if away then AWAY else HERE
	local since = if away then 0 else now - card.entersAt
	local met = math.min(since / MEET_TIME, 1)
	card.pop.Scale = 0.86 + 0.14 * easeBack(met)
	card.near += ((if card.hovered then 1 else 0) - card.near) * math.min(dt * 12, 1)

	-- 1 as the pair strikes, down to 0.
	local flash = if met < 1 then 0 else math.max(1 - (since - MEET_TIME) / FLASH_TIME, 0)
	local alive = card.state ~= "Missing"
	local breath = if alive then math.sin(now * 2.2) else 0
	for _, side in card.sides do
		showPose(side, if met < 1 then "Idle" else "Attack")
		local out = MEET_FROM * (1 - easeOut(met)) + JOLT * flash + LEAN * card.near
		local x = side.stand + side.facing * out
		-- The two breathe in turn.
		local lift = if alive then 0.007 * (1 + breath * side.facing) else 0
		local grow = 1 + 0.05 * card.near + 0.05 * flash
		side.sprite.Position = UDim2.fromScale(x, FEET - lift)
		side.sprite.Size = UDim2.fromScale(side.size.X.Scale * grow, side.size.Y.Scale * grow)
		side.shadow.Position = UDim2.fromScale(x, FEET - 0.01)
	end

	local zoom = 1 + 0.05 * card.near
	card.place.Size = UDim2.fromScale(zoom, CARD_ASPECT * 9 / 16 * zoom)
	local size = 1.35 + 0.05 * breath + 0.12 * card.near + 0.5 * flash
	card.burst.Size = UDim2.fromScale(size, size)
	card.burst.ImageTransparency = (if alive then 0.76 else 0.8) - 0.6 * flash - 0.12 * card.near

	if card.state == "On" then
		local run = math.min((now % SHINE_EVERY) / SHINE_TIME, 1)
		card.shineGradient.Offset = Vector2.new(run * 2 - 1, 0)
		card.trim.ImageColor3 = COLORS.Emerald:Lerp(COLORS.EmeraldLight, 0.5 + 0.5 * math.sin(now * 3))
	end
end

local function step(page: TeamUpsPage, dt: number)
	if not isShown(page.list) then
		return
	end
	local now = os.clock()
	local top = page.list.AbsolutePosition.Y
	local bottom = top + page.list.AbsoluteSize.Y
	for _, card in page.order do
		local y, height = card.button.AbsolutePosition.Y, card.button.AbsoluteSize.Y
		local wanted = y < bottom + height * NEAR and y + height > top - height * NEAR
		if wanted ~= card.loaded then
			load(card, wanted)
		end
		if wanted then
			animate(card, now, dt)
		end
	end
end

-- Builds the page in `parent`, whose `list` is an empty scrolling list made by the menu.
function TeamUpsPage.create(
	parent: Frame,
	list: ScrollingFrame,
	panelScale: UIScale,
	onPick: (teamUp: TeamUp) -> ()
): TeamUpsPage
	local bar = CollectionBar.create(parent, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.105), #TeamUpDefinitions)
	local hint = SuperheroTheme.text(
		"Hint",
		"TWO HEROES WHO GO TOGETHER FIGHT BETTER ON THE SAME TEAM. TAP A TEAM-UP TO SEE HOW.",
		COLORS.OffWhite,
		UDim2.fromScale(0.005, HINT_TOP),
		UDim2.fromScale(0.99, HINT_HEIGHT),
		parent,
		{ strokeThickness = 1.3, zIndex = 6 }
	)
	local cards: { Card } = {}
	for _, teamUp in TeamUpDefinitions do
		table.insert(cards, buildCard(teamUp, list, onPick))
	end
	local ahead: { ImageLabel } = {}
	for index = 1, FIRST * PICTURES do
		local copy = picture(`Ahead{index}`, 1, parent.Parent :: Instance)
		copy.Position = UDim2.new(0.02, index, 0.03, 0)
		copy.Size = UDim2.fromOffset(1, 1)
		table.insert(ahead, copy)
	end
	local page: TeamUpsPage = {
		root = parent,
		bar = bar,
		hint = hint,
		list = list,
		cards = cards,
		order = table.clone(cards),
		ahead = ahead,
		panelScale = panelScale,
	}
	RunService.RenderStepped:Connect(function(dt: number)
		step(page, dt)
	end)
	return page
end

-- Shows the page for the player's heroes and the team shown.
function TeamUpsPage.refresh(page: TeamUpsPage, view: PlayerView, team: { string })
	local lit: { string } = {}
	local rank: { [Card]: number } = {}
	for index, card in page.cards do
		local has = recruited(card.teamUp, view)
		if has == 2 then
			table.insert(lit, rarer(card.teamUp))
		end
		styleCard(card, view, team)
		-- On the team, then by how many heroes the player has, then the list's own order.
		rank[card] = (if card.state == "On" then 0 else 3 - has) * 100 + index
	end
	table.sort(page.order, function(a: Card, b: Card): boolean
		return rank[a] < rank[b]
	end)
	CollectionBar.set(page.bar, lit)
	layout(page)
	-- With INDEX open, on either of its pages, the first posters' pictures get ready.
	local index = page.root.Parent
	if index and index:IsA("GuiObject") and isShown(index) then
		local soon: { string } = {}
		for at = 1, math.min(FIRST, #page.order) do
			for _, image in picturesOf(page.order[at]) do
				table.insert(soon, image)
			end
		end
		AssetLoader.rush(soon)
		for at, copy in page.ahead do
			copy.Image = soon[at] or ""
		end
	end
end

-- As the page opens: fills the COLLECTED bar from empty, and the posters in view pop in one after
-- another, each pair sliding together to strike. The ones further down are simply there.
function TeamUpsPage.play(page: TeamUpsPage)
	CollectionBar.play(page.bar)
	local now = os.clock()
	local top = page.list.AbsolutePosition.Y
	local bottom = top + page.list.AbsoluteSize.Y
	local shown = 0
	for _, card in page.order do
		local y, height = card.button.AbsolutePosition.Y, card.button.AbsoluteSize.Y
		if y < bottom and y + height > top then
			card.entersAt = now + shown * STAGGER
			card.waiting = true
			-- Now, not at the next step: this frame is still to be drawn.
			card.face.Position = AWAY
			shown += 1
		else
			card.entersAt = 0
			card.waiting = false
		end
	end
end

return TeamUpsPage
