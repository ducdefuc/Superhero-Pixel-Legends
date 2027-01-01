--!strict
-- What the game tells Roblox's analytics besides the fights (docs/ANALYTICS.md): the funnels' steps, the windows the
-- client reports, and the bands numbers are sorted into. Roblox matches a funnel's steps by their number: add new ones
-- at the end, and never renumber or reuse one that has been published. Its limits: 9 named funnels, 100 event names, 3
-- custom fields an event with 8,000 combinations of their values together, 20 kinds of gem changes.

local AnalyticsConfig = {
	-- Prints every event to the Output in a Studio playtest. Roblox takes none from Studio, so this is how to see them.
	STUDIO_PRINT = false,

	-- The one-time funnel of a player's first minutes (the Onboarding page), in order.
	FIRST_STEPS = {
		"Joined",
		-- The loading screen is gone.
		"Game Shown",
		"Lets Go",
		"Recruited",
		-- The reveal of the ten is over.
		"Choosing Team",
		"Team Chosen",
		-- Dr Demise's entrance is over, or was tapped away.
		"Boss Fight",
		"Ultimate Ready",
		"Boss Beaten",
		"Gear On",
		"Wave 1",
		"Wave 3",
		"Wave 5",
		-- Story, Recruit or Infinite, after the first mission.
		"Next Step Chosen",
		"First Story Win",
	},

	-- The funnel InfiniteClimb: a new player's best wave.
	WAVES = { 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200, 300, 500 },

	-- The windows the client reports, by their frame's name in the overlay's Menu layer. One with pages has the page it
	-- shows as its attribute "Page", named in PAGES.
	WINDOWS = {
		Welcome = "Welcome",
		Heroes = "Heroes",
		HeroDetailView = "Hero Details",
		Upgrade = "Upgrades",
		Gear = "Gear",
		Emblems = "Emblems",
		Bag = "Bag",
		Pets = "Pets",
		Summon = "Recruit",
		PlayMenu = "Play Menu",
		ActSelect = "Story",
		StoryMenu = "Story",
		StoryResult = "Story Result",
		Raids = "Raids",
		OriginBossMenu = "Origin Boss",
		OriginBossResult = "Origin Boss Result",
		WorldBoss = "World Boss",
		BossRushMenu = "Celestial Rush",
		BossRushResult = "Celestial Rush Result",
		ArenaMenu = "Arena",
		ArenaResult = "Arena Result",
		DuelResult = "Duel Result",
		GuildMenu = "Guild",
		GuildBossResult = "Guild Boss Result",
		PlaytimeMenu = "Playtime Streak",
		PlayerCard = "Player Card",
		Trade = "Trade",
		ShopMenu = "Shop",
		MoreMenu = "More",
		RoutinesMenu = "Routines",
		NewYearMenu = "New Year",
	} :: { [string]: string },
	PAGES = {
		ShopMenu = {
			Event = "Shop Limited",
			Infinity = "Shop Infinity Gems",
			Passes = "Shop Passes",
			Skins = "Shop Skins",
			Vip = "Shop VIP",
		},
		MoreMenu = {
			Hub = "More",
			Rewards = "Rewards",
			Codes = "Codes",
			Settings = "Settings",
			Leaderboard = "Leaderboard",
			Auction = "Auction House",
			Guild = "Guild",
		},
		RoutinesMenu = { Routines = "Routines", Pass = "Hero Pass" },
		NewYearMenu = { Fireworks = "New Year Fireworks", Skins = "New Year Skins", Hero = "New Year Hero" },
	} :: { [string]: { [string]: string } },
	-- The first mission's own screens (Client/Tutorial/FirstMission), by the name of what is in its ScreenGui.
	MISSION = {
		Pick = "First Mission Team",
		Boss = "First Mission Boss",
		Gear = "First Mission Gear",
		Ready = "First Mission Next Step",
	} :: { [string]: string },
	-- The recruit's reveal, and the event boss's film a returning player sees on joining.
	REVEAL = "Recruit Reveal",
	FILM = "Event Film",
	-- No window is open.
	BATTLE = "Battle",

	-- Where a visit ended before the client reported anything.
	LOADING = "Loading Screen",
	-- Between two fights with nothing open: a result, a pause, or no team yet.
	IDLE = "Between Fights",

	-- The screen's name begins with this: a visit to the shop goes on from one of its tabs to the next.
	SHOP = "Shop ",
	STORY = "Story",

	-- Without a touch, click or key for this many seconds a player's hands are off: the battle runs without them.
	HANDS_OFF_AFTER = 120,
	HANDS_ON = "Hands On",
	HANDS_OFF = "Hands Off",

	-- The funnel ModeHabit: a player and one mode (Server/Analytics/ModeHabits). Days don't have to be in a row.
	HABIT = { "Tried", "Played Again", "Played on 2 Days", "Played on 3 Days", "Played on 7 Days" },
	NEW_PLAYER = "New Player",
	OLDER_PLAYER = "Older Player",
	-- The funnel ModeStay: a new player back in the game, by what they played on their first day.
	STAY = { "Played on Day 1", "Came Back", "Back After a Week" },
	EVERYONE = "All New Players",
	-- How many fights a sitting had, up to this many (not counting it), and how its last one ended.
	FIGHTS = {
		{ 2, "1 Fight" },
		{ 4, "2 to 3 Fights" },
		{ 11, "4 to 10 Fights" },
	} :: { { any } },
	MOST_FIGHTS = "Over 10 Fights",
	WAVES_ON = "Waves",
	QUIT = "Quit",
	NO_FIGHT = "No Result",
	-- Modes a fight doesn't lose in: the boss takes the damage, and a rush may have been cashed out.
	NO_LOSS = { ["World Boss"] = true, ["Guild Boss"] = true, ["Boss Rush"] = true } :: { [string]: boolean },
	-- What came after a mode, besides another one.
	LEFT = "Left the Game",
	REJOIN = "Idle Rejoin",

	-- A lost or won fight counts for a visit that ends within this many seconds.
	RESULT_FOR = 60,

	-- The share of the first screen's pictures that were there as the loading screen lifted, up to this much.
	PICTURES = {
		{ 0.25, "Under a Quarter" },
		{ 0.5, "Under Half" },
		{ 0.75, "Over Half" },
		{ 1, "Over Three Quarters" },
	} :: { { any } },
	ALL_PICTURES = "All Pictures In",

	-- A visit's length, up to this many minutes.
	LENGTHS = {
		{ 1, "Under 1 min" },
		{ 3, "1 to 3 min" },
		{ 5, "3 to 5 min" },
		{ 10, "5 to 10 min" },
		{ 30, "10 to 30 min" },
		{ 120, "30 to 120 min" },
	} :: { { any } },
	LONGEST = "Over 120 min",

	-- A team's power against the one the fight is made for, up to this share of it.
	POWERS = {
		{ 0.5, "Under 50 percent" },
		{ 0.8, "50 to 80 percent" },
		{ 1.2, "80 to 120 percent" },
		{ 2, "120 to 200 percent" },
	} :: { { any } },
	STRONGEST = "Over 200 percent",

	-- Each place gems come from or go to (GemFlow.note), by the kind it's shown under.
	FLOWS = {
		Infinite = "Battles",
		Story = "Battles",
		Raids = "Battles",
		["Celestial Rush"] = "Battles",
		["Origin Boss"] = "Battles",
		["World Boss"] = "Battles",
		["Secret Boss"] = "Battles",
		["First Mission"] = "Rewards",
		["Wave Milestones"] = "Rewards",
		["Offline Reward"] = "Offline",
		Bond = "Rewards",
		Rewards = "Rewards",
		Arena = "Rewards",
		["Guild Prizes"] = "Rewards",
		Event = "Rewards",
		VIP = "Rewards",
		["Gear Sold"] = "Sales",
		["Pets Sold"] = "Sales",
		["Maxed Heroes"] = "Sales",
		["Auction House"] = "Auction House",
		Ascension = "Upgrades",
		["Power Up"] = "Upgrades",
		["Guild Founded"] = "Guild",
		["Guild Boost"] = "Guild",
		Revive = "Extras",
		BeatFloor = "Extras",
		Purchase = "Purchases",
		Admin = "Admin",
	} :: { [string]: string },
	-- A recruit's place is this and its tier's name.
	RECRUIT = "Recruit",
	OTHER = "Other",
}

-- Every name a client may report.
local screens: { [string]: boolean } = {
	[AnalyticsConfig.REVEAL] = true,
	[AnalyticsConfig.FILM] = true,
	[AnalyticsConfig.BATTLE] = true,
}
for _, name in AnalyticsConfig.WINDOWS do
	screens[name] = true
end
for _, pages in AnalyticsConfig.PAGES do
	for _, name in pages do
		screens[name] = true
	end
end
for _, name in AnalyticsConfig.MISSION do
	screens[name] = true
end

local function band(value: number, bands: { { any } }, last: string): string
	for _, each in bands do
		if value < each[1] then
			return each[2]
		end
	end
	return last
end

-- A screen's name a client sent, or nil if there's no such screen.
function AnalyticsConfig.screen(value: unknown): string?
	return if typeof(value) == "string" and screens[value] then value else nil
end

-- A window's screen: its page's name while it shows one.
function AnalyticsConfig.screenOf(window: string, page: unknown): string?
	local pages = AnalyticsConfig.PAGES[window]
	return if pages and typeof(page) == "string" and pages[page] then pages[page] else AnalyticsConfig.WINDOWS[window]
end

function AnalyticsConfig.picturesIn(share: number): string
	return band(share, AnalyticsConfig.PICTURES, AnalyticsConfig.ALL_PICTURES)
end

function AnalyticsConfig.length(seconds: number): string
	return band(seconds / 60, AnalyticsConfig.LENGTHS, AnalyticsConfig.LONGEST)
end

-- How a team of `power` compares with the power its fight is made for.
function AnalyticsConfig.match(power: number, needed: number): string
	return band(if needed > 0 then power / needed else 1, AnalyticsConfig.POWERS, AnalyticsConfig.STRONGEST)
end

function AnalyticsConfig.fights(count: number): string
	return band(count, AnalyticsConfig.FIGHTS, AnalyticsConfig.MOST_FIGHTS)
end

-- How a fight in `mode` ended.
function AnalyticsConfig.result(mode: string, won: boolean): string
	return if won then "Won" elseif AnalyticsConfig.NO_LOSS[mode] then "Finished" else "Lost"
end

-- The kind a gem change at `place` is shown under.
function AnalyticsConfig.flow(place: string): string
	if string.sub(place, 1, #AnalyticsConfig.RECRUIT) == AnalyticsConfig.RECRUIT then
		return AnalyticsConfig.RECRUIT
	end
	return AnalyticsConfig.FLOWS[place] or AnalyticsConfig.OTHER
end

return AnalyticsConfig
