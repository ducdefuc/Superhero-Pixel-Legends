--!strict
-- An arena team as plain data (docs/ARENA.md): its heroes in their places with what they wear, and its pet. It's
-- built from a save (or the client's view of one), kept in the defense cards, cleaned when it's read back, and
-- turned into fighters for the battle. It keeps the levels and gear, not the stats worked out from them, so a
-- balance change reaches every saved team at once.
--
-- A skin is only a look here: its extra HP and attack count in neither the fight nor the power.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaRules = require(script.Parent.ArenaRules)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearRolls = require(ReplicatedStorage.Features.Gear.GearRolls)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)

type CardHero = PlayerDataTypes.CardHero
type TeamMember = BattleTypes.TeamMember
type BattlePet = BattleTypes.BattlePet

export type Placed = { slot: number, hero: CardHero }

export type Team = {
	heroes: { Placed },
	pet: BattlePet?,
}

-- A player as the arena's other players see them: the DEFENSE team's card, kept in the shared store
-- (Server/Arena/ArenaStore). `title` is the rank they ended last season on.
export type Card = {
	userId: number,
	name: string,
	displayName: string,
	level: number,
	icon: PlayerDataTypes.CardIcon?,
	title: { season: number, rank: number }?,
	-- The season they last played (0 for none yet) and their points in it.
	season: number,
	points: number,
	team: Team,
	-- os.time() when it was made.
	seen: number,
}

-- A rival as the client gets it: another player's DEFENSE team.
export type Rival = {
	name: string,
	power: number,
	tier: "Safe" | "Even" | "Risky",
	team: Team,
	card: Card,
}

-- A place on the ladder. The card is nil until it has been read.
export type Place = { place: number, userId: number, points: number, card: Card? }

-- Some places of it, how many there are, and the asking player's own (nil if they aren't on it).
export type Ladder = { from: number, total: number, places: { Place }, you: number? }

-- The arena as the server sends it: its time, the season, the powers that count, and the rivals (nil while they're
-- being looked for; fewer than three when there aren't enough players).
export type State = {
	now: number,
	open: boolean,
	season: number,
	week: number,
	endsAt: number,
	weekEndsAt: number,
	power: number,
	attackPower: number,
	defensePower: number,
	rivals: { Rival }?,
}

-- What a team is built from: a save, or the client's view of its own.
export type Source = {
	heroes: { [string]: any },
	gear: { GearTypes.GearSave },
	emblems: { [string]: string },
	pets: { any },
	equippedPet: number,
}

local ArenaTeams = {}

local SLOTS: { GearTypes.Slot } = { "Weapon", "Armor", "Accessory" }

-- The team with these heroes in these places (TeamSlots), as they are now. Heroes the save doesn't have
-- are left out.
function ArenaTeams.build(source: Source, places: { string }): Team
	local heroes: { Placed } = {}
	for slot, heroId in TeamSlots.padded(places) do
		local hero = source.heroes[heroId]
		if hero and HeroDefinitions[heroId] then
			local worn = {}
			for _, piece in source.gear do
				if piece.hero == heroId then
					table.insert(worn, table.clone(piece))
				end
			end
			table.insert(heroes, {
				slot = slot,
				hero = {
					heroId = heroId,
					level = hero.level,
					grade = hero.grade,
					ascended = if hero.ascended then true else nil,
					skin = hero.skin,
					bondLevel = hero.bondLevel or 1,
					emblem = source.emblems[heroId],
					gear = worn,
				},
			})
		end
	end
	local pet: BattlePet? = nil
	for _, owned in source.pets do
		if owned.id == source.equippedPet and PetDefinitions[owned.petId] then
			pet = { petId = owned.petId, quality = owned.quality, stars = owned.stars or 0 }
		end
	end
	return { heroes = heroes, pet = pet }
end

-- The ids of the team's heroes, front first.
function ArenaTeams.ids(team: Team): { string }
	local ids: { string } = {}
	for _, placed in team.heroes do
		table.insert(ids, placed.hero.heroId)
	end
	return ids
end

-- What a hero's gear, emblem and Bond add, without its skin.
local function bonusOf(hero: CardHero): GearTypes.Bonus
	local emblems: { [string]: string } = if hero.emblem then { [hero.heroId] = hero.emblem } else {}
	return EmblemStats.heroBonus(hero.gear, emblems, hero.heroId, hero.bondLevel)
end

-- The team's power, as the menus count it (HeroStats.teamPower), without skins.
function ArenaTeams.power(team: Team): number
	local ids = ArenaTeams.ids(team)
	local pet = team.pet
	local passive = if pet then PetStats.passive(pet.petId, pet.quality, pet.stars) else nil
	local heroes: { [string]: any } = {}
	local bonuses: { [string]: any } = {}
	for _, placed in team.heroes do
		local id = placed.hero.heroId
		heroes[id] = placed.hero
		bonuses[id] = HeroStats.addBonuses(bonusOf(placed.hero) :: any, passive :: any)
	end
	return HeroStats.teamPower(ids, heroes, bonuses)
end

-- The team for the battle (BattleSim.duel).
function ArenaTeams.members(team: Team): { TeamMember }
	local members: { TeamMember } = {}
	for _, placed in team.heroes do
		local hero = placed.hero
		local worn = GearStats.worn(hero.gear, hero.heroId)
		local pieces = {}
		for _, slot in SLOTS do
			local piece = worn[slot]
			if piece then
				table.insert(pieces, { gearId = piece.gearId, quality = piece.quality })
			end
		end
		table.insert(members, {
			id = hero.heroId,
			slot = placed.slot,
			level = hero.level,
			grade = hero.grade,
			ascended = if hero.ascended then true else nil,
			skin = hero.skin,
			gear = bonusOf(hero),
			pieces = pieces,
		})
	end
	return members
end

local function number(value: unknown, least: number, most: number): number
	return if typeof(value) == "number" and value == value then math.clamp(value, least, most) else least
end

local function cleanGear(value: unknown, heroId: string): { GearTypes.GearSave }
	local gear: { GearTypes.GearSave } = {}
	local worn: { [string]: boolean } = {}
	for index, raw: any in if typeof(value) == "table" then value :: { any } else {} do
		local definition = if typeof(raw) == "table" and typeof(raw.gearId) == "string"
			then GearDefinitions[raw.gearId]
			else nil
		if definition and not worn[definition.slot] then
			worn[definition.slot] = true
			local quality = number(raw.quality, 0, 1)
			table.insert(gear, {
				id = index,
				gearId = raw.gearId,
				quality = quality,
				rolls = if GearRolls.valid(raw.gearId, raw.rolls)
					then raw.rolls
					else GearRolls.roll(raw.gearId, quality),
				hero = heroId,
				level = math.floor(number(raw.level, 0, GearConfig.MAX_LEVEL)),
			})
		end
	end
	return gear
end

-- A stored team (anything) with only what's in the game now, or nil if nobody is left.
function ArenaTeams.clean(value: unknown): Team?
	local raw = value :: any
	if typeof(raw) ~= "table" or typeof(raw.heroes) ~= "table" then
		return nil
	end
	local heroes: { Placed } = {}
	local places: { [number]: boolean } = {}
	local used: { [string]: boolean } = {}
	for _, placed: any in raw.heroes do
		local hero: any = if typeof(placed) == "table" then placed.hero else nil
		local slot: any = if typeof(placed) == "table" then placed.slot else nil
		if
			typeof(hero) ~= "table"
			or typeof(hero.heroId) ~= "string"
			or HeroDefinitions[hero.heroId] == nil
			or used[hero.heroId]
			or typeof(slot) ~= "number"
			or slot % 1 ~= 0
			or slot < 1
			or slot > TeamSlots.SIZE
			or places[slot]
		then
			continue
		end
		local heroId: string = hero.heroId
		used[heroId] = true
		places[slot] = true
		table.insert(heroes, {
			slot = slot,
			hero = {
				heroId = heroId,
				level = math.floor(number(hero.level, 1, HeroStats.MAX_LEVEL)),
				grade = math.floor(number(hero.grade, 0, SummonConfig.MAX_GRADE)),
				ascended = if hero.ascended == true and HeroStats.canAscend(heroId) then true else nil,
				skin = Skins.valid(heroId, hero.skin),
				bondLevel = math.floor(number(hero.bondLevel, 1, BondConfig.MAX_LEVEL)),
				emblem = if typeof(hero.emblem) == "string" and EmblemDefinitions[hero.emblem]
					then hero.emblem
					else nil,
				gear = cleanGear(hero.gear, heroId),
			},
		})
	end
	if #heroes == 0 then
		return nil
	end
	table.sort(heroes, function(a: Placed, b: Placed): boolean
		return a.slot < b.slot
	end)
	local pet: any = raw.pet
	return {
		heroes = heroes,
		pet = if typeof(pet) == "table"
				and typeof(pet.petId) == "string"
				and PetDefinitions[pet.petId]
			then {
				petId = pet.petId,
				quality = number(pet.quality, 0, 1),
				stars = math.floor(number(pet.stars, 0, PetConfig.MAX_STARS)),
			}
			else nil,
	}
end

-- A stored card (anything) with only what's in the game now, or nil if it's no good.
function ArenaTeams.cleanCard(value: unknown): Card?
	local raw = value :: any
	if typeof(raw) ~= "table" or typeof(raw.userId) ~= "number" or typeof(raw.name) ~= "string" then
		return nil
	end
	local team = ArenaTeams.clean(raw.team)
	if team == nil then
		return nil
	end
	return {
		userId = raw.userId,
		name = raw.name,
		displayName = if typeof(raw.displayName) == "string" then raw.displayName else raw.name,
		level = math.floor(number(raw.level, 1, 1e6)),
		icon = ArenaRules.cleanIcon(raw.icon),
		title = ArenaRules.cleanTitle(raw.title),
		season = ArenaRules.cleanSeason(raw.season),
		points = math.floor(number(raw.points, 0, 2 ^ 53)),
		team = team,
		seen = math.floor(number(raw.seen, 0, 2 ^ 53)),
	}
end

return ArenaTeams
