--!strict
-- Every piece of gear in the game, by id: Act 1's 80 and Act 2's 80, eight for each of their ten
-- chapters (a Rare weapon, armor and accessory, two Epic, two Legendary and a Mythic), Act 3's 80, eight a
-- chapter too (three Epic, two Legendary, two Mythic, of which one is an armor, and a Secret), then the
-- modes' own. Most are the owner's, from item sheets (2026-12-10 and 2026-12-24) and Reptile's Scaly Plate
-- (2026-12-13). The rest came when both acts went from nine chapters to ten (2026-12-24). Ten of Act
-- 2's Rares came that day too, one a chapter. The same day the owner took out ten Rare pieces of Act
-- 1, which had four a chapter: Server/Gear/ReplacedGear says what a player's copy becomes, and their
-- ids are never used again. A piece's `act` is the chapter that drops it (StoryRules.chapterGear;
-- Claude's reading of the sheets), in the story act `storyAct`. Their art is on the item sheets in
-- src/assets/Story_Mode (Act_1/Chapter_N, Act_2, Act_3/Chapter_N), or for a piece added later its own picture there
-- (tools/sprites cuts them; SpriteSheets.gear). The last two chapters of an act share the sheet the
-- owner drew for its old chapter 9, and each has a sheet of new pieces.
--
-- A hero wears one piece in each slot: a weapon, armor and an accessory. Every piece has stats and a
-- passive; Mythic and rarer pieces also have an ability (Ability). Claude plans them all in docs/GEAR_PLAN.md
-- (numbers in tools/gear/gear_plan.py; the owner gave the gear design to Claude, 2026-12-12).
--
-- A piece has one stat more for each rarity, Rare 1 to Divine 6 (owner, 2026-12-22). `main` is the
-- one it always has: attack on a weapon, max HP on armor (but dodge on Street Fighter Jacket, whose
-- passive needs a dodge), and the stat that fits it best on an accessory. The others are random, and
-- its `favored` stat comes more often than the rest (GearRolls); a Rare piece has no others, so no
-- `favored`. Its rarity and grade set how much they give (GearStats), its act doesn't (owner,
-- 2026-12-10).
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
	-- Story chapter 1 to 10, or 0 for Celestial Rush, Origin Boss, World Boss and raid gear.
	-- The chapter doesn't affect a piece's strength.
	act: number,
	-- The story act that chapter is in; left out for Act 1's (and for the modes' gear).
	storyAct: number?,
	-- The stat it always has, and the extra one it rolls most often (see above).
	main: GearTypes.Stat,
	favored: GearTypes.Stat?,
	-- Its favored stat is always one of its extra stats, because its passive needs it.
	always: boolean?,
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
		main = "attack",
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
	StreetFighterJacket = {
		name = "Street Fighter Jacket",
		slot = "Armor",
		rarity = "Rare",
		act = 1,
		main = "dodge",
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
		main = "critChance",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "critChance",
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
		main = "attack",
		favored = "critDamage",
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
		main = "attack",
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
		main = "maxHp",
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
		main = "attackSpeed",
		passive = {
			name = "On the Minute",
			blocks = {
				{ on = "Timer", seconds = 12, effects = { { kind = "Energy", amount = 8 } } },
			},
		},
	},
	EnforcersKnuckles = {
		name = "Enforcer's Knuckles",
		slot = "Weapon",
		rarity = "Epic",
		act = 2,
		main = "attack",
		favored = "critDamage",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "critChance",
		favored = "critDamage",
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
		main = "attack",
		favored = "special",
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
		main = "attack",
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
		main = "maxHp",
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
	CombatMedicPouch = {
		name = "Combat Medic Pouch",
		slot = "Accessory",
		rarity = "Rare",
		act = 3,
		main = "maxHp",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "attack",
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
		main = "attack",
		favored = "critDamage",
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
		main = "attack",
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
	HydraBattleVest = {
		name = "HYDRA Battle Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 4,
		main = "maxHp",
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
		main = "energyGain",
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
		main = "attack",
		favored = "special",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "damageReduction",
		favored = "dodge",
		always = true,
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
		main = "critChance",
		favored = "dodge",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "attack",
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
		main = "critChance",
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
		main = "maxHp",
		passive = {
			name = "Stress Test",
			blocks = {
				{ on = "HpBelow", share = 0.6, effects = { { kind = "Energy", amount = 8 } } },
			},
		},
	},
	TesseractPoweredRifle = {
		name = "Tesseract-Powered Rifle",
		slot = "Weapon",
		rarity = "Epic",
		act = 5,
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "attackSpeed",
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
		main = "maxHp",
		favored = "attack",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "attack",
		favored = "energyGain",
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
		main = "attack",
		passive = {
			name = "Ringing Blow",
			blocks = {
				{ on = "Crit", effects = { { kind = "Status", effect = "Stun", to = "Target", seconds = 0.4 } } },
			},
		},
	},
	ReinforcedSteelVest = {
		name = "Reinforced Steel Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 6,
		main = "maxHp",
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
		main = "attack",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "maxHp",
		favored = "attack",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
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
		main = "maxHp",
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
		main = "energyGain",
		passive = {
			name = "Peak Charge",
			blocks = {
				{ on = "Crit", once = "Wave", effects = { { kind = "Energy", amount = 7 } } },
			},
		},
	},
	CondorsFlightHelmet = {
		name = "Condor's Flight Helmet",
		slot = "Armor",
		rarity = "Epic",
		act = 7,
		main = "maxHp",
		favored = "critChance",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "dodge",
		always = true,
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attackSpeed",
		favored = "special",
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
		main = "attack",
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
		main = "maxHp",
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
		main = "critChance",
		passive = {
			name = "Lock On",
			blocks = {
				{ on = "Attack", when = { firstHit = true }, effects = { { kind = "Crit" } } },
			},
		},
	},
	StingersArmoredSuit = {
		name = "Stinger's Armored Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 8,
		main = "maxHp",
		favored = "damageReduction",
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
		main = "dodge",
		favored = "energyGain",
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
		main = "attack",
		favored = "lifesteal",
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
		main = "maxHp",
		favored = "dodge",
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
		main = "attack",
		favored = "attackSpeed",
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

	-- Act 9 (Mister Positive, the Symbiote: Chinatown).
	InnerDemonMask = {
		name = "Inner Demon Mask",
		slot = "Accessory",
		rarity = "Rare",
		act = 9,
		main = "critDamage",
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
	CorruptedEnergyCrystal = {
		name = "Corrupted Energy Crystal",
		slot = "Accessory",
		rarity = "Epic",
		act = 9,
		main = "energyGain",
		favored = "special",
		passive = {
			name = "Fault Line",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Strike", to = "MostHp", power = 0.55 } } },
			},
		},
	},
	MisterPositivesDarkEnergyBlade = {
		name = "Mister Positive's Dark Energy Blade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		main = "attack",
		favored = "lifesteal",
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
	SymbiotesLivingArmor = {
		name = "Symbiote's Living Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 9,
		main = "maxHp",
		favored = "lifesteal",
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
	-- New with the chapter split (owner, 2026-12-24: chapter 9 was in two places, and became 9 and 10). The owner
	-- approved the pictures; the names, rarities and passives are Claude's.
	InnerDemonsDao = {
		name = "Inner Demon's Dao",
		slot = "Weapon",
		rarity = "Rare",
		act = 9,
		main = "attack",
		passive = {
			name = "Masked Rush",
			blocks = {
				{ on = "Attack", first = true, effects = { { kind = "Strike", to = "OthersInPlace", power = 0.55 } } },
			},
		},
	},
	InnerDemonSuit = {
		name = "Inner Demon Suit",
		slot = "Armor",
		rarity = "Rare",
		act = 9,
		main = "maxHp",
		passive = {
			name = "No Witnesses",
			blocks = {
				{
					on = "Kill",
					effects = { { kind = "Status", effect = "Guard", to = "Self", strength = 0.16, seconds = 3 } },
				},
			},
		},
	},
	DemonMaskStaff = {
		name = "Demon Mask Staff",
		slot = "Weapon",
		rarity = "Epic",
		act = 9,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Hollow Eyes",
			blocks = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Despair", to = "Target", strength = 0.25, seconds = 1.6 } },
				},
			},
		},
	},
	MisterPositivesSuit = {
		name = "Mister Positive's Suit",
		slot = "Armor",
		rarity = "Legendary",
		act = 9,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Light and Dark",
			blocks = {
				{
					on = "Always",
					when = { selfAbove = 0.5 },
					effects = { { kind = "Mod", stat = "damage", value = 0.1 } },
				},
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.08 } },
				},
			},
		},
	},
	-- Act 10 (Gecko, Hob, Green Imp: Oscorp).
	OscorpPlasmaRifle = {
		name = "Oscorp Plasma Rifle",
		slot = "Weapon",
		rarity = "Rare",
		act = 10,
		main = "attack",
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
	OscorpExperimentalArmor = {
		name = "Oscorp Experimental Armor",
		slot = "Armor",
		rarity = "Rare",
		act = 10,
		main = "maxHp",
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
	HobsFlamingSword = {
		name = "Hob's Flaming Sword",
		slot = "Weapon",
		rarity = "Epic",
		act = 10,
		main = "attack",
		favored = "critChance",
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
		act = 10,
		main = "attack",
		favored = "special",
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
	GreenImpsGlider = {
		name = "Green Imp's Glider",
		slot = "Accessory",
		rarity = "Mythic",
		act = 10,
		main = "attackSpeed",
		favored = "dodge",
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
	-- Added after the sheet (owner, 2026-12-13: an armor for the last chapter, Epic; first asked as a
	-- Legendary, then "make it epic instead"); its art is its own picture,
	-- chapter9_item_scaly_plate.webp. The owner named it.
	ReptilesScalyPlate = {
		name = "Reptile's Scaly Plate",
		slot = "Armor",
		rarity = "Epic",
		act = 10,
		main = "maxHp",
		favored = "damageReduction",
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
	-- New with the chapter split (see chapter 9).
	OscorpKeycard = {
		name = "Oscorp Keycard",
		slot = "Accessory",
		rarity = "Rare",
		act = 10,
		main = "dodge",
		passive = {
			name = "Slip Past Security",
			blocks = {
				{ on = "Dodge", effects = { { kind = "Energy", to = "Self", amount = 7 } } },
			},
		},
	},
	GreenImpsSerum = {
		name = "Green Imp's Serum",
		slot = "Accessory",
		rarity = "Legendary",
		act = 10,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Mad Genius",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.13 },
						{ kind = "Mod", stat = "damageTaken", value = 0.08 },
					},
				},
			},
		},
	},
	-- Story Act 2, Technological Warfare (owner, 2026-12-24): the owner's 63 pieces, seven for each of its first nine
	-- chapters in the order of their lists, and 7 more from when chapter 9 was split. Their lists give no rarity:
	-- Claude reads a chapter's seven as two Rare, two Epic, two Legendary and one Mythic. Passives and abilities
	-- are Claude's (docs/GEAR_PLAN.md).
	-- Act 2, chapter 1 (Klav).
	VibraniumPulseRifle = {
		name = "Vibranium Pulse Rifle",
		slot = "Weapon",
		rarity = "Rare",
		act = 1,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Echo Round",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{
							kind = "Delay",
							to = "Target",
							seconds = 1,
							effects = { { kind = "Strike", to = "Target", power = 0.5 } },
						},
					},
				},
			},
		},
	},
	VibraniumAegisArmor = {
		name = "Vibranium Aegis Armor",
		slot = "Armor",
		rarity = "Rare",
		act = 1,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Sound Dampening",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "HoldTime", value = 0.5, list = { "Stun", "Freeze", "Slow" } } },
				},
			},
		},
	},

	SmugglersHeadset = {
		name = "Smuggler's Headset",
		slot = "Accessory",
		rarity = "Rare",
		act = 1,
		storyAct = 2,
		main = "dodge",
		passive = {
			name = "On Your Cue",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Empower", attacks = 1, value = 0.37 } } },
			},
		},
	},
	SonicAmplifier = {
		name = "Sonic Amplifier",
		slot = "Accessory",
		rarity = "Epic",
		act = 1,
		storyAct = 2,
		main = "special",
		favored = "attack",
		passive = {
			name = "Turn It Up",
			blocks = {
				{
					on = "AnyUltimate",
					others = true,
					effects = { { kind = "Buff", stat = "damage", value = 0.1, seconds = 4 } },
				},
			},
		},
	},
	ResonanceWarplate = {
		name = "Resonance Warplate",
		slot = "Armor",
		rarity = "Epic",
		act = 1,
		storyAct = 2,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Live Conduits",
			blocks = {
				{ on = "Hit", every = 3, effects = { { kind = "Energy", to = "Self", amount = 4 } } },
			},
		},
	},
	SonicRuptureGauntlet = {
		name = "Sonic Rupture Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 1,
		storyAct = 2,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Shattering Note",
			blocks = {
				{
					on = "Crit",
					effects = {
						{ kind = "Strike", to = "TwoNear", power = 0.5 },
						{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.1, seconds = 2 },
					},
				},
			},
		},
	},
	SingularityResonator = {
		name = "Singularity Resonator",
		slot = "Accessory",
		rarity = "Legendary",
		act = 1,
		storyAct = 2,
		main = "attack",
		favored = "energyGain",
		passive = {
			name = "Standing Wave",
			blocks = {
				{
					on = "Timer",
					seconds = 6,
					effects = {
						{ kind = "Strike", to = "MostHp", power = 0.45 },
						{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.4 },
					},
				},
			},
		},
	},
	OmegaResonanceCannon = {
		name = "Omega Resonance Cannon",
		slot = "Weapon",
		rarity = "Mythic",
		act = 1,
		storyAct = 2,
		main = "attack",
		favored = "special",
		passive = {
			name = "Encore",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{
							kind = "Delay",
							seconds = 2,
							effects = { { kind = "Strike", to = "AllInPlace", power = 1.1 } },
						},
					},
				},
			},
		},
		ability = {
			name = "White Noise",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 0.9 },
				{ kind = "Strike", to = "AllInPlace", power = 0.9 },
				{ kind = "Status", effect = "Seal", to = "Struck", seconds = 3 },
			},
		},
	},
	-- Act 2, chapter 2 (Mpaku).
	IronwoodWarSpear = {
		name = "Ironwood War Spear",
		slot = "Weapon",
		rarity = "Rare",
		act = 2,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Through the Ranks",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "Behind", power = 0.45 } } },
			},
		},
	},
	FrostguardCuirass = {
		name = "Frostguard Cuirass",
		slot = "Armor",
		rarity = "Rare",
		act = 2,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Cold to the Touch",
			blocks = {
				{
					on = "Hit",
					once = "Wave",
					effects = { { kind = "Status", effect = "Slow", to = "Attacker", strength = 0.25, seconds = 2 } },
				},
			},
		},
	},

	MountainWarHorn = {
		name = "Mountain War Horn",
		slot = "Accessory",
		rarity = "Rare",
		act = 2,
		storyAct = 2,
		main = "special",
		passive = {
			name = "Call to Arms",
			blocks = {
				{ on = "WaveStart", effects = { { kind = "Energy", to = "Team", amount = 2 } } },
			},
		},
	},
	AvalancheFangPendant = {
		name = "Avalanche Fang Pendant",
		slot = "Accessory",
		rarity = "Epic",
		act = 2,
		storyAct = 2,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Rolling Downhill",
			blocks = {
				{
					on = "AnyKill",
					effects = { { kind = "Stack", stat = "damage", value = 0.05, max = 0.15, scope = "Wave" } },
				},
			},
		},
	},
	MountainbreakerMaul = {
		name = "Mountainbreaker Maul",
		slot = "Weapon",
		rarity = "Epic",
		act = 2,
		storyAct = 2,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Bring Down the Mountain",
			blocks = {
				{
					on = "Kill",
					effects = {
						{ kind = "Strike", to = "Front", power = 1.2 },
						{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.4 },
					},
				},
			},
		},
	},
	ApexWarMask = {
		name = "Apex War Mask",
		slot = "Armor",
		rarity = "Legendary",
		act = 2,
		storyAct = 2,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Stare Down",
			blocks = {
				{
					on = "Hit",
					cooldown = 3,
					effects = { { kind = "Status", effect = "Weaken", to = "Attacker", strength = 0.15, seconds = 2 } },
				},
			},
		},
	},
	HeartOfTheMountain = {
		name = "Heart of the Mountain",
		slot = "Accessory",
		rarity = "Legendary",
		act = 2,
		storyAct = 2,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Mountain's Shelter",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Aura", stat = "regen", value = 0.013, to = "Below", share = 0.4 } },
				},
			},
		},
	},
	GodpeakCleaver = {
		name = "Godpeak Cleaver",
		slot = "Weapon",
		rarity = "Mythic",
		act = 2,
		storyAct = 2,
		main = "attack",
		favored = "special",
		passive = {
			name = "Opening Rite",
			blocks = {
				{
					on = "FirstContact",
					effects = {
						{ kind = "Strike", to = "Target", power = 0.8 },
						{ kind = "Status", effect = "Slow", to = "Target", strength = 0.15, seconds = 1.5 },
					},
				},
			},
		},
		ability = {
			name = "Godpeak Falls",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Status", effect = "Freeze", to = "Struck", seconds = 0.75 },
			},
		},
	},
	-- Act 2, chapter 3 (Death Monger).
	KineticFang = {
		name = "Kinetic Fang",
		slot = "Weapon",
		rarity = "Rare",
		act = 3,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Stored Bite",
			blocks = {
				{ on = "Hit", cooldown = 4, effects = { { kind = "Empower", attacks = 1, value = 0.37 } } },
			},
		},
	},
	VibraniumAegis = {
		name = "Vibranium Aegis",
		slot = "Armor",
		rarity = "Rare",
		act = 3,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Perfect Weave",
			blocks = {
				{
					on = "Always",
					when = { selfAbove = 0.75 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.1 } },
				},
			},
		},
	},

	KineticBeads = {
		name = "Kinetic Beads",
		slot = "Accessory",
		rarity = "Rare",
		act = 3,
		storyAct = 2,
		main = "critDamage",
		passive = {
			name = "Let It Out",
			blocks = {
				{ on = "OwnUltimate", effects = { { kind = "Empower", attacks = 1, value = 1.1 } } },
			},
		},
	},
	PulseConduit = {
		name = "Pulse Conduit",
		slot = "Accessory",
		rarity = "Epic",
		act = 3,
		storyAct = 2,
		main = "energyGain",
		favored = "maxHp",
		passive = {
			name = "Shared Pulse",
			blocks = {
				{ on = "Timer", seconds = 10, effects = { { kind = "Energy", to = "Others", amount = 3 } } },
			},
		},
	},
	Thunderclaw = {
		name = "Thunderclaw",
		slot = "Weapon",
		rarity = "Epic",
		act = 3,
		storyAct = 2,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Pounce",
			blocks = {
				{ on = "Attack", first = true, effects = { { kind = "Strike", to = "Back", power = 1.65 } } },
			},
		},
	},
	TyrantsCarapace = {
		name = "Tyrant's Carapace",
		slot = "Armor",
		rarity = "Legendary",
		act = 3,
		storyAct = 2,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Tyrant's Due",
			blocks = {
				{
					on = "EnemySpecial",
					effects = {
						{ kind = "Energy", to = "Self", amount = 4 },
						{ kind = "Status", effect = "Shield", to = "Self", strength = 0.035 },
					},
				},
			},
		},
	},
	HeartOfTheEclipse = {
		name = "Heart of the Eclipse",
		slot = "Accessory",
		rarity = "Legendary",
		act = 3,
		storyAct = 2,
		main = "damageReduction",
		favored = "maxHp",
		passive = {
			name = "Totality",
			blocks = {
				{
					on = "Timer",
					seconds = 12,
					effects = { { kind = "Status", effect = "Blind", to = "AllInPlace", strength = 0.13, seconds = 3 } },
				},
			},
		},
	},
	SpearOfTheEternalDawn = {
		name = "Spear of the Eternal Dawn",
		slot = "Weapon",
		rarity = "Mythic",
		act = 3,
		storyAct = 2,
		main = "attack",
		favored = "energyGain",
		passive = {
			name = "First Light",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = {
						{ kind = "Mod", stat = "damage", value = 1.5 },
						{ kind = "Heal", to = "Team", share = 0.035 },
					},
				},
			},
		},
		ability = {
			name = "Daybreak",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.7 },
				{ kind = "Heal", to = "Team", share = 0.06 },
			},
		},
	},
	-- Act 2, chapter 4 (Whirlgust, Whip Hero).
	ForgeGuardVest = {
		name = "Forge Guard Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 4,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Heat Shield",
			blocks = {
				{
					on = "Always",
					when = { afterUltimate = 5 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.07 } },
				},
			},
		},
	},
	Rivetbreaker = {
		name = "Rivetbreaker",
		slot = "Weapon",
		rarity = "Rare",
		act = 4,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Impact Driver",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Mod", stat = "damage", value = 0.45 } } },
			},
		},
	},

	ForgeWeldingMask = {
		name = "Forge Welding Mask",
		slot = "Accessory",
		rarity = "Rare",
		act = 4,
		storyAct = 2,
		main = "damageReduction",
		passive = {
			name = "Arc Flash",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.25, seconds = 2 } },
				},
			},
		},
	},
	ArcCapacitor = {
		name = "Arc Capacitor",
		slot = "Accessory",
		rarity = "Epic",
		act = 4,
		storyAct = 2,
		main = "critChance",
		favored = "critDamage",
		passive = {
			name = "Arc Jump",
			blocks = {
				{ on = "Crit", effects = { { kind = "Strike", to = "Second", power = 1.1 } } },
			},
		},
	},
	TitanframeArmor = {
		name = "Titanframe Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 4,
		storyAct = 2,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Counterweight",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.2, scaling = "MissingHp", max = 0.2 } },
				},
			},
		},
	},
	CycloneBlades = {
		name = "Cyclone Blades",
		slot = "Weapon",
		rarity = "Legendary",
		act = 4,
		storyAct = 2,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Spin Up",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "attackSpeed", value = 0.02, max = 0.12, scope = "Wave" } },
				},
			},
		},
	},
	OverdriveReactor = {
		name = "Overdrive Reactor",
		slot = "Accessory",
		rarity = "Legendary",
		act = 4,
		storyAct = 2,
		main = "attackSpeed",
		favored = "lifesteal",
		passive = {
			name = "Overdrive",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "attackSpeed", value = 0.28 } },
				},
			},
		},
	},
	ThunderlashGauntlets = {
		name = "Thunderlash Gauntlets",
		slot = "Weapon",
		rarity = "Mythic",
		act = 4,
		storyAct = 2,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Second Lash",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.3 },
					effects = { { kind = "Strike", to = "Target", power = 1.1 } },
				},
			},
		},
		ability = {
			name = "Whiplash",
			cooldown = 18,
			effects = {
				{ kind = "Strike", to = "Front", power = 2.1 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.6 },
				{ kind = "Strike", to = "Back", power = 2.1 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.6 },
			},
		},
	},
	-- Act 2, chapter 5 (Beatle Hero, Phantom).
	PhaseVisor = {
		name = "Phase Visor",
		slot = "Accessory",
		rarity = "Rare",
		act = 5,
		storyAct = 2,
		main = "critChance",
		passive = {
			name = "See-Through",
			blocks = {
				{
					on = "Always",
					when = { targetTough = true },
					effects = { { kind = "Mod", stat = "critChance", value = 0.1 } },
				},
			},
		},
	},
	QuantumDagger = {
		name = "Quantum Dagger",
		slot = "Weapon",
		rarity = "Rare",
		act = 5,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "In Two Places",
			blocks = {
				{ on = "Attack", every = 5, effects = { { kind = "Strike", to = "RandomOther", power = 0.55 } } },
			},
		},
	},

	PhaseStriders = {
		name = "Phase Striders",
		slot = "Armor",
		rarity = "Rare",
		act = 5,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Head Start",
			blocks = {
				{
					on = "Always",
					when = { waveTime = 4 },
					effects = { { kind = "Mod", stat = "attackSpeed", value = 0.12 } },
				},
			},
		},
	},
	PhaseweaveSuit = {
		name = "Phaseweave Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 5,
		storyAct = 2,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Phase Out",
			blocks = {
				{ on = "Hit", every = 6, effects = { { kind = "Halve", share = 0 } } },
			},
		},
	},
	GravimetricGauntlet = {
		name = "Gravimetric Gauntlet",
		slot = "Weapon",
		rarity = "Epic",
		act = 5,
		storyAct = 2,
		main = "attack",
		favored = "special",
		passive = {
			name = "Collapse",
			blocks = {
				{ on = "AnyKill", effects = { { kind = "Strike", to = "Front", power = 0.55 } } },
			},
		},
	},
	DimensionalAnchor = {
		name = "Dimensional Anchor",
		slot = "Accessory",
		rarity = "Legendary",
		act = 5,
		storyAct = 2,
		main = "damageReduction",
		favored = "energyGain",
		passive = {
			name = "Drop Anchor",
			blocks = {
				{ on = "Always", effects = { { kind = "Immune", list = { "Stun", "Freeze", "Slow" } } } },
				{ on = "Resist", effects = { { kind = "Energy", to = "Self", amount = 6 } } },
			},
		},
	},
	PhantomExosuit = {
		name = "Phantom Exosuit",
		slot = "Armor",
		rarity = "Legendary",
		act = 5,
		storyAct = 2,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Phantom Double",
			blocks = {
				-- The afterimage shows itself, and one that's still standing isn't replaced: no name every 6 s.
				{ on = "Timer", seconds = 6, loud = false, effects = { { kind = "Afterimage" } } },
			},
		},
	},
	RealitySeverer = {
		name = "Reality Severer",
		slot = "Weapon",
		rarity = "Mythic",
		act = 5,
		storyAct = 2,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "One Clean Cut",
			blocks = {
				{ on = "Attack", every = 8, effects = { { kind = "Mod", stat = "damage", value = 2.7 } } },
			},
		},
		ability = {
			name = "Cut the World",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.2 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.1, seconds = 3 },
			},
		},
	},
	-- Act 2, chapter 6 (Barber, Yellowcoat).
	PymParticleCapsule = {
		name = "Pym Particle Capsule",
		slot = "Accessory",
		rarity = "Rare",
		act = 6,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Crack the Capsule",
			blocks = {
				{
					on = "HpBelow",
					share = 0.4,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.06 } },
				},
			},
		},
	},
	QuantumPulsePistol = {
		name = "Quantum Pulse Pistol",
		slot = "Weapon",
		rarity = "Rare",
		act = 6,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Quick Draw",
			blocks = {
				{ on = "Attack", first = true, effects = { { kind = "Mod", stat = "damage", value = 1.1 } } },
			},
		},
	},

	SizeShiftHelmet = {
		name = "Size-Shift Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 6,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Shrink Down",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "dodge", value = 0.07 } },
				},
			},
		},
	},
	MolecularWeaveSuit = {
		name = "Molecular Weave Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 6,
		storyAct = 2,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Reweave",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Cleanse", to = "Self", count = 1 },
						{ kind = "Heal", to = "Self", share = 0.035 },
					},
				},
			},
		},
	},
	PymParticleRegulator = {
		name = "Pym Particle Regulator",
		slot = "Accessory",
		rarity = "Epic",
		act = 6,
		storyAct = 2,
		main = "attack",
		favored = "special",
		passive = {
			name = "Growth Dial",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Stack", stat = "damage", value = 0.04, max = 0.08, scope = "Battle" } },
				},
			},
		},
	},
	StingerGauntlet = {
		name = "Stinger Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 6,
		storyAct = 2,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Double Sting",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.25 },
					effects = {
						{ kind = "Strike", to = "Target", power = 0.5 },
						{ kind = "Strike", to = "Second", power = 0.5 },
					},
				},
			},
		},
	},
	ColossusExosuit = {
		name = "Colossus Exosuit",
		slot = "Armor",
		rarity = "Legendary",
		act = 6,
		storyAct = 2,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Grow Big",
			blocks = {
				{ on = "OwnUltimate", effects = { { kind = "Titan", seconds = 4, power = 0.37 } } },
			},
		},
	},
	QuantumHornetStinger = {
		name = "Quantum Hornet Stinger",
		slot = "Weapon",
		rarity = "Mythic",
		act = 6,
		storyAct = 2,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Pressure Points",
			blocks = {
				{
					on = "Attack",
					every = 6,
					effects = {
						{ kind = "Strike", to = "Target", power = 0.4 },
						{ kind = "Strike", to = "Target", power = 0.4 },
						{ kind = "Strike", to = "Target", power = 0.4 },
						{ kind = "Strike", to = "Target", power = 0.4 },
						{ kind = "Strike", to = "Target", power = 0.4 },
					},
				},
			},
		},
		ability = {
			name = "Shrink and Sting",
			cooldown = 18,
			effects = {
				{ kind = "Hide", seconds = 1.5 },
				{ kind = "Strike", to = "Random", power = 1.1 },
				{ kind = "Strike", to = "Random", power = 1.1 },
				{ kind = "Strike", to = "Random", power = 1.1 },
				{ kind = "Strike", to = "Random", power = 1.1 },
				{ kind = "Strike", to = "Random", power = 1.1 },
			},
		},
	},
	-- Act 2, chapter 7 (Snow Tempest, Titanium Guy, Red Dynamo).
	SteelCombatVest = {
		name = "Steel Combat Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 7,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Fresh Plates",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.06 } },
				},
			},
		},
	},
	PulseCarbine = {
		name = "Pulse Carbine",
		slot = "Weapon",
		rarity = "Rare",
		act = 7,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Heads Down",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = { { kind = "Status", effect = "Weaken", to = "Target", strength = 0.1, seconds = 2 } },
				},
			},
		},
	},

	FrostbittenUshanka = {
		name = "Frostbitten Ushanka",
		slot = "Accessory",
		rarity = "Rare",
		act = 7,
		storyAct = 2,
		main = "attackSpeed",
		passive = {
			name = "Cold Stare",
			blocks = {
				{
					on = "Attack",
					when = { firstHit = true },
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.1, seconds = 2 } },
				},
			},
		},
	},
	CryogenicCapacitor = {
		name = "Cryogenic Capacitor",
		slot = "Accessory",
		rarity = "Epic",
		act = 7,
		storyAct = 2,
		main = "energyGain",
		favored = "special",
		passive = {
			name = "Cold Discharge",
			blocks = {
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Freeze", to = "MostHp", seconds = 0.8 } },
				},
			},
		},
	},
	TitaniumWarplate = {
		name = "Titanium Warplate",
		slot = "Armor",
		rarity = "Epic",
		act = 7,
		storyAct = 2,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Titanium Frame",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", list = { "Freeze", "Slow" } },
						{ kind = "Stat", stat = "maxHp", value = 0.04 },
					},
				},
			},
		},
	},
	AbsoluteZeroCannon = {
		name = "Absolute Zero Cannon",
		slot = "Weapon",
		rarity = "Legendary",
		act = 7,
		storyAct = 2,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Brittle Cold",
			blocks = {
				{
					on = "Attack",
					every = 6,
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.2, seconds = 2 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Slow", "Freeze" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.16 } },
				},
			},
		},
	},
	DynamoReactor = {
		name = "Dynamo Reactor",
		slot = "Accessory",
		rarity = "Legendary",
		act = 7,
		storyAct = 2,
		main = "energyGain",
		favored = "attackSpeed",
		passive = {
			name = "Keep It Turning",
			blocks = {
				{ on = "OwnUltimate", effects = { { kind = "Energy", to = "Self", amount = 16 } } },
			},
		},
	},
	CrimsonOverlordArmor = {
		name = "Crimson Overlord Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 7,
		storyAct = 2,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Return Volley",
			blocks = {
				{ on = "Hit", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.55 } } },
			},
		},
		ability = {
			name = "Crimson Curtain",
			cooldown = 24,
			effects = {
				{ kind = "Status", effect = "Guard", to = "Team", strength = 0.25, seconds = 4 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.04 },
			},
		},
	},
	-- Act 2, chapter 8 (Living Beam, Fire Force, Metal Monger).
	HammerTacticalVest = {
		name = "Hammer Tactical Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 8,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Field Plate",
			blocks = {
				{ on = "Hit", once = "Wave", effects = { { kind = "Halve", share = 0 } } },
			},
		},
	},
	HammerPulseCarbine = {
		name = "Hammer Pulse Carbine",
		slot = "Weapon",
		rarity = "Rare",
		act = 8,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Hot Reload",
			blocks = {
				{ on = "Kill", effects = { { kind = "Empower", attacks = 2, value = 0.7 } } },
			},
		},
	},

	ArmsDealersCase = {
		name = "Arms Dealer's Case",
		slot = "Accessory",
		rarity = "Rare",
		act = 8,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Mint Condition",
			blocks = {
				{
					on = "Always",
					when = { selfAbove = 0.75 },
					effects = { { kind = "Mod", stat = "damage", value = 0.07 } },
				},
			},
		},
	},
	DroneCommandModule = {
		name = "Drone Command Module",
		slot = "Accessory",
		rarity = "Epic",
		act = 8,
		storyAct = 2,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Drone Support",
			blocks = {
				{ on = "Timer", seconds = 4, effects = { { kind = "Strike", to = "Random", power = 0.55 } } },
			},
		},
	},
	TitanAssaultPlating = {
		name = "Titan Assault Plating",
		slot = "Armor",
		rarity = "Epic",
		act = 8,
		storyAct = 2,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Brace for It",
			blocks = {
				{ on = "Hit", when = { specialHit = true }, effects = { { kind = "Halve", share = 0.4 } } },
			},
		},
	},
	FirepowerSiegeCannon = {
		name = "Firepower Siege Cannon",
		slot = "Weapon",
		rarity = "Legendary",
		act = 8,
		storyAct = 2,
		main = "attack",
		favored = "special",
		passive = {
			name = "Siege Fire",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Strike", to = "Back", power = 0.6 },
						{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.15, seconds = 4 },
					},
				},
			},
		},
	},
	LivingLaserCore = {
		name = "Living Laser Core",
		slot = "Accessory",
		rarity = "Legendary",
		act = 8,
		storyAct = 2,
		main = "attack",
		favored = "special",
		passive = {
			name = "Light Sweep",
			blocks = {
				{ on = "Timer", seconds = 5, effects = { { kind = "Strike", to = "AllInPlace", power = 0.34 } } },
			},
		},
	},
	IronMongerWarplate = {
		name = "Iron Monger Warplate",
		slot = "Armor",
		rarity = "Mythic",
		act = 8,
		storyAct = 2,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Market Share",
			blocks = {
				{
					on = "AnyKill",
					effects = {
						{ kind = "Energy", to = "Self", amount = 4 },
						{ kind = "Heal", to = "Self", share = 0.02 },
					},
				},
			},
		},
		ability = {
			name = "Everything Must Go",
			cooldown = 25,
			effects = {
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "MostHp", power = 3 },
			},
		},
	},
	-- Act 2, chapter 9 (Radioactive Guy, Ezzkil Sten, Aldich Kian).
	ExtremisReactorCore = {
		name = "Extremis Reactor Core",
		slot = "Accessory",
		rarity = "Epic",
		act = 9,
		storyAct = 2,
		main = "critDamage",
		favored = "attack",
		passive = {
			name = "Runaway Heat",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.017, scaling = "Unhit", max = 0.17 } },
				},
			},
		},
	},
	InfernoGauntlet = {
		name = "Inferno Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		storyAct = 2,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Set Alight",
			blocks = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.4, seconds = 4 } },
				},
			},
		},
	},
	ExtremisOverlordArmor = {
		name = "Extremis Overlord Armor",
		slot = "Armor",
		rarity = "Legendary",
		act = 9,
		storyAct = 2,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Too Hot to Touch",
			blocks = {
				{
					on = "Hit",
					cooldown = 3,
					effects = { { kind = "Status", effect = "Burn", to = "Attacker", strength = 0.12, seconds = 3 } },
				},
				{ on = "Always", when = { selfBelow = 0.5 }, effects = { { kind = "Regen", share = 0.012 } } },
			},
		},
	},
	-- New with the chapter split (see Act 1's chapter 9). The fists' picture, two molten dragon heads, is the one
	-- the owner picked.
	ExtremisInjector = {
		name = "Extremis Injector",
		slot = "Weapon",
		rarity = "Rare",
		act = 9,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Hot Dose",
			blocks = {
				{ on = "Attack", every = 5, effects = { { kind = "Heal", to = "Self", share = 0.022 } } },
			},
		},
	},
	ScorchedDogTags = {
		name = "Scorched Dog Tags",
		slot = "Accessory",
		rarity = "Rare",
		act = 9,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Got Your Back",
			blocks = {
				{
					on = "AllyBelow",
					share = 0.5,
					others = true,
					effects = { { kind = "Status", effect = "Regen", to = "Ally", strength = 0.028, seconds = 4 } },
				},
			},
		},
	},

	SingedFieldJacket = {
		name = "Singed Field Jacket",
		slot = "Armor",
		rarity = "Rare",
		act = 9,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Nothing Left to Burn",
			blocks = {
				{ on = "Always", effects = { { kind = "Immune", list = { "Burn", "Poison" } } } },
			},
		},
	},
	ContainmentVest = {
		name = "Containment Vest",
		slot = "Armor",
		rarity = "Epic",
		act = 9,
		storyAct = 2,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Vent the Heat",
			blocks = {
				{
					on = "Hit",
					every = 6,
					effects = { { kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.14, seconds = 3 } },
				},
			},
		},
	},
	DragonfireFists = {
		name = "Dragonfire Fists",
		slot = "Weapon",
		rarity = "Mythic",
		act = 9,
		storyAct = 2,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Second Bite",
			blocks = {
				{
					on = "Attack",
					every = 3,
					effects = {
						{ kind = "Strike", to = "Target", power = 0.55 },
						{ kind = "Status", effect = "Burn", to = "Target", strength = 0.15, seconds = 3 },
					},
				},
			},
		},
		ability = {
			name = "Twin Dragon Dance",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1 },
				{ kind = "Strike", to = "AllInPlace", power = 1 },
				{ kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.3, seconds = 4 },
			},
		},
	},
	-- Act 2, chapter 10 (Canto).
	InitiatesSignet = {
		name = "Initiate's Signet",
		slot = "Accessory",
		rarity = "Rare",
		act = 10,
		storyAct = 2,
		main = "energyGain",
		passive = {
			name = "First Lesson",
			blocks = {
				{ on = "BattleStart", effects = { { kind = "Energy", to = "Self", amount = 20 } } },
			},
		},
	},
	JadeExecutionBlade = {
		name = "Jade Execution Blade",
		slot = "Weapon",
		rarity = "Rare",
		act = 10,
		storyAct = 2,
		main = "attack",
		passive = {
			name = "Final Cut",
			blocks = {
				{
					on = "Always",
					when = { targetBelow = 0.3 },
					effects = { { kind = "Mod", stat = "damage", value = 0.25 } },
				},
			},
		},
	},

	InitiatesGi = {
		name = "Initiate's Gi",
		slot = "Armor",
		rarity = "Rare",
		act = 10,
		storyAct = 2,
		main = "maxHp",
		passive = {
			name = "Block Drill",
			blocks = {
				{ on = "Hit", every = 5, effects = { { kind = "Halve" } } },
			},
		},
	},
	TenRingsSentinelArmor = {
		name = "Ten Rings Sentinel Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 10,
		storyAct = 2,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Sentinel's Oath",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Aura", stat = "damageTaken", value = -0.08, to = "LeastHpHero" } },
				},
			},
		},
	},
	SovereignsTenRings = {
		name = "Sovereign's Ten Rings",
		slot = "Accessory",
		rarity = "Mythic",
		act = 10,
		storyAct = 2,
		main = "special",
		favored = "energyGain",
		passive = {
			name = "All Ten",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
						{ kind = "Strike", to = "Random", power = 0.35 },
					},
				},
			},
		},
		ability = {
			name = "Ten as One",
			cooldown = 30,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2.4 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.06 },
			},
		},
	},
	-- New with the chapter split.
	TempleGuardHalberd = {
		name = "Temple Guard Halberd",
		slot = "Weapon",
		rarity = "Epic",
		act = 10,
		storyAct = 2,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Hold the Gate",
			blocks = {
				{ on = "EnemySpecial", effects = { { kind = "Strike", to = "Attacker", power = 0.85 } } },
			},
		},
	},
	JadeDragonStaff = {
		name = "Jade Dragon Staff",
		slot = "Weapon",
		rarity = "Legendary",
		act = 10,
		storyAct = 2,
		main = "attack",
		favored = "energyGain",
		passive = {
			name = "Jade Spirit",
			blocks = {
				{
					on = "Timer",
					seconds = 7,
					effects = {
						{ kind = "Strike", to = "MostHp", power = 0.9 },
						{ kind = "Heal", to = "LeastHpHero", share = 0.02 },
					},
				},
			},
		},
	},
	CantosRoyalRobe = {
		name = "Canto's Royal Robe",
		slot = "Armor",
		rarity = "Legendary",
		act = 10,
		storyAct = 2,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Ring Ward",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.05 } },
				},
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.05 } },
				},
				{
					on = "Always",
					when = { selfHas = { "Shield" } },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.08 } },
				},
			},
		},
	},
	-- Story Act 3, Age of Evolution (owner, 2026-12-29): each chapter drops 3 Epics, 2 Legendaries, 2 Mythics and 1
	-- Secret. The item sheets have seven a chapter; the eighth, each chapter's Mythic armor, is on two sheets of its own
	-- (docs/GEAR_PLAN.md, "Story Act 3"). Names, stats, passives and abilities are Claude's.
	-- Act 3, chapter 1 (Morphique).
	BrotherhoodKnife = {
		name = "Brotherhood Knife",
		slot = "Weapon",
		rarity = "Epic",
		act = 1,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Knife in the Dark",
			blocks = {
				{
					on = "Always",
					when = { targetBusy = true },
					effects = { { kind = "Mod", stat = "damage", value = 0.11 } },
				},
			},
		},
	},
	BrotherhoodVest = {
		name = "Brotherhood Vest",
		slot = "Armor",
		rarity = "Epic",
		act = 1,
		storyAct = 3,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Rally the Cause",
			blocks = { { on = "Hit", every = 4, effects = { { kind = "Energy", to = "Team", amount = 1.5 } } } },
		},
	},
	PsionicCirclet = {
		name = "Psionic Circlet",
		slot = "Accessory",
		rarity = "Epic",
		act = 1,
		storyAct = 3,
		main = "energyGain",
		favored = "special",
		passive = {
			name = "Mind Static",
			blocks = {
				{
					on = "EnemySpecial",
					effects = { { kind = "Status", effect = "Weaken", to = "Attacker", strength = 0.2, seconds = 2 } },
				},
			},
		},
	},
	CrescentReaper = {
		name = "Crescent Reaper",
		slot = "Weapon",
		rarity = "Legendary",
		act = 1,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Follow Through",
			blocks = { { on = "Kill", effects = { { kind = "Strike", to = "OthersInPlace", power = 1.5 } } } },
		},
	},
	HornguardCarapace = {
		name = "Hornguard Carapace",
		slot = "Armor",
		rarity = "Legendary",
		act = 1,
		storyAct = 3,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Horns Out",
			blocks = { { on = "Hit", every = 3, effects = { { kind = "Strike", to = "Attacker", power = 0.9 } } } },
		},
	},
	MetamorphBlades = {
		name = "Metamorph Blades",
		slot = "Weapon",
		rarity = "Mythic",
		act = 1,
		storyAct = 3,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Two Faces",
			blocks = {
				{ on = "Attack", every = 2, offset = 1, effects = { { kind = "Mod", stat = "damage", value = 0.45 } } },
				{ on = "Attack", every = 2, offset = 2, effects = { { kind = "Heal", to = "Self", share = 0.009 } } },
			},
		},
		ability = {
			name = "Anyone Could Be Her",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Status", effect = "Confuse", to = "Struck", strength = 0.15, seconds = 3 },
			},
		},
	},
	ShapeshiftersHide = {
		name = "Shapeshifter's Hide",
		slot = "Armor",
		rarity = "Mythic",
		act = 1,
		storyAct = 3,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Borrowed Face",
			blocks = {
				{
					on = "Hit",
					every = 6,
					effects = {
						{ kind = "Halve", share = 0 },
						{ kind = "Status", effect = "Confuse", to = "Attacker", strength = 0.15, seconds = 3 },
					},
				},
			},
		},
		ability = {
			name = "Perfect Disguise",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 1.5 },
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 4 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.35, seconds = 4 },
				{ kind = "Status", effect = "Reflect", to = "Self", strength = 0.3, seconds = 4 },
			},
		},
	},
	CrownOfEvolution = {
		name = "Crown of Evolution",
		slot = "Accessory",
		rarity = "Secret",
		act = 1,
		storyAct = 3,
		main = "special",
		favored = "energyGain",
		passive = {
			name = "Rapid Mutation",
			blocks = {
				{
					on = "Timer",
					seconds = 5,
					inTurn = true,
					options = {
						{ name = "Claws", effects = { { kind = "Buff", stat = "damage", value = 0.25, seconds = 5 } } },
						{
							name = "Hide",
							effects = { { kind = "Buff", stat = "damageTaken", value = -0.12, seconds = 5 } },
						},
						{ name = "Spark", effects = { { kind = "Energy", to = "Self", amount = 7 } } },
					},
					effects = {},
				},
			},
		},
		ability = {
			name = "The Next Step",
			cooldown = 24,
			effects = {
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.15, seconds = 5 },
				{ kind = "Status", effect = "Haste", to = "Team", strength = 0.1, seconds = 5 },
				{ kind = "Energy", to = "Team", amount = 2 },
			},
		},
	},
	-- Act 3, chapter 2 (Senti Robot).
	HunterRifle = {
		name = "Hunter Rifle",
		slot = "Weapon",
		rarity = "Epic",
		act = 2,
		storyAct = 3,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Target Lock",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "attackSpeed", value = 0.02, max = 0.1, scope = "Target" } },
				},
			},
		},
	},
	HunterPlating = {
		name = "Hunter Plating",
		slot = "Armor",
		rarity = "Epic",
		act = 2,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Learning Curve",
			blocks = {
				{ on = "Hit", effects = { { kind = "Stack", stat = "damageTaken", value = -0.01, max = -0.06 } } },
			},
		},
	},
	HunterVisor = {
		name = "Hunter Visor",
		slot = "Accessory",
		rarity = "Epic",
		act = 2,
		storyAct = 3,
		main = "critChance",
		favored = "critDamage",
		passive = {
			name = "Weak Point Scan",
			blocks = {
				{
					on = "Timer",
					seconds = 6,
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "MostHp", strength = 0.13, seconds = 2 },
					},
				},
			},
		},
	},
	HunterBeamCannon = {
		name = "Hunter Beam Cannon",
		slot = "Weapon",
		rarity = "Legendary",
		act = 2,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Clean Sweep",
			blocks = { { on = "Attack", every = 3, effects = { { kind = "Strike", to = "AllBehind", power = 0.37 } } } },
		},
	},
	PrimeHunterArmor = {
		name = "Prime Hunter Armor",
		slot = "Armor",
		rarity = "Legendary",
		act = 2,
		storyAct = 3,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Countermeasures",
			blocks = {
				{
					on = "EnemySpecial",
					effects = { { kind = "Status", effect = "Guard", to = "Self", strength = 0.14, seconds = 3 } },
				},
			},
		},
	},
	AdaptiveCore = {
		name = "Adaptive Core",
		slot = "Accessory",
		rarity = "Mythic",
		act = 2,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Learned Behavior",
			blocks = {
				{
					on = "EnemySpecial",
					effects = { { kind = "Stack", stat = "damage", value = 0.05, max = 0.2, scope = "Battle" } },
				},
			},
		},
		ability = {
			name = "Search and Destroy",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.1, seconds = 3 },
			},
		},
	},
	OverseerWarplate = {
		name = "Overseer Warplate",
		slot = "Armor",
		rarity = "Mythic",
		act = 2,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Return Fire",
			blocks = {
				{
					on = "Hit",
					every = 3,
					effects = { { kind = "Halve" }, { kind = "Strike", to = "Attacker", power = 0.6 } },
				},
			},
		},
		ability = {
			name = "Hunter Protocol",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 5 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.3, seconds = 5 },
				{ kind = "Energy", to = "Self", amount = 10 },
			},
		},
	},
	FinalDirective = {
		name = "Final Directive",
		slot = "Weapon",
		rarity = "Secret",
		act = 2,
		storyAct = 3,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Termination Order",
			blocks = {
				{
					on = "Always",
					when = { targetBelow = 0.4 },
					effects = { { kind = "Mod", stat = "damage", value = 0.4 } },
				},
				{
					on = "Kill",
					effects = { { kind = "Status", effect = "Haste", to = "Self", strength = 0.2, seconds = 4 } },
				},
			},
		},
		ability = {
			name = "Prime Directive",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 5 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.75 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
	},
	-- Act 3, chapter 3 (Jugg Titan).
	PistonHammer = {
		name = "Piston Hammer",
		slot = "Weapon",
		rarity = "Epic",
		act = 3,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Full Stroke",
			blocks = {
				{
					on = "Attack",
					every = 6,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.4 },
						{ kind = "Status", effect = "Stun", to = "Target", seconds = 0.3 },
					},
				},
			},
		},
	},
	EnhancedCombatVest = {
		name = "Enhanced Combat Vest",
		slot = "Armor",
		rarity = "Epic",
		act = 3,
		storyAct = 3,
		main = "maxHp",
		favored = "attackSpeed",
		passive = {
			name = "Emergency Dose",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = { { kind = "Status", effect = "Regen", to = "Self", strength = 0.017, seconds = 4 } },
				},
			},
		},
	},
	EnhancerSerum = {
		name = "Enhancer Serum",
		slot = "Accessory",
		rarity = "Epic",
		act = 3,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Peak Hours",
			blocks = {
				{
					on = "Always",
					when = { waveTime = 5 },
					effects = { { kind = "Mod", stat = "damage", value = 0.18 } },
				},
			},
		},
	},
	MagmaMace = {
		name = "Magma Mace",
		slot = "Weapon",
		rarity = "Legendary",
		act = 3,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Cracked Ground",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Strike", to = "OthersInPlace", power = 0.35 },
						{ kind = "Status", effect = "Burn", to = "Target", strength = 0.1, seconds = 3 },
					},
				},
			},
		},
	},
	UnstoppableArmor = {
		name = "Unstoppable Armor",
		slot = "Armor",
		rarity = "Legendary",
		act = 3,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Gather Momentum",
			blocks = { { on = "Attack", effects = { { kind = "Stack", stat = "damage", value = 0.015, max = 0.15 } } } },
		},
	},
	TitansRubyHeart = {
		name = "Titan's Ruby Heart",
		slot = "Accessory",
		rarity = "Mythic",
		act = 3,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Heavy Heartbeat",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Status", effect = "Shield", to = "Self", strength = 0.08 },
						{ kind = "Empower", attacks = 1, value = 0.8 },
					},
				},
			},
		},
		ability = {
			name = "Nothing Stops It",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.75 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.5 },
			},
		},
	},
	LivingMagmaArmor = {
		name = "Living Magma Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 3,
		storyAct = 3,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Lava Skin",
			blocks = {
				{
					on = "Hit",
					cooldown = 3,
					effects = { { kind = "Status", effect = "Burn", to = "Attacker", strength = 0.2, seconds = 3 } },
				},
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.1 } },
				},
			},
		},
		ability = {
			name = "Walking Volcano",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 4 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.25, seconds = 4 },
				{ kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.25, seconds = 4 },
			},
		},
	},
	CataclysmAxe = {
		name = "Cataclysm Axe",
		slot = "Weapon",
		rarity = "Secret",
		act = 3,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Molten Edge",
			blocks = {
				{
					on = "Attack",
					every = 3,
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.15, seconds = 4 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Burn" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.12 } },
				},
			},
		},
		ability = {
			name = "Split the Mountain",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2 },
				{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.3, seconds = 4 },
				{ kind = "Status", effect = "ArmorBreak", to = "Struck", strength = 0.1, seconds = 3 },
			},
		},
	},
	-- Act 3, chapter 4 (Bladetooth, Professor Magnet).
	MagneticLance = {
		name = "Magnetic Lance",
		slot = "Weapon",
		rarity = "Epic",
		act = 4,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Pulled In",
			blocks = { { on = "Attack", every = 5, effects = { { kind = "Strike", to = "Back", power = 0.8 } } } },
		},
	},
	ScrapIronPlate = {
		name = "Scrap Iron Plate",
		slot = "Armor",
		rarity = "Epic",
		act = 4,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Scrap Collector",
			blocks = {
				{ on = "AnyKill", effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.03 } } },
			},
		},
	},
	LodestonePendant = {
		name = "Lodestone Pendant",
		slot = "Accessory",
		rarity = "Epic",
		act = 4,
		storyAct = 3,
		main = "damageReduction",
		favored = "maxHp",
		passive = {
			name = "Return to Sender",
			blocks = {
				{
					on = "Hit",
					when = { attackerRanged = true },
					effects = { { kind = "Strike", to = "Attacker", power = 0.5 } },
				},
			},
		},
	},
	BladetoothsClaws = {
		name = "Bladetooth's Claws",
		slot = "Weapon",
		rarity = "Legendary",
		act = 4,
		storyAct = 3,
		main = "attack",
		favored = "lifesteal",
		passive = {
			name = "Feral",
			blocks = {
				{
					on = "Crit",
					effects = {
						{ kind = "Status", effect = "Bleed", to = "Target", strength = 0.3, seconds = 4 },
						{ kind = "Heal", to = "Self", share = 0.02 },
					},
				},
			},
		},
	},
	MagnetsRegalia = {
		name = "Magnet's Regalia",
		slot = "Armor",
		rarity = "Legendary",
		act = 4,
		storyAct = 3,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Iron Filings",
			blocks = {
				{
					on = "Hit",
					every = 5,
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "AllInPlace", strength = 0.08, seconds = 3 },
					},
				},
			},
		},
	},
	CrownOfPolarity = {
		name = "Crown of Polarity",
		slot = "Accessory",
		rarity = "Mythic",
		act = 4,
		storyAct = 3,
		main = "special",
		favored = "energyGain",
		passive = {
			name = "North and South",
			blocks = {
				{
					on = "Timer",
					seconds = 6,
					inTurn = true,
					options = {
						{
							name = "North",
							effects = {
								{
									kind = "Status",
									effect = "ArmorBreak",
									to = "AllInPlace",
									strength = 0.1,
									seconds = 3,
								},
							},
						},
						{
							name = "South",
							effects = { { kind = "Status", effect = "Shield", to = "Team", strength = 0.025 } },
						},
					},
					effects = {},
				},
			},
		},
		ability = {
			name = "Iron Storm",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Strike", to = "Random", power = 0.75 },
				{ kind = "Status", effect = "ArmorBreak", to = "AllInPlace", strength = 0.12, seconds = 4 },
			},
		},
	},
	MagneticSovereignArmor = {
		name = "Magnetic Sovereign Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 4,
		storyAct = 3,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Repulsion",
			blocks = {
				{
					on = "Hit",
					when = { chance = 0.25 },
					effects = {
						{ kind = "Strike", to = "Attacker", power = 0.6 },
						{ kind = "Status", effect = "Stun", to = "Attacker", seconds = 0.5 },
					},
				},
			},
		},
		ability = {
			name = "Magnetic Shell",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Guard", to = "Team", strength = 0.2, seconds = 4 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.04 },
			},
		},
	},
	PoleshiftBlade = {
		name = "Poleshift Blade",
		slot = "Weapon",
		rarity = "Secret",
		act = 4,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Long Arm",
			blocks = { { on = "Attack", effects = { { kind = "Strike", to = "Back", power = 0.42 } } } },
		},
		ability = {
			name = "Crush the Field",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2.4 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.75 },
			},
		},
	},
	-- Act 3, chapter 5 (Absorbing Guy, Abom).
	GammaKnuckles = {
		name = "Gamma Knuckles",
		slot = "Weapon",
		rarity = "Epic",
		act = 5,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Bad Temper",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damage", value = 0.25 } },
				},
			},
		},
	},
	GammaHazardPlate = {
		name = "Gamma Hazard Plate",
		slot = "Armor",
		rarity = "Epic",
		act = 5,
		storyAct = 3,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Soak It Up",
			blocks = { { on = "Hit", every = 4, effects = { { kind = "Heal", to = "Self", share = 0.033 } } } },
		},
	},
	GammaShardNecklace = {
		name = "Gamma Shard Necklace",
		slot = "Accessory",
		rarity = "Epic",
		act = 5,
		storyAct = 3,
		main = "critChance",
		favored = "attack",
		passive = {
			name = "Fallout",
			blocks = {
				{
					on = "Kill",
					by = "Hit",
					effects = {
						{ kind = "Status", effect = "Poison", to = "AllInPlace", strength = 0.01, seconds = 4 },
					},
				},
			},
		},
	},
	IrradiatedGauntlet = {
		name = "Irradiated Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 5,
		storyAct = 3,
		main = "attack",
		favored = "maxHp",
		passive = {
			name = "Half-Life",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.35 },
						{ kind = "Status", effect = "Poison", to = "Target", strength = 0.01, seconds = 6 },
					},
				},
			},
		},
	},
	GammaReactorPlate = {
		name = "Gamma Reactor Plate",
		slot = "Armor",
		rarity = "Legendary",
		act = 5,
		storyAct = 3,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Meltdown",
			blocks = {
				{ on = "HpBelow", share = 0.5, effects = { { kind = "Strike", to = "AllInPlace", power = 0.8 } } },
			},
		},
	},
	AbominableHeart = {
		name = "Abominable Heart",
		slot = "Accessory",
		rarity = "Mythic",
		act = 5,
		storyAct = 3,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Bigger Every Time",
			blocks = {
				{
					on = "AnyKill",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.02, max = 0.16, scope = "Battle" },
						{ kind = "Heal", to = "Self", share = 0.015 },
					},
				},
			},
		},
		ability = {
			name = "Gamma Quake",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.85 },
				{ kind = "Status", effect = "Poison", to = "Struck", strength = 0.01, seconds = 6 },
			},
		},
	},
	AbsorbingHide = {
		name = "Absorbing Hide",
		slot = "Armor",
		rarity = "Mythic",
		act = 5,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Hard as What Hits It",
			blocks = {
				{
					on = "Hit",
					effects = { { kind = "Stack", stat = "damageTaken", value = -0.012, max = -0.12, scope = "Wave" } },
				},
			},
		},
		ability = {
			name = "Stone, Steel, Anything",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.4, seconds = 5 },
				{ kind = "Status", effect = "Reflect", to = "Self", strength = 0.4, seconds = 5 },
			},
		},
	},
	GammaKingsGauntlet = {
		name = "Gamma King's Gauntlet",
		slot = "Weapon",
		rarity = "Secret",
		act = 5,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Twice the Fist",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Mod", stat = "damage", value = 1.1 },
						{ kind = "Status", effect = "Poison", to = "Target", strength = 0.01, seconds = 4 },
					},
				},
			},
		},
		ability = {
			name = "Ground Zero",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "MostHp", power = 4.5 },
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Status", effect = "Poison", to = "Struck", strength = 0.01, seconds = 6 },
			},
		},
	},
	-- Act 3, chapter 6 (B-Bomb, Red Angry Hero).
	BreachingHammer = {
		name = "Breaching Hammer",
		slot = "Weapon",
		rarity = "Epic",
		act = 6,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Breach and Clear",
			blocks = {
				{ on = "Attack", first = true, effects = { { kind = "Strike", to = "AllInPlace", power = 0.55 } } },
			},
		},
	},
	GammaTrooperArmor = {
		name = "Gamma Trooper Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 6,
		storyAct = 3,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Dig In",
			blocks = {
				{
					on = "Always",
					when = { waveTime = 6 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.09 } },
				},
			},
		},
	},
	CommandersAmulet = {
		name = "Commander's Amulet",
		slot = "Accessory",
		rarity = "Epic",
		act = 6,
		storyAct = 3,
		main = "special",
		favored = "critChance",
		passive = {
			name = "Open Fire",
			blocks = {
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Might", to = "Others", strength = 0.08, seconds = 4 } },
				},
			},
		},
	},
	RedHotAxe = {
		name = "Red-Hot Axe",
		slot = "Weapon",
		rarity = "Legendary",
		act = 6,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Running Hot",
			blocks = {
				{
					on = "Always",
					when = { afterUltimate = 5 },
					effects = { { kind = "Mod", stat = "attackSpeed", value = 0.21 } },
				},
			},
		},
	},
	PressurePlateArmor = {
		name = "Pressure Plate Armor",
		slot = "Armor",
		rarity = "Legendary",
		act = 6,
		storyAct = 3,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Under Pressure",
			blocks = { { on = "Hit", effects = { { kind = "Stack", stat = "damage", value = 0.015, max = 0.15 } } } },
		},
	},
	RedlineCore = {
		name = "Redline Core",
		slot = "Accessory",
		rarity = "Mythic",
		act = 6,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Chain Detonation",
			blocks = {
				{ on = "TeamCrit", every = 5, effects = { { kind = "Strike", to = "AllInPlace", power = 0.9 } } },
			},
		},
		ability = {
			name = "Red Alert",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Strike", to = "Random", power = 1 },
				{ kind = "Status", effect = "Burn", to = "AllInPlace", strength = 0.35, seconds = 4 },
			},
		},
	},
	SupergammaArmor = {
		name = "Supergamma Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 6,
		storyAct = 3,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Never Cools Down",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damage", value = 0.3 }, { kind = "Regen", share = 0.013 } },
				},
			},
		},
		ability = {
			name = "Boiling Over",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Might", to = "Self", strength = 0.4, seconds = 6 },
				{ kind = "Status", effect = "Haste", to = "Self", strength = 0.2, seconds = 6 },
			},
		},
	},
	AxeOfTheRedGeneral = {
		name = "Axe of the Red General",
		slot = "Weapon",
		rarity = "Secret",
		act = 6,
		storyAct = 3,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Rules of Engagement",
			blocks = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.45, seconds = 4 } },
				},
				{
					on = "Always",
					when = { targetTough = true },
					effects = { { kind = "Mod", stat = "damage", value = 0.2 } },
				},
			},
		},
		ability = {
			name = "Last Warning",
			cooldown = 22,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 0.8 },
				{ kind = "Strike", to = "AllInPlace", power = 1 },
				{ kind = "Strike", to = "AllInPlace", power = 1.4 },
			},
		},
	},
	-- Act 3, chapter 7 (Wonder Skroll Lieutenant, Bokpai, Wonder Skroll).
	InfiltratorsKris = {
		name = "Infiltrator's Kris",
		slot = "Weapon",
		rarity = "Epic",
		act = 7,
		storyAct = 3,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Double Agent",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = { { kind = "Status", effect = "Confuse", to = "Target", strength = 0.2, seconds = 3 } },
				},
			},
		},
	},
	SkrollSkinsuit = {
		name = "Skroll Skinsuit",
		slot = "Armor",
		rarity = "Epic",
		act = 7,
		storyAct = 3,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Stretch With It",
			blocks = { { on = "Hit", every = 3, effects = { { kind = "Halve" } } } },
		},
	},
	SkrollGenomeMedallion = {
		name = "Skroll Genome Medallion",
		slot = "Accessory",
		rarity = "Epic",
		act = 7,
		storyAct = 3,
		main = "energyGain",
		favored = "special",
		passive = {
			name = "Copycat",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Energy", to = "Self", amount = 4 } } },
			},
		},
	},
	FrostclawGauntlet = {
		name = "Frostclaw Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 7,
		storyAct = 3,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Cold Grip",
			blocks = { { on = "Attack", effects = { { kind = "Chill", count = 5, seconds = 0.6, power = 1.2 } } } },
		},
	},
	CrystalbackArmor = {
		name = "Crystalback Armor",
		slot = "Armor",
		rarity = "Legendary",
		act = 7,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Ice Thorns",
			blocks = {
				{
					on = "Hit",
					every = 4,
					effects = {
						{ kind = "Strike", to = "Attacker", power = 0.5 },
						{ kind = "Status", effect = "Slow", to = "Attacker", strength = 0.17, seconds = 2 },
					},
				},
			},
		},
	},
	FourfoldSigil = {
		name = "Fourfold Sigil",
		slot = "Accessory",
		rarity = "Mythic",
		act = 7,
		storyAct = 3,
		main = "special",
		favored = "attack",
		passive = {
			name = "Stolen Powers",
			blocks = {
				{
					on = "Timer",
					seconds = 4,
					inTurn = true,
					options = {
						{
							name = "Stone",
							effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.06 } },
						},
						{ name = "Flame", effects = { { kind = "Strike", to = "Random", power = 1.1 } } },
						{
							name = "Ice",
							effects = { { kind = "Status", effect = "Freeze", to = "MostHp", seconds = 0.55 } },
						},
						{ name = "Force", effects = { { kind = "Energy", to = "Self", amount = 7 } } },
					},
					effects = {},
				},
			},
		},
		ability = {
			name = "All Four at Once",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.2 },
				{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.2, seconds = 4 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.2, seconds = 2 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.02 },
			},
		},
	},
	UnseenMantle = {
		name = "Unseen Mantle",
		slot = "Armor",
		rarity = "Mythic",
		act = 7,
		storyAct = 3,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Force Bubble",
			blocks = {
				{
					on = "Timer",
					seconds = 10,
					effects = { { kind = "Status", effect = "Shield", to = "LeastHpHero", strength = 0.18 } },
				},
			},
		},
		ability = {
			name = "Nobody There",
			cooldown = 20,
			effects = {
				{ kind = "Hide", seconds = 3 },
				{ kind = "Heal", to = "Self", share = 0.05 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.06 },
			},
		},
	},
	WonderFist = {
		name = "Wonder Fist",
		slot = "Weapon",
		rarity = "Secret",
		act = 7,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Rock, Fire, Ice",
			blocks = {
				{
					on = "Attack",
					every = 6,
					offset = 2,
					label = "Rock",
					effects = { { kind = "Mod", stat = "damage", value = 0.9 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 4,
					label = "Fire",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.28, seconds = 3 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 6,
					label = "Ice",
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.25, seconds = 1.5 } },
				},
			},
		},
		ability = {
			name = "Wonder Punch",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2.8 },
				{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
	},
	-- Act 3, chapter 8 (Arkangel, Exudos, Crisis).
	CelestialKhopesh = {
		name = "Celestial Khopesh",
		slot = "Weapon",
		rarity = "Epic",
		act = 8,
		storyAct = 3,
		main = "attack",
		favored = "lifesteal",
		passive = {
			name = "Cull the Weak",
			blocks = { { on = "Attack", every = 4, effects = { { kind = "Strike", to = "LeastHp", power = 0.65 } } } },
		},
	},
	TempleGuardianCuirass = {
		name = "Temple Guardian Cuirass",
		slot = "Armor",
		rarity = "Epic",
		act = 8,
		storyAct = 3,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Still Standing",
			blocks = { { on = "WaveStart", effects = { { kind = "Heal", to = "Self", share = 0.065 } } } },
		},
	},
	GeneSealPendant = {
		name = "Gene-Seal Pendant",
		slot = "Accessory",
		rarity = "Epic",
		act = 8,
		storyAct = 3,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Natural Selection",
			blocks = { { on = "Kill", by = "Hit", effects = { { kind = "Heal", to = "Self", share = 0.044 } } } },
		},
	},
	ArkangelsWingblade = {
		name = "Arkangel's Wingblade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 8,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Loose Feathers",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.35 },
					effects = { { kind = "Strike", to = "Random", power = 0.7 } },
				},
			},
		},
	},
	HorsemansPlate = {
		name = "Horseman's Plate",
		slot = "Armor",
		rarity = "Legendary",
		act = 8,
		storyAct = 3,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Ride Out",
			blocks = {
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Guard", to = "Self", strength = 0.28, seconds = 3 } },
				},
			},
		},
	},
	CrownOfTheFirstOne = {
		name = "Crown of the First One",
		slot = "Accessory",
		rarity = "Mythic",
		act = 8,
		storyAct = 3,
		main = "attack",
		favored = "maxHp",
		passive = {
			name = "Favor the Fittest",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = { { kind = "Status", effect = "Might", to = "Strongest", strength = 0.25, seconds = 4 } },
				},
			},
		},
		ability = {
			name = "Only the Strong Remain",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2 },
				{ kind = "Strike", to = "LeastHp", power = 3 },
			},
		},
	},
	CelestialColossusArmor = {
		name = "Celestial Colossus Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 8,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Outgrow Them",
			blocks = {
				{ on = "AnyKill", effects = { { kind = "Grow", value = 0.02, max = 0.2 } } },
				{ on = "Always", effects = { { kind = "Mod", stat = "damageTaken", value = -0.03 } } },
			},
		},
		ability = {
			name = "Stand of the Giant",
			cooldown = 20,
			effects = {
				{ kind = "Status", effect = "Taunt", to = "Self", seconds = 5 },
				{ kind = "Status", effect = "Guard", to = "Self", strength = 0.3, seconds = 5 },
				{ kind = "Heal", to = "Self", share = 0.05 },
			},
		},
	},
	ScepterOfEvolution = {
		name = "Scepter of Evolution",
		slot = "Weapon",
		rarity = "Secret",
		act = 8,
		storyAct = 3,
		main = "attack",
		favored = "energyGain",
		passive = {
			name = "Rewritten",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.4 },
						{ kind = "Status", effect = "Weaken", to = "Target", strength = 0.15, seconds = 4 },
					},
				},
			},
		},
		ability = {
			name = "Rewrite the Code",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.6 },
				{ kind = "Status", effect = "Despair", to = "Struck", strength = 0.2, seconds = 4 },
			},
		},
	},
	-- Act 3, chapter 9 (Tyran, Aberrant Cro, Mole Guy & Gaginto).
	MoloidCleaver = {
		name = "Moloid Cleaver",
		slot = "Weapon",
		rarity = "Epic",
		act = 9,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "From Below",
			blocks = { { on = "Timer", seconds = 6, effects = { { kind = "Strike", to = "Random", power = 0.85 } } } },
		},
	},
	StonehideArmor = {
		name = "Stonehide Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 9,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Bedrock",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.15 } },
				},
			},
		},
	},
	EmeraldClawAmulet = {
		name = "Emerald Claw Amulet",
		slot = "Accessory",
		rarity = "Epic",
		act = 9,
		storyAct = 3,
		main = "lifesteal",
		favored = "critChance",
		passive = {
			name = "Feeding Time",
			blocks = { { on = "Crit", effects = { { kind = "Heal", to = "Self", share = 0.045 } } } },
		},
	},
	VolcanicMaul = {
		name = "Volcanic Maul",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "Aftershock",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{
							kind = "Delay",
							seconds = 1,
							effects = { { kind = "Strike", to = "AllInPlace", power = 0.33 } },
						},
					},
				},
			},
		},
	},
	ThreeHeadedDragonMail = {
		name = "Three-Headed Dragon Mail",
		slot = "Armor",
		rarity = "Legendary",
		act = 9,
		storyAct = 3,
		main = "maxHp",
		favored = "attack",
		passive = {
			name = "Three Mouths to Feed",
			blocks = {
				{
					on = "Hit",
					every = 4,
					effects = {
						{ kind = "Strike", to = "Random", power = 0.4 },
						{ kind = "Strike", to = "Random", power = 0.4 },
						{ kind = "Strike", to = "Random", power = 0.4 },
					},
				},
			},
		},
	},
	ScepterOfTheUnderground = {
		name = "Scepter of the Underground",
		slot = "Weapon",
		rarity = "Mythic",
		act = 9,
		storyAct = 3,
		main = "attack",
		favored = "energyGain",
		passive = {
			name = "Monster Call",
			blocks = {
				{ on = "Timer", seconds = 7, effects = { { kind = "Strike", to = "AllInPlace", power = 0.65 } } },
			},
		},
		ability = {
			name = "Gaginto Wakes",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 2.2 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.5 },
			},
		},
	},
	CrystalGolemArmor = {
		name = "Crystal Golem Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 9,
		storyAct = 3,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Crystal Growth",
			blocks = {
				{
					on = "Timer",
					seconds = 4,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.06 } },
				},
			},
		},
		ability = {
			name = "Crystal Cavern",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.1 },
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.07 },
			},
		},
	},
	HeartOfTheDeep = {
		name = "Heart of the Deep",
		slot = "Accessory",
		rarity = "Secret",
		act = 9,
		storyAct = 3,
		main = "special",
		favored = "attack",
		passive = {
			name = "King of Monsters",
			blocks = { { on = "Always", effects = { { kind = "Aura", stat = "damage", value = 0.045, to = "Team" } } } },
		},
		ability = {
			name = "Wake the Deep",
			cooldown = 28,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 0.9 },
				{ kind = "Strike", to = "AllInPlace", power = 0.9 },
				{ kind = "Strike", to = "AllInPlace", power = 0.9 },
				{ kind = "Status", effect = "Slow", to = "Struck", strength = 0.25, seconds = 3 },
			},
		},
	},
	-- Act 3, chapter 10 (Rama Tit, Red Centuri, Conqueror).
	ChronalBlade = {
		name = "Chronal Blade",
		slot = "Weapon",
		rarity = "Epic",
		act = 10,
		storyAct = 3,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Lost Time",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Status", effect = "Slow", to = "Target", strength = 0.1, seconds = 2 },
						{ kind = "Buff", stat = "attackSpeed", value = 0.05, seconds = 2 },
					},
				},
			},
		},
	},
	TimekeepersSuit = {
		name = "Timekeeper's Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 10,
		storyAct = 3,
		main = "maxHp",
		favored = "dodge",
		passive = {
			name = "Turn Back the Clock",
			blocks = { { on = "HpBelow", share = 0.5, effects = { { kind = "Heal", to = "Self", share = 0.067 } } } },
		},
	},
	WingsOfTimeAmulet = {
		name = "Wings of Time Amulet",
		slot = "Accessory",
		rarity = "Epic",
		act = 10,
		storyAct = 3,
		main = "attackSpeed",
		favored = "energyGain",
		passive = {
			name = "Time Flies",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Haste", to = "Team", strength = 0.06, seconds = 3 } },
				},
			},
		},
	},
	CenturisWarAxe = {
		name = "Centuri's War Axe",
		slot = "Weapon",
		rarity = "Legendary",
		act = 10,
		storyAct = 3,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "Press the Advantage",
			blocks = { { on = "Crit", effects = { { kind = "Empower", attacks = 1, value = 1.6 } } } },
		},
	},
	CenturisWarPlate = {
		name = "Centuri's War Plate",
		slot = "Armor",
		rarity = "Legendary",
		act = 10,
		storyAct = 3,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Royal Guard",
			blocks = {
				{
					on = "AnyUltimate",
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.034 } },
				},
			},
		},
	},
	Chronosphere = {
		name = "Chronosphere",
		slot = "Accessory",
		rarity = "Mythic",
		act = 10,
		storyAct = 3,
		main = "energyGain",
		favored = "attackSpeed",
		passive = {
			name = "Borrowed Time",
			blocks = { { on = "Timer", seconds = 6, effects = { { kind = "Energy", to = "Team", amount = 3 } } } },
		},
		ability = {
			name = "Stop the Clock",
			cooldown = 26,
			effects = { { kind = "Status", effect = "TimeStop", to = "AllInPlace", strength = 0.2, seconds = 1.3 } },
		},
	},
	ConquerorsChronalArmor = {
		name = "Conqueror's Chronal Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 10,
		storyAct = 3,
		main = "maxHp",
		favored = "energyGain",
		passive = {
			name = "Future Self",
			blocks = {
				{ on = "WouldFall", once = "Wave", effects = { { kind = "Restore", share = 0.15 } } },
				{ on = "OwnUltimate", effects = { { kind = "Heal", to = "Self", share = 0.07 } } },
			},
		},
		ability = {
			name = "Paradox",
			cooldown = 20,
			effects = { { kind = "Status", effect = "Haste", to = "Team", strength = 0.15, seconds = 5 } },
		},
	},
	EternitysEdge = {
		name = "Eternity's Edge",
		slot = "Weapon",
		rarity = "Secret",
		act = 10,
		storyAct = 3,
		main = "attack",
		favored = "special",
		passive = {
			name = "It Already Happened",
			blocks = {
				{
					on = "Attack",
					effects = {
						{
							kind = "Delay",
							to = "Target",
							seconds = 2,
							effects = { { kind = "Strike", to = "Target", power = 0.45 } },
						},
					},
				},
			},
		},
		ability = {
			name = "The Final Hour",
			cooldown = 30,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.2 },
				{ kind = "Energy", to = "Team", amount = 10 },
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "critDamage",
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
		main = "critChance",
		favored = "special",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attackSpeed",
		favored = "special",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "attack",
		favored = "lifesteal",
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
		main = "special",
		favored = "energyGain",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "special",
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
		main = "critChance",
		favored = "dodge",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attackSpeed",
		favored = "energyGain",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "dodge",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "special",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "dodge",
		favored = "damageReduction",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "special",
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
		main = "energyGain",
		favored = "maxHp",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "special",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "attack",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "critChance",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "attack",
		favored = "special",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "dodge",
		always = true,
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "maxHp",
		favored = "critChance",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "attack",
		favored = "critChance",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "critChance",
		favored = "special",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "special",
		favored = "energyGain",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "critChance",
		favored = "critDamage",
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
		main = "attack",
		favored = "energyGain",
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
		main = "maxHp",
		favored = "attack",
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
		main = "attack",
		favored = "lifesteal",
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
		main = "maxHp",
		favored = "lifesteal",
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
		main = "critChance",
		favored = "lifesteal",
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
		main = "attack",
		favored = "critDamage",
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
		main = "lifesteal",
		favored = "maxHp",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "attack",
		favored = "special",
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
		main = "special",
		favored = "attack",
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
		main = "attack",
		favored = "energyGain",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "special",
		favored = "attack",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "dodge",
		always = true,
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
		main = "maxHp",
		favored = "critChance",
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
		main = "energyGain",
		favored = "special",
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
		main = "critChance",
		favored = "critDamage",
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
		main = "attack",
		favored = "critDamage",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "maxHp",
		favored = "special",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "special",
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
		main = "attack",
		favored = "critDamage",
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
		main = "maxHp",
		favored = "dodge",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "energyGain",
		favored = "special",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "attack",
		favored = "energyGain",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "attack",
		favored = "attackSpeed",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "maxHp",
		favored = "energyGain",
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
		main = "critChance",
		favored = "critDamage",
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
		main = "attack",
		favored = "critChance",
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
		main = "attack",
		favored = "special",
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
		main = "maxHp",
		favored = "lifesteal",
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
		main = "maxHp",
		favored = "damageReduction",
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
		main = "special",
		favored = "critChance",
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
	-- Limited event gear from Emperor God (docs/EMPEROR_GOD.md): Dr Demise's five, under other names.
	EmperorsHand = {
		name = "Emperor's Hand",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Golden Lightning",
			blocks = { { on = "Attack", effects = { { kind = "Strike", to = "SecondOrTarget", power = 0.35 } } } },
		},
		ability = {
			name = "Emperor's Dominion",
			cooldown = 20,
			effects = { { kind = "Strike", to = "AllEnemies", power = 2.2 } },
		},
	},
	EmperorsScepter = {
		name = "Emperor's Scepter",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		main = "attack",
		favored = "special",
		passive = {
			name = "Divine Arts",
			blocks = {
				{ on = "Always", effects = { { kind = "Mod", stat = "damage", value = 0.2 } } },
				{ on = "Attack", evenOnMiss = true, effects = { { kind = "SpendHp", share = 0.01, value = 0.1 } } },
			},
		},
		ability = {
			name = "Pillar of Judgement",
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
	MaskOfTheEmperorGod = {
		name = "Mask of the Emperor God",
		slot = "Armor",
		rarity = "Divine",
		act = 0,
		main = "maxHp",
		favored = "lifesteal",
		passive = {
			name = "Emperor's Retort",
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
			name = "Godhood Unleashed",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 1.5 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.2, seconds = 6 },
			},
		},
	},
	EmperorsRegalia = {
		name = "Emperor's Regalia",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Immortal Emperor",
			blocks = {
				{ on = "Fall", uses = 1, effects = { { kind = "Revive", share = 0.5, seconds = 2 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "maxHp", value = 0.04 } } },
			},
		},
		ability = {
			name = "Golden Aegis",
			cooldown = 18,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.11 },
				{ kind = "Status", effect = "Reflect", to = "Team", strength = 0.2, seconds = 4 },
			},
		},
	},
	GoldenCrescent = {
		name = "Golden Crescent",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		main = "special",
		favored = "critChance",
		passive = {
			name = "Imperial Malice",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.09, scaling = "Debuffs", count = 4 } },
				},
			},
		},
		ability = {
			name = "Chains of Heaven",
			cooldown = 14,
			effects = {
				{ kind = "Status", effect = "Slow", to = "MostHp", strength = 0.4, seconds = 4 },
				{ kind = "Status", effect = "ArmorBreak", to = "MostHp", strength = 0.2, seconds = 4 },
			},
		},
	},
	-- The guilds' bag (docs/GUILDS.md): silence and sound, after Dark Bolt.
	KingsTuningFork = {
		name = "King's Tuning Fork",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		main = "attack",
		favored = "critChance",
		passive = {
			name = "Perfect Pitch",
			blocks = { { on = "Crit", effects = { { kind = "Strike", to = "TwoNear", power = 0.8 } } } },
		},
	},
	SoundproofPlate = {
		name = "Soundproof Plate",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Dead Air",
			blocks = {
				{
					on = "Always",
					when = { specialHit = true },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.26 } },
				},
			},
		},
	},
	RoyalEarpiece = {
		name = "Royal Earpiece",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		main = "energyGain",
		favored = "special",
		passive = {
			name = "Listening In",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Energy", to = "Self", amount = 5.5 } } },
			},
		},
	},
	Shoutbreaker = {
		name = "Shoutbreaker",
		slot = "Weapon",
		rarity = "Mythic",
		act = 0,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Cut Off",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.25 },
					effects = {
						{ kind = "Strike", to = "Target", power = 1 },
						{ kind = "Hinder", seconds = 1.2 },
					},
				},
			},
		},
		ability = {
			name = "Wall of Sound",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.5 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.5 },
			},
		},
	},
	VowOfSilence = {
		name = "Vow of Silence",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Hold Your Breath",
			blocks = {
				{
					on = "EnemySpecial",
					effects = { { kind = "Status", effect = "Shield", to = "Team", strength = 0.055 } },
				},
			},
		},
		ability = {
			name = "Silence Falls",
			cooldown = 22,
			effects = {
				{ kind = "Status", effect = "Seal", to = "AllInPlace", seconds = 4 },
				{ kind = "Status", effect = "Weaken", to = "AllInPlace", strength = 0.2, seconds = 4 },
			},
		},
	},
	TheUnspoken = {
		name = "The Unspoken",
		slot = "Accessory",
		rarity = "Mythic",
		act = 0,
		main = "critDamage",
		favored = "special",
		passive = {
			name = "Tip of the Tongue",
			blocks = {
				{ on = "Timer", seconds = 6, effects = { { kind = "Empower", attacks = 1, value = 1.7 } } },
			},
		},
		ability = {
			name = "Break the Silence",
			cooldown = 24,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.8 },
				{ kind = "Strike", to = "MostHp", power = 3.6 },
			},
		},
	},
	TheLastWord = {
		name = "The Last Word",
		slot = "Weapon",
		rarity = "Secret",
		act = 0,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "End of Discussion",
			blocks = {
				{ on = "Always", effects = { { kind = "Execute", share = 0.08 } } },
				{ on = "Kill", effects = { { kind = "Energy", to = "Team", amount = 2 } } },
			},
		},
		ability = {
			name = "And That's Final",
			cooldown = 26,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 2.6 },
				{ kind = "Status", effect = "Seal", to = "Struck", seconds = 3 },
			},
		},
	},
	-- Infinite's secret boss, Dunphy the Duck (docs/BOSS_FIGHTS.md): three Legendary, two Mythic, two Secret and
	-- one Divine (owner, 2026-12-30).
	Quackshot = {
		name = "Quackshot",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		main = "attack",
		favored = "attackSpeed",
		passive = {
			name = "Empty the Drum",
			blocks = {
				{
					on = "Attack",
					every = 6,
					effects = {
						{ kind = "Strike", to = "Random", power = 0.25 },
						{ kind = "Strike", to = "Random", power = 0.25 },
						{ kind = "Strike", to = "Random", power = 0.25 },
						{ kind = "Strike", to = "Random", power = 0.25 },
						{ kind = "Strike", to = "Random", power = 0.25 },
						{ kind = "Strike", to = "Random", power = 0.25 },
					},
				},
			},
		},
	},
	DownVest = {
		name = "Down Vest",
		slot = "Armor",
		rarity = "Legendary",
		act = 0,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Off Its Back",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", list = { "Slow", "Weaken", "Blind", "ArmorBreak" } },
						{ kind = "Mod", stat = "damageTaken", value = -0.03 },
					},
				},
			},
		},
	},
	PowerTie = {
		name = "Power Tie",
		slot = "Accessory",
		rarity = "Legendary",
		act = 0,
		main = "special",
		favored = "energyGain",
		passive = {
			name = "Strictly Business",
			blocks = {
				{ on = "OwnUltimate", effects = { { kind = "Empower", attacks = 3, value = 0.8 } } },
			},
		},
	},
	WebbedWarBoots = {
		name = "Webbed War Boots",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		main = "maxHp",
		favored = "dodge",
		always = true,
		passive = {
			name = "Calm on Top",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.02 } } },
				{
					on = "Dodge",
					effects = { { kind = "Buff", stat = "attackSpeed", value = 0.2, seconds = 4 } },
				},
			},
		},
		ability = {
			name = "Put Your Foot Down",
			cooldown = 20,
			effects = {
				{ kind = "Strike", to = "AllInPlace", power = 1.7 },
				{ kind = "Status", effect = "Stun", to = "Struck", seconds = 0.4 },
			},
		},
	},
	DecoyDuck = {
		name = "Decoy Duck",
		slot = "Accessory",
		rarity = "Mythic",
		act = 0,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Sitting Duck",
			blocks = {
				{ on = "WaveStart", loud = false, effects = { { kind = "Afterimage", decoy = "DecoyDuck" } } },
				{ on = "Timer", seconds = 8, loud = false, effects = { { kind = "Afterimage", decoy = "DecoyDuck" } } },
			},
		},
		ability = {
			name = "It's a Trap",
			cooldown = 22,
			effects = {
				{ kind = "Hide", seconds = 2 },
				{ kind = "Strike", to = "AllInPlace", power = 2.2 },
			},
		},
	},
	MallardPlate = {
		name = "Mallard Plate",
		slot = "Armor",
		rarity = "Secret",
		act = 0,
		main = "maxHp",
		favored = "damageReduction",
		passive = {
			name = "Get Down!",
			blocks = {
				{
					on = "EnemySpecial",
					effects = {
						{ kind = "Buff", stat = "damageTaken", value = -0.15, seconds = 4 },
						{ kind = "Duck" },
					},
				},
			},
		},
		ability = {
			name = "Shoulder Pods",
			cooldown = 26,
			effects = {
				{ kind = "Status", effect = "Guard", to = "Team", strength = 0.25, seconds = 4 },
				{ kind = "Strike", to = "Random", power = 1.4 },
				{ kind = "Strike", to = "Random", power = 1.4 },
				{ kind = "Strike", to = "Random", power = 1.4 },
				{ kind = "Strike", to = "Random", power = 1.4 },
			},
		},
	},
	NestEgg = {
		name = "Nest Egg",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		main = "energyGain",
		favored = "maxHp",
		passive = {
			name = "Interest",
			blocks = {
				{
					on = "Timer",
					seconds = 10,
					effects = {
						{ kind = "Heal", to = "Team", share = 0.04 },
						{ kind = "Energy", to = "Team", amount = 2.5 },
					},
				},
			},
		},
		ability = {
			name = "It's Hatching",
			cooldown = 28,
			effects = {
				{ kind = "Status", effect = "Shield", to = "Team", strength = 0.08 },
				{ kind = "Status", effect = "Might", to = "Team", strength = 0.2, seconds = 6 },
			},
		},
	},
	Quackmageddon = {
		name = "Quackmageddon",
		slot = "Weapon",
		rarity = "Divine",
		act = 0,
		main = "attack",
		favored = "critDamage",
		passive = {
			name = "What Goes Up",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Missile", power = 2, seconds = 3 } } },
			},
		},
		ability = {
			name = "The Sky Is Falling",
			cooldown = 40,
			effects = {
				{ kind = "Strike", to = "AllEnemies", power = 4 },
				{ kind = "Status", effect = "Burn", to = "Struck", strength = 0.25, seconds = 4 },
				{ kind = "Strike", to = "MostHp", power = 5 },
			},
		},
	},
}

return GearDefinitions
