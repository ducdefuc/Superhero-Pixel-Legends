--!strict
-- Everything an admin can give a player (docs/ADMIN_PANEL.md): its kind, id, name and the most of it one grant holds.
-- The panel lists it (Client/Admin/GivePage), and the server checks every request against it (GrantCatalog.check), so an
-- id that isn't here can't be given. What each one does to a save is in Server/Admin/Grants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Features = ReplicatedStorage.Features

local ArenaConfig = require(Features.Arena.ArenaConfig)
local AuctionConfig = require(Features.Auction.AuctionConfig)
local BagItems = require(Features.Bag.BagItems)
local DoomTokens = require(Features.Events.DoomTokens)
local NewYearConfig = require(Features.Events.NewYearConfig)
local EventOffers = require(Features.Shop.EventOffers)
local GearConfig = require(Features.Gear.GearConfig)
local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearMaterials = require(Features.Gear.GearMaterials)
local GuildConfig = require(Features.Guild.GuildConfig)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local HeroPassRules = require(Features.HeroPass.HeroPassRules)
local LootBags = require(Features.Bag.LootBags)
local PetDefinitions = require(Features.Pets.PetDefinitions)
local ShopConfig = require(Features.Shop.ShopConfig)
local SummonConfig = require(Features.Summon.SummonConfig)
local UiIcons = require(Features.UI.UiIcons)

export type Kind = "Currency" | "Item" | "Material" | "Gear" | "Hero" | "Pet" | "Product" | "Pass"

export type Entry = {
	kind: Kind,
	id: string,
	-- In capitals, as the panel, the log and the player's window say it.
	name: string,
	-- What a product gives, in a few words; "" where the name says it all.
	about: string,
	rarity: string?,
	-- Its picture; nil for gear, heroes and pets, which have their own art.
	icon: string?,
	-- A skin or a hero whose picture a product shows instead.
	skin: string?,
	hero: string?,
	-- The most one grant gives.
	most: number,
}

-- One grant, checked. `grade` for gear and pets only.
export type Grant = { kind: Kind, id: string, count: number, grade: string? }

local GrantCatalog = {}

GrantCatalog.KINDS = { "Currency", "Item", "Material", "Gear", "Hero", "Pet", "Product", "Pass" } :: { Kind }
GrantCatalog.GRADES = { "S", "A", "B", "C", "D" }

-- The most of one thing a single grant holds: enough for any make-good, and small enough that a slip of the finger
-- can't fill a save.
local MOST = {
	Gems = 100_000_000,
	InfinityGems = 100_000,
	Tokens = 100_000,
	Items = 10_000,
	Material = 1_000_000,
	Gear = 20,
	Pet = 20,
	Hero = 10,
	Product = 10,
	Pass = 10,
}

local lists: { [string]: { Entry } } = {}
local byId: { [string]: { [string]: Entry } } = {}
for _, kind in GrantCatalog.KINDS do
	lists[kind], byId[kind] = {}, {}
end

local function commas(count: number): string
	local text = string.format("%d", count)
	local with = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if string.sub(with, 1, 1) == "," then string.sub(with, 2) else with
end
GrantCatalog.commas = commas

local function add(entry: Entry)
	assert(byId[entry.kind][entry.id] == nil, `{entry.kind} {entry.id} is in the catalog twice`)
	byId[entry.kind][entry.id] = entry
	table.insert(lists[entry.kind], entry)
end

local function simple(kind: Kind, id: string, name: string, icon: string?, most: number, rarity: string?)
	add({ kind = kind, id = id, name = string.upper(name), about = "", rarity = rarity, icon = icon, most = most })
end

simple("Currency", "Gems", "Gems", UiIcons.Gem, MOST.Gems)
simple("Currency", "InfinityGems", "Infinity Gems", UiIcons.InfinityGem, MOST.InfinityGems)
simple("Currency", "EmblemTokens", "Emblem Tokens", UiIcons.Emblem, MOST.Tokens)
simple("Currency", "MythicTokens", "Mythic Tokens", UiIcons.MythicToken, MOST.Tokens)
simple("Currency", "ArenaTokens", "Arena Tokens", UiIcons.Arena.Token, MOST.Tokens)
simple("Currency", "GuildTokens", "Guild Tokens", UiIcons.Guild.Token, MOST.Tokens)
simple("Currency", "DoomTokens", "Doom Tokens", UiIcons.Doom.Token, MOST.Tokens)
simple("Currency", "Fireworks", "Fireworks", UiIcons.NewYear.Firework, MOST.Tokens)

-- The BAG's own words and pictures for what stacks there.
local bagItem: { [string]: any } = {}
for _, item in BagItems do
	bagItem[item.id] = item
end
for _, id in { "Egg", "SmallScroll", "MediumScroll", "LargeScroll", "LuckyRecruit", "ArenaTicket", "BossTicket" } do
	local item = bagItem[id]
	simple("Item", id, item.name, item.icon, MOST.Items, item.rarity)
end
local bags: { string } = {}
for id in LootBags.byId do
	table.insert(bags, id)
end
table.sort(bags, function(a, b)
	local one, two = LootBags.byId[a], LootBags.byId[b]
	return if one.from == two.from then one.name < two.name else one.from > two.from
end)
for _, id in bags do
	simple("Item", id, LootBags.byId[id].name, LootBags.byId[id].icon, MOST.Items, bagItem[id].rarity)
end

simple("Material", "Ore", "Ore", UiIcons.Ore, MOST.Material, bagItem.Ore.rarity)
simple("Material", "CelestialSeeds", "Celestial Seeds", UiIcons.CelestialSeed, MOST.Items, "Divine")
for _, material in GearMaterials.LIST do
	simple("Material", material.id, material.name, UiIcons.Materials[material.id], MOST.Material, "Epic")
end

-- The rarest first, then by name.
local function ranked(definitions: { [string]: any }): { string }
	local ids: { string } = {}
	for id in definitions do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local one = table.find(SummonConfig.RARITY_ORDER, definitions[a].rarity) or 0
		local two = table.find(SummonConfig.RARITY_ORDER, definitions[b].rarity) or 0
		if one ~= two then
			return one > two
		end
		return if definitions[a].name == definitions[b].name then a < b else definitions[a].name < definitions[b].name
	end)
	return ids
end
for _, id in ranked(GearDefinitions :: any) do
	simple("Gear", id, GearDefinitions[id].name, nil, MOST.Gear, GearDefinitions[id].rarity)
end
for _, id in ranked(HeroDefinitions :: any) do
	simple("Hero", id, HeroDefinitions[id].name, nil, MOST.Hero, HeroDefinitions[id].rarity)
end
for _, id in ranked(PetDefinitions :: any) do
	simple("Pet", id, PetDefinitions[id].name, nil, MOST.Pet, PetDefinitions[id].rarity)
end

for _, id in ShopConfig.PASS_ORDER do
	simple("Pass", id, ShopConfig.PASSES[id].name, UiIcons.ShopArt.Passes[id], MOST.Pass, ShopConfig.PASS_RARITY)
end

-- What each developer product gives. The passes' own are under Pass.
local function product(id: string, name: string, about: string, icon: string?, most: number?)
	add({ kind = "Product", id = id, name = name, about = about, icon = icon, most = most or MOST.Product })
end
for _, pack in ShopConfig.PACKS do
	product(`Pack:{pack.id}`, pack.name, `{commas(pack.gems)} INFINITY GEMS`, UiIcons.ShopArt.Packs[pack.id])
end
for _, offer in EventOffers.LIST do
	local parts = {
		if offer.hero and offer.skin
			then "THE HERO AND THE SKIN, SEALED"
			elseif offer.hero then "THE HERO, SEALED"
			else "THE SKIN, SEALED",
	}
	for _, extra in
		{
			{ offer.infinityGems, "INFINITY GEMS" },
			{ offer.gems, "GEMS" },
			{ offer.ore, "ORE" },
			{ offer.emblemTokens, "EMBLEM TOKENS" },
		} :: { { any } }
	do
		if extra[1] > 0 then
			table.insert(parts, `{commas(extra[1])} {extra[2]}`)
		end
	end
	add({
		kind = "Product",
		id = `Offer:{offer.id}`,
		name = offer.name,
		about = table.concat(parts, ", "),
		skin = offer.skin,
		hero = offer.hero,
		most = MOST.Product,
	})
end
product("HeroPass", "HERO PASS", "THE PASS AND ITS HERO", UiIcons.HeroPass.Badge, 1)
product(
	"HeroPassSkip",
	"SKIP TIER",
	"ONE MORE TIER OF THE HERO PASS",
	UiIcons.HeroPass.Badge,
	#HeroPassRules.current().tiers
)
product("GuildElite", "GUILD PASS ELITE", "ELITE FOR THIS SEASON", UiIcons.MoreMenu.Guild, 1)
for _, passId in ShopConfig.PASS_ORDER do
	if ShopConfig.UPGRADES[passId] then
		product(
			`Upgrade:{passId}`,
			`{ShopConfig.PASSES[passId].name} UPGRADE`,
			"ONE MORE UPGRADE OF THE PASS",
			UiIcons.ShopArt.Passes[passId],
			ShopConfig.UPGRADES_MOST
		)
	end
end
for _, pack in ArenaConfig.TICKET_PACKS do
	product(`Tickets:{pack.id}`, `{pack.tickets} ARENA TICKETS`, "", UiIcons.Arena.Ticket)
end
for _, pack in GuildConfig.TICKET_PACKS do
	product(`BossTickets:{pack.id}`, `{pack.tickets} GUILD BOSS TICKETS`, "", UiIcons.Guild.Ticket)
end
for _, pack in DoomTokens.PACKS do
	product(`Tokens:{pack.id}`, pack.name, `{commas(pack.tokens)} DOOM TOKENS`, UiIcons.Doom.Packs[pack.id])
end
for _, pack in NewYearConfig.PACKS do
	product(
		`Fireworks:{pack.id}`,
		`{commas(pack.fireworks)} FIREWORKS`,
		"FOR THE NEW YEAR EVENT",
		UiIcons.NewYear.Packs[pack.id]
	)
end
product("SuperLuck", EventOffers.REFILL.name, "AGAINST THE EVENT'S BOSS", UiIcons.LuckyRecruit)
product(
	"AuctionSlot",
	"AUCTION HOUSE SLOT",
	"ONE MORE LISTING AT A TIME",
	UiIcons.MoreMenu.Auction,
	AuctionConfig.MAX_SLOTS - AuctionConfig.FREE
)

function GrantCatalog.list(kind: Kind): { Entry }
	return lists[kind]
end

-- The entry for `kind` and `id` (anything), or nil.
function GrantCatalog.find(kind: unknown, id: unknown): Entry?
	if typeof(kind) ~= "string" or typeof(id) ~= "string" or byId[kind] == nil then
		return nil
	end
	return byId[kind][id]
end

function GrantCatalog.isGraded(kind: unknown): boolean
	return kind == "Gear" or kind == "Pet"
end

-- `raw` (straight from a client, or a message in a save) as a grant, or nil and why it isn't one.
function GrantCatalog.check(raw: unknown): (Grant?, string)
	if typeof(raw) ~= "table" then
		return nil, "PICK WHAT TO GIVE"
	end
	local loose = raw :: { [any]: any }
	local entry = GrantCatalog.find(loose.kind, loose.id)
	if entry == nil then
		return nil, "THAT ISN'T IN THE GAME"
	end
	local count = loose.count
	-- (Not a number leaves a remainder that isn't 0, and so does an endless one.)
	if typeof(count) ~= "number" or count % 1 ~= 0 or count < 1 then
		return nil, "THE AMOUNT MUST BE A WHOLE NUMBER, 1 OR MORE"
	elseif count > entry.most then
		return nil, `{commas(entry.most)} AT MOST IN ONE GO`
	end
	local grade: string? = nil
	if GrantCatalog.isGraded(entry.kind) then
		if typeof(loose.grade) ~= "string" or table.find(GrantCatalog.GRADES, loose.grade) == nil then
			return nil, "PICK A GRADE"
		end
		grade = loose.grade
	end
	return { kind = entry.kind, id = entry.id, count = count, grade = grade }, ""
end

-- A grant in words: "12,345 GEMS", "7X EGG", "PHOENIX BLADE, GRADE S".
function GrantCatalog.words(kind: unknown, id: unknown, count: number, grade: string?): string
	local entry = GrantCatalog.find(kind, id)
	local name = if entry then entry.name else tostring(id)
	local text = if kind == "Currency" or kind == "Material"
		then `{commas(count)} {name}`
		elseif count == 1 then name
		else `{commas(count)}X {name}`
	return if grade then `{text}, GRADE {grade}` else text
end

for _, band in GearConfig.GRADES do
	assert(table.find(GrantCatalog.GRADES, band.grade), "a gear grade the panel doesn't know")
end

return GrantCatalog
