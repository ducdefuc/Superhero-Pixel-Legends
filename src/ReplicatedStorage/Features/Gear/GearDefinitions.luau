--!strict
-- Every piece of gear in the game, by id: the owner's 81 items, nine for each of their nine item
-- sheets (2026-12-10). Story mode's Act 1 has nine chapters (owner, 2026-12-11), and a piece's `act`
-- is the chapter that drops it (StoryRules.chapterGear; Claude's reading of the sheets). Their art
-- is on the owner's item sheets, one per chapter in src/assets/Story_Mode/Act_1/Chapter_N, in the
-- same order as the lists below (tools/sprites cuts them; SpriteSheets.gear).
--
-- A hero wears one piece in each slot: a weapon, armor and an accessory. Every piece has stats
-- (below); passives (every piece) and abilities (Mythic and above) come later, designed by Codex
-- (owner, 2026-12-10).
--
-- `stats` share the piece's points (GearConfig.RARITY_POINTS by rarity; the act doesn't change
-- them, owner 2026-12-10) out by weight. Claude's proposal: a weapon's main stat is attack (weight 1) and an armor's max HP
-- (weight 1), each with one extra stat that fits the piece (weight 0.3); an accessory has two
-- stats that fit it (weight 0.65 each). So every piece is worth the same 1.3 times its points.
-- A piece's grade scales its stats (GearStats). Names keep the owner's words, with typos fixed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)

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
}

local GearDefinitions: { [string]: GearDefinition } = {
	-- Act 1 (Cowseye).
	BaseballBat = {
		name = "Baseball Bat",
		slot = "Weapon",
		rarity = "Rare",
		act = 1,
		stats = { attack = 1, critChance = 0.3 },
	},
	BrassKnuckles = {
		name = "Brass Knuckles",
		slot = "Weapon",
		rarity = "Rare",
		act = 1,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	StreetFighterJacket = {
		name = "Street Fighter Jacket",
		slot = "Armor",
		rarity = "Rare",
		act = 1,
		stats = { maxHp = 1, attackSpeed = 0.3 },
	},
	GangBandana = {
		name = "Gang Bandana",
		slot = "Accessory",
		rarity = "Rare",
		act = 1,
		stats = { critChance = 0.65, energyGain = 0.65 },
	},
	ReinforcedCrowbar = {
		name = "Reinforced Crowbar",
		slot = "Weapon",
		rarity = "Epic",
		act = 1,
		stats = { attack = 1, critChance = 0.3 },
	},
	VigilanteVest = {
		name = "Vigilante Vest",
		slot = "Armor",
		rarity = "Epic",
		act = 1,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	CowseyesThrowingCards = {
		name = "Cowseye's Throwing Cards",
		slot = "Weapon",
		rarity = "Legendary",
		act = 1,
		stats = { attack = 1, critChance = 0.3 },
	},
	CowseyesMask = {
		name = "Cowseye's Mask",
		slot = "Armor",
		rarity = "Legendary",
		act = 1,
		stats = { maxHp = 1, critChance = 0.3 },
	},
	CowseyesAdamantiumSai = {
		name = "Cowseye's Adamantium Sai",
		slot = "Weapon",
		rarity = "Mythic",
		act = 1,
		stats = { attack = 1, attackSpeed = 0.3 },
	},

	-- Act 2 (Bosspin).
	TommyGun = {
		name = "Tommy Gun",
		slot = "Weapon",
		rarity = "Rare",
		act = 2,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	MafiaSuit = {
		name = "Mafia Suit",
		slot = "Armor",
		rarity = "Rare",
		act = 2,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	GoldenWatch = {
		name = "Golden Watch",
		slot = "Accessory",
		rarity = "Rare",
		act = 2,
		stats = { attackSpeed = 0.65, energyGain = 0.65 },
	},
	BodyguardVest = {
		name = "Bodyguard Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 2,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	EnforcersKnuckles = {
		name = "Enforcer's Knuckles",
		slot = "Weapon",
		rarity = "Epic",
		act = 2,
		stats = { attack = 1, critChance = 0.3 },
	},
	SyndicateSignetRing = {
		name = "Syndicate Signet Ring",
		slot = "Accessory",
		rarity = "Epic",
		act = 2,
		stats = { attack = 0.65, critChance = 0.65 },
	},
	BosspinsWhiteSuit = {
		name = "Bosspin's White Suit",
		slot = "Armor",
		rarity = "Legendary",
		act = 2,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	BosspinsDiamondRing = {
		name = "Bosspin's Diamond Ring",
		slot = "Accessory",
		rarity = "Legendary",
		act = 2,
		stats = { critChance = 0.65, damageReduction = 0.65 },
	},
	BosspinsEnergyCane = {
		name = "Bosspin's Energy Cane",
		slot = "Weapon",
		rarity = "Mythic",
		act = 2,
		stats = { attack = 1, energyGain = 0.3 },
	},

	-- Act 3 (Cross Skeleton).
	CombatKnife = {
		name = "Combat Knife",
		slot = "Weapon",
		rarity = "Rare",
		act = 3,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	TacticalHelmet = {
		name = "Tactical Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 3,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	RiotShield = {
		name = "Riot Shield",
		slot = "Accessory",
		rarity = "Rare",
		act = 3,
		stats = { damageReduction = 0.65, maxHp = 0.65 },
	},
	CombatMedicPouch = {
		name = "Combat Medic Pouch",
		slot = "Accessory",
		rarity = "Rare",
		act = 3,
		stats = { maxHp = 0.65, energyGain = 0.65 },
	},
	MercenaryAssaultRifle = {
		name = "Mercenary Assault Rifle",
		slot = "Weapon",
		rarity = "Epic",
		act = 3,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	ReinforcedTacticalArmor = {
		name = "Reinforced Tactical Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 3,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	CrossSkeletonsSkullMask = {
		name = "Cross Skeleton's Skull Mask",
		slot = "Accessory",
		rarity = "Legendary",
		act = 3,
		stats = { attack = 0.65, critChance = 0.65 },
	},
	CrossSkeletonsExoskeleton = {
		name = "Cross Skeleton's Exoskeleton",
		slot = "Armor",
		rarity = "Legendary",
		act = 3,
		stats = { maxHp = 1, attack = 0.3 },
	},
	CrossSkeletonsPowerGauntlets = {
		name = "Cross Skeleton's Power Gauntlets",
		slot = "Weapon",
		rarity = "Mythic",
		act = 3,
		stats = { attack = 1, critChance = 0.3 },
	},

	-- Act 4 (Jobmaster, Cold Soldier).
	HydraRifle = {
		name = "HYDRA Rifle",
		slot = "Weapon",
		rarity = "Rare",
		act = 4,
		stats = { attack = 1, critChance = 0.3 },
	},
	HydraCombatHelmet = {
		name = "HYDRA Combat Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 4,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	HydraBattleVest = {
		name = "HYDRA Battle Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 4,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	OfficersInsignia = {
		name = "Officer's Insignia",
		slot = "Accessory",
		rarity = "Rare",
		act = 4,
		stats = { energyGain = 0.65, attack = 0.65 },
	},
	HydraHeavyCannon = {
		name = "HYDRA Heavy Cannon",
		slot = "Weapon",
		rarity = "Epic",
		act = 4,
		stats = { attack = 1, critChance = 0.3 },
	},
	JobmastersSword = {
		name = "Jobmaster's Sword",
		slot = "Weapon",
		rarity = "Epic",
		act = 4,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	JobmastersShield = {
		name = "Jobmaster's Shield",
		slot = "Accessory",
		rarity = "Legendary",
		act = 4,
		stats = { damageReduction = 0.65, maxHp = 0.65 },
	},
	ColdSoldiersMask = {
		name = "Cold Soldier's Mask",
		slot = "Accessory",
		rarity = "Legendary",
		act = 4,
		stats = { critChance = 0.65, attackSpeed = 0.65 },
	},
	ColdSoldiersBionicArm = {
		name = "Cold Soldier's Bionic Arm",
		slot = "Weapon",
		rarity = "Mythic",
		act = 4,
		stats = { attack = 1, attackSpeed = 0.3 },
	},

	-- Act 5 (Red Skeleton).
	HydraEnergyPistol = {
		name = "HYDRA Energy Pistol",
		slot = "Weapon",
		rarity = "Rare",
		act = 5,
		stats = { attack = 1, energyGain = 0.3 },
	},
	ScientistsGoggles = {
		name = "Scientist's Goggles",
		slot = "Accessory",
		rarity = "Rare",
		act = 5,
		stats = { critChance = 0.65, energyGain = 0.65 },
	},
	ExperimentalCombatSuit = {
		name = "Experimental Combat Suit",
		slot = "Armor",
		rarity = "Rare",
		act = 5,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	EnergyCell = {
		name = "Energy Cell",
		slot = "Accessory",
		rarity = "Rare",
		act = 5,
		stats = { energyGain = 0.65, attackSpeed = 0.65 },
	},
	TesseractPoweredRifle = {
		name = "Tesseract-Powered Rifle",
		slot = "Weapon",
		rarity = "Epic",
		act = 5,
		stats = { attack = 1, energyGain = 0.3 },
	},
	SuperSoldierArmor = {
		name = "Super Soldier Armor",
		slot = "Armor",
		rarity = "Epic",
		act = 5,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	SuperSoldierSerum = {
		name = "Super Soldier Serum",
		slot = "Accessory",
		rarity = "Legendary",
		act = 5,
		stats = { maxHp = 0.65, attack = 0.65 },
	},
	RedSkeletonsCommandCoat = {
		name = "Red Skeleton's Command Coat",
		slot = "Armor",
		rarity = "Legendary",
		act = 5,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	TesseractFragment = {
		name = "Tesseract Fragment",
		slot = "Weapon",
		rarity = "Mythic",
		act = 5,
		stats = { attack = 1, energyGain = 0.3 },
	},

	-- Act 6 (Zapper, Rino).
	SteelSledgehammer = {
		name = "Steel Sledgehammer",
		slot = "Weapon",
		rarity = "Rare",
		act = 6,
		stats = { attack = 1, critChance = 0.3 },
	},
	IndustrialHelmet = {
		name = "Industrial Helmet",
		slot = "Armor",
		rarity = "Rare",
		act = 6,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	ReinforcedSteelVest = {
		name = "Reinforced Steel Vest",
		slot = "Armor",
		rarity = "Rare",
		act = 6,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	HydraulicBracers = {
		name = "Hydraulic Bracers",
		slot = "Accessory",
		rarity = "Rare",
		act = 6,
		stats = { attack = 0.65, attackSpeed = 0.65 },
	},
	SeismicHammer = {
		name = "Seismic Hammer",
		slot = "Weapon",
		rarity = "Epic",
		act = 6,
		stats = { attack = 1, critChance = 0.3 },
	},
	ZappersInsulatedSuit = {
		name = "Zapper's Insulated Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 6,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	ZappersVibroGauntlets = {
		name = "Zapper's Vibro-Gauntlets",
		slot = "Weapon",
		rarity = "Legendary",
		act = 6,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	RinosHorn = {
		name = "Rino's Horn",
		slot = "Armor",
		rarity = "Legendary",
		act = 6,
		stats = { maxHp = 1, attack = 0.3 },
	},
	RinosArmoredExoskeleton = {
		name = "Rino's Armored Exoskeleton",
		slot = "Armor",
		rarity = "Mythic",
		act = 6,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},

	-- Act 7 (Condor, Gravelman, Electric).
	ShockBaton = {
		name = "Shock Baton",
		slot = "Weapon",
		rarity = "Rare",
		act = 7,
		stats = { attack = 1, energyGain = 0.3 },
	},
	InsulatedArmor = {
		name = "Insulated Armor",
		slot = "Armor",
		rarity = "Rare",
		act = 7,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	HighVoltageCapacitor = {
		name = "High-Voltage Capacitor",
		slot = "Accessory",
		rarity = "Rare",
		act = 7,
		stats = { energyGain = 0.65, critChance = 0.65 },
	},
	ElectricalResistanceBoots = {
		name = "Electrical Resistance Boots",
		slot = "Armor",
		rarity = "Rare",
		act = 7,
		stats = { maxHp = 1, attackSpeed = 0.3 },
	},
	CondorsFlightHelmet = {
		name = "Condor's Flight Helmet",
		slot = "Armor",
		rarity = "Epic",
		act = 7,
		stats = { maxHp = 1, critChance = 0.3 },
	},
	GravelmansSandstoneFist = {
		name = "Gravelman's Sandstone Fist",
		slot = "Weapon",
		rarity = "Epic",
		act = 7,
		stats = { attack = 1, critChance = 0.3 },
	},
	CondorsMechanicalWings = {
		name = "Condor's Mechanical Wings",
		slot = "Armor",
		rarity = "Legendary",
		act = 7,
		stats = { maxHp = 1, attackSpeed = 0.3 },
	},
	GravelmansLivingSandCore = {
		name = "Gravelman's Living Sand Core",
		slot = "Accessory",
		rarity = "Legendary",
		act = 7,
		stats = { maxHp = 0.65, damageReduction = 0.65 },
	},
	ElectricsLightningCore = {
		name = "Electric's Lightning Core",
		slot = "Accessory",
		rarity = "Mythic",
		act = 7,
		stats = { energyGain = 0.65, attackSpeed = 0.65 },
	},

	-- Act 8 (Stinger, Enigma, Dr. Squid).
	RoboticClaw = {
		name = "Robotic Claw",
		slot = "Weapon",
		rarity = "Rare",
		act = 8,
		stats = { attack = 1, critChance = 0.3 },
	},
	TitaniumPlating = {
		name = "Titanium Plating",
		slot = "Armor",
		rarity = "Rare",
		act = 8,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	TargetingVisor = {
		name = "Targeting Visor",
		slot = "Accessory",
		rarity = "Rare",
		act = 8,
		stats = { critChance = 0.65, attack = 0.65 },
	},
	RepairModule = {
		name = "Repair Module",
		slot = "Accessory",
		rarity = "Rare",
		act = 8,
		stats = { maxHp = 0.65, energyGain = 0.65 },
	},
	StingersArmoredSuit = {
		name = "Stinger's Armored Suit",
		slot = "Armor",
		rarity = "Epic",
		act = 8,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	EnigmasHolographicProjector = {
		name = "Enigma's Holographic Projector",
		slot = "Accessory",
		rarity = "Epic",
		act = 8,
		stats = { energyGain = 0.65, damageReduction = 0.65 },
	},
	StingersMechanicalTail = {
		name = "Stinger's Mechanical Tail",
		slot = "Weapon",
		rarity = "Legendary",
		act = 8,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	EnigmasIllusionHelmet = {
		name = "Enigma's Illusion Helmet",
		slot = "Armor",
		rarity = "Legendary",
		act = 8,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	DrSquidsMechanicalArms = {
		name = "Dr. Squid's Mechanical Arms",
		slot = "Weapon",
		rarity = "Mythic",
		act = 8,
		stats = { attack = 1, attackSpeed = 0.3 },
	},

	-- Act 9 (Hob, Green Imp, Mister Positive, the Symbiote).
	OscorpPlasmaRifle = {
		name = "Oscorp Plasma Rifle",
		slot = "Weapon",
		rarity = "Rare",
		act = 9,
		stats = { attack = 1, energyGain = 0.3 },
	},
	InnerDemonMask = {
		name = "Inner Demon Mask",
		slot = "Accessory",
		rarity = "Rare",
		act = 9,
		stats = { attack = 0.65, critChance = 0.65 },
	},
	OscorpExperimentalArmor = {
		name = "Oscorp Experimental Armor",
		slot = "Armor",
		rarity = "Rare",
		act = 9,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	CorruptedEnergyCrystal = {
		name = "Corrupted Energy Crystal",
		slot = "Accessory",
		rarity = "Epic",
		act = 9,
		stats = { energyGain = 0.65, attack = 0.65 },
	},
	HobsFlamingSword = {
		name = "Hob's Flaming Sword",
		slot = "Weapon",
		rarity = "Epic",
		act = 9,
		stats = { attack = 1, critChance = 0.3 },
	},
	GreenImpsPumpkinBombs = {
		name = "Green Imp's Pumpkin Bombs",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		stats = { attack = 1, critChance = 0.3 },
	},
	MisterPositivesDarkEnergyBlade = {
		name = "Mister Positive's Dark Energy Blade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 9,
		stats = { attack = 1, attackSpeed = 0.3 },
	},
	GreenImpsGlider = {
		name = "Green Imp's Glider",
		slot = "Accessory",
		rarity = "Mythic",
		act = 9,
		stats = { attackSpeed = 0.65, energyGain = 0.65 },
	},
	SymbiotesLivingArmor = {
		name = "Symbiote's Living Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 9,
		stats = { maxHp = 1, attack = 0.3 },
	},
}

return GearDefinitions
