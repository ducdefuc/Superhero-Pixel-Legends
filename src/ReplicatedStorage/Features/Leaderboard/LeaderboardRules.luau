--!strict
-- The leaderboards' rules on plain data (docs/LEADERBOARD.md), for the server, the page and the
-- tests: a score is one whole number (all an OrderedDataStore holds), so LEVEL and WAVE pack their
-- tie-break under the number shown. Also the ranks, this server's own players put into a board, and
-- the numbers as text.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local LeaderboardConfig = require(script.Parent.LeaderboardConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)

-- What a save scores with (LeaderboardProgress.numbers).
export type Numbers = {
	power: number,
	level: number,
	-- XP toward the next level.
	xp: number,
	wave: number,
	-- When the best wave last went up (os.time).
	waveAt: number,
	-- The strongest hero's power.
	hero: number,
	summons: number,
	playtime: number,
	-- VIP XP, nil without the VIP pass, and whether the player hides their level.
	vipXp: number?,
	vipHidden: boolean?,
}

-- A player's score on each board, by board id.
export type Scores = { [string]: number }

-- `heroId` is only on the HERO board, where a player has a row for each of their heroes on it.
export type Row = { userId: number, score: number, heroId: string? }

-- One of a player's heroes with its power, 0 if that isn't known (cards from before the HERO board
-- ranked every hero).
export type RankedHero = { hero: PlayerDataTypes.CardHero, power: number }

-- What the boards show about a player, kept in a DataStore for when they're away: their player card,
-- their heroes, strongest first (LeaderboardConfig.SIZE at most: no more fit on the HERO board), and
-- when they were last here (os.time).
export type Card = {
	player: PlayerDataTypes.PlayerCard,
	heroes: { RankedHero },
	seen: number,
}

-- A card as the page gets it for a tapped row: with the one hero it asked for.
export type CardView = {
	player: PlayerDataTypes.PlayerCard,
	hero: PlayerDataTypes.CardHero?,
	seen: number,
}

-- A hero as a row shows it: its picture and name, and its build (levels, emblem and worn gear by slot).
export type RowPiece = { gearId: string, quality: number, level: number }
export type RowHero = {
	heroId: string,
	ascended: boolean?,
	skin: string?,
	level: number,
	grade: number,
	bondLevel: number,
	emblem: string?,
	gear: { [GearTypes.Slot]: RowPiece },
}

-- A row as the page gets it. Without a name its card isn't in (yet).
export type RowView = {
	rank: number,
	userId: number,
	value: number,
	name: string?,
	-- Their picture as they made it: the hero, border and crown.
	look: PlayerDataTypes.CardLook?,
	-- The HERO board only.
	hero: RowHero?,
	-- The VIP board only: they hide their level, so only they and admins get this row.
	hidden: boolean?,
}

-- The player's own number and picture, and their rank (nil outside the board). On the HERO board it's
-- their strongest hero's.
export type You = {
	rank: number?,
	value: number,
	look: PlayerDataTypes.CardLook?,
	-- The HERO board only.
	hero: RowHero?,
	-- The VIP board only: they hide their level.
	hidden: boolean?,
}

-- Part of a board as the page gets it (LeaderboardService's "Board").
export type BoardView = {
	board: string,
	-- The place the first row has in the list, and how many rows the board has.
	from: number,
	total: number,
	rows: { RowView },
	-- Whether some rows' cards are still being read: the same rows come again with them.
	waiting: boolean,
	-- The player's own row, nil until their save is loaded.
	you: You?,
	-- The last place's number on a full board: what it takes to get in.
	last: number?,
}

local LeaderboardRules = {}

-- Room under a level for its XP, and under a wave for the time it was reached.
local XP_SPAN = 1e9
local TIME_SPAN = 1e10
-- The largest whole number Luau keeps exact.
local MAX_SCORE = 2 ^ 53 - 1

local boards: { [string]: LeaderboardConfig.Board } = {}
for _, board in LeaderboardConfig.BOARDS do
	boards[board.id] = board
end

-- The board with this id, nil if there isn't one (ids come from the client too).
function LeaderboardRules.board(id: unknown): LeaderboardConfig.Board?
	return if typeof(id) == "string" then boards[id] else nil
end

-- `value` as a whole number from 0 to `most`; 0 for anything that isn't a number.
local function whole(value: unknown, most: number): number
	if typeof(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, most)
end

-- The player's score on every board. A 0 isn't on the board.
function LeaderboardRules.scores(numbers: Numbers): Scores
	local level = whole(numbers.level, MAX_SCORE // XP_SPAN - 1)
	local wave = whole(numbers.wave, MAX_SCORE // TIME_SPAN - 1)
	-- An earlier time leaves more under the wave. At least 1, so it never reaches the next wave.
	local at = math.max(whole(numbers.waveAt, TIME_SPAN - 1), 1)
	-- One more than the XP: a pass that was a gift comes without any.
	local vip = if numbers.vipXp then whole(numbers.vipXp, MAX_SCORE - 1) + 1 else 0
	return {
		Power = whole(numbers.power, MAX_SCORE),
		Level = if level > 0 then level * XP_SPAN + whole(numbers.xp, XP_SPAN - 1) else 0,
		Wave = if wave > 0 then wave * TIME_SPAN + (TIME_SPAN - at) else 0,
		Hero = whole(numbers.hero, MAX_SCORE),
		Summons = whole(numbers.summons, MAX_SCORE),
		Playtime = whole(numbers.playtime, MAX_SCORE),
		Vip = if numbers.vipHidden then 0 else vip,
		[LeaderboardConfig.HIDDEN_VIP] = if numbers.vipHidden then vip else 0,
	}
end

-- The number a board shows for a score: the level or wave without its tie-break. For VIP that's the
-- level too: VIP XP is what a player has spent, which no other player is ever sent.
function LeaderboardRules.value(boardId: string, score: number): number
	if boardId == "Level" then
		return score // XP_SPAN
	elseif boardId == "Wave" then
		return score // TIME_SPAN
	elseif boardId == "Vip" then
		return if score > 0 then VipRules.levelFor(score - 1) else 0
	end
	return score
end

-- Highest score first; equal scores in the order of their user ids (and heroes), so every server agrees.
local function above(a: Row, b: Row): boolean
	if a.score ~= b.score then
		return a.score > b.score
	end
	if a.userId ~= b.userId then
		return a.userId < b.userId
	end
	return (a.heroId or "") < (b.heroId or "")
end

-- The last place's score on a full board, 0 if there's room: nobody below it was read.
function LeaderboardRules.floor(rows: { Row }, size: number): number
	if #rows < size then
		return 0
	end
	local floor = math.huge
	for _, row in rows do
		floor = math.min(floor, row.score)
	end
	return floor
end

-- `rows` as read from the store (at most `size`), with `here`'s newer scores (by user id) in place
-- of the stored ones. On a full board a player whose score fell below the last place read drops off:
-- others who weren't read may be above them.
function LeaderboardRules.merge(rows: { Row }, here: { [number]: number }, size: number): { Row }
	local floor = LeaderboardRules.floor(rows, size)
	local merged: { Row } = {}
	for _, row in rows do
		if here[row.userId] == nil then
			table.insert(merged, { userId = row.userId, score = row.score })
		end
	end
	for userId, score in here do
		if score > 0 and score >= floor then
			table.insert(merged, { userId = userId, score = score })
		end
	end
	table.sort(merged, above)
	while #merged > size do
		table.remove(merged)
	end
	return merged
end

-- The HERO board so far (`top`) with every hero of these players put in, at most `size` of them.
-- `players` are rows with each player's strongest hero as the score, and nothing below `floor` goes in:
-- players who weren't read may have better. A player whose card isn't in has one row without a hero.
function LeaderboardRules.addHeroes(
	top: { Row },
	players: { Row },
	cards: { [number]: Card },
	floor: number,
	size: number
): { Row }
	local rows = table.clone(top)
	local full = if #top >= size then top[size].score else 0
	for _, player in players do
		local card = cards[player.userId]
		if card == nil then
			table.insert(rows, { userId = player.userId, score = player.score })
			continue
		end
		for _, ranked in card.heroes do
			-- Never above the player's own score: the card may be older than it.
			local score = if ranked.power > 0 then math.min(ranked.power, player.score) else player.score
			if score >= floor and score >= full then
				table.insert(rows, { userId = player.userId, score = score, heroId = ranked.hero.heroId })
			end
		end
	end
	table.sort(rows, above)
	while #rows > size do
		table.remove(rows)
	end
	return rows
end

-- Each row's rank: equal scores share one, and the next rank skips past them (1, 2, 2, 4).
function LeaderboardRules.ranks(rows: { Row }): { number }
	local ranks: { number } = {}
	for index, row in rows do
		local before = rows[index - 1]
		ranks[index] = if before and before.score == row.score then ranks[index - 1] else index
	end
	return ranks
end

local function commas(value: number): string
	local text = string.format("%.0f", value)
	local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if grouped:sub(1, 1) == "," then grouped:sub(2) else grouped
end

-- A board's number as the page shows it: 1,234,567, LV 57, WAVE 124, 123H 45M or VIP 7.
function LeaderboardRules.text(boardId: string, value: number): string
	if boardId == "Level" then
		return `LV {commas(value)}`
	elseif boardId == "Wave" then
		return `WAVE {commas(value)}`
	elseif boardId == "Vip" then
		return if value > 0 then `VIP {value}` else "NO VIP"
	elseif boardId == "Playtime" then
		local minutes = value // 60
		return if minutes >= 60 then `{commas(minutes // 60)}H {minutes % 60}M` else `{minutes}M`
	end
	return commas(value)
end

-- Seconds since a player was last here, in words.
function LeaderboardRules.ago(seconds: number): string
	local minutes = seconds // 60
	if minutes < 1 then
		return "JUST NOW"
	end
	local value, unit = minutes, "MINUTE"
	if minutes >= 60 * 24 then
		value, unit = minutes // (60 * 24), "DAY"
	elseif minutes >= 60 then
		value, unit = minutes // 60, "HOUR"
	end
	return `{commas(value)} {unit}{if value == 1 then "" else "S"} AGO`
end

-- A player's picture. Cards from before the border and crown could be picked have their own level's.
local function look(card: Card?): PlayerDataTypes.CardLook?
	if card == nil then
		return nil
	end
	local player = card.player
	return {
		icon = player.icon,
		vipBorder = player.vipBorder or player.vip,
		vipCrown = player.vipCrown or player.vip,
	}
end

-- Whether the VIP board says a player hides their level (only on a card for someone who sees it anyway).
local function hidden(boardId: string, card: Card?): boolean?
	return if boardId == "Vip" and card then card.player.vipHidden else nil
end

-- The hero with this id on a card, or its strongest for nil.
function LeaderboardRules.heroOn(card: Card?, heroId: string?): PlayerDataTypes.CardHero?
	for _, ranked in if card then card.heroes else {} do
		if heroId == nil or ranked.hero.heroId == heroId then
			return ranked.hero
		end
	end
	return nil
end

-- The hero for a row, on the HERO board: the one with this id, or the strongest.
local function rowHero(boardId: string, card: Card?, heroId: string?): RowHero?
	local hero = if boardId == "Hero" then LeaderboardRules.heroOn(card, heroId) else nil
	if hero == nil then
		return nil
	end
	local gear: { [GearTypes.Slot]: RowPiece } = {}
	for slot, piece in GearStats.worn(hero.gear, hero.heroId) do
		gear[slot] = { gearId = piece.gearId, quality = piece.quality, level = piece.level }
	end
	return {
		heroId = hero.heroId,
		ascended = hero.ascended,
		skin = hero.skin,
		level = hero.level,
		grade = hero.grade,
		bondLevel = hero.bondLevel,
		emblem = hero.emblem,
		gear = gear,
	}
end

-- The rows from place `from` of a board, for the player `userId` whose own score on it is `score`
-- (nil until their save is loaded). `cards` are the ones in so far, by user id: the rows' and
-- the player's own.
function LeaderboardRules.view(
	boardId: string,
	rows: { Row },
	from: number,
	cards: { [number]: Card },
	userId: number,
	score: number?
): BoardView
	local ranks = LeaderboardRules.ranks(rows)
	local shown: { RowView } = {}
	for index = from, math.min(from + LeaderboardConfig.PAGE - 1, #rows) do
		local row = rows[index]
		local card = cards[row.userId]
		table.insert(shown, {
			rank = ranks[index],
			userId = row.userId,
			value = LeaderboardRules.value(boardId, row.score),
			name = if card then card.player.displayName else nil,
			look = look(card),
			hero = rowHero(boardId, card, row.heroId),
			hidden = hidden(boardId, card),
		})
	end
	local mine = cards[userId]
	local rank: number? = nil
	for index, row in rows do
		if row.userId == userId then
			rank = ranks[index]
			break
		end
	end
	return {
		board = boardId,
		from = from,
		total = #rows,
		rows = shown,
		waiting = false,
		you = if score
			then {
				rank = rank,
				value = LeaderboardRules.value(boardId, score),
				look = look(mine),
				hero = rowHero(boardId, mine),
				hidden = hidden(boardId, mine),
			}
			else nil,
		last = if #rows >= LeaderboardConfig.SIZE then LeaderboardRules.value(boardId, rows[#rows].score) else nil,
	}
end

-- A stored hero with only what's in the game now, nil if the hero isn't.
local function cleanHero(raw: any): PlayerDataTypes.CardHero?
	if typeof(raw) ~= "table" or typeof(raw.heroId) ~= "string" or HeroDefinitions[raw.heroId] == nil then
		return nil
	end
	local gear = {}
	for _, piece in if typeof(raw.gear) == "table" then raw.gear else {} do
		if typeof(piece) == "table" and typeof(piece.gearId) == "string" and GearDefinitions[piece.gearId] then
			table.insert(gear, piece)
		end
	end
	return {
		heroId = raw.heroId,
		ascended = if raw.ascended == true then true else nil,
		skin = Skins.valid(raw.heroId, raw.skin),
		bondLevel = math.max(whole(raw.bondLevel, 1000), 1),
		level = math.max(whole(raw.level, 1000), 1),
		grade = whole(raw.grade, 1000),
		emblem = if typeof(raw.emblem) == "string" and EmblemDefinitions[raw.emblem] then raw.emblem else nil,
		gear = gear,
	}
end

-- A stored picture, or if it has none (cards from before everyone had one, or whose hero left the
-- game) the first hero on the card's team, or the picture of a player without heroes.
local function cleanIcon(raw: any, lead: PlayerDataTypes.CardHero?): PlayerDataTypes.CardIcon
	if typeof(raw) == "table" and typeof(raw.heroId) == "string" and HeroDefinitions[raw.heroId] then
		return {
			heroId = raw.heroId,
			ascended = if raw.ascended == true then true else nil,
			skin = Skins.valid(raw.heroId, raw.skin),
		}
	elseif lead then
		return { heroId = lead.heroId, ascended = lead.ascended, skin = lead.skin }
	end
	return { heroId = PlayerDataConfig.DEFAULT_ICON_HERO }
end

-- A stored card's best VIP season, nil for none.
local function cleanVipTitle(raw: any): number?
	return if VipSeason.titleText(raw) then raw else nil
end

-- A stored card's hidden VIP level, nil for none.
local function cleanHiddenVip(raw: any): { level: number, border: number, crown: number, title: number? }?
	local level = if typeof(raw) == "table" then whole(raw.level, VipRules.MAX_LEVEL) else 0
	return if level > 0
		then {
			level = level,
			border = VipRules.cleanLook(raw.border, "border", level),
			crown = VipRules.cleanLook(raw.crown, "crown", level),
			title = cleanVipTitle(raw.title),
		}
		else nil
end

-- A card as read from the DataStore, or nil if it's no good. Cards can be old: heroes, gear and pets
-- that have left the game since are taken out, so the page never meets one.
function LeaderboardRules.cleanCard(raw: any): Card?
	if typeof(raw) ~= "table" or typeof(raw.player) ~= "table" then
		return nil
	end
	local player = raw.player
	if typeof(player.userId) ~= "number" or typeof(player.name) ~= "string" then
		return nil
	end
	local team = {}
	for _, saved in if typeof(player.team) == "table" then player.team else {} do
		local hero = cleanHero(saved)
		if hero then
			table.insert(team, hero)
		end
	end
	local heroes: { RankedHero } = {}
	if typeof(raw.heroes) == "table" then
		for _, ranked in raw.heroes do
			local hero = if typeof(ranked) == "table" then cleanHero(ranked.hero) else nil
			if hero and #heroes < LeaderboardConfig.SIZE then
				table.insert(heroes, { hero = hero, power = whole(ranked.power, MAX_SCORE) })
			end
		end
	else
		-- A card from before the HERO board ranked every hero: the strongest only.
		local hero = cleanHero(raw.hero)
		if hero then
			table.insert(heroes, { hero = hero, power = 0 })
		end
	end
	local pet = player.pet
	local vip = whole(player.vip, 1000)
	return {
		player = {
			userId = player.userId,
			name = player.name,
			displayName = if typeof(player.displayName) == "string" then player.displayName else player.name,
			level = whole(player.level, MAX_SCORE),
			power = whole(player.power, MAX_SCORE),
			bestWave = whole(player.bestWave, MAX_SCORE),
			raidsWon = whole(player.raidsWon, MAX_SCORE),
			playtime = whole(player.playtime, MAX_SCORE),
			icon = cleanIcon(player.icon, team[1]),
			team = team,
			pet = if typeof(pet) == "table"
					and typeof(pet.petId) == "string"
					and PetDefinitions[pet.petId]
				then pet
				else nil,
			vip = vip,
			vipBorder = if player.vipBorder == nil then nil else VipRules.cleanLook(player.vipBorder, "border", vip),
			vipCrown = if player.vipCrown == nil then nil else VipRules.cleanLook(player.vipCrown, "crown", vip),
			vipTitle = cleanVipTitle(player.vipTitle),
			hiddenVip = cleanHiddenVip(player.hiddenVip),
			arena = ArenaRules.cleanTitle(player.arena),
		},
		heroes = heroes,
		seen = whole(raw.seen, MAX_SCORE),
	}
end

return LeaderboardRules
