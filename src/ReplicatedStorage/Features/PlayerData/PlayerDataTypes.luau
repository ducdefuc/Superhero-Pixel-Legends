--!strict
-- The shape of a player's save, and what the client is told about it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AuctionTypes = require(script.Parent.Parent.Auction.AuctionTypes)
local TradeConfig = require(script.Parent.Parent.Trade.TradeConfig)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)

-- Keys are boss ids for progression and origin names for squads.
export type OriginBossSave = {
	hour: number,
	wins: { [string]: number },
	highest: { [string]: number },
	firstPaid: { [string]: boolean },
	squads: { [string]: { string } },
}

-- SUPER LUCK's fights: how many of the day's were `used` on `day` (RewardsConfig.dayOf), and the bought ones
-- left (`extra`), which wait until they're used. RaidsRules.luckLeft reads it.
export type LuckSave = { day: number, used: number, extra: number }

-- The Raids mode's part of the save (RaidsRules, Server/Raids/RaidsProgress): wins by boss and
-- difficulty ("RaidDeceptiveGod/Normal"), the hardest difficulty won on each boss (1 Normal to 3
-- Nightmare; what's open follows from it), RAIDS WON (every win, solo and party), AUTO RAID's switch
-- and the last solo team (hero ids, front first). `luck` is SUPER LUCK's fights.
export type RaidsSave = {
	luck: LuckSave,
	-- Rolled pieces waiting for their definition or a free bag slot after AUTO RAID.
	pending: { { gearId: string, quality: number } },
	wins: { [string]: number },
	highest: { [string]: number },
	won: number,
	auto: boolean,
	squad: { string },
}

-- The World Boss's part of the save (WorldBossRules, Server/WorldBoss/WorldBossProgress).
-- A window fought and not yet paid: its number (WorldBossRules.windowOf), its boss and the damage
-- the store accepted from this player. `studio` marks damage on Studio's stand-in store, which the
-- live game never pays. `rates` is the bag amounts it pays by (WorldBossConfig.BAG_RATES); nil is a
-- fight from before 2026-12-22, which pays the old ones.
export type WorldBossOwed = {
	window: number,
	boss: string,
	damage: number,
	studio: boolean?,
	rates: number?,
}

export type WorldBossSave = {
	owed: { WorldBossOwed },
	-- Loot bags held, by bag id (WorldBossDefinitions: CosmicLootBag, ...).
	bags: { [string]: number },
	-- The best single fight's damage on each boss, by boss id (W5 fills it).
	best: { [string]: number },
	-- The part of a bag (0 to 1) the last pay had left over: 2x DROPS' upgrades give 2.1x and so on. The next
	-- pay starts from it.
	part: number,
}

-- An invitation to a guild (docs/GUILDS.md): its name then, who sent it and when.
export type GuildInvite = { id: string, name: string, by: string, at: number }

-- The guilds' part of the save (Server/Guild/GuildProgress). The guild itself is shared (GuildStore); this is what's
-- the player's own.
-- Heroes on CITY PATROL (GuildPatrols): the place and which length it was, when they're home, and the percent of the
-- loot they bring.
export type GuildPatrol = { place: string, tier: number, heroes: { string }, ends: number, share: number }

export type GuildRace = { week: number, fights: { [string]: number } }

export type GuildSave = {
	-- The guild they're in, "" for none, and since when. The guild has the last word on it.
	id: string,
	joinedAt: number,
	-- VALOR given to this guild.
	given: number,
	-- When they last left one by themselves.
	leftAt: number,
	-- Guilds asked to join: when, by id.
	asked: { [string]: number },
	invites: { GuildInvite },
	tokens: number,
	-- Guild levels whose reward they had, ever ("5").
	milestones: { [string]: boolean },
	-- What the guild gives its members now, kept up to date by GuildService for Passes: its perks' ranks and when
	-- each boost ends.
	perks: { [string]: number },
	boosts: { [string]: number },
	-- The day (RewardsConfig.dayOf), what was done in it by stat, the missions claimed and the boss fights used.
	day: number,
	counts: { [string]: number },
	claimed: { [string]: boolean },
	fights: number,
	-- CITY PATROL's patrols out or not collected yet, one a place.
	patrols: { GuildPatrol },
	-- The week (RewardsConfig.weekOf), the places patrolled in it, how often new ones were sent for, their part of the
	-- guild's missions, the ones claimed and what was bought.
	week: number,
	sent: { [string]: boolean },
	boards: number,
	weekCounts: { [string]: number },
	weekClaimed: { [string]: boolean },
	stock: { [string]: number },
	-- The season (GuildRules.clock) of what follows: VALOR on the pass, whether ELITE is theirs, the tiers claimed on
	-- each row, the extra ones after the last tier, season items bought, the boss levels whose crate they had,
	-- the damage dealt and the best fight.
	season: number,
	valor: number,
	elite: boolean,
	free: { [string]: boolean },
	paid: { [string]: boolean },
	extras: number,
	bought: { [string]: number },
	crates: number,
	dealt: number,
	best: number,
	-- Rewards earned before their art was in the game.
	owedSkins: { string },
	owedHeroes: { string },
	-- Loot bags not opened yet, by their id (GuildConfig.BAGS).
	bags: { [string]: number },
	-- Boss tickets bought (GuildConfig.TICKET_PACKS), used once the day's fights are gone; seasons and guilds leave them
	-- alone. What the boss fight going on was paid with: "Day", "Ticket", or "" with none. It comes back if the server
	-- goes down before the fight is over.
	tickets: number,
	fighting: string,
	-- The guild races (GuildConfig.RACE) they fought in whose places aren't known yet: the week, and the fights for each
	-- guild in it. Then the ones that are: the best of those guilds' places (0: behind the ones known one by one) and
	-- the first 10, 25, ... percent it was in, until the prize is claimed.
	races: { GuildRace },
	won: { { week: number, place: number, share: number } },
	-- What the guild hasn't been told yet.
	unsent: { valor: number, week: number, counts: { [string]: number }, signal: number },
}

-- The save's part as the client gets it.
export type GuildPart = GuildSave

-- A rival on the arena's list (docs/ARENA.md): another player, with the power their team had when it was listed and
-- the tier it was listed as.
export type ArenaRival = {
	userId: number,
	name: string,
	power: number,
	tier: "Safe" | "Even" | "Risky",
}

-- An attack on the player's defense team: who, their picture and power then, whether the defense held, and
-- the tokens that paid. `revenged` once they fought back.
export type ArenaAttack = {
	id: string,
	at: number,
	userId: number,
	name: string,
	icon: CardIcon?,
	power: number,
	held: boolean,
	tokens: number,
	revenged: boolean,
}

-- How a season ended, for the screen that says so: the rank reached, the points and the tokens that came
-- with it.
export type ArenaEnd = { season: number, rank: number, points: number, tokens: number }

-- The arena's part of the save (ArenaRules, Server/Arena/ArenaProgress).
export type ArenaSave = {
	-- The season all of it belongs to: 0 before the first visit, below 0 for the test seasons before season 1.
	season: number,
	points: number,
	-- The highest rank reached this season, by its place in ArenaConfig.RANKS.
	rank: number,
	tokens: number,
	-- Tickets held at `ticketAt`; more came back since (ArenaRules.tickets).
	tickets: number,
	ticketAt: number,
	-- Losses in a row, and the season's fights and wins.
	losses: number,
	fights: number,
	wins: number,
	-- The season's week, the fights in it, what was bought in it, and the rank of a chest waiting (0: none).
	week: number,
	weekFights: number,
	stock: { [string]: number },
	chest: number,
	-- Rank rewards claimed and shop items bought this season, by id.
	claimed: { [string]: boolean },
	bought: { [string]: number },
	-- The teams, one entry per place (TeamSlots). Empty: the main team.
	attack: { string },
	defense: { string },
	-- The rivals to pick from, when they were last swapped by hand, and the players fought lately.
	rivals: { ArenaRival },
	refreshedAt: number,
	recent: { number },
	-- Attacks on the player, newest first; the day (RewardsConfig.dayOf) of the counts after it: attacks held
	-- that paid, and free revenges used.
	log: { ArenaAttack },
	-- The newest attack the player has seen in the log (its `at`).
	logSeen: number,
	day: number,
	holds: number,
	revenges: number,
	-- What the fight going on was paid with: "Ticket", "Extra" (one of SaveData.arenaTickets), "Revenge", or ""
	-- for none. Still set when the save loads: the server went down, and it comes back.
	fighting: string,
	-- A season that ended and wasn't shown yet, and the rank it left on the player card.
	ended: ArenaEnd?,
	title: { season: number, rank: number }?,
	-- Season skins earned before their art was in the game.
	owedSkins: { string },
}

-- The arena as the client gets it: the save's part without the rivals (they come with their teams, on the
-- Arena remote).
export type ArenaView = {
	season: number,
	points: number,
	rank: number,
	tokens: number,
	tickets: number,
	ticketAt: number,
	losses: number,
	fights: number,
	wins: number,
	week: number,
	weekFights: number,
	stock: { [string]: number },
	chest: number,
	claimed: { [string]: boolean },
	bought: { [string]: number },
	attack: { string },
	defense: { string },
	refreshedAt: number,
	log: { ArenaAttack },
	-- The newest attack the player has seen in the log (its `at`).
	logSeen: number,
	day: number,
	holds: number,
	revenges: number,
	ended: ArenaEnd?,
	title: { season: number, rank: number }?,
	-- Something can be claimed: a rank's reward or a chest.
	claimable: boolean,
}

-- One owned hero. Levels come from XP scrolls (Heroes menu) and from fighting on the team
-- (PlayerDataConfig.HERO_XP_SHARE), grades from duplicates (summoning, build step 5).
export type HeroSave = {
	level: number,
	-- Hero XP gathered toward the next level (HeroStats.xpToNext).
	xp: number,
	-- +0 to +5.
	grade: number,
	-- Hero Bond level (1..BondConfig.MAX_LEVEL) and Bond XP toward the next Bond level.
	bondLevel: number,
	bondXp: number,
	-- Whether it ascended (Progress.ascendHero, docs/ASCENSION.md). Nil for no, so old saves need
	-- nothing new.
	ascended: boolean?,
	-- The skin it wears (Progress.wearSkin), always one of its own that the save owns. Nil for none.
	skin: string?,
}

-- Boss Rush's part of the save (BossRushRules): the most bosses beaten in one run (0 to 10),
-- whether all ten were ever beaten in one run (kept as a record: the bonus it paid is gone, owner,
-- 2026-12-23), and the CELESTIAL SEEDS the player has (a full clear gives one; they craft a boss's
-- Divine piece).
export type BossRushSave = {
	best: number,
	firstCleared: boolean,
	seeds: number,
	-- Unix timestamp (os.time) of the next UTC reset after cashing out or clearing Celestial Rush (0 when ready).
	cooldownUntil: number,
}

-- What a Boss Rush run's pile holds, or what was kept of it (BossRushRules.pile).
export type BossRushPile = {
	gems: number,
	ore: number,
	emblemTokens: number,
}

-- The HERO PASS (docs/HERO_PASS.md, HeroPassRules): which one, its points, whether it's bought and the tiers claimed ("5").
-- `bought`: the ids of every pass ever bought, whose heroes stay in the player's recruits.
export type HeroPassSave = {
	id: string,
	points: number,
	owned: boolean,
	claimed: { [string]: boolean },
	bought: { [string]: boolean },
}

-- ROUTINES (docs/ROUTINES.md, RoutinesConfig): the day it's for (RewardsConfig.dayOf), the steps done, how far the one in
-- front of the player is, the counts of the steps that count early by their stat, the extra steps done by id, the gems
-- that wait for CLAIM (from earlier days too) and how many days' paths were finished.
export type RoutineSave = {
	day: number,
	done: number,
	count: number,
	early: { [string]: number },
	extras: { [string]: boolean },
	waiting: number,
	finished: number,
}

-- MORE > REWARDS' part of the save (Server/Rewards/RewardsProgress, RewardsConfig).
export type RewardsSave = {
	-- The awarded hero doubles as the permanent loyalty claim receipt.
	loyaltyHero: string?,
	-- The login calendar: the day (1 to 7) the next claim pays, and the day number
	-- (RewardsConfig.dayOf) of the last claim, 0 for never.
	dailyNext: number,
	dailyLast: number,
	-- The daily quests: the day they're for, each quest's progress that day by quest id, the ids
	-- claimed that day, and whether the all-done bonus was claimed.
	questDay: number,
	questProgress: { [string]: number },
	questClaimed: { string },
	questBonus: boolean,
	-- The weekly quests, the same way: the week they're for (RewardsConfig.weekOf), progress,
	-- claimed ids and the all-done bonus.
	weekNumber: number,
	weekProgress: { [string]: number },
	weekClaimed: { string },
	weekBonus: boolean,
	-- Lifetime counters by RewardsConfig.STATS name.
	stats: { [string]: number },
	-- Achievement ids claimed.
	achievements: { string },
	-- Codes redeemed (upper case; RewardCodes' `savedAs` where a code has one).
	codes: { string },
	-- Whether the community window was shown (Client/More/CommunityInvite).
	communityShown: boolean,
	-- The playtime streak (docs/PLAYTIME.md): the day its bar is for (RewardsConfig.dayOf), the seconds
	-- played that day, the last day the goal was reached (0 for never), which day of the streak playDay is
	-- (1 to 7), and the gems earned but not claimed yet, which a new day doesn't take away.
	playDay: number,
	playSeconds: number,
	playReached: number,
	playStreak: number,
	playGems: number,
}

-- What the menu is told about MORE > REWARDS (RewardsProgress.view).
export type RewardsView = {
	loyaltyHero: string?,
	-- Today's day number (RewardsConfig.dayOf).
	day: number,
	dailyNext: number,
	-- Whether today's calendar day was claimed.
	dailyClaimed: boolean,
	-- Today's quests in order, with their progress (capped at the goal) and whether they're claimed.
	quests: { { id: string, progress: number, claimed: boolean } },
	questBonus: boolean,
	-- This week's number (RewardsConfig.weekOf) and its weekly quests, the same way.
	week: number,
	weekly: { { id: string, progress: number, claimed: boolean } },
	weekBonus: boolean,
	-- Each achievement's progress (capped at its goal) by id, and the ids claimed.
	achievements: { [string]: number },
	achievementsClaimed: { string },
	-- How many things can be claimed right now (the MORE tile's red dot).
	claimable: number,
	-- The codes that still work, A to Z, and whether this player used each (the CODES page's buttons).
	-- Only their names: what they pay stays on the server.
	codes: { { code: string, used: boolean } },
	-- One of them waits: not used yet, and the player's level is high enough for it (MORE's CODES AVAILABLE! tag).
	codesWaiting: boolean,
	-- What the community server's code pays, nil if there isn't one or this player used it; and whether they still
	-- get the window about it: they've seen the event's film, and not this.
	communityGems: number?,
	communityInvite: boolean,
	-- The playtime streak: the seconds played today, whether today's goal was reached, which day of the
	-- streak today is, and the gems that wait to be claimed.
	playSeconds: number,
	playReached: boolean,
	playStreak: number,
	playGems: number,
}

-- One Robux purchase or gift, for support questions (ShopService): when, what (a pack id, "Pass", "Offer",
-- "Gift" or "GiftIn"), the pack, pass or event offer id, the Infinity Gems it gave, and the other player of a
-- gift (0 for none).
export type ShopLogEntry = {
	time: number,
	kind: string,
	id: string,
	gems: number,
	userId: number,
}

-- Doom Tokens (Events/DoomTokens, Server/Events/DoomProgress), for one run of the event: `run` is
-- DoomTokens.RUN. The crystals opened, and what was bought of the shop's once-an-event items; then, for `day`
-- (RewardsConfig.dayOf): the quests' progress, the claimed ones and their bonus, the tokens his wins paid and
-- what was bought of the daily stock.
export type DoomSave = {
	run: number,
	introSeen: boolean,
	tokens: number,
	opened: number,
	bought: { [string]: number },
	day: number,
	progress: { [string]: number },
	claimed: { [string]: boolean },
	bonus: boolean,
	won: number,
	stock: { [string]: number },
}

-- What the event's screen is told of it. `claimable`: finished quests to claim.
export type DoomView = {
	introSeen: boolean,
	tokens: number,
	opened: number,
	bought: { [string]: number },
	day: number,
	progress: { [string]: number },
	claimed: { [string]: boolean },
	won: number,
	stock: { [string]: number },
	claimable: number,
}

-- The New Year event's fireworks (Events/NewYearConfig, Server/Events/NewYearProgress). `run` is NewYearConfig.RUN from
-- the first visit on: `free` were waiting at `at` (epoch seconds, when the next one began to count). `bought` ones come
-- on top. `reward`: what they pay. `shot`: how many went up.
export type NewYearSave = {
	run: number,
	free: number,
	bought: number,
	at: number,
	reward: "gems" | "ore" | "emblemTokens",
	shot: number,
}

-- What the event's window is told of it. Until the first visit (`entered`), `free` are the ones waiting for it.
export type NewYearView = {
	entered: boolean,
	free: number,
	bought: number,
	at: number,
	reward: "gems" | "ore" | "emblemTokens",
}

-- Something the game's team gave the player (docs/ADMIN_PANEL.md): the grant's id, when it arrived, what it was
-- (GrantCatalog's kind and id) and whether they saw the window about it. Who gave it is only in the admin log.
export type AdminGift = {
	id: string,
	at: number,
	kind: string,
	item: string,
	count: number,
	grade: string?,
	seen: boolean,
}

-- The player a gift the save's owner is buying is for (ShopService), kept until its receipt is
-- done so a retried receipt still reaches them. userId 0 for none.
export type GiftTarget = {
	pass: string,
	userId: number,
	name: string,
	time: number,
}

-- Everything saved for a player. Only plain values (numbers, strings, booleans, tables of them):
-- the DataStore can't keep anything else.
export type SaveData = {
	pendingTrade: TradeConfig.Pending?,
	auction: AuctionTypes.Save,
	gems: number,
	scrolls: { small: number, medium: number, large: number },
	-- Player level and the XP gathered toward the next one.
	level: number,
	xp: number,
	-- Owned heroes by hero id.
	heroes: { [string]: HeroSave },
	-- Owned hero skins, by id (Skins/SkinDefinitions): kept for good, worn or not.
	skins: { [string]: boolean },
	-- Sealed skins in the BAG, by id: how many copies. Using one makes the skin owned (`skins`).
	skinItems: { [string]: number },
	-- Hero ids, front slot first: the active team, the one that fights.
	team: { string },
	-- The saved teams (TeamSlots.PRESETS of them, the Heroes menu's tabs 1 to 4), each like `team`,
	-- and which one is active. The active one is always `team` (Progress keeps them the same).
	teamPresets: { { string } },
	activePreset: number,
	-- The highest wave cleared, and when it last went up (os.time, 0 for none): of two players with
	-- the same best wave, the leaderboard puts the one who got there first higher.
	bestWave: number,
	bestWaveAt: number,
	-- The wave the run starts from when the player comes back: the wave after the last boss beaten.
	checkpoint: number,
	-- The battle speed button and AUTO, and SETTINGS (SettingsConfig).
	settings: SettingsConfig.Settings,
	-- Whether the free recruits were given (once, to a new save). Saves from before summoning
	-- got the four stand-in starting heroes instead and have this set.
	starterGiven: boolean,
	-- The last step of each climb sent to the analytics (Server/Analytics/Milestones). Only saves that began while they
	-- were counted have it (docs/ANALYTICS.md), so it isn't in Progress.template.
	-- `day` is the day they started (UTC, in days) and `stay` the last step of ModeStay sent for everyone.
	funnels: { first: number, infinite: number, story: number, day: number?, stay: number? }?,
	-- For the analytics too (Server/Analytics/ModeHabits): each mode they chose to play, the last day, on how many days,
	-- and the last steps sent. `stay` is only there for a mode of their first day.
	modePlays: { [string]: { day: number, days: number, plays: number, sent: number, stay: number? } }?,
	-- TutorialConfig checkpoint, "" outside onboarding, "Pending" for legacy tips or "Done" once paid.
	tutorial: string,
	-- Summons since the last Mythic (or what the pity counter gave): SummonConfig.PITY_SUMMONS.
	pity: number,
	-- The latest summons, oldest first (SummonConfig.LOG_LENGTH).
	summonLog: { SummonTypes.SummonLogEntry },
	-- Mythic tokens: a Mythic duplicate at the top grade gives one, and SummonConfig.CRAFT_TOKENS of
	-- them craft a Mythic the player picks (the BAG's USE). 0 in saves from before them.
	mythicTokens: number,
	-- Lucky Recruits: each pays for one INFINITY recruit (SummonConfig). 0 in saves from before them.
	luckyRecruits: number,
	-- Arena Tickets bought (ArenaConfig.TICKET_PACKS) or from the event (DoomTokens), on top of the ones that come
	-- back by themselves: used once those are gone, whatever the season. 0 in saves from before them.
	arenaTickets: number,
	-- Unused Secret+ copies, all alike however they were pulled. A table with `earned` because saves
	-- used to count paid copies apart in `paid` (until 2026-12-22): Progress.normalize adds those in.
	heroItems: { [string]: { earned: number } },
	-- Unhatched eggs (PetConfig: they drop from boss waves and first-time milestones).
	eggs: number,
	-- Owned pets, in the order they hatched (at most PetConfig.STORAGE).
	pets: { PetTypes.PetSave },
	-- The equipped pet's id (PetSave.id), or 0 for none.
	equippedPet: number,
	-- The id the next hatched pet gets.
	nextPetId: number,
	-- The latest hatches and sales, oldest first (PetConfig.LOG_LENGTH).
	petLog: { PetTypes.PetLogEntry },
	-- Every pet the player has ever had, by its id in PetDefinitions: it stays when the pet is sold,
	-- fused, traded or auctioned away. The HATCHERY shows these lit, the rest as dark shapes.
	unlockedPets: { [string]: boolean },
	-- Owned gear, worn or in the bag, in the order it came (at most GearConfig.BAG).
	gear: { GearTypes.GearSave },
	-- The id the next piece of gear gets.
	nextGearId: number,
	-- The latest gear gains and sales, oldest first (GearConfig.LOG_LENGTH).
	gearLog: { GearTypes.GearLogEntry },
	-- Ore: story wins give it, and a gear REFORGE spends it (GearConfig.REFORGE_ORE, by rarity).
	ore: number,
	-- Crafting materials by GearMaterials id: each story chapter's wins give its own, and CRAFT
	-- spends it on that chapter's gear (GearConfig.CRAFT_MATERIALS).
	materials: { [string]: number },
	-- AUTO SELL's ticked boxes ("Rare/D", GearUpgrade.autoSellKey): a story drop in one is sold
	-- the moment it drops.
	gearAutoSell: { string },
	-- The pets' AUTO SELL boxes ("Rare/D", PetAutoSell.key): a pet in one is sold the moment it hatches.
	petAutoSell: { string },
	-- A reforge waiting for the player to keep the old roll or take the new one: the piece's id (0
	-- for none) and the new roll's quality.
	reforgeId: number,
	reforgeQuality: number,
	-- Reforges since the last S, by the pieces' rarity (GearConfig.REFORGE_PITY); a rarity not
	-- listed is at 0.
	reforgePity: { [string]: number },
	-- Each hero's emblem (an EmblemDefinitions id), by hero id; heroes without one aren't listed.
	emblems: { [string]: string },
	-- Emblem tokens: one buys one roll (EmblemConfig).
	emblemTokens: number,
	-- The rarities ticked under AUTO SKIP: a roll of one of these doesn't replace the hero's emblem.
	emblemSkip: { string },
	-- Rolls since the last Secret emblem (EmblemConfig.PITY_ROLLS).
	emblemPity: number,
	-- Story mode: the best stars (1 to 3) on every stage won, by difficulty ("Normal", "Hard",
	-- "Nightmare") and stage key (StoryDefinitions.key, such as "1-1-3"). See StoryRules.
	story: { [string]: { [string]: number } },
	-- Which numbering of the stages those keys are from (Progress.normalize moves older ones over): 0 is
	-- act 2's chapter 9 with seven stages, 1 with six, 2 with ten chapters in both acts.
	storyLayout: number,
	-- Hero Bonding: the hero currently growing Bond XP on the equipped team (auto-picks the first
	-- unmaxed hero on `team` and advances at max Bond; "" if everyone on `team` is maxed).
	bondingHero: string,
	-- The owned hero picked as the player's icon in PLAYERS and on their card, or "" to follow the
	-- team's lead hero (Progress.setIconHero).
	iconHero: string,
	-- When the player was last here (os.time), for offline rewards; 0 for a new save.
	lastSeen: number,
	-- Seconds played in all, for the player card (PlayerDataService counts it while they're here).
	playtime: number,
	-- Boss Rush's best run, whether it was ever cleared, and CELESTIAL SEEDS.
	bossRush: BossRushSave,
	originBoss: OriginBossSave,
	worldBoss: WorldBossSave,
	raids: RaidsSave,
	arena: ArenaSave,
	guild: GuildSave,
	heroPass: HeroPassSave,
	routine: RoutineSave,
	-- MORE > REWARDS: the login calendar, daily quests, achievements and codes.
	rewards: RewardsSave,
	-- The Emperor God event's Doom Tokens.
	doom: DoomSave,
	-- The New Year event's fireworks.
	newYear: NewYearSave,
	-- The Robux shop (docs/MONETIZATION.md, ShopService): Infinity Gems (bought with Robux only),
	-- the gamepasses owned by ShopConfig pass id ("Bought" or "Gift", see Passes), the packs whose doubled first
	-- buy was used, the latest purchase ids (receipts), the gift being bought, the purchase log, Beat
	-- Floor's and SKIP's uses on their days (RewardsConfig.dayOf), the day VIP's daily gift was last claimed, and
	-- the Robux spent and the VIP level rewards claimed (VipRules). `passUpgrades`: how many
	-- upgrades of each pass were bought, by pass id (ShopConfig.UPGRADES).
	infinityGems: number,
	passes: { [string]: string },
	-- Sealed gamepasses in the BAG, by pass id: how many copies. Using one puts the pass in `passes`.
	passItems: { [string]: number },
	passUpgrades: { [string]: number },
	-- AUTO SELL became free for everyone (2027-01-01) and this save's old ticks were looked at (Progress.normalize).
	autoSellFree: boolean?,
	-- How many of 2x Gems' upgrades were bought before 2027-01-01's change and keep their 0.4x (ShopConfig's oldStep).
	-- Nil only until the save is first loaded after it (Progress.normalize).
	gemUpgradesOld: number?,
	packsBought: { string },
	receipts: { string },
	giftTarget: GiftTarget,
	-- What the game's team gave them, oldest first (Server/Admin/Grants): the latest ones, so none arrives twice.
	adminGifts: { AdminGift },
	shopLog: { ShopLogEntry },
	beatFloorDay: number,
	beatFloorUsed: number,
	skipDay: number,
	skipsUsed: number,
	vipGiftDay: number,
	vip: VipConfig.VipSave,
	-- What AUTO was fighting when the player left, which their next visit goes on with; nil for Infinite.
	resume: ResumePoint?,
}

-- A fight AUTO goes on with in a later visit (Server/Idle/ResumeData), one of: a story stage and its AUTO,
-- a solo raid (`squad` nil for the active team), or the World Boss.
export type ResumePoint = {
	story: { key: string, difficulty: string, auto: "Next" | "Repeat" }?,
	raid: { id: string, difficulty: string, squad: { string }? }?,
	world: boolean?,
}

-- What one cleared wave gave.
export type WaveRewards = {
	gems: number,
	xp: number,
	smallScrolls: number,
	mediumScrolls: number,
	-- The first-time bonus gems in `gems`, if this wave is a milestone cleared for the first time.
	milestoneGems: number,
	-- Eggs: a boss wave's, if one dropped (PetConfig.BOSS_EGG_CHANCE), and the first-time milestone
	-- eggs in `milestoneEggs`.
	eggs: number,
	milestoneEggs: number,
	-- Emblem tokens the wave's enemies dropped (EmblemConfig.TOKEN_CHANCE).
	emblemTokens: number,
	-- Player levels gained.
	levelsGained: number,
	-- Bond XP gained for the active bonded hero if it fought on the team this wave.
	bondHero: string?,
	bondXp: number,
	bondLevelsGained: number,
	-- Hero XP each hero on the team got for fighting (PlayerDataConfig.HERO_XP_SHARE), and the ones
	-- it levelled up.
	heroXp: number,
	heroLevels: { HeroLevelUp },
}

-- A hero that levelled up by fighting, and its new level.
export type HeroLevelUp = {
	heroId: string,
	level: number,
}

-- What the client is told: the numbers the HUD and the Heroes menu show.
export type PlayerView = {
	auctionMail: number,
	gems: number,
	scrolls: { small: number, medium: number, large: number },
	level: number,
	xp: number,
	xpToNext: number,
	bestWave: number,
	heroes: { [string]: HeroSave },
	-- Owned hero skins (SaveData.skins). The one worn is on the hero.
	skins: { [string]: boolean },
	-- Sealed skins in the BAG, as in the save.
	skinItems: { [string]: number },
	team: { string },
	-- The saved teams (the active one is `team`) and which one is active (SaveData).
	teamPresets: { { string } },
	activePreset: number,
	pity: number,
	-- Mythic tokens, Lucky Recruits and the Arena Tickets that don't come back, as in the save.
	mythicTokens: number,
	luckyRecruits: number,
	arenaTickets: number,
	-- Total unopened copies by hero. Only the server needs their source.
	heroItems: { [string]: number },
	-- Whether the free recruits are waiting: a new player, before their first team.
	freeRecruits: boolean,
	-- Whether the first-time tutorial's tips and reward are still to come.
	tutorial: boolean,
	firstMission: string?,
	eggs: number,
	pets: { PetTypes.PetSave },
	-- The equipped pet's id, or 0 for none.
	equippedPet: number,
	-- Every pet unlocked so far (SaveData.unlockedPets).
	unlockedPets: { [string]: boolean },
	-- Owned gear; each piece says which hero wears it ("" in the bag).
	gear: { GearTypes.GearSave },
	-- Ore, crafting materials and AUTO SELL's ticked boxes, as in the save, and the reforge waiting
	-- for a choice (nil for none): the piece's id and the new roll's quality.
	ore: number,
	materials: { [string]: number },
	gearAutoSell: { string },
	-- The pets' AUTO SELL boxes, as in the save.
	petAutoSell: { string },
	reforge: { id: number, quality: number }?,
	reforgePity: { [string]: number },
	-- Each hero's emblem by hero id, the tokens, AUTO SKIP's rarities and the rolls since the last
	-- Divine.
	emblems: { [string]: string },
	emblemTokens: number,
	emblemSkip: { string },
	emblemPity: number,
	-- Story mode's best stars, as in the save.
	story: { [string]: { [string]: number } },
	bondingHero: string,
	-- Boss Rush, as in the save.
	bossRush: BossRushSave,
	originBoss: OriginBossSave,
	worldBoss: WorldBossSave,
	raids: RaidsSave,
	arena: ArenaView,
	guild: GuildPart,
	heroPass: HeroPassSave,
	routine: RoutineSave,
	-- MORE > REWARDS and SETTINGS.
	rewards: RewardsView,
	-- nil while the event is off.
	doom: DoomView?,
	newYear: NewYearView?,
	settings: SettingsConfig.Settings,
	-- The Robux shop, as in the save: Infinity Gems, the passes owned, the packs whose doubled first
	-- buy was used, Beat Floor's and SKIP's uses today and whether VIP's daily gift can be claimed.
	infinityGems: number,
	passes: { [string]: string },
	-- Sealed gamepasses in the BAG, as in the save.
	passItems: { [string]: number },
	-- The upgrades of each pass that count (Passes.upgrades), and gemUpgradesOld as in the save.
	passUpgrades: { [string]: number },
	gemUpgradesOld: number?,
	packsBought: { string },
	beatFloorUsed: number,
	skipsUsed: number,
	vipGiftReady: boolean,
	vip: VipConfig.VipSave,
	-- Friends in the same server for the gems bonus (Passes.friendsHere, 0 to ShopConfig.FRIEND_MAX).
	friendsHere: number,
}

-- Only the equipped build needed to inspect this hero and calculate its battle stats.
export type CardHero = {
	heroId: string,
	ascended: boolean?,
	skin: string?,
	bondLevel: number,
	level: number,
	grade: number,
	emblem: string?,
	gear: { GearTypes.GearSave },
}

-- A hero as a player's icon: which one, and whether it shows its ascended art or a skin's.
export type CardIcon = { heroId: string, ascended: boolean?, skin: string? }

-- What a player can pick for their own picture (PlayersService sends it only to them).
export type IconChoices = {
	-- The hero picked ("" for the team's lead hero), every hero they own, and that lead hero.
	picked: string,
	heroes: { CardIcon },
	leader: CardIcon?,
	-- Their VIP level (0 without the VIP pass): they can pick any border and crown up to it.
	vip: number,
	-- The levels whose border and crown they picked, 0 to follow their own level, or a VIP season's look.
	border: number,
	crown: number,
	-- The VIP seasons' borders and crowns they have (VipSeason.looksFor).
	borders: { number },
	crowns: { number },
}

-- A player's picture as others see it: PlayersService's answer to a pick.
export type CardLook = { icon: CardIcon, vipBorder: number, vipCrown: number }

-- A player in the server, as the PLAYERS list and its player card show them (PlayersService).
export type PlayerCard = {
	userId: number,
	name: string,
	displayName: string,
	level: number,
	-- Team power as the battle screen shows it (gear, emblems and the pet counted).
	power: number,
	bestWave: number,
	raidsWon: number,
	-- Seconds played in all.
	playtime: number,
	-- Their picture: the hero they picked, or one chosen for them (PlayersService.iconOf).
	icon: CardIcon,
	team: { CardHero },
	-- The equipped pet, nil for none.
	pet: PetTypes.PetSave?,
	-- Their VIP level (VipRules.level), 0 without the VIP pass.
	vip: number,
	-- The VIP levels whose border and crown they show (VipRules.look), or a VIP season's look. A leaderboard card
	-- from before these could be picked has none: their own level's.
	vipBorder: number?,
	vipCrown: number?,
	-- Their best VIP season (VipSeason.title), nil for none.
	vipTitle: number?,
	-- With HIDE MY VIP on the four above are 0 or nil, and this has them. Only the server and the leaderboards' store
	-- ever have it: a screen's card went through VipPrivacy.cardFor.
	hiddenVip: { level: number, border: number, crown: number, title: number? }?,
	-- On a card for someone who sees a hidden level: the player themselves, or an admin.
	vipHidden: boolean?,
	-- The arena rank they reached last season, nil for none.
	arena: { season: number, rank: number }?,
}

-- A gear piece a story win dropped.
export type StoryDrop = {
	gearId: string,
	quality: number,
}
export type GearSale = { gearId: string, quality: number, gems: number, auto: boolean }

-- How a story stage ended and what it gave (BattleService sends it to the screen).
export type StoryResult = {
	key: string,
	difficulty: string,
	won: boolean,
	-- This fight's stars (0 for a loss), the stage's best after it, and whether that went up.
	stars: number,
	best: number,
	improved: boolean,
	-- Battle seconds the fight took, and how many times a hero fell.
	seconds: number,
	falls: number,
	-- Whether this was the stage's first win on this difficulty.
	firstClear: boolean,
	-- What it gave. `gems` has the first-clear bonus in it (firstClearGems).
	gems: number,
	firstClearGems: number,
	-- Player XP (0 for a SKIP).
	xp: number,
	smallScrolls: number,
	mediumScrolls: number,
	eggs: number,
	emblemTokens: number,
	-- Ore, and the chapter's crafting material (its GearMaterials id, "" for none) and how much.
	ore: number,
	material: string,
	materials: number,
	gear: { StoryDrop },
	sales: { GearSale }?,
	-- Won without a fight: "Skip" (the Skip Fight pass) or "Beat" (BEAT FLOOR); nil when fought.
	instant: string?,
	-- After a SKIP: how many are left today (ShopConfig.SKIPS_PER_DAY).
	skipsLeft: number?,
	-- Gear that dropped while the bag was full (GearConfig.BAG), and so was sold on the spot: how
	-- many pieces, and the gems they made (not in `gems`).
	gearSold: number,
	gearSoldGems: number,
	-- Gear AUTO SELL sold the moment it dropped (its rarity and grade were ticked): how many pieces,
	-- and the gems they made (not in `gems`).
	gearAutoSold: number,
	gearAutoSoldGems: number,
	levelsGained: number,
	-- Hero XP each hero on the team got for the win (PlayerDataConfig.HERO_XP_SHARE), and the ones
	-- it levelled up.
	heroXp: number,
	heroLevels: { HeroLevelUp },
}

-- How a Boss Rush run ended and what it gave (BattleService sends it to the screen as
-- "BossRushResult"). Gear is awarded or sold only on a full clear.
export type BossRushResult = {
	-- How it ended: all ten beaten ("Cleared"), cashed out after a win ("Banked") or every hero down
	-- ("Defeated").
	ending: string,
	-- Bosses beaten in this run, the best before it, and whether this run beat it.
	beaten: number,
	best: number,
	improved: boolean,
	-- The run's pile, and what was kept of it (all of it, or nothing after a defeat).
	pile: BossRushPile,
	kept: BossRushPile,
	-- CELESTIAL SEEDS this run gave (a full clear), and how many the player has now.
	seeds: number,
	seedsOwned: number,
	-- Only gear from a clear can enter the bag or be sold. Forfeited drops are for the result UI.
	forfeitedGear: { StoryDrop },
	sales: { GearSale }?,
	gear: { StoryDrop },
	gearSold: number,
	gearSoldGems: number,
	seconds: number,
	falls: number,
}

return {}
