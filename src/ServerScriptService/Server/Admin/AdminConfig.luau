--!strict
-- Who may use admin mode (AdminService) and what its throwaway save gets. Kept on the server: the
-- client is only told whether its player may use it.

local AdminConfig = {
	-- Roblox user ids that get the ADMIN button in the live game (owner, 2026-12-10). In Studio
	-- every player gets it, as Studio's playtests are only the developers'.
	USER_IDS = {
		[1357751905] = true,
		-- JoyousColumpus, the co-owner (owner, 2026-12-25).
		[243799076] = true,
	} :: { [number]: boolean },

	-- What admin mode's save holds, and what MAX ALL fills it back up to: enough to summon, hatch
	-- and level as much as a test needs.
	GEMS = 10000000,
	EGGS = 10000,
	EMBLEM_TOKENS = 100000,
	LUCKY_RECRUITS = 100,
	ARENA_TICKETS = 20,
	-- The limited event's (Events/DoomTokens): the skin and some crystals.
	DOOM_TOKENS = 100000,
	-- Ore, and each crafting material (GearMaterials), for Heroes > UPGRADE > GEAR.
	ORE = 1000000,
	MATERIALS = 100000,
	SCROLLS = { small = 10000, medium = 10000, large = 10000 },
	-- Boss Rush's CELESTIAL SEEDS, to test crafting the Divine pieces.
	SEEDS = 50,

	-- The highest wave the wave jump goes to.
	MAX_WAVE = 9999,
}

return AdminConfig
