--!strict
-- Every hero in the game, by id. The id is also the hero's key in Sprites/SpriteSheets, which holds
-- its art. A hero's rarity decides how often summoning gives it (SummonOdds).
--
-- The owner's final roster of 88 heroes is in src/assets/Heroes/<class>/<rarity>/ (2026-12-12), and
-- each hero's rarity, class and origin here follow it. Heroes taken out of the game wait in
-- HeroVault. Players get heroes from summons (a new player's first team is the best four of their
-- free recruits).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

-- Worst to best, as the owner sorted the heroes (2026-12-10). Secret and Divine are above Mythic.
export type Rarity = "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret" | "Divine"
-- The four classes, after the art folders. Supports stand behind the line and help the team with
-- their ultimates (heals, shields, a damage boost, a revive), or hold the enemies up.
export type Role = "Tank" | "Fighter" | "Range" | "Support"
-- How the hero's attack effect shows: "Projectile" flies from the hero to the target and the hit
-- lands when it arrives; "Impact" bursts on the target when the hit lands.
export type AttackEffect = "Projectile" | "Impact"

-- What an ultimate does when it hits (BattleSim carries it out). ShieldWall, WebTrap, Unibeam
-- and ArrowRain have no hero right now; they stay for new heroes to use.
-- ShieldWall: the whole team takes damageTaken times the damage for seconds.
-- ReactorBarrier: the same as ShieldWall (the client shows the hero's reactor flaring and an energy
-- dome popping up over every hero).
-- RageSmash: hits every enemy within reach of the front enemy.
-- BoulderCrash: hits every enemy within reach of the front enemy, and they're stunned (can't move
-- or attack) for seconds (Rock Hero's has none: it flattens them, in its statuses).
-- ShieldCharge: the same as BoulderCrash (the client shows the hero charging into them and
-- knocking them back).
-- SeismicSlam: the same as BoulderCrash (the client shows the hero leaping onto them and slamming
-- the ground, an energy pillar erupting under him). Stone Giant's has no seconds: it slows them.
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
-- ThunderStorm: hits every enemy on the screen, even ones still walking in (the client shows a
-- storm cloud rolling over them and lightning striking each).
-- GemCataclysm: the same as ThunderStorm (the client shows six gems lighting up around the hero's
-- raised fist, then a rainbow blast over the enemies).
-- ThornLash: one big hit on the enemy furthest back in the line, and it's stunned for seconds (the
-- client shows the hero's arm lashing out across the screen to it).
-- ArrowRain: hits random enemies, hits times.
-- The Fighters' ultimates. Each lists its enemies front to back, and the client shows its hits
-- one by one as its animation reaches them (see Client/Battle/FighterScene):
-- ShockChain: hits every enemy, and they're stunned for seconds (lightning jumping along the line).
-- WebBarrage: the same as ShockChain (web shots, and each enemy is stuck under a web).
-- SpearStorm: hits times on the enemy at the front; if it falls, the rest go to the next one.
-- UnseenFrenzy: the same on the enemy with the most HP.
-- Reaping: hits times, each on the enemy with the least HP left at that moment.
-- BoundingFury, ApeSpirit and BinaryBeam: hit every enemy (the same as GemCataclysm).
-- MachBlitz: hits every enemy, hits times over (one run through the line each time).
-- KatanaCyclone: hits every enemy, then the hero gets heal times his max HP back.
-- KineticBurst: hits every enemy, and every other living hero gets energy (the hero dashes up to
-- each enemy in turn and claws it).
-- ArmShockwave: hits the front enemy, and every enemy behind it for splash times attack.
-- Ricochet: hits times, along the line front to back and back again.
-- TenRings: hits times, at each enemy in turn front to back, then from the front again.
-- DaggerVolley: the same as ArrowRain.
-- RootSnare: the same as BoulderCrash.
-- The Supports' ultimates, shown the same way:
-- Mirage: no damage; for seconds every hero has a decoy beside him, and an enemy attack that misses
-- hits the decoy. What makes them miss is the Blind in its statuses.
-- ForceBubbles: no damage; every living hero gets a force bubble that soaks up absorb times their
-- max HP of damage, until it's used up or seconds run out.
-- ElasticWall: the same as ShieldWall (the hero stretches into a wall; a brace in front of every hero).
-- FieldOrders: no damage; for seconds the heroes attack attackSpeed times as fast, and every other
-- living hero gets energy.
-- EmpathicBloom: every living hero gets heal times their max HP back.
-- TimeLoop: the same, and every fallen hero comes back to life in his place with that much HP.
-- PulseOverdrive: the heroes deal damageDealt times the damage for seconds.
-- RadiantAegis: PulseOverdrive and ShieldWall at once: for seconds the heroes deal damageDealt
-- times the damage and take damageTaken times the damage (a halo in the sky shines light down on
-- every hero).
-- The Range heroes' ultimates, shown the same way:
-- ExplosiveArrow: the same as ArmShockwave (an arrow bursting on the front enemy).
-- FullArsenal: the same as MachBlitz (bullets and missiles sweeping the line).
-- TimeRift: the same as TendrilEruption (rifts opening under every enemy on the screen), with
-- Time stop as its hold.
-- EmeraldHex, OpticBlast and WingStorm: the same as GemCataclysm.
-- FireTornado: the same as TenRings (a fire tornado sweeping the line).
-- TwinBlasters: the same as SpearStorm.
-- PumpkinBombs and ThunderSquall: the same as ArrowRain.
-- BladeField: the same as ThunderStorm (blades bursting up under every enemy on the screen).
-- AnnihilationRay: the same as Unibeam.
-- PulseBarrage: the same as UnseenFrenzy.
-- MindLock: the same as ShockChain (every enemy's mind held still).
-- IronSphere: the same as BoulderCrash (a ball of scrap metal crushing the front enemies).
-- CubeSurge: the same as Reaping.
-- ChaosPortal: the same as TendrilEruption (a huge portal tears open over the enemies and strikes
-- every one on the screen).
-- GrenadeBarrage: the same as RageSmash.
-- Ultimates only touch enemies that have walked to their place in the line (see BattleConfig),
-- except TendrilEruption, QuantumQuake, ThunderStorm, TimeRift, ChaosPortal and BladeField.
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
	| "ShockChain"
	| "SpearStorm"
	| "BoundingFury"
	| "ArmShockwave"
	| "Ricochet"
	| "DaggerVolley"
	| "KatanaCyclone"
	| "Reaping"
	| "UnseenFrenzy"
	| "ApeSpirit"
	| "KineticBurst"
	| "TenRings"
	| "MachBlitz"
	| "WebBarrage"
	| "BinaryBeam"
	| "RootSnare"
	| "Mirage"
	| "ForceBubbles"
	| "RadiantAegis"
	| "ElasticWall"
	| "FieldOrders"
	| "EmpathicBloom"
	| "TimeLoop"
	| "PulseOverdrive"
	| "ExplosiveArrow"
	| "FullArsenal"
	| "TimeRift"
	| "EmeraldHex"
	| "FireTornado"
	| "TwinBlasters"
	| "PumpkinBombs"
	| "BladeField"
	| "OpticBlast"
	| "AnnihilationRay"
	| "PulseBarrage"
	| "MindLock"
	| "IronSphere"
	| "CubeSurge"
	| "ChaosPortal"
	| "GrenadeBarrage"
	| "ThunderSquall"
	| "WingStorm"
	| "WebTrap"
	| "Unibeam"
	| "ThunderStorm"
	| "ArrowRain"

-- A status effect an ultimate gives (see StatusEffects), on top of what its kind does. `to` says who
-- gets it:
--   "Hit": every enemy the ultimate hits, as each hit lands.
--   "FirstHit": the first enemy it hits (the front one, for ArmShockwave); "OtherHits": the rest.
--   "Self": the hero who fired it. "Team": every living hero.
--   "Screen": every enemy on the screen, including the ones still walking in.
-- `seconds` and `strength` are the effect's usual ones if left out. Burn, Poison and Bleed go by the
-- hero's attack. (docs/STATUS_EFFECTS_REVIEW.md has why each hero has its own.)
export type UltimateStatus = {
	effect: StatusEffects.Effect,
	to: "Hit" | "FirstHit" | "OtherHits" | "Self" | "Team" | "Screen",
	seconds: number?,
	strength: number?,
}

export type Ultimate = {
	name: string,
	kind: UltimateKind,
	-- Damage of each hit, as a multiple of the hero's attack. 0 for ultimates that don't hit.
	power: number,
	seconds: number?,
	damageTaken: number?,
	reach: number?,
	hits: number?,
	-- KatanaCyclone, EmpathicBloom, TimeLoop: the share of their max HP the heroes get back.
	heal: number?,
	-- KineticBurst, FieldOrders: energy every other living hero gets.
	energy: number?,
	-- PulseOverdrive, RadiantAegis: the heroes' damage is multiplied by this while it lasts.
	damageDealt: number?,
	-- ForceBubbles: how much damage each hero's bubble soaks, as a share of their max HP.
	absorb: number?,
	-- FieldOrders: how much faster the heroes attack while it lasts.
	attackSpeed: number?,
	-- ArmShockwave, ExplosiveArrow: damage to the enemies behind the front one, as a multiple of attack.
	splash: number?,
	-- The kinds that stun (BoulderCrash, ShockChain, TimeRift...): what holds the enemies they reach
	-- for `seconds`. Stun if left out; Conqueror's Time Rift stops time instead. A stun kind with no
	-- `seconds` doesn't hold anyone.
	hold: StatusEffects.Effect?,
	statuses: { UltimateStatus }?,
}

export type HeroDefinition = {
	name: string,
	rarity: Rarity,
	role: Role,
	-- Who wins against whom in battle (see Origins), as the owner sorted the heroes.
	origin: Origins.Origin,
	stats: BattleTypes.FighterStats,
	attackEffect: AttackEffect,
	-- A speedster leaves a trail of afterimages when it dashes. The owner says which heroes are
	-- speedsters (Speedy Silver, 2026-12-11).
	speedster: boolean?,
	-- Fired from the hero's card when its energy is full.
	ultimate: Ultimate,
	-- What the hero does by itself in every battle (Passives; the server runs it). Each hero gets its
	-- own with its kit batch (docs/KIT_PLAN.md, docs/HERO_KITS.md).
	passive: Passives.Passive?,
	-- The ultimate cut-in's color; for a hero without art yet also the block's and its projectile's.
	color: Color3,
}

local HeroDefinitions: { [string]: HeroDefinition } = {
	AngryHero = {
		name = "Angry Hero",
		rarity = "Mythic",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Rage Smash",
			kind = "RageSmash",
			power = 5,
			reach = 20,
			statuses = { { effect = "Taunt", to = "Self" } },
		},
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
		rarity = "Legendary",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Boulder Crash",
			kind = "BoulderCrash",
			power = 3,
			reach = 20,
			statuses = { { effect = "Flattened", to = "Hit" } },
		},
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
		rarity = "Epic",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Shield Charge",
			kind = "ShieldCharge",
			power = 4,
			reach = 20,
			seconds = 1.5,
			statuses = { { effect = "Guard", to = "Self" } },
		},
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
		rarity = "Legendary",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Tendril Eruption",
			kind = "TendrilEruption",
			power = 3,
			seconds = 1.5,
			statuses = { { effect = "Poison", to = "Hit" } },
		},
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
	-- A Fighter since 2026-12-12 (owner); his stats are still a tank's (the fastest attacker of the
	-- tanks, with less HP) until the heroes' kits are redone. His ultimate is the team's boss killer: one
	-- huge hit on the enemy with the most HP, like the old Iron Hero's Unibeam.
	ClawMutant = {
		name = "Claw Mutant",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Feral Lunge",
			kind = "FeralLunge",
			power = 15,
			statuses = { { effect = "Bleed", to = "Hit", strength = 0.16 }, { effect = "Regen", to = "Self" } },
		},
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
		origin = "Tech",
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
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Titanium Haymaker",
			kind = "TitaniumHaymaker",
			power = 15,
			statuses = { { effect = "ArmorBreak", to = "Hit" } },
		},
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
		rarity = "Divine",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Gem Cataclysm",
			kind = "GemCataclysm",
			power = 4,
			statuses = { { effect = "Despair", to = "Hit" } },
		},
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
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = {
			name = "Reactor Barrier",
			kind = "ReactorBarrier",
			power = 0,
			seconds = 5,
			damageTaken = 0.5,
			statuses = { { effect = "Taunt", to = "Self" } },
		},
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
	-- A rock giant with a club. His ultimate reaches further back than the other front-smashing
	-- tanks' (reach 30 against 20) but stuns for less.
	StoneGiant = {
		name = "Stone Giant",
		rarity = "Legendary",
		role = "Tank",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Seismic Slam",
			kind = "SeismicSlam",
			power = 3,
			reach = 30,
			statuses = { { effect = "Slow", to = "Hit" } },
		},
		color = Color3.fromRGB(80, 170, 255),
		stats = {
			maxHp = 1700,
			attack = 52,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.1,
		},
	},
	-- Quick with her batons. Her ultimate is crowd control for the whole line: it hurts every enemy a
	-- little and stuns them all.
	AgentHero = {
		name = "Agent Hero",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = { name = "Shock Chain", kind = "ShockChain", power = 2.5, seconds = 1.5 },
		color = Color3.fromRGB(40, 170, 255),
		stats = {
			maxHp = 1000,
			attack = 60,
			attackInterval = 0.9,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- Her ultimate is a flurry on the enemy at the front: six spear thrusts, moving on to the next
	-- enemy if that one falls.
	Akoya = {
		name = "Akoya",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Spear Storm",
			kind = "SpearStorm",
			power = 2.2,
			hits = 6,
			statuses = { { effect = "ArmorBreak", to = "Hit" } },
		},
		color = Color3.fromRGB(240, 190, 60),
		stats = {
			maxHp = 1100,
			attack = 70,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- A Tank since 2026-12-12 (owner); his stats and ultimate are still the toughest Fighter's until the
	-- heroes' kits are redone. His ultimate claws every enemy in the line, bounding from one to the next.
	Beasto = {
		name = "Beasto",
		rarity = "Rare",
		role = "Tank",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Bounding Fury",
			kind = "BoundingFury",
			power = 3.5,
			statuses = { { effect = "Might", to = "Self" } },
		},
		color = Color3.fromRGB(40, 90, 230),
		stats = {
			maxHp = 1250,
			attack = 70,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- His ultimate is one huge punch on the enemy at the front, and its shockwave hurts every enemy
	-- behind it for less.
	ColdSoldier = {
		name = "Cold Soldier",
		rarity = "Epic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Iron Arm Shockwave",
			kind = "ArmShockwave",
			power = 7,
			splash = 2,
			statuses = { { effect = "Freeze", to = "FirstHit" }, { effect = "Slow", to = "OtherHits" } },
		},
		color = Color3.fromRGB(170, 190, 210),
		stats = {
			maxHp = 1100,
			attack = 62,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- His ultimate throws his baton, which bounces back and forth along the enemies' line.
	DareDemon = {
		name = "Dare Demon",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Billy Club Ricochet",
			kind = "Ricochet",
			power = 2,
			hits = 6,
			statuses = { { effect = "Blind", to = "Hit" } },
		},
		color = Color3.fromRGB(200, 20, 40),
		stats = {
			maxHp = 1000,
			attack = 60,
			attackInterval = 0.9,
			range = 6,
			moveSpeed = 13,
			critChance = 0.15,
		},
	},
	-- His ultimate throws eight blades at random enemies.
	DeathMonger = {
		name = "Death Monger",
		rarity = "Epic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Blade Volley",
			kind = "DaggerVolley",
			power = 2,
			hits = 8,
			statuses = { { effect = "Bleed", to = "Hit" } },
		},
		color = Color3.fromRGB(240, 180, 40),
		stats = {
			maxHp = 1200,
			attack = 78,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	-- His ultimate spins through every enemy in the line, and then he heals himself: the only
	-- ultimate that heals.
	Deathpool = {
		name = "Deathpool",
		rarity = "Epic",
		role = "Fighter",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Katana Cyclone",
			kind = "KatanaCyclone",
			power = 3,
			heal = 0.3,
			statuses = { { effect = "Undying", to = "Self" } },
		},
		color = Color3.fromRGB(210, 30, 40),
		stats = {
			maxHp = 1250,
			attack = 76,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	-- Hits hardest of the Fighters. His ultimate finishes enemies off: four swords, each on the enemy
	-- with the least HP left.
	GodKiller = {
		name = "God Killer",
		rarity = "Secret",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Necrosword Reaping",
			kind = "Reaping",
			power = 4,
			hits = 4,
			statuses = { { effect = "Moonless", to = "Hit" } },
		},
		color = Color3.fromRGB(130, 90, 180),
		stats = {
			maxHp = 1150,
			attack = 84,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	-- A Tank since 2026-12-12 (owner), with a Fighter's stats and ultimate until the heroes' kits are
	-- redone. His ultimate goes for the enemy with the most HP: five slashes on it, out of nowhere, while he
	-- fades out of sight.
	InvisibleWarrior = {
		name = "Invisible Warrior",
		rarity = "Rare",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Unseen Frenzy",
			kind = "UnseenFrenzy",
			power = 3,
			hits = 5,
			statuses = { { effect = "Blind", to = "Hit" } },
		},
		color = Color3.fromRGB(220, 60, 40),
		stats = {
			maxHp = 1200,
			attack = 74,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- Slow and heavy. A Tank since 2026-12-12 (owner), with a Fighter's stats and ultimate until the
	-- heroes' kits are redone. His ultimate hits every enemy in the line.
	Mpaku = {
		name = "Mpaku",
		rarity = "Rare",
		role = "Tank",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Great Ape Spirit",
			kind = "ApeSpirit",
			power = 4,
			statuses = { { effect = "Weaken", to = "Hit" } },
		},
		color = Color3.fromRGB(150, 190, 230),
		stats = {
			maxHp = 1250,
			attack = 72,
			attackInterval = 1.2,
			range = 6,
			moveSpeed = 10,
			critChance = 0.1,
		},
	},
	-- His ultimate claws every enemy, one after another, and gives every other hero some energy, so
	-- their ultimates come sooner.
	PantherHero = {
		name = "Panther Hero",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Kinetic Burst",
			kind = "KineticBurst",
			power = 3.5,
			energy = 20,
			statuses = { { effect = "Reflect", to = "Self" } },
		},
		color = Color3.fromRGB(150, 70, 255),
		stats = {
			maxHp = 1250,
			attack = 78,
			attackInterval = 1,
			range = 6,
			moveSpeed = 13,
			critChance = 0.2,
		},
	},
	-- His ultimate fires ten rings, one at each enemy in turn from the front.
	RingHero = {
		name = "Ring Hero",
		rarity = "Mythic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Ten Rings",
			kind = "TenRings",
			power = 1.3,
			hits = 10,
			statuses = { { effect = "Slow", to = "Hit" } },
		},
		color = Color3.fromRGB(255, 150, 30),
		stats = {
			maxHp = 1000,
			attack = 64,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- The fastest hero: weak hits, but many of them. His ultimate runs through the whole line three
	-- times, hitting every enemy each time.
	SpeedySilver = {
		name = "Speedy Silver",
		rarity = "Epic",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		speedster = true,
		ultimate = {
			name = "Mach Blitz",
			kind = "MachBlitz",
			power = 1.6,
			hits = 3,
			statuses = { { effect = "Haste", to = "Self" } },
		},
		color = Color3.fromRGB(60, 170, 255),
		stats = {
			maxHp = 1100,
			attack = 60,
			attackInterval = 0.7,
			range = 6,
			moveSpeed = 16,
			critChance = 0.2,
		},
	},
	-- His ultimate webs every enemy: a little damage, and they're stuck for longer than any other
	-- stun.
	SpiderHero = {
		name = "Spider Hero",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Web Barrage", kind = "WebBarrage", power = 1.5, seconds = 2.5 },
		color = Color3.fromRGB(230, 40, 50),
		stats = {
			maxHp = 950,
			attack = 58,
			attackInterval = 0.9,
			range = 6,
			moveSpeed = 13,
			critChance = 0.15,
		},
	},
	-- The Fighter who shoots: photon blasts from her place. Her ultimate is a beam through every enemy
	-- in the line.
	StarHero = {
		name = "Star Hero",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Binary Beam",
			kind = "BinaryBeam",
			power = 4,
			statuses = { { effect = "Burn", to = "Hit" } },
		},
		color = Color3.fromRGB(255, 200, 40),
		stats = {
			maxHp = 1050,
			attack = 70,
			attackInterval = 1,
			range = 30,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- The strongest Fighter. His storm strikes every enemy on the screen, even ones still walking in.
	ThunderHero = {
		name = "Thunder Hero",
		rarity = "Mythic",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = { name = "Thunder Storm", kind = "ThunderStorm", power = 4 },
		color = Color3.fromRGB(70, 150, 255),
		stats = {
			maxHp = 1400,
			attack = 82,
			attackInterval = 1.2,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- A Tank since 2026-12-12 (owner), with a Fighter's stats until the heroes' kits are redone. His
	-- ultimate holds the enemies at the front in roots.
	Trunk = {
		name = "Trunk",
		rarity = "Rare",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = { name = "Root Snare", kind = "RootSnare", power = 3, reach = 20, seconds = 2.5 },
		color = Color3.fromRGB(130, 160, 60),
		stats = {
			maxHp = 1150,
			attack = 58,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 10,
			critChance = 0.1,
		},
	},
	-- The Supports (src/assets/Support/). Their stats and rarities are placeholders.
	-- Conjures illusions of the team that enemy attacks hit instead.
	DeceptiveGod = {
		name = "Deceptive God",
		rarity = "Legendary",
		role = "Support",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Trickster's Mirage",
			kind = "Mirage",
			power = 0,
			seconds = 5,
			statuses = { { effect = "Blind", to = "Screen", seconds = 5, strength = 0.4 } },
		},
		color = Color3.fromRGB(60, 170, 60),
		stats = {
			maxHp = 950,
			attack = 62,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- The team healer.
	EmpathyAlien = {
		name = "Empathy Alien",
		rarity = "Epic",
		role = "Support",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Empathic Bloom",
			kind = "EmpathicBloom",
			power = 0,
			heal = 0.18,
			statuses = { { effect = "Regen", to = "Team" } },
		},
		color = Color3.fromRGB(90, 200, 90),
		stats = {
			maxHp = 850,
			attack = 48,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- Puts a force bubble around every hero.
	InvisibleHero = {
		name = "Invisible Hero",
		rarity = "Secret",
		role = "Support",
		origin = "Science",
		attackEffect = "Projectile",
		ultimate = { name = "Force Bubbles", kind = "ForceBubbles", power = 0, seconds = 6, absorb = 0.25 },
		color = Color3.fromRGB(90, 170, 255),
		stats = {
			maxHp = 950,
			attack = 52,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- His orders speed up the team's attacks and charge up their ultimates.
	NicholasFurios = {
		name = "Nicholas Furios",
		rarity = "Rare",
		role = "Support",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Field Orders",
			kind = "FieldOrders",
			power = 0,
			seconds = 6,
			attackSpeed = 1.5,
			energy = 15,
		},
		color = Color3.fromRGB(200, 40, 40),
		stats = {
			maxHp = 1000,
			attack = 58,
			attackInterval = 1.0,
			range = 30,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- Makes the whole team stronger and tougher for a while.
	Oracle = {
		name = "Oracle",
		rarity = "Secret",
		role = "Support",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Radiant Aegis",
			kind = "RadiantAegis",
			power = 0,
			seconds = 6,
			damageDealt = 1.3,
			damageTaken = 0.7,
		},
		color = Color3.fromRGB(255, 200, 40),
		stats = {
			maxHp = 1000,
			attack = 66,
			attackInterval = 1.2,
			range = 30,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Boosts the whole team's damage for a while.
	Shukri = {
		name = "Shukri",
		rarity = "Epic",
		role = "Support",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Pulse Overdrive",
			kind = "PulseOverdrive",
			power = 0,
			seconds = 6,
			damageDealt = 1.5,
		},
		color = Color3.fromRGB(160, 80, 240),
		stats = {
			maxHp = 900,
			attack = 56,
			attackInterval = 1.0,
			range = 30,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- Heals the team and brings fallen heroes back.
	SorcererHero = {
		name = "Sorcerer Hero",
		rarity = "Mythic",
		role = "Support",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = { name = "Time Loop", kind = "TimeLoop", power = 0, heal = 0.25 },
		color = Color3.fromRGB(255, 160, 40),
		stats = {
			maxHp = 950,
			attack = 60,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- The only melee Support: he punches with a stretched arm, and his ultimate shields the team.
	StretchyHero = {
		name = "Stretchy Hero",
		rarity = "Legendary",
		role = "Support",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Elastic Wall",
			kind = "ElasticWall",
			power = 0,
			seconds = 5,
			damageTaken = 0.7,
			statuses = { { effect = "Reflect", to = "Team" } },
		},
		color = Color3.fromRGB(40, 100, 230),
		stats = {
			maxHp = 1100,
			attack = 50,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- The Range heroes (src/assets/Range/). They fire from far back. Their stats and rarities are
	-- placeholders.
	-- An arrow that bursts on the front enemy and rocks the rest of the line.
	ArrowHero = {
		name = "Arrow Hero",
		rarity = "Rare",
		role = "Range",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Explosive Arrow",
			kind = "ExplosiveArrow",
			power = 6,
			splash = 1.5,
			statuses = { { effect = "Burn", to = "Hit" } },
		},
		color = Color3.fromRGB(140, 60, 200),
		stats = {
			maxHp = 760,
			attack = 78,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Empties every gun and missile pod into the line.
	BattleMachine = {
		name = "Battle Machine",
		rarity = "Epic",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Full Arsenal",
			kind = "FullArsenal",
			power = 1.3,
			hits = 3,
			statuses = { { effect = "ArmorBreak", to = "Hit" } },
		},
		color = Color3.fromRGB(110, 110, 120),
		stats = {
			maxHp = 900,
			attack = 72,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Tears rifts in time under every enemy on the screen, freezing them.
	Conqueror = {
		name = "Conqueror",
		rarity = "Mythic",
		role = "Range",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = { name = "Time Rift", kind = "TimeRift", power = 3, seconds = 2, hold = "TimeStop" },
		color = Color3.fromRGB(70, 90, 230),
		stats = {
			maxHp = 850,
			attack = 84,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Green hexfire erupting under the whole line.
	DrDemice = {
		name = "Dr Demice",
		rarity = "Divine",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Emerald Hex",
			kind = "EmeraldHex",
			power = 4,
			statuses = { { effect = "Weaken", to = "Hit" } },
		},
		color = Color3.fromRGB(60, 190, 70),
		stats = {
			maxHp = 880,
			attack = 86,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A fire tornado that sweeps the line again and again.
	FlameHero = {
		name = "Flame Hero",
		rarity = "Legendary",
		role = "Range",
		origin = "Science",
		attackEffect = "Projectile",
		ultimate = {
			name = "Fire Tornado",
			kind = "FireTornado",
			power = 1.8,
			hits = 6,
			statuses = { { effect = "Burn", to = "Hit" } },
		},
		color = Color3.fromRGB(255, 130, 30),
		stats = {
			maxHp = 740,
			attack = 80,
			attackInterval = 1.1,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Both blasters, flat out, into the front enemy.
	GalaxyLord = {
		name = "Galaxy Lord",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Twin Blasters", kind = "TwinBlasters", power = 1.8, hits = 6 },
		color = Color3.fromRGB(60, 150, 255),
		stats = {
			maxHp = 780,
			attack = 74,
			attackInterval = 1.1,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Lobs pumpkin bombs from his glider at random enemies.
	GreenImp = {
		name = "Green Imp",
		rarity = "Legendary",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Pumpkin Bombs",
			kind = "PumpkinBombs",
			power = 2.1,
			hits = 6,
			statuses = { { effect = "Poison", to = "Hit" } },
		},
		color = Color3.fromRGB(130, 170, 50),
		stats = {
			maxHp = 800,
			attack = 76,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Black blades bursting up under every enemy on the screen.
	Hellene = {
		name = "Hellene",
		rarity = "Mythic",
		role = "Range",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Blade Field",
			kind = "BladeField",
			power = 4,
			statuses = { { effect = "Bleed", to = "Hit" } },
		},
		color = Color3.fromRGB(40, 150, 80),
		stats = {
			maxHp = 860,
			attack = 88,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Fires a length of beam from his visor that drives through the whole line.
	LaserEye = {
		name = "Laser Eye",
		rarity = "Legendary",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = { name = "Optic Blast", kind = "OpticBlast", power = 3 },
		color = Color3.fromRGB(230, 40, 60),
		stats = {
			maxHp = 760,
			attack = 76,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- One huge ray at the toughest enemy.
	MadRobot = {
		name = "Mad Robot",
		rarity = "Mythic",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Annihilation Ray", kind = "AnnihilationRay", power = 8 },
		color = Color3.fromRGB(230, 40, 40),
		stats = {
			maxHp = 900,
			attack = 90,
			attackInterval = 1.4,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Flies up and pounds the toughest enemy with repulsor blasts.
	MetalHero = {
		name = "Metal Hero",
		rarity = "Legendary",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Pulse Barrage", kind = "PulseBarrage", power = 3, hits = 5 },
		color = Color3.fromRGB(80, 220, 255),
		stats = {
			maxHp = 880,
			attack = 86,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Holds every enemy's mind still.
	MindProfessor = {
		name = "Mind Professor",
		rarity = "Mythic",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = {
			name = "Mind Lock",
			kind = "MindLock",
			power = 1.5,
			seconds = 2,
			statuses = { { effect = "Despair", to = "Hit" } },
		},
		color = Color3.fromRGB(170, 70, 240),
		stats = {
			maxHp = 720,
			attack = 70,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Pulls scrap into a ball over the front of the line and pins the enemies there with its plates.
	ProfessorMagnet = {
		name = "Professor Magnet",
		rarity = "Secret",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = { name = "Iron Sphere", kind = "IronSphere", power = 4, reach = 20, seconds = 1.5 },
		color = Color3.fromRGB(170, 60, 220),
		stats = {
			maxHp = 900,
			attack = 84,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A glowing cube that picks off the weakest enemies.
	RedSkeleton = {
		name = "Red Skeleton",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Cube Surge", kind = "CubeSurge", power = 3.5, hits = 4 },
		color = Color3.fromRGB(60, 160, 255),
		stats = {
			maxHp = 780,
			attack = 78,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Tears a huge chaos portal open over the enemies, striking and stunning every one on the screen.
	RedWitch = {
		name = "Red Witch",
		rarity = "Secret",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = { name = "Chaos Portal", kind = "ChaosPortal", power = 3, seconds = 2 },
		color = Color3.fromRGB(220, 30, 70),
		stats = {
			maxHp = 820,
			attack = 88,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A spray of grenades over the front of the line.
	RocketVermin = {
		name = "Rocket Vermin",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Grenade Barrage", kind = "GrenadeBarrage", power = 3, reach = 20 },
		color = Color3.fromRGB(255, 140, 40),
		stats = {
			maxHp = 740,
			attack = 74,
			attackInterval = 1.1,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Calls down lightning on random enemies.
	StormMutant = {
		name = "Storm Mutant",
		rarity = "Mythic",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = { name = "Thunder Squall", kind = "ThunderSquall", power = 1.8, hits = 7 },
		color = Color3.fromRGB(200, 220, 255),
		stats = {
			maxHp = 800,
			attack = 78,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A storm of steel feathers over the whole line.
	WingedHero = {
		name = "Winged Hero",
		rarity = "Epic",
		role = "Range",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Wing Storm",
			kind = "WingStorm",
			power = 2.8,
			statuses = { { effect = "Slow", to = "Hit" } },
		},
		color = Color3.fromRGB(220, 60, 60),
		stats = {
			maxHp = 780,
			attack = 74,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- The 35 heroes added with the owner's final roster (2026-12-12). Their ultimates are stand-ins of the
	-- generic kinds (ShieldWall for tanks and supports, Unibeam for fighters, ArrowRain for ranged) and
	-- their stats are their class's average at their rarity, until their kits are made (docs/HERO_KITS.md).
	AmericaMaria = {
		name = "America Maria",
		rarity = "Epic",
		role = "Fighter",
		origin = "Mystic",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 12 },
		color = Color3.fromRGB(70, 150, 230),
		stats = {
			maxHp = 1150,
			attack = 69,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	Athena = {
		name = "Athena",
		rarity = "Divine",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 20 },
		color = Color3.fromRGB(235, 200, 90),
		stats = {
			maxHp = 1300,
			attack = 88,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	AzureMarvel = {
		name = "Azure Marvel",
		rarity = "Divine",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 20 },
		color = Color3.fromRGB(60, 140, 255),
		stats = {
			maxHp = 1300,
			attack = 88,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	BosspinHero = {
		name = "Bosspin",
		rarity = "Epic",
		role = "Tank",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.7 },
		color = Color3.fromRGB(235, 230, 215),
		stats = {
			maxHp = 1700,
			attack = 53,
			attackInterval = 1.2,
			range = 6,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	CondorHero = {
		name = "Condor",
		rarity = "Rare",
		role = "Fighter",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 10 },
		color = Color3.fromRGB(110, 130, 90),
		stats = {
			maxHp = 1050,
			attack = 63,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	CorveGlavius = {
		name = "Corve Glavius",
		rarity = "Epic",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 12 },
		color = Color3.fromRGB(200, 160, 70),
		stats = {
			maxHp = 1150,
			attack = 69,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	CowseyeHero = {
		name = "Cowseye",
		rarity = "Rare",
		role = "Range",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 1.6, hits = 6 },
		color = Color3.fromRGB(60, 60, 90),
		stats = {
			maxHp = 770,
			attack = 76,
			attackInterval = 1.15,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	Crisis = {
		name = "Crisis",
		rarity = "Secret",
		role = "Tank",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.55 },
		color = Color3.fromRGB(60, 90, 220),
		stats = {
			maxHp = 1800,
			attack = 62,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 10,
			critChance = 0.1,
		},
	},
	CrossSkeletonHero = {
		name = "Cross Skeleton",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 10 },
		color = Color3.fromRGB(120, 120, 110),
		stats = {
			maxHp = 1050,
			attack = 63,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	CullObsi = {
		name = "Cull Obsi",
		rarity = "Epic",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.7 },
		color = Color3.fromRGB(150, 130, 70),
		stats = {
			maxHp = 1700,
			attack = 53,
			attackInterval = 1.2,
			range = 6,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	DrSquidHero = {
		name = "Dr Squid",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 14 },
		color = Color3.fromRGB(120, 140, 80),
		stats = {
			maxHp = 1200,
			attack = 68,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	EbonyMao = {
		name = "Ebony Mao",
		rarity = "Legendary",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 2.1, hits = 6 },
		color = Color3.fromRGB(190, 190, 200),
		stats = {
			maxHp = 800,
			attack = 80,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	ElectricHero = {
		name = "Electric",
		rarity = "Legendary",
		role = "Range",
		origin = "Science",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 2.1, hits = 6 },
		color = Color3.fromRGB(250, 220, 60),
		stats = {
			maxHp = 800,
			attack = 80,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	EnigmaHero = {
		name = "Enigma",
		rarity = "Epic",
		role = "Support",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Guardian Field", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.7 },
		color = Color3.fromRGB(90, 170, 90),
		stats = {
			maxHp = 880,
			attack = 52,
			attackInterval = 1.05,
			range = 30,
			moveSpeed = 11,
			critChance = 0.12,
		},
	},
	Gamble = {
		name = "Gamble",
		rarity = "Epic",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 1.9, hits = 6 },
		color = Color3.fromRGB(230, 70, 200),
		stats = {
			maxHp = 840,
			attack = 73,
			attackInterval = 1.25,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	GravelmanHero = {
		name = "Gravelman",
		rarity = "Epic",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.7 },
		color = Color3.fromRGB(210, 180, 110),
		stats = {
			maxHp = 1700,
			attack = 53,
			attackInterval = 1.2,
			range = 6,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	InfinityMadRobot = {
		name = "Infinity Mad Robot",
		rarity = "Divine",
		role = "Fighter",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 20 },
		color = Color3.fromRGB(220, 60, 70),
		stats = {
			maxHp = 1300,
			attack = 88,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	JeanGravy = {
		name = "Jean Gravy",
		rarity = "Mythic",
		role = "Support",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = { name = "Guardian Field", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.6 },
		color = Color3.fromRGB(240, 90, 180),
		stats = {
			maxHp = 970,
			attack = 60,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.12,
		},
	},
	JobMasterHero = {
		name = "Job Master",
		rarity = "Epic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 12 },
		color = Color3.fromRGB(235, 235, 240),
		stats = {
			maxHp = 1150,
			attack = 69,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	JuggTitan = {
		name = "Jugg Titan",
		rarity = "Legendary",
		role = "Tank",
		origin = "Mystic",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.65 },
		color = Color3.fromRGB(170, 50, 40),
		stats = {
			maxHp = 1850,
			attack = 53,
			attackInterval = 1.4,
			range = 6,
			moveSpeed = 9,
			critChance = 0.08,
		},
	},
	Magika = {
		name = "Magika",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Mystic",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 14 },
		color = Color3.fromRGB(80, 200, 255),
		stats = {
			maxHp = 1200,
			attack = 68,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	MetalSurfer = {
		name = "Metal Surfer",
		rarity = "Mythic",
		role = "Range",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 2.4, hits = 6 },
		color = Color3.fromRGB(200, 215, 235),
		stats = {
			maxHp = 850,
			attack = 85,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	MisterPositiveHero = {
		name = "Mister Positive",
		rarity = "Epic",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 12 },
		color = Color3.fromRGB(240, 240, 240),
		stats = {
			maxHp = 1150,
			attack = 69,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	Onslay = {
		name = "Onslay",
		rarity = "Divine",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 3.0, hits = 6 },
		color = Color3.fromRGB(210, 60, 200),
		stats = {
			maxHp = 900,
			attack = 92,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	ProximaNight = {
		name = "Proxima Night",
		rarity = "Epic",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 12 },
		color = Color3.fromRGB(80, 150, 255),
		stats = {
			maxHp = 1150,
			attack = 69,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	Reptile = {
		name = "Reptile",
		rarity = "Rare",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.75 },
		color = Color3.fromRGB(70, 160, 60),
		stats = {
			maxHp = 1200,
			attack = 68,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.12,
		},
	},
	RinoHero = {
		name = "Rino",
		rarity = "Rare",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Hold the Line", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.75 },
		color = Color3.fromRGB(130, 130, 140),
		stats = {
			maxHp = 1200,
			attack = 68,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.12,
		},
	},
	Rowg = {
		name = "Rowg",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 14 },
		color = Color3.fromRGB(90, 210, 70),
		stats = {
			maxHp = 1200,
			attack = 68,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	Saber = {
		name = "Saber",
		rarity = "Secret",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 18 },
		color = Color3.fromRGB(210, 40, 50),
		stats = {
			maxHp = 1200,
			attack = 84,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	SentiRobot = {
		name = "Senti Robot",
		rarity = "Mythic",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 2.4, hits = 6 },
		color = Color3.fromRGB(220, 80, 180),
		stats = {
			maxHp = 850,
			attack = 85,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	SkullRider = {
		name = "Skull Rider",
		rarity = "Mythic",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 2.4, hits = 6 },
		color = Color3.fromRGB(255, 140, 40),
		stats = {
			maxHp = 850,
			attack = 85,
			attackInterval = 1.3,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	StingerHero = {
		name = "Stinger",
		rarity = "Rare",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 10 },
		color = Color3.fromRGB(60, 190, 80),
		stats = {
			maxHp = 1050,
			attack = 63,
			attackInterval = 0.95,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	SymbioteFather = {
		name = "Symbiote Father",
		rarity = "Divine",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = { name = "Finishing Blow", kind = "Unibeam", power = 20 },
		color = Color3.fromRGB(170, 30, 50),
		stats = {
			maxHp = 1300,
			attack = 88,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	Wung = {
		name = "Wung",
		rarity = "Rare",
		role = "Support",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = { name = "Guardian Field", kind = "ShieldWall", power = 0, seconds = 5, damageTaken = 0.75 },
		color = Color3.fromRGB(250, 170, 50),
		stats = {
			maxHp = 1000,
			attack = 58,
			attackInterval = 1.0,
			range = 30,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	ZapperHero = {
		name = "Zapper",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = { name = "Barrage", kind = "ArrowRain", power = 1.6, hits = 6 },
		color = Color3.fromRGB(240, 190, 40),
		stats = {
			maxHp = 770,
			attack = 76,
			attackInterval = 1.15,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
}

return HeroDefinitions
