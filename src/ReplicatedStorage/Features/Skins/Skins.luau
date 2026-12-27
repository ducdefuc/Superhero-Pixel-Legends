--!strict
-- What a hero's skin (SkinDefinitions) means for the battle, the menus and the save. Every function
-- takes the skin as it came (a save, a stored card, another client's request) and answers for "no
-- skin" when it isn't one of that hero's, so nobody else has to check.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)

local Skins = {}

-- The skins there are for each hero, in the order of their ids.
local byHero: { [string]: { string } } = {}
for skinId, skin in SkinDefinitions do
	local list = byHero[skin.hero]
	if list == nil then
		list = {}
		byHero[skin.hero] = list
	end
	table.insert(list, skinId)
end
for _, list in byHero do
	table.sort(list)
end

-- The ids of the hero's skins, owned or not. Empty for a hero without any.
function Skins.of(heroId: string): { string }
	return byHero[heroId] or {}
end

-- `skin` if it's one of the hero's skins, else nil.
function Skins.valid(heroId: string, skin: unknown): string?
	if typeof(skin) ~= "string" then
		return nil
	end
	local definition = SkinDefinitions[skin]
	return if definition and definition.hero == heroId then skin else nil
end

-- The share more HP and attack the hero has in the skin (0 without one).
function Skins.bonus(heroId: string, skin: string?): number
	local id = Skins.valid(heroId, skin)
	return if id then SkinDefinitions[id].bonus else 0
end

-- The hero's color in the skin, or its own.
function Skins.color(heroId: string, skin: string?): Color3
	local id = Skins.valid(heroId, skin)
	return if id then SkinDefinitions[id].color else HeroDefinitions[heroId].color
end

-- The skin's sealed copy: its name and its rarity, its hero's.
function Skins.item(skinId: string): (string, string)
	local skin = SkinDefinitions[skinId]
	return `{skin.name} Skin`, HeroDefinitions[skin.hero].rarity
end

-- Why the player can't use a sealed copy of the skin, or nil if they can: "Owned" already, or no "Hero" to
-- wear it. The copy is still theirs to trade.
function Skins.useProblem(skinId: string, owned: { [string]: boolean }, heroes: { [string]: any }): ("Owned" | "Hero")?
	return if owned[skinId] then "Owned" elseif heroes[SkinDefinitions[skinId].hero] == nil then "Hero" else nil
end

-- The first of the hero's skins in `owned`: the one a newly recruited hero arrives in.
function Skins.firstOwned(heroId: string, owned: { [string]: boolean }): string?
	for _, skinId in Skins.of(heroId) do
		if owned[skinId] then
			return skinId
		end
	end
	return nil
end

return Skins
