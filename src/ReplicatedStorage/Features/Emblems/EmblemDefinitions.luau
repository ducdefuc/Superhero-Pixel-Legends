--!strict
-- The emblems (the plan's crests): each hero wears one, rolled for with emblem tokens in Heroes >
-- UPGRADE > EMBLEMS (EmblemConfig has the odds). An emblem's stats are fixed: it has no grade.
--
-- The art is src/assets/Emblems/Emblems_batch_1.png, cut into one atlas by tools/sprites
-- (SpriteSheets.emblems, in the sheet's order). The stats are the owner's reference sheet
-- (2026-12-10), each emblem given the reference emblem of its rarity whose stats fit its theme:
-- speed is ATK SPEED, defense is DEFENSE (damage cut) and special is SPECIAL (ultimate damage).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)

export type Rarity = "Rare" | "Epic" | "Legendary" | "Mythic" | "Divine"

export type EmblemDefinition = {
	name: string,
	rarity: Rarity,
	-- The stats it raises, in GearTypes.Stat's units (0.1 is +10%; critChance in points).
	stats: { [GearTypes.Stat]: number },
}

local EmblemDefinitions: { [string]: EmblemDefinition } = {
	-- Rare
	SpiderMan = { name = "SPIDER-MAN", rarity = "Rare", stats = { attackSpeed = 0.08 } },
	CaptainAmerica = { name = "CAPTAIN AMERICA", rarity = "Rare", stats = { maxHp = 0.15 } },
	IronMan = { name = "IRON MAN", rarity = "Rare", stats = { attack = 0.1 } },
	-- Epic
	Thor = { name = "THOR", rarity = "Epic", stats = { special = 0.2, energyGain = 0.15 } },
	Shield = { name = "S.H.I.E.L.D.", rarity = "Epic", stats = { critChance = 0.08, dodge = 0.05 } },
	Hydra = { name = "HYDRA", rarity = "Epic", stats = { attackSpeed = 0.15, attack = 0.1 } },
	-- Legendary
	FantasticFour = { name = "FANTASTIC FOUR", rarity = "Legendary", stats = { maxHp = 0.3, damageReduction = 0.1 } },
	Thanos = { name = "THANOS", rarity = "Legendary", stats = { attack = 0.25, damageReduction = 0.12 } },
	Thunderbolts = { name = "THUNDERBOLTS", rarity = "Legendary", stats = { attack = 0.2, lifesteal = 0.04 } },
	-- Mythic
	Guardians = {
		name = "GUARDIANS OF THE GALAXY",
		rarity = "Mythic",
		stats = { attack = 0.3, attackSpeed = 0.25, dodge = 0.1 },
	},
	DoomsTeam = {
		name = "DOOM'S TEAM",
		rarity = "Mythic",
		stats = { special = 0.4, energyGain = 0.3, critChance = 0.12 },
	},
	Brotherhood = {
		name = "BROTHERHOOD",
		rarity = "Mythic",
		stats = { maxHp = 0.45, damageReduction = 0.15, lifesteal = 0.05 },
	},
	-- Divine
	XMen = {
		name = "X-MEN",
		rarity = "Divine",
		stats = {
			maxHp = 0.3,
			attack = 0.25,
			special = 0.25,
			damageReduction = 0.15,
			attackSpeed = 0.15,
			energyGain = 0.2,
		},
	},
	Avengers = {
		name = "AVENGERS",
		rarity = "Divine",
		stats = {
			maxHp = 0.4,
			attack = 0.2,
			special = 0.2,
			damageReduction = 0.25,
			attackSpeed = 0.1,
			energyGain = 0.25,
		},
	},
}

return EmblemDefinitions
