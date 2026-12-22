--!strict
-- What the parts of a hero that aren't on the stat sheet are worth in its power number
-- (HeroStats.strength): its ultimate and passive, its gear's passives and abilities, and its share of
-- the pet's skill. Without them a geared team beat bosses rated at twice its own power (owner,
-- 2026-12-22: power counts everything a team has built up).
--
-- Worth is in hits: one hit is the hero's own attack dealt once, over a round of 12 seconds. The
-- numbers are the budgets every kit, piece and pet is designed to, within 15% (tools/kits/price.py,
-- tools/gear/gear_plan.py, tools/pets/pet_plan.py); tools/battle/power_check.py checks they still
-- match. How well the whole number fits real fights: docs/CONTENT_REBALANCE.md, "The new power".

local PowerConfig = {
	-- What a hero attacking once a second deals in a round with 15% crit chance: 12 x 1.075 hits.
	ROUND_HITS = 12.9,
	-- Passives are budgeted in points; this many are one hit.
	POINTS_PER_HIT = 4.5,

	-- A hero's ultimate, in hits a round, before special and energy gain.
	ULTIMATE = { Rare = 12, Epic = 14, Legendary = 16.5, Mythic = 21, Secret = 24.5, Divine = 28 } :: {
		[string]: number,
	},
	ASCENDED_ULTIMATE = { Rare = 14, Epic = 16.5, Legendary = 18.5, Mythic = 24.5 } :: { [string]: number },
	-- A hero's passive, in points. A Support's is SUPPORT_PASSIVE times it.
	PASSIVE = { Rare = 12, Epic = 15, Legendary = 18, Mythic = 24, Secret = 28, Divine = 32 } :: {
		[string]: number,
	},
	ASCENDED_PASSIVE = { Rare = 15, Epic = 18, Legendary = 21, Mythic = 28 } :: { [string]: number },
	SUPPORT_PASSIVE = 1.25,

	-- A gear piece's passive at its best grade, in points (half its rarity's points), and a Mythic or
	-- rarer piece's ability, in hits a round.
	GEAR_PASSIVE = { Rare = 5, Epic = 7.5, Legendary = 11, Mythic = 15, Secret = 19, Divine = 23 } :: {
		[string]: number,
	},
	GEAR_ABILITY = { Mythic = 4.5, Secret = 5.5, Divine = 6.5 } :: { [string]: number },

	-- A pet's skill at its best grade without stars, in hits a round for the whole team (a Rare's 8 for
	-- every 15 seconds, times the rarity's step), and the heroes it's shared between.
	PET_SKILL = { Rare = 6.4, Epic = 8.32, Legendary = 10.88, Mythic = 14.08, Secret = 17.28, Divine = 21.12 } :: {
		[string]: number,
	},
	PET_SHARED_BY = 4,
}

-- What the hero's ultimate and passive are worth, with its special (1 = 100%) and energy gain.
function PowerConfig.kit(rarity: string, role: string, ascended: boolean?, special: number, energyGain: number): number
	local ultimate = (if ascended then PowerConfig.ASCENDED_ULTIMATE[rarity] else nil)
		or PowerConfig.ULTIMATE[rarity]
		or 0
	local passive = (if ascended then PowerConfig.ASCENDED_PASSIVE[rarity] else nil) or PowerConfig.PASSIVE[rarity] or 0
	if role == "Support" then
		passive *= PowerConfig.SUPPORT_PASSIVE
	end
	return ultimate * special * (1 + energyGain) + passive / PowerConfig.POINTS_PER_HIT
end

-- What a power number counts for a hero besides its stats: 1 is a new Rare hero attacking once a
-- second, so such a hero's power is the same as its stats alone gave it. `attacks` is the hero's
-- attacks a second, `worth` its kit's, gear's and pet's hits a round.
local NEW_RARE = 1 + PowerConfig.kit("Rare", "Fighter", false, 1, 0) / PowerConfig.ROUND_HITS
function PowerConfig.hitsPerSecond(attacks: number, worth: number): number
	return (attacks + worth / PowerConfig.ROUND_HITS) / NEW_RARE
end

return PowerConfig
