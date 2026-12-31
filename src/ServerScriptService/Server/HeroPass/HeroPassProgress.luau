--!strict
-- The HERO PASS in a save (docs/HERO_PASS.md): buying it, skipping a tier, claiming its tiers, and the next pass taking this one's place.
-- The points come from RewardsProgress.track as quests are done.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroPassConfig = require(ReplicatedStorage.Features.HeroPass.HeroPassConfig)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)

type Pass = HeroPassConfig.Pass
type SaveData = PlayerDataTypes.SaveData

-- What a claim gave: the currencies, and the sealed skins in the BAG (their ids).
export type Given = { reward: RewardsConfig.Reward, skins: { string } }

local HeroPassProgress = {}

-- A sealed hero in BAG > HEROES, as Summoning.giveSealed (which needs Progress, and Progress this module).
local function giveHero(data: SaveData, heroId: string)
	local stack = data.heroItems[heroId] or { earned = 0 }
	stack.earned += 1
	data.heroItems[heroId] = stack
end

-- Pays the tiers that wait, or only `one`, and returns what they gave; nil if nothing did.
local function pay(data: SaveData, one: number?): Given?
	local save = data.heroPass
	local pass = HeroPassRules.byId(save.id)
	if pass == nil then
		return nil
	end
	local reward: { [string]: number } = {}
	local given: Given = { reward = reward :: any, skins = {} }
	local any = false
	for tier, prize in pass.tiers do
		if (one ~= nil and one ~= tier) or not HeroPassRules.isReady(save, tier) then
			continue
		end
		any = true
		save.claimed[tostring(tier)] = true
		for field, value in prize :: any do
			if field == "skin" then
				data.skinItems[pass.skin] = (data.skinItems[pass.skin] or 0) + 1
				table.insert(given.skins, pass.skin)
			else
				reward[field] = (reward[field] or 0) + value
			end
		end
	end
	if not any then
		return nil
	end
	RewardsProgress.grant(data, reward :: any)
	return given
end

-- Starts the pass that's on sale now if the save's is an older one: whoever has that one gets what they reached on it.
function HeroPassProgress.refresh(data: SaveData)
	if data.heroPass.id ~= HeroPassRules.current().id then
		pay(data)
		data.heroPass = HeroPassRules.newSave(data.heroPass.bought)
	end
end

function HeroPassProgress.view(data: SaveData): PlayerDataTypes.HeroPassSave
	HeroPassProgress.refresh(data)
	local save = data.heroPass
	return {
		id = save.id,
		points = save.points,
		owned = save.owned,
		claimed = table.clone(save.claimed),
		bought = table.clone(save.bought),
	}
end

-- `pass` is bought: it opens, its hero comes at once and is in their recruits from now on. Returns false, giving nothing,
-- for one they have already or one that isn't on sale any more.
function HeroPassProgress.unlock(data: SaveData, pass: Pass): boolean
	HeroPassProgress.refresh(data)
	local save = data.heroPass
	if save.owned or save.id ~= pass.id then
		return false
	end
	save.owned = true
	save.bought[pass.id] = true
	giveHero(data, pass.hero)
	return true
end

-- SKIP TIER is bought: one more tier is reached, and waits to be claimed like any other. Returns which, or nil, changing
-- nothing, without the pass or with every tier reached.
function HeroPassProgress.skip(data: SaveData): number?
	HeroPassProgress.refresh(data)
	local tier = HeroPassRules.skipTo(data.heroPass)
	if tier then
		HeroPassRules.earn(data.heroPass, HeroPassConfig.TIER_POINTS)
	end
	return tier
end

-- CLAIM on a tier, or CLAIM ALL with nil; `tier` straight from the client. Returns what it gave, or nil.
function HeroPassProgress.claim(data: SaveData, tier: unknown): Given?
	HeroPassProgress.refresh(data)
	if tier ~= nil and typeof(tier) ~= "number" then
		return nil
	end
	return pay(data, tier)
end

return HeroPassProgress
