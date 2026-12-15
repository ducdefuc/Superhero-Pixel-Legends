--!strict
-- Which art a hero shows: its ascended form's (`<id>_A` in SpriteSheets.heroes, cut from
-- src/assets/Ascended_Heroes with its build batch, docs/ASCENSION.md) once it ascends and that
-- form's sheet is uploaded, its base art otherwise.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

local HeroArt = {}

-- The id of the sprite set the hero shows: "<id>_A" for an ascended hero whose ascended sheet is
-- uploaded, else its own id.
function HeroArt.id(heroId: string, ascended: boolean?): string
	if ascended then
		local id = heroId .. "_A"
		local art = SpriteSheets.heroes[id]
		if art and art.images[1] ~= "" then
			return id
		end
	end
	return heroId
end

function HeroArt.of(heroId: string, ascended: boolean?): SpriteSheets.FighterSprite?
	return SpriteSheets.heroes[HeroArt.id(heroId, ascended)]
end

return HeroArt
