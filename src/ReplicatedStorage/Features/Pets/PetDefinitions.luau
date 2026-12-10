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
-- Codex designed both for every pet, inside a strength budget for each rarity (docs/PETS.md, "The
-- strength budget"; the looks are in docs/PET_CONCEPTS.md). Every number here is the pet's best,
-- at grade S. A pet's grade scales them down (PetStats).
--
-- A skill is one or more steps, carried out in order. A step either hits enemies or helps the team:
-- * Enemy steps hit `target` (below) for `damage` times the team's average attack (before the
--   pet's passive, counting heroes who have fallen; pet hits never crit), `hits` times, and stun
--   for `stun` seconds (half on bosses).
-- * "Team" steps reach every living hero: `heal` and `shield` are shares of each hero's max HP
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
}

-- Who a skill step reaches. "In reach" means enemies that have walked to their place; "Visible"
-- also counts the ones still walking in. Each hit picks its target as it lands, so a hit after a
-- kill goes to the next enemy. Ties go front to back.
export type SkillTarget =
	"Team" -- every living hero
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
	-- the strength. Burn, Poison and Bleed go by the team's average attack.
	status: PetStatus?,
}

export type PetStatus = {
	effect: StatusEffects.Effect,
	seconds: number?,
	strength: number?,
}

-- Phoenix's revive. Once a wave, if a hero is down when the skill fires, the hero who fell last comes
-- back in their place with `hpPerHero` of their max HP for each hero still standing (at most
-- `hpCap`) and no energy, and the standing heroes get `heal` and `energy` in place of the first
-- step's.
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
		passive = { attackSpeed = 0.04 },
		skill = {
			name = "Slice Service",
			word = "ORDER UP!",
			cooldown = 15,
			steps = { { target = "Team", heal = 0.12, energy = 7.5 } },
			text = "Every hero heals {1.heal}% of their max HP and gets {1.energy} energy",
		},
	},
	-- A flying ant that sends a swarm at the enemy.
	AntTony = {
		name = "Ant Tony",
		rarity = "Rare",
		role = "Attack",
		art = "ant_tony.png",
		passive = { attack = 0.03, critChance = 0.01 },
		skill = {
			name = "Buzz Brigade",
			word = "BZZZ-ZIP!",
			cooldown = 15,
			steps = { { target = "AllInReach", damage = 0.4, hits = 3, status = { effect = "Poison" } } },
			text = "{1.hits} stings of {1.damage}x the team's average attack on every enemy, and Poisons them for {1.status.seconds}s",
		},
	},
	-- An otter with a tech arm, healing hearts and rings of light.
	Lila = {
		name = "Lila",
		rarity = "Rare",
		role = "Support",
		art = "lila.png",
		passive = { energyGain = 0.05 },
		skill = {
			name = "Heart Sync",
			word = "BEEP-BEAT!",
			cooldown = 15,
			steps = { { target = "Team", heal = 0.04, energy = 22.5 } },
			text = "Every hero heals {1.heal}% of their max HP and gets {1.energy} energy",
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
			steps = { { target = "Team", shield = 0.1, seconds = 6 } },
			text = "Every hero gets a shield of {1.shield}% of their max HP for {1.seconds}s",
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
			steps = { { target = "AllInReach", damage = 0.5, stun = 1.5 } },
			text = "{1.damage}x the team's average attack to every enemy, and stuns them for {1.stun}s",
		},
	},

	-- Epic.

	-- A winged furball that fires volleys of feathers.
	Morris = {
		name = "Morris",
		rarity = "Epic",
		role = "Attack",
		art = "morris.png",
		passive = { attackSpeed = 0.048, critChance = 0.01 },
		skill = {
			name = "Quill Drop",
			word = "FUFF-THUNK!",
			cooldown = 15,
			steps = { { target = "Back", damage = 1.8, hits = 3, status = { effect = "Bleed" } } },
			text = "{1.hits} quills of {1.damage}x the team's average attack, each on the enemy at the back, and each makes it Bleed for {1.status.seconds}s",
		},
	},
	-- A ghost dog: hits pass through it, and its effects include a shield.
	Batty = {
		name = "Batty",
		rarity = "Epic",
		role = "Defense",
		art = "batty.png",
		passive = { damageReduction = 0.048 },
		skill = {
			name = "Ghost Step",
			word = "FOOOF!",
			cooldown = 15,
			steps = { { target = "AllVisible", status = { effect = "Blind", seconds = 6, strength = 0.26 } } },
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
			text = "The team takes {1.damageTaken}% less damage for {1.seconds}s",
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
			steps = { { target = "Front", damage = 4.2, status = { effect = "ArmorBreak" } } },
			text = "{1.damage}x the team's average attack to the enemy at the front, and breaks its armor: it takes {1.status.strength}% more damage for {1.status.seconds}s",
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
			steps = { { target = "Team", haste = 1.39, seconds = 5 } },
			text = "The team attacks {1.haste}x as fast for {1.seconds}s",
		},
	},

	-- Legendary.

	-- A little shark that bites.
	Jeffy = {
		name = "Jeffy",
		rarity = "Legendary",
		role = "Attack",
		art = "jeffy.png",
		passive = { attack = 0.09, critChance = 0.015 },
		skill = {
			name = "Snack Attack",
			word = "CHOMP-CHOMP!",
			cooldown = 15,
			steps = {
				{ target = "LeastHp", damage = 5.1 },
				{ target = "LeastHp", damage = 2.55 },
			},
			text = "A bite of {1.damage}x the team's average attack on the enemy with the least HP, then one of {2.damage}x on the one with the least HP after it",
		},
	},
	-- A horned alligator, a trickster with green magic and an illusion of itself.
	Alliloki = {
		name = "Alliloki",
		rarity = "Legendary",
		role = "Support",
		art = "alliloki.png",
		passive = { energyGain = 0.09, attackSpeed = 0.024 },
		skill = {
			name = "Look Over There",
			word = "PSST!",
			cooldown = 15,
			steps = {
				{ target = "Team", energy = 25.5 },
				{ target = "AllVisible", status = { effect = "Blind", seconds = 6, strength = 0.17 } },
			},
			text = "Every hero gets {1.energy} energy, and every enemy on the screen is Blinded for {2.status.seconds}s: their attacks miss {2.status.strength}% of the time",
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
			name = "Branch Brace",
			word = "TWIG-LOCK!",
			cooldown = 15,
			steps = { { target = "Team", shield = 0.085, damageTaken = 0.83, seconds = 6 } },
			text = "For {1.seconds}s, every hero gets a shield of {1.shield}% of their max HP and the team takes {1.damageTaken}% less damage",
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
				{ target = "AllInReach", damage = 0.75 },
				{ target = "AllInReach", damage = 1.5, status = { effect = "Burn" } },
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
		passive = { energyGain = 0.12 },
		skill = {
			name = "Pocket Outlet",
			word = "PLUG IN!",
			cooldown = 12,
			steps = { { target = "Team", energy = 40.8 } },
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
			name = "Orbit Reserve",
			word = "PSI-CLICK!",
			cooldown = 15,
			steps = { { target = "Team", shield = 0.1, shieldPool = 0.07, shieldCap = 0.25, seconds = 6 } },
			text = "Every hero gets a shield of {1.shield}% of their max HP for {1.seconds}s, and {1.shieldPool}% of the team's max HP more goes to the most hurt first (up to {1.shieldCap}% on one hero)",
		},
	},

	-- Mythic.

	-- A cat whose tentacles burst out and grab the enemy.
	Geese = {
		name = "Geese",
		rarity = "Mythic",
		role = "Attack",
		art = "geese.png",
		passive = { attack = 0.12, critChance = 0.02 },
		skill = {
			name = "Grab Bag",
			word = "YOINK-SNAP!",
			cooldown = 15,
			steps = { { target = "MostHp", damage = 8.3, status = { effect = "Weaken" } } },
			text = "{1.damage}x the team's average attack to the enemy with the most HP, and Weakens it: it deals {1.status.strength}% less damage for {1.status.seconds}s",
		},
	},
	-- A caped frog with a hammer whose lightning charges the team's ultimates.
	Throggy = {
		name = "Throggy",
		rarity = "Mythic",
		role = "Support",
		art = "throggy.png",
		passive = { energyGain = 0.13, attackSpeed = 0.024 },
		skill = {
			name = "Hammer Battery",
			word = "KA-CHARGE!",
			cooldown = 15,
			steps = {
				{ target = "Team", energy = 12 },
				{ target = "Team", energy = 21, haste = 1.33, seconds = 5 },
			},
			text = "Every hero gets {1.energy} energy, then {2.energy} more, and the team attacks {2.haste}x as fast for {2.seconds}s",
		},
	},
	-- A black wolf with a green spirit wolf.
	Fenris = {
		name = "Fenris",
		rarity = "Mythic",
		role = "Attack",
		art = "fenris.png",
		passive = { attack = 0.14, attackSpeed = 0.016 },
		skill = {
			name = "Two-Wolf Hunt",
			word = "GRR-RAAH!",
			cooldown = 15,
			steps = {
				{ target = "Front", damage = 4.6, status = { effect = "Bleed" } },
				{ target = "Back", damage = 4.6, status = { effect = "Bleed" } },
			},
			text = "{1.damage}x the team's average attack to the enemy at the front, and {2.damage}x to the one at the back; both Bleed for {1.status.seconds}s",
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
			steps = { { target = "AllVisible", damage = 2.4, status = { effect = "Burn" } } },
			text = "{1.damage}x the team's average attack to every enemy on the screen, and Burns them for {1.status.seconds}s",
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
			name = "Spare Plating",
			word = "KLIK-KLANK!",
			cooldown = 15,
			steps = {
				{ target = "Team", shield = 0.11, seconds = 6 },
				{ target = "Team", shield = 0.11, seconds = 6, delay = 3 },
			},
			text = "Every hero gets a shield of {1.shield}% of their max HP for {1.seconds}s, and {2.delay}s later another of {2.shield}% for {2.seconds}s",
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
			text = "The team takes {1.damageTaken}% less damage for {1.seconds}s, then {2.damageTaken}% less for {2.seconds}s",
		},
	},
	-- A giant green dragon that fires green energy.
	FonFongFan = {
		name = "Fon Fong Fan",
		rarity = "Secret",
		role = "Attack",
		art = "fon_fong_fan.png",
		passive = { attack = 0.16, attackSpeed = 0.032 },
		skill = {
			name = "Jade Lattice",
			word = "KRAK-SPLIT!",
			cooldown = 20,
			steps = {
				{ target = "MostHp", damage = 7.5, status = { effect = "ArmorBreak" } },
				{ target = "AllInReach", damage = 2.7 },
			},
			text = "{1.damage}x the team's average attack to the enemy with the most HP, breaking its armor for {1.status.seconds}s, then {2.damage}x to every enemy",
		},
	},

	-- Divine.

	-- A living storm cloud that swallows what it hits.
	Allyoth = {
		name = "Allyoth",
		rarity = "Divine",
		role = "Attack",
		art = "allyoth.png",
		passive = { attack = 0.2, critChance = 0.025 },
		skill = {
			name = "Stormmouth",
			word = "GULP-BOOM!",
			cooldown = 15,
			steps = {
				{ target = "AllVisible", damage = 2.4 },
				{ target = "LeastHpHit", damage = 5.85 },
			},
			text = "{1.damage}x the team's average attack to every enemy on the screen, then {2.damage}x to the one it hit with the least HP left",
		},
	},
	-- A firebird that rises again: the team heals, and a fallen hero gets back up.
	Phoenix = {
		name = "Phoenix",
		rarity = "Divine",
		role = "Support",
		art = "phoenix.png",
		passive = { energyGain = 0.2, attackSpeed = 0.04 },
		skill = {
			name = "Second Sunrise",
			word = "RISE UP!",
			cooldown = 15,
			steps = { { target = "Team", heal = 0.264, energy = 49.5 } },
			revive = { hpPerHero = 0.088, hpCap = 0.264, heal = 0.176, energy = 33 },
			text = "Every hero heals {1.heal}% of their max HP and gets {1.energy} energy. Once a wave, if a hero is down, the last to fall gets back up with {revive.hpPerHero}% of their max HP for each hero standing (up to {revive.hpCap}%), and the others heal {revive.heal}% and get {revive.energy} energy instead",
		},
	},
}

return PetDefinitions
