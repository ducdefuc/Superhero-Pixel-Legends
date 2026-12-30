--!strict
-- The guilds' loot bags (docs/GUILDS.md, "The bag"): what's in one and how often, from GuildConfig.BAGS. The roll is on
-- the server (GuildBags), the odds on the screen (BagScene) come from here too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local GuildConfig = require(script.Parent.GuildConfig)
local GuildRules = require(script.Parent.GuildRules)

type Bag = GuildConfig.Bag
type Drop = GuildConfig.Drop

local GuildBag = {
	byId = {} :: { [string]: Bag },
	-- The bag that holds a piece of gear, by the piece's id.
	byPiece = {} :: { [string]: Bag },
}

for _, bag in GuildConfig.BAGS do
	GuildBag.byId[bag.id] = bag
	local sum = 0
	for _, drop in bag.drops do
		sum += drop.weight
		if drop.gear then
			assert(GearDefinitions[drop.gear], `{bag.name}: no piece "{drop.gear}"`)
			GuildBag.byPiece[drop.gear] = bag
		end
		assert(drop.hero == nil or HeroDefinitions[drop.hero], `{bag.name}: no hero "{drop.hero}"`)
	end
	assert(sum == GuildConfig.BAG_WHOLE, `{bag.name}'s odds add up to {sum}`)
end

-- The bag rewards give in a season.
function GuildBag.of(season: number): Bag
	return GuildBag.byId[GuildRules.season(season).bag]
end

function GuildBag.roll(bag: Bag, rng: Random): Drop
	local roll = rng:NextInteger(1, GuildConfig.BAG_WHOLE)
	for _, drop in bag.drops do
		roll -= drop.weight
		if roll <= 0 then
			return drop
		end
	end
	return bag.drops[#bag.drops]
end

-- "0.05%", "3%".
function GuildBag.percent(drop: Drop): string
	local text = string.format("%.2f", drop.weight / GuildConfig.BAG_WHOLE * 100)
	return `{text:gsub("%.?0+$", "")}%`
end

-- How rare it is, for its colors.
function GuildBag.rarity(drop: Drop): string
	if drop.hero then
		return HeroDefinitions[drop.hero].rarity
	elseif drop.gear then
		return GearDefinitions[drop.gear].rarity
	end
	return if drop.mythicTokens then "Mythic" elseif drop.emblemTokens then "Epic" else "Rare"
end

return GuildBag
