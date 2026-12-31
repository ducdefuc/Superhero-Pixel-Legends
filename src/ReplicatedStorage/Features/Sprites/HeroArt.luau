--!strict
-- Which art a hero shows: its skin's while it wears one (Skins/SkinDefinitions; the skin's own `<art>_A` once the
-- hero ascends, for a skin that has one: the same poses with the ascended ultimate's pieces), else its ascended
-- form's (`<id>_A` in SpriteSheets.heroes, cut from src/assets/Ascended_Heroes with its build batch,
-- docs/ASCENSION.md) once it ascends, its base art otherwise. Art that isn't uploaded never shows.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

local HeroArt = {}

local function uploaded(id: string): boolean
	local art = SpriteSheets.heroes[id]
	return art ~= nil and art.images[1] ~= ""
end

-- The id of the sprite set the hero shows: its skin's sheet, "<id>_A" for an ascended hero, else its
-- own id.
function HeroArt.id(heroId: string, ascended: boolean?, skin: string?): string
	local worn = Skins.valid(heroId, skin)
	if worn and uploaded(SkinDefinitions[worn].art) then
		local art = SkinDefinitions[worn].art
		return if ascended and uploaded(art .. "_A") then art .. "_A" else art
	end
	if ascended and uploaded(heroId .. "_A") then
		return heroId .. "_A"
	end
	return heroId
end

function HeroArt.of(heroId: string, ascended: boolean?, skin: string?): SpriteSheets.FighterSprite?
	return SpriteSheets.heroes[HeroArt.id(heroId, ascended, skin)]
end

-- The hero's skins a menu can show, owned or not: a skin whose sheet isn't uploaded yet stays out of sight.
function HeroArt.skins(heroId: string): { string }
	local shown = {}
	for _, skinId in Skins.of(heroId) do
		if uploaded(SkinDefinitions[skinId].art) then
			table.insert(shown, skinId)
		end
	end
	return shown
end

return HeroArt
