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
	-- Rare (Tanks and Fighters have their kits)
	ArrowHero = {
		name = "Trick Arrows",
		blocks = {
			{
				on = "Attack",
				every = 5,
				effects = {
					{ kind = "Mod", stat = "damage", value = 0.6 },
					{ kind = "Strike", to = "OthersInPlace", power = 0.3 },
				},
			},
		},
	},
	CowseyeHero = {
		name = "Ricochet Shot",
		blocks = {
			{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.02 } } },
			{ on = "Crit", effects = { { kind = "Strike", to = "RandomOther", power = 1 } } },
		},
	},
	GalaxyLord = {
		name = "Awesome Mix",
		blocks = {
			{
				on = "WaveStart",
				effects = { { kind = "Status", effect = "Haste", to = "Team", strength = 0.15, seconds = 3 } },
			},
		},
	},
	RedSkeleton = {
		name = "Cube Hunger",
		blocks = {
			{ on = "Kill", effects = { { kind = "Energy", to = "Self", amount = 20 } } },
			{
				on = "Always",
				when = { targetBelow = 0.5 },
				effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
			},
		},
	},
	RocketVermin = {
		name = "Big Guns",
		blocks = {
			{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.35 } } },
		},
	},
	ZapperHero = {
		name = "Vibro Gauntlets",
		blocks = {
			{ on = "Attack", effects = { { kind = "Strike", to = "Behind", power = 0.25 } } },
		},
	},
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
	BattleMachine = {
		name = "Suppressing Fire",
		blocks = {
			{
				on = "Attack",
				effects = { { kind = "Status", effect = "Weaken", to = "Target", strength = 0.1, seconds = 2 } },
			},
			{ on = "Always", effects = { { kind = "Stat", stat = "attackSpeed", value = 0.03 } } },
		},
	},
	Gamble = {
		name = "Kinetic Charge",
		blocks = {
			{
				on = "Attack",
				effects = { { kind = "Stack", stat = "damage", value = 0.07, max = 0.35, scope = "Wave" } },
			},
		},
	},
	WingedHero = {
		name = "Gaining Altitude",
		blocks = {
			{
				on = "Always",
				effects = { { kind = "Mod", stat = "damage", value = 0.03, max = 0.18, scaling = "Unhit" } },
			},
		},
	},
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
	EbonyMao = {
		name = "Silver Tongue",
		blocks = {
			{
				on = "Attack",
				every = 4,
				effects = { { kind = "Status", effect = "Despair", to = "Target", strength = 0.2, seconds = 3 } },
			},
		},
	},
	ElectricHero = {
		name = "Static Charge",
		blocks = {
			{
				on = "AnyUltimate",
				effects = { { kind = "Stack", stat = "attackSpeed", value = 0.05, max = 0.25, scope = "Wave" } },
			},
		},
	},
	FlameHero = {
		name = "Flame On",
		blocks = {
			{
				on = "Attack",
				effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.05, seconds = 4 } },
			},
			{
				on = "Always",
				when = { targetHas = { "Burn" } },
				effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
			},
		},
	},
	GreenImp = {
		name = "Goblin Formula",
		blocks = {
			{
				on = "AnyKill",
				when = { fallenHad = "Poison" },
				effects = {
					{ kind = "Status", effect = "Poison", to = "AllInPlace", strength = 0.015, seconds = 4 },
				},
			},
			{
				on = "Always",
				when = { targetHas = { "Poison" } },
				effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
			},
		},
	},
	LaserEye = {
		name = "Field Leader",
		blocks = {
			{ on = "Always", effects = { { kind = "Aura", stat = "damage", value = 0.02 } } },
			{
				on = "OwnUltimate",
				effects = { { kind = "Status", effect = "Might", to = "Team", strength = 0.08, seconds = 4 } },
			},
		},
	},
	MetalHero = {
		name = "Arc Reactor",
		blocks = {
			{
				on = "Always",
				effects = {
					{ kind = "Stat", stat = "energy", value = 0.1 },
					{ kind = "Stat", stat = "special", value = 0.08 },
					{ kind = "Target", pick = "MostHp" },
				},
			},
		},
	},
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
	Conqueror = {
		name = "Temporal Acceleration",
		blocks = {
			{ on = "AnyUltimate", effects = { { kind = "Energy", to = "NotCaster", amount = 3 } } },
		},
	},
	Hellene = {
		name = "Goddess of Death",
		blocks = {
			{
				on = "AnyKill",
				effects = {
					{ kind = "Strike", to = "LeastHp", power = 1.5 },
					{ kind = "Status", effect = "Moonless", to = "Struck", strength = 0.08, seconds = 2 },
				},
			},
		},
	},
	MadRobot = {
		name = "Self-Upgrade",
		blocks = {
			{
				on = "OwnUltimate",
				effects = {
					{ kind = "Stack", stat = "damage", value = 0.06, max = 0.3, scope = "Battle" },
					{ kind = "Stack", stat = "energy", value = 0.02, max = 0.1, scope = "Battle" },
				},
			},
		},
	},
	MetalSurfer = {
		name = "Herald",
		blocks = {
			{ on = "Kill", effects = { { kind = "Stack", stat = "damage", value = 0.05, max = 0.3, scope = "Wave" } } },
			{ on = "AnyKill", effects = { { kind = "Energy", to = "Self", amount = 6 } } },
		},
	},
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
	StormMutant = {
		name = "Lightning Storm",
		blocks = {
			{ on = "Timer", seconds = 3, effects = { { kind = "Strike", to = "Random", power = 1.2 } } },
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
	GodKiller = {
		name = "Butcher of Gods",
		blocks = {
			{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.05 } } },
			{
				on = "Always",
				when = { targetTough = true },
				effects = { { kind = "Mod", stat = "damage", value = 0.4 } },
			},
			{ on = "Kill", by = "Hit", effects = { { kind = "Strike", to = "LeastHp", power = 1 } } },
		},
	},
	Saber = {
		name = "Daywalker",
		blocks = {
			{
				on = "Always",
				effects = {
					{ kind = "UltimateCrits" },
					{ kind = "Stat", stat = "critDamage", value = 0.25 },
					{ kind = "Stat", stat = "lifesteal", value = 0.15 },
				},
			},
		},
	},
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
	Athena = {
		name = "Aegis of Wisdom",
		blocks = {
			{ on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.025 } } },
			{ on = "AnyUltimate", others = true, effects = { { kind = "Strike", to = "Back", power = 1.1 } } },
		},
	},
	AzureMarvel = {
		name = "Photon Orbs",
		blocks = {
			{ on = "Timer", seconds = 2, effects = { { kind = "Strike", to = "Random", power = 0.8 } } },
			{ on = "Always", label = "Annihilate", effects = { { kind = "Execute", share = 0.12 } } },
		},
	},
	InfinityMadRobot = {
		name = "Gem Wheel",
		blocks = {
			{
				on = "Attack",
				every = 6,
				offset = 1,
				label = "Power",
				loud = false,
				effects = { { kind = "Mod", stat = "damage", value = 0.5 } },
			},
			{
				on = "Attack",
				every = 6,
				offset = 2,
				label = "Space",
				loud = false,
				effects = { { kind = "Strike", to = "OthersInPlace", power = 0.4 } },
			},
			{
				on = "Attack",
				every = 6,
				offset = 3,
				label = "Reality",
				loud = false,
				effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.15, seconds = 2 } },
			},
			{
				on = "Attack",
				every = 6,
				offset = 4,
				label = "Soul",
				loud = false,
				effects = { { kind = "Heal", to = "Self", share = 0.03 } },
			},
			{
				on = "Attack",
				every = 6,
				offset = 5,
				label = "Time",
				loud = false,
				effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.15, seconds = 2 } },
			},
			{
				on = "Attack",
				every = 6,
				offset = 6,
				label = "Mind",
				loud = false,
				effects = { { kind = "Energy", to = "Self", amount = 5 } },
			},
		},
	},
	SymbioteFather = {
		name = "Hive Mind",
		blocks = {
			{
				on = "AnyKill",
				effects = {
					{ kind = "Stack", stat = "damage", value = 0.03, max = 0.15, scope = "Battle", team = true },
				},
			},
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
