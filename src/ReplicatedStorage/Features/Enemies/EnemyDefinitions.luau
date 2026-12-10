--!strict
-- Every enemy type, by id. Stats are for wave 1; Waves.statScale makes them stronger on later waves.
-- Enemies with art in Sprites/SpriteSheets (same id) are drawn from it; the others are placeholder
-- blocks in `color` until villain art exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)

export type EnemyDefinition = {
	name: string,
	stats: BattleTypes.FighterStats,
	-- Who wins against whom in battle (see Origins). The Infinite enemies below have none yet: the
	-- owner sorted the villain sheets, not these, and origins don't count in Infinite anyway.
	origin: Origins.Origin?,
	color: Color3,
	-- Bosses get the big HP bar at the top of the screen and a cut-in when they arrive.
	boss: boolean?,
}

local EnemyDefinitions: { [string]: EnemyDefinition } = {
	-- The boss of every 10th wave (BattleConfig.BOSS_EVERY). Shoots green energy blasts from far away.
	Demise = {
		name = "Demise",
		color = Color3.fromRGB(60, 140, 70),
		boss = true,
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
