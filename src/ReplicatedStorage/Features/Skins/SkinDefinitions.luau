--!strict
-- The hero skins, by id: another look for one hero, which also makes it stronger while it's worn
-- (docs/EMPEROR_GOD.md, "The skin"). A new skin is an entry here and its sheet in SpriteSheets.heroes,
-- cut like a hero's (tools/sprites). Saves keep these ids, so never rename one.

export type Skin = {
	name: string,
	-- The hero it's for.
	hero: string,
	-- Its sheet, by id in SpriteSheets.heroes. It needs every ultimate piece the hero's own has.
	art: string,
	-- The share more HP and attack its hero has while wearing it, after everything else
	-- (HeroStats.sheet): 0.25 is exactly 25% more strength.
	bonus: number,
	-- What the hero's name, cut-in and glow are colored in it, in place of the hero's own color.
	color: Color3,
	-- Where it comes from, on its card while the player doesn't own it, and on its sealed copy in the BAG.
	from: string,
	found: string,
}

local SkinDefinitions: { [string]: Skin } = {
	EmperorGod = {
		name = "Emperor God",
		hero = "DrDemice",
		art = "EmperorGod",
		bonus = 0.25,
		color = Color3.fromRGB(255, 205, 70),
		from = "EMPEROR GOD EVENT",
		found = "The Emperor God event: the SHOP, the TOKEN SHOP and Doom Crystals. Or from another player.",
	},
}

return SkinDefinitions
