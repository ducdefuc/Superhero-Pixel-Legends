--!strict
-- O10 timings and reward budget in docs/ORIGIN_BALANCE.md.
local Config = {
	WINS_PER_DAY = 3,
	CRAFT = { Legendary = 15, Mythic = 60, Secret = 200 } :: { [string]: number },
	ORIGIN_BONUS = 1.25,
	-- Multipliers at BossScaling's 30k reference. Adjust the ten-hit volley
	-- and the two fights that let the squad sustain through more attacks.
	HP_SCALE = 30,
	ATTACK_BY_BOSS = {
		XuWenxu = 0.8,
		MisterWicked = 1.3,
		ElevatedEvolusionary = 1.15,
	} :: { [string]: number },
	TIERS = {
		{
			name = "Normal",
			power = 30000,
			attackScale = 105,
			level = 65,
			gems = 50,
			ore = 20,
			sigils = 1,
			first = 300,
			legendary = 0.24,
			mythic = 0,
			secret = 0,
		},
		{
			name = "Hard",
			power = 95000,
			attackScale = 105,
			level = 82,
			gems = 100,
			ore = 45,
			sigils = 2,
			first = 600,
			legendary = 0.30,
			mythic = 0.05,
			secret = 0,
		},
		{
			name = "Nightmare",
			power = 225000,
			-- Nightmare assumes upgraded gear and its defensive passives.
			attackScale = 135,
			level = 94,
			gems = 150,
			ore = 90,
			sigils = 3,
			first = 1000,
			legendary = 0.36,
			mythic = 0.10,
			secret = 0.015,
		},
	},
}
return Config
