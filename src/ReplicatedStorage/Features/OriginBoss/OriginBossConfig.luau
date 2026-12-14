--!strict
-- O10 fight balance and the hourly event rewards in docs/ORIGIN_BOSS.md.
local Config = {
	HOUR_SECONDS = 3600,
	WINS_PER_HOUR = 1,
	ORIGIN_BONUS = 1.25,
	-- Multipliers at BossScaling's 30k reference. Adjust the ten-hit volley
	-- and the two fights that let the squad sustain through more attacks.
	HP_SCALE = 30,
	ATTACK_BY_BOSS = {
		XuWenxu = 0.8,
		MisterWicked = 1.3,
		ElevatedEvolusionary = 1.15,
	} :: { [string]: number },
	-- One roll per win. The Legendary chance is split evenly across three pieces.
	TIERS = {
		{
			name = "Easy",
			power = 30000,
			attackScale = 105,
			level = 65,
			gems = 50,
			ore = 20,
			first = 300,
			legendary = 0.15,
			mythic = 0.00025,
			secret = 0.0001,
		},
		{
			name = "Hard",
			power = 95000,
			attackScale = 105,
			level = 82,
			gems = 100,
			ore = 45,
			first = 600,
			legendary = 0.33,
			mythic = 0.001,
			secret = 0.00025,
		},
		{
			name = "Nightmare",
			power = 225000,
			-- Nightmare assumes upgraded gear and its defensive passives.
			attackScale = 135,
			level = 94,
			gems = 150,
			ore = 90,
			first = 1000,
			legendary = 0.50,
			mythic = 0.01,
			secret = 0.001,
		},
	},
}
return Config
