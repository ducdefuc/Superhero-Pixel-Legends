--!strict
-- Every hero's planned passive (docs/KIT_PLAN.md) written as Passives blocks: the drafts each kit
-- batch copies into HeroDefinitions (docs/HERO_KITS.md), checked against the plan's text then.
-- Base passives only; a batch adds the ascended blocks. Not used by the game.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passives = require(ReplicatedStorage.Features.Heroes.Passives)

type Passive = Passives.Passive

local CURSES = {
	{ effect = "Weaken" },
	{ effect = "Slow" },
	{ effect = "ArmorBreak" },
	{ effect = "Blind" },
	{ effect = "Seal" },
}

local drafts: { [string]: Passive } = {
	-- Rare (Tanks, Fighters and Range have their kits)
	NicholasFurios = {
		name = "Marked Target",
		blocks = {
			{
				on = "Attack",
				effects = { { kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.08, seconds = 3 } },
			},
			{ on = "BattleStart", effects = { { kind = "Energy", to = "Team", amount = 10 } } },
		},
	},
	Wung = {
		name = "Ward of Kamar-Taj",
		blocks = {
			{
				on = "Timer",
				seconds = 5,
				effects = {
					{ kind = "Status", effect = "Regen", to = "LeastHpHero", strength = 0.02, seconds = 3 },
				},
			},
		},
	},
	-- Epic (the Epic Tanks are in HeroDefinitions since T2)
	EmpathyAlien = {
		name = "Soothe",
		blocks = {
			{
				on = "AllyBelow",
				share = 0.4,
				cooldown = 10,
				effects = {
					{ kind = "Status", effect = "Regen", to = "Ally", strength = 0.03, seconds = 3 },
				},
			},
			{
				on = "Timer",
				seconds = 10,
				effects = { { kind = "Status", effect = "Stun", to = "MostHp", seconds = 1 } },
			},
		},
	},
	EnigmaHero = {
		name = "Smoke and Mirrors",
		blocks = {
			{
				on = "Attack",
				effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.15, seconds = 2 } },
			},
		},
	},
	Shukri = {
		name = "Kimoyo Tech",
		blocks = {
			{
				on = "Timer",
				seconds = 8,
				effects = {
					{ kind = "Status", effect = "Shield", to = "LeastHpHero", strength = 0.1, seconds = 10 },
				},
			},
			{ on = "Always", effects = { { kind = "Aura", stat = "special", value = 0.05 } } },
		},
	},
	-- Legendary (the Legendary Tanks are in HeroDefinitions since T3)
	DeceptiveGod = {
		name = "Mischief",
		blocks = {
			{
				on = "Timer",
				seconds = 5,
				effects = {
					{ kind = "Status", effect = "Blind", to = "RandomEnemy", strength = 0.3, seconds = 3 },
				},
			},
		},
	},
	StretchyHero = {
		name = "Rubber Body",
		blocks = {
			{
				on = "Always",
				effects = {
					{ kind = "Aura", stat = "reflect", value = 0.15 },
					{ kind = "HoldTime", value = 0.5, list = { "Stun", "Freeze", "Slow" } },
				},
			},
		},
	},
	-- Mythic
	MindProfessor = {
		name = "Cerebro",
		blocks = {
			{ on = "Always", effects = { { kind = "Aura", stat = "energy", value = 0.06 } } },
		},
	},
	SentiRobot = {
		name = "Target Lock",
		blocks = {
			{
				on = "Attack",
				every = 4,
				effects = {
					{ kind = "Strike", to = "AllInPlace", power = 0.5 },
					{ kind = "Status", effect = "Seal", to = "MostHp", seconds = 2 },
				},
			},
		},
	},
	SkullRider = {
		name = "Hellfire",
		blocks = {
			{
				on = "Attack",
				effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.08, seconds = 4 } },
			},
			{
				on = "AnyKill",
				when = { fallenHad = "Burn" },
				effects = { { kind = "Strike", to = "AllInPlace", power = 1 } },
			},
		},
	},
	JeanGravy = {
		name = "Rebirth",
		blocks = {
			{ on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.2, to = "LeastHpHero" } } },
			{ on = "Attack", effects = { { kind = "Status", effect = "Burn", to = "Target" } } },
			{ on = "Fall", once = "Battle", effects = { { kind = "Revive", seconds = 3, share = 0.5 } } },
		},
	},
	SorcererHero = {
		name = "Eye of Agamotto",
		blocks = {
			{ on = "WouldFall", anyHero = true, once = "Wave", effects = { { kind = "Undying", seconds = 2 } } },
			{ on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.03 } } },
		},
	},
	-- Secret
	ProfessorMagnet = {
		name = "Master of Magnetism",
		blocks = {
			{
				on = "Always",
				effects = {
					{ kind = "Aura", stat = "enemyDamage", value = -0.15, when = { attackerRanged = true } },
				},
			},
			{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.3 } } },
		},
	},
	RedWitch = {
		name = "Chaos Magic",
		blocks = {
			{ on = "Attack", when = { chance = 0.25 }, effects = { { kind = "Curse", seconds = 3, pool = CURSES } } },
			{
				on = "Always",
				effects = {
					{ kind = "Aura", stat = "enemyDamageTaken", value = 0.12, when = { targetDebuffs = 2 } },
				},
			},
		},
	},
	InvisibleHero = {
		name = "Unseen",
		blocks = {
			{
				on = "WaveStart",
				effects = { { kind = "Status", effect = "Shield", to = "Team", strength = 0.14, seconds = 30 } },
			},
			{ on = "Always", effects = { { kind = "ShieldPower", value = 0.1 }, { kind = "Untargetable" } } },
		},
	},
	-- Divine
	Oracle = {
		name = "Foresight",
		blocks = {
			{
				on = "AnyUltimate",
				effects = { { kind = "Status", effect = "Might", to = "Caster", strength = 0.1, seconds = 4 } },
			},
			{ on = "Always", effects = { { kind = "Aura", stat = "special", value = 0.06 } } },
		},
	},
	DrDemice = {
		name = "Sorcery and Science",
		blocks = {
			{
				on = "Always",
				effects = { { kind = "Immune", debuffs = true }, { kind = "Stat", stat = "critChance", value = 0.03 } },
			},
			{
				on = "Attack",
				every = 2,
				offset = 1,
				effects = {
					{ kind = "Status", effect = "Weaken", to = "Target", strength = 0.15, seconds = 2 },
				},
			},
			{ on = "Attack", every = 2, offset = 2, effects = { { kind = "Mod", stat = "damage", value = 0.5 } } },
		},
	},
	Onslay = {
		name = "Psionic Dread",
		blocks = {
			{
				on = "Always",
				effects = { { kind = "DespairStops" }, { kind = "Stat", stat = "special", value = 0.08 } },
			},
		},
	},
}

return drafts
