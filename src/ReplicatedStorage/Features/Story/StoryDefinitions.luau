--!strict
-- Story mode's acts, chapters and stages (the owner's plan, 2026-12-11). Act 1, Street Legends, has
-- nine chapters; each chapter's stages follow the owner's sketch, a path read left to right:
--   chapters 1 to 3: goons, goons, boss
--   chapters 4 to 6: goons, goons, elite, goons, boss
--   chapters 7 and 8: goons, elite, goons, elite, goons, boss
--   chapter 9: goons, elite, goons, boss, elite, elite, boss
-- Every stage has StoryConfig.ROUNDS rounds. Chapter 1 came first (owner: get one chapter right
-- first); chapters 2 to 9 followed with the owner's art for the whole act (2026-12-11).
--
-- A stage's `rounds` list the enemies of each round by EnemyDefinitions id, in the order they arrive
-- (the first stands in front). StoryRules.problems checks them against the owner's rules. Stage
-- names and levels, and which villain fights in which stage, are Claude's proposals. The levels
-- carry on through the act: one more a stage, and two more before a boss.
--
-- Chapters 2 to 9 build their rounds from the chapter's three goons (a tank in front, a fighter, a
-- helper at the back) in the same few shapes: the first goon stage starts with three fighters and
-- the later ones bring more tanks and helpers; an elite or boss stage has 4 and then 5 goons before
-- its last round. A melee elite stands in front of its two goons, a ranged one behind them.

local StoryConfig = require(script.Parent.StoryConfig)

export type StageKind = "Goons" | "Elite" | "Boss"

export type Stage = {
	kind: StageKind,
	name: string,
	-- The enemies' level on Normal; the difficulty adds its levelBonus (StoryConfig).
	level: number,
	-- Where its node sits on the chapter's map, as a share of the map's width and height.
	node: Vector2,
	-- Its own map (SpriteSheets.backgrounds), if it isn't fought on the chapter's: chapter 9 moves
	-- from Chinatown into Oscorp at stage 5, the owner's second chapter 9 map.
	background: string?,
	-- The enemies of each round, front first. Empty for a chapter that isn't playable yet.
	rounds: { { string } },
}

export type Chapter = {
	number: number,
	name: string,
	-- Its map: the battle background and the map in the story menu (SpriteSheets.backgrounds), if
	-- it has art yet.
	background: string?,
	-- Whether it can be played yet.
	playable: boolean,
	-- The goons that fight in it (EnemyDefinitions ids), for the menu's enemy list.
	goons: { string },
	stages: { Stage },
}

export type Act = {
	number: number,
	name: string,
	chapters: { Chapter },
}

-- The stage nodes' places on the map for each layout in the owner's sketch, in path order.
local LAYOUTS: { [string]: { kinds: { StageKind }, nodes: { Vector2 } } } = {
	Short = {
		kinds = { "Goons", "Goons", "Boss" },
		nodes = { Vector2.new(0.17, 0.68), Vector2.new(0.45, 0.36), Vector2.new(0.73, 0.66) },
	},
	Medium = {
		kinds = { "Goons", "Goons", "Elite", "Goons", "Boss" },
		nodes = {
			Vector2.new(0.12, 0.7),
			Vector2.new(0.29, 0.36),
			Vector2.new(0.46, 0.7),
			Vector2.new(0.63, 0.36),
			Vector2.new(0.8, 0.66),
		},
	},
	Long = {
		kinds = { "Goons", "Elite", "Goons", "Elite", "Goons", "Boss" },
		nodes = {
			Vector2.new(0.1, 0.72),
			Vector2.new(0.25, 0.36),
			Vector2.new(0.4, 0.72),
			Vector2.new(0.55, 0.36),
			Vector2.new(0.7, 0.72),
			Vector2.new(0.85, 0.4),
		},
	},
	Finale = {
		kinds = { "Goons", "Elite", "Goons", "Boss", "Elite", "Elite", "Boss" },
		nodes = {
			Vector2.new(0.08, 0.72),
			Vector2.new(0.21, 0.36),
			Vector2.new(0.34, 0.72),
			Vector2.new(0.47, 0.36),
			Vector2.new(0.6, 0.72),
			Vector2.new(0.73, 0.36),
			Vector2.new(0.86, 0.7),
		},
	},
}

local SHORT = LAYOUTS.Short.nodes
local MEDIUM = LAYOUTS.Medium.nodes
local LONG = LAYOUTS.Long.nodes
local FINALE = LAYOUTS.Finale.nodes

local StoryDefinitions = {
	ACTS = {
		{
			number = 1,
			name = "STREET LEGENDS",
			chapters = {
				{
					number = 1,
					name = "STREET JUSTICE",
					background = "HellsKitchen",
					playable = true,
					goons = { "StreetPunk", "Bruiser", "Lookout" },
					stages = {
						{
							kind = "Goons",
							name = "KITCHEN MARKET",
							level = 1,
							node = SHORT[1],
							rounds = {
								{ "StreetPunk", "StreetPunk", "StreetPunk" },
								{ "StreetPunk", "StreetPunk", "StreetPunk", "Lookout" },
								{ "Bruiser", "StreetPunk", "StreetPunk", "StreetPunk", "Lookout" },
							},
						},
						{
							kind = "Goons",
							name = "WEST 47TH",
							level = 3,
							node = SHORT[2],
							rounds = {
								{ "Bruiser", "StreetPunk", "Lookout" },
								{ "Bruiser", "StreetPunk", "StreetPunk", "Lookout" },
								{ "Bruiser", "Bruiser", "StreetPunk", "StreetPunk", "Lookout" },
							},
						},
						{
							kind = "Boss",
							name = "DEAD-EYE DEAL",
							level = 5,
							node = SHORT[3],
							rounds = {
								{ "Bruiser", "StreetPunk", "StreetPunk", "Lookout" },
								{ "Bruiser", "Bruiser", "StreetPunk", "StreetPunk", "Lookout" },
								{ "Cowseye" },
							},
						},
					},
				},
				-- Chapter 2.
				{
					number = 2,
					name = "CRIMINAL EMPIRE",
					background = "Midtown",
					playable = true,
					goons = { "Bodyguard", "MobGunman", "MobDoctor" },
					stages = {
						{
							kind = "Goons",
							name = "PLAZA STEPS",
							level = 6,
							node = SHORT[1],
							rounds = {
								{ "MobGunman", "MobGunman", "MobGunman" },
								{ "Bodyguard", "MobGunman", "MobGunman", "MobDoctor" },
								{ "Bodyguard", "MobGunman", "MobGunman", "MobGunman", "MobDoctor" },
							},
						},
						{
							kind = "Goons",
							name = "VELVET ROPE",
							level = 7,
							node = SHORT[2],
							rounds = {
								{ "Bodyguard", "MobGunman", "MobDoctor" },
								{ "Bodyguard", "MobGunman", "MobGunman", "MobDoctor" },
								{ "Bodyguard", "Bodyguard", "MobGunman", "MobGunman", "MobDoctor" },
							},
						},
						{
							kind = "Boss",
							name = "THE PENTHOUSE",
							level = 9,
							node = SHORT[3],
							rounds = {
								{ "Bodyguard", "MobGunman", "MobGunman", "MobDoctor" },
								{ "Bodyguard", "Bodyguard", "MobGunman", "MobGunman", "MobDoctor" },
								{ "Bosspin" },
							},
						},
					},
				},
				-- Chapter 3.
				{
					number = 3,
					name = "WAR FOR HIRE",
					background = "Docks",
					playable = true,
					goons = { "RiotTrooper", "Grenadier", "FieldMedic" },
					stages = {
						{
							kind = "Goons",
							name = "CONTAINER YARD",
							level = 10,
							node = SHORT[1],
							rounds = {
								{ "Grenadier", "Grenadier", "Grenadier" },
								{ "RiotTrooper", "Grenadier", "Grenadier", "FieldMedic" },
								{ "RiotTrooper", "Grenadier", "Grenadier", "Grenadier", "FieldMedic" },
							},
						},
						{
							kind = "Goons",
							name = "PIER 9",
							level = 11,
							node = SHORT[2],
							rounds = {
								{ "RiotTrooper", "Grenadier", "FieldMedic" },
								{ "RiotTrooper", "Grenadier", "Grenadier", "FieldMedic" },
								{ "RiotTrooper", "RiotTrooper", "Grenadier", "Grenadier", "FieldMedic" },
							},
						},
						{
							kind = "Boss",
							name = "CROSSFIRE",
							level = 13,
							node = SHORT[3],
							rounds = {
								{ "RiotTrooper", "Grenadier", "Grenadier", "FieldMedic" },
								{ "RiotTrooper", "RiotTrooper", "Grenadier", "Grenadier", "FieldMedic" },
								{ "CrossSkeleton" },
							},
						},
					},
				},
				-- Chapter 4.
				{
					number = 4,
					name = "HYDRA RISING",
					background = "HydraBase",
					playable = true,
					goons = { "HydraHeavy", "HydraTrooper", "HydraOfficer" },
					stages = {
						{
							kind = "Goons",
							name = "OUTER GATE",
							level = 14,
							node = MEDIUM[1],
							rounds = {
								{ "HydraTrooper", "HydraTrooper", "HydraTrooper" },
								{ "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
							},
						},
						{
							kind = "Goons",
							name = "BARRACKS",
							level = 15,
							node = MEDIUM[2],
							rounds = {
								{ "HydraHeavy", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
							},
						},
						{
							kind = "Elite",
							name = "TRAINING HALL",
							level = 16,
							node = MEDIUM[3],
							rounds = {
								{ "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
								{ "Jobmaster", "HydraTrooper", "HydraOfficer" },
							},
						},
						{
							kind = "Goons",
							name = "ARMORY",
							level = 17,
							node = MEDIUM[4],
							rounds = {
								{ "HydraHeavy", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraHeavy", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraHeavy", "HydraTrooper", "HydraOfficer", "HydraOfficer" },
							},
						},
						{
							kind = "Boss",
							name = "COLD STORAGE",
							level = 19,
							node = MEDIUM[5],
							rounds = {
								{ "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
								{ "HydraHeavy", "HydraHeavy", "HydraTrooper", "HydraTrooper", "HydraOfficer" },
								{ "ColdSoldierBoss" },
							},
						},
					},
				},
				-- Chapter 5.
				{
					number = 5,
					name = "HYDRA SUPREMACY",
					background = "HydraLab",
					playable = true,
					goons = { "HydraBrute", "HydraGunner", "HydraScientist" },
					stages = {
						{
							kind = "Goons",
							name = "CLEAN ROOM",
							level = 20,
							node = MEDIUM[1],
							rounds = {
								{ "HydraGunner", "HydraGunner", "HydraGunner" },
								{ "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraGunner", "HydraGunner", "HydraGunner", "HydraScientist" },
							},
						},
						{
							kind = "Goons",
							name = "SERUM VATS",
							level = 21,
							node = MEDIUM[2],
							rounds = {
								{ "HydraBrute", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
							},
						},
						{
							kind = "Elite",
							name = "TEST SUBJECT",
							level = 22,
							node = MEDIUM[3],
							rounds = {
								{ "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
								{ "SuperSoldier", "HydraGunner", "HydraScientist" },
							},
						},
						{
							kind = "Goons",
							name = "CONTAINMENT",
							level = 23,
							node = MEDIUM[4],
							rounds = {
								{ "HydraBrute", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraBrute", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraBrute", "HydraGunner", "HydraScientist", "HydraScientist" },
							},
						},
						{
							kind = "Boss",
							name = "CUBE CHAMBER",
							level = 25,
							node = MEDIUM[5],
							rounds = {
								{ "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
								{ "HydraBrute", "HydraBrute", "HydraGunner", "HydraGunner", "HydraScientist" },
								{ "RedSkeletonBoss" },
							},
						},
					},
				},
				-- Chapter 6.
				{
					number = 6,
					name = "HEAVY HITTERS",
					background = "Foundry",
					playable = true,
					goons = { "SteelBrute", "BatonThug", "Engineer" },
					stages = {
						{
							kind = "Goons",
							name = "LOADING DOCK",
							level = 26,
							node = MEDIUM[1],
							rounds = {
								{ "BatonThug", "BatonThug", "BatonThug" },
								{ "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
								{ "SteelBrute", "BatonThug", "BatonThug", "BatonThug", "Engineer" },
							},
						},
						{
							kind = "Goons",
							name = "SMELTER",
							level = 27,
							node = MEDIUM[2],
							rounds = {
								{ "SteelBrute", "BatonThug", "Engineer" },
								{ "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
								{ "SteelBrute", "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
							},
						},
						{
							kind = "Elite",
							name = "SHOCKWAVE",
							level = 28,
							node = MEDIUM[3],
							rounds = {
								{ "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
								{ "SteelBrute", "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
								{ "Zapper", "BatonThug", "Engineer" },
							},
						},
						{
							kind = "Goons",
							name = "PRESS LINE",
							level = 29,
							node = MEDIUM[4],
							rounds = {
								{ "SteelBrute", "BatonThug", "Engineer" },
								{ "SteelBrute", "SteelBrute", "BatonThug", "Engineer" },
								{ "SteelBrute", "SteelBrute", "BatonThug", "Engineer", "Engineer" },
							},
						},
						{
							kind = "Boss",
							name = "STAMPEDE",
							level = 31,
							node = MEDIUM[5],
							rounds = {
								{ "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
								{ "SteelBrute", "SteelBrute", "BatonThug", "BatonThug", "Engineer" },
								{ "Rino" },
							},
						},
					},
				},
				-- Chapter 7.
				{
					number = 7,
					name = "HIGH VOLTAGE",
					background = "PowerStation",
					playable = true,
					goons = { "VoltHeavy", "VoltTrooper", "ShockDrone" },
					stages = {
						{
							kind = "Goons",
							name = "SUBSTATION",
							level = 32,
							node = LONG[1],
							rounds = {
								{ "VoltTrooper", "VoltTrooper", "VoltTrooper" },
								{ "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltTrooper", "VoltTrooper", "VoltTrooper", "ShockDrone" },
							},
						},
						{
							kind = "Elite",
							name = "HIGH WIRE",
							level = 33,
							node = LONG[2],
							rounds = {
								{ "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "Condor", "VoltTrooper", "ShockDrone" },
							},
						},
						{
							kind = "Goons",
							name = "TRANSFORMER ROW",
							level = 34,
							node = LONG[3],
							rounds = {
								{ "VoltHeavy", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
							},
						},
						{
							kind = "Elite",
							name = "SANDSTORM",
							level = 35,
							node = LONG[4],
							rounds = {
								{ "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "Gravelman", "VoltTrooper", "ShockDrone" },
							},
						},
						{
							kind = "Goons",
							name = "COOLING TOWERS",
							level = 36,
							node = LONG[5],
							rounds = {
								{ "VoltHeavy", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltHeavy", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltHeavy", "VoltTrooper", "ShockDrone", "ShockDrone" },
							},
						},
						{
							kind = "Boss",
							name = "OVERLOAD",
							level = 38,
							node = LONG[6],
							rounds = {
								{ "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "VoltHeavy", "VoltHeavy", "VoltTrooper", "VoltTrooper", "ShockDrone" },
								{ "Electric" },
							},
						},
					},
				},
				-- Chapter 8.
				{
					number = 8,
					name = "MECHANICAL MADNESS",
					background = "RoboticsLab",
					playable = true,
					goons = { "WarMech", "ServoBot", "RepairBot" },
					stages = {
						{
							kind = "Goons",
							name = "ASSEMBLY LINE",
							level = 39,
							node = LONG[1],
							rounds = {
								{ "ServoBot", "ServoBot", "ServoBot" },
								{ "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "WarMech", "ServoBot", "ServoBot", "ServoBot", "RepairBot" },
							},
						},
						{
							kind = "Elite",
							name = "STING OPERATION",
							level = 40,
							node = LONG[2],
							rounds = {
								{ "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "WarMech", "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "Stinger", "ServoBot", "RepairBot" },
							},
						},
						{
							kind = "Goons",
							name = "SERVO BAY",
							level = 41,
							node = LONG[3],
							rounds = {
								{ "WarMech", "ServoBot", "RepairBot" },
								{ "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "WarMech", "WarMech", "ServoBot", "ServoBot", "RepairBot" },
							},
						},
						{
							kind = "Elite",
							name = "SMOKE AND MIRRORS",
							level = 42,
							node = LONG[4],
							rounds = {
								{ "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "WarMech", "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "WarMech", "ServoBot", "Enigma" },
							},
						},
						{
							kind = "Goons",
							name = "REACTOR HALL",
							level = 43,
							node = LONG[5],
							rounds = {
								{ "WarMech", "ServoBot", "RepairBot" },
								{ "WarMech", "WarMech", "ServoBot", "RepairBot" },
								{ "WarMech", "WarMech", "ServoBot", "RepairBot", "RepairBot" },
							},
						},
						{
							kind = "Boss",
							name = "EIGHT ARMS",
							level = 45,
							node = LONG[6],
							rounds = {
								{ "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "WarMech", "WarMech", "ServoBot", "ServoBot", "RepairBot" },
								{ "DrSquid" },
							},
						},
					},
				},
				-- Chapter 9.
				{
					number = 9,
					name = "OSCORP NIGHTMARES",
					background = "Chinatown",
					playable = true,
					goons = {
						"DemonBrute",
						"DemonBlade",
						"DemonAdept",
						"OscorpMutant",
						"OscorpTrooper",
						"OscorpScientist",
					},
					stages = {
						{
							kind = "Goons",
							name = "DRAGON GATE",
							level = 46,
							node = FINALE[1],
							rounds = {
								{ "DemonBlade", "DemonBlade", "DemonBlade" },
								{ "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "DemonBrute", "DemonBlade", "DemonBlade", "DemonBlade", "DemonAdept" },
							},
						},
						{
							kind = "Elite",
							name = "INNER DEMONS",
							level = 47,
							node = FINALE[2],
							rounds = {
								{ "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "DemonBrute", "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "MisterPositive", "DemonBlade", "DemonAdept" },
							},
						},
						{
							kind = "Goons",
							name = "LANTERN STREET",
							level = 48,
							node = FINALE[3],
							rounds = {
								{ "DemonBrute", "DemonBlade", "DemonAdept" },
								{ "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "DemonBrute", "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
							},
						},
						{
							kind = "Boss",
							name = "BLACK TIDE",
							level = 50,
							node = FINALE[4],
							rounds = {
								{ "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "DemonBrute", "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "Symbiote" },
							},
						},
						{
							kind = "Elite",
							name = "SPECIMEN WING",
							level = 51,
							node = FINALE[5],
							background = "OscorpLab",
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "Gecko", "OscorpTrooper", "OscorpScientist" },
							},
						},
						{
							kind = "Elite",
							name = "GLIDER HANGAR",
							level = 52,
							node = FINALE[6],
							background = "OscorpLab",
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpTrooper", "Hob" },
							},
						},
						{
							kind = "Boss",
							name = "PUMPKIN NIGHT",
							level = 54,
							node = FINALE[7],
							background = "OscorpLab",
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "GreenImpBoss" },
							},
						},
					},
				},
			},
		},
	} :: { Act },
	LAYOUTS = LAYOUTS,
}

-- The save's key for a stage: "act-chapter-stage", such as "1-1-3".
function StoryDefinitions.key(act: number, chapter: number, stage: number): string
	return `{act}-{chapter}-{stage}`
end

-- The act, chapter and stage a key names, with their numbers; nil if there's no such stage.
function StoryDefinitions.find(key: string): (Act?, Chapter?, Stage?)
	if typeof(key) ~= "string" then
		return nil, nil, nil
	end
	local actText, chapterText, stageText = string.match(key, "^(%d+)%-(%d+)%-(%d+)$")
	local act = StoryDefinitions.ACTS[tonumber(actText) or 0]
	local chapter = if act then act.chapters[tonumber(chapterText) or 0] else nil
	local stage = if chapter then chapter.stages[tonumber(stageText) or 0] else nil
	if stage == nil then
		return nil, nil, nil
	end
	return act, chapter, stage
end

-- The numbers in a key: act, chapter, stage.
function StoryDefinitions.numbers(key: string): (number, number, number)
	local actText, chapterText, stageText = string.match(key, "^(%d+)%-(%d+)%-(%d+)$")
	return tonumber(actText) or 0, tonumber(chapterText) or 0, tonumber(stageText) or 0
end

-- How a stage is named on the screen: "1-3" (chapter and stage, within its act).
function StoryDefinitions.label(key: string): string
	local _, chapter, stage = StoryDefinitions.numbers(key)
	return `{chapter}-{stage}`
end

-- The map a stage is fought on (SpriteSheets.backgrounds): its own, or else its chapter's.
function StoryDefinitions.background(chapter: Chapter, stage: Stage?): string?
	return if stage and stage.background then stage.background else chapter.background
end

-- The stage's enemy level on a difficulty.
function StoryDefinitions.level(stage: Stage, difficulty: StoryConfig.Difficulty): number
	return stage.level + StoryConfig.RULES[difficulty].levelBonus
end

-- Every stage's key in play order (act by act, chapter by chapter), playable chapters only.
function StoryDefinitions.playableKeys(): { string }
	local keys = {}
	for _, act in StoryDefinitions.ACTS do
		for _, chapter in act.chapters do
			if chapter.playable then
				for index in chapter.stages do
					table.insert(keys, StoryDefinitions.key(act.number, chapter.number, index))
				end
			end
		end
	end
	return keys
end

return StoryDefinitions
