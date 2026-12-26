--!strict
-- Doom Tokens in a player's save (docs/EMPEROR_GOD.md, "Doom Tokens"): the event's quests, what his wins pay, the
-- TOKEN SHOP and the crystals, worked out on plain save data. The numbers are in DoomTokens. Nothing is earned or
-- spent while the event is off. RewardsProgress.track counts the quests, RaidsProgress.finish the fights and
-- DoomService asks for the rest. (Progress uses this module, so giving a skin comes in as `giveSkin`.)
local Features = game:GetService("ReplicatedStorage").Features
local DoomTokens = require(Features.Events.DoomTokens)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(Features.Rewards.RewardsConfig)

type SaveData = PlayerDataTypes.SaveData
type DoomSave = PlayerDataTypes.DoomSave
type DoomView = PlayerDataTypes.DoomView
type Prize = DoomTokens.Prize
type GiveSkin = (data: SaveData, skinId: string) -> boolean

-- One opened crystal: its place in DoomTokens.CRYSTALS, and whether its skin was one the player had
-- (SKIN_AGAIN came in its place).
export type Pull = { index: number, again: boolean }

local DoomProgress = {}

function DoomProgress.newSave(): DoomSave
	return {
		run = 0,
		introSeen = false,
		tokens = 0,
		opened = 0,
		bought = {},
		day = 0,
		progress = {},
		claimed = {},
		bonus = false,
		won = 0,
		stock = {},
	}
end

local function whole(value: unknown): number
	-- 2^53: past it a number isn't exact any more. NaN fails the first test.
	return if typeof(value) == "number" and value >= 0 and value < 2 ^ 53 then math.floor(value) else 0
end

-- Whole numbers by id, for the ids `known` has.
local function numbers(value: unknown, known: (id: string) -> boolean): { [string]: number }
	local clean: { [string]: number } = {}
	if typeof(value) == "table" then
		for id: unknown, amount: unknown in value :: { [any]: any } do
			if typeof(id) == "string" and known(id) and whole(amount) > 0 then
				clean[id] = whole(amount)
			end
		end
	end
	return clean
end

local function isItem(id: string): boolean
	return DoomTokens.item(id) ~= nil
end

local function isQuest(id: string): boolean
	return DoomTokens.questById[id] ~= nil
end

-- A save's event part (anything), filled in and cleaned.
function DoomProgress.normalize(raw: unknown): DoomSave
	local loose = (if typeof(raw) == "table" then raw else {}) :: { [string]: any }
	local claimed: { [string]: boolean } = {}
	if typeof(loose.claimed) == "table" then
		for id: unknown, done: unknown in loose.claimed do
			if typeof(id) == "string" and isQuest(id) and done == true then
				claimed[id] = true
			end
		end
	end
	return {
		run = whole(loose.run),
		introSeen = loose.introSeen == true,
		tokens = whole(loose.tokens),
		opened = whole(loose.opened),
		bought = numbers(loose.bought, isItem),
		day = whole(loose.day),
		progress = numbers(loose.progress, isQuest),
		claimed = claimed,
		bonus = loose.bonus == true,
		won = whole(loose.won),
		stock = numbers(loose.stock, isItem),
	}
end

-- Pays the quests that are finished and not claimed (only `id`, or all for nil), and the bonus once all five
-- are. Returns the tokens.
local function pay(doom: DoomSave, id: string?): number
	local paid, left = 0, 0
	for _, quest in DoomTokens.questsForDay(doom.day) do
		if not doom.claimed[quest.id] then
			if (id == nil or id == quest.id) and (doom.progress[quest.id] or 0) >= quest.goal then
				doom.claimed[quest.id] = true
				paid += quest.tokens
			else
				left += 1
			end
		end
	end
	if left == 0 and not doom.bonus then
		doom.bonus = true
		paid += DoomTokens.QUEST_BONUS
	end
	doom.tokens += paid
	return paid
end

-- Starts the event over for a save from another run of it, and the day over for one from another day: what was
-- finished then and not claimed is paid first, so nobody loses a day to a forgotten CLAIM.
function DoomProgress.refresh(data: SaveData, now: number)
	if data.doom.run ~= DoomTokens.RUN then
		data.doom = DoomProgress.newSave()
		data.doom.run = DoomTokens.RUN
	end
	local doom = data.doom
	local today = RewardsConfig.dayOf(now)
	-- Only forward: two clocks a moment apart mustn't turn the same midnight twice.
	if today > doom.day then
		pay(doom, nil)
		doom.day = today
		doom.progress = {}
		doom.claimed = {}
		doom.bonus = false
		doom.won = 0
		doom.stock = {}
	end
end

-- Only acknowledge an intro the player's event view already offered. An acknowledgement
-- can't refresh quests, change currency or opt another player out of the movie.
function DoomProgress.seeIntro(data: SaveData, now: number)
	if data.doom.run == DoomTokens.RUN and DoomTokens.on(now) then
		data.doom.introSeen = true
	end
end

-- Counts `amount` of `stat` for the day's quests.
function DoomProgress.track(data: SaveData, stat: string, amount: number, now: number)
	if not DoomTokens.on(now) then
		return
	end
	DoomProgress.refresh(data, now)
	local doom = data.doom
	for _, quest in DoomTokens.questsForDay(doom.day) do
		if quest.stat == stat then
			doom.progress[quest.id] = math.min((doom.progress[quest.id] or 0) + amount, quest.goal)
		end
	end
end

-- A fight against him that ended. Returns the tokens it paid: a win's, as far as the day's cap goes.
function DoomProgress.fought(data: SaveData, won: boolean, difficulty: number, now: number): number
	if not DoomTokens.on(now) then
		return 0
	end
	DoomProgress.track(data, DoomTokens.FIGHTS, 1, now)
	local doom = data.doom
	local tokens = if won then math.clamp(DoomTokens.WIN_CAP - doom.won, 0, DoomTokens.WIN[difficulty] or 0) else 0
	doom.won += tokens
	doom.tokens += tokens
	return tokens
end

-- Claims a finished quest of today (nil: every one). Returns the tokens, or nil and why not.
function DoomProgress.claim(data: SaveData, id: string?, now: number): (number?, string)
	if not DoomTokens.on(now) then
		return nil, DoomTokens.offReason(now)
	end
	DoomProgress.refresh(data, now)
	local paid = pay(data.doom, id)
	if paid == 0 then
		return nil, "NOTHING TO CLAIM YET"
	end
	return paid, ""
end

-- Puts a prize in the save. Returns false for a skin the player has: SKIN_AGAIN came instead.
local function give(data: SaveData, prize: Prize, giveSkin: GiveSkin): boolean
	if prize.skin and not giveSkin(data, prize.skin) then
		give(data, DoomTokens.SKIN_AGAIN, giveSkin)
		return false
	end
	data.mythicTokens += prize.mythicTokens or 0
	data.eggs += prize.eggs or 0
	data.gems += prize.gems or 0
	data.ore += prize.ore or 0
	data.emblemTokens += prize.emblemTokens or 0
	return true
end

-- Buys one of the TOKEN SHOP's items (`id`: anything a client sent). Returns it, or nil and why not.
function DoomProgress.buy(data: SaveData, id: unknown, now: number, giveSkin: GiveSkin): (DoomTokens.Item?, string)
	local item = DoomTokens.item(id)
	if item == nil then
		return nil, "THAT ISN'T IN THE SHOP"
	elseif not DoomTokens.on(now) then
		return nil, DoomTokens.offReason(now)
	end
	DoomProgress.refresh(data, now)
	local doom = data.doom
	local counts = if item.daily then doom.stock else doom.bought
	local count = counts[item.id] or 0
	if item.prize.skin and data.skins[item.prize.skin] then
		return nil, "YOU HAVE THIS SKIN ALREADY"
	elseif count >= item.limit then
		return nil, if item.daily then "SOLD OUT UNTIL TOMORROW" else "SOLD OUT"
	elseif doom.tokens < item.cost then
		return nil, "NOT ENOUGH DOOM TOKENS"
	end
	doom.tokens -= item.cost
	counts[item.id] = count + 1
	give(data, item.prize, giveSkin)
	return item, ""
end

-- Opens one crystal or CRYSTAL_MANY (`count`: anything a client sent). Returns what was in them, or nil and why
-- not.
function DoomProgress.open(
	data: SaveData,
	count: unknown,
	rng: Random,
	now: number,
	giveSkin: GiveSkin
): ({ Pull }?, string)
	if count ~= 1 and count ~= DoomTokens.CRYSTAL_MANY then
		return nil, "THAT CAN'T BE OPENED"
	elseif not DoomTokens.on(now) then
		return nil, DoomTokens.offReason(now)
	end
	DoomProgress.refresh(data, now)
	local doom = data.doom
	local crystals = count :: number
	local cost = DoomTokens.CRYSTAL_COST * crystals
	if doom.tokens < cost then
		return nil, "NOT ENOUGH DOOM TOKENS"
	end
	doom.tokens -= cost
	doom.opened += crystals
	local pulls: { Pull } = {}
	for _ = 1, crystals do
		local index = DoomTokens.crystalAt(rng:NextNumber())
		table.insert(pulls, { index = index, again = not give(data, DoomTokens.CRYSTALS[index].prize, giveSkin) })
	end
	return pulls, ""
end

-- Tokens bought with Robux. Returns them and the Infinity Gems that come instead once the event is over (the
-- tokens would be worth nothing).
function DoomProgress.bought(data: SaveData, pack: DoomTokens.Pack, now: number): (number, number)
	if not DoomTokens.on(now) then
		local gems = pack.price * DoomTokens.LATE_INFINITY_GEMS
		data.infinityGems += gems
		return 0, gems
	end
	DoomProgress.refresh(data, now)
	data.doom.tokens += pack.tokens
	return pack.tokens, 0
end

-- What the event's screen shows, or nil while it's off.
function DoomProgress.view(data: SaveData, now: number): DoomView?
	if not DoomTokens.on(now) then
		return nil
	end
	DoomProgress.refresh(data, now)
	local doom = data.doom
	local claimable = 0
	for _, quest in DoomTokens.questsForDay(doom.day) do
		if not doom.claimed[quest.id] and (doom.progress[quest.id] or 0) >= quest.goal then
			claimable += 1
		end
	end
	return {
		introSeen = doom.introSeen,
		tokens = doom.tokens,
		opened = doom.opened,
		bought = table.clone(doom.bought),
		day = doom.day,
		progress = table.clone(doom.progress),
		claimed = table.clone(doom.claimed),
		won = doom.won,
		stock = table.clone(doom.stock),
		claimable = claimable,
	}
end

return DoomProgress
