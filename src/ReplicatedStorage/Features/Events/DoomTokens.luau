--!strict
-- Doom Tokens, the Emperor God event's own currency (docs/EMPEROR_GOD.md, "Doom Tokens"): what earns them (the
-- event's daily quests and wins over him), the TOKEN SHOP, the DOOM CRYSTALS with their odds, and the packs sold
-- for Robux. The server works it all out (Server/Events/DoomProgress); the event screen's tabs show it
-- (Client/Raids/DoomPages). They only work while the event runs.
--
-- The owner's (2026-12-25): the name, what the shop and the crystals hold, the skin at a price that takes the
-- whole event, its very bad odds in a crystal, and packs for Robux with their prices. Lucky Recruits and Arena
-- Tickets are in both too (owner, 2026-12-27). Every other number is Claude's proposal.
local EventClock = require(script.Parent.EventClock)
local RewardsConfig = require(script.Parent.Parent.Rewards.RewardsConfig)

-- What the shop or a crystal gives: any of these, missing means none.
export type Prize = {
	skin: string?,
	mythicTokens: number?,
	luckyRecruits: number?,
	arenaTickets: number?,
	eggs: number?,
	gems: number?,
	ore: number?,
	emblemTokens: number?,
}

-- `goal` of `stat` (RewardsConfig.STATS, or FIGHTS) in one day pays `tokens`.
export type Quest = { id: string, stat: string, goal: number, text: string, tokens: number }

-- Something in the TOKEN SHOP, `limit` times: a day (`daily`) or in the whole event. Without one, as often as a
-- player likes. `about` says what it is.
export type Item = {
	id: string,
	name: string,
	about: string?,
	prize: Prize,
	cost: number,
	daily: boolean,
	limit: number?,
}

export type Crystal = { id: string, name: string, chance: number, prize: Prize }

export type Pack = { id: string, name: string, tokens: number, price: number, productId: number, tag: string? }

local DoomTokens = {}

DoomTokens.EVENT = "EmperorGod"
-- Whose fights count and pay (RaidsDefinitions).
DoomTokens.BOSS = "EmperorGodBoss"
-- Tokens, limits and quests belong to one run of the event. Raise this when the event comes back, and everyone
-- starts from nothing again.
DoomTokens.RUN = 1
DoomTokens.SKIN = "EmperorGod"

-- What a win over him pays, by difficulty (Normal, Hard, Nightmare and SUPER LUCK, which pays like Normal), up
-- to WIN_CAP a day: without it AUTO RAID overnight would empty the shop.
DoomTokens.WIN = { 10, 20, 30, 10 } :: { number }
DoomTokens.WIN_CAP = 2000

-- Counted for the quests only: a fight against him that ended, won or lost.
DoomTokens.FIGHTS = "eventFights"

-- The day's five quests: the first is always the same, so a new player can do it too, then two of MEDIUM and
-- two of HARD, the same for everyone that day. Every day pays QUEST_DAY in all, the bonus counted.
local function quest(id: string, stat: string, goal: number, text: string, tokens: number): Quest
	return { id = id, stat = stat, goal = goal, text = text, tokens = tokens }
end
DoomTokens.FIRST = quest("fights", DoomTokens.FIGHTS, 3, "FIGHT EMPEROR GOD 3 TIMES", 100)
DoomTokens.MEDIUM = {
	quest("summons", "summons", 20, "RECRUIT 20 HEROES", 150),
	quest("storyWins", "storyWins", 5, "WIN 5 STORY STAGES", 150),
	quest("emblemRolls", "emblemRolls", 10, "ROLL 10 EMBLEMS", 150),
} :: { Quest }
DoomTokens.HARD = {
	quest("waves", "waves", 100, "CLEAR 100 WAVES", 200),
	quest("enemies", "enemies", 600, "DEFEAT 600 ENEMIES", 200),
	quest("bossWaves", "bossWaves", 10, "BEAT 10 BOSS WAVES", 200),
	quest("ultimates", "ultimates", 60, "FIRE 60 ULTIMATES", 200),
} :: { Quest }
DoomTokens.QUEST_BONUS = 200
DoomTokens.QUEST_DAY = 1000

-- The TOKEN SHOP, in the order it shows them: what's sold for the whole event in the top row, and the day's under
-- it, four and four with the way to the crystals. The skin's price needs every day of the event: 13 days of every quest and every paid win are
-- 39,000. It has no limit, as each one is a sealed copy for the BAG (owner, 2026-12-28).
DoomTokens.SHOP = {
	{
		id = "Skin",
		name = "EMPEROR GOD SKIN",
		prize = { skin = DoomTokens.SKIN },
		cost = 40000,
		daily = false,
	},
	{ id = "Mythic", name = "MYTHIC TOKEN", prize = { mythicTokens = 1 }, cost = 500, daily = false, limit = 10 },
	{
		id = "Lucky",
		name = "LUCKY RECRUIT",
		about = "1 INFINITY RECRUIT",
		prize = { luckyRecruits = 1 },
		cost = 250,
		daily = false,
		limit = 10,
	},
	{
		id = "Ticket",
		name = "ARENA TICKET",
		about = "1 ARENA FIGHT",
		prize = { arenaTickets = 1 },
		cost = 100,
		daily = false,
		limit = 10,
	},
	{ id = "Gems", name = "10,000 GEMS", prize = { gems = 10000 }, cost = 60, daily = true, limit = 10 },
	{ id = "Ore", name = "1,000 ORE", prize = { ore = 1000 }, cost = 100, daily = true, limit = 5 },
	{ id = "Emblems", name = "100 EMBLEM TOKENS", prize = { emblemTokens = 100 }, cost = 60, daily = true, limit = 5 },
	{ id = "Egg", name = "PET EGG", prize = { eggs = 1 }, cost = 100, daily = true, limit = 5 },
} :: { Item }

-- DOOM CRYSTALS: one opens for CRYSTAL_COST and holds one of these. The chances add up to 1 and are always on the
-- screen: the skin, then a big and a small prize of each kind, side by side. The tokens are sold for Robux, so to
-- Roblox a crystal is a paid random item: it stays closed to players where those are restricted.
DoomTokens.CRYSTAL_COST = 200
DoomTokens.CRYSTAL_MANY = 10
DoomTokens.CRYSTALS = {
	{ id = "Skin", name = "EMPEROR GOD SKIN", chance = 0.00005, prize = { skin = DoomTokens.SKIN } },
	{ id = "Mythic3", name = "3 MYTHIC TOKENS", chance = 0.00995, prize = { mythicTokens = 3 } },
	{ id = "Mythic1", name = "MYTHIC TOKEN", chance = 0.05, prize = { mythicTokens = 1 } },
	{ id = "Lucky3", name = "3 LUCKY RECRUITS", chance = 0.02, prize = { luckyRecruits = 3 } },
	{ id = "Lucky1", name = "LUCKY RECRUIT", chance = 0.08, prize = { luckyRecruits = 1 } },
	{ id = "Tickets3", name = "3 ARENA TICKETS", chance = 0.02, prize = { arenaTickets = 3 } },
	{ id = "Ticket1", name = "ARENA TICKET", chance = 0.1, prize = { arenaTickets = 1 } },
	{ id = "Eggs5", name = "5 PET EGGS", chance = 0.02, prize = { eggs = 5 } },
	{ id = "Eggs2", name = "2 PET EGGS", chance = 0.1, prize = { eggs = 2 } },
	{ id = "Gems75", name = "75,000 GEMS", chance = 0.03, prize = { gems = 75000 } },
	{ id = "Gems25", name = "25,000 GEMS", chance = 0.17, prize = { gems = 25000 } },
	{ id = "Ore5", name = "5,000 ORE", chance = 0.03, prize = { ore = 5000 } },
	{ id = "Ore1", name = "1,500 ORE", chance = 0.17, prize = { ore = 1500 } },
	{ id = "Emblems750", name = "750 EMBLEM TOKENS", chance = 0.03, prize = { emblemTokens = 750 } },
	{ id = "Emblems250", name = "250 EMBLEM TOKENS", chance = 0.17, prize = { emblemTokens = 250 } },
} :: { Crystal }

-- For Robux: developer products (docs/EMPEROR_GOD.md). 0: it isn't on Roblox yet, and the screen says so. The skin's
-- tokens cost far more this way than the skin itself in the SHOP (EventOffers).
DoomTokens.PACKS = {
	{ id = "TokenPouch", name = "TOKEN POUCH", tokens = 500, price = 49, productId = 3751895332 },
	{ id = "TokenSack", name = "TOKEN SACK", tokens = 3000, price = 249, productId = 3751895377, tag = "POPULAR" },
	{ id = "TokenChest", name = "TOKEN CHEST", tokens = 6500, price = 499, productId = 3751895381 },
	{
		id = "TokenVault",
		name = "TOKEN VAULT",
		tokens = 15000,
		price = 999,
		productId = 3751895384,
		tag = "BEST VALUE",
	},
} :: { Pack }

-- A pack whose receipt only arrives once the event is over gives this many Infinity Gems a Robux instead, about
-- what the shop's own packs do.
DoomTokens.LATE_INFINITY_GEMS = 11

DoomTokens.questById = { [DoomTokens.FIRST.id] = DoomTokens.FIRST } :: { [string]: Quest }
for _, pool in { DoomTokens.MEDIUM, DoomTokens.HARD } do
	for _, entry in pool do
		DoomTokens.questById[entry.id] = entry
	end
end

local function byId(list: { any }, id: unknown): any
	for _, entry in list do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function DoomTokens.item(id: unknown): Item?
	return byId(DoomTokens.SHOP, id)
end

-- Whether buying this is a paid random item to Roblox: a Lucky Recruit is a random hero and a Pet Egg a random pet,
-- and the tokens are sold for Robux. The TOKEN SHOP doesn't sell them to players where those are restricted.
function DoomTokens.paidRandom(id: unknown): boolean
	local item = DoomTokens.item(id)
	return item ~= nil and (item.prize.luckyRecruits ~= nil or item.prize.eggs ~= nil)
end

function DoomTokens.pack(id: unknown): Pack?
	return byId(DoomTokens.PACKS, id)
end

-- The pack a developer product sells, or nil.
function DoomTokens.product(productId: number): Pack?
	for _, pack in DoomTokens.PACKS do
		if productId ~= 0 and pack.productId == productId then
			return pack
		end
	end
	return nil
end

-- Whether tokens are earned and spent now.
function DoomTokens.on(now: number?): boolean
	return EventClock.on(DoomTokens.EVENT, now)
end

function DoomTokens.offReason(now: number?): string
	return if EventClock.started(DoomTokens.EVENT, now) then "THE EVENT IS OVER" else "THE EVENT HASN'T STARTED"
end

-- The pairs a day takes from HARD, so all six come up before one repeats.
local PAIRS = { { 1, 4 }, { 2, 3 }, { 1, 2 }, { 3, 4 }, { 2, 4 }, { 1, 3 } }

-- The day's five quests (`day`: RewardsConfig.dayOf), easiest first.
function DoomTokens.questsForDay(day: number): { Quest }
	local quests = { DoomTokens.FIRST }
	for index, entry in DoomTokens.MEDIUM do
		if index ~= day % #DoomTokens.MEDIUM + 1 then
			table.insert(quests, entry)
		end
	end
	for _, index in PAIRS[day % #PAIRS + 1] do
		table.insert(quests, DoomTokens.HARD[index])
	end
	return quests
end

-- The most a day can pay without buying any.
function DoomTokens.dayMost(): number
	return DoomTokens.QUEST_DAY + DoomTokens.WIN_CAP
end

-- Which of CRYSTALS `roll` (0 up to 1) lands on.
function DoomTokens.crystalAt(roll: number): number
	local reached = 0
	for index, crystal in DoomTokens.CRYSTALS do
		reached += crystal.chance
		if roll < reached then
			return index
		end
	end
	-- Only rounding gets here: the commonest one.
	return #DoomTokens.CRYSTALS
end

-- A chance as its percentage, with as many decimals as it needs: "0.005%", "21%".
function DoomTokens.percent(chance: number): string
	local text = string.format("%.4f", chance * 100):gsub("0+$", ""):gsub("%.$", "")
	return `{text}%`
end

-- Seconds until the day's quests, paid wins and daily stock start over.
function DoomTokens.resets(now: number?): number
	return RewardsConfig.secondsToNextDay(now or workspace:GetServerTimeNow())
end

return DoomTokens
