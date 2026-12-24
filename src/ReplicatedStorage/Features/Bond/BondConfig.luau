--!strict
-- Hero Bonding system rules, level XP curve, milestone rewards and combat stat bonuses. One hero's
-- bond grows at a time while fighting on the equipped team: it auto-picks the first unmaxed hero on
-- the team (or the player's pick) and moves on at max bond.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)

type Bonus = GearTypes.Bonus

export type MilestoneReward = {
	level: number,
	gems: number?,
	emblemTokens: number?,
	eggs: number?,
	largeScrolls: number?,
	hpAtkBonus: number?,
	energyBonus: number?,
}

local BondConfig = {
	MAX_LEVEL = 10,
	-- The first level with a stat bonus (BondConfig.statBonus).
	STAT_LEVEL = 5,

	-- Bond XP gained when clearing a wave while the bonded hero is on the player's team.
	WAVE_XP = 1,
	BOSS_WAVE_XP = 3,

	-- Bond XP required to advance from level N to N + 1.
	XP_TO_NEXT = {
		[1] = 30,
		[2] = 60,
		[3] = 100,
		[4] = 150,
		[5] = 220,
		[6] = 300,
		[7] = 400,
		[8] = 520,
		[9] = 680,
	} :: { [number]: number },

	-- Ordered milestone rewards for Bond Levels 2 through 10. (Eggs were 3 and 5 until 2026-12-22, about
	-- 8 an hour while farming: owner. Titles at 5 and 10 and borders at 7 and 10 were taken out on
	-- 2026-12-24: owner.)
	MILESTONES = {
		{ level = 2, gems = 500 },
		{ level = 3, emblemTokens = 50 },
		{ level = 4, gems = 1500 },
		{ level = 5, hpAtkBonus = 0.05 },
		{ level = 6, eggs = 1 },
		{ level = 7, emblemTokens = 50 },
		{ level = 8, gems = 2500 },
		{ level = 9, eggs = 2, largeScrolls = 10 },
		{ level = 10, hpAtkBonus = 0.10, energyBonus = 0.03 },
	} :: { MilestoneReward },
}

local MILESTONE_BY_LEVEL: { [number]: MilestoneReward } = {}
for _, reward in BondConfig.MILESTONES do
	MILESTONE_BY_LEVEL[reward.level] = reward
end

function BondConfig.xpToNext(level: number): number
	return BondConfig.XP_TO_NEXT[level] or 0
end

function BondConfig.milestone(level: number): MilestoneReward?
	return MILESTONE_BY_LEVEL[level]
end

-- Returns the hero's passive combat stat bonuses from Bond level:
-- Lv 1-4: none; Lv 5-9: +5% HP & ATK; Lv 10: +10% HP & ATK, +3% Energy.
function BondConfig.statBonus(bondLevel: number): (number, number)
	if bondLevel >= BondConfig.MAX_LEVEL then
		return 0.10, 0.03
	elseif bondLevel >= BondConfig.STAT_LEVEL then
		return 0.05, 0
	end
	return 0, 0
end

-- Adds a hero's Bond passive bonuses directly into a `GearTypes.Bonus` table.
function BondConfig.addBonus(bonus: Bonus, bondLevel: number?)
	if bondLevel == nil or bondLevel < BondConfig.STAT_LEVEL then
		return
	end
	local hpAtk, energy = BondConfig.statBonus(bondLevel)
	bonus.maxHp += hpAtk
	bonus.attack += hpAtk
	bonus.energyGain += energy
end

local function withCommas(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local nextStr, count = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = nextStr
		if count == 0 then
			break
		end
	end
	return s
end

-- Human-readable description of what `level` (2..10) gives.
function BondConfig.describeMilestone(level: number): string
	local reward = MILESTONE_BY_LEVEL[level]
	if reward == nil then
		return ""
	end
	local parts: { string } = {}
	if reward.hpAtkBonus then
		local pct = math.round(reward.hpAtkBonus * 100)
		if reward.energyBonus then
			local epct = math.round(reward.energyBonus * 100)
			table.insert(parts, `+{pct}% HP AND ATK, +{epct}% ENERGY`)
		else
			table.insert(parts, `+{pct}% HP AND ATK`)
		end
	end
	if reward.gems then
		table.insert(parts, `+{withCommas(reward.gems)} GEMS`)
	end
	if reward.emblemTokens then
		table.insert(parts, `+{withCommas(reward.emblemTokens)} EMBLEM TOKENS`)
	end
	if reward.eggs then
		table.insert(parts, `+{withCommas(reward.eggs)} PET {if reward.eggs == 1 then "EGG" else "EGGS"}`)
	end
	if reward.largeScrolls then
		table.insert(parts, `+{withCommas(reward.largeScrolls)} LARGE XP SCROLLS`)
	end
	return table.concat(parts, "   +   ")
end

return BondConfig
