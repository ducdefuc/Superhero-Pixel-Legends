--!strict
-- Another player up close, over the arena: a tap on a rival in FIGHT or on a player on the LADDER opens it. Their
-- standard with their picture, rank and pet, and their DEFENSE team with each hero's origin and what beats it. A tap
-- on a hero or the pet opens the same page as in PLAYERS, with its stats, skills and gear (PlayerInspect). A rival can
-- be fought from here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PlayerInspect = require(script.Parent.Parent.Players.PlayerInspect)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local ART = UiIcons.Arena
local at = UDim2.fromScale
-- The standard's width; the team has the rest, from TEAM on.
local SIDE, TEAM = 0.235, 0.25
local GAP = 0.012
-- The heroes' cards end here, and the bar under them starts here.
local CARDS, BAR = 0.7, 0.79
-- The part of a card its hero stands in, and how tall they are as a share of its width.
local SCENE, HERO_HEIGHT = 0.55, 0.66
-- An origin's icon with the space after it, and a letter of its name, as shares of a card's width.
local ICON, LETTER = 0.2, 0.08
-- The pet's number in the card made for PlayerInspect: an arena team has at most one.
local PET_ID = 1

local PlayerWindow = {}

type HeroCard = {
	show: (hero: PlayerDataTypes.CardHero?) -> (),
	animate: (elapsed: number) -> (),
}

local function colored(origin: Origins.Origin): string
	return `<font color="#{Origins.COLORS[origin]:ToHex()}">{string.upper(origin)}</font>`
end

-- A hero of the team in its gate, facing you, and under it who they are, their level, their origin and what beats it.
local function heroCard(parent: Frame, slot: number, onTap: (heroId: string) -> ()): HeroCard
	local width = (1 - TEAM - GAP * (TeamSlots.SIZE - 1)) / TeamSlots.SIZE
	-- The front stands nearest to you, as in the fight.
	local card = ArenaTheme.card(
		TeamSlots.SHORT[slot],
		at(TEAM + (slot - 1) * (width + GAP), 0),
		at(width, CARDS),
		parent,
		6,
		0.34
	)
	local scene = MoreKit.frame("Gate", at(0.02, 0.015), at(0.96, SCENE), card, 6)
	scene.ClipsDescendants = true
	ArenaTheme.picture("Tunnel", ART.GateBack, at(0, 0), at(1, 1), scene, 1, Enum.ScaleType.Crop)
	local figure = ArenaKit.figure(scene, "Hero", 0.5, 0.95, HERO_HEIGHT, 5, true, slot * 0.6)
	local sign = MoreKit.frame("Sign", at(0, 0), at(1, 0.15), scene, 7)
	sign.BackgroundColor3 = LOOK.Pit
	sign.BackgroundTransparency = 0.25
	ArenaKit.text(sign, "Place", TeamSlots.NAMES[slot], LOOK.Sand, 0.08, 0.18, 0.84, 0.64)
	local name = ArenaKit.text(card, "Name", "", C.White, 0.05, 0.585, 0.9, 0.085)
	local level = ArenaKit.text(card, "Level", "", LOOK.Gold, 0.05, 0.68, 0.9, 0.07)
	local icon = ArenaKit.icon(card, "Origin", "", 0.2, 0.815, 0.095)
	local origin = ArenaKit.text(card, "OriginName", "", C.White, 0.32, 0.78, 0.66, 0.07, ArenaKit.LEFT)
	local weak = ArenaKit.text(card, "Weak", "", LOOK.Sand, 0.06, 0.885, 0.88, 0.065)
	weak.RichText = true
	local shown: string? = nil
	local tap = ArenaKit.veil(card, 12, function()
		if shown then
			onTap(shown)
		end
	end)
	return {
		show = function(hero: PlayerDataTypes.CardHero?)
			local definition = if hero then HeroDefinitions[hero.heroId] else nil
			figure.show(hero)
			tap.Visible = definition ~= nil
			if hero == nil or definition == nil then
				shown = nil
				name.Text = "NOBODY"
				name.TextColor3 = LOOK.Dust
				level.Text, icon.Image, origin.Text, weak.Text = "", "", "", ""
				return
			end
			shown = hero.heroId
			name.Text = string.upper(HeroStats.displayName(hero.heroId, hero.ascended))
			name.TextColor3 = (C.Rarity[definition.rarity] or C.White):Lerp(C.White, 0.45)
			level.Text = `LEVEL {hero.level}` .. (if hero.grade > 0 then `  +{hero.grade}` else "")
			icon.Image = UiIcons.Origins[definition.origin] or ""
			origin.Text = string.upper(definition.origin)
			origin.TextColor3 = Origins.COLORS[definition.origin]
			-- The icon and the word in the middle together.
			local start = 0.5 - (ICON + #definition.origin * LETTER) / 2
			icon.Position = at(start + ICON * 0.4, 0.815)
			origin.Position = at(start + ICON, 0.78)
			weak.Text = `WEAK TO {colored(Origins.beatenBy(definition.origin))}`
		end,
		animate = figure.animate,
	}
end

-- What PlayerInspect reads of a card, with an arena team in it.
local function inspectable(card: ArenaTeams.Card, team: ArenaTeams.Team, power: number): PlayerDataTypes.PlayerCard
	local heroes: { PlayerDataTypes.CardHero } = {}
	for _, placed in team.heroes do
		table.insert(heroes, placed.hero)
	end
	local pet = team.pet
	return {
		userId = card.userId,
		name = card.name,
		displayName = card.displayName,
		level = card.level,
		power = power,
		bestWave = 0,
		raidsWon = 0,
		playtime = 0,
		icon = card.icon or { heroId = heroes[1].heroId },
		team = heroes,
		pet = if pet then { id = PET_ID, petId = pet.petId, quality = pet.quality, stars = pet.stars } else nil,
		vip = 0,
	}
end

function PlayerWindow.create(
	layer: Frame,
	context: ArenaKit.Context
): (ArenaKit.Window, (player: ArenaKit.Scouted) -> ())
	local shown: ArenaKit.Scouted? = nil
	local profile: PlayerDataTypes.PlayerCard? = nil

	local window = ArenaKit.window(layer, "ArenaPlayer", "", at(0.86, 0.82))
	local content = window.content

	-- A hero's or the pet's page, over this window. It's built the first time it's needed. Its frame is only visible
	-- with the page: whatever is visible in `layer` counts as an open menu (RevivePrompt.covered).
	local over = MoreKit.frame("ArenaInspect", at(0, 0), at(1, 1), layer, 42)
	over.Visible = false
	local inspector: PlayerInspect.Inspector? = nil
	local function build(): PlayerInspect.Inspector
		local made = PlayerInspect.create(over, true)
		local page = over:FindFirstChild("PlayerInspect") :: GuiObject
		page:GetPropertyChangedSignal("Visible"):Connect(function()
			over.Visible = page.Visible
		end)
		return made
	end
	local function inspect(target: { heroId: string?, petId: number? })
		if profile then
			local made = inspector or build()
			inspector = made
			made.update(profile)
			made.open(target :: any)
		end
	end

	-- Their standard: picture, level, rank and pet.
	local standard, dye = ArenaTheme.standard(at(-0.004, -0.04), at(SIDE, 1.05), content, 6)
	local portrait = MenuKit.portrait("Picture", at(0.5, 0.085), at(0.21, 0.21), standard, true)
	portrait.AnchorPoint = Vector2.new(0.5, 0)
	portrait.SizeConstraint = Enum.SizeConstraint.RelativeYY
	portrait.ZIndex = 9
	SuperheroTheme.stroke(portrait, LOOK.Gold, 2)
	local level = ArenaKit.text(standard, "Level", "", C.White, 0.13, 0.31, 0.74, 0.048)
	local crest, showCrest = ArenaKit.rankBadge(standard, at(0.5, 0.375), at(0.6, 0.2), 9)
	crest.AnchorPoint = Vector2.new(0.5, 0)
	local rankName = ArenaKit.text(standard, "Rank", "", C.White, 0.13, 0.585, 0.74, 0.055)
	local points = ArenaKit.text(standard, "Points", "", LOOK.Sand, 0.13, 0.645, 0.74, 0.04)
	local pet = MoreKit.frame("Pet", at(0.13, 0.7), at(0.74, 0.135), standard, 8)
	pet.BackgroundColor3 = C.Ink
	pet.BackgroundTransparency = 0.52
	SuperheroTheme.corner(pet, 4)
	local petArt = ArenaKit.icon(pet, "Art", "", 0.21, 0.5, 0.86, 9)
	petArt.ResampleMode = Enum.ResamplerMode.Pixelated
	local petName = ArenaKit.text(pet, "Name", "", C.White, 0.41, 0.16, 0.55, 0.68, ArenaKit.LEFT)
	petName.TextWrapped = true
	local petTap = ArenaKit.veil(pet, 10, function()
		inspect({ petId = PET_ID })
	end)

	local heroes: { HeroCard } = {}
	for slot = 1, TeamSlots.SIZE do
		heroes[slot] = heroCard(content, slot, function(heroId: string)
			inspect({ heroId = heroId })
		end)
	end
	ArenaKit.text(
		content,
		"Hint",
		"TAP A HERO TO SEE ITS STATS, SKILLS AND GEAR",
		LOOK.Dust,
		TEAM,
		CARDS + 0.02,
		1 - TEAM,
		0.05
	)

	-- The team's power, and for a rival yours, what winning gives and FIGHT.
	local bar = ArenaTheme.card("Bar", at(TEAM, BAR), at(1 - TEAM, 1 - BAR), content, 6)
	local power = ArenaKit.text(bar, "Power", "", LOOK.Gold, 0.03, 0.16, 0.36, 0.33, ArenaKit.LEFT)
	local yours = ArenaKit.text(bar, "Yours", "", LOOK.Sand, 0.03, 0.56, 0.36, 0.26, ArenaKit.LEFT)
	local win = ArenaKit.text(bar, "Win", "YOU WIN", LOOK.Dust, 0.41, 0.18, 0.25, 0.25)
	local prize = ArenaKit.text(bar, "Prize", "", C.White, 0.41, 0.5, 0.155, 0.32, ArenaKit.RIGHT)
	local token = ArenaKit.icon(bar, "Token", ART.Token, 0.602, 0.66, 0.36)
	local tokens = ArenaKit.text(bar, "Tokens", "", C.White, 0.632, 0.5, 0.06, 0.32, ArenaKit.LEFT)
	local fight = SuperheroTheme.arcadeButton({
		name = "Fight",
		text = "FIGHT",
		position = at(0.7, 0.14),
		size = at(0.275, 0.72),
		parent = bar,
		palette = BUTTONS.Red,
		icon = ART.Ticket,
		zIndex = 9,
	})
	fight.root.Activated:Connect(function()
		if shown and shown.rival then
			shown.rival.fight()
		end
	end)
	-- Whether FIGHT says so: without a ticket it says GET MORE.
	local ready = true
	local function showFight()
		ready = context.tickets() > 0
		fight.setText(if ready then "FIGHT" else "GET MORE")
		fight.setPalette(if ready then BUTTONS.Red else BUTTONS.Gold)
	end

	local hide = window.hide
	window.hide = function()
		if inspector then
			inspector.close()
		end
		hide()
	end
	window.update = function()
		local player, state = shown, context.state
		if player == nil then
			return
		end
		local card = player.card
		local rival: ArenaTeams.Rival? = nil
		if player.rival then
			-- New rivals came in: this one can't be fought any more.
			rival = if state and state.rivals then state.rivals[player.rival.index] else nil
			if rival == nil or rival.card.userId ~= card.userId then
				window.hide()
				return
			end
		end
		local team = if rival then rival.team else card.team
		local strength = if rival then rival.power else ArenaTeams.power(team)
		profile = inspectable(card, team, strength)

		window.titleLabel.Text = `@{string.upper(card.name)}`
		PlayerPortrait.showHero(portrait, card.icon)
		level.Text = `LEVEL {card.level}`
		local place = ArenaRules.rankFor(player.points or 0)
		local rank = ArenaRules.rankAt(place)
		showCrest(place, player.points == nil)
		dye(rank.color:Lerp(C.Ink, 0.34))
		rankName.Text = if player.points then rank.name else "NO RANK YET"
		rankName.TextColor3 = rank.color:Lerp(C.White, 0.3)
		points.Text = if player.points then `{SuperheroTheme.withCommas(player.points)} PTS` else ""
		local owned = team.pet
		local definition = if owned then PetDefinitions[owned.petId] else nil
		local art = if owned then SpriteSheets.pets[owned.petId] else nil
		petArt.Image = if art then art.portrait.image else ""
		petName.Text = if definition then string.upper(definition.name) else "NO PET"
		petName.Position = at(if definition then 0.41 else 0.1, if definition then 0.16 else 0.33)
		petName.Size = at(if definition then 0.55 else 0.8, if definition then 0.68 else 0.34)
		petName.TextColor3 = if definition then C.White else LOOK.Dust
		petName.TextXAlignment = if definition then ArenaKit.LEFT else Enum.TextXAlignment.Center
		petTap.Visible = definition ~= nil

		local standing = ArenaKit.heroesByPlace(team)
		for slot, hero in heroes do
			hero.show(standing[slot])
		end
		power.Text = `POWER {SuperheroTheme.powerText(strength, true)}`
		yours.Text = if rival and state then `YOURS {SuperheroTheme.powerText(state.attackPower, true)}` else ""
		-- Without a fight, the power has the bar to itself.
		power.Position = at(0.03, if rival then 0.16 else 0.3)
		power.Size = at(if rival then 0.36 else 0.94, if rival then 0.33 else 0.4)
		power.TextXAlignment = if rival then ArenaKit.LEFT else Enum.TextXAlignment.Center
		for _, part in { win, prize, token, tokens, fight.root } :: { GuiObject } do
			part.Visible = rival ~= nil
		end
		if rival then
			local worth = ArenaConfig.RULES[rival.tier]
			prize.Text = `+{worth.points} PTS`
			tokens.Text = `+{worth.tokens}`
			showFight()
		end
	end
	window.animate = function(elapsed: number)
		for _, hero in heroes do
			hero.animate(elapsed)
		end
		if shown and shown.rival and (context.tickets() > 0) ~= ready then
			showFight()
		end
	end
	return window, function(player: ArenaKit.Scouted)
		shown = player
		window.show()
	end
end

return PlayerWindow
