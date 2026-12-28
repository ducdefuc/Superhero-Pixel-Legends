--!strict
-- The VIP seasons' rules (VipSeasonConfig, docs/VIP_SEASONS.md), on plain data so they stay testable: anything with
-- `passes` and `vip` tables (the save or the client's PlayerView) answers. `now` is the arena's time
-- (Server/Arena/ArenaClock; VipSeason.now on a screen).
--
-- Spending counts for everyone. The VIP pass opens the rewards and puts the player on the ladder: bought later in the
-- season it opens what they've reached already.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local EventOffers = require(script.Parent.EventOffers)
local ShopConfig = require(script.Parent.ShopConfig)
local Config = require(script.Parent.VipSeasonConfig)

type Save = Config.Save
type Reward = Config.Reward
type Prize = Config.Prize

export type Clock = {
	-- Whether the seasons have started.
	open: boolean,
	-- This season, or the first one before it starts.
	season: number,
	startsAt: number,
	endsAt: number,
}

-- What a season that ended gave by itself: the rewards reached but not claimed (their places in REWARDS), and what
-- the ladder holds for the player, nil if they aren't on it.
export type Ended = { season: number, rewards: { number }, infinityGems: number, gems: number, value: number? }

-- One of a finished season's highest, as the store keeps them.
export type Winner = { userId: number, points: number }

-- What a season's place gave.
export type Won = { season: number, place: number, gems: number, look: number? }

-- A row of TOP SPENDERS. It never says what anyone spent. `hidden`: they hide their VIP (nothing else is in it then).
export type TopRow = {
	place: number,
	name: string?,
	look: PlayerDataTypes.CardLook?,
	hidden: boolean?,
	me: boolean?,
}
-- `place`: the player's own, nil if they aren't among the ones read off the ladder.
export type TopView = { season: number, rows: { TopRow }, place: number? }

local REWARDS, PRIZES, LOOKS = Config.REWARDS, Config.PRIZES, Config.LOOKS
local LENGTH = ArenaConfig.SEASON_WEEKS * ArenaConfig.WEEK
local SEASON_ONE = ArenaConfig.SEASON_ONE :: number
-- What a point is worth on the ladder: more than a season has seconds, so the ones left say who was first.
local TIES = 4000000
-- A look is its season times this, and its kind.
local PER_SEASON = 100

local VipSeason = {}

-- The arena's time on a screen. Studio can move it on (ArenaClock.skip).
function VipSeason.now(): number
	local offset = workspace:GetAttribute("ArenaClockOffset")
	return workspace:GetServerTimeNow() + (if typeof(offset) == "number" then offset else 0)
end

function VipSeason.clock(now: number): Clock
	local season = math.max(math.floor((now - SEASON_ONE) / LENGTH) + 1, Config.FIRST)
	local startsAt = SEASON_ONE + (season - 1) * LENGTH
	return { open = now >= startsAt, season = season, startsAt = startsAt, endsAt = startsAt + LENGTH }
end

-- When that season ends.
function VipSeason.endOf(season: number): number
	return SEASON_ONE + season * LENGTH
end

function VipSeason.newSave(): Save
	return {
		season = 0,
		points = 0,
		passPoints = {},
		reachedAt = 0,
		claimed = {},
		counted = {},
		awaiting = {},
		skinPicks = 0,
		looks = {},
	}
end

local function saveOf(owner: any): Save?
	local vip = if owner then owner.vip else nil
	local save = if typeof(vip) == "table" then vip.season else nil
	return if typeof(save) == "table" then save else nil
end

local function hasPass(owner: any): boolean
	return owner ~= nil and typeof(owner.passes) == "table" and owner.passes.VIP ~= nil
end

-- The points of the season the save is in.
local function total(owner: any, save: Save): number
	local points = save.points
	for passId, robux in save.passPoints do
		if owner.passes[passId] == "Bought" then
			points += robux
		end
	end
	return points
end

-- The save's part if it's in the season that runs now.
local function running(owner: any, now: number): Save?
	local save = saveOf(owner)
	local clock = VipSeason.clock(now)
	return if save and clock.open and save.season == clock.season then save else nil
end

-- What the player spent this season, counted with or without the VIP pass.
function VipSeason.points(owner: any, now: number): number
	local save = running(owner, now)
	return if save then total(owner, save) else 0
end

function VipSeason.isClaimed(owner: any, index: number, now: number): boolean
	local save = running(owner, now)
	return save ~= nil and table.find(save.claimed, index) ~= nil
end

-- The first reward that can be claimed, by its place in REWARDS, or nil.
function VipSeason.claimable(owner: any, now: number): number?
	local save = running(owner, now)
	if save == nil or not hasPass(owner) then
		return nil
	end
	local points = total(owner, save)
	for index, reward in REWARDS do
		if points >= reward.robux and table.find(save.claimed, index) == nil then
			return index
		end
	end
	return nil
end

-- How many skins the player can still pick.
function VipSeason.skinPicks(owner: any): number
	local save = saveOf(owner)
	return if save then save.skinPicks else 0
end

-- Whether something waits on the SEASON REWARDS page.
function VipSeason.waiting(owner: any, now: number): boolean
	return VipSeason.skinPicks(owner) > 0 or VipSeason.claimable(owner, now) ~= nil
end

-- The looks ---------------------------------------------------------------------------------------

-- Which look `id` is and its season, nil if there's none like it.
function VipSeason.lookOf(id: unknown): (Config.LookKind?, number)
	if typeof(id) ~= "number" or id ~= id or id % 1 ~= 0 or id >= 1e6 then
		return nil, 0
	end
	local season = id // PER_SEASON
	return if season >= Config.FIRST then LOOKS[id % PER_SEASON] else nil, season
end

function VipSeason.look(season: number, kind: number): number
	return season * PER_SEASON + kind
end

-- Whether `id` goes in that slot.
function VipSeason.fits(id: unknown, slot: Config.Slot): boolean
	local kind = VipSeason.lookOf(id)
	return kind ~= nil and kind.slot == slot
end

function VipSeason.owns(owner: any, id: number): boolean
	local save = saveOf(owner)
	return save ~= nil and table.find(save.looks, id) ~= nil
end

-- The player's borders or crowns, newest season first and a champion's before that season's others.
function VipSeason.looksFor(owner: any, slot: Config.Slot): { number }
	local save = saveOf(owner)
	local looks: { number } = {}
	for _, id in if save then save.looks else {} do
		if VipSeason.fits(id, slot) then
			table.insert(looks, id)
		end
	end
	table.sort(looks, function(a: number, b: number): boolean
		return a > b
	end)
	return looks
end

-- The best place the player ever won, as its crown's look, the newest of them; 0 for none.
function VipSeason.champion(owner: any): number
	local save = saveOf(owner)
	local best, bestPlace = 0, math.huge
	for _, id in if save then save.looks else {} do
		local kind = VipSeason.lookOf(id)
		local place = if kind then kind.place else nil
		if place and (place < bestPlace or (place == bestPlace and id > best)) then
			best, bestPlace = id, place
		end
	end
	return best
end

-- What the player card says of the seasons: the best place won, or the newest season title. 0 for nothing.
function VipSeason.title(owner: any): number
	local champion = VipSeason.champion(owner)
	return if champion > 0 then champion else VipSeason.looksFor(owner, "title")[1] or 0
end

local PLACES = { "1ST PLACE", "2ND PLACE", "3RD PLACE" }

function VipSeason.titleText(id: number): string?
	local kind, season = VipSeason.lookOf(id)
	if kind == nil then
		return nil
	end
	return if kind.place then `SEASON {season} - {PLACES[kind.place]}` else `SEASON {season} HERO`
end

-- The seasons' colors go round (VipSeasonConfig.THEMES).
function VipSeason.themeIndex(season: number): number
	return (season - Config.FIRST) % #Config.THEMES + 1
end

function VipSeason.theme(season: number): Config.Theme
	return Config.THEMES[VipSeason.themeIndex(season)]
end

-- The color a look's words are in: a champion's place, or its season's.
function VipSeason.colorOf(id: number): Color3
	local kind, season = VipSeason.lookOf(id)
	return if kind and kind.place then Config.PLACE_COLORS[kind.place] else VipSeason.theme(season).light
end

-- Gives a look and puts it on. A champion's crown isn't taken off for a season's, and neither is a season's animated
-- look for its plain one, claimed after it (the later look has the higher number).
local function giveLook(data: any, save: Save, id: number)
	if table.find(save.looks, id) then
		return
	end
	table.insert(save.looks, id)
	local kind = LOOKS[id % PER_SEASON]
	if kind.slot == "border" then
		data.vip.border = math.max(data.vip.border, id)
	elseif kind.slot == "crown" then
		local worn = VipSeason.lookOf(data.vip.crown)
		if kind.place then
			data.vip.crown = id
		elseif worn == nil or worn.place == nil then
			data.vip.crown = math.max(data.vip.crown, id)
		end
	end
end

-- Spending ----------------------------------------------------------------------------------------

-- Counts `robux` spent on a developer product. The save has to be in this season (roll).
function VipSeason.addRobux(data: any, robux: number, now: number)
	local save = running(data, now)
	if save and robux > 0 then
		save.points += math.floor(robux)
		save.reachedAt = math.floor(now)
	end
end

-- Counts the gamepasses bought since the last time, each once: one that Roblox lost sight of for a while isn't
-- bought again. `bought` is a pass whose purchase just went through, which counts whatever was before.
function VipSeason.syncPasses(data: any, now: number, bought: string?)
	local save = saveOf(data)
	if save == nil then
		return
	end
	for passId, how in data.passes do
		local pass = ShopConfig.PASSES[passId]
		if how ~= "Bought" or pass == nil then
			continue
		end
		local known = table.find(save.counted, passId) ~= nil
		if not known then
			table.insert(save.counted, passId)
		end
		if (not known or passId == bought) and running(data, now) and save.passPoints[passId] == nil then
			save.passPoints[passId] = pass.price
			save.reachedAt = math.floor(now)
		end
	end
end

-- The rewards ---------------------------------------------------------------------------------------

local function give(data: any, save: Save, index: number)
	local reward = REWARDS[index]
	table.insert(save.claimed, index)
	data.infinityGems += reward.infinityGems
	data.gems += reward.gems or 0
	data.mythicTokens += reward.mythicTokens or 0
	for _, kind in reward.looks or {} do
		giveLook(data, save, VipSeason.look(save.season, kind))
	end
	if reward.skin then
		save.skinPicks += 1
	end
end

-- Gives reward `index` (straight from the client). Returns it, or nil if it isn't the player's to claim.
function VipSeason.claim(data: any, index: unknown, now: number): Reward?
	local save = running(data, now)
	if save == nil or typeof(index) ~= "number" or not hasPass(data) then
		return nil
	end
	local reward = REWARDS[index]
	if reward == nil or total(data, save) < reward.robux or table.find(save.claimed, index) then
		return nil
	end
	give(data, save, index)
	return reward
end

-- The skins a pick can be: the ones the shop always sells.
function VipSeason.skinChoices(): { string }
	local skins: { string } = {}
	for _, offer in EventOffers.LIST do
		if offer.skin and EventOffers.tabOf(offer) == EventOffers.SKINS_TAB then
			table.insert(skins, offer.skin)
		end
	end
	return skins
end

-- Uses a pick on that skin (straight from the client); `giveSkin` puts the sealed copy in (Progress.giveSkinItem).
function VipSeason.pickSkin(data: any, skinId: unknown, giveSkin: (data: any, skinId: string) -> ()): boolean
	local save = saveOf(data)
	if save == nil or save.skinPicks < 1 or typeof(skinId) ~= "string" then
		return false
	end
	if table.find(VipSeason.skinChoices(), skinId) == nil then
		return false
	end
	save.skinPicks -= 1
	giveSkin(data, skinId)
	return true
end

-- The ladder -----------------------------------------------------------------------------------------

-- What the ladder holds for `points` reached at that time: more points are ahead, and the ones who had them first on
-- the same.
function VipSeason.valueOf(points: number, reachedAt: number, season: number): number
	local since = math.clamp(math.floor(reachedAt - (VipSeason.endOf(season) - LENGTH)), 0, TIES - 1)
	return points * TIES + (TIES - 1 - since)
end

function VipSeason.pointsOf(value: number): number
	return value // TIES
end

local function ladderValue(data: any, save: Save): number?
	local points = total(data, save)
	return if points > 0 and hasPass(data) then VipSeason.valueOf(points, save.reachedAt, save.season) else nil
end

-- What the ladder should hold for the player now, nil if they aren't on it (no VIP pass, or nothing spent).
function VipSeason.ladder(data: any, now: number): number?
	local save = running(data, now)
	return if save then ladderValue(data, save) else nil
end

-- What place `place` wins with `points`: its own prize, or the best one further down the points are enough for.
function VipSeason.prizeFor(place: number, points: number): Prize?
	for _, prize in PRIZES do
		if place <= prize.to and points >= prize.least then
			return prize
		end
	end
	return nil
end

-- The season's end --------------------------------------------------------------------------------------

-- Brings the save into the season that runs now. If its last one is over, the rewards it reached come by themselves
-- (with the VIP pass) and its place is waited for (settle). Returns what that gave, or nil if nothing ended.
function VipSeason.roll(data: any, now: number): Ended?
	local save = saveOf(data)
	local clock = VipSeason.clock(now)
	if save == nil or not clock.open or save.season >= clock.season then
		return nil
	end
	local ended: Ended? = nil
	if save.season > 0 then
		local gems, infinityGems = data.gems, data.infinityGems
		local points = total(data, save)
		local rewards: { number } = {}
		for index, reward in REWARDS do
			if hasPass(data) and points >= reward.robux and table.find(save.claimed, index) == nil then
				give(data, save, index)
				table.insert(rewards, index)
			end
		end
		local value = ladderValue(data, save)
		if value then
			table.insert(save.awaiting, save.season)
		end
		ended = {
			season = save.season,
			rewards = rewards,
			infinityGems = data.infinityGems - infinityGems,
			gems = data.gems - gems,
			value = value,
		}
	end
	save.season = clock.season
	save.points = 0
	save.passPoints = {}
	save.reachedAt = 0
	save.claimed = {}
	return ended
end

-- Whether that season's winners can be looked up: its last points are in.
function VipSeason.settled(season: number, now: number): boolean
	return now >= VipSeason.endOf(season) + Config.SETTLE_AFTER
end

-- Gives the player what their place in a finished season won, once: `winners` are its highest, highest first. Returns
-- it, or nil if they won nothing.
function VipSeason.settle(data: any, season: number, winners: { Winner }, userId: number): Won?
	local save = saveOf(data)
	local waiting = if save then table.find(save.awaiting, season) else nil
	if save == nil or waiting == nil then
		return nil
	end
	table.remove(save.awaiting, waiting)
	for place, winner in winners do
		if winner.userId ~= userId then
			continue
		end
		local prize = VipSeason.prizeFor(place, winner.points)
		if prize == nil then
			return nil
		end
		data.gems += prize.gems
		-- A crown is only its own place's, so there's one of each.
		local look = if prize.crown and place == prize.from then VipSeason.look(season, prize.crown) else nil
		if look then
			giveLook(data, save, look)
		end
		return { season = season, place = place, gems = prize.gems, look = look }
	end
	return nil
end

-- The save's part -----------------------------------------------------------------------------------------

local function whole(value: unknown, most: number): number
	if typeof(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, most)
end

-- The whole numbers of `list` that pass `ok`, each once.
local function numbers(list: unknown, ok: (number) -> boolean): { number }
	local clean: { number } = {}
	for _, value in if typeof(list) == "table" then list :: { unknown } else {} do
		if typeof(value) == "number" and value % 1 == 0 and ok(value) and table.find(clean, value) == nil then
			table.insert(clean, value)
		end
	end
	return clean
end

-- A save's part (anything), filled in and cleaned. A pass the save has already was bought before now: it's only
-- noted, so nobody starts a season with what they spent long ago.
function VipSeason.normalize(value: unknown, passes: { [string]: string }): Save
	local raw = (if typeof(value) == "table" then value else {}) :: { [string]: any }
	local save = VipSeason.newSave()
	save.season = whole(raw.season, 1e4)
	if save.season < Config.FIRST then
		save.season = 0
	else
		save.points = whole(raw.points, 1e9)
		save.reachedAt = whole(raw.reachedAt, 1e12)
		save.claimed = numbers(raw.claimed, function(index: number): boolean
			return REWARDS[index] ~= nil
		end)
		for passId, robux in if typeof(raw.passPoints) == "table" then raw.passPoints else {} do
			if ShopConfig.PASSES[passId] then
				save.passPoints[passId] = whole(robux, 1e6)
			end
		end
	end
	for _, passId in if typeof(raw.counted) == "table" then raw.counted else {} do
		if ShopConfig.PASSES[passId] and table.find(save.counted, passId) == nil then
			table.insert(save.counted, passId)
		end
	end
	for passId, how in passes do
		if how == "Bought" and ShopConfig.PASSES[passId] and table.find(save.counted, passId) == nil then
			table.insert(save.counted, passId)
		end
	end
	save.awaiting = numbers(raw.awaiting, function(season: number): boolean
		return season >= Config.FIRST and season < 1e4
	end)
	save.skinPicks = whole(raw.skinPicks, 1000)
	save.looks = numbers(raw.looks, function(id: number): boolean
		return VipSeason.lookOf(id) ~= nil
	end)
	return save
end

-- A copy, for the player's screen and admin mode's save.
function VipSeason.copy(save: Save): Save
	local copy = table.clone(save)
	copy.passPoints = table.clone(save.passPoints)
	copy.claimed = table.clone(save.claimed)
	copy.counted = table.clone(save.counted)
	copy.awaiting = table.clone(save.awaiting)
	copy.looks = table.clone(save.looks)
	return copy
end

return VipSeason
