--!strict
-- What an offer's banner in the shop looks like (OfferBanner), by the skin or hero it sells, and the moment a skin
-- is unlocked (CrystalScene.skin). A new offer (Shop/EventOffers) for another skin or hero needs an entry here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local rgb = Color3.fromRGB

export type Picture = { image: string, size: Vector2 }
export type Row = { icon: string, title: string, line: string }
export type Look = {
	-- The hero's sheet (SpriteSheets.heroes); on the banner they now and then strike its ultimate's pose.
	sheet: string,
	map: string,
	light: Color3,
	-- Behind the texts, the name's three colors, and the rows.
	fog: Color3,
	name: { Color3 },
	rowTop: Color3,
	rowDeep: Color3,
	rowLine: Color3,
	rim: Color3,
	-- What turns behind them, what bursts out with the pose, and what drifts up.
	seal: Picture,
	-- Tints a seal that would outshine them.
	sealLight: Color3?,
	burst: Picture,
	ember: Picture,
	rows: { Row },
}

-- What a skin does for its hero, the first row of its banner.
local function strength(skinId: string): Row
	local skin = SkinDefinitions[skinId]
	return {
		icon = UiIcons.Atk,
		title = `+{math.round(skin.bonus * 100)}% HP AND ATTACK`,
		line = `WHILE {string.upper(HeroStats.displayName(skin.hero))} WEARS IT`,
	}
end

local function rows(skinId: string, colors: string, ultimate: string, line: string): { Row }
	return {
		strength(skinId),
		{ icon = UiIcons.Star, title = colors, line = "A NEW LOOK IN EVERY MODE" },
		{ icon = UiIcons.Spark, title = ultimate, line = line },
	}
end

local heroes = SpriteSheets.heroes
local demise = heroes.DrDemice.ultimateEffects
local emperorBoss = SpriteSheets.enemies.EmperorGodBoss.ultimateEffects :: { [string]: Picture }
local ruby = heroes.RedWitchSecret.ultimateEffects
local ivory = heroes.ProfessorMagnetSecret.ultimateEffects
local cobalt = heroes.CrisisSecret.ultimateEffects
local crimson = heroes.SaberSecret.ultimateEffects
local azure = heroes.InvisibleHeroSecret.ultimateEffects
local diamond = heroes.OracleSecret.ultimateEffects
local shadow = heroes.GodKillerSecret.ultimateEffects

local OfferLooks: { [string]: Look } = {
	EmperorGod = {
		sheet = "EmperorGod",
		map = "EmperorGodMap",
		light = rgb(206, 190, 160),
		fog = rgb(16, 11, 5),
		name = { rgb(255, 250, 214), COLORS.Gold, rgb(230, 134, 24) },
		rowTop = rgb(74, 55, 23),
		rowDeep = rgb(30, 22, 11),
		rowLine = COLORS.Gold,
		rim = COLORS.GoldLight,
		seal = emperorBoss.sealGrand,
		burst = heroes.EmperorGod.ultimateEffects.nova,
		ember = emperorBoss.mote,
		rows = {
			strength("EmperorGod"),
			{ icon = UiIcons.Star, title = "WHITE AND GOLD", line = "HIS NEW LOOK IN EVERY MODE" },
			{ icon = UiIcons.Spark, title = "GOLDEN ULTIMATE", line = "DOOM'S JUDGEMENT IN GOLD" },
		},
	},
	DrDemice = {
		sheet = "DrDemice",
		map = "RaidDrDemiseMap",
		light = rgb(206, 232, 214),
		fog = rgb(4, 15, 14),
		name = { rgb(236, 255, 214), rgb(110, 246, 120), rgb(18, 158, 84) },
		rowTop = rgb(22, 74, 50),
		rowDeep = rgb(8, 30, 25),
		rowLine = COLORS.Emerald,
		rim = COLORS.EmeraldLight,
		seal = demise.innerRune,
		burst = demise.nova,
		ember = demise.ember,
		rows = {
			{ icon = UiIcons.DivineStar, title = "A DIVINE HERO, YOURS NOW", line = "NO RECRUITING, NO LUCK NEEDED" },
			{ icon = UiIcons.Atk, title = "DOOM'S JUDGEMENT", line = "HITS, WEAKENS AND SEALS EVERY ENEMY" },
			{ icon = UiIcons.Hp, title = "SORCERY AND SCIENCE", line = "NO DEBUFF WORKS ON HIM" },
		},
	},
	RedWitchSecret = {
		sheet = "RedWitchSecret",
		map = "CelestialArishMap",
		light = rgb(255, 150, 172),
		fog = rgb(20, 3, 9),
		name = { rgb(255, 226, 232), rgb(255, 84, 118), rgb(196, 14, 52) },
		rowTop = rgb(94, 18, 38),
		rowDeep = rgb(36, 7, 17),
		rowLine = rgb(255, 76, 110),
		rim = rgb(255, 128, 154),
		seal = ruby.sigil,
		sealLight = rgb(236, 104, 128),
		burst = ruby.portal,
		ember = ruby.star,
		rows = rows("RedWitchSecret", "SCARLET AND ROSE", "SCARLET ULTIMATE", "CHAOS HEX IN BLAZING SCARLET"),
	},
	ProfessorMagnetSecret = {
		sheet = "ProfessorMagnetSecret",
		map = "QuantumLab",
		light = rgb(196, 176, 226),
		fog = rgb(12, 8, 20),
		name = { rgb(255, 255, 255), rgb(218, 190, 255), rgb(146, 78, 234) },
		rowTop = rgb(66, 46, 98),
		rowDeep = rgb(25, 17, 42),
		rowLine = rgb(186, 128, 255),
		rim = rgb(212, 176, 255),
		seal = ivory.fieldRing,
		burst = ivory.flare,
		ember = ivory.spark,
		rows = rows("ProfessorMagnetSecret", "IVORY AND STEEL", "VIOLET ULTIMATE", "IRON SPHERE IN STEEL AND VIOLET"),
	},
	CrisisSecret = {
		sheet = "CrisisSecret",
		map = "CelestialNezzranMap",
		light = rgb(186, 214, 255),
		fog = rgb(3, 9, 24),
		name = { rgb(224, 250, 255), rgb(66, 204, 255), rgb(22, 98, 238) },
		rowTop = rgb(18, 56, 112),
		rowDeep = rgb(7, 21, 48),
		rowLine = rgb(52, 176, 255),
		rim = rgb(110, 224, 255),
		seal = cobalt.core,
		burst = cobalt.spark,
		ember = cobalt.slab,
		rows = rows("CrisisSecret", "COBALT AND ICE", "GLACIAL ULTIMATE", "SURVIVAL OF THE FITTEST IN BLUE"),
	},
	SaberSecret = {
		sheet = "SaberSecret",
		map = "OriginMisterWickedMap",
		light = rgb(255, 196, 196),
		fog = rgb(18, 2, 4),
		name = { rgb(255, 224, 206), rgb(255, 74, 66), rgb(170, 8, 20) },
		rowTop = rgb(92, 16, 20),
		rowDeep = rgb(34, 6, 9),
		rowLine = rgb(255, 66, 62),
		rim = rgb(255, 112, 100),
		seal = crimson.burst,
		burst = crimson.cross,
		ember = crimson.spark,
		rows = rows("SaberSecret", "THE BEAST UNLEASHED", "CRIMSON ULTIMATE", "DAYWALKER CROSS IN CRIMSON STEEL"),
	},
	InvisibleHeroSecret = {
		sheet = "InvisibleHeroSecret",
		map = "CelestialTeflanMap",
		light = rgb(190, 222, 255),
		fog = rgb(3, 11, 25),
		name = { rgb(236, 254, 255), rgb(98, 214, 255), rgb(28, 116, 240) },
		rowTop = rgb(18, 64, 116),
		rowDeep = rgb(7, 24, 50),
		rowLine = rgb(70, 200, 255),
		rim = rgb(140, 234, 255),
		seal = azure.lens,
		burst = heroes.InvisibleHeroSecret.hitEffect :: Picture,
		ember = azure.seed,
		rows = rows("InvisibleHeroSecret", "AZURE AND WHITE", "AZURE ULTIMATE", "FORCE FIELDS IN BRIGHT CYAN"),
	},
	OracleSecret = {
		sheet = "OracleSecret",
		map = "OriginTheCreatorMap",
		light = rgb(206, 236, 240),
		fog = rgb(3, 15, 19),
		name = { rgb(255, 255, 255), rgb(170, 250, 252), rgb(26, 178, 196) },
		rowTop = rgb(20, 76, 88),
		rowDeep = rgb(7, 29, 36),
		rowLine = rgb(108, 236, 242),
		rim = rgb(196, 252, 255),
		seal = diamond.halo,
		burst = diamond.burst,
		ember = diamond.orb,
		rows = rows("OracleSecret", "SPECTRAL WHITE", "SPECTRAL ULTIMATE", "RADIANT AEGIS IN CYAN LIGHT"),
	},
	GodKillerSecret = {
		sheet = "GodKillerSecret",
		map = "CelestialZyraanMap",
		light = rgb(214, 190, 240),
		fog = rgb(10, 4, 18),
		name = { rgb(246, 226, 255), rgb(198, 104, 255), rgb(116, 26, 206) },
		rowTop = rgb(62, 26, 96),
		rowDeep = rgb(23, 9, 38),
		rowLine = rgb(178, 84, 255),
		rim = rgb(206, 134, 255),
		seal = shadow.rift,
		burst = shadow.burst,
		ember = shadow.spark,
		rows = rows("GodKillerSecret", "SHROUDED IN SHADOW", "SHADOW ULTIMATE", "NECROSWORD REAPING IN VIOLET"),
	},
}

-- The New Year event's (docs/NEW_YEAR_EVENT.md), all alike: midnight over the river, the great clock's ring in gold, and
-- the skin's own color. Its window sells them, so they have no banner.
for _, offer in EventOffers.LIST do
	local skinId = offer.skin
	if skinId and EventOffers.tabOf(offer) == EventOffers.NEW_YEAR_TAB then
		local skin = SkinDefinitions[skinId]
		local color = skin.color
		OfferLooks[skinId] = {
			sheet = skin.art,
			map = "NewYearMap",
			light = rgb(222, 214, 240),
			fog = rgb(12, 8, 26),
			name = { rgb(255, 255, 255), color:Lerp(COLORS.White, 0.25), color:Lerp(COLORS.Ink, 0.25) },
			rowTop = color:Lerp(COLORS.Ink, 0.65),
			rowDeep = color:Lerp(COLORS.Ink, 0.85),
			rowLine = color,
			rim = color:Lerp(COLORS.White, 0.35),
			seal = { image = UiIcons.NewYear.Dial, size = Vector2.new(390, 390) },
			burst = { image = UiIcons.NewYear.Firework, size = Vector2.new(128, 128) },
			ember = { image = UiIcons.Spark, size = Vector2.new(64, 64) },
			rows = rows(skinId, "NEW YEAR'S BEST", "FIREWORKS ULTIMATE", "READY FOR MIDNIGHT"),
		}
	end
end

return OfferLooks
