--!strict
-- Changes to a save's progress, worked out on plain data (no Roblox instances), so they can be
-- tested on their own: what a cleared wave gives, levelling up (the player and their heroes), the
-- team. Summons are in Summon/Summoning, hatching pets in Pets/Hatching, and equipping and selling
-- gear in Gear/Armory.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)

type SaveData = PlayerDataTypes.SaveData
type HeroSave = PlayerDataTypes.HeroSave
type TeamMember = BattleTypes.TeamMember
type WaveRewards = PlayerDataTypes.WaveRewards
type PlayerView = PlayerDataTypes.PlayerView

local Progress = {}

-- An empty save. New saves start as a copy of this; saves made before a field existed get that
-- field from here when they load.
function Progress.template(): SaveData
	return {
		gems = 0,
		scrolls = { small = 0, medium = 0, large = 0 },
		level = 1,
		xp = 0,
		heroes = {},
		team = {},
		bestWave = 0,
		checkpoint = 1,
		settings = { speed = 1, auto = false },
		starterGiven = false,
		pity = 0,
		summonLog = {},
		eggs = 0,
		pets = {},
		equippedPet = 0,
		nextPetId = 1,
		petLog = {},
		gear = {},
		nextGearId = 1,
		gearLog = {},
	}
end

-- Fills in what saves made before a hero field existed are missing (ProfileStore's Reconcile only
-- fills in the top level).
function Progress.normalize(data: SaveData)
	for _, hero in data.heroes do
		local loose = hero :: any
		loose.xp = if typeof(loose.xp) == "number" then loose.xp else 0
		loose.grade = if typeof(loose.grade) == "number" then loose.grade else 0
		loose.level = if typeof(loose.level) == "number" then math.clamp(loose.level, 1, HeroStats.MAX_LEVEL) else 1
	end
	-- The equipped pet has to be one the player owns.
	local equipped = false
	for _, pet in data.pets do
		equipped = equipped or pet.id == data.equippedPet
		-- New pets never get an id that's already taken.
		data.nextPetId = math.max(data.nextPetId, pet.id + 1)
	end
	if not equipped then
		data.equippedPet = 0
	end
	-- Gear: a piece goes back to the bag if it isn't in the game (any more), its hero isn't owned,
	-- or its hero already wears a piece in its slot (the first one stays).
	local wearing: { [string]: boolean } = {}
	for _, piece in data.gear do
		local loose = piece :: any
		loose.hero = if typeof(loose.hero) == "string" then loose.hero else ""
		loose.quality = if typeof(loose.quality) == "number" then math.clamp(loose.quality, 0, 1) else 0
		local definition = GearDefinitions[piece.gearId]
		if piece.hero ~= "" then
			local key = if definition then `{piece.hero}/{definition.slot}` else ""
			if definition == nil or data.heroes[piece.hero] == nil or wearing[key] then
				piece.hero = ""
			else
				wearing[key] = true
			end
		end
		-- New pieces never get an id that's already taken.
		data.nextGearId = math.max(data.nextGearId, piece.id + 1)
	end
end

-- For Studio's test save (PlayerDataConfig.STUDIO_TEST_SAVE): the save owns every hero in the game
-- it doesn't own yet, at level 1 and +0, and the free recruits are skipped. A save with no team
-- gets the best team it can field, as the free recruits would give it. It also gets every pet it
-- doesn't have, at grade S (quality 1), PetConfig.TEST_SAVE_EGGS eggs if it has none, and every
-- piece of gear it doesn't have, in the bag, with GearConfig.TEST_SAVE_QUALITIES in turn.
function Progress.giveAllHeroes(data: SaveData)
	for heroId in HeroDefinitions do
		if data.heroes[heroId] == nil then
			data.heroes[heroId] = { level = 1, xp = 0, grade = 0 }
		end
	end
	data.starterGiven = true
	if #data.team == 0 then
		data.team = Progress.bestTeam(data)
	end
	local owned: { [string]: boolean } = {}
	for _, pet in data.pets do
		owned[pet.petId] = true
	end
	local petIds: { string } = {}
	for petId in PetDefinitions do
		if not owned[petId] then
			table.insert(petIds, petId)
		end
	end
	table.sort(petIds)
	for _, petId in petIds do
		table.insert(data.pets, { id = data.nextPetId, petId = petId, quality = 1 })
		data.nextPetId += 1
	end
	if data.eggs == 0 then
		data.eggs = PetConfig.TEST_SAVE_EGGS
	end
	local ownedGear: { [string]: boolean } = {}
	for _, piece in data.gear do
		ownedGear[piece.gearId] = true
	end
	local gearIds: { string } = {}
	for gearId in GearDefinitions do
		if not ownedGear[gearId] then
			table.insert(gearIds, gearId)
		end
	end
	table.sort(gearIds)
	local qualities = GearConfig.TEST_SAVE_QUALITIES
	for index, gearId in gearIds do
		if #data.gear >= GearConfig.BAG then
			break
		end
		local quality = qualities[(index - 1) % #qualities + 1]
		table.insert(data.gear, { id = data.nextGearId, gearId = gearId, quality = quality, hero = "" })
		data.nextGearId += 1
	end
end

-- For admin mode's save (AdminService): what giveAllHeroes gives, then every hero at MAX_LEVEL and
-- the top grade (SummonConfig.MAX_GRADE), every pet at grade S and every piece of gear a perfect
-- roll (X). The currencies are AdminService's.
function Progress.maxEverything(data: SaveData)
	Progress.giveAllHeroes(data)
	for _, hero in data.heroes do
		hero.level = HeroStats.MAX_LEVEL
		hero.xp = 0
		hero.grade = SummonConfig.MAX_GRADE
	end
	for _, pet in data.pets do
		pet.quality = 1
	end
	for _, piece in data.gear do
		piece.quality = 1
	end
end

-- Adds player XP, levelling up as many times as it fills. Returns the levels gained.
function Progress.addXp(data: SaveData, xp: number): number
	data.xp += xp
	local gained = 0
	while data.xp >= PlayerDataConfig.xpToNext(data.level) do
		data.xp -= PlayerDataConfig.xpToNext(data.level)
		data.level += 1
		gained += 1
	end
	return gained
end

-- Gives what clearing `wave` is worth, and moves the best wave and the checkpoint on.
function Progress.clearWave(data: SaveData, wave: number): WaveRewards
	local boss = Waves.isBossWave(wave)
	local firstTime = wave > data.bestWave
	local milestone = if firstTime then PlayerDataConfig.MILESTONE_GEMS[wave] or 0 else 0
	local milestoneEggs = if firstTime then PetConfig.MILESTONE_EGGS[wave] or 0 else 0
	local rewards: WaveRewards = {
		gems = (if boss then PlayerDataConfig.BOSS_GEMS else PlayerDataConfig.WAVE_GEMS) + milestone,
		xp = PlayerDataConfig.XP_PER_WAVE_NUMBER * wave,
		smallScrolls = PlayerDataConfig.WAVE_SMALL_SCROLLS,
		mediumScrolls = if boss then PlayerDataConfig.BOSS_MEDIUM_SCROLLS else 0,
		milestoneGems = milestone,
		eggs = (if boss then PetConfig.BOSS_EGGS else 0) + milestoneEggs,
		milestoneEggs = milestoneEggs,
		levelsGained = 0,
	}
	data.gems += rewards.gems
	data.eggs += rewards.eggs
	data.scrolls.small += rewards.smallScrolls
	data.scrolls.medium += rewards.mediumScrolls
	rewards.levelsGained = Progress.addXp(data, rewards.xp)
	data.bestWave = math.max(data.bestWave, wave)
	-- The wave a defeat (or coming back later) restarts from.
	data.checkpoint = Waves.checkpointFor(wave + 1)
	return rewards
end

-- Levels the hero up once with the player's XP scrolls, smallest first, using only as many as the
-- level takes; XP a scroll gives beyond that stays with the hero for its next level. Returns
-- whether it levelled up (not if the player doesn't own the hero, it's at MAX_LEVEL or there
-- aren't enough scrolls).
function Progress.levelUpHero(data: SaveData, heroId: string): boolean
	local hero: HeroSave? = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.level >= HeroStats.MAX_LEVEL then
		return false
	end
	local scrolls = data.scrolls :: any
	local needed = HeroStats.xpToNext(hero.level) - hero.xp
	local available = 0
	for _, kind in HeroStats.SCROLL_ORDER do
		available += scrolls[kind] * HeroStats.SCROLL_XP[kind]
	end
	if available < needed then
		return false
	end
	for _, kind in HeroStats.SCROLL_ORDER do
		while needed > 0 and scrolls[kind] > 0 do
			scrolls[kind] -= 1
			hero.xp += HeroStats.SCROLL_XP[kind]
			needed -= HeroStats.SCROLL_XP[kind]
		end
	end
	-- A big scroll can be worth more than one level.
	while hero.level < HeroStats.MAX_LEVEL and hero.xp >= HeroStats.xpToNext(hero.level) do
		hero.xp -= HeroStats.xpToNext(hero.level)
		hero.level += 1
	end
	if hero.level >= HeroStats.MAX_LEVEL then
		hero.xp = 0
	end
	return true
end

-- Makes `team` (hero ids, front slot first) the saved team, if it's a team the player can field:
-- 1 to 4 unique heroes they own (players can remove heroes down to 1 and equip into open slots).
function Progress.setTeam(data: SaveData, team: { string }): boolean
	if #team == 0 or #team > #BattleConfig.HERO_HOME_X then
		return false
	end
	local seen = {}
	for _, heroId in team do
		if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil or seen[heroId] then
			return false
		end
		seen[heroId] = true
	end
	data.team = table.clone(team)
	return true
end

-- Where each class stands in a team picked for the player: tanks in front, ranged at the back.
local ROLE_PLACE: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }

-- The strongest team the player can field: their most powerful heroes (HeroStats.power, at their
-- level and grade, with their gear), as many as a team holds, tanks in front and ranged heroes at
-- the back. Empty if they own no heroes.
function Progress.bestTeam(data: SaveData): { string }
	local power: { [string]: number } = {}
	local ids: { string } = {}
	local bonuses = GearStats.bonuses(data.gear)
	for heroId, hero in data.heroes do
		if HeroDefinitions[heroId] then
			power[heroId] = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId])
			table.insert(ids, heroId)
		end
	end
	local function stronger(a: string, b: string): boolean
		if power[a] ~= power[b] then
			return power[a] > power[b]
		end
		return a < b
	end
	table.sort(ids, stronger)
	local team = table.move(ids, 1, math.min(#ids, #BattleConfig.HERO_HOME_X), 1, {})
	table.sort(team, function(a: string, b: string): boolean
		local placeA = ROLE_PLACE[HeroDefinitions[a].role] or 0
		local placeB = ROLE_PLACE[HeroDefinitions[b].role] or 0
		if placeA ~= placeB then
			return placeA < placeB
		end
		return stronger(a, b)
	end)
	return team
end

-- The team to fight with, with each hero's level, grade and what their gear adds up to: the saved
-- team without any hero that isn't in the game (any more), or the best team the player can field
-- if nothing is left. Empty if they own no heroes yet (their free recruits come first).
function Progress.battleTeam(data: SaveData): { TeamMember }
	local ids: { string } = {}
	for _, heroId in data.team do
		if HeroDefinitions[heroId] and data.heroes[heroId] then
			table.insert(ids, heroId)
		end
	end
	if #ids == 0 then
		ids = Progress.bestTeam(data)
	end
	local team: { TeamMember } = {}
	for _, heroId in ids do
		local hero = data.heroes[heroId]
		table.insert(
			team,
			{ id = heroId, level = hero.level, grade = hero.grade, gear = GearStats.bonus(data.gear, heroId) }
		)
	end
	return team
end

-- The equipped pet, for the battle (BattleSim), or nil when none is.
function Progress.battlePet(data: SaveData): BattleTypes.BattlePet?
	if data.equippedPet == 0 then
		return nil
	end
	for _, pet in data.pets do
		if pet.id == data.equippedPet and PetDefinitions[pet.petId] then
			return { petId = pet.petId, quality = pet.quality }
		end
	end
	return nil
end

function Progress.view(data: SaveData): PlayerView
	return {
		gems = data.gems,
		scrolls = table.clone(data.scrolls),
		level = data.level,
		xp = data.xp,
		xpToNext = PlayerDataConfig.xpToNext(data.level),
		bestWave = data.bestWave,
		heroes = table.clone(data.heroes),
		team = table.clone(data.team),
		pity = data.pity,
		freeRecruits = not data.starterGiven,
		eggs = data.eggs,
		pets = table.clone(data.pets),
		equippedPet = data.equippedPet,
		gear = table.clone(data.gear),
	}
end

return Progress
