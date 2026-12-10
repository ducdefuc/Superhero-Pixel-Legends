--!strict
-- Every enemy type, by id. Stats are for wave 1; Waves.statScale makes them stronger on later waves.
-- Enemies with art in Sprites/SpriteSheets (same id) are drawn from it; the others are placeholder
-- blocks in `color` until villain art exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

-- A status effect the enemy's attacks give the hero they hit (StatusEffects): on every `every`th
-- attack, or else with `chance` on each attack that lands (always if neither). `seconds` and
-- `strength` are the effect's usual ones if left out; Burn, Poison and Bleed go by its attack.
export type AttackStatus = {
	effect: StatusEffects.Effect,
	chance: number?,
	every: number?,
	seconds: number?,
	strength: number?,
}

-- A special the enemy uses every `cooldown` seconds while it fights (not while it can't act or is
-- Sealed), the first one `cooldown` seconds in: the screen flashes, and it gives each effect to the
-- hero with the most energy ("MostEnergy") or to every living hero ("Team").
export type Special = {
	cooldown: number,
	statuses: {
		{
			effect: StatusEffects.Effect,
			to: "MostEnergy" | "Team",
			seconds: number?,
			strength: number?,
		}
	},
}

export type EnemyDefinition = {
	name: string,
	stats: BattleTypes.FighterStats,
	-- Who wins against whom in battle (see Origins). The Infinite enemies below have none yet: the
	-- owner sorted the villain sheets, not these, and origins don't count in Infinite anyway.
	origin: Origins.Origin?,
	color: Color3,
	-- Bosses get the big HP bar at the top of the screen and a cut-in when they arrive.
	boss: boolean?,
	-- docs/STATUS_EFFECTS_REVIEW.md, "Enemies". The chances, how often and the numbers are Claude's
	-- proposals, for the balance pass to tune.
	attackStatus: AttackStatus?,
	special: Special?,
}

local EnemyDefinitions: { [string]: EnemyDefinition } = {
	-- The boss of every 10th wave (BattleConfig.BOSS_EVERY). Shoots green energy blasts from far away.
	Demise = {
		name = "Demise",
		color = Color3.fromRGB(60, 140, 70),
		boss = true,
		-- It locks the hero closest to an ultimate, then shakes the whole team (no energy and 25% less
		-- damage for 4 s).
		special = {
			cooldown = 10,
			statuses = {
				{ effect = "Seal", to = "MostEnergy" },
				{ effect = "Despair", to = "Team", seconds = 4 },
			},
		},
		stats = {
			maxHp = 4200,
			attack = 60,
			attackInterval = 1.6,
			range = 28,
			moveSpeed = 7,
			critChance = 0.1,
		},
	},
	Thug = {
		name = "Thug",
		color = Color3.fromRGB(110, 140, 90),
		-- A knife: a quarter of its attacks make the hero Bleed.
		attackStatus = { effect = "Bleed", chance = 0.25 },
		stats = {
			maxHp = 260,
			attack = 28,
			attackInterval = 1.2,
			range = 5,
			moveSpeed = 12,
			critChance = 0.05,
		},
	},
	Drone = {
		name = "Drone",
		color = Color3.fromRGB(150, 150, 175),
		-- Every 4th shot flashes: the hero misses 30% of their attacks for 3 s.
		attackStatus = { effect = "Blind", every = 4, seconds = 3, strength = 0.3 },
		stats = {
			maxHp = 170,
			attack = 24,
			attackInterval = 1.5,
			range = 30,
			moveSpeed = 14,
			critChance = 0.05,
		},
	},
	Brute = {
		name = "Brute",
		color = Color3.fromRGB(150, 85, 60),
		-- Its hits crack armor: the hero takes 20% more damage for 5 s.
		attackStatus = { effect = "ArmorBreak" },
		stats = {
			maxHp = 750,
			attack = 52,
			attackInterval = 1.8,
			range = 6,
			moveSpeed = 9,
			critChance = 0.05,
		},
	},
}

return EnemyDefinitions
