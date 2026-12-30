--!strict
-- Story mode's acts, chapters and stages (the owner's plan, 2026-12-11). Act 1, Street Legends, has
-- ten chapters; each chapter's stages follow the owner's sketch, a path read left to right:
--   chapters 1 to 3: goons, goons, boss
--   chapters 4 to 6: goons, goons, elite, goons, boss
--   chapters 7 and 8: goons, elite, goons, elite, goons, boss
--   chapter 9: goons, elite, goons, boss
--   chapter 10: goons, elite, goons, elite, goons, boss
-- The sketch had nine chapters, the last in two places: Chinatown, then Oscorp. The owner made each place a
-- chapter of its own, in both acts (2026-12-24), so every chapter has one place, one gang and one story.
-- Every stage has StoryConfig.ROUNDS rounds. Chapter 1 came first (owner: get one chapter right
-- first); the others followed with the owner's art for the whole act (2026-12-11).
--
-- A stage's `rounds` list the enemies of each round by EnemyDefinitions id, in the order they arrive
-- (the first stands in front). StoryRules.problems checks them against the owner's rules. Stage
-- names and levels, and which villain fights in which stage, are Claude's proposals. The levels
-- carry on through the act: one more a stage, and two more before a boss. The goon stages added with the
-- split sit between two old ones (50.5, say), so every older stage kept its level and its power.
--
-- Chapters 2 to 10 build their rounds from the chapter's three goons (a tank in front, a fighter, a
-- helper at the back) in the same few shapes: the first goon stage starts with three fighters and
-- the later ones bring more tanks and helpers; an elite or boss stage has 4 and then 5 goons before
-- its last round. A melee elite stands in front of its two goons, a ranged one behind them.
--
-- Act 2, Technological Warfare (2026-12-24), is built the same way. The owner chose each chapter's
-- goons, elites and bosses; the chapter and stage names, the levels (they carry on from act 1's 54)
-- and the order inside chapters 9 and 10 are Claude's proposals. Both elites belong to the Extremis story,
-- and the Ten Rings' has none (owner, 2026-12-24):
--   chapter 9, the Extremis lab: goons, elite, goons, elite, goons, boss
--   chapter 10, the temple of the Ten Rings: goons, goons, goons, boss
--
-- Act 3, Age of Evolution (2026-12-29, docs/STORY_ACT3.md), too: the owner's cast, with two elites in each of
-- chapters 7 to 10; the names and the levels (on from act 2's 107) are Claude's proposals.

export type StageKind = "Goons" | "Elite" | "Boss"

export type Stage = {
	kind: StageKind,
	name: string,
	-- The stage's own level: its place in its act's climb (StoryConfig.ACT_POWER, StoryRules.level) and
	-- what its win pays in XP. Its enemies' level comes from the climb.
	level: number,
	-- Where its node sits on the chapter's map, as a share of the map's width and height.
	node: Vector2,
	-- Its own map (SpriteSheets.backgrounds), if it isn't fought on the chapter's. None has one now.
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

local FOUR = { Vector2.new(0.14, 0.7), Vector2.new(0.36, 0.36), Vector2.new(0.58, 0.7), Vector2.new(0.8, 0.4) }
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
	-- Act 1's chapter 9 and act 2's chapter 10, which have a story of four stages.
	Gang = {
		kinds = { "Goons", "Elite", "Goons", "Boss" },
		nodes = FOUR,
	},
	Temple = {
		kinds = { "Goons", "Goons", "Goons", "Boss" },
		nodes = FOUR,
	},
}

local SHORT = LAYOUTS.Short.nodes
local MEDIUM = LAYOUTS.Medium.nodes
local LONG = LAYOUTS.Long.nodes
local GANG = LAYOUTS.Gang.nodes
local TEMPLE = LAYOUTS.Temple.nodes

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
				-- Chapter 9. It had Oscorp's stages too until chapter 10 was split off it.
				{
					number = 9,
					name = "CHINATOWN DEMONS",
					background = "Chinatown",
					playable = true,
					goons = { "DemonBrute", "DemonBlade", "DemonAdept" },
					stages = {
						{
							kind = "Goons",
							name = "DRAGON GATE",
							level = 46,
							node = GANG[1],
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
							node = GANG[2],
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
							node = GANG[3],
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
							node = GANG[4],
							rounds = {
								{ "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "DemonBrute", "DemonBrute", "DemonBlade", "DemonBlade", "DemonAdept" },
								{ "Symbiote" },
							},
						},
					},
				},
				-- Chapter 10.
				{
					number = 10,
					name = "OSCORP NIGHTMARES",
					background = "OscorpLab",
					playable = true,
					goons = { "OscorpMutant", "OscorpTrooper", "OscorpScientist" },
					stages = {
						{
							kind = "Goons",
							name = "SECURITY LOBBY",
							level = 50.5,
							node = LONG[1],
							rounds = {
								{ "OscorpTrooper", "OscorpTrooper", "OscorpTrooper" },
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{
									"OscorpMutant",
									"OscorpTrooper",
									"OscorpTrooper",
									"OscorpTrooper",
									"OscorpScientist",
								},
							},
						},
						{
							kind = "Elite",
							name = "SPECIMEN WING",
							level = 51,
							node = LONG[2],
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "Gecko", "OscorpTrooper", "OscorpScientist" },
							},
						},
						{
							kind = "Goons",
							name = "HYBRID LAB",
							level = 51.5,
							node = LONG[3],
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
							},
						},
						{
							kind = "Elite",
							name = "GLIDER HANGAR",
							level = 52,
							node = LONG[4],
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpTrooper", "Hob" },
							},
						},
						{
							kind = "Goons",
							name = "EXECUTIVE FLOOR",
							level = 53,
							node = LONG[5],
							rounds = {
								{ "OscorpMutant", "OscorpTrooper", "OscorpScientist" },
								{ "OscorpMutant", "OscorpMutant", "OscorpTrooper", "OscorpScientist" },
								{
									"OscorpMutant",
									"OscorpMutant",
									"OscorpTrooper",
									"OscorpScientist",
									"OscorpScientist",
								},
							},
						},
						{
							kind = "Boss",
							name = "PUMPKIN NIGHT",
							level = 54,
							node = LONG[6],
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
		{
			number = 2,
			name = "TECHNOLOGICAL WARFARE",
			chapters = {
				-- Chapter 1.
				{
					number = 1,
					name = "SONIC HEIST",
					background = "VibraniumVault",
					playable = true,
					goons = { "SmugglerEnforcer", "VibraniumSmuggler", "ArmsDealer" },
					stages = {
						{
							kind = "Goons",
							name = "VAULT DOORS",
							level = 55,
							node = SHORT[1],
							rounds = {
								{ "VibraniumSmuggler", "VibraniumSmuggler", "VibraniumSmuggler" },
								{ "SmugglerEnforcer", "VibraniumSmuggler", "VibraniumSmuggler", "ArmsDealer" },
								{
									"SmugglerEnforcer",
									"VibraniumSmuggler",
									"VibraniumSmuggler",
									"VibraniumSmuggler",
									"ArmsDealer",
								},
							},
						},
						{
							kind = "Goons",
							name = "CRYSTAL STORE",
							level = 56,
							node = SHORT[2],
							rounds = {
								{ "SmugglerEnforcer", "VibraniumSmuggler", "ArmsDealer" },
								{ "SmugglerEnforcer", "VibraniumSmuggler", "VibraniumSmuggler", "ArmsDealer" },
								{
									"SmugglerEnforcer",
									"SmugglerEnforcer",
									"VibraniumSmuggler",
									"VibraniumSmuggler",
									"ArmsDealer",
								},
							},
						},
						{
							kind = "Boss",
							name = "THE SOUND CANNON",
							level = 58,
							node = SHORT[3],
							rounds = {
								{ "SmugglerEnforcer", "VibraniumSmuggler", "VibraniumSmuggler", "ArmsDealer" },
								{
									"SmugglerEnforcer",
									"SmugglerEnforcer",
									"VibraniumSmuggler",
									"VibraniumSmuggler",
									"ArmsDealer",
								},
								{ "Klav" },
							},
						},
					},
				},
				-- Chapter 2.
				{
					number = 2,
					name = "THE MOUNTAIN THRONE",
					background = "JabariGate",
					playable = true,
					goons = { "JabariBrute", "JabariWarrior", "JabariShaman" },
					stages = {
						{
							kind = "Goons",
							name = "SNOWBOUND PASS",
							level = 59,
							node = SHORT[1],
							rounds = {
								{ "JabariWarrior", "JabariWarrior", "JabariWarrior" },
								{ "JabariBrute", "JabariWarrior", "JabariWarrior", "JabariShaman" },
								{ "JabariBrute", "JabariWarrior", "JabariWarrior", "JabariWarrior", "JabariShaman" },
							},
						},
						{
							kind = "Goons",
							name = "IRONWOOD GATE",
							level = 60,
							node = SHORT[2],
							rounds = {
								{ "JabariBrute", "JabariWarrior", "JabariShaman" },
								{ "JabariBrute", "JabariWarrior", "JabariWarrior", "JabariShaman" },
								{ "JabariBrute", "JabariBrute", "JabariWarrior", "JabariWarrior", "JabariShaman" },
							},
						},
						{
							kind = "Boss",
							name = "THE GREAT GORILLA",
							level = 62,
							node = SHORT[3],
							rounds = {
								{ "JabariBrute", "JabariWarrior", "JabariWarrior", "JabariShaman" },
								{ "JabariBrute", "JabariBrute", "JabariWarrior", "JabariWarrior", "JabariShaman" },
								{ "MpakuBoss" },
							},
						},
					},
				},
				-- Chapter 3.
				{
					number = 3,
					name = "THE USURPER",
					background = "WakandanGate",
					playable = true,
					goons = { "VibraniumGuardian", "RogueWakandan", "WakandanTechnician" },
					stages = {
						{
							kind = "Goons",
							name = "DUSK PATROL",
							level = 63,
							node = SHORT[1],
							rounds = {
								{ "RogueWakandan", "RogueWakandan", "RogueWakandan" },
								{ "VibraniumGuardian", "RogueWakandan", "RogueWakandan", "WakandanTechnician" },
								{
									"VibraniumGuardian",
									"RogueWakandan",
									"RogueWakandan",
									"RogueWakandan",
									"WakandanTechnician",
								},
							},
						},
						{
							kind = "Goons",
							name = "CRYSTAL SPIRE",
							level = 64,
							node = SHORT[2],
							rounds = {
								{ "VibraniumGuardian", "RogueWakandan", "WakandanTechnician" },
								{ "VibraniumGuardian", "RogueWakandan", "RogueWakandan", "WakandanTechnician" },
								{
									"VibraniumGuardian",
									"VibraniumGuardian",
									"RogueWakandan",
									"RogueWakandan",
									"WakandanTechnician",
								},
							},
						},
						{
							kind = "Boss",
							name = "GOLDEN CLAWS",
							level = 66,
							node = SHORT[3],
							rounds = {
								{ "VibraniumGuardian", "RogueWakandan", "RogueWakandan", "WakandanTechnician" },
								{
									"VibraniumGuardian",
									"VibraniumGuardian",
									"RogueWakandan",
									"RogueWakandan",
									"WakandanTechnician",
								},
								{ "DeathMongerBoss" },
							},
						},
					},
				},
				-- Chapter 4.
				{
					number = 4,
					name = "LIVE WIRE",
					background = "TurbinePlant",
					playable = true,
					goons = { "PoweredExosuit", "IndustrialTrooper", "ArmorEngineer" },
					stages = {
						{
							kind = "Goons",
							name = "LOADING DOCK",
							level = 67,
							node = MEDIUM[1],
							rounds = {
								{ "IndustrialTrooper", "IndustrialTrooper", "IndustrialTrooper" },
								{ "PoweredExosuit", "IndustrialTrooper", "IndustrialTrooper", "ArmorEngineer" },
								{
									"PoweredExosuit",
									"IndustrialTrooper",
									"IndustrialTrooper",
									"IndustrialTrooper",
									"ArmorEngineer",
								},
							},
						},
						{
							kind = "Goons",
							name = "TURBINE HALL",
							level = 68,
							node = MEDIUM[2],
							rounds = {
								{ "PoweredExosuit", "IndustrialTrooper", "ArmorEngineer" },
								{ "PoweredExosuit", "IndustrialTrooper", "IndustrialTrooper", "ArmorEngineer" },
								{
									"PoweredExosuit",
									"PoweredExosuit",
									"IndustrialTrooper",
									"IndustrialTrooper",
									"ArmorEngineer",
								},
							},
						},
						{
							kind = "Elite",
							name = "EYE OF THE STORM",
							level = 69,
							node = MEDIUM[3],
							rounds = {
								{ "PoweredExosuit", "IndustrialTrooper", "IndustrialTrooper", "ArmorEngineer" },
								{
									"PoweredExosuit",
									"PoweredExosuit",
									"IndustrialTrooper",
									"IndustrialTrooper",
									"ArmorEngineer",
								},
								{ "Whirlgust", "IndustrialTrooper", "ArmorEngineer" },
							},
						},
						{
							kind = "Goons",
							name = "COIL DECK",
							level = 70,
							node = MEDIUM[4],
							rounds = {
								{ "PoweredExosuit", "IndustrialTrooper", "ArmorEngineer" },
								{ "PoweredExosuit", "PoweredExosuit", "IndustrialTrooper", "ArmorEngineer" },
								{
									"PoweredExosuit",
									"PoweredExosuit",
									"IndustrialTrooper",
									"ArmorEngineer",
									"ArmorEngineer",
								},
							},
						},
						{
							kind = "Boss",
							name = "CRACK OF THE WHIP",
							level = 72,
							node = MEDIUM[5],
							rounds = {
								{ "PoweredExosuit", "IndustrialTrooper", "IndustrialTrooper", "ArmorEngineer" },
								{
									"PoweredExosuit",
									"PoweredExosuit",
									"IndustrialTrooper",
									"IndustrialTrooper",
									"ArmorEngineer",
								},
								{ "WhipHero" },
							},
						},
					},
				},
				-- Chapter 5.
				{
					number = 5,
					name = "PHASE SHIFT",
					background = "QuantumLab",
					playable = true,
					goons = { "QuantumGuardian", "PhaseOperative", "QuantumTechnician" },
					stages = {
						{
							kind = "Goons",
							name = "PARTICLE HALL",
							level = 73,
							node = MEDIUM[1],
							rounds = {
								{ "PhaseOperative", "PhaseOperative", "PhaseOperative" },
								{ "QuantumGuardian", "PhaseOperative", "PhaseOperative", "QuantumTechnician" },
								{
									"QuantumGuardian",
									"PhaseOperative",
									"PhaseOperative",
									"PhaseOperative",
									"QuantumTechnician",
								},
							},
						},
						{
							kind = "Goons",
							name = "FLICKER ROOM",
							level = 74,
							node = MEDIUM[2],
							rounds = {
								{ "QuantumGuardian", "PhaseOperative", "QuantumTechnician" },
								{ "QuantumGuardian", "PhaseOperative", "PhaseOperative", "QuantumTechnician" },
								{
									"QuantumGuardian",
									"QuantumGuardian",
									"PhaseOperative",
									"PhaseOperative",
									"QuantumTechnician",
								},
							},
						},
						{
							kind = "Elite",
							name = "BEATLE STRIKE",
							level = 75,
							node = MEDIUM[3],
							rounds = {
								{ "QuantumGuardian", "PhaseOperative", "PhaseOperative", "QuantumTechnician" },
								{
									"QuantumGuardian",
									"QuantumGuardian",
									"PhaseOperative",
									"PhaseOperative",
									"QuantumTechnician",
								},
								{ "QuantumGuardian", "PhaseOperative", "BeatleHero" },
							},
						},
						{
							kind = "Goons",
							name = "BROKEN CORE",
							level = 76,
							node = MEDIUM[4],
							rounds = {
								{ "QuantumGuardian", "PhaseOperative", "QuantumTechnician" },
								{ "QuantumGuardian", "QuantumGuardian", "PhaseOperative", "QuantumTechnician" },
								{
									"QuantumGuardian",
									"QuantumGuardian",
									"PhaseOperative",
									"QuantumTechnician",
									"QuantumTechnician",
								},
							},
						},
						{
							kind = "Boss",
							name = "OUT OF PHASE",
							level = 78,
							node = MEDIUM[5],
							rounds = {
								{ "QuantumGuardian", "PhaseOperative", "PhaseOperative", "QuantumTechnician" },
								{
									"QuantumGuardian",
									"QuantumGuardian",
									"PhaseOperative",
									"PhaseOperative",
									"QuantumTechnician",
								},
								{ "Phantom" },
							},
						},
					},
				},
				-- Chapter 6.
				{
					number = 6,
					name = "SMALL WARS",
					background = "PymReactor",
					playable = true,
					goons = { "EnlargedTrooper", "PymSoldier", "PymScientist" },
					stages = {
						{
							kind = "Goons",
							name = "SHRINK CHAMBER",
							level = 79,
							node = MEDIUM[1],
							rounds = {
								{ "PymSoldier", "PymSoldier", "PymSoldier" },
								{ "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymSoldier", "PymScientist" },
							},
						},
						{
							kind = "Goons",
							name = "GROWTH TANKS",
							level = 80,
							node = MEDIUM[2],
							rounds = {
								{ "EnlargedTrooper", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
							},
						},
						{
							kind = "Elite",
							name = "SWARM WARNING",
							level = 81,
							node = MEDIUM[3],
							rounds = {
								{ "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "PymSoldier", "BarberElite" },
							},
						},
						{
							kind = "Goons",
							name = "RED REACTOR",
							level = 82,
							node = MEDIUM[4],
							rounds = {
								{ "EnlargedTrooper", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "EnlargedTrooper", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "EnlargedTrooper", "PymSoldier", "PymScientist", "PymScientist" },
							},
						},
						{
							kind = "Boss",
							name = "THE BIG STING",
							level = 84,
							node = MEDIUM[5],
							rounds = {
								{ "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
								{ "EnlargedTrooper", "EnlargedTrooper", "PymSoldier", "PymSoldier", "PymScientist" },
								{ "Yellowcoat" },
							},
						},
					},
				},
				-- Chapter 7.
				{
					number = 7,
					name = "COLD WAR MACHINES",
					background = "ArmsFactory",
					playable = true,
					goons = { "HeavyAssaultArmor", "ArmoredSoldier", "EnergyTechnician" },
					stages = {
						{
							kind = "Goons",
							name = "ASSEMBLY LINE",
							level = 85,
							node = LONG[1],
							rounds = {
								{ "ArmoredSoldier", "ArmoredSoldier", "ArmoredSoldier" },
								{ "HeavyAssaultArmor", "ArmoredSoldier", "ArmoredSoldier", "EnergyTechnician" },
								{
									"HeavyAssaultArmor",
									"ArmoredSoldier",
									"ArmoredSoldier",
									"ArmoredSoldier",
									"EnergyTechnician",
								},
							},
						},
						{
							kind = "Elite",
							name = "COLD SNAP",
							level = 86,
							node = LONG[2],
							rounds = {
								{ "HeavyAssaultArmor", "ArmoredSoldier", "ArmoredSoldier", "EnergyTechnician" },
								{
									"HeavyAssaultArmor",
									"HeavyAssaultArmor",
									"ArmoredSoldier",
									"ArmoredSoldier",
									"EnergyTechnician",
								},
								{ "HeavyAssaultArmor", "ArmoredSoldier", "SnowTempest" },
							},
						},
						{
							kind = "Goons",
							name = "WEAPONS FLOOR",
							level = 87,
							node = LONG[3],
							rounds = {
								{ "HeavyAssaultArmor", "ArmoredSoldier", "EnergyTechnician" },
								{ "HeavyAssaultArmor", "ArmoredSoldier", "ArmoredSoldier", "EnergyTechnician" },
								{
									"HeavyAssaultArmor",
									"HeavyAssaultArmor",
									"ArmoredSoldier",
									"ArmoredSoldier",
									"EnergyTechnician",
								},
							},
						},
						{
							kind = "Elite",
							name = "TITANIUM WALL",
							level = 88,
							node = LONG[4],
							rounds = {
								{ "HeavyAssaultArmor", "ArmoredSoldier", "ArmoredSoldier", "EnergyTechnician" },
								{
									"HeavyAssaultArmor",
									"HeavyAssaultArmor",
									"ArmoredSoldier",
									"ArmoredSoldier",
									"EnergyTechnician",
								},
								{ "TitaniumGuy", "ArmoredSoldier", "EnergyTechnician" },
							},
						},
						{
							kind = "Goons",
							name = "REACTOR ROW",
							level = 89,
							node = LONG[5],
							rounds = {
								{ "HeavyAssaultArmor", "ArmoredSoldier", "EnergyTechnician" },
								{ "HeavyAssaultArmor", "HeavyAssaultArmor", "ArmoredSoldier", "EnergyTechnician" },
								{
									"HeavyAssaultArmor",
									"HeavyAssaultArmor",
									"ArmoredSoldier",
									"EnergyTechnician",
									"EnergyTechnician",
								},
							},
						},
						{
							kind = "Boss",
							name = "RED THUNDER",
							level = 91,
							node = LONG[6],
							rounds = {
								{ "HeavyAssaultArmor", "ArmoredSoldier", "ArmoredSoldier", "EnergyTechnician" },
								{
									"HeavyAssaultArmor",
									"HeavyAssaultArmor",
									"ArmoredSoldier",
									"ArmoredSoldier",
									"EnergyTechnician",
								},
								{ "RedDynamo" },
							},
						},
					},
				},
				-- Chapter 8.
				{
					number = 8,
					name = "HOSTILE TAKEOVER",
					background = "DroneFactory",
					playable = true,
					goons = { "HeavyHammerDrone", "HammerCombatDrone", "MaintenanceDrone" },
					stages = {
						{
							kind = "Goons",
							name = "DRONE BAY",
							level = 92,
							node = LONG[1],
							rounds = {
								{ "HammerCombatDrone", "HammerCombatDrone", "HammerCombatDrone" },
								{ "HeavyHammerDrone", "HammerCombatDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{
									"HeavyHammerDrone",
									"HammerCombatDrone",
									"HammerCombatDrone",
									"HammerCombatDrone",
									"MaintenanceDrone",
								},
							},
						},
						{
							kind = "Elite",
							name = "LASER GRID",
							level = 93,
							node = LONG[2],
							rounds = {
								{ "HeavyHammerDrone", "HammerCombatDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{
									"HeavyHammerDrone",
									"HeavyHammerDrone",
									"HammerCombatDrone",
									"HammerCombatDrone",
									"MaintenanceDrone",
								},
								{ "HeavyHammerDrone", "HammerCombatDrone", "LivingBeam" },
							},
						},
						{
							kind = "Goons",
							name = "TEST RANGE",
							level = 94,
							node = LONG[3],
							rounds = {
								{ "HeavyHammerDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{ "HeavyHammerDrone", "HammerCombatDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{
									"HeavyHammerDrone",
									"HeavyHammerDrone",
									"HammerCombatDrone",
									"HammerCombatDrone",
									"MaintenanceDrone",
								},
							},
						},
						{
							kind = "Elite",
							name = "FIREPOWER DEMO",
							level = 95,
							node = LONG[4],
							rounds = {
								{ "HeavyHammerDrone", "HammerCombatDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{
									"HeavyHammerDrone",
									"HeavyHammerDrone",
									"HammerCombatDrone",
									"HammerCombatDrone",
									"MaintenanceDrone",
								},
								{ "HeavyHammerDrone", "HammerCombatDrone", "FireForce" },
							},
						},
						{
							kind = "Goons",
							name = "HEAVY DIVISION",
							level = 96,
							node = LONG[5],
							rounds = {
								{ "HeavyHammerDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{ "HeavyHammerDrone", "HeavyHammerDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{
									"HeavyHammerDrone",
									"HeavyHammerDrone",
									"HammerCombatDrone",
									"MaintenanceDrone",
									"MaintenanceDrone",
								},
							},
						},
						{
							kind = "Boss",
							name = "THE LAST BID",
							level = 98,
							node = LONG[6],
							rounds = {
								{ "HeavyHammerDrone", "HammerCombatDrone", "HammerCombatDrone", "MaintenanceDrone" },
								{
									"HeavyHammerDrone",
									"HeavyHammerDrone",
									"HammerCombatDrone",
									"HammerCombatDrone",
									"MaintenanceDrone",
								},
								{ "MetalMonger" },
							},
						},
					},
				},
				-- Chapter 9. It had the temple's stages too until chapter 10 was split off it.
				{
					number = 9,
					name = "EXTREMIS OUTBREAK",
					background = "ExtremisLab",
					playable = true,
					goons = { "ExtremisBrute", "ExtremisSoldier", "ExtremisScientist" },
					stages = {
						{
							kind = "Goons",
							name = "INJECTION WARD",
							level = 99,
							node = LONG[1],
							rounds = {
								{ "ExtremisSoldier", "ExtremisSoldier", "ExtremisSoldier" },
								{ "ExtremisBrute", "ExtremisSoldier", "ExtremisSoldier", "ExtremisScientist" },
								{
									"ExtremisBrute",
									"ExtremisSoldier",
									"ExtremisSoldier",
									"ExtremisSoldier",
									"ExtremisScientist",
								},
							},
						},
						{
							kind = "Elite",
							name = "FALLOUT",
							level = 100,
							node = LONG[2],
							rounds = {
								{ "ExtremisBrute", "ExtremisSoldier", "ExtremisSoldier", "ExtremisScientist" },
								{
									"ExtremisBrute",
									"ExtremisBrute",
									"ExtremisSoldier",
									"ExtremisSoldier",
									"ExtremisScientist",
								},
								{ "ExtremisBrute", "ExtremisSoldier", "RadioactiveGuy" },
							},
						},
						{
							kind = "Goons",
							name = "BURNING HALLS",
							level = 100.5,
							node = LONG[3],
							rounds = {
								{ "ExtremisBrute", "ExtremisSoldier", "ExtremisScientist" },
								{ "ExtremisBrute", "ExtremisSoldier", "ExtremisSoldier", "ExtremisScientist" },
								{
									"ExtremisBrute",
									"ExtremisBrute",
									"ExtremisSoldier",
									"ExtremisSoldier",
									"ExtremisScientist",
								},
							},
						},
						{
							kind = "Elite",
							name = "STOLEN ARMOR",
							level = 101,
							node = LONG[4],
							rounds = {
								{ "ExtremisBrute", "ExtremisBrute", "ExtremisSoldier", "ExtremisScientist" },
								{
									"ExtremisBrute",
									"ExtremisBrute",
									"ExtremisSoldier",
									"ExtremisScientist",
									"ExtremisScientist",
								},
								{ "ExtremisBrute", "ExtremisSoldier", "EzzkilSten" },
							},
						},
						{
							kind = "Goons",
							name = "CORE ACCESS",
							level = 102,
							node = LONG[5],
							rounds = {
								{ "ExtremisBrute", "ExtremisSoldier", "ExtremisScientist" },
								{ "ExtremisBrute", "ExtremisBrute", "ExtremisSoldier", "ExtremisScientist" },
								{
									"ExtremisBrute",
									"ExtremisBrute",
									"ExtremisSoldier",
									"ExtremisScientist",
									"ExtremisScientist",
								},
							},
						},
						{
							kind = "Boss",
							name = "MELTDOWN",
							level = 103,
							node = LONG[6],
							rounds = {
								{ "ExtremisBrute", "ExtremisSoldier", "ExtremisSoldier", "ExtremisScientist" },
								{
									"ExtremisBrute",
									"ExtremisBrute",
									"ExtremisSoldier",
									"ExtremisSoldier",
									"ExtremisScientist",
								},
								{ "AldichKian" },
							},
						},
					},
				},
				-- Chapter 10.
				{
					number = 10,
					name = "MASTER OF THE RINGS",
					background = "TenRingsTemple",
					playable = true,
					goons = { "TenRingsGuardian", "TenRingsWarrior", "TenRingsMystic" },
					stages = {
						{
							kind = "Goons",
							name = "THOUSAND STEPS",
							level = 104,
							node = TEMPLE[1],
							rounds = {
								{ "TenRingsWarrior", "TenRingsWarrior", "TenRingsWarrior" },
								{ "TenRingsGuardian", "TenRingsWarrior", "TenRingsWarrior", "TenRingsMystic" },
								{
									"TenRingsGuardian",
									"TenRingsWarrior",
									"TenRingsWarrior",
									"TenRingsWarrior",
									"TenRingsMystic",
								},
							},
						},
						{
							kind = "Goons",
							name = "JADE COURTYARD",
							level = 105,
							node = TEMPLE[2],
							rounds = {
								{ "TenRingsGuardian", "TenRingsWarrior", "TenRingsMystic" },
								{ "TenRingsGuardian", "TenRingsGuardian", "TenRingsWarrior", "TenRingsMystic" },
								{
									"TenRingsGuardian",
									"TenRingsGuardian",
									"TenRingsWarrior",
									"TenRingsMystic",
									"TenRingsMystic",
								},
							},
						},
						{
							kind = "Goons",
							name = "INCENSE HALL",
							level = 106,
							node = TEMPLE[3],
							rounds = {
								{ "TenRingsGuardian", "TenRingsWarrior", "TenRingsMystic" },
								{ "TenRingsGuardian", "TenRingsWarrior", "TenRingsWarrior", "TenRingsMystic" },
								{
									"TenRingsGuardian",
									"TenRingsGuardian",
									"TenRingsWarrior",
									"TenRingsWarrior",
									"TenRingsMystic",
								},
							},
						},
						{
							kind = "Boss",
							name = "THE TEN RINGS",
							level = 107,
							node = TEMPLE[4],
							rounds = {
								{ "TenRingsGuardian", "TenRingsWarrior", "TenRingsWarrior", "TenRingsMystic" },
								{
									"TenRingsGuardian",
									"TenRingsGuardian",
									"TenRingsWarrior",
									"TenRingsWarrior",
									"TenRingsMystic",
								},
								{ "Canto" },
							},
						},
					},
				},
			},
		},
		{
			number = 3,
			name = "AGE OF EVOLUTION",
			chapters = {
				-- Chapter 1.
				{
					number = 1,
					name = "BROTHERHOOD RISING",
					background = "MutantHideout",
					playable = true,
					goons = { "MutantBrute", "BrotherhoodMutant", "PsychicMutant" },
					stages = {
						{
							kind = "Goons",
							name = "HIDDEN DOOR",
							level = 108,
							node = SHORT[1],
							rounds = {
								{ "BrotherhoodMutant", "BrotherhoodMutant", "BrotherhoodMutant" },
								{ "MutantBrute", "BrotherhoodMutant", "BrotherhoodMutant", "PsychicMutant" },
								{
									"MutantBrute",
									"BrotherhoodMutant",
									"BrotherhoodMutant",
									"BrotherhoodMutant",
									"PsychicMutant",
								},
							},
						},
						{
							kind = "Goons",
							name = "RALLY HALL",
							level = 109,
							node = SHORT[2],
							rounds = {
								{ "MutantBrute", "BrotherhoodMutant", "PsychicMutant" },
								{ "MutantBrute", "MutantBrute", "BrotherhoodMutant", "PsychicMutant" },
								{ "MutantBrute", "MutantBrute", "BrotherhoodMutant", "PsychicMutant", "PsychicMutant" },
							},
						},
						{
							kind = "Boss",
							name = "A FACE LIKE YOURS",
							level = 111,
							node = SHORT[3],
							rounds = {
								{ "MutantBrute", "BrotherhoodMutant", "BrotherhoodMutant", "PsychicMutant" },
								{
									"MutantBrute",
									"MutantBrute",
									"BrotherhoodMutant",
									"BrotherhoodMutant",
									"PsychicMutant",
								},
								{ "Morphique" },
							},
						},
					},
				},
				-- Chapter 2.
				{
					number = 2,
					name = "BUILT TO HUNT",
					background = "HunterFactory",
					playable = true,
					goons = { "HeavyHunterRobot", "HunterRobot", "SurveillanceDrone" },
					stages = {
						{
							kind = "Goons",
							name = "PARTS LINE",
							level = 112,
							node = SHORT[1],
							rounds = {
								{ "HunterRobot", "HunterRobot", "HunterRobot" },
								{ "HeavyHunterRobot", "HunterRobot", "HunterRobot", "SurveillanceDrone" },
								{
									"HeavyHunterRobot",
									"HunterRobot",
									"HunterRobot",
									"HunterRobot",
									"SurveillanceDrone",
								},
							},
						},
						{
							kind = "Goons",
							name = "TARGET PRACTICE",
							level = 113,
							node = SHORT[2],
							rounds = {
								{ "HeavyHunterRobot", "HunterRobot", "SurveillanceDrone" },
								{ "HeavyHunterRobot", "HeavyHunterRobot", "HunterRobot", "SurveillanceDrone" },
								{
									"HeavyHunterRobot",
									"HeavyHunterRobot",
									"HunterRobot",
									"SurveillanceDrone",
									"SurveillanceDrone",
								},
							},
						},
						{
							kind = "Boss",
							name = "THE HUNT BEGINS",
							level = 115,
							node = SHORT[3],
							rounds = {
								{ "HeavyHunterRobot", "HunterRobot", "HunterRobot", "SurveillanceDrone" },
								{
									"HeavyHunterRobot",
									"HeavyHunterRobot",
									"HunterRobot",
									"HunterRobot",
									"SurveillanceDrone",
								},
								{ "SentiRobotBoss" },
							},
						},
					},
				},
				-- Chapter 3.
				{
					number = 3,
					name = "BEYOND HUMAN",
					background = "EnhancementLab",
					playable = true,
					goons = { "EnhancedBrute", "EnhancedMercenary", "GeneticTechnician" },
					stages = {
						{
							kind = "Goons",
							name = "SERUM TANKS",
							level = 116,
							node = SHORT[1],
							rounds = {
								{ "EnhancedMercenary", "EnhancedMercenary", "EnhancedMercenary" },
								{ "EnhancedBrute", "EnhancedMercenary", "EnhancedMercenary", "GeneticTechnician" },
								{
									"EnhancedBrute",
									"EnhancedMercenary",
									"EnhancedMercenary",
									"EnhancedMercenary",
									"GeneticTechnician",
								},
							},
						},
						{
							kind = "Goons",
							name = "SIDE EFFECTS",
							level = 117,
							node = SHORT[2],
							rounds = {
								{ "EnhancedBrute", "EnhancedMercenary", "GeneticTechnician" },
								{ "EnhancedBrute", "EnhancedBrute", "EnhancedMercenary", "GeneticTechnician" },
								{
									"EnhancedBrute",
									"EnhancedBrute",
									"EnhancedMercenary",
									"GeneticTechnician",
									"GeneticTechnician",
								},
							},
						},
						{
							kind = "Boss",
							name = "NOTHING STOPS HIM",
							level = 119,
							node = SHORT[3],
							rounds = {
								{ "EnhancedBrute", "EnhancedMercenary", "EnhancedMercenary", "GeneticTechnician" },
								{
									"EnhancedBrute",
									"EnhancedBrute",
									"EnhancedMercenary",
									"EnhancedMercenary",
									"GeneticTechnician",
								},
								{ "JuggTitanBoss" },
							},
						},
					},
				},
				-- Chapter 4.
				{
					number = 4,
					name = "MAGNETIC NORTH",
					background = "MagnetFortress",
					playable = true,
					goons = { "MetalGuardian", "MagneticMutant", "PsychicChanneler" },
					stages = {
						{
							kind = "Goons",
							name = "FLOATING STEEL",
							level = 120,
							node = MEDIUM[1],
							rounds = {
								{ "MagneticMutant", "MagneticMutant", "MagneticMutant" },
								{ "MetalGuardian", "MagneticMutant", "MagneticMutant", "PsychicChanneler" },
								{
									"MetalGuardian",
									"MagneticMutant",
									"MagneticMutant",
									"MagneticMutant",
									"PsychicChanneler",
								},
							},
						},
						{
							kind = "Goons",
							name = "BROKEN BRIDGE",
							level = 121,
							node = MEDIUM[2],
							rounds = {
								{ "MetalGuardian", "MagneticMutant", "PsychicChanneler" },
								{ "MetalGuardian", "MetalGuardian", "MagneticMutant", "PsychicChanneler" },
								{
									"MetalGuardian",
									"MetalGuardian",
									"MagneticMutant",
									"PsychicChanneler",
									"PsychicChanneler",
								},
							},
						},
						{
							kind = "Elite",
							name = "CLAWS OUT",
							level = 122,
							node = MEDIUM[3],
							rounds = {
								{ "MetalGuardian", "MagneticMutant", "MagneticMutant", "PsychicChanneler" },
								{
									"MetalGuardian",
									"MetalGuardian",
									"MagneticMutant",
									"MagneticMutant",
									"PsychicChanneler",
								},
								{ "Bladetooth", "MagneticMutant", "PsychicChanneler" },
							},
						},
						{
							kind = "Goons",
							name = "IRON HALLS",
							level = 123,
							node = MEDIUM[4],
							rounds = {
								{ "MetalGuardian", "MagneticMutant", "PsychicChanneler" },
								{ "MetalGuardian", "MagneticMutant", "MagneticMutant", "PsychicChanneler" },
								{
									"MetalGuardian",
									"MetalGuardian",
									"MagneticMutant",
									"MagneticMutant",
									"PsychicChanneler",
								},
							},
						},
						{
							kind = "Boss",
							name = "MASTER OF METAL",
							level = 125,
							node = MEDIUM[5],
							rounds = {
								{ "MetalGuardian", "MagneticMutant", "MagneticMutant", "PsychicChanneler" },
								{
									"MetalGuardian",
									"MetalGuardian",
									"MagneticMutant",
									"MagneticMutant",
									"PsychicChanneler",
								},
								{ "ProfessorMagnetBoss" },
							},
						},
					},
				},
				-- Chapter 5.
				{
					number = 5,
					name = "GAMMA FALLOUT",
					background = "GammaRuins",
					playable = true,
					goons = { "GammaBrute", "GammaMutant", "GammaScientist" },
					stages = {
						{
							kind = "Goons",
							name = "CRACKED REACTOR",
							level = 126,
							node = MEDIUM[1],
							rounds = {
								{ "GammaMutant", "GammaMutant", "GammaMutant" },
								{ "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaMutant", "GammaMutant", "GammaMutant", "GammaScientist" },
							},
						},
						{
							kind = "Goons",
							name = "GLOWING HALLS",
							level = 127,
							node = MEDIUM[2],
							rounds = {
								{ "GammaBrute", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaBrute", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaBrute", "GammaMutant", "GammaScientist", "GammaScientist" },
							},
						},
						{
							kind = "Elite",
							name = "BALL AND CHAIN",
							level = 128,
							node = MEDIUM[3],
							rounds = {
								{ "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
								{ "AbsorbingGuy", "GammaMutant", "GammaScientist" },
							},
						},
						{
							kind = "Goons",
							name = "GROUND ZERO",
							level = 129,
							node = MEDIUM[4],
							rounds = {
								{ "GammaBrute", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
							},
						},
						{
							kind = "Boss",
							name = "THE BIGGEST MONSTER",
							level = 131,
							node = MEDIUM[5],
							rounds = {
								{ "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
								{ "GammaBrute", "GammaBrute", "GammaMutant", "GammaMutant", "GammaScientist" },
								{ "Abom" },
							},
						},
					},
				},
				-- Chapter 6.
				{
					number = 6,
					name = "CODE RED",
					background = "GammaBase",
					playable = true,
					goons = { "GammaHeavy", "GammaSoldier", "RadiationTechnician" },
					stages = {
						{
							kind = "Goons",
							name = "CHECKPOINT",
							level = 132,
							node = MEDIUM[1],
							rounds = {
								{ "GammaSoldier", "GammaSoldier", "GammaSoldier" },
								{ "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
								{ "GammaHeavy", "GammaSoldier", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
							},
						},
						{
							kind = "Goons",
							name = "ARMORY",
							level = 133,
							node = MEDIUM[2],
							rounds = {
								{ "GammaHeavy", "GammaSoldier", "RadiationTechnician" },
								{ "GammaHeavy", "GammaHeavy", "GammaSoldier", "RadiationTechnician" },
								{
									"GammaHeavy",
									"GammaHeavy",
									"GammaSoldier",
									"RadiationTechnician",
									"RadiationTechnician",
								},
							},
						},
						{
							kind = "Elite",
							name = "ROLLING THUNDER",
							level = 134,
							node = MEDIUM[3],
							rounds = {
								{ "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
								{ "GammaHeavy", "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
								{ "BBomb", "GammaSoldier", "RadiationTechnician" },
							},
						},
						{
							kind = "Goons",
							name = "RED ALERT",
							level = 135,
							node = MEDIUM[4],
							rounds = {
								{ "GammaHeavy", "GammaSoldier", "RadiationTechnician" },
								{ "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
								{ "GammaHeavy", "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
							},
						},
						{
							kind = "Boss",
							name = "SEEING RED",
							level = 137,
							node = MEDIUM[5],
							rounds = {
								{ "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
								{ "GammaHeavy", "GammaHeavy", "GammaSoldier", "GammaSoldier", "RadiationTechnician" },
								{ "RedAngryHero" },
							},
						},
					},
				},
				-- Chapter 7.
				{
					number = 7,
					name = "SKROLL EMPIRE",
					background = "SkrollShip",
					playable = true,
					goons = { "EnhancedSkroll", "SkrollInfiltrator", "SkrollScientist" },
					stages = {
						{
							kind = "Goons",
							name = "AIRLOCK",
							level = 138,
							node = LONG[1],
							rounds = {
								{ "SkrollInfiltrator", "SkrollInfiltrator", "SkrollInfiltrator" },
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollInfiltrator", "SkrollScientist" },
								{
									"EnhancedSkroll",
									"SkrollInfiltrator",
									"SkrollInfiltrator",
									"SkrollInfiltrator",
									"SkrollScientist",
								},
							},
						},
						{
							kind = "Elite",
							name = "STONE AND FLAME",
							level = 139,
							node = LONG[2],
							rounds = {
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollInfiltrator", "SkrollScientist" },
								{
									"EnhancedSkroll",
									"EnhancedSkroll",
									"SkrollInfiltrator",
									"SkrollInfiltrator",
									"SkrollScientist",
								},
								{ "WonderSkrollLieutenant", "SkrollInfiltrator", "SkrollScientist" },
							},
						},
						{
							kind = "Goons",
							name = "GENE BANK",
							level = 140,
							node = LONG[3],
							rounds = {
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollScientist" },
								{ "EnhancedSkroll", "EnhancedSkroll", "SkrollInfiltrator", "SkrollScientist" },
								{
									"EnhancedSkroll",
									"EnhancedSkroll",
									"SkrollInfiltrator",
									"SkrollScientist",
									"SkrollScientist",
								},
							},
						},
						{
							kind = "Elite",
							name = "COLD RECEPTION",
							level = 141,
							node = LONG[4],
							rounds = {
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollInfiltrator", "SkrollScientist" },
								{
									"EnhancedSkroll",
									"EnhancedSkroll",
									"SkrollInfiltrator",
									"SkrollInfiltrator",
									"SkrollScientist",
								},
								{ "EnhancedSkroll", "SkrollScientist", "Bokpai" },
							},
						},
						{
							kind = "Goons",
							name = "THRONE DECK",
							level = 142,
							node = LONG[5],
							rounds = {
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollScientist" },
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollInfiltrator", "SkrollScientist" },
								{
									"EnhancedSkroll",
									"EnhancedSkroll",
									"SkrollInfiltrator",
									"SkrollInfiltrator",
									"SkrollScientist",
								},
							},
						},
						{
							kind = "Boss",
							name = "FOUR POWERS",
							level = 144,
							node = LONG[6],
							rounds = {
								{ "EnhancedSkroll", "SkrollInfiltrator", "SkrollInfiltrator", "SkrollScientist" },
								{
									"EnhancedSkroll",
									"EnhancedSkroll",
									"SkrollInfiltrator",
									"SkrollInfiltrator",
									"SkrollScientist",
								},
								{ "WonderSkroll" },
							},
						},
					},
				},
				-- Chapter 8.
				{
					number = 8,
					name = "TOMB OF CRISIS",
					background = "EvolutionTemple",
					playable = true,
					goons = { "CelestialEnhancedGuardian", "AncientMutantWarrior", "GeneticPriest" },
					stages = {
						{
							kind = "Goons",
							name = "TEMPLE GATE",
							level = 145,
							node = LONG[1],
							rounds = {
								{ "AncientMutantWarrior", "AncientMutantWarrior", "AncientMutantWarrior" },
								{
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
							},
						},
						{
							kind = "Elite",
							name = "STEEL WINGS",
							level = 146,
							node = LONG[2],
							rounds = {
								{
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{
									"CelestialEnhancedGuardian",
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{ "CelestialEnhancedGuardian", "GeneticPriest", "Arkangel" },
							},
						},
						{
							kind = "Goons",
							name = "HALL OF GENES",
							level = 147,
							node = LONG[3],
							rounds = {
								{ "CelestialEnhancedGuardian", "AncientMutantWarrior", "GeneticPriest" },
								{
									"CelestialEnhancedGuardian",
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{
									"CelestialEnhancedGuardian",
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"GeneticPriest",
									"GeneticPriest",
								},
							},
						},
						{
							kind = "Elite",
							name = "ELDER MIND",
							level = 148,
							node = LONG[4],
							rounds = {
								{
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{
									"CelestialEnhancedGuardian",
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{ "CelestialEnhancedGuardian", "GeneticPriest", "Exudos" },
							},
						},
						{
							kind = "Goons",
							name = "INNER TOMB",
							level = 149,
							node = LONG[5],
							rounds = {
								{ "CelestialEnhancedGuardian", "AncientMutantWarrior", "GeneticPriest" },
								{
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{
									"CelestialEnhancedGuardian",
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
							},
						},
						{
							kind = "Boss",
							name = "THE FIRST MUTANT",
							level = 151,
							node = LONG[6],
							rounds = {
								{
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{
									"CelestialEnhancedGuardian",
									"CelestialEnhancedGuardian",
									"AncientMutantWarrior",
									"AncientMutantWarrior",
									"GeneticPriest",
								},
								{ "CrisisBoss" },
							},
						},
					},
				},
				-- Chapter 9.
				{
					number = 9,
					name = "KINGDOM BELOW",
					background = "MoloidKingdom",
					playable = true,
					goons = { "MoloidBrute", "MoloidWarrior", "MoloidShaman" },
					stages = {
						{
							kind = "Goons",
							name = "DEEP TUNNELS",
							level = 152,
							node = LONG[1],
							rounds = {
								{ "MoloidWarrior", "MoloidWarrior", "MoloidWarrior" },
								{ "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
							},
						},
						{
							kind = "Elite",
							name = "THE LOST KING",
							level = 153,
							node = LONG[2],
							rounds = {
								{ "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidShaman", "Tyran" },
							},
						},
						{
							kind = "Goons",
							name = "CRYSTAL CAVES",
							level = 154,
							node = LONG[3],
							rounds = {
								{ "MoloidBrute", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidBrute", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidBrute", "MoloidWarrior", "MoloidShaman", "MoloidShaman" },
							},
						},
						{
							kind = "Elite",
							name = "SOMETHING ELSE",
							level = 155,
							node = LONG[4],
							rounds = {
								{ "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "AberrantCro", "MoloidWarrior", "MoloidShaman" },
							},
						},
						{
							kind = "Goons",
							name = "BONE BRIDGE",
							level = 156,
							node = LONG[5],
							rounds = {
								{ "MoloidBrute", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
							},
						},
						{
							kind = "Boss",
							name = "RULER OF THE DEEP",
							level = 158,
							node = LONG[6],
							rounds = {
								{ "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoloidBrute", "MoloidBrute", "MoloidWarrior", "MoloidWarrior", "MoloidShaman" },
								{ "MoleGuyGaginto" },
							},
						},
					},
				},
				-- Chapter 10.
				{
					number = 10,
					name = "LORD OF TIME",
					background = "ChronalCitadel",
					playable = true,
					goons = { "ChronalGuardian", "ChronalSoldier", "ChronalTechnician" },
					stages = {
						{
							kind = "Goons",
							name = "SANDS OF TIME",
							level = 159,
							node = LONG[1],
							rounds = {
								{ "ChronalSoldier", "ChronalSoldier", "ChronalSoldier" },
								{ "ChronalGuardian", "ChronalSoldier", "ChronalSoldier", "ChronalTechnician" },
								{
									"ChronalGuardian",
									"ChronalSoldier",
									"ChronalSoldier",
									"ChronalSoldier",
									"ChronalTechnician",
								},
							},
						},
						{
							kind = "Elite",
							name = "THE PHARAOH",
							level = 160,
							node = LONG[2],
							rounds = {
								{ "ChronalGuardian", "ChronalSoldier", "ChronalSoldier", "ChronalTechnician" },
								{
									"ChronalGuardian",
									"ChronalGuardian",
									"ChronalSoldier",
									"ChronalSoldier",
									"ChronalTechnician",
								},
								{ "ChronalGuardian", "ChronalTechnician", "RamaTit" },
							},
						},
						{
							kind = "Goons",
							name = "BROKEN CLOCKS",
							level = 161,
							node = LONG[3],
							rounds = {
								{ "ChronalGuardian", "ChronalSoldier", "ChronalTechnician" },
								{ "ChronalGuardian", "ChronalGuardian", "ChronalSoldier", "ChronalTechnician" },
								{
									"ChronalGuardian",
									"ChronalGuardian",
									"ChronalSoldier",
									"ChronalTechnician",
									"ChronalTechnician",
								},
							},
						},
						{
							kind = "Elite",
							name = "RED LEGION",
							level = 162,
							node = LONG[4],
							rounds = {
								{ "ChronalGuardian", "ChronalSoldier", "ChronalSoldier", "ChronalTechnician" },
								{
									"ChronalGuardian",
									"ChronalGuardian",
									"ChronalSoldier",
									"ChronalSoldier",
									"ChronalTechnician",
								},
								{ "ChronalGuardian", "ChronalTechnician", "RedCenturi" },
							},
						},
						{
							kind = "Goons",
							name = "THE LAST SECOND",
							level = 163,
							node = LONG[5],
							rounds = {
								{ "ChronalGuardian", "ChronalSoldier", "ChronalTechnician" },
								{ "ChronalGuardian", "ChronalSoldier", "ChronalSoldier", "ChronalTechnician" },
								{
									"ChronalGuardian",
									"ChronalGuardian",
									"ChronalSoldier",
									"ChronalSoldier",
									"ChronalTechnician",
								},
							},
						},
						{
							kind = "Boss",
							name = "CONQUEROR",
							level = 165,
							node = LONG[6],
							rounds = {
								{ "ChronalGuardian", "ChronalSoldier", "ChronalSoldier", "ChronalTechnician" },
								{
									"ChronalGuardian",
									"ChronalGuardian",
									"ChronalSoldier",
									"ChronalSoldier",
									"ChronalTechnician",
								},
								{ "ConquerorBoss" },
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

-- How a stage is named on the screen: "1-3" (chapter and stage) in act 1, "2-1-3" (its act first)
-- in the acts after it.
function StoryDefinitions.label(key: string): string
	local act, chapter, stage = StoryDefinitions.numbers(key)
	return if act > 1 then `{act}-{chapter}-{stage}` else `{chapter}-{stage}`
end

-- The map a stage is fought on (SpriteSheets.backgrounds): its own, or else its chapter's.
function StoryDefinitions.background(chapter: Chapter, stage: Stage?): string?
	return if stage and stage.background then stage.background else chapter.background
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
