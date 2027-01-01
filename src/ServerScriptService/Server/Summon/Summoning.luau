--!strict
-- Summons, worked out on plain save data (no Roblox instances) so they can be tested on their own:
-- paying for an x1 or x10, the free recruits, the pity counter, duplicates, crafting a Mythic with
-- mythic tokens and the summon log. The rolls themselves are SummonOdds'.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local InfinitySpend = require(script.Parent.Parent.Shop.InfinitySpend)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type SummonResult = SummonTypes.SummonResult

local Summoning = {}

-- Gives the player the hero: new to the collection, or a grade. At the top grade it gives a few gems back
-- instead (SummonConfig.MAXED_GEMS), and a Mythic (SummonConfig.TOKEN_RARITY) a mythic token as well.
local function bindHero(data: SaveData, heroId: string, pity: boolean): SummonResult
	local hero = data.heroes[heroId]
	if hero == nil then
		-- A skin can be bought first: the hero arrives in it.
		local skin = Skins.firstOwned(heroId, data.skins)
		data.heroes[heroId] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0, skin = skin }
		return { heroId = heroId, outcome = "New", grade = 0, pity = pity }
	elseif hero.grade < SummonConfig.MAX_GRADE then
		hero.grade += 1
		return { heroId = heroId, outcome = "Grade", grade = hero.grade, pity = pity }
	end
	local rarity = HeroDefinitions[heroId].rarity
	local gems = SummonConfig.MAXED_GEMS[rarity]
	data.gems += gems or 0
	GemFlow.note(data, "Gems", gems or 0, "Maxed Heroes")
	if rarity == SummonConfig.TOKEN_RARITY then
		data.mythicTokens += 1
		return { heroId = heroId, outcome = "Token", grade = hero.grade, pity = pity, gems = gems }
	end
	return { heroId = heroId, outcome = "Maxed", grade = hero.grade, pity = pity, gems = gems }
end

-- Gives a random hero of `rarity`, never one at the top grade: nil, and nothing changes, if they all are.
-- It never spends currency, changes pity or counts toward summon quests.
function Summoning.freeHero(data: SaveData, rng: Random, rarity: string, now: number): SummonResult?
	local maxed = {}
	for id, hero in data.heroes do
		if hero.grade >= SummonConfig.MAX_GRADE then
			maxed[id] = true
		end
	end
	local id = SummonOdds.roll(rng, rarity, maxed, nil, nil, now)
	return if id then bindHero(data, id, false) else nil
end

-- A firework's Mythic (NewYearProgress): a random one that isn't at the top grade, or once they all are any of them,
-- which pays its mythic token.
function Summoning.luckyMythic(data: SaveData, rng: Random, now: number): SummonResult?
	local free = Summoning.freeHero(data, rng, SummonConfig.TOKEN_RARITY, now)
	if free then
		return free
	end
	local id = SummonOdds.roll(rng, SummonConfig.TOKEN_RARITY, nil, nil, nil, now)
	return if id then bindHero(data, id, false) else nil
end

-- One free Legendary per save. The membership check yields in RewardsService,
-- so check the receipt again here and bind the hero without yielding.
function Summoning.claimLoyalty(data: SaveData, rng: Random, now: number): (SummonResult?, string)
	if data.rewards.loyaltyHero then
		return nil, "REWARD ALREADY CLAIMED"
	end
	local result = Summoning.freeHero(data, rng, "Legendary", now)
	if not result then
		return nil, "ALL LEGENDARIES MAXED. REWARD SAVED."
	end
	data.rewards.loyaltyHero = result.heroId
	return result, ""
end

-- The client confirms a particular unlock or grade. A repeated/stale request cannot
-- spend the next copy. There is no yield between checking, consuming and binding it.
function Summoning.useHeroItem(data: SaveData, heroId: unknown, expectedGrade: unknown): SummonResult?
	if typeof(heroId) ~= "string" then
		return nil
	end
	local definition = HeroDefinitions[heroId]
	local stack = data.heroItems[heroId]
	if not definition or not SummonConfig.isHeroItem(definition.rarity) or not stack then
		return nil
	end
	local hero = data.heroes[heroId]
	local grade = if hero then hero.grade else -1
	if expectedGrade ~= grade or grade >= SummonConfig.MAX_GRADE then
		return nil
	end
	if stack.earned < 1 then
		return nil
	end
	stack.earned -= 1
	if stack.earned == 0 then
		data.heroItems[heroId] = nil
	end
	return bindHero(data, heroId, false)
end

-- Puts one sealed hero in BAG > HEROES (a Secret or Divine recruit, an event boss's drop, or one bought in the
-- SHOP).
function Summoning.giveSealed(data: SaveData, heroId: string)
	local stack = data.heroItems[heroId] or { earned = 0 }
	stack.earned += 1
	data.heroItems[heroId] = stack
end

-- One copy of a hero without a recruit (the admin panel, Server/Admin/Grants), as a recruit gives it: sealed if it's a
-- Secret or Divine one, else on the roster or one grade more.
function Summoning.giveHero(data: SaveData, heroId: string)
	if SummonConfig.isHeroItem(HeroDefinitions[heroId].rarity) then
		Summoning.giveSealed(data, heroId)
	else
		bindHero(data, heroId, false)
	end
end

-- One summon on tier `banner` and pool `pool` (Standard/Standard if nil): counts it toward the
-- shared pity (the tier's pity per pull), rolls (a Mythic if pity is full: SummonOdds.pityRarity)
-- and gives the hero. With `exclude`, never one of those heroes, unless nothing else is left.
local function summonOne(
	data: SaveData,
	rng: Random,
	exclude: { [string]: boolean }?,
	banner: string?,
	pool: string?,
	now: number?
): SummonResult?
	local step = if banner and SummonConfig.BANNERS[banner] then SummonConfig.BANNERS[banner].pity else 1
	data.pity += step
	local pity = data.pity >= SummonConfig.PITY_SUMMONS
	local rarity = if pity then SummonOdds.pityRarity(pool, now) else nil
	local luck = Passes.luckTimes(data)
	local opened = HeroPassRules.opened(data.heroPass)
	local heroId = SummonOdds.roll(rng, rarity, exclude, banner, pool, now, luck, opened)
		or SummonOdds.roll(rng, rarity, nil, banner, pool, now, luck, opened)
		or SummonOdds.roll(rng, nil, nil, banner, pool, now, luck, opened)
	if heroId == nil then
		-- No heroes in the game at all.
		data.pity -= step
		return nil
	end
	if pity or HeroDefinitions[heroId].rarity == SummonConfig.PITY_RARITY then
		data.pity = 0
	end
	if SummonConfig.isHeroItem(HeroDefinitions[heroId].rarity) then
		Summoning.giveSealed(data, heroId)
		local hero = data.heroes[heroId]
		return { heroId = heroId, outcome = "Item", grade = if hero then hero.grade else 0, pity = pity }
	end
	return bindHero(data, heroId, pity)
end

local function log(data: SaveData, kind: string, gems: number, results: { SummonResult })
	local heroes = {}
	local outcomes = {}
	for _, result in results do
		table.insert(heroes, result.heroId)
		table.insert(outcomes, result.outcome)
	end
	table.insert(data.summonLog, { time = os.time(), kind = kind, gems = gems, heroes = heroes, outcomes = outcomes })
	while #data.summonLog > SummonConfig.LOG_LENGTH do
		table.remove(data.summonLog, 1)
	end
end

-- Summons `count` heroes (SummonConfig.COUNTS: 1, 10 or 50) on tier `banner` (SummonConfig.BANNERS;
-- Standard if nil) and pool `pool` (SummonConfig.POOL_ORDER; Standard if nil) for gems, or for
-- Infinity Gems on the INFINITY tier (x1 or x10; whether the player may buy paid random items is
-- SummonService's to check). Nil, and nothing changes, if the player can't pay, the Event banner
-- isn't active, or they haven't taken their free recruits yet. `event`: the Event banner the player
-- was shown; if another has taken over since, they never chose it, so that's refused too. `lucky`: Lucky
-- Recruits pay for the INFINITY tier instead of Infinity Gems, one a hero. The player asks for that, so
-- running out never spends the other.
function Summoning.summon(
	data: SaveData,
	count: number,
	rng: Random,
	banner: string?,
	pool: string?,
	now: number?,
	event: string?,
	lucky: boolean?
): { SummonResult }?
	local tierName = banner or "Standard"
	local poolName = pool or "Standard"
	local entry = SummonConfig.BANNERS[tierName]
	if
		entry == nil
		or not table.find(SummonConfig.POOL_ORDER, poolName)
		or not table.find(SummonConfig.COUNTS, count)
	then
		return nil
	end
	local t = now or SummonOdds.now()
	if poolName == "Event" then
		local state = SummonOdds.eventState(t)
		if not state.active or (event ~= nil and event ~= state.banner.id) then
			return nil
		end
	end
	local infinity = tierName == SummonConfig.INFINITY_BANNER
	if (infinity and not table.find(SummonConfig.INFINITY_COUNTS, count)) or (lucky and not infinity) then
		return nil
	end
	local cost = entry.cost * count
	local infinityCost = if infinity and not lucky then ShopConfig.INFINITY_RECRUIT_COST * count else 0
	local luckyCost = if lucky then count else 0
	if
		data.gems < cost
		or data.infinityGems < infinityCost
		or data.luckyRecruits < luckyCost
		or not data.starterGiven
	then
		return nil
	end
	if infinityCost > 0 and not InfinitySpend.spend(data, infinityCost, "Recruit", `{poolName} x{count}`) then
		return nil
	end
	data.gems -= cost
	GemFlow.note(data, "Gems", -cost, `Recruit {tierName}`)
	data.luckyRecruits -= luckyCost
	local results = {}
	for _ = 1, count do
		local result = summonOne(data, rng, nil, tierName, poolName, t)
		if result then
			table.insert(results, result)
		end
	end
	local labelParts = {}
	if poolName ~= "Standard" then
		table.insert(labelParts, poolName)
	end
	if tierName ~= "Standard" then
		table.insert(labelParts, tierName)
	end
	if lucky then
		table.insert(labelParts, "Lucky")
	end
	table.insert(labelParts, `x{count}`)
	log(data, table.concat(labelParts, " "), cost, results)
	return results
end

-- Whether `heroId` (anything) can be crafted with mythic tokens: a Mythic (SummonConfig.TOKEN_RARITY)
-- in the game, any of them (event heroes too), that the player doesn't have at the top grade.
function Summoning.canCraft(data: SaveData, heroId: unknown): boolean
	if typeof(heroId) ~= "string" then
		return false
	end
	local definition = HeroDefinitions[heroId]
	local hero = data.heroes[heroId]
	return definition ~= nil
		and definition.rarity == SummonConfig.TOKEN_RARITY
		and (hero == nil or hero.grade < SummonConfig.MAX_GRADE)
end

-- Crafts the Mythic `heroId` (anything) for SummonConfig.CRAFT_TOKENS mythic tokens, the way a summon
-- gives it: new to the collection, or a grade on one the player has. It doesn't count toward pity.
-- Nil, and nothing changes, if the player hasn't enough tokens or it can't be crafted (canCraft).
function Summoning.craft(data: SaveData, heroId: unknown): SummonResult?
	if data.mythicTokens < SummonConfig.CRAFT_TOKENS or not Summoning.canCraft(data, heroId) then
		return nil
	end
	data.mythicTokens -= SummonConfig.CRAFT_TOKENS
	local result = bindHero(data, heroId :: string, false)
	log(data, "Craft", 0, { result })
	return result
end

-- A new player's free recruits: FREE_RECRUITS summons, at least FREE_RECRUITS_DIFFERENT of them
-- different heroes (when a summon is needed for that, it skips heroes they already got), and the
-- best four are suggested in the team picker. Once per save; nil after that.
function Summoning.freeRecruits(data: SaveData, rng: Random, now: number?): { SummonResult }?
	if data.starterGiven then
		return nil
	end
	local t = now or SummonOdds.now()
	data.starterGiven = true
	data.tutorial = TutorialConfig.PICK
	local results = {}
	for index = 1, SummonConfig.FREE_RECRUITS do
		local different = 0
		for _ in data.heroes do
			different += 1
		end
		local left = SummonConfig.FREE_RECRUITS - index + 1
		local mustBeNew = SummonConfig.FREE_RECRUITS_DIFFERENT - different >= left
		local exclude: { [string]: boolean }? = nil
		if mustBeNew then
			local owned: { [string]: boolean } = {}
			for heroId in data.heroes do
				owned[heroId] = true
			end
			-- A sealed item cannot fill one of the four guaranteed starter slots.
			for id, definition in HeroDefinitions do
				if SummonConfig.isHeroItem(definition.rarity) then
					owned[id] = true
				end
			end
			exclude = owned
		end
		local result = summonOne(data, rng, exclude, "Standard", "Standard", t)
		if result then
			table.insert(results, result)
		end
	end
	if TeamSlots.count(data.team) == 0 then
		data.team = Progress.bestTeam(data)
	end
	Progress.syncBondingHero(data)
	log(data, "Free", 0, results)
	return results
end

return Summoning
