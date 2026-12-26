--!strict
-- FirstMission and the legacy tutorial share a one-time reward and SaveData.tutorial.

local TutorialConfig = {
	-- Paid once, on clearing the first Infinite boss or finishing the legacy tutorial.
	REWARD_GEMS = 5000,

	-- Saves from before the tutorial, and new ones until their free recruits, have "".
	NONE = "",
	-- The first mission checkpoints. Pending is reserved for the previous tips.
	PICK = "Pick",
	BOSS = "Boss",
	GEAR = "Gear",
	GOAL = "Goal",
	-- Wave 5 is won and paid: the player is shown where to go next.
	READY = "Ready",
	BOSS_HERO = "DrDemice",
	BOSS_MAP = "RaidDrDemiseMap",
	BOSS_HP_PER_TEAM_ATTACK = 9,
	BOSS_ATTACK_SCALE = 0.1,
	-- The starter gear, both pieces on one hero.
	WEAPON = "ReinforcedCrowbar",
	ARMOR = "VigilanteVest",
	QUALITY = 0.5,
	WAVE = 5,
	-- He can't drop under this share of his HP until the first ultimate.
	BOSS_HOLD = 0.4,
	-- Seconds of fighting before he throws the team back and one hero's card lights up (sooner if he
	-- is down to BOSS_HOLD). The fight
	-- stands still from then until the tap, or AUTO_AFTER seconds, when the hero casts anyway.
	PROMPT_AT = 6,
	-- At most this much longer, for heroes out attacking to get back to their places first.
	SETTLE = 2,
	AUTO_AFTER = 10,
	-- The energy the other three start with, so their ultimates come after the first.
	OTHERS_ENERGY = 40,
	-- The entrance film's length (Client/Tutorial/OpeningFilm). The fight starts when the client says
	-- it's over or skipped, or by itself after ENTRANCE_MAX seconds.
	INTRO = 6.4,
	ENTRANCE_MAX = 45,
	-- Infinite waits this long at most for the gear to go on (Client/Tutorial/GearScene).
	GEAR_MAX = 6,
	PENDING = "Pending",
	-- Finished or skipped, and paid.
	DONE = "Done",
}

function TutorialConfig.mission(state: string): string?
	if
		state == TutorialConfig.PICK
		or state == TutorialConfig.BOSS
		or state == TutorialConfig.GEAR
		or state == TutorialConfig.GOAL
		or state == TutorialConfig.READY
	then
		return state
	end
	return nil
end

return TutorialConfig
