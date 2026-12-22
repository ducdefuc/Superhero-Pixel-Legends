--!strict
-- The first-time tutorial (Client/Tutorial/Tutorial): what finishing it pays, and the states it has
-- in the save (SaveData.tutorial).

local TutorialConfig = {
	-- Gems for finishing it, once per save (owner, 2026-12-22): 50 normal recruits.
	REWARD_GEMS = 5000,

	-- Saves from before the tutorial, and new ones until their free recruits, have "".
	NONE = "",
	-- The free recruits were given, and the tips and the reward are still to come. A player who leaves
	-- in the middle gets the tips again when they come back.
	PENDING = "Pending",
	-- Finished or skipped, and paid.
	DONE = "Done",
}

return TutorialConfig
