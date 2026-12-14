--!strict
-- O4 starting values. Balance pass in O10.
local Config = {
	WINS_PER_DAY = 3,
	CRAFT = { Legendary = 15, Mythic = 60, Secret = 200 } :: { [string]: number },
	ORIGIN_BONUS = 1.25,
	TIERS = {
		{
			name = "Normal",
			power = 30000,
			level = 65,
			gems = 50,
			ore = 20,
			sigils = 1,
			first = 300,
			legendary = 0.20,
			mythic = 0,
			secret = 0,
		},
		{
			name = "Hard",
			power = 100000,
			level = 82,
			gems = 100,
			ore = 40,
			sigils = 2,
			first = 600,
			legendary = 0.30,
			mythic = 0.04,
			secret = 0,
		},
		{
			name = "Nightmare",
			power = 250000,
			level = 95,
			gems = 150,
			ore = 80,
			sigils = 3,
			first = 1000,
			legendary = 0.35,
			mythic = 0.08,
			secret = 0.01,
		},
	},
}
return Config
