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
	-- On Nightmare only, on top of ATTACK_BY_BOSS (owner, 2026-12-22): a boss only lets in heroes of his
	-- own origin, and at 750k these four beat nearly every maxed Mythic squad of theirs.
	NIGHTMARE_ATTACK = {
		XuWenxu = 0.7,
		Odin = 0.6,
		MisterWicked = 0.7,
		ElevatedEvolusionary = 0.7,
	} :: { [string]: number },
	-- One roll per win. The Legendary chance is split evenly across three pieces. Powers approved by the
	-- owner 2026-12-22 (docs/CONTENT_REBALANCE.md, CB5; were 30k, 95k and 225k); `level` is only shown.
	TIERS = {
		{
			name = "Easy",
			power = 60000,
			attackScale = 105,
			level = 75,
			gems = 50,
			-- Ore cut on 2026-12-16 with Story's (x0.5, x0.4, x0.3 by tier: 20, 45, 90 before).
			ore = 10,
			first = 300,
			legendary = 0.15,
			mythic = 0.001,
			secret = 0.0002,
		},
		{
			name = "Hard",
			power = 250000,
			attackScale = 105,
			level = 95,
			gems = 100,
			ore = 18,
			first = 600,
			legendary = 0.33,
			mythic = 0.003,
			secret = 0.0005,
		},
		{
			name = "Nightmare",
			power = 750000,
			-- Nightmare assumes upgraded gear and its defensive passives.
			attackScale = 135,
			level = 111,
			gems = 150,
			ore = 27,
			first = 1000,
			legendary = 0.48,
			mythic = 0.01,
			secret = 0.002,
		},
	},
}
return Config
