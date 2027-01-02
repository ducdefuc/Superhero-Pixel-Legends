--!strict
-- The BAG's items that stack (gear is listed piece by piece from the save instead): what each is,
-- which tab it's under, and the words the BAG shows for it. The owner asked (2026-12-10) for the
-- original tabs ALL, EGGS, SCROLLS, GEAR and MISC. HEROES holds unopened Secret+ copies and sealed skins.
-- Until then `icon` is nil (the BAG draws a lettered stand-in) or a stand-in icon. The items'
-- rarities are Claude's proposals. Each has a USE that does it right there (owner, 2026-12-10).
-- Ore and the chapter crafting materials (owner, 2026-12-11) open GEAR instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local WorldBossDefinitions = require(ReplicatedStorage.Features.WorldBoss.WorldBossDefinitions)

type PlayerView = PlayerDataTypes.PlayerView

export type Tab = "Heroes" | "Eggs" | "Scrolls" | "Gear" | "Misc"
-- What USE does: Hatch opens PETS on the HATCHERY tab; Scroll gives a chosen hero the scroll's
-- XP (`scroll` is its kind in the save); Emblem opens EMBLEMS on a chosen hero; Gear opens Heroes >
-- UPGRADE > GEAR on `gearTab`, and for a material on its `act` and `chapter`'s pieces; LootBag opens
-- a World Boss loot bag right there (WorldBoss remote's "Open"), GuildBag shows what's in a guild's and opens it there
-- (BagWindow); Craft opens CRAFT MYTHIC
-- (MythicCrafter), with SummonConfig.CRAFT_TOKENS or more; Recruit opens RECRUIT, whose INFINITY card
-- takes the item instead of Infinity Gems; Arena opens the ARENA, once it's open; GuildBoss opens the guild's WAR ROOM;
-- Pass turns a sealed gamepass on for good (ShopService's "UsePass").
export type Use =
	"Hero"
	| "Skin"
	| "Hatch"
	| "Scroll"
	| "Emblem"
	| "Gear"
	| "LootBag"
	| "GuildBag"
	| "Craft"
	| "Recruit"
	| "Arena"
	| "GuildBoss"
	| "Pass"

export type BagItem = {
	id: string,
	name: string,
	tab: Tab,
	rarity: string,
	-- What it does, and where it comes from.
	about: string,
	found: string,
	-- Its picture, or nil for the lettered stand-in: `letter` on the rarity's color.
	icon: string?,
	letter: string,
	-- How many the player has.
	count: (view: PlayerView) -> number,
	use: Use,
	heroId: string?,
	skinId: string?,
	passId: string?,
	tradeable: boolean?,
	scroll: string?,
	gearTab: ("Reforge" | "Craft")?,
	act: number?,
	chapter: number?,
}

-- An icon id, or nil (the lettered stand-in) until it's uploaded.
local function uploaded(icon: string?): string?
	return if icon and icon ~= "" then icon else nil
end

-- The shop's words for a pass, which are all capitals, as the BAG writes: "Double the gems every fight pays".
local function sentence(capitals: string): string
	local words = string.lower(capitals)
	words = string.gsub(string.gsub(words, "vip", "VIP"), "xp", "XP")
	return string.upper(string.sub(words, 1, 1)) .. string.sub(words, 2)
end

-- How many times NORMAL's Mythic chance an INFINITY recruit has.
local INFINITY_LUCK =
	math.round(SummonConfig.BANNERS[SummonConfig.INFINITY_BANNER].odds.Mythic / SummonConfig.ODDS.Mythic)

local BagItems: { BagItem } = {
	{
		id = "Egg",
		name = "Egg",
		tab = "Eggs",
		rarity = "Rare",
		about = "Hatches into a pet. OPEN takes you to the HATCHERY in PETS to hatch it.",
		found = "Every boss wave, and the first clear of waves 10, 25, 50 and 100.",
		icon = UiIcons.Pets.EggIcon,
		letter = "E",
		count = function(view: PlayerView): number
			return view.eggs
		end,
		use = "Hatch",
		tradeable = true,
	},
	{
		id = "SmallScroll",
		name = "Small Scroll",
		tab = "Scrolls",
		rarity = "Rare",
		about = "Gives a hero 100 XP. USE gives it to the hero you pick; LEVEL UP in HEROES uses them too.",
		found = "Every cleared wave, Story win and raid.",
		icon = UiIcons.Scrolls.small,
		letter = "S",
		count = function(view: PlayerView): number
			return view.scrolls.small
		end,
		use = "Scroll",
		scroll = "small",
	},
	{
		id = "MediumScroll",
		name = "Medium Scroll",
		tab = "Scrolls",
		rarity = "Epic",
		about = "Gives a hero 1,000 XP. USE gives it to the hero you pick; LEVEL UP in HEROES uses them too.",
		found = "Infinite's secret boss.",
		icon = UiIcons.Scrolls.medium,
		letter = "M",
		count = function(view: PlayerView): number
			return view.scrolls.medium
		end,
		use = "Scroll",
		scroll = "medium",
	},
	{
		id = "LargeScroll",
		name = "Large Scroll",
		tab = "Scrolls",
		rarity = "Legendary",
		about = "Gives a hero 10,000 XP. USE gives it to the hero you pick; LEVEL UP in HEROES uses them too.",
		found = "Achievements, the weekly quests, hero bonds, guilds and the arena.",
		icon = UiIcons.Scrolls.large,
		letter = "L",
		count = function(view: PlayerView): number
			return view.scrolls.large
		end,
		use = "Scroll",
		scroll = "large",
	},
	{
		id = "EmblemToken",
		name = "Emblem Token",
		tab = "Misc",
		rarity = "Epic",
		about = "Rolls a hero's emblem once. USE opens EMBLEMS on the hero you pick.",
		found = "Any enemy: each has a 20% chance to drop one.",
		-- A stand-in: the EMBLEMS card's crest.
		icon = UiIcons.Emblem,
		letter = "T",
		count = function(view: PlayerView): number
			return view.emblemTokens
		end,
		use = "Emblem",
	},
	{
		id = "MythicToken",
		name = "Mythic Token",
		tab = "Misc",
		rarity = "Mythic",
		about = `{SummonConfig.CRAFT_TOKENS} craft any Mythic hero you pick. A Mythic you already have gets +1 grade instead. USE opens CRAFT MYTHIC.`,
		found = `Recruiting a Mythic hero you already have at +{SummonConfig.MAX_GRADE}.`,
		-- Its own coin (tools/ui/make_hud_icons.py); CRAFT MYTHIC's header shows it too.
		icon = UiIcons.MythicToken,
		letter = "M",
		count = function(view: PlayerView): number
			return view.mythicTokens
		end,
		use = "Craft",
	},
	{
		id = "LuckyRecruit",
		name = "Lucky Recruit",
		tab = "Misc",
		rarity = "Legendary",
		about = `One free INFINITY recruit, with {INFINITY_LUCK} times the Mythic chance of a NORMAL one. Use 10 for an x10. USE opens RECRUIT, where you pick the banner.`,
		-- The arena once players can get in, not before.
		found = if ArenaConfig.SEASON_ONE
			then "The login calendar, claiming every weekly quest, the arena and some limited events."
			else "The login calendar, claiming every weekly quest, and some limited events.",
		icon = UiIcons.LuckyRecruit,
		letter = "L",
		count = function(view: PlayerView): number
			return view.luckyRecruits
		end,
		use = "Recruit",
	},
	{
		id = "ArenaTicket",
		name = "Arena Ticket",
		tab = "Misc",
		rarity = "Epic",
		about = `An extra ARENA fight, used once your {ArenaConfig.TICKETS} own tickets are gone.`,
		found = "The + beside your tickets in the ARENA, and some limited events.",
		icon = UiIcons.Arena.Ticket,
		letter = "T",
		count = function(view: PlayerView): number
			return view.arenaTickets
		end,
		use = "Arena",
	},
	{
		id = "BossTicket",
		name = "Guild Boss Ticket",
		tab = "Misc",
		rarity = "Epic",
		about = "An extra fight against the GUILD BOSS, used once the day's free fights are gone.",
		found = "The + beside FIGHT in your guild's WAR ROOM.",
		icon = UiIcons.Guild.Ticket,
		letter = "T",
		count = function(view: PlayerView): number
			return view.guild.tickets
		end,
		use = "GuildBoss",
	},
	{
		id = "Ore",
		name = "Ore",
		tab = "Misc",
		rarity = "Rare",
		about = "Rerolls a gear piece's grade, D to S, and with it its stats. USE goes to GEAR > REFORGE.",
		found = "Every story win.",
		icon = uploaded(UiIcons.Ore),
		letter = "O",
		count = function(view: PlayerView): number
			return view.ore
		end,
		use = "Gear",
		gearTab = "Reforge",
	},
}

-- Only unopened copies are items. A bound hero is never listed here.
for id, definition in HeroDefinitions do
	if SummonConfig.isHeroItem(definition.rarity) then
		local heroId = id
		table.insert(BagItems, {
			id = `Hero:{heroId}`,
			name = definition.name,
			tab = "Heroes",
			rarity = definition.look,
			about = "Use one copy to unlock this hero or add one grade. Used copies cannot be traded.",
			found = definition.elsewhere or "Recruit on any banner. Every Secret or Divine pull gives one copy.",
			letter = string.sub(definition.name, 1, 1),
			count = function(view: PlayerView): number
				return view.heroItems[heroId] or 0
			end,
			use = "Hero",
			heroId = heroId,
			tradeable = true,
		})
	end
end

-- Sealed skins. An owned one is on SKINS in HEROES, never here.
for id, skin in SkinDefinitions do
	local skinId = id
	local name, rarity = Skins.item(skinId)
	table.insert(BagItems, {
		id = `Skin:{skinId}`,
		name = name,
		tab = "Heroes",
		rarity = rarity,
		about = `{HeroDefinitions[skin.hero].name} wears it for +{math.round(skin.bonus * 100)}% HP and attack. Use one to unlock it. Used copies can't be traded.`,
		found = skin.found,
		letter = string.sub(name, 1, 1),
		count = function(view: PlayerView): number
			return view.skinItems[skinId] or 0
		end,
		use = "Skin",
		skinId = skinId,
		tradeable = true,
	})
end

-- Sealed gamepasses. One that's on is in the SHOP, never here. Last the ones that are free for everyone now: a copy
-- bought before stays, with nothing to use or trade.
local passIds = table.clone(ShopConfig.PASS_ORDER)
local freeIds: { string } = {}
for id, pass in ShopConfig.PASSES do
	if pass.free then
		table.insert(freeIds, id)
	end
end
table.sort(freeIds)
table.move(freeIds, 1, #freeIds, #passIds + 1, passIds)
for _, id in passIds do
	local passId = id
	local pass = ShopConfig.PASSES[passId]
	table.insert(BagItems, {
		id = `Pass:{passId}`,
		name = pass.name,
		tab = "Misc",
		rarity = ShopConfig.PASS_RARITY,
		about = `{sentence(pass.blurb)}.{if pass.free
			then ""
			else " Use it to turn it on for good. Used copies can't be traded."}`,
		found = if pass.free
			then "It isn't sold any more."
			else "The SHOP's GAMEPASSES, a gift, a trade or the Auction House.",
		icon = UiIcons.ShopArt.Passes[passId],
		letter = string.sub(pass.name, 1, 1),
		count = function(view: PlayerView): number
			return view.passItems[passId] or 0
		end,
		use = "Pass",
		passId = passId,
		tradeable = not pass.free,
	})
end

-- One for each World Boss's loot bag (docs/WORLD_BOSS.md, "Opening a bag"). Its rarity is Claude's
-- proposal.
for _, boss in WorldBossDefinitions.BOSSES do
	local bagId = boss.bag
	table.insert(BagItems, {
		id = bagId,
		name = boss.bagName,
		tab = "Misc",
		rarity = "Legendary",
		about = `Opens into {WorldBossConfig.BAG_GEMS} gems, {WorldBossConfig.BAG_ORE} ore, {WorldBossConfig.BAG_EMBLEM_TOKENS} emblem tokens and one of {boss.name}'s pieces: Legendary, or a rare Mythic or Secret. OPEN ALL opens up to {WorldBossConfig.OPEN_ALL_MAX}, stopping when your gear bag fills.`,
		found = `{boss.name}, the World Boss: earned by your damage and Top 10 rank.`,
		icon = uploaded(UiIcons.WorldBossBags[bagId]),
		letter = "B",
		count = function(view: PlayerView): number
			return view.worldBoss.bags[bagId] or 0
		end,
		use = "LootBag",
		tradeable = true,
	})
end

-- And for each of the guilds' (docs/GUILDS.md, "The bag").
for _, bag in GuildConfig.BAGS do
	local first = bag.drops[1]
	local hero = if first.hero then HeroDefinitions[first.hero].name else ""
	table.insert(BagItems, {
		id = bag.id,
		name = bag.name,
		tab = "Misc",
		rarity = "Mythic",
		about = `Gear, tokens or ore, and {first.weight / GuildConfig.BAG_WHOLE * 100}% hold {hero}. OPEN shows all the odds first.`,
		found = "Guilds: the pass, the shop, guild levels, boss crates and the weekly race.",
		icon = uploaded(UiIcons.Guild.SmallBags[bag.id]),
		letter = "B",
		count = function(view: PlayerView): number
			return view.guild.bags[bag.id] or 0
		end,
		use = "GuildBag",
		tradeable = true,
	})
end

-- One for each chapter's crafting material.
for _, material in GearMaterials.LIST do
	local id = material.id
	table.insert(BagItems, {
		id = id,
		name = material.name,
		tab = "Misc",
		rarity = "Epic",
		about = `{material.about} Crafts chapter {material.act}-{material.chapter}'s gear. USE goes to GEAR > CRAFT.`,
		found = `Every win in story chapter {material.act}-{material.chapter}.`,
		icon = uploaded(UiIcons.Materials[id]),
		letter = string.sub(material.name, 1, 1),
		count = function(view: PlayerView): number
			return view.materials[id] or 0
		end,
		use = "Gear",
		gearTab = "Craft",
		act = material.act,
		chapter = material.chapter,
	})
end

return BagItems
