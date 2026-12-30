--!strict
-- ROUTINES (docs/ROUTINES.md; owner, 2026-12-30): a day's path through every mode, done in order. The step in front of the
-- player is the only one that counts, and finishing it opens the next. The last one pays the day's gems, and two extra
-- steps after it (the guild's boss and the World Boss) pay more. It starts over at 00:00 UTC, beside the daily and weekly
-- quests, which stay. The steps, their goals and the gems are the owner's; `early`, `gift` and the pass's points
-- (HeroPassConfig.ROUTINE) are Claude's proposals.

-- Where GO leads (BattleView).
export type Place =
	"Story"
	| "Raids"
	| "Origin"
	| "Rush"
	| "Arena"
	| "Recruit"
	| "Hatch"
	| "Infinite"
	| "Guild"
	| "World"

export type Step = {
	-- The saves name the extra steps by it.
	id: string,
	place: Place,
	-- What counts for it: one of RewardsProgress.track's, which the quests don't have to know.
	stat: string,
	goal: number,
	-- What to do, and the mode's name.
	text: string,
	name: string,
	-- What the screen counts in, when it isn't one by one: seconds are shown as minutes.
	seconds: boolean?,
	-- Its tries are limited (tickets, fights a day, hours), so the ones from before it came up count too.
	early: boolean?,
	-- Handed over as the step comes up.
	gift: { eggs: number }?,
	-- Only for those in a guild.
	guild: boolean?,
}

local RoutinesConfig = {
	-- For the whole path, and for each extra step after it: 150,000, 175,000 with one and 200,000 with both.
	GEMS = 150000,
	EXTRA_GEMS = 25000,

	-- In order. A fight counts when it's over, won or lost; leaving one doesn't, nor does a skipped stage.
	STEPS = {
		{
			id = "Story",
			place = "Story",
			stat = "storyPlays",
			goal = 10,
			text = "PLAY 10 STORY STAGES",
			name = "STORY",
		},
		{ id = "Raids", place = "Raids", stat = "raidPlays", goal = 10, text = "PLAY 10 RAID BATTLES", name = "RAIDS" },
		{
			id = "Origin",
			place = "Origin",
			stat = "originPlays",
			goal = 6,
			text = "PLAY 6 ORIGIN BATTLES",
			name = "ORIGIN BOSS",
		},
		{
			id = "Rush",
			place = "Rush",
			stat = "rushPlays",
			goal = 1,
			text = "ATTEMPT THE CELESTIAL RUSH",
			name = "CELESTIAL RUSH",
			-- Clearing it or cashing out closes it for the rest of the day.
			early = true,
		},
		{
			id = "Arena",
			place = "Arena",
			stat = "arenaPlays",
			goal = 5,
			text = "FIGHT 5 ARENA BATTLES",
			name = "ARENA",
			early = true,
		},
		{
			id = "Recruit",
			place = "Recruit",
			stat = "summons",
			goal = 50,
			text = "RECRUIT 50 HEROES",
			name = "RECRUIT",
		},
		{
			id = "Hatch",
			place = "Hatch",
			stat = "hatches",
			goal = 10,
			text = "OPEN 10 PET EGGS",
			name = "PETS",
			-- Infinite drops about 12 an hour, so without these the path would stop here on most days.
			gift = { eggs = 10 },
		},
		{
			id = "Infinite",
			place = "Infinite",
			stat = "infiniteSeconds",
			goal = 20 * 60,
			text = "PLAY 20 MINUTES OF INFINITE",
			name = "INFINITE",
			seconds = true,
		},
	} :: { Step },

	-- After the path, in any order.
	EXTRAS = {
		{
			id = "Guild",
			place = "Guild",
			stat = "guildPlays",
			goal = 3,
			text = "FIGHT 3 GUILD BOSSES",
			name = "GUILD BOSS",
			early = true,
			guild = true,
		},
		{
			id = "World",
			place = "World",
			stat = "worldPlays",
			goal = 10,
			text = "FIGHT 10 WORLD BOSS BATTLES",
			name = "WORLD BOSS",
			early = true,
		},
	} :: { Step },

	-- The reminder beside the button: how long it stays, and the seconds between two while the day's path isn't done.
	REMIND_TIME = 7,
	REMIND_EVERY = 8 * 60,
}

return RoutinesConfig
