--!strict
-- The HERO PASS's rules (HeroPassConfig, docs/HERO_PASS.md) on plain data, for the server and the screens.

local Config = require(script.Parent.HeroPassConfig)
local PlayerDataTypes = require(script.Parent.Parent.PlayerData.PlayerDataTypes)

type Pass = Config.Pass
type Save = PlayerDataTypes.HeroPassSave

local HeroPassRules = {}

-- The pass on sale.
function HeroPassRules.current(): Pass
	return Config.PASSES[#Config.PASSES]
end

function HeroPassRules.byId(id: string): Pass?
	for _, pass in Config.PASSES do
		if pass.id == id then
			return pass
		end
	end
	return nil
end

-- The pass a developer product sells.
function HeroPassRules.ofProduct(productId: number): Pass?
	for _, pass in Config.PASSES do
		if pass.product ~= 0 and pass.product == productId then
			return pass
		end
	end
	return nil
end

-- The pass on sale, from its start. `bought`: the passes they had before it.
function HeroPassRules.newSave(bought: { [string]: boolean }?): Save
	return { id = HeroPassRules.current().id, points = 0, owned = false, claimed = {}, bought = bought or {} }
end

-- The heroes a player's passes put in their recruits (SummonOdds.openedFor): a pass alone isn't enough copies for +5.
function HeroPassRules.opened(save: Save): { [string]: boolean }
	local heroes = {}
	for id in save.bought do
		local pass = HeroPassRules.byId(id)
		if pass then
			heroes[pass.hero] = true
		end
	end
	return heroes
end

-- A save from before the pass starts it now.
function HeroPassRules.normalize(value: unknown): Save
	local save = HeroPassRules.newSave()
	if typeof(value) ~= "table" then
		return save
	end
	local raw: any = value
	if typeof(raw.bought) == "table" then
		for _, one in Config.PASSES do
			if raw.bought[one.id] == true then
				save.bought[one.id] = true
			end
		end
	end
	local pass = if typeof(raw.id) == "string" then HeroPassRules.byId(raw.id) else nil
	if pass == nil then
		return save
	end
	save.id = pass.id
	save.owned = raw.owned == true
	if save.owned then
		save.bought[save.id] = true
	end
	HeroPassRules.earn(save, raw.points)
	if typeof(raw.claimed) == "table" then
		for tier = 1, #pass.tiers do
			if raw.claimed[tostring(tier)] == true then
				save.claimed[tostring(tier)] = true
			end
		end
	end
	return save
end

-- Points for quests done, up to the last tier.
function HeroPassRules.earn(save: Save, points: unknown)
	local pass = HeroPassRules.byId(save.id)
	if pass and typeof(points) == "number" and points > 0 then
		save.points = math.min(save.points + math.floor(points), #pass.tiers * Config.TIER_POINTS)
	end
end

-- Tiers reached, and the points into the next one.
function HeroPassRules.tier(save: Save): (number, number)
	return save.points // Config.TIER_POINTS, save.points % Config.TIER_POINTS
end

function HeroPassRules.isReady(save: Save, tier: number): boolean
	return save.owned and tier >= 1 and tier <= (HeroPassRules.tier(save)) and save.claimed[tostring(tier)] ~= true
end

-- The tier SKIP TIER would take them to; nil without the pass or with every tier reached.
function HeroPassRules.skipTo(save: Save): number?
	local pass, tier = HeroPassRules.byId(save.id), (HeroPassRules.tier(save))
	return if pass and save.owned and tier < #pass.tiers then tier + 1 else nil
end

-- How many rewards wait to be claimed.
function HeroPassRules.waiting(save: Save): number
	local count = 0
	for tier = 1, (HeroPassRules.tier(save)) do
		count += if HeroPassRules.isReady(save, tier) then 1 else 0
	end
	return count
end

return HeroPassRules
