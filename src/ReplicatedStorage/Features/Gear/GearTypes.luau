--!strict
-- Gear (the owner's items: weapons, armor and accessories) as the save keeps it and the server
-- sends it, and what a hero's gear adds up to. The pieces themselves are in GearDefinitions.

-- The three slots a hero wears gear in. (The hero details' fourth slot, EMBLEM, is for crests,
-- a later update.)
export type Slot = "Weapon" | "Armor" | "Accessory"

-- The stats gear raises. All are shares (0.1 is +10%) except `critChance`, in points of crit
-- chance (0.01 takes 15% to 16%). `damageReduction` cuts the damage the hero takes.
-- `critDamage` adds to how hard crits hit (0.1 = +10%), `special` to the damage ultimates do,
-- `lifesteal` heals the hero by that share of the damage it deals, and `dodge` is a chance that an
-- enemy's attack misses it.
export type Stat =
	"attack"
	| "maxHp"
	| "attackSpeed"
	| "critChance"
	| "critDamage"
	| "energyGain"
	| "special"
	| "lifesteal"
	| "damageReduction"
	| "dodge"

-- The stats a piece has and how well each one rolled, 0 to 1 (GearRolls).
export type Rolls = { [Stat]: number }

-- What all of a hero's gear adds up to (GearStats.bonus). Zero for a stat no piece raises.
export type Bonus = {
	attack: number,
	maxHp: number,
	attackSpeed: number,
	critChance: number,
	energyGain: number,
	damageReduction: number,
	critDamage: number,
	special: number,
	lifesteal: number,
	dodge: number,
	-- Not a stat: what the pieces' passives and abilities (and, once added, the pet's skill) are worth,
	-- in hits a round (Heroes/PowerConfig). Only the power number uses it.
	abilities: number,
	-- Not added to the others: the share more HP and attack the hero's skin gives, after everything else
	-- (Skins.bonus, HeroStats.sheet).
	skin: number,
}

-- One owned piece. Every piece is its own, so two copies of a piece can have different grades.
export type GearSave = {
	-- The piece's number in this save, never reused: equipping and selling go by it.
	id: number,
	-- Which piece it is: its id in GearDefinitions.
	gearId: string,
	-- 0 to 1, rolled when it dropped (or reforged): its grade and strength (GearStats). 1 is the
	-- best roll, the top of S.
	quality: number,
	-- Its stats and their rolls, whose average is its quality. Nil only before the save is loaded
	-- (Progress.normalize): GearRolls.roll gives a piece without them its own.
	rolls: Rolls?,
	-- The hero wearing it (a hero id), or "" while it's in the bag.
	hero: string,
	-- Its power-up level, +0 to GearConfig.MAX_LEVEL: each adds GearConfig.LEVEL_GAIN of its stats.
	level: number,
	-- True while the player has it locked (Armory.setLocked): it can't be sold, used up by a limit break,
	-- traded or auctioned until they unlock it. Nil when it isn't, as on every piece from before locks.
	locked: boolean?,
}

-- One gain or sale in the save's gear log, so a support question ("my sword is gone") can be
-- checked.
export type GearLogEntry = {
	-- os.time() when it happened.
	time: number,
	-- "Gain", "Sell", "Craft" (a crafted piece) or "LimitBreak" (a copy used up by a limit break).
	kind: string,
	-- The pieces' ids in GearDefinitions, and their grades in the same order.
	gear: { string },
	grades: { string },
	-- Gems a sale gave (0 for a gain).
	gems: number,
}

return {}
