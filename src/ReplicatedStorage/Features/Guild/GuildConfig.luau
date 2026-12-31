--!strict
-- The guilds' numbers (docs/GUILDS.md). The owner's (2026-12-30): founding costs 5,000 gems, 30 places that upgrades
-- take to 50, four guild bosses that take turns, 7 days each, the pass's last tier (Dark Bolt for free, a huge jump from
-- tier 29) and the bag's odds.
-- Everything else is Claude's proposal.

-- What a reward or a shop item gives: any of these, missing means none. `skin` and `hero` arrive as sealed copies,
-- and wait in the save while their art isn't in the game (GuildProgress).
export type Prize = {
	tokens: number?,
	gems: number?,
	ore: number?,
	eggs: number?,
	mythicTokens: number?,
	luckyRecruits: number?,
	emblemTokens: number?,
	largeScrolls: number?,
	-- The season's loot bags (SEASONS, BAGS).
	bags: number?,
	-- For each hero who was on the patrol.
	heroXp: number?,
	skin: string?,
	hero: string?,
}

-- Boss tickets for Robux: a developer product (0: not on sale yet).
export type TicketPack = { id: string, tickets: number, price: number, productId: number, tag: string? }

export type Role = "Leader" | "Officer" | "Member"
export type Join = "Open" | "Request" | "Closed"

-- A daily mission of one member. `stat`: what GuildProgress.track counts ("signal" and "guildFights" are its own).
export type Daily = { id: string, stat: string, goal: number, text: string, valor: number, prize: Prize }

-- A weekly mission the whole guild fills. `each` times the guild's size (WEEKLY_LEAST at least) is the goal.
export type Weekly = { id: string, stat: string, each: number, text: string }

-- A perk the leader and officers buy with the guild's points, one a rank. `step` is what each rank adds: a share, or
-- places and fights.
export type Perk = { id: string, name: string, branch: "GUILD" | "GEAR" | "BOSS", most: number, step: number }

-- CITY PATROL (GuildPatrols): one length of patrol. Its loot is for a crew that has everything the place asks for.
export type PatrolKind = {
	hours: number,
	heroes: number,
	-- Only for players with the VIP pass, beside the patrols everyone can have out.
	vip: boolean?,
	-- What the place asks for; which class or origin changes by the week.
	wants: { { kind: "Role" | "Origin" | "Level", count: number } },
	tokens: number,
	gems: number,
	heroXp: number,
	valor: number,
}

-- A place in the city, and what it has more of than the others. Its id stays: patrols in saves name it.
export type Place = {
	id: string,
	name: string,
	trouble: string,
	goods: "ore" | "tokens" | "eggs" | "emblemTokens" | "largeScrolls",
}

export type Boost = { id: string, name: string, share: number }

-- Something in the token shop, `limit` times a season, or a week with `weekly`. `random`: what it gives is rolled, and
-- ELITE sells tokens for Robux, so it isn't sold where paid random items are restricted (ShopService.restricted).
export type Item = {
	id: string,
	name: string,
	about: string,
	prize: Prize,
	cost: number,
	weekly: boolean,
	limit: number,
	random: boolean?,
}

-- `skinGrow`: how much bigger the skin's picture is drawn beside the hero's, so both look as tall.
export type Season = { name: string, hero: string, skin: string, bag: string, skinGrow: number? }

-- One of the things a bag can hold: `weight` chances in BAG_WHOLE, and what it is, just one of the others.
export type Drop = {
	weight: number,
	hero: string?,
	gear: string?,
	mythicTokens: number?,
	emblemTokens: number?,
	ore: number?,
}

-- A loot bag only guilds give.
export type Bag = { id: string, name: string, drops: { Drop } }

-- What a guild gets in the guild race: the places down to `to`, or the first `share` percent of all guilds in it.
export type RacePrize = { name: string, to: number?, share: number?, prize: Prize }

local DAY = 24 * 60 * 60
local WEEK = 7 * DAY

local GuildConfig = {
	-- When season 1 started, in seconds (os.time): the Monday, 00:00 UTC, of the week the guilds were published in. Not
	-- set here (owner, 2026-12-30: "Make everything open as soon as i publish"): the first live server that runs them
	-- keeps it in SEASON_STORE for good (GuildStore.seasonOne), and every server and screen sets it here from there. Until
	-- a server has read it, the guild boss and the pass say OPENS SOON on it.
	SEASON_ONE = nil :: number?,
	-- A Monday every week counts from, and the test seasons.
	FIRST_MONDAY = 1798416000,
	DAY = DAY,
	WEEK = WEEK,
	-- Season 1 has these too, after the rest of the week it opened in: nobody gets less than four whole weeks.
	SEASON_WEEKS = 4,

	-- Each season's name and the last tier's two rewards, by their ids in HeroDefinitions (the free row) and
	-- SkinDefinitions (ELITE's). One that isn't there yet is a placeholder: a dark shape on the screens, and the reward
	-- waits.
	SEASONS = {
		{
			name = "THE SILENT KING",
			hero = "DarkBolt",
			skin = "DarkBoltSecret",
			bag = "SilentKingsBag",
			skinGrow = 1.15,
		},
	} :: { Season },

	-- The bags (GuildBag). The odds are the owner's (2026-12-30), exactly; the pieces are docs/GEAR_PLAN.md's. A bag's id
	-- stays: saves count them by it.
	BAG_WHOLE = 10000,
	BAGS = {
		{
			id = "SilentKingsBag",
			name = "Silent King's Bag",
			drops = {
				{ weight = 5, hero = "DarkBolt" },
				{ weight = 30, gear = "TheLastWord" },
				{ weight = 300, gear = "Shoutbreaker" },
				{ weight = 300, gear = "VowOfSilence" },
				{ weight = 300, gear = "TheUnspoken" },
				{ weight = 800, mythicTokens = 1 },
				{ weight = 1000, gear = "KingsTuningFork" },
				{ weight = 1000, gear = "SoundproofPlate" },
				{ weight = 1000, gear = "RoyalEarpiece" },
				{ weight = 2000, emblemTokens = 100 },
				{ weight = 3265, ore = 2000 },
			},
		},
	} :: { Bag },
	-- The most bags opened at once.
	BAG_OPEN_MOST = 10,

	-- Founding and the banner.
	FOUND_COST = 5000,
	NAME_LEAST = 3,
	NAME_MOST = 18,
	-- Seconds between two tries at a name (Roblox: one text a player a minute).
	NAME_GAP = 60,

	-- Members. PERKS' Room takes the places from SLOTS to SLOTS_MOST.
	SLOTS = 30,
	SLOTS_MOST = 50,
	OFFICERS = 5,
	-- Requests a guild keeps, and guilds a player can ask at once.
	REQUESTS = 20,
	ASKED = 5,
	-- Seconds a request lasts, and an invitation.
	REQUEST_LASTS = 7 * DAY,
	INVITE_LASTS = DAY,
	-- Seconds before the same player can be invited again.
	INVITE_GAP = 60,
	-- Seconds before someone who left by themselves can join again (founding is always open).
	REJOIN = 12 * 60 * 60,
	-- Members seen this many seconds ago are online: a server tells of its players about once a minute.
	ONLINE = 3 * 60,
	-- A leader away this long hands the guild to its highest-ranked member who was here last.
	LEADER_AWAY = 21 * DAY,
	-- The least power a guild can ask for, to pick from.
	POWER_STEPS = { 0, 5000, 10000, 25000, 50000, 100000, 250000, 500000 },
	LOG = 30,

	-- Levels. VALOR fills the guild's level and the member's own pass at once: level n takes LEVEL_STEP times n.
	LEVEL_STEP = 400,
	LEVEL_MOST = 28,
	-- Claimed once by each player ever, whichever guild they're in, and only once they gave this guild MILESTONE_VALOR
	-- themselves: moving to a big guild for a day doesn't pay.
	MILESTONE_VALOR = 200,
	MILESTONES = {
		{ level = 2, prize = { gems = 5000 } },
		{ level = 3, prize = { gems = 7500, tokens = 20 } },
		{ level = 5, prize = { gems = 10000, bags = 1 } },
		{ level = 8, prize = { gems = 15000, tokens = 50 } },
		{ level = 10, prize = { gems = 20000, bags = 2 } },
		{ level = 15, prize = { gems = 30000, luckyRecruits = 2 } },
		{ level = 20, prize = { gems = 40000, bags = 3 } },
		{ level = 25, prize = { gems = 50000, mythicTokens = 5 } },
		{ level = 28, prize = { gems = 60000, bags = 5 } },
	} :: { { level: number, prize: Prize } },

	-- The day's own missions, 00:00 UTC to the next. The boss one only shows while the boss is open.
	DAILY = {
		{
			id = "Signal",
			stat = "signal",
			goal = 1,
			text = "LIGHT THE SIGNAL",
			valor = 20,
			prize = { tokens = 10, gems = 1000 },
		},
		{
			id = "Boss",
			stat = "guildFights",
			goal = 2,
			text = "FIGHT THE BOSS TWICE",
			valor = 30,
			prize = { tokens = 15, gems = 1500 },
		},
		{
			id = "Story",
			stat = "storyWins",
			goal = 5,
			text = "WIN 5 STORY STAGES",
			valor = 25,
			prize = { tokens = 10, gems = 1500 },
		},
		{
			id = "Enemies",
			stat = "enemies",
			goal = 250,
			text = "DEFEAT 250 ENEMIES",
			valor = 25,
			prize = { tokens = 10, gems = 1500 },
		},
	} :: { Daily },

	-- The week's, Monday 00:00 UTC to the next. A member claims one it filled once their own part is WEEKLY_PART of
	-- one member's share.
	WEEKLY = {
		{ id = "Enemies", stat = "enemies", each = 1200, text = "DEFEAT ENEMIES" },
		{ id = "Waves", stat = "waves", each = 150, text = "CLEAR INFINITE WAVES" },
		{ id = "Story", stat = "storyWins", each = 12, text = "WIN STORY STAGES" },
		{ id = "Ultimates", stat = "ultimates", each = 90, text = "FIRE ULTIMATES" },
	} :: { Weekly },
	WEEKLY_LEAST = 5,
	WEEKLY_PART = 0.25,
	WEEKLY_VALOR = 50,
	WEEKLY_PRIZE = { tokens = 25, gems = 5000 } :: Prize,

	-- A guild gets a point each level after the first: 27 in all, which is what these cost together. Two a branch, in
	-- the order the lab shows them (owner, 2026-12-30: no TRAINING HALL, "so it evens out").
	PERKS = {
		{ id = "Room", name = "MORE ROOM", branch = "GUILD", most = 5, step = 4 },
		{ id = "Gems", name = "GEM RUSH", branch = "GUILD", most = 5, step = 0.02 },
		{ id = "Ore", name = "ORE FINDER", branch = "GEAR", most = 5, step = 0.03 },
		{ id = "Drops", name = "SCAVENGER", branch = "GEAR", most = 5, step = 0.02 },
		{ id = "BossDamage", name = "BOSS BREAKER", branch = "BOSS", most = 5, step = 0.05 },
		{ id = "Fights", name = "EXTRA FIGHT", branch = "BOSS", most = 2, step = 1 },
	} :: { Perk },

	-- The reactor: any member pays BOOST_COST gems for BOOST_SECONDS more of a boost for the whole guild.
	BOOSTS = {
		{ id = "HeroXp", name = "HERO XP", share = 0.25 },
		{ id = "Ore", name = "ORE", share = 0.25 },
		{ id = "Drops", name = "GEAR", share = 0.25 },
	} :: { Boost },
	BOOST_COST = 150000,
	BOOST_SECONDS = 15 * 60,
	BOOST_MOST = 24 * 60 * 60,

	-- The guild boss (docs/GUILDS.md, "The boss"): one shared HP. Every fall brings the boss back a level higher, and
	-- it starts over with the season. Its HP is in whole numbers a member's fight can dent: 1 to 5 million a fight is
	-- usual, the strongest teams deal hundreds.
	-- Who it is: one a week in this order, from a season's first Monday on (owner, 2026-12-30: "they stay for 7 days
	-- and rotate out"). Four of them fill a season of 4 weeks. The level and the HP left go on from one to the next.
	BOSSES = { "GrandgantoBoss", "ApilfiskBoss", "DwelleranBoss", "HydraBoss" },
	BOSS_HP = 10_000_000,
	BOSS_GROWTH = 1.4,
	-- Fights a day, before the Fights perk.
	FIGHTS = 3,
	-- More of them for Robux (owner, 2026-12-30: "monetize so u can buy more boss fights like arena tickets"): one ticket
	-- is one fight, used once the day's are gone, as many as a player likes, and theirs through seasons and guilds
	-- (GuildSave.tickets). The sizes and prices are the arena's (owner's yes the same day). A new price is changed
	-- here and on Roblox.
	TICKET_PACKS = {
		{ id = "BossTickets5", tickets = 5, price = 49, productId = 3756041965 },
		{ id = "BossTickets15", tickets = 15, price = 129, productId = 3756042063, tag = "POPULAR" },
		{ id = "BossTickets40", tickets = 40, price = 299, productId = 3756042078, tag = "BEST VALUE" },
	} :: { TicketPack },
	FIGHT_VALOR = 15,
	FIGHT_PRIZE = { tokens = 10 } :: Prize,
	-- The boss's attack against a team of 30,000 power, growing with it as the World Bosses' does (WorldBossRules.plan).
	-- A team lasts about as long against each of the four (tools/guild/boss_balance.luau).
	BOSS_ATTACK = 15,
	-- A fight sends its damage this often, and as it ends.
	SEND_EVERY = 30,
	-- What each level the boss loses leaves for every member who hit it this season, and more on every CRATE_BIG-th.
	CRATE = { tokens = 8, gems = 1500 } :: Prize,
	CRATE_BIG = 5,
	CRATE_BIG_PRIZE = { tokens = 25, gems = 5000, bags = 1 } :: Prize,

	-- THE GUILD RACE (owner, 2026-12-30: "the boss fights should also be guild accumulations and guilds vs guilds"): the
	-- damage of all of a guild's members to the week's boss, against every other guild's, Monday to Monday. What the
	-- places get, each member who fought RACE_FIGHTS times in it once. The amounts are the owner's (2026-12-30) and so
	-- are the places (2026-12-31: #1, #2, #3 and #4-10 in place of #1, #2-10 and #11-100). #3 pays what #2-10 did and
	-- #4-10 what #11-100 did; that, and #2's amounts halfway between #1 and #3, are proposals. A guild gets the first
	-- row it's in, and the last one is for everyone.
	RACE = {
		{ name = "#1", to = 1, prize = { bags = 30, mythicTokens = 20, gems = 1_000_000, tokens = 400 } },
		{ name = "#2", to = 2, prize = { bags = 28, mythicTokens = 18, gems = 875_000, tokens = 375 } },
		{ name = "#3", to = 3, prize = { bags = 25, mythicTokens = 16, gems = 750_000, tokens = 350 } },
		{ name = "#4-10", to = 10, prize = { bags = 20, mythicTokens = 12, gems = 500_000, tokens = 300 } },
		{ name = "TOP 10%", share = 10, prize = { bags = 12, mythicTokens = 6, gems = 250_000, tokens = 150 } },
		{ name = "TOP 25%", share = 25, prize = { bags = 6, mythicTokens = 3, gems = 120_000, tokens = 75 } },
		{ name = "TOP 50%", share = 50, prize = { bags = 4, mythicTokens = 2, gems = 60_000, tokens = 50 } },
		{ name = "ALL", share = 100, prize = { bags = 2, mythicTokens = 1, gems = 25_000, tokens = 40 } },
	} :: { RacePrize },
	RACE_FIGHTS = 3,
	-- Seconds after a race's end before its places count: by then every server sent its guilds' last damage.
	RACE_SETTLE = 10 * 60,

	-- The pass: TIER_VALOR a tier, and LAST_VALOR for the last one, the season's hero (owner, 2026-12-30: "make the jump
	-- between 29 and 30 huge", then "lower it to be day 24"). A member who does everything earns about 214 a day, so
	-- they get there on day 24 of 28. Past it every TIER_VALOR more gives EXTRA. The bags are all in the free row: ELITE's
	-- holds nothing random (Roblox's rules for paid random items).
	TIER_VALOR = 100,
	LAST_VALOR = 2200,
	EXTRA = { tokens = 30 } :: Prize,
	-- With ELITE, percent more VALOR (owner, 2026-12-30: "the pass should probally make us valor up faster"; the number is
	-- a proposal: tier 30 on day 20 instead of 24). On their own pass only, so ELITE adds nothing to a guild's level or
	-- race. Every VALOR in this file is a multiple of 5, so it's always whole.
	ELITE_VALOR = 20,
	-- ELITE for the season going on, for Robux: a developer product, the same one every season (0: not on sale). The price
	-- is the owner's (2026-12-30); a new one is changed here and on Roblox.
	ELITE_PRICE = 599,
	ELITE_PRODUCT = 3756077160,
	-- The Infinity Gems an ELITE receipt gives a player who has it already: 1 a Robux, as for a gift
	-- (ShopConfig.GIFT_REFUND_PER_ROBUX).
	ELITE_REFUND = 599,
	FREE = {
		{ gems = 5000 },
		{ ore = 500 },
		{ tokens = 20 },
		{ largeScrolls = 3 },
		{ eggs = 3 },
		{ gems = 5000 },
		{ bags = 1 },
		{ ore = 500 },
		{ tokens = 20 },
		{ luckyRecruits = 1 },
		{ gems = 7500 },
		{ bags = 1 },
		{ emblemTokens = 25 },
		{ tokens = 30 },
		{ mythicTokens = 1 },
		{ gems = 10000 },
		{ bags = 1 },
		{ eggs = 3 },
		{ tokens = 30 },
		{ luckyRecruits = 2 },
		{ gems = 10000 },
		{ bags = 2 },
		{ emblemTokens = 50 },
		{ tokens = 40 },
		{ mythicTokens = 2 },
		{ gems = 15000 },
		{ bags = 2 },
		{ eggs = 5 },
		{ bags = 3 },
		-- And the season's hero (SEASONS).
		{},
	} :: { Prize },
	ELITE = {
		{ mythicTokens = 2 },
		{ gems = 15000 },
		{ emblemTokens = 75 },
		{ tokens = 50 },
		{ mythicTokens = 2 },
		{ ore = 2000 },
		{ largeScrolls = 10 },
		{ gems = 20000 },
		{ tokens = 60 },
		{ mythicTokens = 3 },
		{ emblemTokens = 100 },
		{ gems = 25000 },
		{ ore = 2500 },
		{ tokens = 80 },
		{ mythicTokens = 3 },
		{ largeScrolls = 15 },
		{ gems = 30000 },
		{ emblemTokens = 100 },
		{ tokens = 100 },
		{ mythicTokens = 5 },
		{ ore = 3000 },
		{ gems = 40000 },
		{ largeScrolls = 20 },
		{ tokens = 120 },
		{ mythicTokens = 5 },
		{ emblemTokens = 150 },
		{ gems = 50000 },
		{ ore = 4000 },
		{ mythicTokens = 5 },
		-- And that hero's skin (SEASONS).
		{},
	} :: { Prize },

	-- The first two are the shelf's best.
	SHOP = {
		{
			id = "Bag",
			name = "SILENT KING'S BAG",
			about = "1 IN 2,000 HOLDS DARK BOLT",
			prize = { bags = 1 },
			cost = 150,
			weekly = true,
			limit = 3,
			random = true,
		},
		{
			id = "Mythic",
			name = "ANY MYTHIC",
			about = "10 TOKENS TO CRAFT ONE",
			prize = { mythicTokens = 10 },
			cost = 1800,
			weekly = false,
			limit = 1,
		},
		{
			id = "Lucky",
			name = "LUCKY RECRUIT",
			about = "1 INFINITY RECRUIT",
			prize = { luckyRecruits = 1 },
			cost = 150,
			weekly = true,
			limit = 2,
		},
		{
			id = "Egg",
			name = "PET EGG",
			about = "HATCH IT IN PETS",
			prize = { eggs = 1 },
			cost = 80,
			weekly = true,
			limit = 5,
		},
		{
			id = "Emblems",
			name = "100 EMBLEM TOKENS",
			about = "FOR HERO EMBLEMS",
			prize = { emblemTokens = 100 },
			cost = 60,
			weekly = true,
			limit = 3,
		},
		{
			id = "Scrolls",
			name = "10 LARGE SCROLLS",
			about = "HERO XP",
			prize = { largeScrolls = 10 },
			cost = 60,
			weekly = true,
			limit = 3,
		},
		{
			id = "Ore",
			name = "1,000 ORE",
			about = "POWER UP YOUR GEAR",
			prize = { ore = 1000 },
			cost = 60,
			weekly = true,
			limit = 3,
		},
		{
			id = "Gems",
			name = "10,000 GEMS",
			about = "RECRUIT HEROES",
			prize = { gems = 10000 },
			cost = 40,
			weekly = true,
			limit = 5,
		},
	} :: { Item },

	-- CITY PATROL (GuildPatrols): heroes go out for hours and bring loot home, and fight on all the while. Every week one
	-- place of each length has trouble, and each can be patrolled once. The owner's (2026-12-30): 400,000
	-- gems for 8 hours and less for the shorter ones, one for VIPs with 600,000, the week's limit and one free refresh.
	PATROLS = {
		{
			hours = 1,
			heroes = 2,
			wants = { { kind = "Role", count = 1 }, { kind = "Origin", count = 1 } },
			tokens = 8,
			gems = 75_000,
			heroXp = 3500,
			valor = 15,
		},
		{
			hours = 2,
			heroes = 2,
			wants = { { kind = "Role", count = 1 }, { kind = "Level", count = 20 } },
			tokens = 12,
			gems = 150_000,
			heroXp = 7000,
			valor = 25,
		},
		{
			hours = 4,
			heroes = 3,
			wants = { { kind = "Origin", count = 2 }, { kind = "Role", count = 1 } },
			tokens = 16,
			gems = 250_000,
			heroXp = 14000,
			valor = 40,
		},
		{
			hours = 8,
			heroes = 4,
			wants = { { kind = "Origin", count = 2 }, { kind = "Role", count = 2 } },
			tokens = 25,
			gems = 400_000,
			heroXp = 28000,
			valor = 60,
		},
		{
			hours = 8,
			heroes = 4,
			vip = true,
			wants = { { kind = "Origin", count = 3 }, { kind = "Level", count = 40 } },
			tokens = 40,
			gems = 600_000,
			heroXp = 35000,
			-- None: the pass and the guild's level aren't for sale.
			valor = 0,
		},
	} :: { PatrolKind },
	PLACES = {
		{ id = "Tower", name = "RADIO TOWER", trouble = "A SIGNAL FROM NOWHERE", goods = "emblemTokens" },
		{ id = "Bank", name = "CITY BANK", trouble = "THE VAULT STANDS OPEN", goods = "tokens" },
		{ id = "Lab", name = "STARLIGHT LAB", trouble = "AN EXPERIMENT GOT OUT", goods = "largeScrolls" },
		{ id = "Museum", name = "CITY MUSEUM", trouble = "THE STATUES ARE MOVING", goods = "emblemTokens" },
		{ id = "Subway", name = "THE SUBWAY", trouble = "THE LAST TRAIN IS MISSING", goods = "ore" },
		{ id = "Park", name = "THE PARK", trouble = "STRANGE EGGS IN THE TREES", goods = "eggs" },
		{ id = "Harbor", name = "THE HARBOR", trouble = "SMUGGLERS AT THE DOCKS", goods = "ore" },
		{ id = "Bridge", name = "THE BRIDGE", trouble = "SOMETHING LIVES UNDER IT", goods = "largeScrolls" },
	} :: { Place },
	-- What a place's goods add, by the patrol's length.
	PATROL_GOODS = {
		ore = { 350, 700, 1000, 1750, 2500 },
		tokens = { 5, 8, 12, 20, 30 },
		eggs = { 3, 4, 7, 10, 14 },
		emblemTokens = { 20, 35, 50, 90, 125 },
		largeScrolls = { 3, 4, 7, 14, 20 },
	} :: { [string]: { number } },
	-- The percent of the loot any crew brings home, and what each thing the place asks for adds.
	PATROL_SHARE = 60,
	PATROL_WANT = 20,
	-- Patrols a member can have out or uncollected at once: the guild level that opens each. The VIPs' has its own place.
	PATROL_SLOTS = { 1, 1, 4, 8 },
	-- How many times a week a member can send for new places before Monday, for free.
	PATROL_REFRESHES = 1,

	-- The stores (GuildStore). A new name starts everyone over. The race's gets the week's number.
	STORE = "Guild_v1",
	NAMES_STORE = "Guild_v1_Names",
	ACTIVE_STORE = "Guild_v1_Active",
	RACE_STORE = "Guild_v1_Race",
	STANDINGS_STORE = "Guild_v1_Standings",
	SEASON_STORE = "Guild_v1_Season",
	-- Seconds a server keeps a guild it read, and the list of guilds and the race.
	KEEP = 60,
	CARD_KEEP = 300,
	LIST_KEEP = 120,
	RETRY_AFTER = 15,
	-- Reads, writes and lists a server leaves for its saves.
	READ_RESERVE = 20,
	WRITE_RESERVE = 10,
	LIST_RESERVE = 2,
	-- Seconds between two sends of a guild's damage in the race, and of its place on the skyline.
	INDEX_GAP = 60,
	ACTIVE_GAP = 600,
	-- Seconds after which a name whose guild was never made is free again.
	NAME_LOST = 3600,
	-- Seconds a closing server waits for its sends.
	CLOSE_WAIT = 20,
	-- Seconds between two sends of what a server's players did for their guild, and the longest without one while a
	-- member is here (it's what shows them online).
	FLUSH = 60,
	-- Guilds the skyline picks from, and how many stand on one screen.
	BROWSE = 60,
	SKYLINE = 5,
	-- The race's places that are known one by one (at least RACE's last `to`; a store's page holds 100), and the guilds
	-- its list shows.
	RACE_PLACES = 100,
	RACE_SHOWN = 25,
	-- Counting everyone in a race: how many pages of 100 at most, seconds between two counts while it goes on, and
	-- seconds after which another server takes over one that never ended.
	RACE_PAGES = 100,
	RACE_COUNT_EVERY = 600,
	RACE_COUNT_LASTS = 300,

	REQUESTS_PER_SECOND = 8,
}

return GuildConfig
