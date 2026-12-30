--!strict
-- Where a piece of gear comes from, for the menus' WHERE TO GET (owner, 2026-12-23): the mode, the
-- chapter or boss that drops it, how to win it, and what crafts it if anything does. Worked out from
-- the modes' own drop tables, so a change there changes it here too.

local Features = game:GetService("ReplicatedStorage").Features

local BossRushConfig = require(Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(Features.BossRush.BossRushDefinitions)
local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearMaterials = require(Features.Gear.GearMaterials)
local GearUpgrade = require(Features.Gear.GearUpgrade)
local GuildBag = require(Features.Guild.GuildBag)
local OriginBossConfig = require(Features.OriginBoss.OriginBossConfig)
local OriginBossDefinitions = require(Features.OriginBoss.OriginBossDefinitions)
local RaidsConfig = require(Features.Raids.RaidsConfig)
local RaidsDefinitions = require(Features.Raids.RaidsDefinitions)
local SecretBoss = require(Features.SecretBoss.SecretBoss)
local StoryConfig = require(Features.Story.StoryConfig)
local StoryDefinitions = require(Features.Story.StoryDefinitions)
local StoryRules = require(Features.Story.StoryRules)
local UiIcons = require(Features.UI.UiIcons)
local WorldBossDefinitions = require(Features.WorldBoss.WorldBossDefinitions)

-- What crafts the piece: how many, of what, and the chapter material's id (UiIcons.Materials), nil
-- for CELESTIAL SEEDS.
export type Craft = {
	cost: number,
	name: string,
	material: string?,
}

export type Source = {
	-- The mode's name, the chapter or boss in it, and how to win the piece there, as the menus say them.
	mode: string,
	place: string,
	how: string,
	-- The fight's map (SpriteSheets.backgrounds) and its boss (SpriteSheets.enemies).
	background: string?,
	boss: string?,
	-- Instead of those two for a piece no fight drops: pictures of where it comes from.
	room: string?,
	bag: string?,
	craft: Craft?,
}

-- Worst first, as a story drop's rarity falls back when its chapter has no such piece
-- (StoryProgress.rollDrop).
local RARITIES = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
local RANKS: { StoryConfig.EnemyRank } = { "Goon", "Elite", "Boss" }
local RANK_NAMES = { Goon = "GOONS", Elite = "ELITES", Boss = "BOSSES" }

local GearSources = {}

-- The name of the difficulty with the best odds, where `odds` has one chance for each of `names`.
local function bestOf(names: { string }, odds: { number }): string
	local best = 1
	for index, chance in odds do
		if chance > odds[best] then
			best = index
		end
	end
	return string.upper(names[best] or "")
end

-- Which enemies of the act's chapter drop pieces of `rarity`, and where the odds are best.
local function storyDrops(act: number, rarity: string, pool: { string }): string
	local has: { [string]: boolean } = {}
	for _, gearId in pool do
		has[GearDefinitions[gearId].rarity] = true
	end
	-- What a roll of `rolled` gives in this chapter.
	local function given(rolled: string): string?
		for rank = table.find(RARITIES, rolled) or 1, 1, -1 do
			if has[RARITIES[rank]] then
				return RARITIES[rank]
			end
		end
		return nil
	end
	local droppers: { [string]: boolean } = {}
	local best = 0
	local bestRanks: { string } = {}
	local bestDifficulty = ""
	for _, difficulty in StoryConfig.DIFFICULTIES do
		local rules = StoryConfig.RULES[difficulty]
		local drops = StoryRules.drops(act, difficulty)
		for _, rank in RANKS do
			local chance = 0
			for rolled, share in drops[rank] do
				if given(rolled) == rarity then
					chance += share
				end
			end
			if chance > 0 then
				droppers[rank] = true
			end
			if chance > best + 1e-9 then
				best = chance
				bestRanks = { rank }
				bestDifficulty = rules.name
			elseif chance > 0 and math.abs(chance - best) <= 1e-9 and rules.name == bestDifficulty then
				table.insert(bestRanks, rank)
			end
		end
	end
	local names, bestNames = {}, {}
	for _, rank in RANKS do
		if droppers[rank] then
			table.insert(names, (RANK_NAMES :: any)[rank])
		end
		if table.find(bestRanks, rank) then
			table.insert(bestNames, (RANK_NAMES :: any)[rank])
		end
	end
	local who = if #names == #RANKS then "ANY ENEMY" else table.concat(names, " AND ")
	local where = if #bestNames == #names then bestDifficulty else `{bestDifficulty} {table.concat(bestNames, " AND ")}`
	return `{who} CAN DROP IT. BEST ODDS: {where}.`
end

local function story(gearId: string, rarity: string): Source?
	local actNumber, chapterNumber = GearMaterials.gearChapter(gearId)
	if actNumber == nil or chapterNumber == nil then
		return nil
	end
	local act = StoryDefinitions.ACTS[actNumber]
	local chapter = if act then act.chapters[chapterNumber] else nil
	if chapter == nil then
		return nil
	end
	local boss: string? = nil
	local last = chapter.stages[#chapter.stages]
	for _, enemyId in if last then StoryRules.enemiesIn(last) else {} do
		if StoryRules.enemyRank(enemyId) == "Boss" then
			boss = enemyId
		end
	end
	local cost, material = GearUpgrade.craftCost(gearId)
	return {
		mode = "STORY",
		place = `CHAPTER {actNumber}-{chapterNumber}: {string.upper(chapter.name)}`,
		how = storyDrops(actNumber, rarity, StoryRules.chapterGear(actNumber, chapterNumber)),
		background = chapter.background,
		boss = boss,
		craft = if cost and material
			then { cost = cost, name = string.upper(material.name), material = material.id }
			else nil,
	}
end

-- Where the piece comes from, or nil for one nothing gives.
function GearSources.of(gearId: string): Source?
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return nil
	end
	local rarity: string = definition.rarity

	local rush = BossRushDefinitions.dropper(gearId)
	if rush then
		return {
			mode = "CELESTIAL RUSH",
			place = `BOSS {rush.number}: {string.upper(rush.name)}`,
			how = `BEAT ALL {#BossRushDefinitions.BOSSES} BOSSES FOR IT.`,
			background = rush.background,
			boss = rush.id,
			-- CELESTIAL SEEDS craft each boss's Divine piece.
			craft = if rarity == "Divine"
				then { cost = BossRushConfig.CRAFT_SEEDS, name = "CELESTIAL SEEDS", material = nil }
				else nil,
		}
	end

	local origin = OriginBossDefinitions.byPiece[gearId]
	if origin then
		local names, odds = {}, {}
		for _, tier in OriginBossConfig.TIERS do
			table.insert(names, tier.name)
			table.insert(odds, (tier :: any)[string.lower(rarity)] or 0)
		end
		return {
			mode = "ORIGIN BOSS",
			place = string.upper(origin.name),
			how = `BEAT THIS BOSS. BEST ODDS: {bestOf(names, odds)}.`,
			background = origin.background,
			boss = origin.id,
		}
	end

	local raid = RaidsDefinitions.byPiece[gearId]
	if raid then
		local odds = {}
		for index in RaidsConfig.DIFFICULTIES do
			odds[index] = RaidsConfig.ODDS[index][rarity] or 0
		end
		return {
			mode = if raid.event then "LIMITED EVENT" else "RAIDS",
			place = string.upper(raid.name),
			how = `{if raid.event then "BEAT THIS BOSS DURING HIS EVENT" else "WIN THIS RAID"}. BEST ODDS: {bestOf(
				RaidsConfig.DIFFICULTIES :: any,
				odds
			)}.`,
			background = raid.background,
			boss = raid.id,
		}
	end

	if SecretBoss.byPiece[gearId] then
		return {
			mode = "SECRET BOSS",
			place = string.upper(SecretBoss.BOSS.name),
			how = "HE CAN SHOW UP AFTER ANY WAVE IN INFINITE. FIGHT HIM AND WIN.",
			background = SecretBoss.BOSS.background,
			boss = SecretBoss.ID,
		}
	end

	for _, world in WorldBossDefinitions.BOSSES do
		local pieces = (world.pieces :: any)[rarity] :: { string }?
		if pieces and table.find(pieces, gearId) then
			return {
				mode = "WORLD BOSS",
				place = string.upper(world.name),
				how = "DAMAGE THIS BOSS, THEN OPEN THE LOOT BAGS IT GIVES.",
				background = world.background,
				boss = world.id,
			}
		end
	end

	local bag = GuildBag.byPiece[gearId]
	if bag then
		return {
			mode = "GUILD",
			place = string.upper(bag.name),
			how = "OPEN THIS BAG. THE GUILD PASS, THE GUILD SHOP, GUILD LEVELS, BOSS CRATES AND THE GUILD RACE GIVE THEM.",
			room = UiIcons.Guild.Rooms.Vault,
			bag = UiIcons.Guild.Bags[bag.id],
		}
	end

	return story(gearId, rarity)
end

return GearSources
