--!strict
-- The VIP seasons' numbers (docs/VIP_SEASONS.md, owner 2026-12-28). A season is one of the arena's four weeks
-- (ArenaConfig.SEASON_ONE). 1 Robux spent in it is 1 season point. The points open the REWARDS, and the players with
-- the most win the PRIZES when it ends. Both start over every season; the 15 VIP levels (VipConfig) don't.
-- The rules are in VipSeason.
--
-- The owner set the prizes' gems (2026-12-28) and that there's one winner, with no limit on the points. The rewards,
-- the crowns' looks and what a prize takes at least are Claude's proposals the owner said to build. What a season
-- gives only changes between seasons.

-- A season's looks: a number, its season times 100 and one of LOOKS. A VIP level's border or crown is its level, so
-- both fit wherever one of them goes (VipSave.border, a card's vipBorder).
export type Slot = "title" | "border" | "crown"
export type LookKind = {
	slot: Slot,
	-- Its frames move.
	animated: boolean?,
	-- The place that won it, for a champion's crown.
	place: number?,
}

-- A reward, open once the player has spent `robux` this season. Any of these, missing means none.
export type Reward = {
	robux: number,
	-- What it's called on its tile.
	name: string,
	infinityGems: number,
	gems: number?,
	mythicTokens: number?,
	-- The LOOKS of this season it gives.
	looks: { number }?,
	-- One of the skins the shop always sells, whichever the player likes, as a sealed copy.
	skin: boolean?,
}

-- What the places `from` to `to` win. A player who spent less than `least` gets the best prize further down
-- they've spent enough for.
export type Prize = {
	from: number,
	to: number,
	gems: number,
	least: number,
	-- The champion's crown among the LOOKS.
	crown: number?,
}

export type Theme = { name: string, light: Color3, mid: Color3, deep: Color3 }

-- The save's part (VipSave.season), and what the player's screen gets of it.
export type Save = {
	-- The season the points are from, 0 for none yet.
	season: number,
	-- Robux spent in it on developer products, and on gamepasses by pass id: those count while the pass is still
	-- theirs, so a refunded one doesn't.
	points: number,
	passPoints: { [string]: number },
	-- When the points last went up (os.time): the earlier one is ahead on the same points.
	reachedAt: number,
	-- The rewards claimed this season, by their place in REWARDS.
	claimed: { number },
	-- The gamepasses that were counted once, in whatever season.
	counted: { string },
	-- Seasons that ended with points, until it's known what place they gave (VipSeason.settle).
	awaiting: { number },
	-- Skins they can still pick.
	skinPicks: number,
	-- The looks they have, for good.
	looks: { number },
}

local VipSeasonConfig = {
	-- The arena's season these start with: the one that began on 2026-12-28, so they're open as soon as this is published
	-- (owner, 2026-12-30; it was season 2). Spending counts from then on.
	FIRST = 1,

	TITLE = 1,
	BORDER = 2,
	CROWN = 3,
	BORDER_PLUS = 4,
	CROWN_PLUS = 5,
	LOOKS = {
		[1] = { slot = "title" },
		[2] = { slot = "border" },
		[3] = { slot = "crown" },
		[4] = { slot = "border", animated = true },
		[5] = { slot = "crown", animated = true },
		[11] = { slot = "crown", place = 1 },
		[12] = { slot = "crown", place = 2 },
		[13] = { slot = "crown", place = 3 },
	} :: { [number]: LookKind },

	-- The Infinity Gems keep to VipConfig.GEMS_BACK of what the Robux since the reward before would buy
	-- (tools/tests/VipSeason_Test.luau). Nothing here is random: a chance at something would make it a paid random
	-- item (Roblox's rules).
	REWARDS = {
		{ robux = 100, name = "10,000 GEMS", infinityGems = 50, gems = 10000 },
		{ robux = 300, name = "SEASON TITLE", infinityGems = 125, looks = { 1 } },
		{ robux = 700, name = "SEASON BORDER", infinityGems = 275, looks = { 2 } },
		{ robux = 1500, name = "10 MYTHIC TOKENS", infinityGems = 550, mythicTokens = 10 },
		{ robux = 3000, name = "SEASON CROWN", infinityGems = 1050, looks = { 3 } },
		{ robux = 6000, name = "PICK A SKIN", infinityGems = 2000, skin = true },
		{ robux = 10000, name = "ANIMATED LOOK", infinityGems = 2750, looks = { 4, 5 } },
	} :: { Reward },

	PRIZES = {
		{ from = 1, to = 1, gems = 2500000, least = 3000, crown = 11 },
		{ from = 2, to = 2, gems = 2000000, least = 3000, crown = 12 },
		{ from = 3, to = 3, gems = 1000000, least = 3000, crown = 13 },
		{ from = 4, to = 10, gems = 500000, least = 1500 },
	} :: { Prize },
	-- How many places win.
	WINNERS = 10,

	-- The seasons' looks in turn, from FIRST on (tools/ui/make_season_looks.py draws them). After the last one they
	-- go round again, so there should be a new one before season 6 (2027-05-17).
	THEMES = {
		{
			name = "FROST",
			light = Color3.fromRGB(196, 244, 255),
			mid = Color3.fromRGB(72, 184, 255),
			deep = Color3.fromRGB(22, 74, 168),
		},
		{
			name = "BLOOM",
			light = Color3.fromRGB(255, 208, 232),
			mid = Color3.fromRGB(255, 112, 178),
			deep = Color3.fromRGB(140, 32, 104),
		},
		{
			name = "STORM",
			light = Color3.fromRGB(255, 240, 130),
			mid = Color3.fromRGB(158, 104, 255),
			deep = Color3.fromRGB(58, 26, 138),
		},
		{
			name = "JADE",
			light = Color3.fromRGB(196, 255, 206),
			mid = Color3.fromRGB(54, 206, 122),
			deep = Color3.fromRGB(10, 92, 66),
		},
		{
			name = "SOLAR",
			light = Color3.fromRGB(255, 244, 170),
			mid = Color3.fromRGB(255, 160, 40),
			deep = Color3.fromRGB(158, 66, 10),
		},
	} :: { Theme },

	-- The colors of the first three places, on the page and in the chat.
	PLACE_COLORS = {
		Color3.fromRGB(255, 200, 56),
		Color3.fromRGB(202, 214, 236),
		Color3.fromRGB(224, 140, 78),
	},

	-- The ladder: a store for each season, and one with who won each.
	LADDER_STORE = "VipSeason_Ladder_S",
	WINNERS_STORE = "VipSeason_Winners",
	-- Players read off the ladder, for a player's own place.
	LADDER_SIZE = 100,
	-- Seconds the rows read are kept, and until a read that failed is tried again.
	ROWS_KEEP = 60,
	RETRY_AFTER = 15,
	-- List reads left for the rest of the game.
	LIST_RESERVE = 4,
	-- Seconds after a season's end in which its last points still go up, and after which the winners are looked up.
	LAST_POINTS = 10 * 60,
	SETTLE_AFTER = 15 * 60,
	-- Seconds until winners that couldn't be looked up are tried again.
	WINNERS_RETRY = 2 * 60,
	-- How often a server looks at its players' seasons.
	CHECK_EVERY = 30,
	-- A closing server waits this long for the last points.
	CLOSE_WAIT = 20,
}

return VipSeasonConfig
