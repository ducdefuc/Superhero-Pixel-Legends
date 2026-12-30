--!strict
-- Every enemy type, by id. Stats are for wave 1; Waves.statScale makes them stronger on later waves.
-- Enemies with art in Sprites/SpriteSheets (same id) are drawn from it; the others are placeholder
-- blocks in `color` until villain art exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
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
-- Sealed), the first one `first` seconds in (`cooldown` if it has none). A boss's makes the screen
-- flash. If it has `hit`,
-- it first hits every living hero for that many times its attack (like an ultimate: it can't miss).
-- Then it gives each effect to the hero with the most energy ("MostEnergy"), to every living hero
-- ("Team") or to every living enemy, itself too ("Allies").
export type Special = {
	-- World Boss (W5): energy devoured from every hero it hits (Galaxus's Planet Eater), and stars
	-- set on each (Infinity's Galaxy Collapse; `constellation` below).
	drain: number?,
	stars: number?,
	random: { count: number, hit: number }?,
	focus: number?,
	curseSeconds: number?,
	sealFirst: number?,
	-- Raids (RD4): Mad Robot's Extinction Beam burns away every Shield on the heroes before it hits
	-- (the Shield effect, force bubbles and the pet's shields); Gauntlet Titan's Stones of Ruin lands
	-- `delay` seconds after it's cast (Shields given meanwhile count).
	breakShields: boolean?,
	delay: number?,
	cooldown: number,
	first: number?,
	hit: number?,
	statuses: {
		{
			effect: StatusEffects.Effect,
			to: "MostEnergy" | "Team" | "Allies",
			seconds: number?,
			strength: number?,
		}
	},
}

export type EnemyDefinition = {
	dodge: number?,
	targetBack: boolean?,
	trueHits: boolean?,
	-- Every `every`th attack also hits the `count` heroes behind its target (1 if left out) for
	-- `power` times its attack (Odin; The Above All's Prism Light).
	attackPierce: { every: number, power: number, count: number? }?,
	-- World Boss (W5). Every `every`th attack that lands devours `amount` energy from the hero (never
	-- below 0): Galaxus's Hunger.
	attackDrain: { every: number, amount: number }?,
	-- Each attack that lands sets a star on the hero; at `stars` they burst for `burst` times its
	-- attack on that hero and clear: Infinity's Constellation (his Star Twin's too).
	constellation: { stars: number, burst: number }?,
	-- Drawn from another enemy's sheet (the Star Twin from Infinity's), see-through and pale if
	-- `ghost` (FighterView).
	look: string?,
	ghost: boolean?,
	-- The color that sheet is darkened to, for a boss whose own art isn't there yet: a shape nobody can make out.
	shade: Color3?,
	stealEvery: number?,
	name: string,
	stats: BattleTypes.FighterStats,
	-- Who wins against whom in battle (see Origins). The Infinite enemies below have none yet: the
	-- owner sorted the villain sheets, not these, and origins don't count in Infinite anyway.
	origin: Origins.Origin?,
	color: Color3,
	-- Bosses get the big HP bar at the top of the screen and a cut-in when they arrive.
	boss: boolean?,
	-- Story mode's elites (StoryDefinitions): an elite stage's last round has one.
	elite: boolean?,
	-- docs/STATUS_EFFECTS_REVIEW.md, "Enemies". The chances, how often and the numbers are Claude's
	-- proposals, for the balance pass to tune.
	attackStatus: AttackStatus?,
	-- A melee enemy whose hit effect bursts on the hero as its strike lands (act 2's story enemies).
	-- Without it a melee enemy's hit effect only shows with its special.
	strikeBurst: boolean?,
	special: Special?,
	-- A hero fighting as an enemy (Infinite): the hero's id. It's drawn from that hero's sheet,
	-- mirrored to face left (FighterView), and has its rarity.
	hero: string?,
}

local EnemyDefinitions: { [string]: EnemyDefinition } = {
	-- Infinite's boss of every 10th wave until 2026-12-13, when random heroes' boss forms took over
	-- (below). He, the Thug, the Drone and the Brute are in no wave now. Shoots green energy blasts
	-- from far away.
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

	-- Story mode, act 1 chapter 1 (StoryDefinitions), from the owner's chapter 1 sheets in
	-- src/assets/Story_Mode/Act_1/Chapter_1. Their names, stats and moves are Claude's proposals.
	-- Stats are for level 1; StoryRules.statScale makes them stronger on higher levels.

	-- A knife punk: quick and frail, and a quarter of his cuts make the hero Bleed.
	StreetPunk = {
		name = "Street Punk",
		color = Color3.fromRGB(70, 70, 84),
		attackStatus = { effect = "Bleed", chance = 0.25 },
		stats = {
			maxHp = 240,
			attack = 26,
			attackInterval = 1.1,
			range = 5,
			moveSpeed = 13,
			critChance = 0.05,
		},
	},
	-- A big brawler in front: lots of HP, slow heavy punches, and every third one cracks the hero's
	-- armor (20% more damage taken for 5 s).
	Bruiser = {
		name = "Bruiser",
		color = Color3.fromRGB(120, 80, 50),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		stats = {
			maxHp = 700,
			attack = 44,
			attackInterval = 1.8,
			range = 6,
			moveSpeed = 9,
			critChance = 0.05,
		},
	},
	-- The lookout stays at the back with his walkie-talkie: weak shots, but as soon as he's in place
	-- (1 s) and then every 8 s he calls the crew in and every enemy deals 25% more damage for 5 s
	-- (Might). Down him first. (He walks in last, and on Normal he falls a second or two later.)
	Lookout = {
		name = "Lookout",
		color = Color3.fromRGB(130, 40, 50),
		special = {
			cooldown = 8,
			first = 1,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.25 },
			},
		},
		stats = {
			maxHp = 190,
			attack = 16,
			attackInterval = 1.6,
			range = 30,
			moveSpeed = 13,
			critChance = 0.05,
		},
	},
	-- Chapter 1's boss: throws knives from the back, and every third one makes the hero Bleed. 4 s in
	-- and then every 9 s he throws his whole deck: each hero takes 1.2 times his attack and Bleeds.
	-- (On Normal he falls in about 5 s, so the first throw comes early.)
	Cowseye = {
		name = "Cowseye",
		color = Color3.fromRGB(40, 44, 90),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Bleed", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.2,
			statuses = {
				{ effect = "Bleed", to = "Team" },
			},
		},
		stats = {
			maxHp = 5200,
			attack = 52,
			attackInterval = 1.4,
			range = 32,
			moveSpeed = 8,
			critChance = 0.15,
		},
	},

	-- Story mode, act 1 chapters 2 to 10 (StoryDefinitions), from the owner's sheets in
	-- src/assets/Story_Mode/Act_1/Chapter_2 to Chapter_9 (2026-12-11). The villains' names come from
	-- the item sheets; the goons' names, every stat and move, and the origins of villains who aren't
	-- also heroes are Claude's proposals. Each chapter has a tank, a fighter and a helper at the back,
	-- so a round reads front to back like chapter 1's. Stats are for level 1, like chapter 1's: the
	-- stages' levels make them tougher (StoryRules.statScale).

	-- Chapter 2, Criminal Empire: Bosspin's mob.
	-- A gunman in a suit: shoots from the back line, and a fifth of his shots make the hero Bleed.
	MobGunman = {
		name = "Mob Gunman",
		color = Color3.fromRGB(40, 40, 48),
		attackStatus = { effect = "Bleed", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Bosspin's bodyguard in front: lots of HP, and every 4th punch stuns the hero for 0.6 s.
	Bodyguard = {
		name = "Bodyguard",
		color = Color3.fromRGB(60, 60, 66),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		stats = { maxHp = 760, attack = 42, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- The mob's doctor at the back: 2 s in and then every 9 s he patches the crew up (every enemy
	-- heals 3% of its max HP a second for 4 s: Regen).
	MobDoctor = {
		name = "Mob Doctor",
		color = Color3.fromRGB(110, 30, 40),
		special = {
			cooldown = 9,
			first = 2,
			statuses = { { effect = "Regen", to = "Allies", seconds = 4, strength = 0.03 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 2's boss: slow, heavy punches, every 3rd one cracks the hero's armor. 4 s in and then
	-- every 10 s he slams the floor: every hero takes 1.3 times his attack and is stunned for 1 s.
	Bosspin = {
		name = "Bosspin",
		color = Color3.fromRGB(235, 230, 220),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.3,
			statuses = { { effect = "Stun", to = "Team", seconds = 1 } },
		},
		stats = { maxHp = 6000, attack = 54, attackInterval = 1.6, range = 6, moveSpeed = 7, critChance = 0.1 },
	},

	-- Chapter 3, War for Hire: Cross Skeleton's mercenaries.
	-- Lobs grenades from the back: almost a third of them set the hero on fire (Burn).
	Grenadier = {
		name = "Grenadier",
		color = Color3.fromRGB(85, 95, 50),
		attackStatus = { effect = "Burn", chance = 0.3 },
		stats = { maxHp = 210, attack = 26, attackInterval = 1.7, range = 28, moveSpeed = 13, critChance = 0.05 },
	},
	-- A riot shield in front: every 3rd bash leaves the hero dealing 25% less damage for 5 s (Weaken).
	RiotTrooper = {
		name = "Riot Trooper",
		color = Color3.fromRGB(70, 80, 45),
		attackStatus = { effect = "Weaken", every = 3 },
		stats = { maxHp = 760, attack = 40, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- The squad's medic: 2 s in and then every 10 s, a barrier of 12% of their max HP on every enemy
	-- for 8 s (Shield).
	FieldMedic = {
		name = "Field Medic",
		color = Color3.fromRGB(60, 140, 60),
		special = {
			cooldown = 10,
			first = 2,
			statuses = { { effect = "Shield", to = "Allies", seconds = 8, strength = 0.12 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 3's boss: every 3rd punch Weakens the hero. 4 s in and then every 9 s he smashes the
	-- ground: every hero takes 1.3 times his attack and takes 20% more damage for 5 s (Armor break).
	CrossSkeleton = {
		name = "Cross Skeleton",
		color = Color3.fromRGB(60, 60, 64),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Weaken", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.3,
			statuses = { { effect = "ArmorBreak", to = "Team" } },
		},
		stats = { maxHp = 5600, attack = 52, attackInterval = 1.5, range = 6, moveSpeed = 8, critChance = 0.12 },
	},

	-- Chapter 4, Hydra Rising: the Hydra base.
	-- A rifleman: every 4th shot pins the hero down (attacks 40% slower for 4 s: Slow).
	HydraTrooper = {
		name = "Hydra Trooper",
		color = Color3.fromRGB(40, 80, 40),
		attackStatus = { effect = "Slow", every = 4 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Heavy armor in front: every 3rd punch cracks the hero's armor.
	HydraHeavy = {
		name = "Hydra Heavy",
		color = Color3.fromRGB(50, 90, 40),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		stats = { maxHp = 760, attack = 44, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- The officer rallies the troops: 2 s in and then every 9 s every enemy attacks 20% faster
	-- (Haste) and takes 15% less damage (Guard) for 5 s.
	HydraOfficer = {
		name = "Hydra Officer",
		color = Color3.fromRGB(200, 160, 40),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.2 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 16, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 4's elite, a sword and shield: every 3rd cut makes the hero Bleed. 3 s in and then
	-- every 8 s he throws his shield at every hero (1.1 times his attack), and the hero closest to an
	-- ultimate is Sealed (no energy or ultimate for 4 s).
	Jobmaster = {
		name = "Jobmaster",
		color = Color3.fromRGB(230, 110, 30),
		origin = "Skill",
		elite = true,
		attackStatus = { effect = "Bleed", every = 3 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.1,
			statuses = { { effect = "Seal", to = "MostEnergy" } },
		},
		stats = { maxHp = 2600, attack = 46, attackInterval = 1.3, range = 6, moveSpeed = 9, critChance = 0.15 },
	},
	-- Chapter 4's boss: a knife, and a third of his cuts Bleed. 4 s in and then every 9 s his metal
	-- arm punches out a cold blast: every hero takes 1.3 times his attack and attacks 40% slower for
	-- 4 s (Slow), and the hero closest to an ultimate is frozen for 1.5 s.
	ColdSoldierBoss = {
		name = "Cold Soldier",
		color = Color3.fromRGB(150, 160, 175),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Bleed", chance = 0.3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.3,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Freeze", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 5400, attack = 50, attackInterval = 1.4, range = 6, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 5, Hydra Supremacy: the Hydra labs.
	-- Energy rifles: a quarter of the shots Burn.
	HydraGunner = {
		name = "Hydra Gunner",
		color = Color3.fromRGB(60, 200, 80),
		attackStatus = { effect = "Burn", chance = 0.25 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- A mutated heavy: every 3rd slam Poisons the hero.
	HydraBrute = {
		name = "Hydra Brute",
		color = Color3.fromRGB(40, 70, 35),
		attackStatus = { effect = "Poison", every = 3 },
		stats = { maxHp = 780, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- The lab's scientist: 2 s in and then every 9 s a serum for the crew (every enemy deals 15% more
	-- damage and heals 2% of its max HP a second for 5 s: Might and Regen).
	HydraScientist = {
		name = "Hydra Scientist",
		color = Color3.fromRGB(220, 220, 225),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 5's elite, a test subject in power armor: every 3rd punch cracks armor. 3 s in and then
	-- every 9 s he slams the ground: every hero takes 1.2 times his attack and is Weakened.
	SuperSoldier = {
		name = "Super Soldier",
		color = Color3.fromRGB(110, 130, 60),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Weaken", to = "Team" } },
		},
		stats = { maxHp = 3000, attack = 48, attackInterval = 1.5, range = 6, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 5's boss: an energy pistol, every 3rd shot Burns. 4 s in and then every 10 s the cube's
	-- beam: every hero takes 1.4 times his attack and falls into Despair (25% less damage and no
	-- energy) for 4 s.
	RedSkeletonBoss = {
		name = "Red Skeleton",
		color = Color3.fromRGB(200, 40, 40),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "Burn", every = 3 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Despair", to = "Team", seconds = 4 } },
		},
		stats = { maxHp = 5200, attack = 52, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 6, Heavy Hitters: the steel works.
	-- A baton: a quarter of his hits Weaken the hero.
	BatonThug = {
		name = "Baton Thug",
		color = Color3.fromRGB(90, 90, 96),
		attackStatus = { effect = "Weaken", chance = 0.25 },
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Steel plating in front: every 3rd punch cracks armor.
	SteelBrute = {
		name = "Steel Brute",
		color = Color3.fromRGB(110, 110, 116),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		stats = { maxHp = 780, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- The engineer: 2 s in and then every 10 s a barrier of 15% of their max HP on every enemy for
	-- 8 s (Shield).
	Engineer = {
		name = "Engineer",
		color = Color3.fromRGB(230, 120, 40),
		special = {
			cooldown = 10,
			first = 2,
			statuses = { { effect = "Shield", to = "Allies", seconds = 8, strength = 0.15 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 6's elite, vibro gauntlets: every 4th punch stuns for 0.6 s. 3 s in and then every 9 s
	-- he pounds the floor: every hero takes 1.2 times his attack and is Slowed.
	Zapper = {
		name = "Zapper",
		color = Color3.fromRGB(240, 180, 40),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Slow", to = "Team" } },
		},
		stats = { maxHp = 2800, attack = 46, attackInterval = 1.4, range = 8, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 6's boss, the biggest wall yet: every 2nd punch cracks armor. 4 s in and then every
	-- 10 s he charges: every hero takes 1.5 times his attack and is stunned for 1 s.
	Rino = {
		name = "Rino",
		color = Color3.fromRGB(120, 120, 130),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 2 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.5,
			statuses = { { effect = "Stun", to = "Team", seconds = 1 } },
		},
		stats = { maxHp = 6600, attack = 52, attackInterval = 1.8, range = 6, moveSpeed = 7, critChance = 0.1 },
	},

	-- Chapter 7, High Voltage: the power station.
	-- Shoots lightning: an eighth of the bolts stun the hero for 0.5 s.
	VoltTrooper = {
		name = "Volt Trooper",
		color = Color3.fromRGB(40, 50, 110),
		attackStatus = { effect = "Stun", chance = 0.12, seconds = 0.5 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- A charged heavy in front: every 4th punch stuns for 0.6 s.
	VoltHeavy = {
		name = "Volt Heavy",
		color = Color3.fromRGB(50, 60, 120),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		stats = { maxHp = 760, attack = 44, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- A shock drone: frail, and every 4th zap flashes (the hero misses 30% of their attacks for 3 s).
	ShockDrone = {
		name = "Shock Drone",
		color = Color3.fromRGB(60, 200, 220),
		attackStatus = { effect = "Blind", every = 4, seconds = 3, strength = 0.3 },
		stats = { maxHp = 170, attack = 20, attackInterval = 1.3, range = 30, moveSpeed = 14, critChance = 0.05 },
	},
	-- Chapter 7's first elite, mechanical wings: a third of his swipes make the hero Bleed. 3 s in and
	-- then every 8 s he dives and throws his blade feathers: every hero takes 1.2 times his attack
	-- and Bleeds.
	Condor = {
		name = "Condor",
		color = Color3.fromRGB(80, 160, 230),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Bleed", chance = 0.3 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Bleed", to = "Team" } },
		},
		stats = { maxHp = 2600, attack = 46, attackInterval = 1.3, range = 8, moveSpeed = 11, critChance = 0.12 },
	},
	-- Chapter 7's second elite, a man of sand: every 3rd punch throws sand in the hero's eyes (misses
	-- 30% of their attacks for 3 s). 3 s in and then every 9 s fists of sand burst up under every hero
	-- (1.3 times his attack) and Slow them.
	Gravelman = {
		name = "Gravelman",
		color = Color3.fromRGB(220, 180, 90),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "Blind", every = 3, seconds = 3, strength = 0.3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Slow", to = "Team" } },
		},
		stats = { maxHp = 3200, attack = 48, attackInterval = 1.7, range = 6, moveSpeed = 9, critChance = 0.08 },
	},
	-- Chapter 7's boss: lightning from afar, and some bolts stun for 0.5 s. 4 s in and then every
	-- 9 s lightning strikes every hero (1.4 times his attack) and Seals them for 3 s (no energy).
	Electric = {
		name = "Electric",
		color = Color3.fromRGB(255, 210, 60),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Stun", chance = 0.15, seconds = 0.5 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Seal", to = "Team", seconds = 3 } },
		},
		stats = { maxHp = 5200, attack = 52, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.12 },
	},

	-- Chapter 8, Mechanical Madness: the robotics lab.
	-- An android with an arm laser: a fifth of the shots Burn.
	ServoBot = {
		name = "Servo Bot",
		color = Color3.fromRGB(200, 200, 210),
		attackStatus = { effect = "Burn", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- A war machine in front: every 3rd punch cracks armor.
	WarMech = {
		name = "War Mech",
		color = Color3.fromRGB(170, 170, 180),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		stats = { maxHp = 780, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- A repair bot: 2 s in and then every 9 s it fixes the machines (every enemy heals 3% of its max
	-- HP a second for 4 s: Regen).
	RepairBot = {
		name = "Repair Bot",
		color = Color3.fromRGB(80, 220, 230),
		special = {
			cooldown = 9,
			first = 2,
			statuses = { { effect = "Regen", to = "Allies", seconds = 4, strength = 0.03 } },
		},
		stats = { maxHp = 190, attack = 12, attackInterval = 1.6, range = 30, moveSpeed = 14, critChance = 0.05 },
	},
	-- Chapter 8's first elite, a scorpion tail: every 2nd sting Poisons. 3 s in and then every 8 s
	-- his tail lashes every hero (1.2 times his attack) and Poisons them.
	Stinger = {
		name = "Stinger",
		color = Color3.fromRGB(60, 170, 60),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Poison", every = 2 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Poison", to = "Team" } },
		},
		stats = { maxHp = 2600, attack = 46, attackInterval = 1.3, range = 10, moveSpeed = 10, critChance = 0.1 },
	},
	-- Chapter 8's second elite, the illusionist: his drones shoot from the back. 3 s in and then every
	-- 9 s a cloud of illusions: every hero misses half their attacks for 4 s (Blind). It doesn't hurt.
	Enigma = {
		name = "Enigma",
		color = Color3.fromRGB(60, 160, 90),
		origin = "Tech",
		elite = true,
		special = {
			cooldown = 9,
			first = 3,
			statuses = { { effect = "Blind", to = "Team", seconds = 4, strength = 0.5 } },
		},
		stats = { maxHp = 2300, attack = 42, attackInterval = 1.5, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 8's boss, four metal arms: every 3rd hit cracks armor. 4 s in and then every 9 s the arms
	-- slam down on every hero (1.4 times his attack) and Weaken them.
	DrSquid = {
		name = "Dr. Squid",
		color = Color3.fromRGB(110, 120, 60),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Weaken", to = "Team" } },
		},
		stats = { maxHp = 5600, attack = 52, attackInterval = 1.5, range = 10, moveSpeed = 8, critChance = 0.12 },
	},

	-- Chapter 9, Chinatown Demons (the Inner Demons and the Symbiote), and chapter 10, Oscorp Nightmares.
	-- One chapter until 2026-12-24, so their sheets are all in Chapter_9.
	-- Oscorp's guards: plasma rifles, a quarter of the shots Burn.
	OscorpTrooper = {
		name = "Oscorp Trooper",
		color = Color3.fromRGB(110, 50, 140),
		attackStatus = { effect = "Burn", chance = 0.25 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- A failed experiment in front: every 3rd slam Poisons.
	OscorpMutant = {
		name = "Oscorp Mutant",
		color = Color3.fromRGB(170, 190, 150),
		attackStatus = { effect = "Poison", every = 3 },
		stats = { maxHp = 780, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- Oscorp's scientist: 2 s in and then every 10 s every enemy takes 20% less damage (Guard) and
	-- heals 2% of its max HP a second (Regen) for 5 s.
	OscorpScientist = {
		name = "Oscorp Scientist",
		color = Color3.fromRGB(230, 230, 235),
		special = {
			cooldown = 10,
			first = 2,
			statuses = {
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.2 },
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- An Inner Demon with a sword: quick, and a third of his cuts Bleed.
	DemonBlade = {
		name = "Demon Blade",
		color = Color3.fromRGB(30, 30, 34),
		attackStatus = { effect = "Bleed", chance = 0.3 },
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- An Inner Demon heavy in front: every 3rd punch Weakens.
	DemonBrute = {
		name = "Demon Brute",
		color = Color3.fromRGB(45, 45, 50),
		attackStatus = { effect = "Weaken", every = 3 },
		stats = { maxHp = 760, attack = 44, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- An Inner Demon who channels the dark: 2 s in and then every 9 s every enemy deals 15% more damage
	-- (Might) and attacks 15% faster (Haste) for 5 s.
	DemonAdept = {
		name = "Demon Adept",
		color = Color3.fromRGB(240, 240, 245),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 16, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 9's elite, the Inner Demons' leader: a dark blade, every 3rd cut Bleeds. 3 s in
	-- and then every 9 s he throws it at every hero (1.3 times his attack) and they fall into Despair
	-- for 4 s.
	MisterPositive = {
		name = "Mister Positive",
		color = Color3.fromRGB(235, 235, 240),
		origin = "Mystic",
		elite = true,
		attackStatus = { effect = "Bleed", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Despair", to = "Team", seconds = 4 } },
		},
		stats = { maxHp = 2600, attack = 46, attackInterval = 1.3, range = 6, moveSpeed = 10, critChance = 0.12 },
	},
	-- Chapter 10's first elite, an Oscorp experiment gone wild: every 2nd claw Bleeds. 3 s in and then
	-- every 9 s he sweeps his tail at every hero (1.2 times his attack, and Bleed) and regrows (every
	-- enemy heals 2% of its max HP a second for 4 s).
	Gecko = {
		name = "Gecko",
		color = Color3.fromRGB(60, 150, 50),
		origin = "Mutant",
		elite = true,
		attackStatus = { effect = "Bleed", every = 2 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = {
				{ effect = "Bleed", to = "Team" },
				{ effect = "Regen", to = "Allies", seconds = 4, strength = 0.02 },
			},
		},
		stats = { maxHp = 2800, attack = 44, attackInterval = 1.4, range = 6, moveSpeed = 9, critChance = 0.08 },
	},
	-- Chapter 10's second elite, on a bat glider: throws pumpkin bombs from the back, almost a third of
	-- them Burn. 3 s in and then every 9 s a bombing run: every hero takes 1.3 times his attack and
	-- Burns.
	Hob = {
		name = "Hob",
		color = Color3.fromRGB(240, 110, 30),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Burn", chance = 0.3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Burn", to = "Team" } },
		},
		stats = { maxHp = 2500, attack = 46, attackInterval = 1.4, range = 30, moveSpeed = 10, critChance = 0.12 },
	},
	-- Act 1's last boss (chapter 10, in the Oscorp lab; the owner swapped him with the
	-- Symbiote, 2026-12-11): pumpkin bombs from his glider, every 3rd one Burns. 4 s in and then
	-- every 9 s a volley of pumpkins: every hero takes 1.4 times his attack and Burns.
	GreenImpBoss = {
		name = "Green Imp",
		color = Color3.fromRGB(120, 60, 150),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "Burn", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "Burn", to = "Team" },
			},
		},
		stats = { maxHp = 5000, attack = 52, attackInterval = 1.3, range = 32, moveSpeed = 8, critChance = 0.15 },
	},
	-- Chapter 9's boss, in Chinatown: claws, and a third of them Bleed. 4 s in and
	-- then every 9 s tendrils burst up under every hero (1.4 times his attack): they take 20% more
	-- damage and can't be healed for 6 s (Moonless).
	Symbiote = {
		name = "Symbiote",
		color = Color3.fromRGB(30, 34, 50),
		origin = "Cosmic",
		boss = true,
		attackStatus = { effect = "Bleed", chance = 0.3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Moonless", to = "Team" } },
		},
		stats = { maxHp = 5600, attack = 52, attackInterval = 1.5, range = 8, moveSpeed = 8, critChance = 0.15 },
	},

	-- Story mode, act 2, Technological Warfare (StoryDefinitions), from the owner's sheets in
	-- src/assets/Story_Mode/Act_2 (2026-12-24). The owner chose who is in which chapter and the
	-- villains' origins; every stat and move is Claude's proposal. They're built like act 1's: a tank,
	-- a fighter and a helper at the back in each chapter, and stats for level 1, since the act's own
	-- power range makes them tougher (StoryConfig.ACT_POWER).

	-- Chapter 1: Klav's smugglers.
	-- A humming vibranium blade: a fifth of the cuts crack the hero's armor.
	VibraniumSmuggler = {
		name = "Vibranium Smuggler",
		color = Color3.fromRGB(60, 200, 215),
		attackStatus = { effect = "ArmorBreak", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 240, attack = 26, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- The big one with the shield in front: every 3rd shove Slows the hero.
	SmugglerEnforcer = {
		name = "Smuggler Enforcer",
		color = Color3.fromRGB(120, 60, 50),
		attackStatus = { effect = "Slow", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 760, attack = 42, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- Hands out better guns from the back: 1 s in and then every 8 s every enemy deals 25% more
	-- damage for 5 s (Might).
	ArmsDealer = {
		name = "Arms Dealer",
		color = Color3.fromRGB(240, 170, 50),
		special = {
			cooldown = 8,
			first = 1,
			statuses = { { effect = "Might", to = "Allies", seconds = 5, strength = 0.25 } },
		},
		stats = { maxHp = 200, attack = 16, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 1's boss, a sonic cannon for an arm: every 3rd blast Weakens the hero. 4 s in and then
	-- every 9 s a wave of sound goes through the whole team (1.3 times his attack) and cracks their
	-- armor.
	Klav = {
		name = "Klav",
		color = Color3.fromRGB(255, 110, 30),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Weaken", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.3,
			statuses = { { effect = "ArmorBreak", to = "Team" } },
		},
		stats = { maxHp = 5200, attack = 52, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 2: Mpaku's mountain tribe.
	-- A spear: a quarter of the thrusts Weaken the hero.
	JabariWarrior = {
		name = "Jabari Warrior",
		color = Color3.fromRGB(150, 100, 60),
		attackStatus = { effect = "Weaken", chance = 0.25 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 27, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- A war club in front: every 4th swing stuns the hero for 0.6 s.
	JabariBrute = {
		name = "Jabari Brute",
		color = Color3.fromRGB(120, 80, 50),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 780, attack = 44, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- The mountain's blessing: 2 s in and then every 10 s every enemy takes 20% less damage (Guard)
	-- and heals 2% of its max HP a second (Regen) for 5 s.
	JabariShaman = {
		name = "Jabari Shaman",
		color = Color3.fromRGB(170, 215, 240),
		special = {
			cooldown = 10,
			first = 2,
			statuses = {
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.2 },
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 2's boss (Mpaku the hero as a villain, on a story sheet of his own): every 3rd blow
	-- cracks armor. 4 s in and then every 10 s the gorilla spirit roars: ice bursts up under every
	-- hero (1.3 times his attack) and Slows them, and he deals 25% more damage for 5 s (Might).
	MpakuBoss = {
		name = "Mpaku",
		color = Color3.fromRGB(235, 240, 250),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.3,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.25 },
			},
		},
		stats = { maxHp = 6200, attack = 53, attackInterval = 1.7, range = 8, moveSpeed = 7, critChance = 0.1 },
	},

	-- Chapter 3: Death Monger's rebels.
	-- A kinetic spear: a quarter of the thrusts Slow the hero.
	RogueWakandan = {
		name = "Rogue Wakandan Soldier",
		color = Color3.fromRGB(130, 60, 190),
		attackStatus = { effect = "Slow", chance = 0.25 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- A vibranium shield in front that gives the blow back: every 3rd bash Weakens the hero.
	VibraniumGuardian = {
		name = "Vibranium Guardian",
		color = Color3.fromRGB(110, 70, 170),
		attackStatus = { effect = "Weaken", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 780, attack = 43, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 10 s, a barrier of 15% of their max HP on every enemy for 8 s (Shield).
	WakandanTechnician = {
		name = "Wakandan Technician",
		color = Color3.fromRGB(180, 90, 240),
		special = {
			cooldown = 10,
			first = 2,
			statuses = { { effect = "Shield", to = "Allies", seconds = 8, strength = 0.15 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 3's boss (Death Monger the hero as a villain, on a story sheet of his own): two blades
	-- wrapped in golden fire, and every 3rd cut Burns. 4 s in and then every 9 s he throws the fire at
	-- every hero (1.3 times his attack, and Burn), and the hero closest to an ultimate is Sealed.
	DeathMongerBoss = {
		name = "Death Monger",
		color = Color3.fromRGB(245, 185, 50),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Burn", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.3,
			statuses = {
				{ effect = "Burn", to = "Team" },
				{ effect = "Seal", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 5400, attack = 52, attackInterval = 1.3, range = 6, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 4: the power plant.
	-- A rivet gun: a fifth of the shots Burn.
	IndustrialTrooper = {
		name = "Industrial Trooper",
		color = Color3.fromRGB(240, 140, 40),
		attackStatus = { effect = "Burn", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Hydraulic arms in front: every 3rd punch cracks armor.
	PoweredExosuit = {
		name = "Powered Exosuit",
		color = Color3.fromRGB(130, 130, 140),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 780, attack = 45, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- Turns the suits up: 2 s in and then every 9 s every enemy attacks 25% faster for 5 s (Haste).
	ArmorEngineer = {
		name = "Armor Engineer",
		color = Color3.fromRGB(60, 205, 235),
		special = {
			cooldown = 9,
			first = 2,
			statuses = { { effect = "Haste", to = "Allies", seconds = 5, strength = 0.25 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 4's elite, saw blades on spinning arms: every 3rd cut Slows. 3 s in and then every 8 s a
	-- tornado under every hero (1.2 times his attack): they miss 30% of their attacks for 3 s (Blind).
	Whirlgust = {
		name = "Whirlgust",
		color = Color3.fromRGB(40, 170, 70),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Slow", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Blind", to = "Team", seconds = 3, strength = 0.3 } },
		},
		stats = { maxHp = 2600, attack = 46, attackInterval = 1.3, range = 6, moveSpeed = 11, critChance = 0.12 },
	},
	-- Chapter 4's boss: two charged whips, and every 4th lash stuns for 0.6 s. 4 s in and then every
	-- 9 s both whips sweep the team (1.4 times his attack): everyone's armor cracks, and the hero
	-- closest to an ultimate is stunned for 1.2 s.
	WhipHero = {
		name = "Whip Hero",
		color = Color3.fromRGB(70, 200, 240),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "ArmorBreak", to = "Team" },
				{ effect = "Stun", to = "MostEnergy", seconds = 1.2 },
			},
		},
		stats = { maxHp = 5800, attack = 52, attackInterval = 1.5, range = 10, moveSpeed = 8, critChance = 0.12 },
	},

	-- Chapter 5: the quantum lab.
	-- Half out of phase: it dodges a tenth of the heroes' attacks, and a fifth of its cuts Weaken.
	PhaseOperative = {
		name = "Phase Operative",
		color = Color3.fromRGB(170, 90, 230),
		dodge = 0.1,
		attackStatus = { effect = "Weaken", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 240, attack = 27, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Bends gravity in front: every 3rd punch Slows the hero.
	QuantumGuardian = {
		name = "Quantum Guardian",
		color = Color3.fromRGB(60, 200, 220),
		attackStatus = { effect = "Slow", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 780, attack = 45, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- 2 s in and then every 10 s, 15% more damage for 5 s (Might) and a barrier of 10% of their max HP
	-- for 8 s (Shield) on every enemy.
	QuantumTechnician = {
		name = "Quantum Technician",
		color = Color3.fromRGB(150, 80, 220),
		special = {
			cooldown = 10,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
				{ effect = "Shield", to = "Allies", seconds = 8, strength = 0.1 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 5's elite: missiles from the back, and a quarter of them Burn. 3 s in and then every 9 s
	-- a volley at every hero (1.2 times her attack, and Burn).
	BeatleHero = {
		name = "Beatle Hero",
		color = Color3.fromRGB(235, 60, 130),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Burn", chance = 0.25 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Burn", to = "Team" } },
		},
		stats = { maxHp = 2500, attack = 45, attackInterval = 1.4, range = 30, moveSpeed = 10, critChance = 0.12 },
	},
	-- Chapter 5's boss, half out of phase: dodges 15% of the heroes' attacks, and every 3rd shard
	-- Slows. 4 s in and then every 9 s the quantum storm hits every hero (1.4 times the attack): they
	-- miss 40% of their attacks for 4 s (Blind), and the one closest to an ultimate is Sealed.
	Phantom = {
		name = "Phantom",
		color = Color3.fromRGB(110, 130, 245),
		origin = "Tech",
		boss = true,
		dodge = 0.15,
		attackStatus = { effect = "Slow", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "Blind", to = "Team", seconds = 4, strength = 0.4 },
				{ effect = "Seal", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 4800, attack = 52, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 6: Yellowcoat's Pym lab.
	-- Shrinking shots: a quarter of them leave the hero dealing 25% less damage for 5 s (Weaken).
	PymSoldier = {
		name = "Pym Soldier",
		color = Color3.fromRGB(235, 170, 40),
		attackStatus = { effect = "Weaken", chance = 0.25 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Grown to twice his size, in front: every 4th punch stuns for 0.6 s.
	EnlargedTrooper = {
		name = "Enlarged Trooper",
		color = Color3.fromRGB(210, 150, 40),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- Growth serum for the crew: 2 s in and then every 9 s every enemy deals 20% more damage (Might)
	-- and heals 2% of its max HP a second (Regen) for 5 s.
	PymScientist = {
		name = "Pym Scientist",
		color = Color3.fromRGB(225, 225, 235),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.2 },
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 6's elite, a winged stinger: every 2nd sting Poisons. 3 s in and then every 8 s a swarm
	-- of stings at every hero (1.2 times her attack, and Poison).
	BarberElite = {
		name = "Barber",
		color = Color3.fromRGB(160, 90, 220),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "Poison", every = 2 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Poison", to = "Team" } },
		},
		stats = { maxHp = 2400, attack = 44, attackInterval = 1.3, range = 30, moveSpeed = 11, critChance = 0.12 },
	},
	-- Chapter 6's boss, stinger arms on his back: every 3rd shot Burns. 4 s in and then every 9 s all
	-- four fire at once (1.4 times his attack on every hero) and shrink the team: 25% less damage for
	-- 5 s (Weaken).
	Yellowcoat = {
		name = "Yellowcoat",
		color = Color3.fromRGB(250, 200, 40),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Burn", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Weaken", to = "Team" } },
		},
		stats = { maxHp = 5200, attack = 53, attackInterval = 1.3, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 7: Red Dynamo's arms factory.
	-- A pulse carbine: a fifth of the shots crack armor.
	ArmoredSoldier = {
		name = "Armored Soldier",
		color = Color3.fromRGB(140, 145, 155),
		attackStatus = { effect = "ArmorBreak", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Steel claws in front: every 3rd swipe Weakens the hero.
	HeavyAssaultArmor = {
		name = "Heavy Assault Armor",
		color = Color3.fromRGB(105, 110, 80),
		attackStatus = { effect = "Weaken", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s every enemy attacks 20% faster for 5 s (Haste) and gets a barrier of
	-- 10% of its max HP for 8 s (Shield).
	EnergyTechnician = {
		name = "Energy Technician",
		color = Color3.fromRGB(50, 210, 215),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.2 },
				{ effect = "Shield", to = "Allies", seconds = 8, strength = 0.1 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 7's first elite: ice from the back, and every 3rd icicle Slows. 3 s in and then every 9 s
	-- ice bursts up under every hero (1.2 times the attack) and Slows them, and the hero closest to an
	-- ultimate is frozen for 1.5 s.
	SnowTempest = {
		name = "Snow Tempest",
		color = Color3.fromRGB(120, 215, 255),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Slow", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Freeze", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 2500, attack = 44, attackInterval = 1.4, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 7's second elite, a walking wall: every 3rd blast of his arm cannon cracks armor. 3 s in
	-- and then every 9 s both cannons blow up the ground under the team: every hero takes 1.3 times his
	-- attack and is stunned for 0.8 s.
	TitaniumGuy = {
		name = "Titanium Guy",
		color = Color3.fromRGB(50, 150, 70),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Stun", to = "Team", seconds = 0.8 } },
		},
		stats = { maxHp = 3300, attack = 48, attackInterval = 1.7, range = 6, moveSpeed = 9, critChance = 0.08 },
	},
	-- Chapter 7's boss: lightning from his gauntlets, and some bolts stun for 0.5 s. 4 s in and then
	-- every 9 s his net of lightning hits every hero (1.4 times his attack) and Seals them for 3 s.
	RedDynamo = {
		name = "Red Dynamo",
		color = Color3.fromRGB(215, 50, 45),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "Stun", chance = 0.15, seconds = 0.5 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Seal", to = "Team", seconds = 3 } },
		},
		stats = { maxHp = 5600, attack = 53, attackInterval = 1.5, range = 32, moveSpeed = 7, critChance = 0.12 },
	},

	-- Chapter 8: the Hammer drone factory.
	-- A pulse blaster: every 4th shot flashes (the hero misses 30% of their attacks for 3 s: Blind).
	HammerCombatDrone = {
		name = "Hammer Combat Drone",
		color = Color3.fromRGB(110, 125, 90),
		attackStatus = { effect = "Blind", every = 4, seconds = 3, strength = 0.3 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Rocket fists in front: every 3rd one cracks armor.
	HeavyHammerDrone = {
		name = "Heavy Hammer Drone",
		color = Color3.fromRGB(95, 105, 75),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s it repairs the drones (every enemy heals 3% of its max HP a second for
	-- 4 s: Regen).
	MaintenanceDrone = {
		name = "Maintenance Drone",
		color = Color3.fromRGB(230, 170, 50),
		special = {
			cooldown = 9,
			first = 2,
			statuses = { { effect = "Regen", to = "Allies", seconds = 4, strength = 0.03 } },
		},
		stats = { maxHp = 190, attack = 12, attackInterval = 1.6, range = 30, moveSpeed = 14, critChance = 0.05 },
	},
	-- Chapter 8's first elite, a man of light: every 3rd ray Burns. 3 s in and then every 9 s a beam
	-- through every hero (1.3 times his attack): they miss 40% of their attacks for 3 s (Blind).
	LivingBeam = {
		name = "Living Beam",
		color = Color3.fromRGB(240, 80, 230),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "Burn", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Blind", to = "Team", seconds = 3, strength = 0.4 } },
		},
		stats = { maxHp = 2400, attack = 45, attackInterval = 1.3, range = 30, moveSpeed = 10, critChance = 0.12 },
	},
	-- Chapter 8's second elite, a walking battery: a third of the shells Burn. 3 s in and then every
	-- 8 s a missile at every hero (1.2 times his attack, and Burn).
	FireForce = {
		name = "Fire Force",
		color = Color3.fromRGB(200, 70, 50),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Burn", chance = 0.3 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.2,
			statuses = { { effect = "Burn", to = "Team" } },
		},
		stats = { maxHp = 3000, attack = 46, attackInterval = 1.6, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 8's boss, the biggest suit of the act. He stays back and shoots: every 2nd burst of his arm
	-- gun cracks armor. 4 s in and then every 10 s a rocket at every hero (1.5 times his attack) that
	-- stuns them for 1 s.
	MetalMonger = {
		name = "Metal Monger",
		color = Color3.fromRGB(130, 150, 175),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 2 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.5,
			statuses = { { effect = "Stun", to = "Team", seconds = 1 } },
		},
		stats = { maxHp = 6600, attack = 53, attackInterval = 1.8, range = 32, moveSpeed = 7, critChance = 0.1 },
	},

	-- Chapter 9, the Extremis lab, and chapter 10, the temple of the Ten Rings. One chapter until
	-- 2026-12-24, so their sheets are all in Chapter_9.
	-- Fists of fire: a quarter of the punches Burn.
	ExtremisSoldier = {
		name = "Extremis Soldier",
		color = Color3.fromRGB(255, 130, 30),
		attackStatus = { effect = "Burn", chance = 0.25 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Burning up in front: every 3rd punch Burns.
	ExtremisBrute = {
		name = "Extremis Brute",
		color = Color3.fromRGB(230, 100, 30),
		attackStatus = { effect = "Burn", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s another dose: every enemy heals 2% of its max HP a second (Regen) and
	-- attacks 15% faster (Haste) for 5 s.
	ExtremisScientist = {
		name = "Extremis Scientist",
		color = Color3.fromRGB(230, 220, 210),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 9's first elite: throws radiation, and every 2nd ball Poisons. 3 s in and then every 9 s
	-- a wave of it through every hero (1.3 times his attack, and Poison).
	RadioactiveGuy = {
		name = "Radioactive Guy",
		color = Color3.fromRGB(110, 225, 40),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "Poison", every = 2 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Poison", to = "Team" } },
		},
		stats = { maxHp = 2900, attack = 46, attackInterval = 1.5, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 9's boss, in the lab: every 2nd punch Burns. 4 s in and then every 10 s
	-- fire bursts up under every hero (1.4 times his attack, and Burn) and he regrows (2% of his max
	-- HP a second for 4 s: Regen).
	AldichKian = {
		name = "Aldich Kian",
		color = Color3.fromRGB(255, 120, 25),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Burn", every = 2 },
		strikeBurst = true,
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "Burn", to = "Team" },
				{ effect = "Regen", to = "Allies", seconds = 4, strength = 0.02 },
			},
		},
		stats = { maxHp = 5400, attack = 52, attackInterval = 1.3, range = 6, moveSpeed = 9, critChance = 0.15 },
	},
	-- A jade blade: a fifth of the cuts crack armor.
	TenRingsWarrior = {
		name = "Ten Rings Warrior",
		color = Color3.fromRGB(50, 150, 95),
		attackStatus = { effect = "ArmorBreak", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- The temple's guard in front: every 4th strike stuns for 0.6 s.
	TenRingsGuardian = {
		name = "Ten Rings Guardian",
		color = Color3.fromRGB(190, 150, 60),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 45, attackInterval = 1.8, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s every enemy deals 15% more damage (Might) and takes 15% less (Guard)
	-- for 5 s.
	TenRingsMystic = {
		name = "Ten Rings Mystic",
		color = Color3.fromRGB(80, 200, 130),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 16, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 9's second elite, a stolen suit: some of his repulsor shots stun for
	-- 0.5 s. 3 s in and then every 9 s an overload through every hero (1.3 times his attack) that Slows them, and the
	-- hero closest to an ultimate is Sealed.
	EzzkilSten = {
		name = "Ezzkil Sten",
		color = Color3.fromRGB(110, 225, 255),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Stun", chance = 0.12, seconds = 0.5 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Seal", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 2700, attack = 46, attackInterval = 1.3, range = 30, moveSpeed = 10, critChance = 0.12 },
	},
	-- Chapter 10's boss and act 2's last, the master of the ten rings: every 3rd ring Weakens. 4 s in
	-- and then every 9 s all ten fly (1.5 times his attack on every hero) and the team falls into
	-- Despair (25% less damage and no energy) for 4 s.
	Canto = {
		name = "Canto",
		color = Color3.fromRGB(45, 165, 95),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Weaken", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.5,
			statuses = { { effect = "Despair", to = "Team", seconds = 4 } },
		},
		stats = { maxHp = 5800, attack = 54, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Story act 3, Age of Evolution (docs/STORY_ACT3.md; the owner's cast of 2026-12-29). Built like act 2:
	-- the numbers, status effects and specials are Claude's proposals. The new elites and bosses become
	-- heroes as well, whose ids end in "Hero"; the ones that already were have an id that ends in "Boss".

	-- Chapter 1: the Brotherhood's hideout.
	-- A curved blade: a fifth of the cuts Weaken the hero.
	BrotherhoodMutant = {
		name = "Brotherhood Mutant",
		color = Color3.fromRGB(200, 70, 55),
		attackStatus = { effect = "Weaken", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Fists into the ground in front: every 4th blow stuns the hero for 0.6 s.
	MutantBrute = {
		name = "Mutant Brute",
		color = Color3.fromRGB(120, 95, 170),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 790, attack = 45, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 10 s, a dome of thought over every enemy: a barrier of 15% of their max HP
	-- for 8 s (Shield).
	PsychicMutant = {
		name = "Psychic Mutant",
		color = Color3.fromRGB(165, 85, 245),
		special = {
			cooldown = 10,
			first = 2,
			statuses = { { effect = "Shield", to = "Allies", seconds = 8, strength = 0.15 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 1's boss, who can look like anyone: every 3rd shot Weakens the hero. 4 s in and then every
	-- 9 s a shadow of her runs through the team (1.3 times her attack), and nobody knows who is who: 30%
	-- of their attacks hit a friend for 4 s (Confuse).
	Morphique = {
		name = "Morphique",
		color = Color3.fromRGB(40, 125, 205),
		origin = "Mutant",
		boss = true,
		attackStatus = { effect = "Weaken", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.3,
			statuses = { { effect = "Confuse", to = "Team" } },
		},
		stats = { maxHp = 5200, attack = 52, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 2: the factory that builds the hunters.
	-- An arm cannon that marks its target: a fifth of the shots crack armor.
	HunterRobot = {
		name = "Hunter Robot",
		color = Color3.fromRGB(140, 70, 175),
		attackStatus = { effect = "ArmorBreak", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Steel fists in front: every 3rd punch Slows the hero.
	HeavyHunterRobot = {
		name = "Heavy Hunter Robot",
		color = Color3.fromRGB(120, 60, 155),
		attackStatus = { effect = "Slow", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- Shares what it sees: 2 s in and then every 9 s every enemy deals 15% more damage (Might) and takes
	-- 15% less (Guard) for 5 s.
	SurveillanceDrone = {
		name = "Surveillance Drone",
		color = Color3.fromRGB(70, 215, 235),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 190, attack = 12, attackInterval = 1.6, range = 30, moveSpeed = 14, critChance = 0.05 },
	},
	-- Chapter 2's boss (Senti Robot the hero as a villain, on a story sheet of its own): every 3rd blast
	-- cracks armor. 4 s in and then every 10 s both palms fire through the whole team (1.4 times its
	-- attack), and the hero closest to an ultimate is Sealed.
	SentiRobotBoss = {
		name = "Senti Robot",
		color = Color3.fromRGB(220, 80, 180),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "ArmorBreak", to = "Team" },
				{ effect = "Seal", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 6200, attack = 53, attackInterval = 1.7, range = 32, moveSpeed = 7, critChance = 0.1 },
	},

	-- Chapter 3: the enhancement lab.
	-- A shock baton: a fifth of the blows Burn.
	EnhancedMercenary = {
		name = "Enhanced Mercenary",
		color = Color3.fromRGB(225, 120, 45),
		attackStatus = { effect = "Burn", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Bionic fists in front: every 3rd blow cracks armor.
	EnhancedBrute = {
		name = "Enhanced Brute",
		color = Color3.fromRGB(170, 55, 45),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 45, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s another serum: every enemy attacks 20% faster (Haste) and deals 10% more
	-- damage (Might) for 5 s.
	GeneticTechnician = {
		name = "Genetic Technician",
		color = Color3.fromRGB(245, 170, 60),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.2 },
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.1 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 3's boss (Jugg Titan the hero as a villain, on a story sheet of his own): every 4th punch
	-- stuns the hero for 0.6 s. 4 s in and then every 10 s he runs straight through the team (1.4 times
	-- his attack): everyone is stunned for 0.8 s, and he takes 25% less damage for 5 s (Guard).
	JuggTitanBoss = {
		name = "Jugg Titan",
		color = Color3.fromRGB(170, 50, 40),
		origin = "Mystic",
		boss = true,
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "Stun", to = "Team", seconds = 0.8 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.25 },
			},
		},
		stats = { maxHp = 6600, attack = 53, attackInterval = 1.7, range = 7, moveSpeed = 8, critChance = 0.1 },
	},

	-- Chapter 4: the fortress of magnets.
	-- Throws shards of steel: a fifth of them Slow the hero.
	MagneticMutant = {
		name = "Magnetic Mutant",
		color = Color3.fromRGB(175, 55, 75),
		attackStatus = { effect = "Slow", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- A man of metal in front: every 3rd blow Weakens the hero.
	MetalGuardian = {
		name = "Metal Guardian",
		color = Color3.fromRGB(150, 150, 165),
		attackStatus = { effect = "Weaken", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 45, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s every enemy gets a barrier of 10% of its max HP for 8 s (Shield) and
	-- takes 15% less damage for 5 s (Guard).
	PsychicChanneler = {
		name = "Psychic Channeler",
		color = Color3.fromRGB(190, 110, 230),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Shield", to = "Allies", seconds = 8, strength = 0.1 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 4's elite, all claws: every 3rd rake makes the hero Bleed. 3 s in and then every 8 s he
	-- pounces on the whole team (1.3 times his attack) and makes them Bleed.
	Bladetooth = {
		name = "Bladetooth",
		color = Color3.fromRGB(225, 170, 55),
		origin = "Mutant",
		elite = true,
		attackStatus = { effect = "Bleed", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Bleed", to = "Team" } },
		},
		stats = { maxHp = 2800, attack = 47, attackInterval = 1.2, range = 6, moveSpeed = 11, critChance = 0.12 },
	},
	-- Chapter 4's boss (Professor Magnet the hero as a villain, on a story sheet of his own): every 3rd
	-- piece of steel cracks armor. 4 s in and then every 9 s he tears the fortress apart over the team
	-- (1.4 times his attack): their armor cracks, and the hero closest to an ultimate is stunned for 1.2
	-- s.
	ProfessorMagnetBoss = {
		name = "Professor Magnet",
		color = Color3.fromRGB(170, 60, 220),
		origin = "Mutant",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "ArmorBreak", to = "Team" },
				{ effect = "Stun", to = "MostEnergy", seconds = 1.2 },
			},
		},
		stats = { maxHp = 5800, attack = 53, attackInterval = 1.5, range = 32, moveSpeed = 7, critChance = 0.12 },
	},

	-- Chapter 5: the gamma ruins.
	-- Gamma fists: a fifth of the punches Poison.
	GammaMutant = {
		name = "Gamma Mutant",
		color = Color3.fromRGB(90, 200, 60),
		attackStatus = { effect = "Poison", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Both fists into the ground in front: every 4th blow stuns the hero for 0.6 s.
	GammaBrute = {
		name = "Gamma Brute",
		color = Color3.fromRGB(110, 185, 60),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s a dose of gamma: every enemy heals 2% of its max HP a second (Regen) and
	-- deals 15% more damage (Might) for 5 s.
	GammaScientist = {
		name = "Gamma Scientist",
		color = Color3.fromRGB(120, 235, 90),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 5's elite, turned to steel: every 3rd swing of his ball and chain cracks armor. 3 s in and
	-- then every 9 s it comes down on the team (1.3 times his attack): everyone is stunned for 0.8 s,
	-- and he hardens (20% less damage for 5 s: Guard).
	AbsorbingGuy = {
		name = "Absorbing Guy",
		color = Color3.fromRGB(165, 165, 180),
		origin = "Mystic",
		elite = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = {
				{ effect = "Stun", to = "Team", seconds = 0.8 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.2 },
			},
		},
		stats = { maxHp = 3200, attack = 46, attackInterval = 1.6, range = 7, moveSpeed = 9, critChance = 0.08 },
	},
	-- Chapter 5's boss, the biggest thing in the ruins: every 3rd blow Weakens the hero. 4 s in and then
	-- every 9 s he breaks the ground under the team (1.4 times his attack), and they deal 25% less
	-- damage for 5 s (Weaken).
	Abom = {
		name = "Abom",
		color = Color3.fromRGB(130, 165, 55),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Weaken", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = { { effect = "Weaken", to = "Team" } },
		},
		stats = { maxHp = 6500, attack = 53, attackInterval = 1.6, range = 7, moveSpeed = 8, critChance = 0.12 },
	},

	-- Chapter 6: the army's gamma base.
	-- A rifle with hot rounds: a fifth of the shots Burn.
	GammaSoldier = {
		name = "Gamma Soldier",
		color = Color3.fromRGB(120, 135, 70),
		attackStatus = { effect = "Burn", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Powered gauntlets in front: every 3rd punch cracks armor.
	GammaHeavy = {
		name = "Gamma Heavy",
		color = Color3.fromRGB(105, 115, 65),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s it turns the reactor up: every enemy attacks 25% faster for 5 s (Haste).
	RadiationTechnician = {
		name = "Radiation Technician",
		color = Color3.fromRGB(240, 185, 50),
		special = {
			cooldown = 9,
			first = 2,
			statuses = { { effect = "Haste", to = "Allies", seconds = 5, strength = 0.25 } },
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 6's elite: every 4th punch stuns the hero for 0.6 s. 3 s in and then every 9 s he rolls up
	-- and goes off in the middle of the team (1.3 times his attack), and their armor cracks.
	BBomb = {
		name = "B-Bomb",
		color = Color3.fromRGB(55, 115, 220),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "ArmorBreak", to = "Team" } },
		},
		stats = { maxHp = 3300, attack = 47, attackInterval = 1.6, range = 6, moveSpeed = 9, critChance = 0.08 },
	},
	-- Chapter 6's boss, hotter the longer he fights: every 2nd punch Burns. 4 s in and then every 9 s
	-- the floor bursts into fire under the team (1.4 times his attack, and Burn), and the hero closest
	-- to an ultimate is stunned for 1.2 s.
	RedAngryHero = {
		name = "Red Angry Hero",
		color = Color3.fromRGB(225, 60, 45),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Burn", every = 2 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.4,
			statuses = {
				{ effect = "Burn", to = "Team" },
				{ effect = "Stun", to = "MostEnergy", seconds = 1.2 },
			},
		},
		stats = { maxHp = 6400, attack = 54, attackInterval = 1.5, range = 7, moveSpeed = 8, critChance = 0.15 },
	},

	-- Chapter 7: the Skroll ship.
	-- Shoots from where nobody looks: a fifth of the shots Weaken the hero.
	SkrollInfiltrator = {
		name = "Skroll Infiltrator",
		color = Color3.fromRGB(95, 190, 75),
		attackStatus = { effect = "Weaken", chance = 0.2 },
		stats = { maxHp = 200, attack = 24, attackInterval = 1.4, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Borrowed strength in front: every 3rd punch Slows the hero.
	EnhancedSkroll = {
		name = "Enhanced Skroll",
		color = Color3.fromRGB(110, 180, 80),
		attackStatus = { effect = "Slow", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s it rewrites their genes: every enemy heals 2% of its max HP a second
	-- (Regen) and attacks 15% faster (Haste) for 5 s.
	SkrollScientist = {
		name = "Skroll Scientist",
		color = Color3.fromRGB(150, 225, 120),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.15 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 7's first elite, a stone arm and a flame in the other hand: every 3rd punch Burns. 3 s in
	-- and then every 9 s he throws fire at every hero (1.3 times his attack, and Burn).
	WonderSkrollLieutenant = {
		name = "Wonder Skroll Lieutenant",
		color = Color3.fromRGB(240, 140, 45),
		origin = "Cosmic",
		elite = true,
		attackStatus = { effect = "Burn", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "Burn", to = "Team" } },
		},
		stats = { maxHp = 3100, attack = 47, attackInterval = 1.5, range = 6, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 7's second elite: every 3rd shard of ice Slows. 3 s in and then every 9 s crystals burst
	-- up under every hero (1.2 times his attack) and Slow them, and the hero closest to an ultimate is
	-- frozen for 1.5 s.
	Bokpai = {
		name = "Bokpai",
		color = Color3.fromRGB(110, 200, 250),
		origin = "Cosmic",
		elite = true,
		attackStatus = { effect = "Slow", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Freeze", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 2500, attack = 45, attackInterval = 1.4, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 7's boss, four stolen powers in one: every 2nd punch cracks armor. 4 s in and then every 9
	-- s a burning fist of stone at every hero (1.5 times his attack) that Burns them and stuns them for
	-- 0.6 s.
	WonderSkroll = {
		name = "Wonder Skroll",
		color = Color3.fromRGB(150, 85, 200),
		origin = "Cosmic",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 2 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 4,
			hit = 1.5,
			statuses = {
				{ effect = "Burn", to = "Team" },
				{ effect = "Stun", to = "Team", seconds = 0.6 },
			},
		},
		stats = { maxHp = 6500, attack = 53, attackInterval = 1.5, range = 8, moveSpeed = 8, critChance = 0.12 },
	},

	-- Chapter 8: the temple of evolution.
	-- A curved sword: a fifth of the cuts crack armor.
	AncientMutantWarrior = {
		name = "Ancient Mutant Warrior",
		color = Color3.fromRGB(225, 180, 80),
		attackStatus = { effect = "ArmorBreak", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Armor from the stars in front: every 4th blow stuns the hero for 0.6 s.
	CelestialEnhancedGuardian = {
		name = "Celestial Enhanced Guardian",
		color = Color3.fromRGB(90, 200, 225),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 8, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s a prayer to evolution: every enemy deals 15% more damage (Might) and
	-- heals 2% of its max HP a second (Regen) for 5 s.
	GeneticPriest = {
		name = "Genetic Priest",
		color = Color3.fromRGB(90, 215, 235),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Might", to = "Allies", seconds = 5, strength = 0.15 },
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
			},
		},
		stats = { maxHp = 200, attack = 16, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 8's first elite, on wings of steel: every 3rd feather Slows the hero. 3 s in and then
	-- every 8 s a storm of feathers through the team (1.3 times his attack) that Slows them, and the
	-- hero closest to an ultimate is stunned for 1 s.
	Arkangel = {
		name = "Arkangel",
		color = Color3.fromRGB(190, 205, 225),
		origin = "Mutant",
		elite = true,
		attackStatus = { effect = "Slow", every = 3 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.3,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Stun", to = "MostEnergy", seconds = 1 },
			},
		},
		stats = { maxHp = 2600, attack = 46, attackInterval = 1.3, range = 30, moveSpeed = 11, critChance = 0.12 },
	},
	-- Chapter 8's second elite, a mind older than the temple: every 3rd bolt Weakens the hero. 3 s in
	-- and then every 9 s his will goes through the team (1.3 times his attack): they deal 25% less
	-- damage for 5 s (Weaken), and the hero closest to an ultimate is Sealed.
	Exudos = {
		name = "Exudos",
		color = Color3.fromRGB(200, 60, 200),
		origin = "Mutant",
		elite = true,
		attackStatus = { effect = "Weaken", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = {
				{ effect = "Weaken", to = "Team" },
				{ effect = "Seal", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 2800, attack = 46, attackInterval = 1.4, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 8's boss, the first mutant (Crisis the hero as a villain, on a story sheet of his own;
	-- here he fights from the back): every 3rd blast cracks armor. 4 s in and then every 10 s a giant
	-- fist comes down on the team (1.5 times his attack), and they fall into Despair (25% less damage
	-- and no energy) for 4 s.
	CrisisBoss = {
		name = "Crisis",
		color = Color3.fromRGB(60, 90, 220),
		origin = "Mutant",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.5,
			statuses = { { effect = "Despair", to = "Team", seconds = 4 } },
		},
		stats = { maxHp = 6600, attack = 54, attackInterval = 1.6, range = 32, moveSpeed = 7, critChance = 0.12 },
	},

	-- Chapter 9: the Moloid kingdom under the earth.
	-- A stone spear: a fifth of the thrusts Weaken the hero.
	MoloidWarrior = {
		name = "Moloid Warrior",
		color = Color3.fromRGB(225, 170, 70),
		attackStatus = { effect = "Weaken", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- Rock on its shoulders, in front: every 3rd blow cracks armor.
	MoloidBrute = {
		name = "Moloid Brute",
		color = Color3.fromRGB(215, 155, 60),
		attackStatus = { effect = "ArmorBreak", every = 3 },
		strikeBurst = true,
		stats = { maxHp = 800, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 10 s the crystals close around every enemy: a barrier of 12% of their max HP
	-- for 8 s (Shield), and 2% of it healed a second for 5 s (Regen).
	MoloidShaman = {
		name = "Moloid Shaman",
		color = Color3.fromRGB(75, 205, 105),
		special = {
			cooldown = 10,
			first = 2,
			statuses = {
				{ effect = "Shield", to = "Allies", seconds = 8, strength = 0.12 },
				{ effect = "Regen", to = "Allies", seconds = 5, strength = 0.02 },
			},
		},
		stats = { maxHp = 200, attack = 14, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 9's first elite, a king with a ray gun: every 3rd ray cracks armor. 3 s in and then every
	-- 9 s his drill comes up under the team (1.3 times his attack), and their armor cracks.
	Tyran = {
		name = "Tyran",
		color = Color3.fromRGB(205, 165, 60),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = { { effect = "ArmorBreak", to = "Team" } },
		},
		stats = { maxHp = 2700, attack = 46, attackInterval = 1.4, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 9's second elite, part man and part something else: every 3rd lash makes the hero Bleed. 3 s
	-- in and then every 9 s his arms reach every hero (1.3 times his attack): they deal 25% less damage
	-- for 5 s (Weaken), and the hero closest to an ultimate is Sealed.
	AberrantCro = {
		name = "Aberrant Cro",
		color = Color3.fromRGB(160, 100, 150),
		origin = "Science",
		elite = true,
		attackStatus = { effect = "Bleed", every = 3 },
		strikeBurst = true,
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.3,
			statuses = {
				{ effect = "Weaken", to = "Team" },
				{ effect = "Seal", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 3000, attack = 47, attackInterval = 1.4, range = 10, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 9's boss, the king of the deep on his monster: every 4th bite stuns the hero for 0.6 s. 4
	-- s in and then every 10 s crystals break through the floor (1.5 times his attack on every hero, and
	-- a stun of 1 s), and he takes 20% less damage for 5 s (Guard).
	MoleGuyGaginto = {
		name = "Mole Guy & Gaginto",
		color = Color3.fromRGB(120, 175, 70),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.5,
			statuses = {
				{ effect = "Stun", to = "Team", seconds = 1 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.2 },
			},
		},
		stats = { maxHp = 6800, attack = 53, attackInterval = 1.7, range = 8, moveSpeed = 7, critChance = 0.1 },
	},

	-- Chapter 10: the citadel outside time.
	-- A blade of light: a fifth of the cuts Slow the hero.
	ChronalSoldier = {
		name = "Chronal Soldier",
		color = Color3.fromRGB(125, 75, 215),
		attackStatus = { effect = "Slow", chance = 0.2 },
		strikeBurst = true,
		stats = { maxHp = 250, attack = 28, attackInterval = 1.1, range = 5, moveSpeed = 13, critChance = 0.05 },
	},
	-- An hourglass on the shield in front: every 4th bash stuns the hero for 0.6 s.
	ChronalGuardian = {
		name = "Chronal Guardian",
		color = Color3.fromRGB(75, 165, 235),
		attackStatus = { effect = "Stun", every = 4, seconds = 0.6 },
		strikeBurst = true,
		stats = { maxHp = 810, attack = 46, attackInterval = 1.9, range = 6, moveSpeed = 9, critChance = 0.05 },
	},
	-- 2 s in and then every 9 s it winds their time up: every enemy attacks 25% faster (Haste) and takes
	-- 10% less damage (Guard) for 5 s.
	ChronalTechnician = {
		name = "Chronal Technician",
		color = Color3.fromRGB(90, 225, 245),
		special = {
			cooldown = 9,
			first = 2,
			statuses = {
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.25 },
				{ effect = "Guard", to = "Allies", seconds = 5, strength = 0.1 },
			},
		},
		stats = { maxHp = 200, attack = 16, attackInterval = 1.6, range = 30, moveSpeed = 13, critChance = 0.05 },
	},
	-- Chapter 10's first elite, a pharaoh from the future: every 3rd ray Slows the hero. 3 s in and then
	-- every 9 s a pyramid of light under every hero (1.2 times his attack) that Slows them, and every
	-- enemy attacks 25% faster for 5 s (Haste).
	RamaTit = {
		name = "Rama Tit",
		color = Color3.fromRGB(235, 190, 70),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Slow", every = 3 },
		special = {
			cooldown = 9,
			first = 3,
			hit = 1.2,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "Haste", to = "Allies", seconds = 5, strength = 0.25 },
			},
		},
		stats = { maxHp = 2700, attack = 46, attackInterval = 1.4, range = 30, moveSpeed = 9, critChance = 0.1 },
	},
	-- Chapter 10's second elite: every 3rd shot Burns. 3 s in and then every 8 s a missile at every hero
	-- (1.3 times his attack, and Burn), and the armor of the hero closest to an ultimate cracks.
	RedCenturi = {
		name = "Red Centuri",
		color = Color3.fromRGB(225, 60, 55),
		origin = "Tech",
		elite = true,
		attackStatus = { effect = "Burn", every = 3 },
		special = {
			cooldown = 8,
			first = 3,
			hit = 1.3,
			statuses = {
				{ effect = "Burn", to = "Team" },
				{ effect = "ArmorBreak", to = "MostEnergy" },
			},
		},
		stats = { maxHp = 3000, attack = 47, attackInterval = 1.4, range = 30, moveSpeed = 9, critChance = 0.12 },
	},
	-- Chapter 10's boss and act 3's last (Conqueror the hero as a villain, on a story sheet of his own):
	-- every 3rd bolt Slows the hero. 4 s in and then every 10 s pillars of time come down (1.5 times his
	-- attack on every hero, and Slow), and time stops for the hero closest to an ultimate: 1.5 s without
	-- acting, and 20% more damage taken.
	ConquerorBoss = {
		name = "Conqueror",
		color = Color3.fromRGB(70, 90, 230),
		origin = "Cosmic",
		boss = true,
		attackStatus = { effect = "Slow", every = 3 },
		special = {
			cooldown = 10,
			first = 4,
			hit = 1.5,
			statuses = {
				{ effect = "Slow", to = "Team" },
				{ effect = "TimeStop", to = "MostEnergy", seconds = 1.5 },
			},
		},
		stats = { maxHp = 6400, attack = 55, attackInterval = 1.4, range = 32, moveSpeed = 8, critChance = 0.15 },
	},

	-- Origin Boss. The vat clones share the trait but have no special.
	Dormama = {
		color = Origins.COLORS.Mystic,
		name = "Dormama",
		origin = "Mystic",
		boss = true,
		stats = { maxHp = 6600, attack = 58, range = 30, attackInterval = 1.5, critChance = 0.14, moveSpeed = 8 },
		special = {
			cooldown = 10,
			first = 5,
			hit = 1.8,
			statuses = { { effect = "Burn", to = "Team", seconds = 5, strength = 0.15 } },
		},
		attackStatus = { effect = "Burn", chance = 0.4, strength = 0.15, seconds = 5 },
	},
	XuWenxu = {
		color = Origins.COLORS.Skill,
		name = "Xu Wenxu",
		origin = "Skill",
		boss = true,
		stats = { maxHp = 6000, attack = 58, range = 28, attackInterval = 1.3, critChance = 0.18, moveSpeed = 8 },
		special = {
			cooldown = 11,
			first = 5,
			hit = 0.6,
			random = { count = 10, hit = 0.4 },
			statuses = { { effect = "Slow", to = "Team", seconds = 3, strength = 0.3 } },
		},
		dodge = 0.25,
	},
	TheCreator = {
		color = Origins.COLORS.Tech,
		name = "The Creator",
		origin = "Tech",
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.5, critChance = 0.12, moveSpeed = 8 },
		special = { cooldown = 11, first = 6, hit = 1.7, statuses = {}, sealFirst = 3 },
		targetBack = true,
	},
	Odin = {
		color = Origins.COLORS.Cosmic,
		name = "Odin",
		origin = "Cosmic",
		boss = true,
		stats = { maxHp = 7400, attack = 56, range = 8, attackInterval = 1.6, critChance = 0.15, moveSpeed = 8 },
		special = { cooldown = 11, first = 6, hit = 1.3, focus = 2, statuses = {} },
		trueHits = true,
		attackPierce = { every = 4, power = 0.8 },
	},
	MisterWicked = {
		color = Origins.COLORS.Mutant,
		name = "Mister Wicked",
		origin = "Mutant",
		boss = true,
		stats = { maxHp = 6200, attack = 58, range = 28, attackInterval = 1.4, critChance = 0.15, moveSpeed = 8 },
		special = { cooldown = 10, first = 5, hit = 1.6, statuses = {}, curseSeconds = 4 },
		stealEvery = 3,
	},
	WickedClone = {
		color = Origins.COLORS.Mutant,
		name = "Vat Clone",
		origin = "Mutant",
		boss = false,
		stats = { maxHp = 6200, attack = 58, range = 28, attackInterval = 1.4, critChance = 0.15, moveSpeed = 8 },
		stealEvery = 3,
	},
	ElevatedEvolusionary = {
		color = Origins.COLORS.Science,
		name = "Elevated Evolusionary",
		origin = "Science",
		boss = true,
		stats = { maxHp = 6600, attack = 55, range = 28, attackInterval = 1.5, critChance = 0.14, moveSpeed = 8 },
		special = { cooldown = 10, first = 5, hit = 1.6, statuses = { { effect = "Slow", to = "Team", seconds = 4 } } },
	},

	-- Raids (docs/RAIDS.md, RD1 kits, built in RD4): the four raid bosses, drawn from their heroes'
	-- sheets cut as enemies (RD3). Their traits and half-HP twists run in BattleSim (tickRaid and the
	-- raid hooks); here are their stats, ultimates and Deceptive God's Silver Tongue. The owner's
	-- powers grow their HP and attack (RaidsRules.plan).
	RaidDeceptiveGod = {
		color = Origins.COLORS.Mystic,
		name = "Deceptive God",
		origin = "Mystic",
		boss = true,
		stats = { maxHp = 6600, attack = 58, range = 30, attackInterval = 1.3, critChance = 0.14, moveSpeed = 8 },
		-- Rift of Lies: 1.8x his attack to every hero, then every hero Blinded (30%, 3 s).
		special = {
			cooldown = 10,
			first = 5,
			hit = 1.8,
			statuses = { { effect = "Blind", to = "Team", seconds = 3, strength = 0.3 } },
		},
		-- Silver Tongue: every 3rd bolt Confuses the hero (30% of its attacks hit the nearest ally, 3 s).
		attackStatus = { effect = "Confuse", every = 3, seconds = 3, strength = 0.3 },
	},
	-- Which One Is Real?'s fakes: his look and his bolts with Silver Tongue at half his attack (set
	-- when they step out); no ultimate. They take no damage (BattleSim).
	RaidDeceptiveFake = {
		color = Origins.COLORS.Mystic,
		name = "Deceptive God",
		origin = "Mystic",
		boss = false,
		look = "RaidDeceptiveGod",
		stats = { maxHp = 6600, attack = 58, range = 30, attackInterval = 1.3, critChance = 0.14, moveSpeed = 8 },
		attackStatus = { effect = "Confuse", every = 3, seconds = 3, strength = 0.3 },
	},
	RaidMadRobot = {
		color = Origins.COLORS.Tech,
		name = "Mad Robot",
		origin = "Tech",
		boss = true,
		stats = { maxHp = 6800, attack = 58, range = 30, attackInterval = 1.5, critChance = 0.15, moveSpeed = 8 },
		-- Extinction Beam: every Shield burned away, then 1.5x his attack to every hero.
		special = { cooldown = 11, first = 6, hit = 1.5, breakShields = true, statuses = {} },
	},
	RaidGauntletTitan = {
		color = Origins.COLORS.Cosmic,
		name = "Gauntlet Titan",
		origin = "Cosmic",
		boss = true,
		stats = { maxHp = 7400, attack = 62, range = 20, attackInterval = 1.6, critChance = 0.15, moveSpeed = 8 },
		-- Stones of Ruin: the ring forms over the team and bursts 3 s later, 2.2x his attack to every hero.
		special = { cooldown = 11, first = 6, hit = 2.2, delay = 3, statuses = {} },
	},
	RaidDrDemise = {
		color = Origins.COLORS.Mystic,
		name = "Dr Demise",
		origin = "Mystic",
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.5, critChance = 0.16, moveSpeed = 8 },
		-- Doom's Dominion: 1.5x his attack to every hero, and every hero Hexed (healing and Shields
		-- halved, 5 s). Doom Unleashed changes it for the second half (BattleSim).
		special = {
			cooldown = 11,
			first = 5,
			hit = 1.5,
			statuses = { { effect = "Hex", to = "Team", seconds = 5, strength = 0.5 } },
		},
	},

	-- The limited event's boss, on the raids' engine (docs/EMPEROR_GOD.md).
	EmperorGodBoss = {
		-- His skin's gold: his cut-in, his parts' names and the flash of his ultimates.
		color = SkinDefinitions.EmperorGod.color,
		name = "Emperor God",
		origin = "Mystic",
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.5, critChance = 0.16, moveSpeed = 8 },
		-- Emperor's Verdict: the seal opens over the team and bursts 2 s later, 1.6x his attack to every
		-- hero (and a Stun: BattleSim, where his three parts change it).
		special = { cooldown = 11, first = 6, hit = 1.6, delay = 2, statuses = {} },
	},

	-- The boss-fight bosses (docs/BOSS_FIGHTS.md), the guilds' but for Dunphy, who is in no mode yet: their parts and
	-- what else they do are in StagedBosses, with its numbers and texts in Features/Bosses/BossFights. They have no
	-- origin: they're neutral (owner, 2026-12-30).
	DunphyBoss = {
		name = "Dunphy the Duck",
		color = Color3.fromRGB(255, 190, 40),
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 0.7, critChance = 0.16, moveSpeed = 8 },
		-- Flying South, and Quackmageddon in his last part.
		special = { cooldown = 11, first = 6, statuses = {} },
	},
	GrandgantoBoss = {
		name = "Grandganto",
		color = Color3.fromRGB(110, 230, 90),
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.6, critChance = 0.16, moveSpeed = 8 },
		-- Arms Race.
		special = {
			cooldown = 11,
			first = 5,
			hit = 1.7,
			statuses = { { effect = "Slow", to = "Team", seconds = 4, strength = 0.3 } },
		},
	},
	ApilfiskBoss = {
		name = "Apilfisk",
		color = Color3.fromRGB(190, 90, 255),
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.5, critChance = 0.16, moveSpeed = 8 },
		-- Morning Breath.
		special = { cooldown = 11, first = 6, hit = 1.6, drain = 15, statuses = {} },
	},
	DwelleranBoss = {
		name = "Dwelleran",
		color = Color3.fromRGB(255, 130, 40),
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.3, critChance = 0.16, moveSpeed = 8 },
		-- Dinner Is Served.
		special = { cooldown = 11, first = 6, statuses = {} },
	},
	HydraBoss = {
		name = "Hydra",
		color = Color3.fromRGB(255, 150, 40),
		boss = true,
		stats = { maxHp = 6800, attack = 60, range = 30, attackInterval = 1.8, critChance = 0.16, moveSpeed = 8 },
		-- All Together Now.
		special = { cooldown = 11, first = 6, statuses = {} },
	},

	-- Celestial Rush. Base hit and cadence here, targeting, follow-ups and conditional
	-- effects in BattleSim.fireCelestial. See BossRushDefinitions for the dossiers.
	Teflan = {
		name = "Teflan",
		color = Color3.fromRGB(90, 170, 230),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "ArmorBreak", every = 3 },
		special = { cooldown = 10, first = 5, hit = 1.2, statuses = {} },
		stats = { maxHp = 5600, attack = 52, attackInterval = 1.5, range = 30, moveSpeed = 8, critChance = 0.12 },
	},
	Hargender = {
		name = "Hargender",
		color = Color3.fromRGB(220, 180, 90),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Slow", chance = 0.3 },
		special = { cooldown = 10, first = 6, hit = 1.1, statuses = {} },
		stats = { maxHp = 5800, attack = 53, attackInterval = 1.4, range = 8, moveSpeed = 8, critChance = 0.12 },
	},
	Gameon = {
		name = "Gameon",
		color = Color3.fromRGB(150, 110, 220),
		origin = "Cosmic",
		boss = true,
		attackStatus = { effect = "Poison", chance = 0.35 },
		special = { cooldown = 11, first = 6, hit = 1.2, statuses = {} },
		stats = { maxHp = 6000, attack = 54, attackInterval = 1.5, range = 30, moveSpeed = 8, critChance = 0.12 },
	},
	Ezzon = {
		name = "Ezzon",
		color = Color3.fromRGB(70, 200, 180),
		origin = "Tech",
		boss = true,
		attackStatus = { effect = "Blind", every = 4, seconds = 3, strength = 0.3 },
		special = { cooldown = 10, first = 5, hit = 2.1, statuses = {} },
		stats = { maxHp = 6100, attack = 55, attackInterval = 1.5, range = 30, moveSpeed = 8, critChance = 0.14 },
	},
	Nezzran = {
		name = "Nezzran",
		color = Color3.fromRGB(240, 120, 70),
		origin = "Science",
		boss = true,
		attackStatus = { effect = "Bleed", chance = 0.3 },
		special = { cooldown = 10, first = 5, hit = 1.3, statuses = {} },
		stats = { maxHp = 6200, attack = 56, attackInterval = 1.3, range = 28, moveSpeed = 8, critChance = 0.14 },
	},
	Onege = {
		name = "Onege",
		color = Color3.fromRGB(120, 210, 90),
		origin = "Mutant",
		boss = true,
		attackStatus = { effect = "Burn", chance = 0.35 },
		special = { cooldown = 10, first = 6, hit = 1.1, statuses = {} },
		stats = { maxHp = 6300, attack = 57, attackInterval = 1.4, range = 8, moveSpeed = 8, critChance = 0.15 },
	},
	Zyraan = {
		name = "Zyraan",
		color = Color3.fromRGB(200, 70, 90),
		origin = "Skill",
		boss = true,
		attackStatus = { effect = "Stun", every = 5, seconds = 1 },
		special = { cooldown = 11, first = 6, hit = 1.2, statuses = {} },
		stats = { maxHp = 6400, attack = 58, attackInterval = 1.4, range = 8, moveSpeed = 8, critChance = 0.15 },
	},
	Tiamout = {
		name = "Tiamout",
		color = Color3.fromRGB(240, 200, 230),
		origin = "Mystic",
		boss = true,
		attackStatus = { effect = "Seal", every = 5 },
		special = { cooldown = 10, first = 5, hit = 1.3, statuses = {} },
		stats = { maxHp = 6500, attack = 59, attackInterval = 1.5, range = 30, moveSpeed = 8, critChance = 0.15 },
	},
	Scataan = {
		name = "Scataan",
		color = Color3.fromRGB(250, 220, 120),
		origin = "Cosmic",
		boss = true,
		attackStatus = { effect = "Weaken", chance = 0.3 },
		special = { cooldown = 11, first = 6, hit = 1.6, statuses = {} },
		stats = { maxHp = 6700, attack = 60, attackInterval = 1.5, range = 28, moveSpeed = 8, critChance = 0.16 },
	},
	Arish = {
		name = "Arish",
		color = Color3.fromRGB(255, 240, 200),
		origin = "Mystic",
		boss = true,
		attackStatus = { effect = "ArmorBreak", chance = 0.35 },
		special = { cooldown = 12, first = 6, hit = 0.65, statuses = {} },
		stats = { maxHp = 7000, attack = 62, attackInterval = 1.4, range = 8, moveSpeed = 8, critChance = 0.18 },
	},

	-- The World Bosses (docs/WORLD_BOSS.md, W1's kits, built in W5). Their HP is the shared pool, set
	-- by the fight (WorldBossRules.plan), so `maxHp` here is only a placeholder. Their attack follows
	-- the team's power (WorldBossConfig.ATTACK_AT_30K). The fight-clock twists are in BattleSim
	-- (tickWorld). All three are cosmic beings; origins are off in their fights.
	Galaxus = {
		name = "Galaxus",
		color = Color3.fromRGB(150, 90, 230),
		origin = "Cosmic",
		boss = true,
		-- Hunger: every 3rd bolt devours 25 energy.
		attackDrain = { every = 3, amount = 25 },
		-- Planet Eater: 1.6x his attack to every hero, and 15 energy devoured from each.
		special = { cooldown = 11, first = 6, hit = 1.6, drain = 15, statuses = {} },
		stats = { maxHp = 1000, attack = 58, attackInterval = 1.5, range = 30, moveSpeed = 8, critChance = 0.14 },
	},
	Infinity = {
		name = "Infinity",
		color = Color3.fromRGB(90, 150, 255),
		origin = "Cosmic",
		boss = true,
		-- Constellation: a star a comet, bursting at 4 for 1.2x his attack.
		constellation = { stars = 4, burst = 1.2 },
		-- Galaxy Collapse: 1.5x his attack to every hero, and a star on each.
		special = { cooldown = 11, first = 6, hit = 1.5, stars = 1, statuses = {} },
		stats = { maxHp = 1000, attack = 58, attackInterval = 1.4, range = 30, moveSpeed = 8, critChance = 0.14 },
	},
	-- Infinity's Star Twin (from 40 s): his HP and attack are set when it forms (BattleSim), no special.
	InfinityTwin = {
		name = "Star Twin",
		color = Color3.fromRGB(170, 210, 255),
		origin = "Cosmic",
		boss = false,
		constellation = { stars = 4, burst = 1.2 },
		look = "Infinity",
		ghost = true,
		stats = { maxHp = 1000, attack = 58, attackInterval = 1.4, range = 30, moveSpeed = 8, critChance = 0.14 },
	},
	TheAboveAll = {
		name = "The Above All",
		color = Color3.fromRGB(255, 215, 110),
		origin = "Cosmic",
		boss = true,
		-- Prism Light: every 3rd arrow also hits the two heroes behind for half.
		attackPierce = { every = 3, power = 0.5, count = 2 },
		-- Pillars of Creation: 1.5x his attack to every hero, and each Armor broken (20%, 4 s).
		special = {
			cooldown = 11,
			first = 6,
			hit = 1.5,
			statuses = { { effect = "ArmorBreak", to = "Team", seconds = 4, strength = 0.2 } },
		},
		stats = { maxHp = 1000, attack = 58, attackInterval = 1.5, range = 30, moveSpeed = 8, critChance = 0.14 },
	},
}

-- Every hero fights in Infinite as an enemy too (owner, 2026-12-13): a plain foe in any wave, and a
-- boss on the boss waves. Both are built here from HeroDefinitions, so a new hero gets them by
-- itself. (The numbers and the special's rules are Claude's proposals; BattleConfig.)

-- Ultimate shapes that pick one enemy: their effects go to the hero with the most energy, the
-- others' to every hero.
local SINGLE_SHAPES = { One = true, Focus = true, Weakest = true }
-- Who a status from an ultimate goes to: the enemies it hits (now the heroes) or the hero's own
-- side (now the boss's).
local AT_TARGETS = { Hit = true, FirstHit = true, OtherHits = true, Screen = true, Return = true, Finisher = true }
local AT_OWN_SIDE = { Self = true, Team = true }
-- A boss's hold lasts at most this long on every hero, or on the one with the most energy.
local HOLD_ON_TEAM = 1
local HOLD_ON_ONE = 1.5
-- No status from a special lasts longer than this, and a special gives at most this many.
local MAX_SECONDS = 6
local MAX_STATUSES = 3

type Target = "MostEnergy" | "Team" | "Allies"

-- The boss form's special: its ultimate turned against the heroes. It hits every hero if the
-- ultimate deals damage; a hold or a debuff from it goes to the heroes, and what it gave the hero's
-- own team (buffs, a heal, a shield) goes to the enemies.
local function bossSpecial(hero: HeroDefinitions.HeroDefinition): Special
	local ultimate = hero.ultimate
	local single = SINGLE_SHAPES[ultimate.shape] == true
	local onHeroes: Target = if single then "MostEnergy" else "Team"
	local statuses: { { effect: StatusEffects.Effect, to: Target, seconds: number?, strength: number? } } = {}
	local seen: { [string]: boolean } = {}
	local function give(effect: StatusEffects.Effect, to: Target, seconds: number?, strength: number?)
		if seen[effect] or #statuses >= MAX_STATUSES or effect == "Taunt" then
			return
		end
		seen[effect] = true
		local lasts = math.min(seconds or StatusEffects.DEFINITIONS[effect].seconds, MAX_SECONDS)
		if StatusEffects.HOLDS[effect] then
			lasts = math.min(lasts, if to == "Team" then HOLD_ON_TEAM else HOLD_ON_ONE)
		end
		table.insert(statuses, { effect = effect, to = to, seconds = lasts, strength = strength })
	end
	local hold = ultimate.hold
	if hold then
		give(hold, onHeroes, ultimate.seconds, nil)
	end
	for _, status in ultimate.statuses or {} do
		local buff = StatusEffects.DEFINITIONS[status.effect].buff
		if AT_TARGETS[status.to] and not buff then
			give(status.effect, onHeroes, status.seconds, status.strength)
		elseif AT_OWN_SIDE[status.to] and buff then
			give(status.effect, "Allies", status.seconds, status.strength)
		end
	end
	local seconds = ultimate.seconds
	local damageDealt, damageTaken, attackSpeed = ultimate.damageDealt, ultimate.damageTaken, ultimate.attackSpeed
	if damageDealt and damageDealt > 1 then
		give("Might", "Allies", seconds, damageDealt - 1)
	end
	if damageTaken and damageTaken < 1 then
		give("Guard", "Allies", seconds, 1 - damageTaken)
	end
	if attackSpeed and attackSpeed > 1 then
		give("Haste", "Allies", seconds, attackSpeed - 1)
	end
	local absorb = ultimate.absorb
	if absorb then
		give("Shield", "Allies", 8, absorb)
	end
	local heal = (ultimate.heal or 0) + (ultimate.selfHeal or 0)
	if heal > 0 then
		-- Its heal, given over 4 s.
		give("Regen", "Allies", 4, heal / 4)
	end
	local damages = ultimate.power > 0 or ultimate.hpLoss ~= nil or ultimate.giant ~= nil
	return {
		cooldown = BattleConfig.HERO_BOSS_COOLDOWN,
		first = BattleConfig.HERO_BOSS_FIRST,
		-- A support's ultimate that deals no damage only helps the enemies, unless it gave them nothing.
		hit = if damages or #statuses == 0 then BattleConfig.HERO_BOSS_HIT[hero.rarity] else nil,
		statuses = statuses,
	}
end

local function scaled(stats: BattleTypes.FighterStats, hp: number, attack: number): BattleTypes.FighterStats
	local copy = table.clone(stats)
	copy.maxHp = math.round(stats.maxHp * hp)
	copy.attack = math.round(stats.attack * attack * 10) / 10
	return copy
end

for heroId, hero in HeroDefinitions do
	EnemyDefinitions[BattleConfig.HERO_FOE_PREFIX .. heroId] = {
		name = hero.name,
		stats = scaled(hero.stats, BattleConfig.HERO_FOE_HP, BattleConfig.HERO_FOE_ATTACK),
		origin = hero.origin,
		color = hero.color,
		hero = heroId,
	}
	EnemyDefinitions[BattleConfig.HERO_BOSS_PREFIX .. heroId] = {
		name = hero.name,
		stats = scaled(hero.stats, BattleConfig.HERO_BOSS_HP, BattleConfig.HERO_BOSS_ATTACK),
		origin = hero.origin,
		color = hero.color,
		boss = true,
		special = bossSpecial(hero),
		hero = heroId,
	}
end

return EnemyDefinitions
