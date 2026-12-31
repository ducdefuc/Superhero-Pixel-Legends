--!strict
-- The hero skins, by id: another look for one hero, which also makes it stronger while it's worn
-- (docs/EMPEROR_GOD.md, "The skin"; docs/SKINS.md for the seven Secret heroes'). A new skin is an entry here,
-- its sheet in SpriteSheets.heroes, cut like a hero's (tools/sprites), and what sells it (Shop/EventOffers).
-- Saves keep these ids, so never rename one; `name` is free to change.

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

-- A Secret hero's skin (owner, 2026-12-27: 25% stronger, like the Emperor God's), in the SHOP's SKINS tab for
-- good and in the bundle for a week at a time.
local function secret(name: string, hero: string, art: string, color: Color3): Skin
	return {
		name = name,
		hero = hero,
		art = art,
		bonus = 0.25,
		color = color,
		from = "SHOP'S SKINS TAB",
		found = "The SHOP: the SKINS tab, or that week's bundle. Or from another player.",
	}
end

-- A New Year skin (owner, 2026-12-31): the event sells them, and a firework gives one (docs/NEW_YEAR_EVENT.md). The
-- Mythics' are the first for heroes that ascend, so each has a second sheet, `<art>_A`, with the ascended ultimate's
-- pieces (HeroArt).
local function newYear(name: string, hero: string, color: Color3): Skin
	return {
		name = name,
		hero = hero,
		art = `{hero}NewYear`,
		bonus = 0.25,
		color = color,
		from = "NEW YEAR EVENT",
		found = "The New Year event. Or from another player.",
	}
end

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
	-- The Secret heroes' names are the owner's (2026-12-27).
	RedWitchSecret = secret("Scarlet Hex", "RedWitch", "RedWitchSecret", Color3.fromRGB(255, 62, 104)),
	ProfessorMagnetSecret = secret(
		"Magnet X",
		"ProfessorMagnet",
		"ProfessorMagnetSecret",
		Color3.fromRGB(196, 132, 255)
	),
	CrisisSecret = secret("Mega Crisis", "Crisis", "CrisisSecret", Color3.fromRGB(44, 190, 255)),
	SaberSecret = secret("Crimson Beast", "Saber", "SaberSecret", Color3.fromRGB(255, 54, 58)),
	InvisibleHeroSecret = secret("Ace Field", "InvisibleHero", "InvisibleHeroSecret", Color3.fromRGB(74, 208, 255)),
	OracleSecret = secret("Spectral Oracle", "Oracle", "OracleSecret", Color3.fromRGB(140, 246, 250)),
	-- CHALLENGER's reward in the arena's season 1 (ArenaConfig.SKINS), and in SKINS too (owner, 2026-12-28), but in
	-- no weekly bundle.
	GodKillerSecret = {
		name = "Slayer of Gods",
		hero = "GodKiller",
		art = "GodKillerSecret",
		bonus = 0.25,
		color = Color3.fromRGB(184, 78, 255),
		from = "SHOP'S SKINS TAB",
		found = "The SHOP: the SKINS tab. The Arena: CHALLENGER's reward in season 1. Or from another player.",
	},
	-- The two Secrets of 2026-12-30 (docs/NEW_SECRETS.md): Dark Bolt's is the last tier of ELITE on the guild pass's
	-- first season (GuildConfig.SEASONS), Masteros's the last of the HERO PASS (HeroPassConfig).
	DarkBoltSecret = {
		name = "Silent Seraph",
		hero = "DarkBolt",
		art = "DarkBoltSecret",
		bonus = 0.25,
		color = Color3.fromRGB(120, 244, 250),
		from = "GUILD PASS",
		found = "Tier 30 of ELITE on the guild pass, season 1.",
	},
	MasterosSecret = {
		name = "Trophy King",
		hero = "Masteros",
		art = "MasterosSecret",
		bonus = 0.25,
		color = Color3.fromRGB(255, 196, 60),
		from = "HERO PASS",
		found = "Tier 30 of the Hero Pass.",
	},
	-- The names are Claude's proposals.
	AngryHeroNewYear = newYear("Midnight Smash", "AngryHero", Color3.fromRGB(126, 226, 104)),
	JeanGravyNewYear = newYear("Golden Phoenix", "JeanGravy", Color3.fromRGB(255, 150, 60)),
	MadRobotNewYear = newYear("Countdown Machine", "MadRobot", Color3.fromRGB(255, 92, 72)),
	MetalSurferNewYear = newYear("Golden Comet", "MetalSurfer", Color3.fromRGB(240, 226, 190)),
	ThunderHeroNewYear = newYear("Midnight Thunder", "ThunderHero", Color3.fromRGB(255, 214, 92)),
	SorcererHeroNewYear = newYear("Twelfth Hour", "SorcererHero", Color3.fromRGB(255, 190, 70)),
	SkullRiderNewYear = newYear("Burning Midnight", "SkullRider", Color3.fromRGB(255, 166, 48)),
	QuantumLightNewYear = newYear("First Light", "QuantumLight", Color3.fromRGB(255, 236, 170)),
	StormMutantNewYear = newYear("Firework Storm", "StormMutant", Color3.fromRGB(255, 240, 196)),
	MindProfessorNewYear = newYear("Golden Mind", "MindProfessor", Color3.fromRGB(244, 196, 92)),
	HelleneNewYear = newYear("Midnight Queen", "Hellene", Color3.fromRGB(236, 190, 72)),
	RingHeroNewYear = newYear("Golden Gala", "RingHero", Color3.fromRGB(250, 206, 80)),
	ConquerorNewYear = newYear("Last Second", "Conqueror", Color3.fromRGB(96, 156, 255)),
	SentiRobotNewYear = newYear("Black Tie Unit", "SentiRobot", Color3.fromRGB(206, 206, 220)),
	CantoHeroNewYear = newYear("Ring It In", "CantoHero", Color3.fromRGB(255, 206, 84)),
	LivingBeamHeroNewYear = newYear("Golden Hour", "LivingBeamHero", Color3.fromRGB(255, 226, 96)),
	WonderSkrollHeroNewYear = newYear("Party Crasher", "WonderSkrollHero", Color3.fromRGB(150, 214, 62)),
	AbomHeroNewYear = newYear("Big Bash", "AbomHero", Color3.fromRGB(172, 206, 88)),
	RedAngryHeroHeroNewYear = newYear("Short Fuse", "RedAngryHeroHero", Color3.fromRGB(255, 92, 62)),
	ExudosHeroNewYear = newYear("Grand Toast", "ExudosHero", Color3.fromRGB(255, 122, 112)),
	MoleGuyGagintoHeroNewYear = newYear("Crystal Countdown", "MoleGuyGagintoHero", Color3.fromRGB(232, 170, 60)),
	-- The event's own limited hero's (docs/NEW_SECRETS.md).
	HappyHoganNewYear = newYear("Happy New Homan", "HappyHogan", Color3.fromRGB(255, 200, 76)),
}

return SkinDefinitions
