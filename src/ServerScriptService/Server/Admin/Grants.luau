--!strict
-- What an admin's grant does to a save (docs/ADMIN_PANEL.md), on plain save data so it can be tested on its own. The grant
-- has been through GrantCatalog.check. `refusal` says why a save can't take it, `give` gives it, and `arrive` does both
-- once: a grant whose id the save has already had gives nothing.
--
-- A product gives what buying it gives, but it isn't a purchase: no VIP XP, no points for the VIP season, nothing in the
-- purchase log, and an Infinity Gem pack neither gets the first buy's double nor uses it up. What a second receipt would
-- turn into Infinity Gems (a pass they have, an upgrade past the last) is refused instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Features = ReplicatedStorage.Features

local ArenaConfig = require(Features.Arena.ArenaConfig)
local AuctionConfig = require(Features.Auction.AuctionConfig)
local DoomTokens = require(Features.Events.DoomTokens)
local NewYearConfig = require(Features.Events.NewYearConfig)
local EventClock = require(Features.Events.EventClock)
local EventOffers = require(Features.Shop.EventOffers)
local GearConfig = require(Features.Gear.GearConfig)
local GrantCatalog = require(Features.Admin.GrantCatalog)
local GuildConfig = require(Features.Guild.GuildConfig)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local HeroPassRules = require(Features.HeroPass.HeroPassRules)
local LootBags = require(Features.Bag.LootBags)
local Passes = require(Features.Shop.Passes)
local PetConfig = require(Features.Pets.PetConfig)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local RaidsRules = require(Features.Raids.RaidsRules)
local ShopConfig = require(Features.Shop.ShopConfig)
local SummonConfig = require(Features.Summon.SummonConfig)
local Server = script.Parent.Parent
local ArenaProgress = require(Server.Arena.ArenaProgress)
local Armory = require(Server.Gear.Armory)
local DoomProgress = require(Server.Events.DoomProgress)
local GuildProgress = require(Server.Guild.GuildProgress)
local NewYearProgress = require(Server.Events.NewYearProgress)
local Hatching = require(Server.Pets.Hatching)
local HeroPassProgress = require(Server.HeroPass.HeroPassProgress)
local OfferGrant = require(Server.Shop.OfferGrant)
local Progress = require(Server.PlayerData.Progress)
local Summoning = require(Server.Summon.Summoning)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type Grant = GrantCatalog.Grant

export type Context = {
	-- The event's clock (server time), and the arena's and guilds' (ArenaClock).
	now: number,
	seasonNow: number,
	-- Whether Roblox keeps paid random items from the player (ShopService.restricted); nil if it isn't known here.
	restricted: boolean?,
	random: Random,
}

-- What became of a grant in the save: given, given before (the same id), waiting for room, waiting for Roblox to say
-- what their region allows, or not given at all.
export type Outcome = "Given" | "Repeat" | "Waiting" | "Unknown" | "Failed"

local Grants = {}

-- How many of the latest grants a save remembers: a message can only come again soon after the first.
Grants.KEPT = 100

-- "Pack:Vault" as "Pack" and "Vault"; "HeroPass" as itself and "".
local function split(id: string): (string, string)
	local at = string.find(id, ":", 1, true)
	if at == nil then
		return id, ""
	end
	return string.sub(id, 1, at - 1), string.sub(id, at + 1)
end

local function byId(list: { any }, id: string): any
	for _, entry in list do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- Whether it's one of Roblox's paid random items, which some regions don't allow (ShopService.maySell).
function Grants.isRandomItem(grant: Grant): boolean
	local passId = if grant.kind == "Pass" then grant.id else nil
	if grant.kind == "Product" then
		local kind, id = split(grant.id)
		if kind == "SuperLuck" or kind == "Fireworks" then
			return true
		end
		passId = if kind == "Upgrade" then id else nil
	end
	return passId ~= nil and ShopConfig.PASSES[passId].randomItem == true
end

local function room(free: number, count: number, place: string): (string?, boolean)
	if free >= count then
		return nil, false
	elseif free <= 0 then
		return `THEIR {place} IS FULL`, true
	end
	return `THEIR {place} HAS ROOM FOR ONLY {free} MORE`, true
end

local function productRefusal(data: SaveData, grant: Grant, context: Context): string?
	local kind, id = split(grant.id)
	if kind == "HeroPass" then
		HeroPassProgress.refresh(data)
		return if data.heroPass.owned then "THEY HAVE THE HERO PASS ALREADY" else nil
	elseif kind == "HeroPassSkip" then
		HeroPassProgress.refresh(data)
		if not data.heroPass.owned then
			return "THEY DON'T HAVE THE HERO PASS"
		end
		local left = #HeroPassRules.current().tiers - (HeroPassRules.tier(data.heroPass))
		if left < 1 then
			return "THEY REACHED EVERY TIER ALREADY"
		end
		return if grant.count > left then `THEY HAVE ONLY {left} TIERS LEFT` else nil
	elseif kind == "GuildElite" then
		local clock = GuildProgress.refresh(data, context.seasonNow, Progress.giveSkinItem)
		if not clock.open then
			return "THE GUILDS' SEASON ISN'T OPEN"
		elseif data.guild.id == "" then
			return "THEY AREN'T IN A GUILD"
		end
		return if data.guild.elite then "THEY HAVE ELITE ALREADY" else nil
	elseif kind == "Upgrade" then
		if not Passes.has(data, id) then
			return `THEY DON'T HAVE {ShopConfig.PASSES[id].name}`
		end
		local left = ShopConfig.UPGRADES_MOST - Passes.upgrades(data, id)
		if left < 1 then
			return "THEY HAVE EVERY UPGRADE ALREADY"
		end
		return if grant.count > left then `THEY CAN HAVE ONLY {left} MORE` else nil
	elseif kind == "AuctionSlot" then
		local left = AuctionConfig.MAX_SLOTS - AuctionConfig.FREE - data.auction.slots
		if left < 1 then
			return "THEY HAVE EVERY SLOT ALREADY"
		end
		return if grant.count > left then `THEY CAN HAVE ONLY {left} MORE` else nil
	elseif kind == "Tokens" and not DoomTokens.on(context.now) then
		return DoomTokens.offReason(context.now)
	elseif kind == "Fireworks" and not NewYearConfig.on(context.now) then
		return NewYearConfig.offReason(context.now)
	elseif kind == "SuperLuck" and not EventClock.on(EventOffers.REFILL.event, context.now) then
		return "THE EVENT ISN'T ON"
	end
	return nil
end

-- Why the save can't take the grant now, or nil if it can; and whether it's only for want of room, so it can wait.
function Grants.refusal(data: SaveData, grant: Grant, context: Context): (string?, boolean)
	if context.restricted == true and Grants.isRandomItem(grant) then
		return "NOT AVAILABLE IN THEIR REGION", false
	end
	if grant.kind == "Gear" then
		return room(Passes.gearBag(data) - #data.gear - #data.raids.pending, grant.count, "GEAR BAG")
	elseif grant.kind == "Pet" then
		return room(Passes.petStorage(data) - #data.pets, grant.count, "PET BAG")
	elseif grant.kind == "Hero" then
		if SummonConfig.isHeroItem(HeroDefinitions[grant.id].rarity) then
			return nil, false
		end
		-- One copy unlocks them, each one after that is a grade.
		local hero = data.heroes[grant.id]
		local left = SummonConfig.MAX_GRADE - (if hero then hero.grade else -1)
		if left < 1 then
			return `THEY HAVE THIS HERO AT +{SummonConfig.MAX_GRADE} ALREADY`, false
		end
		return if grant.count > left then `ONLY {left} MORE TAKE THIS HERO TO +{SummonConfig.MAX_GRADE}` else nil, false
	elseif grant.kind == "Currency" and grant.id == "DoomTokens" and not DoomTokens.on(context.now) then
		return DoomTokens.offReason(context.now), false
	elseif grant.kind == "Currency" and grant.id == "Fireworks" and not NewYearConfig.on(context.now) then
		return NewYearConfig.offReason(context.now), false
	elseif grant.kind == "Product" then
		return productRefusal(data, grant, context), false
	end
	return nil, false
end

-- A quality anywhere in `grade`'s band, as a drop of that grade has.
local function qualityOf(bands: { { grade: string, from: number } }, grade: string?, random: Random): number
	local above = 1
	for _, band in bands do
		if band.grade == grade then
			local quality = band.from + (above - band.from) * random:NextNumber()
			-- Never the next band's first (rounding).
			return if above < 1 then math.min(quality, above - 1e-9) else quality
		end
		above = band.from
	end
	return 0
end

local function giveDoomTokens(data: SaveData, count: number, now: number)
	-- Refreshed first: tokens of another run of the event would be thrown away.
	DoomProgress.refresh(data, now)
	data.doom.tokens += count
end

local simple: { [string]: (data: SaveData, count: number, context: Context) -> () } = {
	Gems = function(data, count)
		data.gems += count
		GemFlow.note(data, "Gems", count, "Admin")
	end,
	InfinityGems = function(data, count)
		data.infinityGems += count
		GemFlow.note(data, "Infinity Gems", count, "Admin")
	end,
	EmblemTokens = function(data, count)
		data.emblemTokens += count
	end,
	MythicTokens = function(data, count)
		data.mythicTokens += count
	end,
	ArenaTokens = function(data, count, context)
		-- Refreshed first, so a season that ended meanwhile doesn't count these as its own.
		ArenaProgress.refresh(data, context.seasonNow, Progress.giveSkinItem)
		data.arena.tokens += count
	end,
	GuildTokens = function(data, count)
		data.guild.tokens += count
	end,
	DoomTokens = function(data, count, context)
		giveDoomTokens(data, count, context.now)
	end,
	Fireworks = function(data, count)
		NewYearProgress.add(data, count)
	end,
	Egg = function(data, count)
		data.eggs += count
	end,
	SmallScroll = function(data, count)
		data.scrolls.small += count
	end,
	MediumScroll = function(data, count)
		data.scrolls.medium += count
	end,
	LargeScroll = function(data, count)
		data.scrolls.large += count
	end,
	LuckyRecruit = function(data, count)
		data.luckyRecruits += count
	end,
	ArenaTicket = function(data, count)
		data.arenaTickets += count
	end,
	BossTicket = function(data, count)
		data.guild.tickets += count
	end,
	Ore = function(data, count)
		data.ore += count
	end,
	CelestialSeeds = function(data, count)
		data.bossRush.seeds += count
	end,
}

-- What one of each product gives.
local products: { [string]: (data: SaveData, id: string, context: Context) -> () } = {
	Pack = function(data, id)
		local gems = byId(ShopConfig.PACKS, id).gems
		data.infinityGems += gems
		GemFlow.note(data, "Infinity Gems", gems, "Admin")
	end,
	Offer = function(data, id)
		OfferGrant.give(data, EventOffers.get(id) :: EventOffers.Offer)
	end,
	HeroPass = function(data)
		assert(HeroPassProgress.unlock(data, HeroPassRules.current()), "the hero pass was theirs")
	end,
	HeroPassSkip = function(data)
		assert(HeroPassProgress.skip(data), "no tier was left to skip")
	end,
	GuildElite = function(data)
		assert(GuildProgress.unlockElite(data), "ELITE was theirs")
	end,
	Upgrade = function(data, id)
		data.passUpgrades[id] = (data.passUpgrades[id] or 0) + 1
	end,
	Tickets = function(data, id)
		data.arenaTickets += byId(ArenaConfig.TICKET_PACKS, id).tickets
	end,
	BossTickets = function(data, id)
		data.guild.tickets += byId(GuildConfig.TICKET_PACKS, id).tickets
	end,
	Tokens = function(data, id, context)
		giveDoomTokens(data, byId(DoomTokens.PACKS, id).tokens, context.now)
	end,
	Fireworks = function(data, id)
		NewYearProgress.add(data, byId(NewYearConfig.PACKS, id).fireworks)
	end,
	SuperLuck = function(data)
		RaidsRules.addLuck(data.raids, EventOffers.REFILL.fights)
	end,
	AuctionSlot = function(data)
		data.auction.slots += 1
	end,
}

-- Whether the catalog's entry has something here that gives it (the tests ask).
function Grants.known(kind: string, id: string): boolean
	if kind == "Product" then
		return products[(split(id))] ~= nil
	elseif kind == "Currency" then
		return simple[id] ~= nil
	elseif kind == "Item" then
		return simple[id] ~= nil or LootBags.byId[id] ~= nil
	end
	return true
end

-- Gives all of it. Only after `refusal` found nothing, without a yield between them.
function Grants.give(data: SaveData, grant: Grant, context: Context)
	local id, count = grant.id, grant.count
	if grant.kind == "Gear" then
		for _ = 1, count do
			assert(Armory.give(data, id, qualityOf(GearConfig.GRADES, grant.grade, context.random)), "no room")
		end
	elseif grant.kind == "Pet" then
		for _ = 1, count do
			assert(Hatching.give(data, id, qualityOf(PetConfig.GRADES, grant.grade, context.random)), "no room")
		end
	elseif grant.kind == "Hero" then
		for _ = 1, count do
			Summoning.giveHero(data, id)
		end
	elseif grant.kind == "Pass" then
		for _ = 1, count do
			Progress.givePassItem(data, id)
		end
	elseif grant.kind == "Product" then
		local kind, rest = split(id)
		for _ = 1, count do
			products[kind](data, rest, context)
		end
	elseif simple[id] then
		simple[id](data, count, context)
	elseif LootBags.byId[id] then
		LootBags.add(data, id, count)
	else
		data.materials[id] = (data.materials[id] or 0) + count
	end
end

-- The grant `id` reaching the save. "Given" adds it to the save's `adminGifts`, not yet seen.
function Grants.arrive(data: SaveData, id: string, grant: Grant, context: Context): (Outcome, string)
	for _, gift in data.adminGifts do
		if gift.id == id then
			return "Repeat", ""
		end
	end
	if context.restricted == nil and Grants.isRandomItem(grant) then
		return "Unknown", ""
	end
	local why, waits = Grants.refusal(data, grant, context)
	if why then
		return if waits then "Waiting" else "Failed", why
	end
	Grants.give(data, grant, context)
	table.insert(data.adminGifts, {
		id = id,
		at = os.time(),
		kind = grant.kind,
		item = grant.id,
		count = grant.count,
		grade = grant.grade,
		seen = false,
	})
	while #data.adminGifts > Grants.KEPT do
		table.remove(data.adminGifts, 1)
	end
	return "Given", ""
end

-- The gifts the player hasn't seen the window of, oldest first, and what the window needs of each.
function Grants.unseen(data: SaveData): { { [string]: any } }
	local gifts = {}
	for _, gift in data.adminGifts do
		if not gift.seen then
			table.insert(
				gifts,
				{ id = gift.id, kind = gift.kind, item = gift.item, count = gift.count, grade = gift.grade }
			)
		end
	end
	return gifts
end

-- They saw the window: `ids` is straight from the client.
function Grants.markSeen(data: SaveData, ids: unknown)
	if typeof(ids) ~= "table" or #ids > Grants.KEPT then
		return
	end
	for _, gift in data.adminGifts do
		if table.find(ids :: { any }, gift.id) then
			gift.seen = true
		end
	end
end

return Grants
