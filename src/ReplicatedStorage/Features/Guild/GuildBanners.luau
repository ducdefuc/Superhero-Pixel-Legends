--!strict
-- What a guild's banner is made of: a cloth color, an emblem and the emblem's color. Guilds keep these ids, so never
-- rename one. The emblems' pictures are squares of one white sheet (UiIcons.Guild.Emblems, tools/ui/make_guild_art.py
-- draws them in this order), tinted in the color picked.

export type Swatch = { id: string, color: Color3 }
export type Banner = { cloth: string, emblem: string, ink: string }

local GuildBanners = {}

GuildBanners.COLORS = {
	{ id = "Crimson", color = Color3.fromRGB(206, 38, 54) },
	{ id = "Ember", color = Color3.fromRGB(240, 110, 32) },
	{ id = "Gold", color = Color3.fromRGB(248, 190, 44) },
	{ id = "Lime", color = Color3.fromRGB(140, 206, 48) },
	{ id = "Emerald", color = Color3.fromRGB(28, 158, 88) },
	{ id = "Teal", color = Color3.fromRGB(22, 172, 170) },
	{ id = "Sky", color = Color3.fromRGB(64, 176, 255) },
	{ id = "Cobalt", color = Color3.fromRGB(44, 82, 220) },
	{ id = "Violet", color = Color3.fromRGB(130, 62, 226) },
	{ id = "Magenta", color = Color3.fromRGB(226, 58, 168) },
	{ id = "White", color = Color3.fromRGB(240, 244, 252) },
	{ id = "Steel", color = Color3.fromRGB(116, 130, 156) },
	{ id = "Bronze", color = Color3.fromRGB(158, 98, 48) },
	{ id = "Night", color = Color3.fromRGB(36, 40, 58) },
} :: { Swatch }

-- The sheet's order, SHEET_COLUMNS to a row of squares CELL pixels wide.
GuildBanners.EMBLEMS = {
	"Star",
	"Bolt",
	"Shield",
	"Fist",
	"Crown",
	"Skull",
	"Flame",
	"Wing",
	"Swords",
	"Eye",
	"Atom",
	"Wolf",
	"Spider",
	"Hammer",
	"Moon",
	"Sun",
	"Diamond",
	"Claw",
	"Rocket",
	"Heart",
	"Snake",
	"Planet",
	"Mask",
	"Tower",
}
GuildBanners.SHEET_COLUMNS = 6
GuildBanners.CELL = 128

GuildBanners.DEFAULT = { cloth = "Cobalt", emblem = "Star", ink = "Gold" } :: Banner

local colorOf: { [string]: Color3 } = {}
for _, swatch in GuildBanners.COLORS do
	colorOf[swatch.id] = swatch.color
end

function GuildBanners.color(id: string): Color3
	return colorOf[id] or colorOf.Cobalt
end

-- An emblem's square on the sheet.
function GuildBanners.offset(emblem: string): Vector2
	local index = (table.find(GuildBanners.EMBLEMS, emblem) or 1) - 1
	return Vector2.new(index % GuildBanners.SHEET_COLUMNS, index // GuildBanners.SHEET_COLUMNS) * GuildBanners.CELL
end

-- `value` (anything a client or a store sent) as a banner; what isn't one of the choices is the default's.
function GuildBanners.clean(value: any): Banner
	local from = if typeof(value) == "table" then value else {}
	local default = GuildBanners.DEFAULT
	return {
		cloth = if typeof(from.cloth) == "string" and colorOf[from.cloth] then from.cloth else default.cloth,
		emblem = if table.find(GuildBanners.EMBLEMS, from.emblem) then from.emblem else default.emblem,
		ink = if typeof(from.ink) == "string" and colorOf[from.ink] then from.ink else default.ink,
	}
end

return GuildBanners
