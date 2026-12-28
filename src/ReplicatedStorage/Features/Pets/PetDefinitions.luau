--!strict
-- Every pet in the game, by id: the owner's 25 pets (2026-12-10), whose sheets are in
-- src/assets/Pets. Pets are the plan's sidekicks: they hatch from eggs, one is equipped, and it
-- stands with the team in battle. The plan for building them is docs/PETS.md.
--
-- A pet's role says what kind of help it gives (the owner left the roles to Claude, 2026-12-10):
--   Attack: the team hits harder, and its skill hits enemies.
--   Defense: the team lasts longer, and its skill shields the team.
--   Support: the team keeps going, and its skill heals, charges ultimates or speeds the team up.
--
-- Each pet is unique (owner, 2026-12-10): it has its own passive, a team stat for the whole battle,
-- and its own skill, which it fires by itself every `cooldown` seconds without stopping the fight.
-- Claude plans both for every pet (owner, 2026-12-12), priced with the same list as the hero kits
-- and the gear: docs/PET_PLAN.md, its numbers in tools/pets/pet_plan.py. Codex designed the first
-- ones and every skill's look (docs/PET_CONCEPTS.md). Every number here is the pet's best, at
-- grade S. A pet's grade scales them down (PetStats).
--
-- A skill is one or more steps, carried out in order. A step either hits enemies or helps the team:
-- * Enemy steps hit `target` (below) for `damage` times the team's average attack (before the
--   pet's passive, counting heroes who have fallen; pet hits never crit), `hits` times, and stun
--   for `stun` seconds (half on bosses).
-- * "Team" steps reach every living hero ("MostHurt" steps only the `count` with the least HP left,
--   as a share of their max HP): `heal` and `shield` are shares of each hero's max HP
--   (after the passive), `energy` is ultimate energy (0 to 100), and for `seconds` the team takes
--   `damageTaken` times the damage, dodges normal attacks with chance `dodge` and attacks `haste`
--   times as fast. The pet's timers are its own: a hero's ultimate ending doesn't end them.
-- * `delay` is how many seconds after the skill fires a step lands, for steps far enough apart to
--   matter (Behemoth's second plate). Otherwise the steps land as the skill plays.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

export type Role = "Attack" | "Defense" | "Support"

-- The team's stats a passive raises, as shares (0.05 is +5%). `critChance` is in points (0.01
-- takes a hero's crit chance from 15% to 16%), `damageReduction` cuts the damage the team takes.
export type Passive = {
	attack: number?,
	attackSpeed: number?,
	critChance: number?,
	maxHp: number?,
	damageReduction: number?,
	energyGain: number?,
	critDamage: number?,
	special: number?,
	lifesteal: number?,
	dodge: number?,
	-- Not a stat, and not in the definitions: each hero's share of what the pet's skill is worth
	-- (PetStats.passive fills it in, for the power number).
	abilities: number?,
}

-- Who a skill step reaches. "In reach" means enemies that have walked to their place; "Visible"
-- also counts the ones still walking in. Each hit picks its target as it lands, so a hit after a
-- kill goes to the next enemy. Ties go front to back.
export type SkillTarget =
	"Team" -- every living hero
	| "MostHurt" -- the `count` living heroes with the least HP left (as a share of their max HP)
	| "AllInReach" -- every enemy in reach
	| "AllVisible" -- every enemy on the screen
	| "Front" -- the front enemy in reach
	| "Back" -- the back enemy in reach
	| "LeastHp" -- the enemy in reach with the least HP
	| "MostHp" -- the enemy in reach with the most HP
	| "LeastHpHit" -- of the enemies an earlier step hit, the living one with the least HP

export type SkillStep = {
	target: SkillTarget,
	delay: number?,
	-- "MostHurt": how many heroes it reaches.
	count: number?,
	-- Enemy steps.
	damage: number?,
	hits: number?,
	stun: number?,
	-- Team steps.
	heal: number?,
	energy: number?,
	shield: number?,
	-- On top of `shield`: this share of the living team's max HP, added together, is shared out as
	-- more shield to the heroes with the least HP left (as a share of their max HP) first, until
	-- each has `shieldCap` of their max HP in shield.
	shieldPool: number?,
	shieldCap: number?,
	damageTaken: number?,
	dodge: number?,
	haste: number?,
	-- How long `shield`, `damageTaken`, `dodge` and `haste` last.
	seconds: number?,
	-- A status effect (StatusEffects) on each fighter the step reaches: each enemy it strikes, or
	-- each hero. `seconds` and `strength` are the effect's usual ones if left out; the grade scales
	-- the strength. Burn, Poison and Wither go by the team's average attack.
	status: PetStatus?,
}

export type PetStatus = {
	effect: StatusEffects.Effect,
	seconds: number?,
	strength: number?,
}

-- Phoenix's revive. Once a wave, if a hero is down when the skill fires, the hero who fell last comes
-- back in their place with `hpPerHero` of their max HP for each hero still standing (at most
-- `hpCap`; Phoenix has both at 25%, so it's 25%) and no energy, and the standing heroes get `heal`
-- and `energy` in place of the first step's (and still its status effect).
export type Revive = {
	hpPerHero: number,
	hpCap: number,
	heal: number,
	energy: number,
}

export type Skill = {
	name: string,
	-- The comic word at the skill's strongest beat.
	word: string,
	cooldown: number,
	steps: { SkillStep },
	revive: Revive?,
	-- What the skill does, for the menus. PetStats fills in each {step.field} (such as {1.damage},
	-- {revive.heal} or {1.status.seconds}) with the pet's number at its grade: shares as percents,
	-- `damageTaken` as the percent less damage taken.
	text: string,
}

export type PetDefinition = {
	name: string,
	-- The same six rarities as the heroes, worst to best: Rare to Divine.
	rarity: HeroDefinitions.Rarity,
	role: Role,
	-- The pet's sheet in src/assets/Pets: its poses, then its effects.
	art: string,
	passive: Passive,
	skill: Skill,
}

local PetDefinitions: { [string]: PetDefinition } = {
	-- Rare.

	-- Hands out pizza: the team heals.
	PizzaDog = {
		name = "Pizza Dog",
		rarity = "Rare",
		role = "Support",
		art = "pizza_dog.png",
		passive = { maxHp = 0.02, lifesteal = 0.01 },
		skill = {
			name = "Slice Service",
			word = "ORDER UP!",
			cooldown = 15,
			steps = {
				{
					target = "MostHurt",
					count = 2,
					heal = 0.2,
					status = { effect = "Regen", seconds = 4, strength = 0.025 },
				},
			},
			text = "Slices go to the two heroes with the least HP left: each heals {1.heal}% of their max HP and gets Regen, {1.status.strength}% more every second for {1.status.seconds}s",
		},
	},
	-- A flying ant that sends a swarm at the enemy.
	AntTony = {
		name = "Ant Tony",
		rarity = "Rare",
		role = "Attack",
		art = "ant_tony.png",
		passive = { attack = 0.02, critDamage = 0.06 },
		skill = {
			name = "Buzz Brigade",
			word = "BZZZ-ZIP!",
			cooldown = 15,
			steps = {
				{
					target = "AllInReach",
					damage = 0.4,
					hits = 3,
					status = { effect = "Poison", seconds = 4, strength = 0.01 },
				},
				{ target = "AllInReach", status = { effect = "Slow", seconds = 3, strength = 0.15 } },
			},
			text = "{1.hits} stings of {1.damage}x the team's average attack on every enemy, which Poisons them for {1.status.seconds}s and Slows them {2.status.strength}% for {2.status.seconds}s",
		},
	},
	-- An otter with a tech arm, healing hearts and rings of light.
	Lila = {
		name = "Lila",
		rarity = "Rare",
		role = "Support",
		art = "lila.png",
		passive = { energyGain = 0.03, special = 0.02 },
		skill = {
			name = "Heart Sync",
			word = "BEEP-BEAT!",
			cooldown = 15,
			steps = {
				{
					target = "Team",
					heal = 0.02,
					energy = 8,
					status = { effect = "Might", seconds = 4, strength = 0.1 },
				},
			},
			text = "Every hero gets {1.energy} energy, heals {1.heal}% of their max HP and gets Might for {1.status.seconds}s: {1.status.strength}% more damage",
		},
	},
	-- A big walrus on wheels, with round shields among its effects.
	Toofs = {
		name = "Toofs",
		rarity = "Rare",
		role = "Defense",
		art = "toofs.png",
		passive = { maxHp = 0.05 },
		skill = {
			name = "Spare Wheels",
			word = "HUB-LOCK!",
			cooldown = 15,
			steps = { { target = "Team", shield = 0.13, seconds = 6 } },
			text = "Every hero gets a Shield of {1.shield}% of their max HP for {1.seconds}s",
		},
	},
	-- A robot rabbit on spider legs that blasts sound waves.
	Ground = {
		name = "Ground",
		rarity = "Rare",
		role = "Attack",
		art = "ground.png",
		passive = { attack = 0.05 },
		skill = {
			name = "Feedback Bark",
			word = "KRRR-EEP!",
			cooldown = 15,
			steps = { { target = "AllInReach", damage = 0.6, stun = 0.6, status = { effect = "Seal", seconds = 3 } } },
			text = "{1.damage}x the team's average attack to every enemy, Stuns them for {1.stun}s and Seals them for {1.status.seconds}s: no specials",
		},
	},

	-- Epic.

	-- A winged furball that fires volleys of feathers.
	Morris = {
		name = "Morris",
		rarity = "Epic",
		role = "Attack",
		art = "morris.png",
		passive = { attackSpeed = 0.032, critDamage = 0.08 },
		skill = {
			name = "Quill Drop",
			word = "FUFF-THUNK!",
			cooldown = 15,
			steps = {
				{
					target = "Back",
					damage = 2.5,
					hits = 3,
					status = { effect = "Wither", seconds = 4, strength = 0.1 },
				},
				{ target = "LeastHpHit", status = { effect = "Moonless", seconds = 5, strength = 0.2 } },
			},
			text = "{1.hits} quills of {1.damage}x the team's average attack, each on the enemy at the back: it Withers for {1.status.seconds}s, and is Moonless for {2.status.seconds}s: it takes {2.status.strength}% more damage and can't be healed",
		},
	},
	-- A ghost dog: hits pass through it, and its effects include a shield.
	Batty = {
		name = "Batty",
		rarity = "Epic",
		role = "Defense",
		art = "batty.png",
		passive = { dodge = 0.024, damageReduction = 0.012 },
		skill = {
			name = "Ghost Step",
			word = "FOOOF!",
			cooldown = 15,
			steps = { { target = "AllVisible", status = { effect = "Blind", seconds = 6, strength = 0.25 } } },
			text = "Blinds every enemy on the screen for {1.status.seconds}s: their attacks miss {1.status.strength}% of the time",
		},
	},
	-- Invincible by name: it stands in front of the team.
	InvincibleDog = {
		name = "Invincible Dog",
		rarity = "Epic",
		role = "Defense",
		art = "invincible_dog.png",
		passive = { maxHp = 0.06, damageReduction = 0.012 },
		skill = {
			name = "Hold the Line",
			word = "STAY BACK!",
			cooldown = 10,
			steps = { { target = "Team", damageTaken = 0.74, seconds = 4 } },
			text = "The team gets Guard for {1.seconds}s: {1.damageTaken}% less damage taken",
		},
	},
	-- A white ram that charges horns first.
	Toothlasher = {
		name = "Toothlasher",
		rarity = "Epic",
		role = "Attack",
		art = "toothlasher.png",
		passive = { attack = 0.06, critChance = 0.01 },
		skill = {
			name = "Ram Check",
			word = "KLOK!",
			cooldown = 12,
			steps = {
				{ target = "Front", damage = 5, status = { effect = "ArmorBreak", seconds = 5, strength = 0.2 } },
			},
			text = "{1.damage}x the team's average attack to the enemy at the front, and gives it Armor break: it takes {1.status.strength}% more damage for {1.status.seconds}s",
		},
	},
	-- Toothlasher's dark partner, with a rainbow and lightning that speed the team up.
	Toothhustler = {
		name = "Toothhustler",
		rarity = "Epic",
		role = "Support",
		art = "toothhustler.png",
		passive = { energyGain = 0.04, attackSpeed = 0.032 },
		skill = {
			name = "Rainbow Relay",
			word = "GO-GO-GO!",
			cooldown = 15,
			steps = { { target = "Team", haste = 1.22, seconds = 5 } },
			text = "The team gets Haste for {1.seconds}s: attacks {1.haste}x as fast",
		},
	},

	-- Legendary.

	-- A little shark that bites.
	Jeffy = {
		name = "Jeffy",
		rarity = "Legendary",
		role = "Attack",
		art = "jeffy.png",
		passive = { attack = 0.08, lifesteal = 0.012 },
		skill = {
			name = "Snack Attack",
			word = "CHOMP-CHOMP!",
			cooldown = 15,
			steps = {
				{ target = "LeastHp", damage = 7 },
				{ target = "LeastHp", damage = 4 },
				{ target = "Team", heal = 0.05 },
			},
			text = "A bite of {1.damage}x the team's average attack on the enemy with the least HP, then one of {2.damage}x on the one with the least HP after it, and every hero heals {3.heal}% of their max HP",
		},
	},
	-- A horned alligator, a trickster with green magic and an illusion of itself.
	Alliloki = {
		name = "Alliloki",
		rarity = "Legendary",
		role = "Support",
		art = "alliloki.png",
		passive = { energyGain = 0.08, dodge = 0.016 },
		skill = {
			name = "Look Over There",
			word = "PSST!",
			cooldown = 15,
			steps = {
				{ target = "Team", energy = 10 },
				{ target = "AllVisible", status = { effect = "Despair", seconds = 5, strength = 0.15 } },
			},
			text = "Every hero gets {1.energy} energy, and every enemy on the screen Despairs for {2.status.seconds}s: it deals {2.status.strength}% less damage and its special charges at half speed",
		},
	},
	-- A baby tree whose branches grow into a wall in front of the team.
	BabyTrunk = {
		name = "Baby Trunk",
		rarity = "Legendary",
		role = "Defense",
		art = "baby_trunk.png",
		passive = { maxHp = 0.12 },
		skill = {
			name = "Root Wall",
			word = "TWIG-LOCK!",
			cooldown = 15,
			steps = {
				{ target = "AllInReach", stun = 1 },
				{ target = "Team", status = { effect = "Regen", seconds = 7, strength = 0.02 } },
			},
			text = "Roots Stun every enemy in reach for {1.stun}s, and every hero gets Regen: {2.status.strength}% of their max HP every second for {2.status.seconds}s",
		},
	},
	-- A purple dragon that breathes fire.
	Locked = {
		name = "Locked",
		rarity = "Legendary",
		role = "Attack",
		art = "locked.png",
		passive = { attack = 0.08, attackSpeed = 0.032 },
		skill = {
			name = "Bellows Breath",
			word = "FUFF-FWOOSH!",
			cooldown = 15,
			steps = {
				{ target = "AllInReach", damage = 1.2 },
				{ target = "AllInReach", damage = 2.4, status = { effect = "Burn", seconds = 5, strength = 0.15 } },
			},
			text = "Two breaths on every enemy: {1.damage}x the team's average attack, then {2.damage}x that Burns them for {2.status.seconds}s",
		},
	},
	-- A bulldog that opens portals: energy for the team's ultimates.
	Locky = {
		name = "Locky",
		rarity = "Legendary",
		role = "Support",
		art = "locky.png",
		passive = { energyGain = 0.06, special = 0.06 },
		skill = {
			name = "Pocket Outlet",
			word = "PLUG IN!",
			cooldown = 12,
			steps = { { target = "Team", energy = 18 } },
			text = "Every hero gets {1.energy} energy",
		},
	},
	-- A space dog in a helmet, with psychic barriers.
	Cosmoze = {
		name = "Cosmoze",
		rarity = "Legendary",
		role = "Defense",
		art = "cosmoze.png",
		passive = { maxHp = 0.08, damageReduction = 0.024 },
		skill = {
			name = "Psi-Push",
			word = "PSI-CLICK!",
			cooldown = 15,
			steps = {
				{ target = "Back", stun = 2 },
				{ target = "AllVisible", status = { effect = "Weaken", seconds = 4, strength = 0.3 } },
			},
			text = "Lifts the back enemy in reach and Stuns it for {1.stun}s, and every enemy on the screen deals {2.status.strength}% less damage for {2.status.seconds}s (Weaken)",
		},
	},

	-- Mythic.

	-- A cat whose tentacles burst out and grab the enemy.
	Geese = {
		name = "Geese",
		rarity = "Mythic",
		role = "Attack",
		art = "geese.png",
		passive = { attack = 0.12, dodge = 0.016 },
		skill = {
			name = "Grab Bag",
			word = "YOINK-SNAP!",
			cooldown = 15,
			steps = {
				{ target = "MostHp", damage = 13, status = { effect = "Weaken", seconds = 5, strength = 0.3 } },
				{ target = "LeastHpHit", status = { effect = "Seal", seconds = 4 } },
			},
			text = "{1.damage}x the team's average attack to the enemy with the most HP: it is Weakened ({1.status.strength}% less damage) for {1.status.seconds}s and Sealed for {2.status.seconds}s (no special)",
		},
	},
	-- A caped frog with a hammer whose lightning charges the team's ultimates.
	Throggy = {
		name = "Throggy",
		rarity = "Mythic",
		role = "Support",
		art = "throggy.png",
		passive = { energyGain = 0.1, special = 0.06 },
		skill = {
			name = "Thunder Croak",
			word = "KA-CHARGE!",
			cooldown = 15,
			steps = {
				{ target = "AllVisible", damage = 2 },
				{ target = "Team", haste = 1.2, seconds = 5 },
			},
			text = "Lightning strikes every enemy on the screen for {1.damage}x the team's average attack, and the team gets Haste for {2.seconds}s: attacks {2.haste}x as fast",
		},
	},
	-- A black wolf with a green spirit wolf.
	Fenris = {
		name = "Fenris",
		rarity = "Mythic",
		role = "Attack",
		art = "fenris.png",
		passive = { attack = 0.12, critDamage = 0.08 },
		skill = {
			name = "Two-Wolf Hunt",
			word = "GRR-RAAH!",
			cooldown = 15,
			steps = {
				{ target = "Front", damage = 6, status = { effect = "Wither", seconds = 4, strength = 0.12 } },
				{ target = "Back", damage = 6, status = { effect = "Wither", seconds = 4, strength = 0.12 } },
				{ target = "Front", status = { effect = "Slow", seconds = 4, strength = 0.3 } },
				{ target = "Back", status = { effect = "Slow", seconds = 4, strength = 0.3 } },
			},
			text = "{1.damage}x the team's average attack to the enemy at the front, and {2.damage}x to the one at the back; both Wither for {1.status.seconds}s and are Slowed {3.status.strength}% for {3.status.seconds}s",
		},
	},
	-- A red T-rex that roars fire.
	HellDino = {
		name = "Hell Dino",
		rarity = "Mythic",
		role = "Attack",
		art = "hell_dino.png",
		passive = { attack = 0.16 },
		skill = {
			name = "Furnace Roar",
			word = "BRAAARR!",
			cooldown = 15,
			steps = {
				{ target = "AllVisible", damage = 4, status = { effect = "ArmorBreak", seconds = 4, strength = 0.2 } },
			},
			text = "{1.damage}x the team's average attack to every enemy on the screen, and the roar gives them Armor break: they take {1.status.strength}% more damage for {1.status.seconds}s",
		},
	},
	-- An armored beast covered in plates, with shields among its effects.
	Behemoth = {
		name = "Behemoth",
		rarity = "Mythic",
		role = "Defense",
		art = "behemoth.png",
		passive = { maxHp = 0.1, damageReduction = 0.036 },
		skill = {
			name = "Spiked Plating",
			word = "KLIK-KLANK!",
			cooldown = 15,
			steps = {
				{ target = "Team", damageTaken = 0.5, seconds = 2 },
				{ target = "Team", delay = 2, status = { effect = "Reflect", seconds = 8, strength = 0.6 } },
			},
			text = "Its plates close over the team, which gets Guard for {1.seconds}s ({1.damageTaken}% less damage); then they open into spikes, and every hero gets Reflect for {2.status.seconds}s: they send {2.status.strength}% of the damage they take back",
		},
	},

	-- Secret.

	-- A water dragon, a protector by name, with waves and a water dome.
	GrandProtector = {
		name = "Grand Protector",
		rarity = "Secret",
		role = "Defense",
		art = "grand_protector.png",
		passive = { maxHp = 0.12, damageReduction = 0.048 },
		skill = {
			name = "Breakwater",
			word = "HUSH-WHOOM!",
			cooldown = 15,
			steps = {
				{ target = "Team", damageTaken = 0.52, seconds = 3 },
				{ target = "Team", damageTaken = 0.7, seconds = 6, delay = 3 },
			},
			text = "The team gets Guard: {1.damageTaken}% less damage taken for {1.seconds}s, then {2.damageTaken}% less for {2.seconds}s",
		},
	},
	-- A giant green dragon that fires green energy.
	FonFongFan = {
		name = "Fon Fong Fan",
		rarity = "Secret",
		role = "Attack",
		art = "fon_fong_fan.png",
		passive = { attack = 0.14, critDamage = 0.12 },
		skill = {
			name = "Jade Lattice",
			word = "KRAK-SPLIT!",
			cooldown = 20,
			steps = {
				{ target = "MostHp", damage = 10, status = { effect = "ArmorBreak", seconds = 5, strength = 0.25 } },
				{ target = "AllInReach", damage = 4, status = { effect = "Slow", seconds = 3, strength = 0.2 } },
			},
			text = "{1.damage}x the team's average attack to the enemy with the most HP, giving it {1.status.strength}% Armor break for {1.status.seconds}s, then {2.damage}x to every enemy, Slowing them {2.status.strength}% for {2.status.seconds}s",
		},
	},

	-- Divine.

	-- A living storm cloud that swallows what it hits.
	Allyoth = {
		name = "Allyoth",
		rarity = "Divine",
		role = "Attack",
		art = "allyoth.png",
		passive = { attack = 0.18, lifesteal = 0.021 },
		skill = {
			name = "Stormmouth",
			word = "GULP-BOOM!",
			cooldown = 15,
			steps = {
				{ target = "AllVisible", damage = 4, status = { effect = "Despair", seconds = 4, strength = 0.2 } },
				{ target = "LeastHpHit", damage = 6 },
			},
			text = "{1.damage}x the team's average attack to every enemy on the screen, which Despair for {1.status.seconds}s (they deal {1.status.strength}% less damage and their specials charge at half speed), then {2.damage}x to the one it hit with the least HP left",
		},
	},
	-- A firebird that rises again: the team heals, and a fallen hero gets back up.
	Phoenix = {
		name = "Phoenix",
		rarity = "Divine",
		role = "Support",
		art = "phoenix.png",
		passive = { energyGain = 0.15, special = 0.1 },
		skill = {
			name = "Second Sunrise",
			word = "RISE UP!",
			cooldown = 15,
			steps = {
				{
					target = "Team",
					heal = 0.2,
					energy = 15,
					status = { effect = "Regen", seconds = 5, strength = 0.01 },
				},
			},
			revive = { hpPerHero = 0.25, hpCap = 0.25, heal = 0.2, energy = 15 },
			text = "Every hero heals {1.heal}% of their max HP, gets {1.energy} energy, and gets Regen, {1.status.strength}% more every second for {1.status.seconds}s. Once a wave, if a hero is down, the last to fall gets back up with {revive.hpCap}% of their max HP",
		},
	},
}

return PetDefinitions
