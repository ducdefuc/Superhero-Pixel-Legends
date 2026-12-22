--!strict
-- Hero Bonding system rules, level XP curve, milestone rewards, combat stat bonuses, and hero-specific
-- Lv 5 & Lv 10 Titles. One hero's bond grows at a time while fighting on the equipped team: it
-- auto-picks the first unmaxed hero on the team (or the player's pick) and moves on at max bond.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)

type Bonus = GearTypes.Bonus

export type MilestoneReward = {
	level: number,
	gems: number?,
	emblemTokens: number?,
	eggs: number?,
	largeScrolls: number?,
	hpAtkBonus: number?,
	energyBonus: number?,
	unlockTitle: number?,
	unlockBorder: boolean?,
	unlockMovingBorder: boolean?,
}

export type HeroTitles = {
	lv5: string,
	lv10: string,
}

local BondConfig = {
	MAX_LEVEL = 10,
	TITLE_LEVEL = 5,
	BORDER_LEVEL = 7,
	MOVING_BORDER_LEVEL = 10,

	-- Bond XP gained when clearing a wave while the bonded hero is on the player's team.
	WAVE_XP = 1,
	BOSS_WAVE_XP = 3,

	-- Bond XP required to advance from level N to N + 1.
	XP_TO_NEXT = {
		[1] = 30,
		[2] = 60,
		[3] = 100,
		[4] = 150,
		[5] = 220,
		[6] = 300,
		[7] = 400,
		[8] = 520,
		[9] = 680,
	} :: { [number]: number },

	-- Ordered milestone rewards for Bond Levels 2 through 10. (Eggs were 3 and 5 until 2026-12-22, about
	-- 8 an hour while farming: owner.)
	MILESTONES = {
		{ level = 2, gems = 500 },
		{ level = 3, emblemTokens = 50 },
		{ level = 4, gems = 1500 },
		{ level = 5, hpAtkBonus = 0.05, unlockTitle = 5 },
		{ level = 6, eggs = 1 },
		{ level = 7, unlockBorder = true },
		{ level = 8, gems = 2500 },
		{ level = 9, eggs = 2, largeScrolls = 10 },
		{
			level = 10,
			hpAtkBonus = 0.10,
			energyBonus = 0.03,
			unlockTitle = 10,
			unlockMovingBorder = true,
		},
	} :: { MilestoneReward },

	-- Unique Lv 5 and Lv 10 Bond Titles for every hero.
	TITLES = {
		AngryHero = { lv5 = "UNSTOPPABLE RAGE", lv10 = "WORLD BREAKER" },
		RockHero = { lv5 = "CLOBBERING TIME", lv10 = "UNBREAKABLE STONE" },
		ShieldHero = { lv5 = "FIRST SENTINEL", lv10 = "LIVING LEGEND" },
		SymbioteVigilante = { lv5 = "LETHAL PROTECTOR", lv10 = "SYMBIOTE APEX" },
		ClawMutant = { lv5 = "FERAL TRACKER", lv10 = "ADAMANTIUM FURY" },
		InsectMan = { lv5 = "QUANTUM SCOUT", lv10 = "TITAN OF THE MICROVERSE" },
		SteelMutant = { lv5 = "ORGANIC STEEL", lv10 = "UNYIELDING COLOSSUS" },
		GauntletTitan = { lv5 = "MAD TITAN", lv10 = "INEVITABLE" },
		GiantBuster = { lv5 = "HEAVY ARMOR", lv10 = "TITAN BREAKER" },
		StoneGiant = { lv5 = "GLADIATOR'S ROCK", lv10 = "REVOLUTION CHAMPION" },
		TrunkKing = { lv5 = "ANCIENT ROOTS", lv10 = "MONARCH OF THE GROVE" },
		-- The new heroes get theirs with their kit batch (Claude's proposals, for the owner to change).
		Reptile = { lv5 = "COLD-BLOODED", lv10 = "REGROWN AND RISEN" },
		RinoHero = { lv5 = "HORN FIRST", lv10 = "UNSTOPPABLE STAMPEDE" },
		BosspinHero = { lv5 = "HEAVYWEIGHT", lv10 = "KINGPIN OF CRIME" },
		CullObsi = { lv5 = "OBSIDIAN HIDE", lv10 = "HAMMER OF THE BLACK ORDER" },
		GravelmanHero = { lv5 = "MAN OF SAND", lv10 = "THE SANDSTORM" },
		Crisis = { lv5 = "THE FIRST MUTANT", lv10 = "LAST ONE STANDING" },
		JuggTitan = { lv5 = "NOTHING STOPS HIM", lv10 = "CRIMSON GEM BEARER" },
		AmericaMaria = { lv5 = "STAR PUNCH", lv10 = "ACROSS WORLDS" },
		CorveGlavius = { lv5 = "GOLDEN EDGE", lv10 = "BLACK ORDER" },
		JobMasterHero = { lv5 = "QUICK STUDY", lv10 = "MASTER MIMIC" },
		ProximaNight = { lv5 = "STAR HUNTER", lv10 = "MIDNIGHT STAR" },
		MisterPositiveHero = { lv5 = "SILVER LINING", lv10 = "INNER DEMON" },
		CondorHero = { lv5 = "WING COMMANDER", lv10 = "EYE IN THE SKY" },
		CrossSkeletonHero = { lv5 = "SHORT FUSE", lv10 = "LAST ONE OUT" },
		StingerHero = { lv5 = "BARBED TAIL", lv10 = "VENOM MASTER" },
		AgentHero = { lv5 = "SHADOW OPERATIVE", lv10 = "GHOST OF THE RED ROOM" },
		Akoya = { lv5 = "ROYAL SPEAR", lv10 = "GENERAL OF THE GUARD" },
		Beasto = { lv5 = "BRILLIANT BEAST", lv10 = "SAVAGE GENIUS" },
		ColdSoldier = { lv5 = "WINTER OPERATIVE", lv10 = "REDEEMED ASSASSIN" },
		DareDemon = { lv5 = "MAN WITHOUT FEAR", lv10 = "GUARDIAN OF HELL'S KITCHEN" },
		DeathMonger = { lv5 = "GOLDEN CLAW", lv10 = "USURPER KING" },
		Deathpool = { lv5 = "MERC WITH A MOUTH", lv10 = "UNKILLABLE CHAOS" },
		GodKiller = { lv5 = "NECRO BLADE", lv10 = "SLAYER OF IMMORTALS" },
		InvisibleWarrior = { lv5 = "SILENT BLADE", lv10 = "DESTROYER'S SHADOW" },
		Mpaku = { lv5 = "MOUNTAIN CHIEFTAIN", lv10 = "FIST OF THE GREAT APE" },
		DrSquidHero = { lv5 = "EXTRA HANDS", lv10 = "EIGHT LIMBS" },
		Magika = { lv5 = "DISC WALKER", lv10 = "SOULSWORD" },
		Saber = { lv5 = "NIGHT HUNTER", lv10 = "DAYWALKER" },
		SymbioteFather = { lv5 = "HIVE MIND", lv10 = "KING IN BLACK" },
		Athena = { lv5 = "GOLDEN AEGIS", lv10 = "GODDESS OF WISDOM" },
		AzureMarvel = { lv5 = "PHOTON STAR", lv10 = "ANTIMATTER" },
		InfinityMadRobot = { lv5 = "GEM WHEEL", lv10 = "INFINITY ENGINE" },
		Rowg = { lv5 = "POWER SURGE", lv10 = "TOTAL ABSORPTION" },
		PantherHero = { lv5 = "VIBRANIUM CLAW", lv10 = "KING OF THE PANTHERS" },
		RingHero = { lv5 = "MARTIAL MASTER", lv10 = "LORD OF THE TEN RINGS" },
		SpeedySilver = { lv5 = "BLUR IN MOTION", lv10 = "FASTER THAN SOUND" },
		SpiderHero = { lv5 = "WEB SLINGER", lv10 = "NEIGHBORHOOD LEGEND" },
		StarHero = { lv5 = "GALACTIC OUTLAW", lv10 = "LEGENDARY STAR-RAIDER" },
		ThunderHero = { lv5 = "SON OF THUNDER", lv10 = "STORMBRINGER" },
		Trunk = { lv5 = "SPROUT GUARDIAN", lv10 = "I AM TRUNK" },
		DeceptiveGod = { lv5 = "TRICKSTER PRINCE", lv10 = "GOD OF MISCHIEF" },
		EmpathyAlien = { lv5 = "STARLIGHT EMPATH", lv10 = "HEART OF THE COSMOS" },
		InvisibleHero = { lv5 = "FORCE PROTECTOR", lv10 = "UNSEEN SHIELD" },
		NicholasFurios = { lv5 = "DIRECTOR OF SECRETS", lv10 = "MASTER STRATEGIST" },
		Oracle = { lv5 = "SYNTHETIC MIND", lv10 = "SOLAR SENTINEL" },
		Wung = { lv5 = "GATE KEEPER", lv10 = "MASTER OF THE WARDS" },
		EnigmaHero = { lv5 = "SMOKE ARTIST", lv10 = "MASTER OF ILLUSION" },
		JeanGravy = { lv5 = "MIND SPARK", lv10 = "REBORN IN FLAME" },
		Shukri = { lv5 = "ROYAL INVENTOR", lv10 = "FUTURE'S ARCHITECT" },
		SorcererHero = { lv5 = "MYSTIC ADEPT", lv10 = "SORCERER SUPREME" },
		StretchyHero = { lv5 = "GENIUS EXPLORER", lv10 = "UNBOUND MIND" },
		ArrowHero = { lv5 = "DEADEYE ARCHER", lv10 = "NEVER MISSES" },
		BattleMachine = { lv5 = "ARMORED VANGUARD", lv10 = "WALKING ARSENAL" },
		Conqueror = { lv5 = "TIME TRAVELER", lv10 = "MASTER OF TIMELINES" },
		CowseyeHero = { lv5 = "DEAD AIM", lv10 = "NEVER MISSES TWICE" },
		DrDemice = { lv5 = "IRON MONARCH", lv10 = "EMPEROR OF DOOM" },
		EbonyMao = { lv5 = "SILVER TONGUE", lv10 = "HERALD OF THE BLACK ORDER" },
		ElectricHero = { lv5 = "LIVE WIRE", lv10 = "MASTER OF THE GRID" },
		FlameHero = { lv5 = "FLAME ON", lv10 = "SUPERNOVA" },
		GalaxyLord = { lv5 = "CELESTIAL OUTLAW", lv10 = "STARLIGHT COMMANDER" },
		Gamble = { lv5 = "ACE UP THE SLEEVE", lv10 = "ROYAL FLUSH" },
		GreenImp = { lv5 = "GLIDER MENACE", lv10 = "GOBLIN OVERLORD" },
		Hellene = { lv5 = "VALKYRIE'S BANE", lv10 = "QUEEN OF THE UNDERWORLD" },
		LaserEye = { lv5 = "FIELD LEADER", lv10 = "CRIMSON VISOR" },
		MadRobot = { lv5 = "ROGUE PROTOCOL", lv10 = "AGE OF IRON" },
		MetalHero = { lv5 = "ARMORED GENIUS", lv10 = "INVINCIBLE IRON" },
		MetalSurfer = { lv5 = "HERALD", lv10 = "SENTINEL OF THE SPACEWAYS" },
		SentiRobot = { lv5 = "TARGET LOCK", lv10 = "SENTINEL PRIME" },
		SkullRider = { lv5 = "HELLFIRE", lv10 = "SPIRIT OF VENGEANCE" },
		MindProfessor = { lv5 = "TELEPATHIC MENTOR", lv10 = "MIND OF THE WORLD" },
		Onslay = { lv5 = "PSIONIC STORM", lv10 = "THE ONSLAUGHT" },
		ProfessorMagnet = { lv5 = "MASTER OF MAGNETISM", lv10 = "SOVEREIGN OF METAL" },
		RedSkeleton = { lv5 = "CRIMSON COMMANDER", lv10 = "KEEPER OF THE CUBE" },
		RedWitch = { lv5 = "HEX WEAVER", lv10 = "SCARLET REALITY" },
		RocketVermin = { lv5 = "HEAVY ORDNANCE", lv10 = "ACE MECHANIC" },
		StormMutant = { lv5 = "SKY CALLER", lv10 = "GODDESS OF THE STORM" },
		WingedHero = { lv5 = "SKY SCOUT", lv10 = "SOARING FALCON" },
		ZapperHero = { lv5 = "VIBRO GAUNTLETS", lv10 = "SHOCKWAVE" },
	} :: { [string]: HeroTitles },
}

local MILESTONE_BY_LEVEL: { [number]: MilestoneReward } = {}
for _, reward in BondConfig.MILESTONES do
	MILESTONE_BY_LEVEL[reward.level] = reward
end

function BondConfig.xpToNext(level: number): number
	return BondConfig.XP_TO_NEXT[level] or 0
end

function BondConfig.milestone(level: number): MilestoneReward?
	return MILESTONE_BY_LEVEL[level]
end

-- Returns the hero's Lv 5 and Lv 10 Bond Titles (with a clean fallback for future heroes).
function BondConfig.titlesFor(heroId: string): HeroTitles
	local entry = BondConfig.TITLES[heroId]
	if entry then
		return entry
	end
	local def = HeroDefinitions[heroId]
	local name = if def then string.upper(def.name) else "HERO"
	return {
		lv5 = `{name}'S ALLY`,
		lv10 = `{name} LEGEND`,
	}
end

-- The highest Bond Title unlocked by `heroId` at `bondLevel`, or nil if below Lv 5.
function BondConfig.unlockedTitle(heroId: string, bondLevel: number): string?
	if bondLevel >= BondConfig.MAX_LEVEL then
		return BondConfig.titlesFor(heroId).lv10
	elseif bondLevel >= BondConfig.TITLE_LEVEL then
		return BondConfig.titlesFor(heroId).lv5
	end
	return nil
end

-- Returns the hero's passive combat stat bonuses from Bond level:
-- Lv 1-4: none; Lv 5-9: +5% HP & ATK; Lv 10: +10% HP & ATK, +3% Energy.
function BondConfig.statBonus(bondLevel: number): (number, number)
	if bondLevel >= BondConfig.MAX_LEVEL then
		return 0.10, 0.03
	elseif bondLevel >= BondConfig.TITLE_LEVEL then
		return 0.05, 0
	end
	return 0, 0
end

-- Adds a hero's Bond passive bonuses directly into a `GearTypes.Bonus` table.
function BondConfig.addBonus(bonus: Bonus, bondLevel: number?)
	if bondLevel == nil or bondLevel < BondConfig.TITLE_LEVEL then
		return
	end
	local hpAtk, energy = BondConfig.statBonus(bondLevel)
	bonus.maxHp += hpAtk
	bonus.attack += hpAtk
	bonus.energyGain += energy
end

local function withCommas(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local nextStr, count = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = nextStr
		if count == 0 then
			break
		end
	end
	return s
end

-- Human-readable description of what `level` (2..10) unlocks for `heroId`.
function BondConfig.describeMilestone(heroId: string, level: number): string
	local reward = MILESTONE_BY_LEVEL[level]
	if reward == nil then
		return ""
	end
	local parts: { string } = {}
	if reward.hpAtkBonus then
		local pct = math.round(reward.hpAtkBonus * 100)
		if reward.energyBonus then
			local epct = math.round(reward.energyBonus * 100)
			table.insert(parts, `+{pct}% HP AND ATK, +{epct}% ENERGY`)
		else
			table.insert(parts, `+{pct}% HP AND ATK`)
		end
	end
	if reward.gems then
		table.insert(parts, `+{withCommas(reward.gems)} GEMS`)
	end
	if reward.emblemTokens then
		table.insert(parts, `+{withCommas(reward.emblemTokens)} EMBLEM TOKENS`)
	end
	if reward.eggs then
		table.insert(parts, `+{withCommas(reward.eggs)} PET {if reward.eggs == 1 then "EGG" else "EGGS"}`)
	end
	if reward.largeScrolls then
		table.insert(parts, `+{withCommas(reward.largeScrolls)} LARGE XP SCROLLS`)
	end
	if reward.unlockTitle == 5 then
		table.insert(parts, `TITLE: {BondConfig.titlesFor(heroId).lv5}`)
	elseif reward.unlockTitle == 10 then
		table.insert(parts, `TITLE: {BondConfig.titlesFor(heroId).lv10}`)
	end
	if reward.unlockBorder then
		table.insert(parts, "BORDER")
	end
	if reward.unlockMovingBorder then
		table.insert(parts, "MOVING BORDER")
	end
	return table.concat(parts, "   +   ")
end

return BondConfig
