--!strict
-- Every piece of gear in the game, by id: the owner's 81 items, nine for each of their nine item
-- sheets (2026-12-10), and Reptile's Scaly Plate, a tenth for chapter 9 drawn on its own
-- (2026-12-13). Story mode's Act 1 has nine chapters (owner, 2026-12-11), and a piece's `act` is the
-- chapter that drops it (StoryRules.chapterGear; Claude's reading of the sheets). Their art is on
-- the owner's item sheets, one per chapter in src/assets/Story_Mode/Act_1/Chapter_N, in the same
-- order as the lists below, or for a piece added later its own picture there (tools/sprites cuts
-- them; SpriteSheets.gear).
--
-- A hero wears one piece in each slot: a weapon, armor and an accessory. Every piece has stats and a
-- passive; Mythic and rarer pieces also have an ability (Ability). Claude plans them all in docs/GEAR_PLAN.md
-- (numbers in tools/gear/gear_plan.py; the owner gave the gear design to Claude, 2026-12-12).
--
-- `stats` share the piece's points (GearConfig.RARITY_POINTS by rarity; the act doesn't change
-- them, owner 2026-12-10) out by weight. A weapon's main stat is attack (weight 1) and an armor's
-- max HP (weight 1), each with one extra stat that fits the piece (weight 0.3); an accessory has two
-- stats that fit it (weight 0.65 each). So every piece is worth the same 1.3 times its points.
-- Between them the pieces use all ten stats. A piece's grade scales its stats (GearStats).
--
-- `passive` is made like a hero's (Features/Heroes/Passives) and worth half the piece's points
-- (owner, 2026-12-12). The numbers here are at the best roll (quality 1, the top of S); a piece's
-- grade scales its passive's strengths (Passives.scaled), its power-up level doesn't. Names keep the
-- owner's words, with typos fixed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)

-- A Mythic (or rarer) piece's ability (docs/GEAR_PLAN.md, "The Mythic abilities"), one per piece
-- (owner, 2026-12-12). In battle it has its own square above the wearer's card and fires its
-- `effects` (made like a passive's, Features/Heroes/Passives, run by PassiveRunner.ability) once its
-- `cooldown` has run, when the square is tapped or by itself with AUTO. Its numbers are at the best
-- roll: the piece's grade scales its strengths as it does the passive's (Passives.scaledEffects),
-- not its cooldown. Its scene on the screen comes with build step 4 (G2, G3).
export type Ability = {
	name: string,
	cooldown: number,
	effects: { Passives.Effect },
}

export type GearDefinition = {
	name: string,
	slot: GearTypes.Slot,
	-- The same rarities as heroes and pets. The raid ladder also includes a Divine piece.
	rarity: HeroDefinitions.Rarity,
	-- Story chapter 1 to 9, or 0 for Celestial Rush, Origin Boss, World Boss and raid gear.
	-- The chapter doesn't affect a piece's strength.
	act: number,
	-- Each stat's weight (see above).
	stats: { [GearTypes.Stat]: number },
	-- What it does in battle for the hero wearing it, at the best roll (see above).
	passive: Passives.Passive?,
	-- Mythic and rarer pieces: its ability (see Ability).
	ability: Ability?,
	-- An Origin Boss piece's origin: on a hero of it, its passive is 1.25x (GearStats.passiveStrength).
	origin: string?,
}

local GearDefinitions: { [string]: GearDefinition } = {
	-- Act 1 (Cowseye).
	BaseballBat = {
		name = "Baseball Bat",
		slot = "Weapon",
		rarity = "Rare",
		act = 1,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Sweet Spot",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.2 },
					effects = { { kind = "Mod", stat = "damage", value = 0.55 } },
				},
			},
		},
	},
	BrassKnuckles = {
		name = "Brass Knuckles",
		slot = "Weapon",
		rarity = "Rare",
		act = 1,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Double Tap",
			blocks = {
				{ on = "Attack", every = 3, effects = { { kind = "Strike", to = "Target", power = 0.35 } } },
			},
		},
	},
	StreetFighterJacket = {
		name = "Street Fighter Jacket",
		slot = "Armor",
		rarity = "Rare",
		act = 1,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Duck and Weave",
			blocks = { { on = "Dodge", effects = { { kind = "Empower", attacks = 1, value = 1.1 } } } },
		},
	},
	GangBandana = {
		name = "Gang Bandana",
		slot = "Accessory",
		rarity = "Rare",
		act = 1,
		stats = { critChance = 0.65, energyGain = 0.65 },
		passive = {
			name = "Street Cred",
			blocks = {
				{ on = "Kill", effects = { { kind = "Energy", amount = 10 } } },
			},
		},
	},
	ReinforcedCrowbar = {
		name = "Reinforced Crowbar",
		slot = "Weapon",
		rarity = "Epic",
		act = 1,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Pry Open",
			blocks = {
				{
					on = "Attack",
					when = { firstHit = true },
					effects = { { kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.1, seconds = 2 } },
				},
			},
		},
	},
	VigilanteVest = {
		name = "Vigilante Vest",
		slot = "Armor",
		rarity = "Epic",
		act = 1,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Step In",
			blocks = {
				{
					on = "AllyBelow",
					share = 0.5,
					others = true,
					once = "Wave",
					effects = {
						{ kind = "Status", effect = "Taunt", to = "Self", seconds = 3 },
						{ kind = "Status", effect = "Guard", to = "Self", strength = 0.3, seconds = 3 },
					},
				},
			},
		},
	},
	CowseyesThrowingCards = {
		name = "Cowseye's Throwing Cards",
		slot = "Weapon",
		rarity = "Legendary",
		act = 1,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Stacked Deck",
			blocks = {
				{
					on = "Kill",
					by = "Hit",
					effects = { { kind = "Buff", stat = "critChance", value = 0.11, seconds = 4 } },
				},
			},
		},
	},
	CowseyesMask = {
		name = "Cowseye's Mask",
		slot = "Armor",
		rarity = "Legendary",
		act = 1,
		stats = { maxHp = 1, critChance = 0.3 },
		passive = {
			name = "Center the Sight",
			blocks = {
				{
					on = "Crit",
					once = "Wave",
					loud = true,
					effects = { { kind = "Status", effect = "Might", to = "Self", seconds = 6, strength = 0.25 } },
				},
			},
		},
	},
	CowseyesAdamantiumSai = {
		name = "Cowseye's Adamantium Sai",
		slot = "Weapon",
		rarity = "Mythic",
		act = 1,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Pin Down",
			blocks = {
				{
					on = "Crit",
					effects = {
						{ kind = "Status", effect = "Slow", to = "Target", seconds = 2, strength = 0.3 },
						{ kind = "Status", effect = "ArmorBreak", to = "Target", seconds = 2, strength = 0.1 },
					},
				},
			},
		},
		ability = {
			name = "Snap Decision",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "Front", power = 1.8 },
				{ kind = "Status", effect = "Bleed", to = "Struck", strength = 0.08, seconds = 4 },
				{ kind = "Strike", to = "LeastHp", power = 2.2 },
				{ kind = "Status", effect = "Bleed", to = "Struck", strength = 0.08, seconds = 4 },
				{ kind = "Strike", to = "Back", power = 2.6 },
				{ kind = "Status", effect = "Bleed", to = "Struck", strength = 0.08, seconds = 4 },
			},
		},
	},

	-- Act 2 (Bosspin).
	TommyGun = {
		name = "Tommy Gun",
		slot = "Weapon",
		rarity = "Rare",
		act = 2,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Long Burst",
			blocks = {
				{ on = "Attack", every = 5, effects = { { kind = "Strike", to = "AllInPlace", power = 0.2 } } },
			},
		},
	},
	MafiaSuit = {
		name = "Mafia Suit",
		slot = "Armor",
		rarity = "Rare",
		act = 2,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Keep It Buttoned",
			blocks = { { on = "Hit", cooldown = 6, effects = { { kind = "Halve" } } } },
		},
	},
	GoldenWatch = {
		name = "Golden Watch",
		slot = "Accessory",
		rarity = "Rare",
		act = 2,
		stats = { attackSpeed = 0.65, energyGain = 0.65 },
		passive = {
			name = "On the Minute",
			blocks = {
				{ on = "Timer", seconds = 12, effects = { { kind = "Energy", amount = 8 } } },
			},
		},
	},
	BodyguardVest = {
		name = "Bodyguard Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 2,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Under the Jacket",
			blocks = {
				{
					on = "AllyBelow",
					share = 0.4,
					others = true,
					effects = { { kind = "Status", effect = "Shield", to = "Ally", strength = 0.06 } },
				},
			},
		},
	},
	EnforcersKnuckles = {
		name = "Enforcer's Knuckles",
		slot = "Weapon",
		rarity = "Epic",
		act = 2,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Shakedown",
			blocks = {
				{
					on = "Always",
					when = { targetTough = true },
					effects = { { kind = "Mod", stat = "damage", value = 0.3 } },
				},
			},
		},
	},
	SyndicateSignetRing = {
		name = "Syndicate Signet Ring",
		slot = "Accessory",
		rarity = "Epic",
		act = 2,
		stats = { attack = 0.65, special = 0.65 },
		passive = {
			name = "Pay Up",
			blocks = { { on = "Kill", effects = { { kind = "Energy", to = "Team", amount = 3.5 } } } },
		},
	},
	BosspinsWhiteSuit = {
		name = "Bosspin's White Suit",
		slot = "Armor",
		rarity = "Legendary",
		act = 2,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Untouchable Entrance",
			blocks = {
				{
					on = "WaveStart",
					effects = {
						{ kind = "Status", effect = "Shield", to = "Self", strength = 0.08 },
						{ kind = "Status", effect = "Guard", to = "Self", seconds = 3, strength = 0.1 },
					},
				},
			},
		},
	},
	BosspinsDiamondRing = {
		name = "Bosspin's Diamond Ring",
		slot = "Accessory",
		rarity = "Legendary",
		act = 2,
		stats = { critChance = 0.65, critDamage = 0.65 },
		passive = {
			name = "Diamond Due",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "AllInPlace", seconds = 4, strength = 0.1 },
					},
				},
			},
		},
	},
	BosspinsEnergyCane = {
		name = "Bosspin's Energy Cane",
		slot = "Weapon",
		rarity = "Mythic",
		act = 2,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Collect on Contact",
			blocks = {
				{
					on = "Kill",
					by = "Hit",
					effects = {
						{ kind = "Energy", to = "Self", amount = 8 },
						{ kind = "Strike", to = "MostHp", power = 1.2 },
					},
				},
			},
		},
		ability = {
			name = "Protection Racket",
			cooldown = 22,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.08 },
				{ kind = "Status", effect = "Seal", to = "AllInPlace", seconds = 4 },
			},
		},
	},

	-- Act 3 (Cross Skeleton).
	CombatKnife = {
		name = "Combat Knife",
		slot = "Weapon",
		rarity = "Rare",
		act = 3,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Find the Seam",
			blocks = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Bleed", to = "Target", strength = 0.18, seconds = 4 } },
				},
			},
		},
	},
	TacticalHelmet = {
		name = "Tactical Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 3,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Radio Check",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "MostHp", seconds = 3, strength = 0.12 },
					},
				},
			},
		},
	},
	RiotShield = {
		name = "Riot Shield",
		slot = "Accessory",
		rarity = "Rare",
		act = 3,
		stats = { damageReduction = 0.65, maxHp = 0.65 },
		passive = {
			name = "Visor Down",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damageTaken", value = -0.08, when = { attackerRanged = true } },
					},
				},
			},
		},
	},
	CombatMedicPouch = {
		name = "Combat Medic Pouch",
		slot = "Accessory",
		rarity = "Rare",
		act = 3,
		stats = { maxHp = 0.65, energyGain = 0.65 },
		passive = {
			name = "Field Dressing",
			blocks = { { on = "Always", when = { selfBelow = 0.5 }, effects = { { kind = "Regen", share = 0.012 } } } },
		},
	},
	MercenaryAssaultRifle = {
		name = "Mercenary Assault Rifle",
		slot = "Weapon",
		rarity = "Epic",
		act = 3,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Three-Round Burst",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.18 },
					effects = {
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
					},
				},
			},
		},
	},
	ReinforcedTacticalArmor = {
		name = "Reinforced Tactical Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 3,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Last Plate",
			blocks = {
				{
					on = "HpBelow",
					share = 0.3,
					effects = {
						{ kind = "Strike", to = "Front", power = 0.35 },
						{ kind = "Status", effect = "Guard", to = "Self", seconds = 3, strength = 0.15 },
					},
				},
			},
		},
	},
	CrossSkeletonsSkullMask = {
		name = "Cross Skeleton's Skull Mask",
		slot = "Accessory",
		rarity = "Legendary",
		act = 3,
		stats = { attack = 0.65, critDamage = 0.65 },
		passive = {
			name = "Last Rites",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.4, when = { targetBelow = 0.4 } } },
				},
			},
		},
	},
	CrossSkeletonsExoskeleton = {
		name = "Cross Skeleton's Exoskeleton",
		slot = "Armor",
		rarity = "Legendary",
		act = 3,
		stats = { maxHp = 1, attack = 0.3 },
		passive = {
			name = "Load-Bearing Frame",
			blocks = {
				{
					on = "Hit",
					effects = { { kind = "Stack", stat = "damageTaken", value = -0.02, max = -0.1, scope = "Wave" } },
				},
			},
		},
	},
	CrossSkeletonsPowerGauntlets = {
		name = "Cross Skeleton's Power Gauntlets",
		slot = "Weapon",
		rarity = "Mythic",
		act = 3,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Redline",
			blocks = { { on = "WaveStart", effects = { { kind = "Empower", attacks = 3, value = 1.1 } } } },
		},
		ability = {
			name = "Bunker Buster",
			cooldown = 25,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 0.8 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.75 },
				{ kind = "Strike", to = "MostHp", power = 3 },
			},
		},
	},

	-- Act 4 (Jobmaster, Cold Soldier).
	HydraRifle = {
		name = "HYDRA Rifle",
		slot = "Weapon",
		rarity = "Rare",
		act = 4,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Tracer Paint",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "Target", seconds = 3.5, strength = 0.1 },
					},
				},
			},
		},
	},
	HydraCombatHelmet = {
		name = "HYDRA Combat Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 4,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Dig In",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.1 } },
				},
			},
		},
	},
	HydraBattleVest = {
		name = "HYDRA Battle Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 4,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Rally Plate",
			blocks = {
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.06 } },
				},
			},
		},
	},
	OfficersInsignia = {
		name = "Officer's Insignia",
		slot = "Accessory",
		rarity = "Rare",
		act = 4,
		stats = { energyGain = 0.65, special = 0.65 },
		passive = {
			name = "Chain of Command",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Energy", to = "Self", amount = 2.5 } } },
			},
		},
	},
	HydraHeavyCannon = {
		name = "HYDRA Heavy Cannon",
		slot = "Weapon",
		rarity = "Epic",
		act = 4,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Bore Charge",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 0.4 },
						{ kind = "Strike", to = "MostHp", power = 0.5 },
					},
				},
			},
		},
	},
	JobmastersSword = {
		name = "Jobmaster's Sword",
		slot = "Weapon",
		rarity = "Epic",
		act = 4,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Parry",
			blocks = {
				{
					on = "Hit",
					cooldown = 4,
					effects = {
						{
							kind = "Charge",
							effects = {
								{ kind = "Status", effect = "Weaken", to = "Target", seconds = 2, strength = 0.13 },
							},
						},
					},
				},
			},
		},
	},
	JobmastersShield = {
		name = "Jobmaster's Shield",
		slot = "Accessory",
		rarity = "Legendary",
		act = 4,
		stats = { damageReduction = 0.65, dodge = 0.65 },
		passive = {
			name = "Counter Read",
			blocks = {
				{
					on = "Dodge",
					effects = {
						{ kind = "Strike", to = "Attacker", power = 1.3 },
						{ kind = "Status", effect = "Shield", to = "Self", strength = 0.06 },
					},
				},
			},
		},
	},
	ColdSoldiersMask = {
		name = "Cold Soldier's Mask",
		slot = "Accessory",
		rarity = "Legendary",
		act = 4,
		stats = { critChance = 0.65, dodge = 0.65 },
		passive = {
			name = "Cold Start",
			blocks = {
				{
					on = "Always",
					when = { waveTime = 5 },
					effects = {
						{ kind = "Mod", stat = "critChance", value = 0.1 },
						{ kind = "Mod", stat = "attackSpeed", value = 0.06 },
					},
				},
			},
		},
	},
	ColdSoldiersBionicArm = {
		name = "Cold Soldier's Bionic Arm",
		slot = "Weapon",
		rarity = "Mythic",
		act = 4,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Bullet Catch",
			blocks = {
				{
					on = "Hit",
					when = { attackerRanged = true, chance = 0.5 },
					effects = { { kind = "Halve" }, { kind = "Strike", to = "Attacker", power = 1.5 } },
				},
			},
		},
		ability = {
			name = "Dead-Stop Piston",
			cooldown = 18,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Self", strength = 0.1 },
				{ kind = "Strike", to = "Front", power = 3 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.2, seconds = 3 },
			},
		},
	},

	-- Act 5 (Red Skeleton).
	HydraEnergyPistol = {
		name = "HYDRA Energy Pistol",
		slot = "Weapon",
		rarity = "Rare",
		act = 5,
		stats = { attack = 1, energyGain = 0.3 },
		passive = {
			name = "Return Current",
			blocks = {
				{ on = "Attack", every = 3, effects = { { kind = "Energy", amount = 2.5 } } },
			},
		},
	},
	ScientistsGoggles = {
		name = "Scientist's Goggles",
		slot = "Accessory",
		rarity = "Rare",
		act = 5,
		stats = { critChance = 0.65, critDamage = 0.65 },
		passive = {
			name = "Weak Point",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.2, when = { targetDebuffs = 1 } } },
				},
			},
		},
	},
	ExperimentalCombatSuit = {
		name = "Experimental Combat Suit",
		slot = "Armor",
		rarity = "Rare",
		act = 5,
		stats = { maxHp = 1, lifesteal = 0.3 },
		passive = {
			name = "Stress Test",
			blocks = {
				{ on = "HpBelow", share = 0.6, effects = { { kind = "Energy", amount = 8 } } },
			},
		},
	},
	EnergyCell = {
		name = "Energy Cell",
		slot = "Accessory",
		rarity = "Rare",
		act = 5,
		stats = { energyGain = 0.65, special = 0.65 },
		passive = {
			name = "Charge Ramp",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "energy", value = 0.01, max = 0.08, scope = "Wave" } },
				},
			},
		},
	},
	TesseractPoweredRifle = {
		name = "Tesseract-Powered Rifle",
		slot = "Weapon",
		rarity = "Epic",
		act = 5,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Overexposed",
			blocks = {
				{
					on = "Timer",
					seconds = 5,
					effects = { { kind = "Status", effect = "Burn", to = "MostHp", strength = 0.18, seconds = 4 } },
				},
			},
		},
	},
	SuperSoldierArmor = {
		name = "Super Soldier Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 5,
		stats = { maxHp = 1, attackSpeed = 0.3 },
		passive = {
			name = "Powered Joints",
			blocks = {
				{
					on = "Hit",
					effects = { { kind = "Stack", stat = "attackSpeed", value = 0.03, max = 0.09, scope = "Wave" } },
				},
			},
		},
	},
	SuperSoldierSerum = {
		name = "Super Soldier Serum",
		slot = "Accessory",
		rarity = "Legendary",
		act = 5,
		stats = { maxHp = 0.65, attack = 0.65 },
		passive = {
			name = "Second Wind Dose",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Heal", share = 0.06 },
						{ kind = "Status", effect = "Haste", to = "Self", seconds = 4, strength = 0.1 },
					},
				},
			},
		},
	},
	RedSkeletonsCommandCoat = {
		name = "Red Skeleton's Command Coat",
		slot = "Armor",
		rarity = "Legendary",
		act = 5,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Field Directive",
			blocks = {
				{ on = "OwnUltimate", loud = true, effects = { { kind = "Energy", to = "Others", amount = 6 } } },
			},
		},
	},
	TesseractFragment = {
		name = "Tesseract Fragment",
		slot = "Weapon",
		rarity = "Mythic",
		act = 5,
		stats = { attack = 1, energyGain = 0.3 },
		passive = {
			name = "Three Bright Faces",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "damage", value = 0.05, max = 0.2, scope = "Wave" } },
				},
			},
		},
		ability = {
			name = "Blue Room",
			cooldown = 30,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.5 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.15, seconds = 3 },
			},
		},
	},

	-- Act 6 (Zapper, Rino).
	SteelSledgehammer = {
		name = "Steel Sledgehammer",
		slot = "Weapon",
		rarity = "Rare",
		act = 6,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Ringing Blow",
			blocks = {
				{ on = "Crit", effects = { { kind = "Status", effect = "Stun", to = "Target", seconds = 0.4 } } },
			},
		},
	},
	IndustrialHelmet = {
		name = "Industrial Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 6,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Hard-Hat Reflex",
			blocks = {
				{
					on = "Hit",
					once = "Wave",
					effects = { { kind = "Status", effect = "Guard", to = "Self", seconds = 4, strength = 0.1 } },
				},
			},
		},
	},
	ReinforcedSteelVest = {
		name = "Reinforced Steel Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 6,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Angled Ribs",
			blocks = {
				{ on = "Hit", effects = { { kind = "Strike", to = "Attacker", power = 0.14 } } },
			},
		},
	},
	HydraulicBracers = {
		name = "Hydraulic Bracers",
		slot = "Accessory",
		rarity = "Rare",
		act = 6,
		stats = { attack = 0.65, attackSpeed = 0.65 },
		passive = {
			name = "Pressure Release",
			blocks = {
				{
					on = "Kill",
					effects = { { kind = "Status", effect = "Haste", to = "Self", strength = 0.2, seconds = 3 } },
				},
			},
		},
	},
	SeismicHammer = {
		name = "Seismic Hammer",
		slot = "Weapon",
		rarity = "Epic",
		act = 6,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Tremor",
			blocks = { { on = "Kill", by = "Hit", effects = { { kind = "Strike", to = "AllInPlace", power = 0.37 } } } },
		},
	},
	ZappersInsulatedSuit = {
		name = "Zapper's Insulated Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 6,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Ground Fault",
			blocks = {
				{
					on = "Hit",
					every = 5,
					effects = {
						{
							kind = "Curse",
							to = "Attacker",
							seconds = 3,
							pool = {
								{ effect = "Weaken", strength = 0.15 },
								{ effect = "Slow", strength = 0.2 },
								{ effect = "Blind", strength = 0.15 },
							},
						},
					},
				},
			},
		},
	},
	ZappersVibroGauntlets = {
		name = "Zapper's Vibro-Gauntlets",
		slot = "Weapon",
		rarity = "Legendary",
		act = 6,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Resonance",
			blocks = {
				{
					on = "OwnUltimate",
					effects = { { kind = "Buff", stat = "attackSpeed", value = 0.21, seconds = 5 } },
				},
			},
		},
	},
	RinosHorn = {
		name = "Rino's Horn",
		slot = "Armor",
		rarity = "Legendary",
		act = 6,
		stats = { maxHp = 1, attack = 0.3 },
		passive = {
			name = "Thick Hide",
			blocks = {
				{
					on = "Hit",
					once = "Wave",
					effects = { { kind = "Halve" }, { kind = "Energy", to = "Self", amount = 12 } },
				},
			},
		},
	},
	RinosArmoredExoskeleton = {
		name = "Rino's Armored Exoskeleton",
		slot = "Armor",
		rarity = "Mythic",
		act = 6,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Armor Plated",
			blocks = {
				{ on = "Always", effects = { { kind = "Immune", list = { "Stun", "Slow" } } } },
				{
					on = "Hit",
					every = 4,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.05 } },
				},
			},
		},
		ability = {
			name = "Spiked Plates",
			cooldown = 25,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 5 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.3, seconds = 5 },
				{ kind = "Status", effect = "Reflect", to = "Team", strength = 0.4, seconds = 5 },
			},
		},
	},

	-- Act 7 (Condor, Gravelman, Electric).
	ShockBaton = {
		name = "Shock Baton",
		slot = "Weapon",
		rarity = "Rare",
		act = 7,
		stats = { attack = 1, energyGain = 0.3 },
		passive = {
			name = "Static Build",
			blocks = {
				{
					on = "AnyKill",
					effects = {
						{
							kind = "Charge",
							effects = { { kind = "Status", effect = "Seal", to = "Target", seconds = 1.2 } },
						},
					},
				},
			},
		},
	},
	InsulatedArmor = {
		name = "Insulated Armor",
		slot = "Armor",
		rarity = "Rare",
		act = 7,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Grounded",
			blocks = {
				{ on = "Always", effects = { { kind = "Immune", list = { "Stun" } } } },
			},
		},
	},
	HighVoltageCapacitor = {
		name = "High-Voltage Capacitor",
		slot = "Accessory",
		rarity = "Rare",
		act = 7,
		stats = { energyGain = 0.65, critChance = 0.65 },
		passive = {
			name = "Peak Charge",
			blocks = {
				{ on = "Crit", once = "Wave", effects = { { kind = "Energy", amount = 7 } } },
			},
		},
	},
	ElectricalResistanceBoots = {
		name = "Electrical Resistance Boots",
		slot = "Armor",
		rarity = "Rare",
		act = 7,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Quick Step",
			blocks = {
				{
					on = "Dodge",
					effects = { { kind = "Status", effect = "Haste", to = "Self", strength = 0.15, seconds = 3 } },
				},
			},
		},
	},
	CondorsFlightHelmet = {
		name = "Condor's Flight Helmet",
		slot = "Armor",
		rarity = "Epic",
		act = 7,
		stats = { maxHp = 1, critChance = 0.3 },
		passive = {
			name = "Dive Sight",
			blocks = {
				{
					on = "Always",
					when = { afterUltimate = 4 },
					effects = { { kind = "Mod", stat = "critChance", value = 0.12 } },
				},
			},
		},
	},
	GravelmansSandstoneFist = {
		name = "Gravelman's Sandstone Fist",
		slot = "Weapon",
		rarity = "Epic",
		act = 7,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Grit in the Eyes",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.2 },
					effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.2, seconds = 2 } },
				},
			},
		},
	},
	CondorsMechanicalWings = {
		name = "Condor's Mechanical Wings",
		slot = "Armor",
		rarity = "Legendary",
		act = 7,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Slipstream",
			blocks = {
				{
					on = "Dodge",
					effects = { { kind = "Status", effect = "Haste", to = "Team", strength = 0.09, seconds = 3 } },
				},
			},
		},
	},
	GravelmansLivingSandCore = {
		name = "Gravelman's Living Sand Core",
		slot = "Accessory",
		rarity = "Legendary",
		act = 7,
		stats = { maxHp = 0.65, damageReduction = 0.65 },
		passive = {
			name = "Shifting Sands",
			blocks = { { on = "Always", effects = { { kind = "Regen", share = 0.008 } } } },
		},
	},
	ElectricsLightningCore = {
		name = "Electric's Lightning Core",
		slot = "Accessory",
		rarity = "Mythic",
		act = 7,
		stats = { attackSpeed = 0.65, special = 0.65 },
		passive = {
			name = "Arc Relay",
			blocks = {
				{
					on = "AnyUltimate",
					effects = {
						{ kind = "Strike", to = "Random", power = 0.3 },
						{ kind = "Strike", to = "Random", power = 0.3 },
						{ kind = "Strike", to = "Random", power = 0.3 },
					},
				},
			},
		},
		ability = {
			name = "Circuit Breaker",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 3.5 },
				{ kind = "Status", effect = "Seal", to = "Struck", seconds = 4 },
				{ kind = "Energy", to = "Others", amount = 8 },
			},
		},
	},

	-- Act 8 (Stinger, Enigma, Dr. Squid).
	RoboticClaw = {
		name = "Robotic Claw",
		slot = "Weapon",
		rarity = "Rare",
		act = 8,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Grip Check",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = { { kind = "Status", effect = "Slow", to = "Target", seconds = 2.5, strength = 0.2 } },
				},
			},
		},
	},
	TitaniumPlating = {
		name = "Titanium Plating",
		slot = "Armor",
		rarity = "Rare",
		act = 8,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Panel Reset",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.03 } },
				},
				{
					on = "Timer",
					seconds = 10,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.03 } },
				},
			},
		},
	},
	TargetingVisor = {
		name = "Targeting Visor",
		slot = "Accessory",
		rarity = "Rare",
		act = 8,
		stats = { critChance = 0.65, attack = 0.65 },
		passive = {
			name = "Lock On",
			blocks = {
				{ on = "Attack", when = { firstHit = true }, effects = { { kind = "Crit" } } },
			},
		},
	},
	RepairModule = {
		name = "Repair Module",
		slot = "Accessory",
		rarity = "Rare",
		act = 8,
		stats = { maxHp = 0.65, lifesteal = 0.65 },
		passive = {
			name = "Salvage",
			blocks = { { on = "Kill", effects = { { kind = "Heal", to = "Self", share = 0.055 } } } },
		},
	},
	StingersArmoredSuit = {
		name = "Stinger's Armored Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 8,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Carapace Snap",
			blocks = {
				{
					on = "Hit",
					every = 4,
					effects = {
						{ kind = "Strike", to = "Attacker", power = 0.4 },
						{ kind = "Status", effect = "Slow", to = "Attacker", seconds = 2, strength = 0.1 },
					},
				},
			},
		},
	},
	EnigmasHolographicProjector = {
		name = "Enigma's Holographic Projector",
		slot = "Accessory",
		rarity = "Epic",
		act = 8,
		stats = { dodge = 0.65, energyGain = 0.65 },
		passive = {
			name = "Mirror Trick",
			blocks = {
				{
					on = "Dodge",
					effects = {
						{
							kind = "Curse",
							to = "Attacker",
							seconds = 3.5,
							pool = {
								{ effect = "ArmorBreak", strength = 0.2 },
								{ effect = "Slow", strength = 0.25 },
								{ effect = "Moonless", strength = 0.2 },
							},
						},
					},
				},
			},
		},
	},
	StingersMechanicalTail = {
		name = "Stinger's Mechanical Tail",
		slot = "Weapon",
		rarity = "Legendary",
		act = 8,
		stats = { attack = 1, lifesteal = 0.3 },
		passive = {
			name = "Nerve Drain",
			blocks = {
				{
					on = "Crit",
					effects = {
						{ kind = "Status", effect = "Seal", to = "Target", seconds = 3 },
						{ kind = "Heal", share = 0.03 },
					},
				},
			},
		},
	},
	EnigmasIllusionHelmet = {
		name = "Enigma's Illusion Helmet",
		slot = "Armor",
		rarity = "Legendary",
		act = 8,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Wrong Silhouettes",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Cleanse", to = "Self", count = 1 },
						{ kind = "Buff", stat = "dodge", value = 0.1, seconds = 5 },
					},
				},
			},
		},
	},
	DrSquidsMechanicalArms = {
		name = "Dr. Squid's Mechanical Arms",
		slot = "Weapon",
		rarity = "Mythic",
		act = 8,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Extra Hands",
			blocks = {
				{
					on = "Hit",
					once = "Wave",
					effects = {
						{ kind = "Status", effect = "Taunt", to = "Self", seconds = 3 },
						{ kind = "Status", effect = "Regen", to = "Self", seconds = 4, strength = 0.025 },
					},
				},
			},
		},
		ability = {
			name = "Four-Point Lock",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "Front", power = 1.6 },
				{ kind = "Strike", to = "Back", power = 1.6 },
				{ kind = "Strike", to = "Front", power = 1.6 },
				{ kind = "Strike", to = "Back", power = 1.6 },
				{ kind = "Status", effect = "Slow", to = "Front", strength = 0.15, seconds = 4 },
				{ kind = "Status", effect = "Slow", to = "Back", strength = 0.15, seconds = 4 },
			},
		},
	},

	-- Act 9 (Hob, Green Imp, Mister Positive, the Symbiote).
	OscorpPlasmaRifle = {
		name = "Oscorp Plasma Rifle",
		slot = "Weapon",
		rarity = "Rare",
		act = 9,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Heat Sink",
			blocks = {
				{
					on = "Kill",
					effects = { { kind = "Stack", stat = "damage", value = 0.01, max = 0.05, scope = "Battle" } },
				},
			},
		},
	},
	InnerDemonMask = {
		name = "Inner Demon Mask",
		slot = "Accessory",
		rarity = "Rare",
		act = 9,
		stats = { critDamage = 0.65, lifesteal = 0.65 },
		passive = {
			name = "Bared Teeth",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "critChance", value = 0.08 } },
				},
			},
		},
	},
	OscorpExperimentalArmor = {
		name = "Oscorp Experimental Armor",
		slot = "Armor",
		rarity = "Rare",
		act = 9,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Reactive Lining",
			blocks = {
				{
					on = "Hit",
					every = 4,
					effects = {
						{ kind = "Cleanse", to = "Self", count = 1 },
						{ kind = "Heal", to = "Self", share = 0.012 },
					},
				},
			},
		},
	},
	CorruptedEnergyCrystal = {
		name = "Corrupted Energy Crystal",
		slot = "Accessory",
		rarity = "Epic",
		act = 9,
		stats = { energyGain = 0.65, special = 0.65 },
		passive = {
			name = "Fault Line",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Strike", to = "MostHp", power = 0.55 } } },
			},
		},
	},
	HobsFlamingSword = {
		name = "Hob's Flaming Sword",
		slot = "Weapon",
		rarity = "Epic",
		act = 9,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Wildfire",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.1, seconds = 4 } },
				},
				{
					on = "AnyKill",
					when = { fallenHad = "Burn" },
					effects = { { kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.1, seconds = 3 } },
				},
			},
		},
	},
	GreenImpsPumpkinBombs = {
		name = "Green Imp's Pumpkin Bombs",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Three Mean Grins",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Strike", to = "Random", power = 0.9 },
						{ kind = "Strike", to = "Random", power = 0.9 },
						{ kind = "Strike", to = "Random", power = 0.9 },
					},
				},
			},
		},
	},
	MisterPositivesDarkEnergyBlade = {
		name = "Mister Positive's Dark Energy Blade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		stats = { attack = 1, lifesteal = 0.3 },
		passive = {
			name = "Negative Edge",
			blocks = {
				{
					on = "Attack",
					when = { firstHit = true },
					effects = { { kind = "Status", effect = "Weaken", to = "Target", seconds = 3, strength = 0.15 } },
				},
			},
		},
	},
	GreenImpsGlider = {
		name = "Green Imp's Glider",
		slot = "Accessory",
		rarity = "Mythic",
		act = 9,
		stats = { attackSpeed = 0.65, dodge = 0.65 },
		passive = {
			name = "Pedal Down",
			blocks = {
				{
					on = "WaveStart",
					effects = {
						{ kind = "Status", effect = "Haste", to = "Self", strength = 0.2, seconds = 4 },
						{ kind = "Energy", to = "Self", amount = 8 },
					},
				},
			},
		},
		ability = {
			name = "Buzzsaw Flyby",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2 },
				{ kind = "Status", effect = "Haste", to = "Self", strength = 0.2, seconds = 3 },
			},
		},
	},
	SymbiotesLivingArmor = {
		name = "Symbiote's Living Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 9,
		stats = { maxHp = 1, lifesteal = 0.3 },
		passive = {
			name = "Feed and Cling",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "lifesteal", value = 0.045 } } },
				{ on = "WouldFall", once = "Wave", effects = { { kind = "Restore", share = 0.1 } } },
			},
		},
		ability = {
			name = "Black Graft",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Heal", to = "Self", share = 0.1 },
				{ kind = "Status", effect = "Shield", to = "Self", strength = 0.07 },
			},
		},
	},
	-- Added after the sheet (owner, 2026-12-13: an armor for the last chapter, Epic; first asked as a
	-- Legendary, then "make it epic instead"); its art is its own picture,
	-- chapter9_item_scaly_plate.webp. The owner named it.
	ReptilesScalyPlate = {
		name = "Reptile's Scaly Plate",
		slot = "Armor",
		rarity = "Epic",
		act = 9,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Shed Skin",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Cleanse", to = "Self", count = 1 },
						{ kind = "Status", effect = "Shield", to = "Self", strength = 0.03 },
						{ kind = "Status", effect = "Guard", to = "Self", seconds = 3, strength = 0.1 },
					},
				},
			},
		},
	},
	-- Boss Rush (Celestial Rush, owner 2026-12-13): four pieces for each of its ten bosses, the last
	-- four drawn on src/assets/Boss_Rush/<boss>_items.png: three Secret and one Divine, with at least
	-- three Divine weapons, armors and accessories. `act` 0 is Boss Rush: a boss win only rarely
	-- drops one (BossRushConfig.DROP_ODDS), and the Divine can also be crafted with Celestial Seeds
	-- (BossRushConfig.CRAFT_SEEDS). The owner named them; their passives and abilities are Claude's
	-- (docs/GEAR_PLAN.md, "Boss Rush").
	-- Teflan.
	MeridianRiftLance = {
		name = "Meridian Rift Lance",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Rift Line",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllBehind", power = 0.9 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.04 } } },
			},
		},
		ability = {
			name = "Meridian Cut",
			cooldown = 18,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.4 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.15, seconds = 4 },
			},
		},
	},
	ContinentalAtlasCarapace = {
		name = "Continental Atlas Carapace",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Plate Tectonics",
			blocks = {
				{
					on = "Hit",
					effects = { { kind = "Stack", stat = "damageTaken", value = -0.02, max = -0.12, scope = "Wave" } },
				},
				{
					on = "Hit",
					every = 8,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.03 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.02 } } },
			},
		},
		ability = {
			name = "Continental Shelf",
			cooldown = 19,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.08 },
				{ kind = "Status", effect = "Guard", to = "Team", strength = 0.15, seconds = 4 },
			},
		},
	},
	WorldlineSeveranceCannon = {
		name = "Worldline Severance Cannon",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Severed Worldline",
			blocks = { { on = "Crit", effects = { { kind = "Strike", to = "AllInPlace", power = 0.9 } } } },
		},
		ability = {
			name = "Worldline Severance",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.9 },
				{ kind = "Status", effect = "Weaken", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
	},
	AbsoluteCosmosAstrolabe = {
		name = "Absolute Cosmos Astrolabe",
		slot = "Accessory",
		rarity = "Divine",
		act = 0,
		stats = { critChance = 0.65, special = 0.65 },
		passive = {
			name = "Star Chart",
			blocks = {
				{
					on = "WaveStart",
					effects = {
						{ kind = "Status", effect = "Might", to = "Team", strength = 0.08, seconds = 6 },
						{ kind = "Status", effect = "ArmorBreak", to = "MostHp", strength = 0.12, seconds = 5 },
					},
				},
			},
		},
		ability = {
			name = "Absolute Cosmos",
			cooldown = 32,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.2 },
				{ kind = "Energy", to = "Team", amount = 5 },
				{ kind = "Status", effect = "Haste", to = "Team", strength = 0.15, seconds = 5 },
			},
		},
	},
	-- Hargender.
	AstralAxisHalberd = {
		name = "Astral Axis Halberd",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Axis Sweep",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.15 },
					effects = { { kind = "Strike", to = "AllInPlace", power = 0.7 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.05 } } },
			},
		},
		ability = {
			name = "Polar Alignment",
			cooldown = 16,
			effects = {
				{ kind = "Strike", to = "Front", power = 2.4 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.2, seconds = 3 },
				{ kind = "Strike", to = "Back", power = 2.4 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.2, seconds = 3 },
			},
		},
	},
	WorldMetricAegis = {
		name = "World Metric Aegis",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Measured Guard",
			blocks = {
				{
					on = "Hit",
					cooldown = 5,
					effects = {
						{ kind = "Halve" },
						{ kind = "Status", effect = "Guard", to = "Self", strength = 0.15, seconds = 2 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.03 } } },
			},
		},
		ability = {
			name = "World Metric",
			cooldown = 22,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.1 },
				{ kind = "Status", effect = "Weaken", to = "AllInPlace", strength = 0.15, seconds = 4 },
			},
		},
	},
	InfiniteCoordinateEngine = {
		name = "Infinite Coordinate Engine",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attackSpeed = 0.65, special = 0.65 },
		passive = {
			name = "Coordinate Lock",
			blocks = {
				{
					on = "Timer",
					seconds = 6,
					effects = {
						{ kind = "Strike", to = "MostHp", power = 1.2 },
						{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.12, seconds = 3 },
					},
				},
			},
		},
		ability = {
			name = "Infinite Grid",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.8 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.15, seconds = 3 },
			},
		},
	},
	AbsoluteMeasureOfCreation = {
		name = "Absolute Measure of Creation",
		slot = "Weapon",
		rarity = "Divine",
		act = 0,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Measure of All",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "damage", value = 0.03, max = 0.24, scope = "Wave" } },
				},
				{ on = "Attack", every = 5, effects = { { kind = "Strike", to = "Behind", power = 0.5 } } },
			},
		},
		ability = {
			name = "Measure of Creation",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.5 },
				{ kind = "Strike", to = "MostHp", power = 2.5 },
				{ kind = "Status", effect = "Might", to = "Self", strength = 0.3, seconds = 6 },
			},
		},
	},
	-- Gameon.
	WorldHarvesterGlaive = {
		name = "World Harvester Glaive",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, lifesteal = 0.3 },
		passive = {
			name = "Reaping Arc",
			blocks = {
				{
					on = "Attack",
					when = { targetBelow = 0.4 },
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.35 },
						{ kind = "Heal", to = "Self", share = 0.02 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.03 } } },
			},
		},
		ability = {
			name = "Planet Harvest",
			cooldown = 16,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Heal", to = "Self", share = 0.12 },
			},
		},
	},
	SingularityCrucible = {
		name = "Singularity Crucible",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { special = 0.65, energyGain = 0.65 },
		passive = {
			name = "Crucible Melt",
			blocks = {
				{
					on = "AnyKill",
					effects = { { kind = "Status", effect = "Burn", to = "MostHp", strength = 0.35, seconds = 4 } },
				},
			},
		},
		ability = {
			name = "Singularity Forge",
			cooldown = 21,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 5 },
				{ kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.4, seconds = 4 },
			},
		},
	},
	GenesisOfTheCollectedCosmos = {
		name = "Genesis of the Collected Cosmos",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Collected Light",
			blocks = {
				{
					on = "Kill",
					by = "Hit",
					effects = {
						{ kind = "Energy", to = "Team", amount = 3 },
						{ kind = "Stack", stat = "damage", value = 0.03, max = 0.15, scope = "Battle" },
					},
				},
			},
		},
		ability = {
			name = "Genesis",
			cooldown = 40,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 3 },
				{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.25, seconds = 4 },
				{ kind = "Heal", to = "Team", share = 0.1 },
			},
		},
	},
	GalacticAssimilationAegis = {
		name = "Galactic Assimilation Aegis",
		slot = "Armor",
		rarity = "Divine",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Assimilate",
			blocks = {
				{
					on = "Hit",
					every = 4,
					effects = { { kind = "Halve" }, { kind = "Energy", to = "Self", amount = 6 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.09 } } },
			},
		},
		ability = {
			name = "Galactic Assimilation",
			cooldown = 17,
			effects = {
				{ kind = "Status", effect = "Weaken", to = "AllInPlace", strength = 0.15, seconds = 4 },
				{ kind = "Status", effect = "Shield", to = "Self", strength = 0.12 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.2, seconds = 5 },
			},
		},
	},
	-- Ezzon.
	PlanetaryInquiryHalberd = {
		name = "Planetary Inquiry Halberd",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Inquiry",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.3, when = { targetDebuffs = 1 } } },
				},
				{
					on = "Attack",
					first = true,
					effects = { { kind = "Status", effect = "Weaken", to = "Target", strength = 0.2, seconds = 4 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.03 } } },
			},
		},
		ability = {
			name = "Planetary Inquiry",
			cooldown = 16,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 3 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.2, seconds = 4 },
				{ kind = "Status", effect = "Blind", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
	},
	OmniscannerAegis = {
		name = "Omniscanner Aegis",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Omniscan",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damageTaken", value = -0.08, when = { attackerRanged = true } },
					},
				},
				{
					on = "Hit",
					every = 5,
					effects = { { kind = "Status", effect = "Blind", to = "Attacker", strength = 0.2, seconds = 3 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.04 } } },
			},
		},
		ability = {
			name = "Omniscan Pulse",
			cooldown = 18,
			effects = {
				{ kind = "Status", effect = "Blind", to = "AllEnemies", strength = 0.15, seconds = 4 },
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 4 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.2, seconds = 4 },
			},
		},
	},
	GenesisHorizonScepter = {
		name = "Genesis Horizon Scepter",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Event Horizon",
			blocks = { { on = "AnyUltimate", effects = { { kind = "Strike", to = "AllInPlace", power = 0.35 } } } },
		},
		ability = {
			name = "Genesis Horizon",
			cooldown = 34,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.6 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.15, seconds = 3 },
				{ kind = "Energy", to = "Team", amount = 6 },
			},
		},
	},
	EyeOfInfiniteWorlds = {
		name = "Eye of Infinite Worlds",
		slot = "Accessory",
		rarity = "Divine",
		act = 0,
		stats = { critChance = 0.65, dodge = 0.65 },
		passive = {
			name = "All-Seeing",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.06 } } },
				{ on = "Attack", when = { firstHit = true }, effects = { { kind = "Crit" } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.03 } } },
			},
		},
		ability = {
			name = "Infinite Worlds",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.8 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.15, seconds = 4 },
				{ kind = "Empower", attacks = 3, value = 0.6 },
			},
		},
	},
	-- Nezzran.
	DimensionalEquationScepter = {
		name = "Dimensional Equation Scepter",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Solve for X",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Strike", to = "Target", power = 0.8 },
						{ kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.1, seconds = 3 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.03 } } },
			},
		},
		ability = {
			name = "Dimensional Equation",
			cooldown = 16,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.2 },
				{ kind = "Strike", to = "AllInPlace", power = 1.2 },
			},
		},
	},
	InfiniteMatrixAegis = {
		name = "Infinite Matrix Aegis",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Matrix Lattice",
			blocks = {
				{
					on = "Hit",
					every = 5,
					effects = {
						{ kind = "Halve" },
						{ kind = "Status", effect = "Slow", to = "Attacker", strength = 0.2, seconds = 3 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.05 } } },
			},
		},
		ability = {
			name = "Infinite Matrix",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Slow", to = "AllInPlace", strength = 0.2, seconds = 4 },
				{ kind = "Status", effect = "Guard", to = "Team", strength = 0.15, seconds = 4 },
			},
		},
	},
	ParadoxEngine = {
		name = "Paradox Engine",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attackSpeed = 0.65, energyGain = 0.65 },
		passive = {
			name = "Paradox Loop",
			blocks = {
				{
					on = "Timer",
					seconds = 7,
					effects = {
						{ kind = "Status", effect = "Slow", to = "MostHp", strength = 0.25, seconds = 3 },
						{ kind = "Status", effect = "Weaken", to = "MostHp", strength = 0.12, seconds = 3 },
					},
				},
			},
		},
		ability = {
			name = "Folded Second",
			cooldown = 22,
			effects = {
				{ kind = "Heal", to = "Team", share = 0.06 },
				{ kind = "Energy", to = "Team", amount = 8 },
				{ kind = "Status", effect = "Stun", to = "MostHp", seconds = 1.2 },
			},
		},
	},
	TheFinalEquation = {
		name = "The Final Equation",
		slot = "Weapon",
		rarity = "Divine",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Q.E.D.",
			blocks = {
				{
					on = "Crit",
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 0.9 },
						{ kind = "Energy", to = "Self", amount = 4 },
					},
				},
			},
		},
		ability = {
			name = "Proof Complete",
			cooldown = 32,
			effects = {
				{ kind = "Status", effect = "ArmorBreak", to = "AllEnemies", strength = 0.2, seconds = 4 },
				{ kind = "Strike", to = "AllEnemies", power = 2 },
				{ kind = "Strike", to = "LeastHp", power = 5 },
			},
		},
	},
	-- Onege.
	GenomeFractureLance = {
		name = "Genome Fracture Lance",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Fracture",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.25, when = { targetHas = { "Poison" } } } },
				},
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Poison", to = "Target", strength = 0.015, seconds = 4 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.03 } } },
			},
		},
		ability = {
			name = "Genome Fracture",
			cooldown = 15,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 3.5 },
				{ kind = "Status", effect = "Poison", to = "Struck", strength = 0.02, seconds = 5 },
				{ kind = "Status", effect = "Weaken", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
	},
	PlanetaryExaminationAegis = {
		name = "Planetary Examination Aegis",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Examined",
			blocks = {
				{
					on = "Hit",
					when = { chance = 0.3 },
					effects = {
						{ kind = "Status", effect = "Weaken", to = "Attacker", strength = 0.15, seconds = 3 },
						{ kind = "Heal", to = "Self", share = 0.02 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.03 } } },
			},
		},
		ability = {
			name = "Planetary Examination",
			cooldown = 19,
			effects = {
				{ kind = "Status", effect = "Poison", to = "AllInPlace", strength = 0.015, seconds = 4 },
				{ kind = "Status", effect = "ArmorBreak", to = "AllInPlace", strength = 0.15, seconds = 4 },
				{ kind = "Heal", to = "Self", share = 0.08 },
			},
		},
	},
	GenesisProbeOfInfiniteWorlds = {
		name = "Genesis Probe of Infinite Worlds",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Infinite Probe",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{
							kind = "Curse",
							seconds = 4,
							pool = {
								{ effect = "Weaken", strength = 0.2 },
								{ effect = "ArmorBreak", strength = 0.15 },
								{ effect = "Slow", strength = 0.25 },
								{ effect = "Moonless", strength = 0.15 },
							},
						},
					},
				},
			},
		},
		ability = {
			name = "Probe of Infinite Worlds",
			cooldown = 33,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2 },
				{ kind = "Status", effect = "Moonless", to = "Struck", strength = 0.15, seconds = 4 },
				{ kind = "Status", effect = "Weaken", to = "Struck", strength = 0.15, seconds = 4 },
			},
		},
	},
	SingularitySpecimenVault = {
		name = "Singularity Specimen Vault",
		slot = "Accessory",
		rarity = "Divine",
		act = 0,
		stats = { maxHp = 0.65, special = 0.65 },
		passive = {
			name = "Specimen Jar",
			blocks = {
				{
					on = "Kill",
					by = "Hit",
					effects = {
						{ kind = "Status", effect = "Poison", to = "MostHp", strength = 0.02, seconds = 4 },
						{ kind = "Heal", to = "Team", share = 0.03 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.05 } } },
			},
		},
		ability = {
			name = "Singularity Vault",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Poison", to = "AllEnemies", strength = 0.015, seconds = 5 },
				{ kind = "Status", effect = "Weaken", to = "AllEnemies", strength = 0.2, seconds = 5 },
			},
		},
	},
	-- Zyraan.
	StaffOfCosmicTrials = {
		name = "Staff of Cosmic Trials",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Cosmic Trial",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = { { kind = "Status", effect = "Stun", to = "Target", seconds = 1.5 } },
				},
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.3, when = { targetHas = { "Stun" } } } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.02 } } },
			},
		},
		ability = {
			name = "Trial by Cosmos",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.8 },
			},
		},
	},
	SingularityAegis = {
		name = "Singularity Aegis",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Event Shell",
			blocks = {
				{ on = "WouldFall", once = "Wave", effects = { { kind = "Restore", share = 0.15 } } },
				{
					on = "HpBelow",
					share = 0.3,
					effects = { { kind = "Status", effect = "Guard", to = "Self", strength = 0.2, seconds = 3 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.04 } } },
			},
		},
		ability = {
			name = "Singularity Bulwark",
			cooldown = 19,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 5 },
				{ kind = "Status", effect = "Shield", to = "Self", strength = 0.15 },
				{ kind = "Status", effect = "Slow", to = "AllInPlace", strength = 0.2, seconds = 3 },
			},
		},
	},
	ZiransNullHalo = {
		name = "Ziran's Null Halo",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { dodge = 0.65, damageReduction = 0.65 },
		passive = {
			name = "Null Field",
			blocks = {
				{ on = "Always", effects = { { kind = "Immune", list = { "Stun", "Seal" } } } },
				{
					on = "Dodge",
					effects = { { kind = "Status", effect = "Guard", to = "Team", strength = 0.12, seconds = 3 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.005 } } },
			},
		},
		ability = {
			name = "Null Halo",
			cooldown = 25,
			effects = {
				{ kind = "Cleanse", to = "Team", count = 2 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.1 },
				{ kind = "Status", effect = "Seal", to = "AllInPlace", seconds = 4 },
			},
		},
	},
	SpearOfCosmicPerfection = {
		name = "Spear of Cosmic Perfection",
		slot = "Weapon",
		rarity = "Divine",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Perfect Form",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Crit" },
						{ kind = "Mod", stat = "damage", value = 1 },
						{ kind = "Status", effect = "Stun", to = "Target", seconds = 0.5 },
					},
				},
			},
		},
		ability = {
			name = "Cosmic Perfection",
			cooldown = 32,
			effects = {
				{ kind = "Strike", to = "Front", power = 4 },
				{ kind = "Strike", to = "AllInPlace", power = 2.5 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 1 },
			},
		},
	},
	-- Tiamout.
	HeraldOfTheInfinite = {
		name = "Herald of the Infinite",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Herald's Call",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Energy", to = "Others", amount = 5 },
						{ kind = "Status", effect = "Might", to = "Others", strength = 0.08, seconds = 4 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.02 } } },
			},
		},
		ability = {
			name = "Herald's Fanfare",
			cooldown = 17,
			effects = {
				{ kind = "Energy", to = "Team", amount = 6 },
				{ kind = "Status", effect = "Haste", to = "Team", strength = 0.15, seconds = 3 },
			},
		},
	},
	NexusOfAllVoices = {
		name = "Nexus of All Voices",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { energyGain = 0.65, maxHp = 0.65 },
		passive = {
			name = "Chorus",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Energy", to = "Team", amount = 3 },
						{ kind = "Heal", to = "Team", share = 0.015 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.02 } } },
			},
		},
		ability = {
			name = "All Voices Answer",
			cooldown = 24,
			effects = {
				{ kind = "Energy", to = "Team", amount = 10 },
				{ kind = "Heal", to = "Team", share = 0.08 },
				{ kind = "Cleanse", to = "Team", count = 1 },
			},
		},
	},
	TheFirstVoiceOfCreation = {
		name = "The First Voice of Creation",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "First Word",
			blocks = {
				{
					on = "WaveStart",
					effects = {
						{ kind = "Energy", to = "Team", amount = 4 },
						{ kind = "Status", effect = "Haste", to = "Team", strength = 0.05, seconds = 4 },
					},
				},
			},
		},
		ability = {
			name = "Voice of Creation",
			cooldown = 40,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.5 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.8 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.15, seconds = 5 },
			},
		},
	},
	ArmorOfTheSilentCosmos = {
		name = "Armor of the Silent Cosmos",
		slot = "Armor",
		rarity = "Divine",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Silence",
			blocks = {
				{
					on = "Hit",
					every = 5,
					effects = {
						{ kind = "Status", effect = "Seal", to = "Attacker", seconds = 3 },
						{ kind = "Status", effect = "Guard", to = "Self", strength = 0.15, seconds = 3 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.07 } } },
			},
		},
		ability = {
			name = "Silent Cosmos",
			cooldown = 15,
			effects = {
				{ kind = "Status", effect = "Seal", to = "AllEnemies", seconds = 4 },
				{ kind = "Status", effect = "Weaken", to = "AllEnemies", strength = 0.15, seconds = 4 },
			},
		},
	},
	-- Scataan.
	ScepterOfCelestialConsensus = {
		name = "Scepter of Celestial Consensus",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Consensus",
			blocks = {
				{ on = "AnyUltimate", effects = { { kind = "Heal", to = "Team", share = 0.015 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.06 } } },
			},
		},
		ability = {
			name = "Celestial Consensus",
			cooldown = 17,
			effects = {
				{ kind = "Heal", to = "Team", share = 0.1 },
				{ kind = "Status", effect = "Regen", to = "Team", strength = 0.015, seconds = 4 },
			},
		},
	},
	OmniversalApprovalEngine = {
		name = "Omniversal Approval Engine",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 0.65, special = 0.65 },
		passive = {
			name = "Approval Engine",
			blocks = {
				{
					on = "Timer",
					seconds = 10,
					effects = {
						{ kind = "Heal", to = "LeastHpHero", share = 0.08 },
						{ kind = "Status", effect = "Shield", to = "LeastHpHero", strength = 0.06 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.02 } } },
			},
		},
		ability = {
			name = "Omniversal Approval",
			cooldown = 22,
			effects = {
				{ kind = "Heal", to = "Team", share = 0.12 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.12, seconds = 5 },
			},
		},
	},
	AbsoluteVerdictScepter = {
		name = "Absolute Verdict: Scepter of the One Above All",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "One Above All",
			blocks = {
				{
					on = "AnyUltimate",
					effects = { { kind = "Status", effect = "Shield", to = "Team", strength = 0.02 } },
				},
			},
		},
		ability = {
			name = "Verdict of the One",
			cooldown = 40,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 3 },
				{ kind = "Heal", to = "Team", share = 0.1 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.06 },
			},
		},
	},
	ArmorOfAbsoluteConsensus = {
		name = "Armor of Absolute Consensus",
		slot = "Armor",
		rarity = "Divine",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Shared Load",
			blocks = {
				{
					on = "AllyBelow",
					share = 0.5,
					others = true,
					effects = {
						{ kind = "Status", effect = "Shield", to = "Ally", strength = 0.15 },
						{ kind = "Status", effect = "Guard", to = "Ally", strength = 0.15, seconds = 3 },
					},
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.08 } } },
			},
		},
		ability = {
			name = "Unanimous Ward",
			cooldown = 18,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.1 },
				{ kind = "Status", effect = "Guard", to = "Team", strength = 0.15, seconds = 4 },
			},
		},
	},
	-- Arish.
	PlanetbreakerScepter = {
		name = "Planetbreaker Scepter",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Crust Cracker",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.35, when = { targetTough = true } } },
				},
				{ on = "Attack", every = 5, effects = { { kind = "Strike", to = "AllInPlace", power = 0.3 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.02 } } },
			},
		},
		ability = {
			name = "Planetbreak",
			cooldown = 16,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 5.5 },
				{ kind = "Status", effect = "ArmorBreak", to = "AllInPlace", strength = 0.1, seconds = 3 },
			},
		},
	},
	ArmorOfTheFinalVerdict = {
		name = "Armor of the Final Verdict",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, attack = 0.3 },
		passive = {
			name = "Final Appeal",
			blocks = {
				{ on = "WouldFall", once = "Wave", effects = { { kind = "Restore", share = 0.15 } } },
				{ on = "HpBelow", share = 0.3, effects = { { kind = "Strike", to = "AllInPlace", power = 0.5 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.05 } } },
			},
		},
		ability = {
			name = "Final Verdict",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2 },
				{ kind = "Status", effect = "Despair", to = "Struck", strength = 0.15, seconds = 3 },
			},
		},
	},
	WorldSentenceCore = {
		name = "World Sentence Core",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attack = 0.65, critChance = 0.65 },
		passive = {
			name = "Sentenced",
			blocks = {
				{ on = "Timer", seconds = 6, effects = { { kind = "Strike", to = "LeastHp", power = 2 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "attack", value = 0.01 } } },
			},
		},
		ability = {
			name = "World Sentence",
			cooldown = 25,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.2 },
				{ kind = "Strike", to = "LeastHp", power = 4 },
			},
		},
	},
	FinalJudgment = {
		name = "Final Judgment",
		slot = "Weapon",
		rarity = "Divine",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Judgment Day",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.5, when = { targetBelow = 0.4 } } },
				},
				{ on = "Kill", by = "Hit", effects = { { kind = "Energy", to = "Team", amount = 2 } } },
			},
		},
		ability = {
			name = "Judgment Falls",
			cooldown = 30,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 3 },
				{ kind = "Status", effect = "Despair", to = "Struck", strength = 0.15, seconds = 4 },
			},
		},
	},

	-- Origin Boss (docs/ORIGIN_BOSS.md, planned in O2, built in O5): six bosses, five pieces each (three
	-- Legendary, one Mythic, one Secret), dropped or crafted only in that mode (act 0). Anyone can wear
	-- them; on a hero of the piece's `origin` its passive is 1.25x (OriginBossConfig.ORIGIN_BONUS: what
	-- the grade scales, PassiveRunner.setup). The ability isn't changed by it.

	-- Dormama (Mystic): Burn, Seal and dark flame.
	DarkDimensionScepter = {
		name = "Dark Dimension Scepter",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Dark Kindling",
			blocks = {
				{
					on = "Attack",
					when = { firstHit = true },
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.25, seconds = 4 } },
				},
			},
		},
		origin = "Mystic",
	},
	DreadLordsCuirass = {
		name = "Dread Lord's Cuirass",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Dread Silence",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = { { kind = "Status", effect = "Seal", to = "AllInPlace", seconds = 3 } },
				},
			},
		},
		origin = "Mystic",
	},
	EmberOfTheDarkDimension = {
		name = "Ember of the Dark Dimension",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		stats = { critChance = 0.65, critDamage = 0.65 },
		passive = {
			name = "Ember Leap",
			blocks = {
				{
					on = "AnyKill",
					when = { fallenHad = "Burn" },
					effects = {
						{ kind = "Status", effect = "Burn", to = "MostHp", strength = 0.35, seconds = 4 },
						{ kind = "Energy", to = "Self", amount = 6 },
					},
				},
			},
		},
		origin = "Mystic",
	},
	InfernalSovereignsCrown = {
		name = "Infernal Sovereign's Crown",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Sovereign's Pyre",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.2, seconds = 4 },
						{ kind = "Energy", to = "Others", amount = 2 },
					},
				},
			},
		},
		ability = {
			name = "Sovereign's Decree",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Seal", to = "AllInPlace", seconds = 4 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.06 },
			},
		},
		origin = "Mystic",
	},
	HeartOfTheDarkDimension = {
		name = "Heart of the Dark Dimension",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attack = 0.65, special = 0.65 },
		passive = {
			name = "Burning Realm",
			blocks = {
				{
					on = "Timer",
					seconds = 10,
					effects = { { kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.2, seconds = 4 } },
				},
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.15, when = { targetHas = { "Burn" } } } },
				},
			},
		},
		ability = {
			name = "Open the Gate",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.8 },
				{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.35, seconds = 5 },
			},
		},
		origin = "Mystic",
	},

	-- Xu Wenxu (Skill): the first blow, dodges and counters, the ten rings.
	TenRingsWarlordBlade = {
		name = "Ten Rings Warlord Blade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Warlord's Opening",
			blocks = { { on = "WaveStart", effects = { { kind = "Empower", attacks = 3, value = 0.8 } } } },
		},
		origin = "Skill",
	},
	ImmortalWarlordsBattleArmor = {
		name = "Immortal Warlord's Battle Armor",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Flowing Counter",
			blocks = {
				{
					on = "Dodge",
					effects = {
						{ kind = "Status", effect = "Guard", to = "Self", strength = 0.2, seconds = 3 },
						{ kind = "Strike", to = "Attacker", power = 0.6 },
					},
				},
			},
		},
		origin = "Skill",
	},
	ImmortalDynastyJadePendant = {
		name = "Immortal Dynasty Jade Pendant",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 0.65, energyGain = 0.65 },
		passive = {
			name = "Undying Dynasty",
			blocks = {
				{
					on = "WouldFall",
					once = "Wave",
					effects = { { kind = "Restore", share = 0.25 }, { kind = "Energy", to = "Self", amount = 6 } },
				},
			},
		},
		origin = "Skill",
	},
	CrimsonConquerorsGauntlet = {
		name = "Crimson Conqueror's Gauntlet",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, critChance = 0.3 },
		passive = {
			name = "Conqueror's Wrath",
			blocks = {
				{
					on = "Hit",
					effects = { { kind = "Stack", stat = "damage", value = 0.035, max = 0.21, scope = "Wave" } },
				},
			},
		},
		ability = {
			name = "Conqueror's Charge",
			cooldown = 18,
			effects = {
				{ kind = "Strike", to = "Front", power = 2.5 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 1 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.2, seconds = 4 },
			},
		},
		origin = "Skill",
	},
	TheTenRingsOfImmortality = {
		name = "The Ten Rings of Immortality",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Tenth Ring",
			blocks = {
				{
					on = "Attack",
					every = 10,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 1 },
						{ kind = "Empower", attacks = 3, value = 0.4 },
					},
				},
			},
		},
		ability = {
			name = "Ring Storm",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.5 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.2, seconds = 3 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.2, seconds = 4 },
			},
		},
		origin = "Skill",
	},

	-- The Creator (Tech): reach to the back line, shields, the grid's Seal.
	ElasticDisruptor = {
		name = "Elastic Disruptor",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Full Extension",
			blocks = { { on = "Attack", every = 3, effects = { { kind = "Strike", to = "Back", power = 0.75 } } } },
		},
		origin = "Tech",
	},
	MakersBlackCarapace = {
		name = "Maker's Black Carapace",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Self-Repair",
			blocks = {
				{
					on = "Hit",
					cooldown = 6,
					when = { selfLacks = { "Shield" } },
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.07 } },
				},
			},
		},
		origin = "Tech",
	},
	DimensionalCalculator = {
		name = "Dimensional Calculator",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		stats = { critChance = 0.65, special = 0.65 },
		passive = {
			name = "Calculated Follow-Up",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Strike", to = "MostHp", power = 0.8 } } },
			},
		},
		origin = "Tech",
	},
	MakersCerebralHelmet = {
		name = "Maker's Cerebral Helmet",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Precomputed Defense",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Shield", to = "Team", strength = 0.055 } },
				},
			},
		},
		ability = {
			name = "Cerebral Lock",
			cooldown = 18,
			effects = {
				{ kind = "Strike", to = "Back", power = 3 },
				{ kind = "Status", effect = "Seal", to = "Struck", seconds = 4 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
		origin = "Tech",
	},
	RealityRewriteEngine = {
		name = "Reality Rewrite Engine",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { special = 0.65, energyGain = 0.65 },
		passive = {
			name = "Rewrite Cycle",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Cleanse", to = "Team", count = 1 },
						{ kind = "Energy", to = "Team", amount = 3 },
					},
				},
			},
		},
		ability = {
			name = "Grid Collapse",
			cooldown = 24,
			effects = {
				{ kind = "Status", effect = "Seal", to = "AllEnemies", seconds = 3 },
				{ kind = "Strike", to = "AllEnemies", power = 1.8 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.05 },
			},
		},
		origin = "Tech",
	},

	-- Odin (Cosmic): the spear that returns, team auras and Might (Cosmic has no Supports).
	Gungnir = {
		name = "Gungnir",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Return to Hand",
			blocks = { { on = "Kill", by = "Hit", effects = { { kind = "Strike", to = "MostHp", power = 1.6 } } } },
		},
		origin = "Cosmic",
	},
	AllFathersBattleplate = {
		name = "All-Father's Battleplate",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "All-Father's Shelter",
			blocks = { { on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.03 } } } },
		},
		origin = "Cosmic",
	},
	OdinsGoldenEyepatch = {
		name = "Odin's Golden Eyepatch",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		stats = { critChance = 0.65, critDamage = 0.65 },
		passive = {
			name = "Wisdom of the Eye",
			blocks = { { on = "Crit", effects = { { kind = "Energy", to = "Team", amount = 2.5 } } } },
		},
		origin = "Cosmic",
	},
	Draupnir = {
		name = "Draupnir",
		slot = "Accessory",
		rarity = "Mythic",
		act = 0,
		stats = { attack = 0.65, energyGain = 0.65 },
		passive = {
			name = "Ninth Night",
			blocks = {
				{
					on = "AnyUltimate",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.02, max = 0.08, scope = "Wave", team = true },
					},
				},
			},
		},
		ability = {
			name = "Ring of Plenty",
			cooldown = 20,
			effects = {
				{ kind = "Energy", to = "Team", amount = 6 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.12, seconds = 5 },
			},
		},
		origin = "Cosmic",
	},
	OdinforceHeart = {
		name = "Odinforce Heart",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 0.65, attack = 0.65 },
		passive = {
			name = "Odinforce",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "damage", value = 0.05 },
						{ kind = "Stat", stat = "maxHp", value = 0.02 },
					},
				},
			},
		},
		ability = {
			name = "Spear Rain",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.8 },
				{ kind = "Strike", to = "MostHp", power = 3 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.1, seconds = 5 },
			},
		},
		origin = "Cosmic",
	},

	-- Mister Wicked (Mutant): curses and stolen life.
	EssexGeneticScepter = {
		name = "Essex Genetic Scepter",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, lifesteal = 0.3 },
		passive = {
			name = "Gene Splice",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.2 },
					effects = {
						{
							kind = "Curse",
							seconds = 3,
							pool = {
								{ effect = "Weaken", strength = 0.2 },
								{ effect = "Slow", strength = 0.2 },
								{ effect = "ArmorBreak", strength = 0.15 },
								{ effect = "Blind", strength = 0.2 },
							},
						},
					},
				},
			},
		},
		origin = "Mutant",
	},
	SinistersCeremonialCuirass = {
		name = "Sinister's Ceremonial Cuirass",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, lifesteal = 0.3 },
		passive = {
			name = "Harvested Vigor",
			blocks = { { on = "Kill", by = "Hit", effects = { { kind = "Heal", to = "Self", share = 0.07 } } } },
		},
		origin = "Mutant",
	},
	EssexDnaSignet = {
		name = "Essex DNA Signet",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		stats = { critChance = 0.65, lifesteal = 0.65 },
		passive = {
			name = "DNA Sample",
			blocks = {
				{
					on = "Attack",
					when = { firstHit = true },
					effects = {
						{ kind = "Heal", to = "Self", share = 0.025 },
						{ kind = "Energy", to = "Self", amount = 2 },
					},
				},
			},
		},
		origin = "Mutant",
	},
	CrimsonGenomeGauntlet = {
		name = "Crimson Genome Gauntlet",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Genome Rend",
			blocks = {
				{
					on = "Crit",
					effects = {
						{ kind = "Status", effect = "Weaken", to = "Target", strength = 0.2, seconds = 4 },
						{ kind = "Heal", to = "Self", share = 0.02 },
					},
				},
			},
		},
		ability = {
			name = "Gene Rip",
			cooldown = 18,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 2.2 },
				{ kind = "Status", effect = "Weaken", to = "Struck", strength = 0.2, seconds = 4 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.15, seconds = 4 },
				{ kind = "Heal", to = "Self", share = 0.05 },
			},
		},
		origin = "Mutant",
	},
	ThePrimeGenome = {
		name = "The Prime Genome",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { lifesteal = 0.65, maxHp = 0.65 },
		passive = {
			name = "Prime Strain",
			blocks = { { on = "Always", effects = { { kind = "Aura", stat = "lifesteal", value = 0.025 } } } },
		},
		ability = {
			name = "Helix Curse",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.6 },
				{
					kind = "Curse",
					to = "Struck",
					seconds = 4,
					pool = {
						{ effect = "Weaken", strength = 0.25 },
						{ effect = "Slow", strength = 0.25 },
						{ effect = "ArmorBreak", strength = 0.2 },
						{ effect = "Blind", strength = 0.25 },
						{ effect = "Seal" },
					},
				},
			},
		},
		origin = "Mutant",
	},

	-- Elevated Evolusionary (Science): gravity Slows and stacks that grow over a fight.
	GravitonGauntlet = {
		name = "Graviton Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Heavy Hand",
			blocks = {
				{
					on = "Attack",
					when = { firstHit = true },
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.15, seconds = 3 } },
				},
			},
		},
		origin = "Science",
	},
	EvolutionaryCarapace = {
		name = "Evolutionary Carapace",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Adaptive Plating",
			blocks = {
				{
					on = "Timer",
					seconds = 10,
					effects = {
						{ kind = "Stack", stat = "damageTaken", value = -0.025, max = -0.125, scope = "Battle" },
					},
				},
			},
		},
		origin = "Science",
	},
	GeneticReconstructor = {
		name = "Genetic Reconstructor",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 0.65, energyGain = 0.65 },
		passive = {
			name = "Reconstruct",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Heal", to = "Self", share = 0.08 },
						{ kind = "Cleanse", to = "Self", count = 2 },
					},
				},
			},
		},
		origin = "Science",
	},
	CrimsonGravitonScepter = {
		name = "Crimson Graviton Scepter",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Graviton Crescent",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.45 } } },
			},
		},
		ability = {
			name = "Gravity Well",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.2 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.2, seconds = 3 },
			},
		},
		origin = "Science",
	},
	SingularityOfPerfectEvolution = {
		name = "Singularity of Perfect Evolution",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { special = 0.65, attack = 0.65 },
		passive = {
			name = "Perfect Evolution",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.06, max = 0.3, scope = "Battle" },
						{ kind = "Energy", to = "Others", amount = 3 },
					},
				},
			},
		},
		ability = {
			name = "Singularity",
			cooldown = 24,
			effects = {
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.12, seconds = 5 },
				{ kind = "Status", effect = "Haste", to = "Team", strength = 0.1, seconds = 5 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.04 },
			},
		},
		origin = "Science",
	},
	-- World Boss loot bags. No origin restrictions or bonuses.
	-- Galaxus.
	WorldDevourersScepter = {
		name = "World Devourer's Scepter",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, energyGain = 0.3 },
		passive = {
			name = "Devouring Bite",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Strike", to = "Target", power = 0.5 },
						{ kind = "Energy", to = "Self", amount = 3 },
					},
				},
			},
		},
	},
	PlanetbreakerGauntlet = {
		name = "Planetbreaker Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Planetbreaker",
			blocks = {
				{
					on = "Always",
					when = { targetBigger = true },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
		},
	},
	DevourersHelmet = {
		name = "Devourer's Helmet",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Endless Hunger",
			blocks = {
				{ on = "Hit", effects = { { kind = "Energy", to = "Self", amount = 1.5 } } },
				{
					on = "Hit",
					every = 6,
					effects = { { kind = "Status", effect = "Weaken", to = "Attacker", strength = 0.15, seconds = 4 } },
				},
			},
		},
		ability = {
			name = "World Feast",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.4 },
				{ kind = "Energy", to = "Team", amount = 6 },
			},
		},
	},
	CosmicTitanChestplate = {
		name = "Cosmic Titan Chestplate",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Titan's Growth",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.15 } },
				},
				{
					on = "Attack",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Strike", to = "OthersInPlace", power = 0.3 } },
				},
			},
		},
		ability = {
			name = "Titan's Stand",
			cooldown = 22,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 5 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.25, seconds = 5 },
				{ kind = "Titan", seconds = 5, power = 0.4 },
			},
		},
	},
	WorldHeartPendant = {
		name = "World-Heart Pendant",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 0.65, energyGain = 0.65 },
		passive = {
			name = "Heartbeat",
			blocks = { { on = "AnyUltimate", effects = { { kind = "Heal", to = "Team", share = 0.02 } } } },
		},
		ability = {
			name = "Living World",
			cooldown = 26,
			effects = {
				{ kind = "Status", effect = "Regen", to = "Team", strength = 0.025, seconds = 5 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.06 },
				{ kind = "Energy", to = "LeastHpHero", amount = 15 },
			},
		},
	},
	PowerCosmicRing = {
		name = "Power Cosmic Ring",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { special = 0.65, attack = 0.65 },
		passive = {
			name = "Overflow",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Energy", to = "Others", amount = 6 },
						{ kind = "Empower", attacks = 3, value = 0.6 },
					},
				},
			},
		},
		ability = {
			name = "Power Cosmic",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2 },
				{ kind = "Energy", to = "Self", amount = 20 },
				{ kind = "Status", effect = "Might", to = "Self", strength = 0.2, seconds = 5 },
			},
		},
	},
	-- Infinity.
	InfinityEdge = {
		name = "Infinity Edge",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Constellation",
			blocks = { { on = "Attack", effects = { { kind = "Stars", count = 4, power = 1 } } } },
		},
	},
	CelestialScepter = {
		name = "Celestial Scepter",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Comet Trail",
			blocks = {
				{
					on = "Attack",
					when = { afterUltimate = 6 },
					effects = { { kind = "Strike", to = "Random", power = 0.55 } },
				},
			},
		},
	},
	EternalGalaxyArmor = {
		name = "Eternal Galaxy Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Starlight Body",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.015 } } },
				{
					on = "Dodge",
					effects = {
						{ kind = "Strike", to = "Attacker", power = 0.8 },
						{ kind = "Energy", to = "Team", amount = 3 },
					},
				},
			},
		},
		ability = {
			name = "Black Hole",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1 },
				{ kind = "Strike", to = "MostHp", power = 2.4 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.15, seconds = 4 },
			},
		},
	},
	CrownOfTheCosmos = {
		name = "Crown of the Cosmos",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, critChance = 0.3 },
		passive = {
			name = "Cosmic Order",
			blocks = { { on = "Always", effects = { { kind = "Aura", stat = "special", value = 0.04 } } } },
		},
		ability = {
			name = "Starfall",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.2 },
				{ kind = "Status", effect = "Blind", to = "Struck", strength = 0.15, seconds = 3 },
			},
		},
	},
	OrbOfEternity = {
		name = "Orb of Eternity",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { energyGain = 0.65, special = 0.65 },
		passive = {
			name = "Eternal Turn",
			blocks = {
				{
					on = "Timer",
					seconds = 10,
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.03, max = 0.18, scope = "Battle" },
						{ kind = "Stack", stat = "energy", value = 0.03, max = 0.18, scope = "Battle" },
					},
				},
			},
		},
		ability = {
			name = "Eternity",
			cooldown = 26,
			effects = {
				{ kind = "Energy", to = "Team", amount = 15 },
				{ kind = "Status", effect = "Haste", to = "Team", strength = 0.1, seconds = 4 },
			},
		},
	},
	PendantOfTheInfinite = {
		name = "Pendant of the Infinite",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { critChance = 0.65, critDamage = 0.65 },
		passive = {
			name = "Falling Star",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.05 } } },
				{ on = "Crit", effects = { { kind = "Strike", to = "Random", power = 1.4 } } },
			},
		},
		ability = {
			name = "Supernova",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.8 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.1, seconds = 3 },
			},
		},
	},
	-- The Above All.
	GenesisBlade = {
		name = "Genesis Blade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Act of Creation",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "damage", value = 0.04, max = 0.2, scope = "Target" } },
				},
			},
		},
	},
	StaffOfCreation = {
		name = "Staff of Creation",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Prism Ray",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.25 },
					effects = { { kind = "Strike", to = "TwoNear", power = 0.5 } },
				},
			},
		},
	},
	ArmorOfOmnipotence = {
		name = "Armor of Omnipotence",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Undying Light",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.06 } } },
				{ on = "Fall", effects = { { kind = "Revive", seconds = 3, share = 0.3 } } },
			},
		},
		ability = {
			name = "Pillars of Light",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.3 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.15, seconds = 4 },
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 3 },
			},
		},
	},
	CrownOfEternity = {
		name = "Crown of Eternity",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Eternal Reign",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Might", to = "Team", strength = 0.1, seconds = 5 } },
				},
			},
		},
		ability = {
			name = "Judgement",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 3 },
				{ kind = "Status", effect = "Weaken", to = "Struck", strength = 0.2, seconds = 4 },
				{ kind = "Energy", to = "Team", amount = 4 },
			},
		},
	},
	HeartOfCreation = {
		name = "Heart of Creation",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 0.65, special = 0.65 },
		passive = {
			name = "Living Light",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "regen", value = 0.005 },
						{ kind = "Stat", stat = "maxHp", value = 0.05 },
					},
				},
			},
		},
		ability = {
			name = "Let There Be Light",
			cooldown = 26,
			effects = {
				{ kind = "Heal", to = "Team", share = 0.1 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.1, seconds = 5 },
				{ kind = "Status", effect = "Blind", to = "AllEnemies", strength = 0.2, seconds = 3 },
			},
		},
	},
	RingOfAbsoluteInfinity = {
		name = "Ring of Absolute Infinity",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attack = 0.65, critChance = 0.65 },
		passive = {
			name = "Untouched",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.035, scaling = "Unhit", max = 0.35 },
						{ kind = "Stat", stat = "critDamage", value = 0.08 },
					},
				},
			},
		},
		ability = {
			name = "Absolute Infinity",
			cooldown = 30,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 3.5 },
				{ kind = "Energy", to = "Team", amount = 6 },
			},
		},
	},
	-- Raid gear from Deceptive God.
	DeceptiveScepter = {
		name = "Deceptive Scepter",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Glorious Purpose",
			blocks = {
				{
					on = "Always",
					effects = {
						{
							kind = "Mod",
							stat = "damage",
							value = 0.3,
							when = {
								targetHas = { "Blind", "Confuse" },
							},
						},
					},
				},
			},
		},
		ability = {
			name = "Kneel",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Confuse", to = "MostHp", strength = 0.5, seconds = 4 },
				{ kind = "Status", effect = "Weaken", to = "MostHp", strength = 0.2, seconds = 4 },
			},
		},
	},
	DeceptiveDagger = {
		name = "Deceptive Dagger",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
		passive = {
			name = "Hidden Blade",
			blocks = {
				{
					on = "Timer",
					seconds = 4,
					effects = {
						{
							kind = "Charge",
							refresh = true,
							effects = {
								{ kind = "Crit" },
								{ kind = "Status", effect = "Bleed", to = "Target", strength = 0.08, seconds = 4 },
							},
						},
					},
				},
			},
		},
	},
	DeceptiveHelmet = {
		name = "Deceptive Helmet",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, dodge = 0.3 },
		passive = {
			name = "Silver Tongue",
			blocks = {
				{
					on = "Hit",
					when = { chance = 0.2 },
					effects = { { kind = "Status", effect = "Confuse", to = "Attacker", strength = 0.25, seconds = 3 } },
				},
			},
		},
		ability = {
			name = "Which One Is Real?",
			cooldown = 22,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 5 },
				{ kind = "Buff", stat = "dodge", value = 0.45, seconds = 5 },
			},
		},
	},
	DeceptiveCape = {
		name = "Deceptive Cape",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Trickster's Exit",
			blocks = {
				{
					on = "HpBelow",
					share = 0.4,
					once = "Wave",
					effects = { { kind = "Hide", seconds = 2 }, { kind = "Heal", to = "Self", share = 0.04 } },
				},
			},
		},
	},
	DeceptiveCube = {
		name = "Deceptive Cube",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { energyGain = 0.65, special = 0.65 },
		passive = {
			name = "Grand Deception",
			blocks = {
				{
					on = "WouldFall",
					once = "Wave",
					anyHero = true,
					effects = {
						{
							kind = "Restore",
							share = 0.3,
							effects = {
								{ kind = "Status", effect = "Confuse", to = "Attacker", strength = 0.3, seconds = 3 },
							},
						},
					},
				},
			},
		},
		ability = {
			name = "Rift of Lies",
			cooldown = 18,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.3 },
				{ kind = "Status", effect = "Blind", to = "Struck", strength = 0.25, seconds = 3 },
			},
		},
	},
	-- Raid gear from Mad Robot.
	MadRobotsShooter = {
		name = "Mad Robot's Shooter",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Overheat",
			blocks = {
				{
					on = "Attack",
					evenOnMiss = true,
					effects = { { kind = "Overheat", value = 0.05, max = 0.5, seconds = 1.5, power = 4.5 } },
				},
			},
		},
		ability = {
			name = "Extinction Beam",
			cooldown = 24,
			effects = {
				{ kind = "BreakShield", to = "AllEnemies" },
				{ kind = "Strike", to = "AllEnemies", power = 2.4 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.1, seconds = 4 },
			},
		},
	},
	MadRobotsSword = {
		name = "Mad Robot's Sword",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Red Edge",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.08, seconds = 4 },
					},
				},
			},
		},
	},
	MadRobotsPlate = {
		name = "Mad Robot's Plate",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Deflector Plating",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damageTaken", value = -0.22, when = { attackerRanged = true } },
					},
				},
			},
		},
		ability = {
			name = "Reactor Purge",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.6 },
				{ kind = "Status", effect = "Shield", to = "Self", strength = 0.15 },
			},
		},
	},
	MadRobotsHeart = {
		name = "Mad Robot's Heart",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attack = 0.65, energyGain = 0.65 },
		passive = {
			name = "Power Grid",
			blocks = { { on = "Always", effects = {
				{ kind = "Aura", stat = "energy", value = 0.05 },
			} } },
		},
		ability = {
			name = "Overload",
			cooldown = 24,
			effects = {
				{ kind = "Status", effect = "Haste", to = "Self", strength = 0.4, seconds = 6 },
				{ kind = "Delay", seconds = 6, effects = { { kind = "Strike", to = "AllInPlace", power = 1.5 } } },
			},
		},
	},
	MadRobotsCrown = {
		name = "Mad Robot's Crown",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Threat Assessment",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{
							kind = "Status",
							effect = "ArmorBreak",
							to = "MostHp",
							strength = 0.18,
							seconds = 4,
							cue = "ThreatLock",
						},
					},
				},
			},
		},
		ability = {
			name = "System Reboot",
			cooldown = 18,
			effects = {
				{ kind = "Cleanse", to = "Team", count = 2 },
				{
					kind = "Status",
					effect = "Shield",
					to = "Team",
					strength = 0.08,
				},
			},
		},
	},
	-- Raid gear from Gauntlet Titan.
	TitansDualsword = {
		name = "Titan's Dualsword",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, attackSpeed = 0.3 },
		passive = {
			name = "Perfect Balance",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.15, when = { selfAbove = 0.5 } },
						{ kind = "Mod", stat = "damageTaken", value = -0.15, when = { selfBelow = 0.5 } },
					},
				},
			},
		},
		ability = {
			name = "Twin Cleave",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.8 },
				{ kind = "Strike", to = "AllInPlace", power = 1.8 },
			},
		},
	},
	TitansGauntlet = {
		name = "Titan's Gauntlet",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "The Six Stones",
			blocks = {
				{
					on = "Attack",
					every = 24,
					offset = 4,
					label = "Power",
					effects = {
						{ kind = "Strike", to = "Target", power = 2 },
					},
				},
				{
					on = "Attack",
					every = 24,
					offset = 8,
					label = "Space",
					effects = {
						{ kind = "Strike", to = "Back", power = 1.5 },
					},
				},
				{
					on = "Attack",
					every = 24,
					offset = 12,
					label = "Reality",
					effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.3, seconds = 3 } },
				},
				{
					on = "Attack",
					every = 24,
					offset = 16,
					label = "Soul",
					effects = {
						{ kind = "Heal", to = "Self", share = 0.05 },
					},
				},
				{
					on = "Attack",
					every = 24,
					offset = 20,
					label = "Time",
					effects = { { kind = "Status", effect = "Haste", to = "Self", strength = 0.3, seconds = 4 } },
				},
				{
					on = "Attack",
					every = 24,
					offset = 24,
					label = "Mind",
					effects = { { kind = "Status", effect = "Seal", to = "Target", seconds = 3 } },
				},
			},
		},
		ability = {
			name = "Stones of Ruin",
			cooldown = 24,
			effects = {
				{
					kind = "Delay",
					seconds = 2,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 3 },
						{ kind = "Strike", to = "MostHp", power = 2 },
					},
				},
			},
		},
	},
	TitansPlate = {
		name = "Titan's Plate",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Inevitable",
			blocks = {
				{
					on = "Always",
					effects = {
						{
							kind = "Mod",
							stat = "damageTaken",
							value = -0.01,
							scaling = "MissingSteps",
							share = 0.04,
							max = -0.2,
						},
					},
				},
			},
		},
		ability = {
			name = "Titan's Challenge",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.2 },
				{ kind = "Status", effect = "Weaken", to = "Struck", strength = 0.15, seconds = 4 },
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 4 },
			},
		},
	},
	TitansHelmet = {
		name = "Titan's Helmet",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
		passive = {
			name = "Unbowed",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "enemyDamage", value = -0.17, when = { specialHit = true } },
					},
				},
			},
		},
		ability = {
			name = "Restore Balance",
			cooldown = 18,
			effects = {
				{ kind = "Heal", to = "Team", share = 0.1 },
				{ kind = "Status", effect = "Guard", to = "LeastHpHero", strength = 0.3, seconds = 4 },
			},
		},
	},
	TitansGem = {
		name = "Titan's Gem",
		slot = "Accessory",
		rarity = "Mythic",
		act = 0,
		stats = { critChance = 0.65, critDamage = 0.65 },
		passive = {
			name = "Power Stone",
			blocks = {
				{
					on = "Crit",
					every = 2,
					effects = {
						{ kind = "Strike", to = "Target", power = 2.5 },
						{ kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.15, seconds = 4 },
					},
				},
			},
		},
		ability = {
			name = "Overwhelming Power",
			cooldown = 22,
			effects = {
				{ kind = "Status", effect = "Might", to = "Self", strength = 0.5, seconds = 6 },
				{ kind = "Status", effect = "Haste", to = "Self", strength = 0.2, seconds = 6 },
			},
		},
	},
	-- Raid gear from Dr Demise.
	DemisesGlove = {
		name = "Demise's Glove",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
		passive = {
			name = "Emerald Lightning",
			blocks = { { on = "Attack", effects = { { kind = "Strike", to = "SecondOrTarget", power = 0.35 } } } },
		},
		ability = {
			name = "Doom's Dominion",
			cooldown = 20,
			effects = { { kind = "Strike", to = "AllEnemies", power = 2.2 } },
		},
	},
	DemisesStaff = {
		name = "Demise's Staff",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		stats = { attack = 1, special = 0.3 },
		passive = {
			name = "Forbidden Arts",
			blocks = {
				{ on = "Always", effects = { { kind = "Mod", stat = "damage", value = 0.2 } } },
				{ on = "Attack", evenOnMiss = true, effects = { { kind = "SpendHp", share = 0.01, value = 0.1 } } },
			},
		},
		ability = {
			name = "Rune Pillar",
			cooldown = 12,
			effects = {
				{
					kind = "Delay",
					seconds = 2,
					to = "MostHp",
					effects = {
						{ kind = "Strike", to = "Target", power = 4.5 },
					},
				},
			},
		},
	},
	DemisesMask = {
		name = "Demise's Mask",
		slot = "Armor",
		rarity = "Divine",
		act = 0,
		stats = { maxHp = 1, lifesteal = 0.3 },
		passive = {
			name = "Doom's Retort",
			blocks = {
				{
					on = "EnemySpecial",
					effects = {
						{ kind = "Strike", to = "Attacker", power = 2.2 },
						{ kind = "Status", effect = "ArmorBreak", to = "Attacker", strength = 0.2, seconds = 3 },
						{ kind = "Energy", to = "Team", amount = 2 },
					},
				},
			},
		},
		ability = {
			name = "Doom Unleashed",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.5 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.2, seconds = 6 },
			},
		},
	},
	DemisesPlate = {
		name = "Demise's Plate",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
		passive = {
			name = "Doombot",
			blocks = {
				{ on = "Fall", uses = 1, effects = { { kind = "Revive", share = 0.5, seconds = 2 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.04 } } },
			},
		},
		ability = {
			name = "Force Field",
			cooldown = 18,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.11 },
				{ kind = "Status", effect = "Reflect", to = "Team", strength = 0.2, seconds = 4 },
			},
		},
	},
	DemisesAmulet = {
		name = "Demise's Amulet",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { special = 0.65, critChance = 0.65 },
		passive = {
			name = "Emerald Malice",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.09, scaling = "Debuffs", count = 4 } },
				},
			},
		},
		ability = {
			name = "Chains of Doom",
			cooldown = 14,
			effects = {
				{ kind = "Status", effect = "Slow", to = "MostHp", strength = 0.4, seconds = 4 },
				{ kind = "Status", effect = "ArmorBreak", to = "MostHp", strength = 0.2, seconds = 4 },
			},
		},
	},
}

return GearDefinitions
