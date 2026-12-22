--!strict
-- Read-only inspection. The PLAYERS snapshot is the only source of owned items
-- and bonuses, even when the viewer owns a copy of the same hero or gear.
local Features = game:GetService("ReplicatedStorage").Features
local Emblems = require(Features.Emblems.EmblemDefinitions)
local EmblemStats = require(Features.Emblems.EmblemStats)
local Gear = require(Features.Gear.GearDefinitions)
local GearStats = require(Features.Gear.GearStats)
local GearTypes = require(Features.Gear.GearTypes)
local Heroes = require(Features.Heroes.HeroDefinitions)
local HeroStats = require(Features.Heroes.HeroStats)
local Pets = require(Features.Pets.PetDefinitions)
local PetStats = require(Features.Pets.PetStats)
local PetTypes = require(Features.Pets.PetTypes)
local StatusEffects = require(Features.Battle.StatusEffects)
local TeamUps = require(Features.TeamUps.TeamUps)
local Data = require(Features.PlayerData.PlayerDataTypes)
local HeroArt = require(Features.Sprites.HeroArt)
local Sheets = require(Features.Sprites.SpriteSheets)
local Icons = require(Features.UI.UiIcons)
local Client = script.Parent.Parent
local SoundPlayer = require(Client.Audio.SoundPlayer)
local AbilitySwitch = require(Client.Heroes.AbilitySwitch)
local TeamUpModal = require(Client.Heroes.TeamUpModal)
local StatsPanel = require(Client.Heroes.StatsPanel)
local Kit = require(Client.UI.MenuKit)
local Theme = require(Client.UI.SuperheroTheme)
local StatusTip = require(Client.UI.StatusTip)

local C = Theme.COLORS
local at = UDim2.fromScale

type Target = { heroId: string?, pieceId: number?, emblem: string?, petId: number? }
export type Inspector = {
	open: (Target) -> (),
	update: (Data.PlayerCard) -> (),
	close: () -> (),
}

local PlayerInspect = {}

local function label(
	parent: Instance,
	name: string,
	color: Color3,
	pos: UDim2,
	size: UDim2,
	centered: boolean?
): TextLabel
	return Theme.text(name, "", color, pos, size, parent, {
		align = if centered then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		strokeThickness = 1.6,
		zIndex = 8,
	})
end

local function plate(parent: Instance, name: string, pos: UDim2, size: UDim2): Frame
	local frame = Kit.frame(name, C.White, pos, size, parent)
	frame.ZIndex = 6
	Theme.gradient(frame, C.PlateTop, C.PlateBottom, 90)
	Theme.cardBevel(frame, Icons.Slices.Raid.Steel, 7, 0.36)
	return frame
end

local function heroName(hero: Data.CardHero): string
	return string.upper(HeroStats.displayName(hero.heroId, hero.ascended))
end

-- Use exactly the same sources as the team power on the player card, for one wearer on `team`.
local function heroBonus(
	hero: Data.CardHero,
	pet: PetTypes.PetSave?,
	emblem: string?,
	team: { string }
): GearTypes.Bonus?
	local id = hero.heroId
	local emblems: { [string]: string } = {}
	if emblem then
		emblems[id] = emblem
	end
	local passive = if pet then PetStats.passive(pet.petId, pet.quality, pet.stars) else nil
	local heroes = { [id] = { bondLevel = hero.bondLevel or 1 } }
	local bonus = EmblemStats.heroBonuses(hero.gear, emblems, heroes, passive)[id]
	return HeroStats.addBonuses(bonus :: any, TeamUps.bonus(team, id))
end

local function roll(grade: string, quality: number): string
	return `GRADE {grade}   •   {math.round(quality * 1000) / 10}% ROLL`
end

function PlayerInspect.create(parent: Frame): Inspector
	local modal = Theme.modal({
		name = "PlayerInspect",
		title = "INSPECT",
		parent = parent,
		size = at(0.66, 0.71),
		showBack = true,
	})
	modal.shade.ZIndex = 20
	Theme.cardBevel(modal.panel.root, Icons.Slices.Raid.Gold, 8, 0.8)
	local content = modal.content
	local owner = label(content, "Owner", C.Muted, at(0.025, 0.032), at(0.30, 0.058), true)
	local stage = plate(content, "Portrait", at(0.025, 0.116), at(0.30, 0.65))
	local glow = Kit.frame("Glow", C.Steel, at(0, 0), at(1, 1), stage)
	glow.ZIndex = 3
	local art = Kit.portrait("Art", at(0.5, 0.55), at(0.87, 0.75), stage, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 5
	local rarity = Theme.rarityBadge({
		name = "Rarity",
		position = at(0.07, 0.055),
		size = at(0.62, 0.112),
		parent = stage,
		zIndex = 8,
	})
	local setGrade = Theme.heroGradeBadge(stage, at(0.73, 0.055), at(0.21, 0.112), 9)
	local caption = label(content, "Build", C.GoldLight, at(0.02, 0.795), at(0.31, 0.071), true)
	local sub = label(content, "Source", C.OffWhite, at(0.02, 0.886), at(0.31, 0.057), true)
	local title = label(content, "Name", C.White, at(0.36, 0.035), at(0.615, 0.11))
	local meta = label(content, "Meta", C.CyanLight, at(0.36, 0.16), at(0.615, 0.062))

	-- Keep the skill tabs and the full stat sheet alive across list refreshes.
	local heroPage = Kit.frame("Hero", C.Ink, at(0.36, 0.26), at(0.615, 0.69), content)
	heroPage.BackgroundTransparency = 1
	heroPage.ZIndex = 6
	local stats = StatsPanel.create(parent)
	local teamUpModal = TeamUpModal.create(parent)
	local values: { TextLabel } = {}
	for i, entry in { { "POWER", Icons.Power }, { "HEALTH", Icons.Hp }, { "ATTACK", Icons.Atk } } do
		local box = plate(heroPage, entry[1], at((i - 1) * 0.342, 0), at(0.316, 0.253))
		Theme.icon("Icon", entry[2], at(0.06, 0.11), at(0.19, 0.39), box, true).ZIndex = 8
		label(box, "Stat", C.Muted, at(0.27, 0.12), at(0.66, 0.31)).Text = entry[1]
		values[i] = label(box, "Value", if i == 1 then C.GoldLight else C.White, at(0.04, 0.48), at(0.92, 0.38), true)
	end
	local all = Theme.arcadeButton({
		name = "AllStats",
		text = "ALL STATS",
		position = at(0.685, 0.31),
		size = at(0.315, 0.146),
		parent = heroPage,
		palette = Theme.PALETTES.SpeedNormal,
		zIndex = 8,
	})
	all.root.Activated:Connect(function()
		StatsPanel.open(stats)
	end)
	local ability = plate(heroPage, "Ability", at(0, 0.505), at(1, 0.495))
	local switch = AbilitySwitch.new({
		card = heroPage,
		position = at(0, 0.31),
		size = at(0.65, 0.146),
		zIndex = 9,
		nameLabel = label(ability, "Name", C.GoldLight, at(0.04, 0.075), at(0.92, 0.21)),
		descLabel = label(ability, "Description", C.White, at(0.04, 0.325), at(0.92, 0.58)),
		onTeamUp = function(teamUp, team)
			TeamUpModal.open(teamUpModal, teamUp, nil, team)
		end,
	})

	-- A gear piece can have both a passive and an active ability. Emblems
	-- and pets use the same space for their bonuses and skill.
	local effects = {}
	for i = 1, 3 do
		local row = plate(content, `Effect{i}`, at(0, 0), at(1, 1))
		local heading = label(row, "Heading", C.GoldLight, at(0.035, 0.09), at(0.93, 0.28))
		local titleLimit = Instance.new("UITextSizeConstraint")
		titleLimit.MaxTextSize = 30
		titleLimit.Parent = heading
		local description = label(row, "Description", C.White, at(0.035, 0.4), at(0.93, 0.51))
		description.TextWrapped = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 23
		limit.Parent = description
		table.insert(effects, { row = row, heading = heading, description = description })
	end
	local function sections(lines: { { string } })
		local step = 0.72 / #lines
		for i, block in effects do
			local line = lines[i]
			block.row.Visible = line ~= nil
			if line then
				block.row.Position = at(0.36, 0.26 + (i - 1) * step)
				block.row.Size = at(0.615, step - 0.03)
				block.heading.Text = string.upper(line[1])
				block.description.RichText = true
				StatusTip.attach(block.description)
				block.description.Text = StatusEffects.richText(line[2], true)
			end
		end
	end

	local function finish(
		kind: string,
		name: string,
		tier: string,
		info: string,
		build: string,
		source: string,
		grade: number?
	)
		modal.titleLabel.Text = kind
		title.Text = name
		meta.Text = info
		caption.Text = build
		sub.Text = source
		setGrade(grade or 0)
		rarity.root.Position = at(if grade and grade > 0 then 0.07 else 0.19, 0.055)
		Theme.setRarityBadge(rarity, tier)
		Theme.styleRarityGlow(glow, tier, true)
		Theme.styleCard(glow, art, tier, "Preview")
		heroPage.Visible = kind == "HERO"
		if heroPage.Visible then
			for _, block in effects do
				block.row.Visible = false
			end
		end
	end

	local function showHero(hero: Data.CardHero, pet: PetTypes.PetSave?, team: { string })
		local id = hero.heroId
		local def = Heroes[id]
		local sprite = HeroArt.of(id, hero.ascended)
		art.Image = if sprite then sprite.card.image else ""
		local bond = hero.bondLevel or 1
		local form = if hero.ascended then "ASCENDED" else "BASE FORM"
		finish(
			"HERO",
			heroName(hero),
			def.rarity,
			string.upper(`{def.role}   •   {def.origin}   •   {form}`),
			if hero.grade > 0 then `LEVEL {hero.level}` else `LEVEL {hero.level}   •   +0`,
			`BOND LV {bond}`,
			hero.grade
		)
		local bonus = heroBonus(hero, pet, hero.emblem, team)
		local sheet = HeroStats.sheet(id, hero.level, hero.grade, bonus, hero.ascended)
		local power = HeroStats.power(id, hero.level, hero.grade, bonus, hero.ascended)
		values[1].Text = Kit.withCommas(power)
		values[2].Text = Kit.withCommas(sheet.maxHp)
		values[3].Text = Kit.withCommas(sheet.attack)
		StatsPanel.show(stats, id, sheet, hero.grade, power, hero.ascended)
		if switch.definition ~= def or switch.ascended ~= (hero.ascended == true) then
			AbilitySwitch.show(switch, id, hero.ascended, team)
		end
	end

	local function showGear(hero: Data.CardHero, piece: GearTypes.GearSave)
		local id, quality = piece.gearId, piece.quality
		local def = Gear[id]
		local origin = Heroes[hero.heroId].origin
		Kit.showGear(art, id)
		finish(
			"GEAR",
			GearStats.title(piece),
			def.rarity,
			string.upper(def.slot) .. "   •   " .. roll(GearStats.grade(quality), quality),
			"EQUIPPED BY",
			heroName(hero)
		)
		local lines = { { "STATS", table.concat(GearStats.describePiece(piece), "   •   ") } }
		local name, desc = GearStats.describePassive(id, quality, origin)
		if name and desc then
			local active = if GearStats.originBonus(id, origin) then "   •   ORIGIN BONUS" else ""
			table.insert(lines, { `PASSIVE   /   {name}{active}`, desc })
		end
		local skill, effect, cd = GearStats.describeAbility(id, quality)
		if skill and effect then
			table.insert(lines, { `{skill}   •   {cd}S COOLDOWN`, effect })
		end
		sections(lines)
	end

	local function showEmblem(hero: Data.CardHero, id: string, pet: PetTypes.PetSave?, team: { string })
		local def = Emblems[id]
		Kit.showEmblem(art, id)
		finish(
			"EMBLEM",
			def.name,
			def.rarity,
			`HERO LV {hero.level}   •   BOND LV {hero.bondLevel or 1}`,
			"EQUIPPED BY",
			heroName(hero)
		)
		local lines = EmblemStats.describe(id)
		local function power(emblem: string?): number
			local bonus = heroBonus(hero, pet, emblem, team)
			return HeroStats.power(hero.heroId, hero.level, hero.grade, bonus, hero.ascended)
		end
		local equippedPower = power(id)
		local without = power(nil)
		sections({
			{ "HERO BONUSES", table.concat(lines, "   •   ") },
			{
				"POWER ON THIS HERO",
				`{Kit.withCommas(without)}  >  {Kit.withCommas(equippedPower)}   (+{Kit.withCommas(
					equippedPower - without
				)})`,
			},
		})
	end

	local function showPet(pet: PetTypes.PetSave)
		local id, q, stars = pet.petId, pet.quality, pet.stars or 0
		local def = Pets[id]
		local sprite = Sheets.pets[id]
		art.Image = if sprite then sprite.portrait.image else ""
		finish(
			"PET",
			string.upper(def.name),
			def.rarity,
			roll(PetStats.grade(q), q),
			string.upper(def.role),
			`STARS  {stars}`
		)
		sections({
			{ "TEAM PASSIVE", PetStats.describePassive(id, q, stars) },
			{ `{def.skill.name}   •   {def.skill.cooldown}S COOLDOWN`, PetStats.describeSkill(id, q, stars) },
		})
	end

	local data: Data.PlayerCard? = nil
	local selected: Target? = nil
	local selectedOwner: number? = nil

	local function close()
		selected = nil
		selectedOwner = nil
		StatsPanel.close(stats)
		if modal.shade.Visible then
			SoundPlayer.play("ui_modal_close")
		end
		modal.shade.Visible = false
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	if modal.backButton then
		modal.backButton.root.Activated:Connect(close)
	end

	-- Follow identities rather than team positions or slots. If a copy is
	-- replaced, return to the profile instead of displaying its replacement.
	local function render(card: Data.PlayerCard, target: Target): boolean
		owner.Text = "@" .. string.upper(card.name)
		if target.petId then
			if card.pet and card.pet.id == target.petId then
				showPet(card.pet)
				return true
			end
			return false
		end
		local team = {}
		for _, hero in card.team do
			table.insert(team, hero.heroId)
		end
		for _, hero in card.team do
			if hero.heroId ~= target.heroId then
				continue
			end
			if target.pieceId then
				for _, piece in hero.gear do
					if piece.id == target.pieceId then
						showGear(hero, piece)
						return true
					end
				end
				return false
			elseif target.emblem then
				if hero.emblem ~= target.emblem then
					return false
				end
				showEmblem(hero, target.emblem, card.pet, team)
			else
				showHero(hero, card.pet, team)
			end
			return true
		end
		return false
	end

	return {
		close = close,
		open = function(target: Target)
			local card = data
			if not card then
				return
			end
			art.ImageRectOffset = Vector2.zero
			art.ImageRectSize = Vector2.zero
			art.ResampleMode = Enum.ResamplerMode.Pixelated
			switch.side = "Ultimate"
			switch.definition = nil
			if render(card, target) then
				selected = target
				selectedOwner = card.userId
				modal.shade.Visible = true
				SoundPlayer.play("ui_click")
			end
		end,
		update = function(card: Data.PlayerCard)
			local target = selected
			if target and (selectedOwner ~= card.userId or not render(card, target)) then
				close()
			end
			data = card
		end,
	}
end

return PlayerInspect
