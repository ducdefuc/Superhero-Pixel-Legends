--!strict
-- Every loot bag there is, whichever mode gives it: the World Bosses' (WorldBossDefinitions) and the guilds' (GuildBag).
-- Trading, the auction house and the BAG count them here. Each mode opens its own.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local WorldBossDefinitions = require(ReplicatedStorage.Features.WorldBoss.WorldBossDefinitions)

export type LootBag = { id: string, name: string, icon: string, from: "WORLD BOSS" | "GUILD" }

-- What's needed of a save, or of the client's view of it.
type Owner = { worldBoss: { bags: { [string]: number } }, guild: { bags: { [string]: number } } }

local LootBags = {
	byId = {} :: { [string]: LootBag },
}

for _, boss in WorldBossDefinitions.BOSSES do
	LootBags.byId[boss.bag] =
		{ id = boss.bag, name = boss.bagName, icon = UiIcons.WorldBossBags[boss.bag] or "", from = "WORLD BOSS" }
end
for _, bag in GuildConfig.BAGS do
	LootBags.byId[bag.id] =
		{ id = bag.id, name = bag.name, icon = UiIcons.Guild.SmallBags[bag.id] or "", from = "GUILD" }
end

local function counts(owner: Owner, id: string): { [string]: number }
	local bag = LootBags.byId[id]
	return if bag and bag.from == "GUILD" then owner.guild.bags else owner.worldBoss.bags
end

function LootBags.held(owner: Owner, id: string): number
	return counts(owner, id)[id] or 0
end

-- `count` more of a bag, or fewer below 0.
function LootBags.add(owner: Owner, id: string, count: number)
	local bags = counts(owner, id)
	local new = (bags[id] or 0) + count
	bags[id] = if new > 0 then new else nil :: any
end

return LootBags
