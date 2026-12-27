--!strict
-- The arena's weekly rules (docs/ARENA.md): each week of a season changes one thing for some heroes on both
-- teams. The server's fight applies it as a team is set up (BattleSim.duel's rules), the arena's screen says
-- it. Seasons take turns with the two sets of four, so every origin has its week.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)

export type Rule = BattleTypes.WeekRule

local ArenaWeeks = {}

local SETS: { { Rule } } = {
	{
		{
			id = "MutantSurge",
			name = "MUTANT SURGE",
			text = "MUTANT heroes charge their ultimates 40% faster.",
			origin = "Mutant",
			energy = 0.4,
		},
		{
			id = "TeamSpirit",
			name = "TEAM SPIRIT",
			text = "Heroes in a TEAM-UP deal 20% more damage.",
			teamUps = true,
			damage = 0.2,
		},
		{
			id = "IronWalls",
			name = "IRON WALLS",
			text = "TECH heroes start with a Shield of 25% of their health.",
			origin = "Tech",
			shield = 0.25,
		},
		{
			id = "FieldMedics",
			name = "FIELD MEDICS",
			text = "Healing and Shields are 40% stronger on a team with a SUPPORT.",
			teamWith = "Support",
			healing = 0.4,
		},
	},
	{
		{
			id = "GammaWeek",
			name = "GAMMA WEEK",
			text = "SCIENCE heroes have 20% more health.",
			origin = "Science",
			maxHp = 0.2,
		},
		{
			id = "StreetRules",
			name = "STREET RULES",
			text = "SKILL heroes crit 20% more often.",
			origin = "Skill",
			critChance = 0.2,
		},
		{
			id = "MysticNight",
			name = "MYSTIC NIGHT",
			text = "MYSTIC heroes' ultimates do 25% more damage.",
			origin = "Mystic",
			special = 0.25,
		},
		{
			id = "CosmicRays",
			name = "COSMIC RAYS",
			text = "COSMIC heroes heal 12% of the damage they deal.",
			origin = "Cosmic",
			lifesteal = 0.12,
		},
	},
}

ArenaWeeks.byId = {} :: { [string]: Rule }
for _, set in SETS do
	for _, rule in set do
		ArenaWeeks.byId[rule.id] = rule
	end
end

-- The rule of a season's week (1 to 4). Test seasons, which count down from -1, go through them the same way.
function ArenaWeeks.rule(season: number, week: number): Rule
	local set = SETS[(math.abs(season) - 1) % #SETS + 1]
	return set[(week - 1) % #set + 1]
end

return ArenaWeeks
