--!strict
-- Every hero in the game, by id. The id is also the hero's key in Sprites/SpriteSheets, which holds
-- its art. A hero's rarity decides how often summoning gives it (SummonOdds).
--
-- Heroes are being redrawn one class at a time (src/assets/<class>/). Rock Hero replaced the old
-- Shield Hero block, the redrawn Shield Hero the Spider Hero block, and Symbiote Vigilante the Iron
-- Hero block, the last of the placeholder heroes. Every Tank sheet is in now. Players get heroes
-- from summons (a new player's first team is the best four of their free recruits).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)

export type Rarity = "Rare" | "Epic" | "Legendary" | "Mythic"
-- The four classes, after the art folders. What Support heroes do (heals, buffs) gets designed
-- when the first one arrives.
export type Role = "Tank" | "Fighter" | "Range" | "Support"
-- How the hero's attack effect shows: "Projectile" flies from the hero to the target and the hit
-- lands when it arrives; "Impact" bursts on the target when the hit lands.
export type AttackEffect = "Projectile" | "Impact"

-- What an ultimate does when it hits (BattleSim carries it out). ShieldWall, WebTrap, Unibeam,
-- ThunderStorm and ArrowRain have no hero right now; they stay for new heroes to use.
-- ShieldWall: the whole team takes damageTaken times the damage for seconds.
-- ReactorBarrier: the same as ShieldWall (the client shows the hero's reactor flaring and an energy
-- dome popping up over every hero).
-- RageSmash: hits every enemy within reach of the front enemy.
-- BoulderCrash: hits every enemy within reach of the front enemy, and they're stunned (can't move
-- or attack) for seconds.
-- ShieldCharge: the same as BoulderCrash (the client shows the hero charging into them and
-- knocking them back).
-- SeismicSlam: the same as BoulderCrash (the client shows the hero leaping onto them and slamming
-- the ground, an energy pillar erupting under him).
-- TendrilEruption: hits every enemy on the screen, even ones still walking in, and they're stunned
-- for seconds (the client shows spikes racing along the ground from the hero and tendrils bursting
-- up under every enemy, while he stays in his place).
-- WebTrap: every enemy is stuck (can't move or attack) for seconds.
-- Unibeam: one big hit on the enemy with the most HP.
-- FeralLunge: the same as Unibeam (the client shows the hero leaping at that enemy and carving an X
-- into it).
-- TitaniumHaymaker: the same as Unibeam (the client shows the hero charging shoulder-first at that
-- enemy and landing one huge punch).
-- QuantumQuake: no damage; every enemy on the screen, even ones still walking in, is stunned for
-- seconds (the client shows the hero growing giant and stomping, and a shockwave rolling along the
-- ground through every enemy).
-- ThunderStorm: hits every enemy.
-- GemCataclysm: the same as ThunderStorm (the client shows six gems lighting up around the hero's
-- raised fist, then a rainbow blast over the enemies).
-- ThornLash: one big hit on the enemy furthest back in the line, and it's stunned for seconds (the
-- client shows the hero's arm lashing out across the screen to it).
-- ArrowRain: hits random enemies, hits times.
-- Ultimates only touch enemies that have walked to their place in the line (see BattleConfig),
-- except TendrilEruption and QuantumQuake.
export type UltimateKind =
	"ShieldWall"
	| "RageSmash"
	| "BoulderCrash"
	| "ShieldCharge"
	| "TendrilEruption"
	| "FeralLunge"
	| "QuantumQuake"
	| "TitaniumHaymaker"
	| "GemCataclysm"
	| "ReactorBarrier"
	| "SeismicSlam"
	| "ThornLash"
	| "WebTrap"
	| "Unibeam"
	| "ThunderStorm"
	| "ArrowRain"

export type Ultimate = {
	name: string,
	kind: UltimateKind,
	-- Damage of each hit, as a multiple of the hero's attack. 0 for ultimates that don't hit.
	power: number,
	seconds: number?,
	damageTaken: number?,
	reach: number?,
	hits: number?,
}

export type HeroDefinition = {
	name: string,
	rarity: Rarity,
	role: Role,
	stats: BattleTypes.FighterStats,
	attackEffect: AttackEffect,
	-- Fired from the hero's card when its energy is full.
	ultimate: Ultimate,
	-- The ultimate cut-in's color; for a hero without art yet also the block's and its projectile's.
	color: Color3,
}

local HeroDefinitions: { [string]: HeroDefinition } = {
	AngryHero = {
		name = "Angry Hero",
		rarity = "Legendary",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Rage Smash", kind = "RageSmash", power = 5, reach = 20 },
		color = Color3.fromRGB(110, 200, 60),
		stats = {
			maxHp = 1600,
			attack = 60,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 10,
			critChance = 0.1,
		},
	},
	-- Tougher and slower than Angry Hero. His ultimate is the team's crowd control: it hurts the
	-- enemies at the front and holds them still for a moment.
	RockHero = {
		name = "Rock Hero",
		rarity = "Epic",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Boulder Crash", kind = "BoulderCrash", power = 3, reach = 20, seconds = 2 },
		color = Color3.fromRGB(235, 130, 40),
		stats = {
			maxHp = 1800,
			attack = 50,
			attackInterval = 1.4,
			range = 6,
			moveSpeed = 9,
			critChance = 0.05,
		},
	},
	-- Quicker than the other two tanks. His ultimate hits harder than Boulder Crash but stuns for
	-- less.
	ShieldHero = {
		name = "Shield Hero",
		rarity = "Legendary",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Shield Charge", kind = "ShieldCharge", power = 4, reach = 20, seconds = 1.5 },
		color = Color3.fromRGB(40, 90, 200),
		stats = {
			maxHp = 1700,
			attack = 50,
			attackInterval = 1.2,
			range = 6,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- Stays in his place for his ultimate, which reaches every enemy on the screen (the other
	-- tanks' ultimates only hit the enemies at the front).
	SymbioteVigilante = {
		name = "Symbiote Vigilante",
		rarity = "Epic",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Tendril Eruption", kind = "TendrilEruption", power = 3.5, seconds = 2 },
		color = Color3.fromRGB(90, 100, 170),
		stats = {
			maxHp = 1750,
			attack = 55,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 10,
			critChance = 0.1,
		},
	},
	-- The fastest attacker of the tanks, with less HP. His ultimate is the team's boss killer: one
	-- huge hit on the enemy with the most HP, like the old Iron Hero's Unibeam.
	ClawMutant = {
		name = "Claw Mutant",
		rarity = "Legendary",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Feral Lunge", kind = "FeralLunge", power = 15 },
		color = Color3.fromRGB(245, 190, 30),
		stats = {
			maxHp = 1500,
			attack = 60,
			attackInterval = 1.0,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- Small and quick for a tank. His ultimate does no damage: it's crowd control for the whole
	-- screen, holding every enemy still for longer than the other tanks' stuns.
	InsectMan = {
		name = "Insect Man",
		rarity = "Epic",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Quantum Quake", kind = "QuantumQuake", power = 0, seconds = 2.5 },
		color = Color3.fromRGB(200, 40, 50),
		stats = {
			maxHp = 1650,
			attack = 55,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.1,
		},
	},
	-- The biggest and slowest of the tanks, with the most HP. His ultimate is a boss killer like
	-- Claw Mutant's: one huge punch on the enemy with the most HP.
	SteelMutant = {
		name = "Steel Mutant",
		rarity = "Legendary",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Titanium Haymaker", kind = "TitaniumHaymaker", power = 15 },
		color = Color3.fromRGB(150, 165, 190),
		stats = {
			maxHp = 1900,
			attack = 58,
			attackInterval = 1.5,
			range = 6,
			moveSpeed = 9,
			critChance = 0.1,
		},
	},
	-- Hits hard and slowly. His ultimate hits every enemy in the line, harder than Tendril Eruption
	-- but without a stun.
	GauntletTitan = {
		name = "Gauntlet Titan",
		rarity = "Legendary",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Gem Cataclysm", kind = "GemCataclysm", power = 4 },
		color = Color3.fromRGB(150, 80, 210),
		stats = {
			maxHp = 1850,
			attack = 62,
			attackInterval = 1.4,
			range = 6,
			moveSpeed = 9,
			critChance = 0.1,
		},
	},
	-- The toughest and slowest tank. His ultimate is the only one that protects the team: every hero
	-- takes half damage for a while.
	GiantBuster = {
		name = "Giant Buster",
		rarity = "Legendary",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Reactor Barrier", kind = "ReactorBarrier", power = 0, seconds = 5, damageTaken = 0.5 },
		color = Color3.fromRGB(220, 50, 40),
		stats = {
			maxHp = 2000,
			attack = 50,
			attackInterval = 1.5,
			range = 6,
			moveSpeed = 8,
			critChance = 0.05,
		},
	},
	-- The tank with a gun: he shoots from his place instead of dashing in. His ultimate reaches
	-- further back than the other front-smashing tanks' (reach 30 against 20) but stuns for less.
	StoneGiant = {
		name = "Stone Giant",
		rarity = "Epic",
		role = "Tank",
		attackEffect = "Projectile",
		ultimate = { name = "Seismic Slam", kind = "SeismicSlam", power = 3, reach = 30, seconds = 1.5 },
		color = Color3.fromRGB(80, 170, 255),
		stats = {
			maxHp = 1700,
			attack = 52,
			attackInterval = 1.3,
			range = 30,
			moveSpeed = 9,
			critChance = 0.1,
		},
	},
	-- His ultimate goes for the back of the enemies' line, which the other tanks' leaps and smashes
	-- don't reach: one big hit on the enemy furthest back, which is stunned too.
	TrunkKing = {
		name = "Trunk King",
		rarity = "Epic",
		role = "Tank",
		attackEffect = "Impact",
		ultimate = { name = "Thorn Lash", kind = "ThornLash", power = 8, seconds = 2 },
		color = Color3.fromRGB(160, 105, 50),
		stats = {
			maxHp = 1800,
			attack = 54,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.1,
		},
	},
}

return HeroDefinitions
