--!strict
-- The TEAM-UP screen (owner, 2026-12-22): one team-up's details, opened by its underlined name
-- wherever a menu shows it (AbilitySwitch, the line under the team's cards), by its card in INDEX >
-- TEAM-UPS (TeamUpsPage), and by the callout on the TEAM-UP tab (TeamUpCallout).
-- - Left and right: the two heroes. In HEROES each has a button that puts it on the team shown (or
--   opens SWAP when the team is full), and a hero who isn't recruited is a silhouette.
-- - Middle: the name, whether it's on, the stat both get, and the status effect with what it does.
-- The two heroes slide in and meet as it opens. X, or a tap outside the window, closes it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView
type TeamUp = TeamUpDefinitions.TeamUp

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices.Buttons

local TeamUpModal = {}

-- Over the hero details (20), the summon preview (24) and the origins ring (30), under SWAP (40),
-- which its EQUIP can open.
local MODAL_Z = 35
local STAR_WIDTH = 0.15
-- A hero card's width and height, as shares of the window, with its button under it and without.
local CARD_WIDTH = 0.27
local CARD_HEIGHT = 0.8
local CARD_HEIGHT_ALONE = 0.98
-- How far apart the two cards start, and how long they take to meet.
local MEET_FROM = 0.07
local MEET_TIME = 0.28

local STAT_ICONS: { [string]: string } = {
	attack = UiIcons.Atk,
	maxHp = UiIcons.Hp,
	attackSpeed = UiIcons.Speed,
	energyGain = UiIcons.Power,
	special = UiIcons.Spark,
}

local EQUIP: SuperheroTheme.ButtonPalette = {
	top = COLORS.EmeraldLight,
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = SLICES.Emerald,
}
local GOLD: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Gold,
}
local DONE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.EmeraldLight,
	slice = SLICES.Slate,
}
local LOCKED: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Slate,
}

type HeroCard = {
	root: Frame,
	-- Where the card rests; it slides here as the screen opens.
	restX: number,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	art: ImageLabel,
	roleIcon: ImageLabel,
	originIcon: ImageLabel,
	lockIcon: ImageLabel,
	stars: { ImageLabel },
	levelLabel: TextLabel,
	nameLabel: TextLabel,
	button: SuperheroTheme.ArcadeButton,
	heroId: string?,
	-- What a tap on the button does, if anything.
	canPress: boolean,
}

-- The effect's tip: its text size at most, as a share of the effect box's height.
local TIP_SIZE = 0.07
-- ... but no smaller than this on a phone, where that share is 7 pixels.
local LEAST_TIP = 9

export type Callbacks = {
	-- The button under a hero who isn't on the team: EQUIP, SWAP IN, or USE IN BAG for a hero whose
	-- copy still waits in the BAG. Nil: the screen has no buttons (another player's team, a preview).
	onEquip: ((heroId: string) -> ())?,
}

export type TeamUpModal = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	cards: { HeroCard },
	nameLabel: TextLabel,
	stateChip: Frame,
	stateLabel: TextLabel,
	stateScale: UIScale,
	statIcon: ImageLabel,
	statLabel: TextLabel,
	statusIcon: ImageLabel,
	statusName: TextLabel,
	statusText: TextLabel,
	statusTip: TextLabel,
	teamUp: TeamUp?,
	view: PlayerView?,
	-- The team it would work on. Nil: the screen doesn't say whether it's on.
	team: { string }?,
	-- Whether it was on when last shown, so turning it on can be told.
	on: boolean,
}

local function buildCard(index: number, parent: Frame): HeroCard
	local restX = if index == 1 then 0 else 1 - CARD_WIDTH
	local root = Instance.new("Frame")
	root.Name = `Hero{index}`
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(restX, 0)
	root.Size = UDim2.fromScale(CARD_WIDTH, CARD_HEIGHT)
	root.ZIndex = 6
	root.Parent = parent
	SuperheroTheme.corner(root, 4)
	local rimGradient = SuperheroTheme.triGradient(root, COLORS.SteelLight, COLORS.Steel, COLORS.SteelDeep)
	SuperheroTheme.stroke(root, COLORS.Ink, 2.2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 7
	plate.Parent = root
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.4)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = COLORS.Steel
	glow.BackgroundTransparency = 0.65
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate

	local art = SuperheroTheme.icon("Art", "", UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.88, 0.6), plate, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 8

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0.05, 0.03),
		UDim2.fromScale(0.2, 0.14),
		plate,
		true
	)
	roleIcon.ZIndex = 9
	local originIcon =
		SuperheroTheme.icon("OriginIcon", "", UDim2.fromScale(0.95, 0.03), UDim2.fromScale(0.2, 0.14), plate, true)
	originIcon.AnchorPoint = Vector2.new(1, 0)
	originIcon.ZIndex = 9
	local lockIcon =
		SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.3, 0.2), plate, true)
	lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	lockIcon.ZIndex = 10

	local levelLabel = SuperheroTheme.text(
		"Level",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.65),
		UDim2.fromScale(0.9, 0.08),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 9 }
	)

	local row = Instance.new("Frame")
	row.Name = "Stars"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0.06, 0.765)
	row.Size = UDim2.fromScale(0.88, 0.085)
	row.ZIndex = 9
	row.Parent = plate
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 1)
	layout.Parent = row
	local stars: { ImageLabel } = {}
	for star = 1, HeroStats.MAX_STARS do
		local made =
			SuperheroTheme.icon(`Star{star}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(STAR_WIDTH, 0.95), row, true)
		made.ZIndex = 9
		table.insert(stars, made)
	end

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.87),
		UDim2.fromScale(0.92, 0.1),
		plate,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	local button = SuperheroTheme.arcadeButton({
		name = `Equip{index}`,
		text = "EQUIP",
		position = UDim2.fromScale(restX, CARD_HEIGHT + 0.03),
		size = UDim2.fromScale(CARD_WIDTH, 0.97 - CARD_HEIGHT),
		parent = parent,
		palette = EQUIP,
		zIndex = 6,
	})

	return {
		root = root,
		restX = restX,
		rimGradient = rimGradient,
		plateGradient = plateGradient,
		glow = glow,
		art = art,
		roleIcon = roleIcon,
		originIcon = originIcon,
		lockIcon = lockIcon,
		stars = stars,
		levelLabel = levelLabel,
		nameLabel = nameLabel,
		button = button,
		heroId = nil,
		canPress = false,
	}
end

local function showHero(self: TeamUpModal, card: HeroCard, heroId: string)
	card.heroId = heroId
	local definition = HeroDefinitions[heroId]
	local rarity = definition.rarity
	local view = self.view
	local hero = if view then view.heroes[heroId] else nil
	-- Without a player's data (another player's team, a preview) the hero just shows.
	local known = view == nil or hero ~= nil
	local inBag = view ~= nil and hero == nil and (view.heroItems[heroId] or 0) > 0

	local ascended = hero ~= nil and hero.ascended == true
	local art = HeroArt.of(heroId, ascended, if hero then hero.skin else nil)
	card.art.Image = if art then art.card.image else ""
	card.art.ImageColor3 = if known or inBag then COLORS.White else Color3.fromRGB(14, 16, 24)
	card.lockIcon.Visible = not known and not inBag
	card.roleIcon.Image = UiIcons.Roles[definition.role] or UiIcons.Roles.Tank
	card.originIcon.Image = UiIcons.Origins[definition.origin]
	MenuKit.showStars(card.stars, rarity, STAR_WIDTH)
	for _, star in card.stars do
		star.ImageTransparency = if known then 0 else 0.55
	end
	card.nameLabel.Text = string.upper(HeroStats.displayName(heroId, ascended))
	card.nameLabel.TextColor3 = if known then COLORS.White else COLORS.Muted
	card.levelLabel.Text = if hero then `LV {hero.level}` else ""

	SuperheroTheme.styleRarityGlow(card.glow, rarity, known)
	SuperheroTheme.styleCard(card.glow, card.art, if known then rarity else nil, "Team")
	if known then
		SuperheroTheme.styleRarityPlate(card.plateGradient, rarity)
		SuperheroTheme.styleRarityRim(card.rimGradient, rarity)
	else
		card.plateGradient.Rotation = 90
		card.plateGradient.Color = ColorSequence.new(COLORS.DownPlateTop, COLORS.Track)
		SuperheroTheme.stopRarityShimmer(card.rimGradient)
		card.rimGradient.Rotation = 90
		card.rimGradient.Color = ColorSequence.new(COLORS.Slate, COLORS.SlateDeep)
	end

	local hasButton = view ~= nil and self.callbacks.onEquip ~= nil
	card.root.Size = UDim2.fromScale(CARD_WIDTH, if hasButton then CARD_HEIGHT else CARD_HEIGHT_ALONE)
	card.button.root.Visible = hasButton
	local team = self.team
	local onTeam = team ~= nil and table.find(team, heroId) ~= nil
	card.canPress = false
	if onTeam then
		card.button.setText("ON TEAM")
		card.button.setPalette(DONE)
	elseif hero then
		card.canPress = true
		local open = team == nil or TeamSlots.firstOpen(team) ~= nil
		card.button.setText(if open then "EQUIP" else "SWAP IN")
		card.button.setPalette(if open then EQUIP else GOLD)
	elseif inBag then
		card.canPress = true
		card.button.setText("USE IN BAG")
		card.button.setPalette(GOLD)
	else
		card.button.setText("NOT RECRUITED")
		card.button.setPalette(LOCKED)
	end
end

local function isOn(self: TeamUpModal): boolean
	local team, teamUp = self.team, self.teamUp
	return team ~= nil and teamUp ~= nil and TeamUps.activeFor(team, teamUp.heroes[1]) ~= nil
end

local function refresh(self: TeamUpModal)
	local teamUp = self.teamUp
	if teamUp == nil then
		return
	end
	for index, card in self.cards do
		showHero(self, card, teamUp.heroes[index])
	end
	self.nameLabel.Text = string.upper(teamUp.name)

	local on = isOn(self)
	self.on = on
	self.stateLabel.Text = if on
		then "ON: BOTH ARE ON THE TEAM"
		elseif self.team then "PUT BOTH ON THE TEAM"
		else "WORKS WITH BOTH ON THE TEAM"
	self.stateLabel.TextColor3 = if on then COLORS.White else COLORS.OffWhite
	self.stateChip.BackgroundColor3 = if on then COLORS.EmeraldDeep else COLORS.SlateDeep

	self.statIcon.Image = STAT_ICONS[teamUp.stat] or UiIcons.Spark
	self.statLabel.Text = TeamUps.statText(teamUp)

	local effect = teamUp.status.effect
	local definition = StatusEffects.DEFINITIONS[effect]
	self.statusIcon.Image = UiIcons.Status[effect] or UiIcons.Spark
	self.statusName.Text = string.upper(definition.name)
	self.statusName.TextColor3 = definition.color
	self.statusText.Text = StatusEffects.richText(TeamUps.statusText(teamUp), true)
	self.statusTip.Text = string.upper(definition.tip)
end

-- The state chip pops: the pair was just completed.
local function cheer(self: TeamUpModal)
	SoundPlayer.play("prog_bond_select")
	self.stateScale.Scale = 1.35
	TweenService:Create(self.stateScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function hide(self: TeamUpModal)
	if self.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	self.modal.shade.Visible = false
	self.teamUp = nil
end

-- Builds the TEAM-UP screen (hidden) in `parent`, the menus' layer.
function TeamUpModal.create(parent: Instance, callbacks: Callbacks?): TeamUpModal
	local modal = SuperheroTheme.modal({
		name = "TeamUp",
		title = "TEAM-UP",
		parent = parent,
		size = UDim2.fromScale(0.7, 0.66),
	})
	modal.shade.ZIndex = MODAL_Z
	local content = modal.content

	local cards = { buildCard(1, content), buildCard(2, content) }

	local middle = Instance.new("Frame")
	middle.Name = "Middle"
	middle.BackgroundTransparency = 1
	middle.Position = UDim2.fromScale(CARD_WIDTH + 0.02, 0)
	middle.Size = UDim2.fromScale(1 - (CARD_WIDTH + 0.02) * 2, 1)
	middle.ZIndex = 6
	middle.Parent = content

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0, 0.01),
		UDim2.fromScale(1, 0.12),
		middle,
		{ strokeThickness = 2.2, zIndex = 7 }
	)

	local stateChip = Instance.new("Frame")
	stateChip.Name = "State"
	stateChip.AnchorPoint = Vector2.new(0.5, 0.5)
	stateChip.BorderSizePixel = 0
	stateChip.Position = UDim2.fromScale(0.5, 0.19)
	stateChip.Size = UDim2.fromScale(0.86, 0.085)
	stateChip.ZIndex = 7
	stateChip.Parent = middle
	SuperheroTheme.corner(stateChip, 3)
	SuperheroTheme.stroke(stateChip, COLORS.Ink, 1.6)
	local stateScale = Instance.new("UIScale")
	stateScale.Parent = stateChip
	local stateLabel = SuperheroTheme.text(
		"Word",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.16),
		UDim2.fromScale(0.92, 0.68),
		stateChip,
		{ strokeThickness = 1.4, zIndex = 8 }
	)

	local function box(name: string, y: number, height: number, accent: Color3): Frame
		local made = Instance.new("Frame")
		made.Name = name
		made.BackgroundColor3 = COLORS.Inset
		made.BackgroundTransparency = 0.18
		made.BorderSizePixel = 0
		made.Position = UDim2.fromScale(0, y)
		made.Size = UDim2.fromScale(1, height)
		made.ZIndex = 6
		made.Parent = middle
		SuperheroTheme.stroke(made, COLORS.Steel, 1.5)
		local bar = Instance.new("Frame")
		bar.Name = "Accent"
		bar.BackgroundColor3 = accent
		bar.BorderSizePixel = 0
		bar.Size = UDim2.new(0, 4, 1, 0)
		bar.ZIndex = 7
		bar.Parent = made
		return made
	end

	local statBox = box("Stat", 0.27, 0.2, COLORS.Gold)
	local statIcon =
		SuperheroTheme.icon("Icon", UiIcons.Atk, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.15, 0.7), statBox, true)
	statIcon.AnchorPoint = Vector2.new(0, 0.5)
	statIcon.ZIndex = 7
	SuperheroTheme.text(
		"Tag",
		"BOTH GET",
		COLORS.Muted,
		UDim2.fromScale(0.23, 0.12),
		UDim2.fromScale(0.72, 0.26),
		statBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 7 }
	)
	local statLabel = SuperheroTheme.text(
		"Value",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.23, 0.42),
		UDim2.fromScale(0.72, 0.44),
		statBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)

	local statusBox = box("Status", 0.5, 0.5, COLORS.Cyan)
	local statusIcon =
		SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.05, 0.06), UDim2.fromScale(0.15, 0.24), statusBox, true)
	statusIcon.ZIndex = 7
	local statusName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.23, 0.1),
		UDim2.fromScale(0.72, 0.16),
		statusBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)
	local statusText = SuperheroTheme.text(
		"When",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.35),
		UDim2.fromScale(0.9, 0.3),
		statusBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	statusText.RichText = true
	statusText.TextWrapped = true
	statusText.TextYAlignment = Enum.TextYAlignment.Top
	StatusTip.attach(statusText)
	local statusTip = SuperheroTheme.text(
		"What",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.665),
		UDim2.fromScale(0.9, 0.315),
		statusBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	statusTip.TextWrapped = true
	statusTip.TextYAlignment = Enum.TextYAlignment.Top
	-- A short tip stays smaller than the line above it instead of filling its box.
	local tipLimit = Instance.new("UITextSizeConstraint")
	tipLimit.Parent = statusTip
	local function limitTip()
		local height = statusBox.AbsoluteSize.Y / math.max(modal.panelScale.Scale, 0.01)
		tipLimit.MaxTextSize = math.max(math.floor(height * TIP_SIZE), LEAST_TIP)
	end
	statusBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(limitTip)
	limitTip()

	local self: TeamUpModal = {
		modal = modal,
		callbacks = callbacks or {},
		cards = cards,
		nameLabel = nameLabel,
		stateChip = stateChip,
		stateLabel = stateLabel,
		stateScale = stateScale,
		statIcon = statIcon,
		statLabel = statLabel,
		statusIcon = statusIcon,
		statusName = statusName,
		statusText = statusText,
		statusTip = statusTip,
		teamUp = nil,
		view = nil,
		team = nil,
		on = false,
	}

	for _, card in cards do
		card.button.root.Activated:Connect(function()
			local heroId, onEquip = card.heroId, self.callbacks.onEquip
			if card.canPress and heroId and onEquip then
				onEquip(heroId)
			else
				SoundPlayer.play("ui_error")
			end
		end)
	end
	modal.closeButton.root.Activated:Connect(function()
		hide(self)
	end)
	modal.shade.Activated:Connect(function()
		hide(self)
	end)
	return self
end

-- Opens the screen on `teamUp`. `team` (hero ids) says whether it's on; `view` shows which heroes the
-- player has, with their buttons.
function TeamUpModal.open(self: TeamUpModal, teamUp: TeamUp, view: PlayerView?, team: { string }?)
	self.teamUp = teamUp
	self.view = view
	self.team = team
	refresh(self)
	self.modal.shade.Visible = true
	self.modal.panelScale.Scale = 0.92
	TweenService:Create(self.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	-- The two heroes come in from the sides and meet.
	for index, card in self.cards do
		card.root.Position = UDim2.fromScale(card.restX + (if index == 1 then -MEET_FROM else MEET_FROM), 0)
		TweenService:Create(card.root, TweenInfo.new(MEET_TIME, Enum.EasingStyle.Back), {
			Position = UDim2.fromScale(card.restX, 0),
		}):Play()
	end
	SoundPlayer.play("ui_modal_open")
end

function TeamUpModal.close(self: TeamUpModal)
	hide(self)
end

function TeamUpModal.isOpen(self: TeamUpModal): boolean
	return self.modal.shade.Visible
end

-- The team or the player's heroes changed: shown again, and told when that turned it on.
function TeamUpModal.sync(self: TeamUpModal, view: PlayerView, team: { string })
	if not TeamUpModal.isOpen(self) then
		return
	end
	local was = self.on
	self.view = view
	self.team = team
	refresh(self)
	if self.on and not was then
		cheer(self)
	end
end

return TeamUpModal
