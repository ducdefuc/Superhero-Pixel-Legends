--!strict
-- Every piece of gear in the game, by id: the owner's 81 items, nine for each of their nine item
-- sheets (2026-12-10). Story mode's Act 1 has nine chapters (owner, 2026-12-11), and a piece's `act`
-- is the chapter that drops it (StoryRules.chapterGear; Claude's reading of the sheets). Their art
-- is on the owner's item sheets, one per chapter in src/assets/Story_Mode/Act_1/Chapter_N, in the
-- same order as the lists below (tools/sprites cuts them; SpriteSheets.gear).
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
	-- The same rarities as heroes and pets (only Rare to Mythic have pieces so far).
	rarity: HeroDefinitions.Rarity,
	-- The story chapter (of Act 1) whose stages drop it, 1 to 9. It doesn't change the piece's
	-- strength.
	act: number,
	-- Each stat's weight (see above).
	stats: { [GearTypes.Stat]: number },
	-- What it does in battle for the hero wearing it, at the best roll (see above).
	passive: Passives.Passive?,
	-- Mythic and rarer pieces: its ability (see Ability).
	ability: Ability?,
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
}

return GearDefinitions
