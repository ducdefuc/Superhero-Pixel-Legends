--!strict
-- The BAG's items that stack (gear is listed piece by piece from the save instead): what each is,
-- which tab it's under, and the words the BAG shows for it. The owner asked (2026-12-10) for the
-- tabs ALL, EGGS, SCROLLS, GEAR and MISC, and will send art for the scrolls and emblem tokens.
-- Until then `icon` is nil (the BAG draws a lettered stand-in) or a stand-in icon. The items'
-- rarities are Claude's proposals. Each has a USE that does it right there (owner, 2026-12-10).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)

type PlayerView = PlayerDataTypes.PlayerView

export type Tab = "Eggs" | "Scrolls" | "Gear" | "Misc"
-- What USE does: Hatch hatches one (the PETS hatch reveal); Scroll gives a chosen hero the scroll's
-- XP (`scroll` is its kind in the save); Emblem opens EMBLEMS on a chosen hero.
export type Use = "Hatch" | "Scroll" | "Emblem"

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
	scroll: string?,
}

local BagItems: { BagItem } = {
	{
		id = "Egg",
		name = "Egg",
		tab = "Eggs",
		rarity = "Rare",
		about = "Hatches into a pet. USE hatches one here, or hatch them in PETS.",
		found = "Every boss wave, and the first clear of waves 10, 25, 50 and 100.",
		icon = UiIcons.Pets.EggIcon,
		letter = "E",
		count = function(view: PlayerView): number
			return view.eggs
		end,
		use = "Hatch",
	},
	{
		id = "SmallScroll",
		name = "Small Scroll",
		tab = "Scrolls",
		rarity = "Rare",
		about = "Gives a hero 100 XP. USE gives it to the hero you pick; LEVEL UP in HEROES uses them too.",
		found = "Every cleared wave.",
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
		found = "Every boss wave.",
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
		found = "Nothing drops these yet.",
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
}

return BagItems
