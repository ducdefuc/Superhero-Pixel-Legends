--!strict
-- Stand-in entries for the World Boss's 18 pieces (W4), so loot bags can give them before W6:
-- the name, slot, rarity and stat weights from tools/gear/gear_plan.py (W2, approved 2026-12-14),
-- with no passives or abilities. GearDefinitions adds them. W6 puts the real pieces in
-- GearDefinitions itself and removes this file, as O5 did with OriginGear.

return {
	-- Galaxus.
	WorldDevourersScepter = {
		name = "World Devourer's Scepter",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, energyGain = 0.3 },
	},
	PlanetbreakerGauntlet = {
		name = "Planetbreaker Gauntlet",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
	},
	DevourersHelmet = {
		name = "Devourer's Helmet",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	CosmicTitanChestplate = {
		name = "Cosmic Titan Chestplate",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	WorldHeartPendant = {
		name = "World-Heart Pendant",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 0.65, energyGain = 0.65 },
	},
	PowerCosmicRing = {
		name = "Power Cosmic Ring",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { special = 0.65, attack = 0.65 },
	},
	-- Infinity.
	InfinityEdge = {
		name = "Infinity Edge",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critChance = 0.3 },
	},
	CelestialScepter = {
		name = "Celestial Scepter",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, special = 0.3 },
	},
	EternalGalaxyArmor = {
		name = "Eternal Galaxy Armor",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, dodge = 0.3 },
	},
	CrownOfTheCosmos = {
		name = "Crown of the Cosmos",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, critChance = 0.3 },
	},
	OrbOfEternity = {
		name = "Orb of Eternity",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { energyGain = 0.65, special = 0.65 },
	},
	PendantOfTheInfinite = {
		name = "Pendant of the Infinite",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { critChance = 0.65, critDamage = 0.65 },
	},
	-- The Above All.
	GenesisBlade = {
		name = "Genesis Blade",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, critDamage = 0.3 },
	},
	StaffOfCreation = {
		name = "Staff of Creation",
		slot = "Weapon",
		rarity = "Legendary",
		act = 0,
		stats = { attack = 1, special = 0.3 },
	},
	ArmorOfOmnipotence = {
		name = "Armor of Omnipotence",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, damageReduction = 0.3 },
	},
	CrownOfEternity = {
		name = "Crown of Eternity",
		slot = "Armor",
		rarity = "Mythic",
		act = 0,
		stats = { maxHp = 1, energyGain = 0.3 },
	},
	HeartOfCreation = {
		name = "Heart of Creation",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { maxHp = 0.65, special = 0.65 },
	},
	RingOfAbsoluteInfinity = {
		name = "Ring of Absolute Infinity",
		slot = "Accessory",
		rarity = "Secret",
		act = 0,
		stats = { attack = 0.65, critChance = 0.65 },
	},
}
