--!strict
-- Changes to a save's progress, worked out on plain data (no Roblox instances), so they can be
-- tested on their own: what a cleared wave gives, levelling up (the player and their heroes), the
-- team. Summons are in Summon/Summoning, hatching pets in Pets/Hatching, and equipping and selling
-- gear in Gear/Armory, and rolling emblems in Emblems/EmblemRolls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local AuctionRules = require(ReplicatedStorage.Features.Auction.AuctionRules)

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local WorldBossRules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local Armory = require(script.Parent.Parent.Gear.Armory)
local ReplacedGear = require(script.Parent.Parent.Gear.ReplacedGear)
local RaidsRules = require(ReplicatedStorage.Features.Raids.RaidsRules)
local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearRolls = require(ReplicatedStorage.Features.Gear.GearRolls)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local RoutinesRules = require(ReplicatedStorage.Features.Routines.RoutinesRules)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetAutoSell = require(ReplicatedStorage.Features.Pets.PetAutoSell)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local ArenaClock = require(script.Parent.Parent.Arena.ArenaClock)
local ArenaProgress = require(script.Parent.Parent.Arena.ArenaProgress)
local DoomProgress = require(script.Parent.Parent.Events.DoomProgress)
local NewYearProgress = require(script.Parent.Parent.Events.NewYearProgress)
local GuildProgress = require(script.Parent.Parent.Guild.GuildProgress)
local HeroPassProgress = require(script.Parent.Parent.HeroPass.HeroPassProgress)
local RoutinesProgress = require(script.Parent.Parent.Routines.RoutinesProgress)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type HeroSave = PlayerDataTypes.HeroSave
type TeamMember = BattleTypes.TeamMember
type WaveRewards = PlayerDataTypes.WaveRewards
type PlayerView = PlayerDataTypes.PlayerView

local Progress = {}

-- Rolls the emblem tokens a wave's enemies drop.
local random = Random.new()

-- The stage numbering the game has now (SaveData.storyLayout).
local STORY_LAYOUT = 2
-- What the last move (1 to 2) did, when chapter 9 of both acts became chapters 9 and 10 (owner, 2026-12-24):
-- each stage now, by the stage whose stars it takes. The goon stages that came in between take the stars of the
-- old stage after them, so whoever had won that one is still past them, and a finished act stays finished.
local SPLIT_STARS = {
	["1-10-1"] = "1-9-5",
	["1-10-2"] = "1-9-5",
	["1-10-3"] = "1-9-6",
	["1-10-4"] = "1-9-6",
	["1-10-5"] = "1-9-7",
	["1-10-6"] = "1-9-7",
	["2-9-3"] = "2-9-3",
	["2-9-4"] = "2-9-3",
	["2-9-5"] = "2-9-4",
	["2-9-6"] = "2-9-4",
	["2-10-1"] = "2-9-5",
	["2-10-2"] = "2-9-5",
	["2-10-3"] = "2-9-6",
	["2-10-4"] = "2-9-6",
}
-- The new chapter 9 materials, by the one chapter 9 gave before: a save starts with as many of the new one.
local SPLIT_MATERIALS = { MaskShard = "OscorpIsotope", ExtremisEmber = "RingFragment" }

-- A save's sealed items of one kind, by id: whole counts of 1 or more. An id the game doesn't know is kept, for a
-- save a newer version wrote.
local function sealedCopies(saved: unknown): { [string]: number }
	local clean: { [string]: number } = {}
	if typeof(saved) == "table" then
		for id: unknown, count: unknown in saved :: { [any]: any } do
			if typeof(id) == "string" and typeof(count) == "number" and count >= 1 and count < math.huge then
				clean[id] = math.floor(count)
			end
		end
	end
	return clean
end

-- Moves a save's stars and materials to the stages the game has now, one step for each time they changed.
local function moveStory(data: SaveData, story: { [string]: any })
	local layout = if typeof(data.storyLayout) == "number" then data.storyLayout else 0
	-- Nothing to move, or a save from a newer version: marking that one as this numbering would have the newer
	-- version move it a second time.
	if layout >= STORY_LAYOUT then
		return
	end
	for _, difficulty in StoryConfig.DIFFICULTIES do
		local saved = story[difficulty]
		if typeof(saved) ~= "table" then
			continue
		end
		-- 0 to 1: act 2's chapter 9 had seven stages at first. Its sixth, the elite Ezzkil Sten, became the
		-- third, in place of a goon stage, and its last boss went from seventh to sixth (owner, 2026-12-24). A
		-- win over either goes with them.
		if layout < 1 then
			saved["2-9-3"] = saved["2-9-6"] or saved["2-9-3"]
			saved["2-9-6"] = saved["2-9-7"]
			saved["2-9-7"] = nil
		end
		if layout < 2 then
			local before = table.clone(saved)
			for _, old in SPLIT_STARS do
				saved[old] = nil
			end
			for new, old in SPLIT_STARS do
				saved[new] = before[old]
			end
		end
	end
	if layout < 2 then
		for new, old in SPLIT_MATERIALS do
			local count = math.max(data.materials[new] or 0, data.materials[old] or 0)
			data.materials[new] = if count > 0 then count else nil
		end
	end
	data.storyLayout = STORY_LAYOUT
end

-- An empty save. New saves start as a copy of this; saves made before a field existed get that
-- field from here when they load.
function Progress.template(): SaveData
	return {
		gems = 0,
		scrolls = { small = 0, medium = 0, large = 0 },
		level = 1,
		xp = 0,
		heroes = {},
		skins = {},
		skinItems = {},
		team = {},
		teamPresets = {},
		activePreset = 1,
		bestWave = 0,
		bestWaveAt = 0,
		checkpoint = 1,
		settings = SettingsConfig.defaults(),
		auction = AuctionRules.new(),
		starterGiven = false,
		tutorial = TutorialConfig.NONE,
		pity = 0,
		summonLog = {},
		mythicTokens = 0,
		luckyRecruits = 0,
		arenaTickets = 0,
		heroItems = {},
		eggs = 0,
		pets = {},
		equippedPet = 0,
		nextPetId = 1,
		petLog = {},
		unlockedPets = {},
		gear = {},
		nextGearId = 1,
		gearLog = {},
		ore = 0,
		materials = {},
		gearAutoSell = {},
		petAutoSell = {},
		reforgeId = 0,
		reforgeQuality = 0,
		reforgePity = {},
		emblems = {},
		emblemTokens = 0,
		emblemSkip = {},
		emblemPity = 0,
		story = { Normal = {}, Hard = {}, Nightmare = {} },
		-- 0, so a save from before the field is still seen as one: normalize sets it.
		storyLayout = 0,
		bondingHero = "",
		iconHero = "",
		lastSeen = 0,
		playtime = 0,
		bossRush = BossRushRules.newSave(),
		originBoss = OriginBossRules.newSave(),
		worldBoss = WorldBossRules.newSave(),
		raids = RaidsRules.newSave(),
		rewards = RewardsProgress.newSave(),
		doom = DoomProgress.newSave(),
		newYear = NewYearProgress.newSave(),
		arena = ArenaRules.newSave(),
		guild = GuildProgress.newSave(),
		heroPass = HeroPassRules.newSave(),
		routine = RoutinesRules.newSave(),
		infinityGems = 0,
		passes = {},
		passItems = {},
		-- No gemUpgradesOld or autoSellFree here: Reconcile would put them in older saves before normalize has looked.
		passUpgrades = {},
		packsBought = {},
		receipts = {},
		giftTarget = { pass = "", userId = 0, name = "", time = 0 },
		adminGifts = {},
		shopLog = {},
		beatFloorDay = 0,
		beatFloorUsed = 0,
		skipDay = 0,
		skipsUsed = 0,
		vipGiftDay = 0,
		vip = VipRules.newSave(),
	}
end

-- `team` (anything) as a team the save can field, one entry per place (TeamSlots): a hero that isn't
-- in the game any more (Heroes/HeroVault), isn't owned or is on it twice leaves its place open, and
-- the others keep theirs. May be left with nobody.
local function cleanTeam(data: SaveData, team: unknown): { string }
	local places = TeamSlots.padded(if typeof(team) == "table" then team :: { string } else {})
	local onTeam: { [string]: boolean } = {}
	for index, heroId in places do
		if
			typeof(heroId) ~= "string"
			or HeroDefinitions[heroId] == nil
			or data.heroes[heroId] == nil
			or onTeam[heroId]
		then
			places[index] = TeamSlots.OPEN
		else
			onTeam[heroId] = true
		end
	end
	return places
end

-- The active saved team is the team (SaveData.teamPresets).
local function syncActivePreset(data: SaveData)
	data.teamPresets[data.activePreset] = table.clone(data.team)
end

-- Fills in what saves made before a hero field existed are missing (ProfileStore's Reconcile only
-- fills in the top level).
function Progress.normalize(data: SaveData)
	for _, hero in data.heroes do
		local loose = hero :: any
		loose.xp = if typeof(loose.xp) == "number" then loose.xp else 0
		loose.grade = if typeof(loose.grade) == "number" then loose.grade else 0
		loose.level = if typeof(loose.level) == "number" then math.clamp(loose.level, 1, HeroStats.MAX_LEVEL) else 1
		loose.bondLevel = if typeof(loose.bondLevel) == "number"
			then math.clamp(math.floor(loose.bondLevel), 1, BondConfig.MAX_LEVEL)
			else 1
		loose.bondXp = if typeof(loose.bondXp) == "number" and loose.bondLevel < BondConfig.MAX_LEVEL
			then math.max(math.floor(loose.bondXp), 0)
			else 0
		loose.ascended = if loose.ascended == true then true else nil
	end
	-- Only Rare to Mythic heroes ascend (a hero whose rarity changed loses the flag).
	for heroId, hero in data.heroes do
		if hero.ascended and not HeroStats.canAscend(heroId) then
			hero.ascended = nil
		end
	end
	-- Owned skins are paid for, so one this version doesn't know stays owned; it just can't be worn. A
	-- hero only wears its own, and only an owned one.
	local skins: { [string]: boolean } = {}
	if typeof(data.skins) == "table" then
		for skinId: unknown, has: unknown in data.skins do
			if typeof(skinId) == "string" and has == true then
				skins[skinId] = true
			end
		end
	end
	data.skins = skins
	-- Sealed ones the same (saves from before 2026-12-27 have none), and sealed gamepasses (2026-12-31).
	data.skinItems = sealedCopies((data :: any).skinItems)
	data.passItems = sealedCopies((data :: any).passItems)
	for heroId, hero in data.heroes do
		local worn = Skins.valid(heroId, hero.skin)
		hero.skin = if worn and skins[worn] then worn else nil
	end
	-- The tutorial only waits for a player who got their free recruits with it in the game.
	if
		data.tutorial ~= TutorialConfig.PENDING
		and data.tutorial ~= TutorialConfig.DONE
		and not TutorialConfig.mission(data.tutorial)
	then
		data.tutorial = TutorialConfig.NONE
	end
	-- When the best wave was reached: now, for a save from before it was kept.
	local reached = (data :: any).bestWaveAt
	local now = os.time()
	data.bestWaveAt = if data.bestWave <= 0
		then 0
		elseif typeof(reached) == "number" and reached >= 1 then math.min(math.floor(reached), now)
		else now
	-- The equipped pet has to be one the player owns.
	local equipped = false
	for _, pet in data.pets do
		local loose = pet :: any
		loose.quality = if typeof(loose.quality) == "number" then math.clamp(loose.quality, 0, 1) else 0
		loose.stars = if typeof(loose.stars) == "number"
			then math.clamp(math.floor(loose.stars), 0, PetConfig.MAX_STARS)
			else 0
		-- Pets from before locks (2026-12-31) are unlocked.
		loose.locked = if loose.locked == true then true else nil
		equipped = equipped or pet.id == data.equippedPet
		-- New pets never get an id that's already taken.
		data.nextPetId = math.max(data.nextPetId, pet.id + 1)
	end
	if not equipped then
		data.equippedPet = 0
	end
	-- Unlocked pets: only pets in the game, plus the ones the player has and the ones in the pet log
	-- (so a save from before they were kept gets back pets it hatched and sold, as far as the log goes).
	local unlocked: { [string]: boolean } = {}
	local function unlock(petId: unknown)
		if typeof(petId) == "string" and PetDefinitions[petId] then
			unlocked[petId] = true
		end
	end
	if typeof(data.unlockedPets) == "table" then
		for petId in data.unlockedPets do
			unlock(petId)
		end
	end
	for _, pet in data.pets do
		unlock(pet.petId)
	end
	for _, entry in data.petLog do
		for _, petId in entry.pets do
			unlock(petId)
		end
	end
	data.unlockedPets = unlocked
	-- Gear: a piece goes back to the bag if it isn't in the game (any more), its hero isn't owned or
	-- isn't in the game (any more: Heroes/HeroVault), or its hero already wears a piece in its slot
	-- (the first one stays). A piece taken out of the game becomes the one that replaces it first, in the
	-- same slot, so its hero keeps wearing it.
	local wearing: { [string]: boolean } = {}
	for _, piece in data.gear do
		local loose = piece :: any
		piece.gearId = ReplacedGear[piece.gearId] or piece.gearId
		loose.hero = if typeof(loose.hero) == "string" then loose.hero else ""
		loose.quality = if typeof(loose.quality) == "number" then math.clamp(loose.quality, 0, 1) else 0
		-- Pieces from before POWER UP are +0.
		loose.level = if typeof(loose.level) == "number"
			then math.clamp(math.floor(loose.level), 0, GearConfig.MAX_LEVEL)
			else 0
		-- Pieces from before locks (2026-12-28) are unlocked.
		loose.locked = if loose.locked == true then true else nil
		-- Pieces from before their stats were rolled one by one (2026-12-22) get the ones their quality
		-- rolls, the same every time, and so does a piece whose stats don't fit the game any more.
		if not GearRolls.valid(piece.gearId, loose.rolls) then
			loose.rolls = GearRolls.roll(piece.gearId, piece.quality)
		end
		local definition = GearDefinitions[piece.gearId]
		if piece.hero ~= "" then
			local key = if definition then `{piece.hero}/{definition.slot}` else ""
			if
				definition == nil
				or data.heroes[piece.hero] == nil
				or HeroDefinitions[piece.hero] == nil
				or wearing[key]
			then
				piece.hero = ""
			else
				wearing[key] = true
			end
		end
		-- New pieces never get an id that's already taken.
		data.nextGearId = math.max(data.nextGearId, piece.id + 1)
	end
	-- Ore and materials: whole numbers, never below 0, and only materials in the game.
	data.ore = math.max(math.floor(data.ore), 0)
	local materials: { [string]: number } = {}
	for materialId, count in data.materials do
		if GearMaterials.byId[materialId] and typeof(count) == "number" and count >= 1 then
			materials[materialId] = math.floor(count)
		end
	end
	data.materials = materials
	-- AUTO SELL: only boxes that can be ticked, once each.
	local autoSell: { string } = {}
	for _, key in data.gearAutoSell do
		if typeof(key) == "string" and GearUpgrade.isAutoSellKey(key) and not table.find(autoSell, key) then
			table.insert(autoSell, key)
		end
	end
	data.gearAutoSell = autoSell
	-- The pets' boxes the same (saves from before 2026-12-31 have none).
	local petAutoSell: { string } = {}
	local petBoxes: unknown = (data :: any).petAutoSell
	if typeof(petBoxes) == "table" then
		for _, key: unknown in petBoxes :: { [unknown]: unknown } do
			if typeof(key) == "string" and PetAutoSell.isKey(key) and not table.find(petAutoSell, key) then
				table.insert(petAutoSell, key)
			end
		end
	end
	data.petAutoSell = petAutoSell
	-- AUTO SELL is free since 2027-01-01. Boxes ticked before it was a pass did nothing without one, so they're
	-- cleared once: no drop is sold that its player has long forgotten. Later ticks are their own.
	if data.autoSellFree ~= true then
		data.autoSellFree = true
		if not Passes.has(data, "AutoSell") then
			data.gearAutoSell = {}
		end
		if not Passes.has(data, "MultiSell") then
			data.petAutoSell = {}
		end
	end
	-- A reforge choice waits only on a piece the player still has, with a roll below perfect.
	local waiting = false
	for _, piece in data.gear do
		waiting = waiting or piece.id == data.reforgeId
	end
	if not waiting or typeof(data.reforgeQuality) ~= "number" then
		data.reforgeId = 0
		data.reforgeQuality = 0
	else
		data.reforgeQuality = math.clamp(data.reforgeQuality, 0, 0.999999)
	end
	-- Reforge pity: whole counts below REFORGE_PITY, for rarities that have a reforge price.
	local pity: { [string]: number } = {}
	if typeof(data.reforgePity) == "table" then
		for rarity, count in data.reforgePity do
			if GearConfig.REFORGE_ORE[rarity] and typeof(count) == "number" and count >= 1 then
				pity[rarity] = math.clamp(math.floor(count), 0, GearConfig.REFORGE_PITY - 1)
			end
		end
	end
	data.reforgePity = pity
	-- Emblems: only owned heroes wear one, and only emblems in the game (any more).
	for heroId, emblemId in data.emblems do
		if data.heroes[heroId] == nil or typeof(emblemId) ~= "string" or EmblemDefinitions[emblemId] == nil then
			data.emblems[heroId] = nil
		end
	end
	local skip: { string } = {}
	for _, rarity in data.emblemSkip do
		if table.find(EmblemConfig.RARITIES, rarity) and not table.find(skip, rarity) then
			table.insert(skip, rarity)
		end
	end
	data.emblemSkip = skip
	data.emblemTokens = math.max(math.floor(data.emblemTokens), 0)
	data.emblemPity = math.clamp(math.floor(data.emblemPity), 0, EmblemConfig.PITY_ROLLS)
	-- Existing roster heroes stay bound. Never infer unopened copies from ownership or logs.
	local savedItems = (data :: any).heroItems
	data.heroItems = {}
	if typeof(savedItems) == "table" then
		local function copies(n: unknown): number
			return if typeof(n) == "number" and n > 0 and n < math.huge then math.floor(n) else 0
		end
		for id, stack in savedItems do
			local definition = if typeof(id) == "string" then HeroDefinitions[id] else nil
			if definition and SummonConfig.isHeroItem(definition.rarity) and typeof(stack) == "table" then
				-- Older saves counted the copies pulled with Robux's help apart, in `paid`.
				local count = copies(stack.earned) + copies(stack.paid)
				if count > 0 then
					data.heroItems[id] = { earned = count }
				end
			end
		end
	end

	-- Mythic tokens: a whole number, 0 or more (0 for saves from before them).
	local tokens = (data :: any).mythicTokens
	data.mythicTokens = if typeof(tokens) == "number" and tokens == tokens then math.max(math.floor(tokens), 0) else 0
	-- Lucky Recruits and the Arena Tickets that don't come back, the same way.
	local lucky = (data :: any).luckyRecruits
	data.luckyRecruits = if typeof(lucky) == "number" and lucky == lucky then math.max(math.floor(lucky), 0) else 0
	local extra = (data :: any).arenaTickets
	data.arenaTickets = if typeof(extra) == "number" and extra == extra then math.max(math.floor(extra), 0) else 0
	-- Story stars: a table for every difficulty, and only stages that are in the game, with 1 to 3.
	local story = (if typeof(data.story) == "table" then data.story else {}) :: { [string]: any }
	moveStory(data, story)
	local cleaned: { [string]: { [string]: number } } = {}
	for _, difficulty in StoryConfig.DIFFICULTIES do
		local stars: { [string]: number } = {}
		local saved = story[difficulty]
		if typeof(saved) == "table" then
			for key, value in saved do
				if typeof(key) == "string" and typeof(value) == "number" and StoryDefinitions.find(key) then
					stars[key] = math.clamp(math.floor(value), 1, 3)
				end
			end
		end
		cleaned[difficulty] = stars
	end
	data.story = cleaned
	-- Boss Rush: a best of 0 to the number of bosses, and a whole number of seeds, 0 or more (a save
	-- from before the seeds had a last egg time instead, which is dropped).
	data.originBoss = OriginBossRules.normalize((data :: any).originBoss, data.heroes)
	data.worldBoss = WorldBossRules.normalize((data :: any).worldBoss)
	data.raids = RaidsRules.normalize((data :: any).raids, data.heroes)
	data.doom = DoomProgress.normalize((data :: any).doom)
	data.newYear = NewYearProgress.normalize((data :: any).newYear)
	data.arena = ArenaRules.normalize((data :: any).arena, data.heroes)
	data.guild = GuildProgress.normalize((data :: any).guild)
	data.heroPass = HeroPassRules.normalize((data :: any).heroPass)
	data.routine = RoutinesRules.normalize((data :: any).routine)
	Armory.claimRaidDrops(data)
	local savedRush = (data :: any).bossRush
	local rush = (if typeof(savedRush) == "table" then savedRush else {}) :: { [string]: any }
	data.bossRush = {
		best = if typeof(rush.best) == "number"
			then math.clamp(math.floor(rush.best), 0, #BossRushDefinitions.BOSSES)
			else 0,
		firstCleared = rush.firstCleared == true,
		seeds = if typeof(rush.seeds) == "number" and rush.seeds == rush.seeds
			then math.max(math.floor(rush.seeds), 0)
			else 0,
		cooldownUntil = if typeof(rush.cooldownUntil) == "number" and rush.cooldownUntil == rush.cooldownUntil
			then math.max(math.floor(rush.cooldownUntil), 0)
			else 0,
	}

	-- Bonding: active hero (synced to the equipped team after the team is cleaned below). Bond titles and
	-- borders are gone (owner, 2026-12-24), so what older saves had equipped is dropped.
	local looseData = data :: any
	data.bondingHero = if typeof(looseData.bondingHero) == "string" then looseData.bondingHero else ""
	looseData.equippedTitleHero = nil
	looseData.equippedBorderHero = nil

	-- The player's icon must be a hero they own; saves from before it follow the team's lead hero.
	local iconHero = looseData.iconHero
	data.iconHero = if typeof(iconHero) == "string"
			and data.heroes[iconHero]
			and HeroDefinitions[iconHero]
		then iconHero
		else ""

	-- MORE: settings from before a setting existed get its default, and the rewards' tables are
	-- filled in (SettingsConfig, RewardsProgress).
	data.settings = SettingsConfig.normalize((data :: any).settings)
	RewardsProgress.normalize(data)
	-- The Robux shop: a pass id no longer in ShopConfig is dropped, and the free speeds' top (3x
	-- needs 3x Speed) holds the saved speed.
	local passes = if typeof((data :: any).passes) == "table" then (data :: any).passes else {}
	local cleanPasses: { [string]: string } = {}
	for passId, how in passes do
		if ShopConfig.PASSES[passId] and (how == "Bought" or how == "Gift") then
			cleanPasses[passId] = how
		end
	end
	data.passes = cleanPasses
	-- Kept as bought even over today's cap (Passes.upgrades counts up to it).
	local upgrades = if typeof((data :: any).passUpgrades) == "table" then (data :: any).passUpgrades else {}
	local cleanUpgrades: { [string]: number } = {}
	local function addUpgrades(passId: string, count: unknown)
		if ShopConfig.UPGRADES[passId] and typeof(count) == "number" and count >= 1 and count < math.huge then
			cleanUpgrades[passId] = (cleanUpgrades[passId] or 0) + math.floor(count)
		end
	end
	for passId, count in upgrades do
		addUpgrades(passId, count)
	end
	-- The Gem Multipliers of 2026-12-27, from before they were 2x Gems' upgrades.
	local gemUpgrades = cleanUpgrades.DoubleGems or 0
	addUpgrades("DoubleGems", (data :: any).gemBoosts);
	(data :: any).gemBoosts = nil
	data.passUpgrades = cleanUpgrades
	-- Gems' upgrades were lowered on 2027-01-01 (ShopConfig's oldStep), and the ones bought before keep what they gave:
	-- every one in a save that hasn't been loaded since, and the Gem Multipliers.
	local allGemUpgrades = cleanUpgrades.DoubleGems or 0
	local oldGemUpgrades = data.gemUpgradesOld
	if typeof(oldGemUpgrades) ~= "number" or oldGemUpgrades ~= oldGemUpgrades then
		oldGemUpgrades = gemUpgrades
	end
	data.gemUpgradesOld =
		math.clamp(math.floor(oldGemUpgrades :: number) + allGemUpgrades - gemUpgrades, 0, allGemUpgrades)
	VipRules.normalize(data)
	if typeof(data.infinityGems) ~= "number" or data.infinityGems ~= data.infinityGems then
		data.infinityGems = 0
	end
	data.infinityGems = math.max(math.floor(data.infinityGems), 0)
	local target = (data :: any).giftTarget
	if typeof(target) ~= "table" or typeof(target.userId) ~= "number" then
		data.giftTarget = { pass = "", userId = 0, name = "", time = 0 }
	end
	if typeof((data :: any).adminGifts) ~= "table" then
		data.adminGifts = {}
	end
	if not Passes.speedAllowed(data, data.settings.speed) then
		data.settings.speed = ShopConfig.FREE_SPEED
	end

	-- The team: a hero that isn't in the game any more (Heroes/HeroVault), isn't owned or is on it
	-- twice leaves its place open, and the others keep theirs. The Heroes menu reads every hero on the
	-- team from HeroDefinitions, so a vaulted one kept it from opening, and the server turned down
	-- every team the menu sent back with it. A team left with nobody gets the best the player can
	-- field (empty if they own no heroes yet).
	local places = cleanTeam(data, data.team)
	data.team = if TeamSlots.count(places) > 0 then places else Progress.bestTeam(data)

	-- The saved teams (the Heroes menu's tabs 1 to 4): the same clean-up, but a saved team may be
	-- left empty. Saves from before them get the team in tab 1 and empty tabs after it.
	local active = (data :: any).activePreset
	data.activePreset = if typeof(active) == "number" and active == active
		then math.clamp(math.floor(active), 1, TeamSlots.PRESETS)
		else 1
	local presets = if typeof((data :: any).teamPresets) == "table" then (data :: any).teamPresets else {}
	local savedTeams: { { string } } = {}
	for index = 1, TeamSlots.PRESETS do
		savedTeams[index] = cleanTeam(data, presets[index])
	end
	data.teamPresets = savedTeams
	syncActivePreset(data)
	Progress.syncBondingHero(data)
end

-- For Studio's test save (PlayerDataConfig.STUDIO_TEST_SAVE): the save owns every hero in the game
-- it doesn't own yet, at level 1 and +0, and the free recruits are skipped. A save with no team
-- gets the best team it can field, as the free recruits would give it. It also gets every pet it
-- doesn't have, at grade S (quality 1), PetConfig.TEST_SAVE_EGGS eggs if it has none, and every
-- piece of gear it doesn't have, in the bag, with GearConfig.TEST_SAVE_QUALITIES in turn,
-- EmblemConfig.TEST_SAVE_TOKENS emblem tokens if it has none, SummonConfig.TEST_SAVE_MYTHIC_TOKENS
-- mythic tokens if it has none, and GearConfig's test ore and materials if it has none. It owns every
-- skin too, and wears none until one is put on.
function Progress.giveAllHeroes(data: SaveData)
	for skinId in SkinDefinitions do
		data.skins[skinId] = true
	end
	for heroId in HeroDefinitions do
		if data.heroes[heroId] == nil then
			data.heroes[heroId] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		end
	end
	data.starterGiven = true
	if TeamSlots.count(data.team) == 0 then
		data.team = Progress.bestTeam(data)
	end
	Progress.syncBondingHero(data)
	local owned: { [string]: boolean } = {}
	for _, pet in data.pets do
		owned[pet.petId] = true
	end
	local petIds: { string } = {}
	for petId in PetDefinitions do
		if not owned[petId] then
			table.insert(petIds, petId)
		end
	end
	table.sort(petIds)
	for _, petId in petIds do
		table.insert(data.pets, { id = data.nextPetId, petId = petId, quality = 1, stars = 0 })
		data.unlockedPets[petId] = true
		data.nextPetId += 1
	end
	if data.eggs == 0 then
		data.eggs = PetConfig.TEST_SAVE_EGGS
	end
	local ownedGear: { [string]: boolean } = {}
	for _, piece in data.gear do
		ownedGear[piece.gearId] = true
	end
	local gearIds: { string } = {}
	for gearId in GearDefinitions do
		if not ownedGear[gearId] then
			table.insert(gearIds, gearId)
		end
	end
	table.sort(gearIds)
	local qualities = GearConfig.TEST_SAVE_QUALITIES
	for index, gearId in gearIds do
		if #data.gear >= Passes.gearBag(data) then
			break
		end
		local quality = qualities[(index - 1) % #qualities + 1]
		table.insert(data.gear, {
			id = data.nextGearId,
			gearId = gearId,
			quality = quality,
			rolls = GearRolls.roll(gearId, quality),
			hero = "",
			level = 0,
		})
		data.nextGearId += 1
	end
	if data.emblemTokens == 0 then
		data.emblemTokens = EmblemConfig.TEST_SAVE_TOKENS
	end
	if data.mythicTokens == 0 then
		data.mythicTokens = SummonConfig.TEST_SAVE_MYTHIC_TOKENS
	end
	if data.luckyRecruits == 0 then
		data.luckyRecruits = SummonConfig.TEST_SAVE_LUCKY_RECRUITS
	end
	-- Enough ore and material to try every part of Heroes > UPGRADE > GEAR.
	if data.ore == 0 then
		data.ore = GearConfig.TEST_SAVE_ORE
	end
	for _, material in GearMaterials.LIST do
		if (data.materials[material.id] or 0) == 0 then
			data.materials[material.id] = GearConfig.TEST_SAVE_MATERIALS
		end
	end
end

-- For admin mode's save (AdminService): what giveAllHeroes gives, then every hero at MAX_LEVEL and
-- the top grade (SummonConfig.MAX_GRADE), every pet at grade S and every piece of gear at the
-- best S roll. The currencies are AdminService's.
function Progress.maxEverything(data: SaveData)
	Progress.giveAllHeroes(data)
	for _, hero in data.heroes do
		hero.level = HeroStats.MAX_LEVEL
		hero.xp = 0
		hero.grade = SummonConfig.MAX_GRADE
		hero.bondLevel = BondConfig.MAX_LEVEL
		hero.bondXp = 0
	end
	Progress.syncBondingHero(data)
	for _, pet in data.pets do
		pet.quality = 1
	end
	for _, piece in data.gear do
		-- The same stats, each at its best.
		local rolls = table.clone(piece.rolls or GearRolls.roll(piece.gearId, 1))
		for stat in rolls do
			rolls[stat] = 1
		end
		piece.quality = 1
		piece.rolls = rolls
	end
end

-- Adds player XP, levelling up as many times as it fills. Returns the levels gained.
function Progress.addXp(data: SaveData, xp: number): number
	data.xp += xp
	local gained = 0
	while data.xp >= PlayerDataConfig.xpToNext(data.level) do
		data.xp -= PlayerDataConfig.xpToNext(data.level)
		data.level += 1
		gained += 1
	end
	return gained
end

-- Gives hero `heroId` `xp` hero XP, levelling it up as many times as it fills, up to
-- HeroStats.MAX_LEVEL (where it keeps no XP). Returns the levels gained.
function Progress.addHeroXp(data: SaveData, heroId: string, xp: number): number
	local hero: HeroSave? = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.level >= HeroStats.MAX_LEVEL or xp <= 0 then
		return 0
	end
	hero.xp += xp
	local gained = 0
	while hero.level < HeroStats.MAX_LEVEL and hero.xp >= HeroStats.xpToNext(hero.level) do
		hero.xp -= HeroStats.xpToNext(hero.level)
		hero.level += 1
		gained += 1
	end
	if hero.level >= HeroStats.MAX_LEVEL then
		hero.xp = 0
	end
	return gained
end

-- Gives every hero the battle team fights with (Progress.battleTeam) `xp` hero XP for fighting
-- (PlayerDataConfig.HERO_XP_SHARE), fallen ones too. Returns the heroes that levelled up and their
-- new levels.
function Progress.teamXp(data: SaveData, xp: number): { PlayerDataTypes.HeroLevelUp }
	local levelled: { PlayerDataTypes.HeroLevelUp } = {}
	if xp <= 0 then
		return levelled
	end
	for _, member in Progress.battleTeam(data) do
		if Progress.addHeroXp(data, member.id, xp) > 0 then
			table.insert(levelled, { heroId = member.id, level = data.heroes[member.id].level })
		end
	end
	return levelled
end

-- First owned, unmaxed hero on the equipped team (front slot first), or "" when everyone on the
-- equipped team is already at max Bond (or the team is empty).
local function firstUnmaxedOnTeam(data: SaveData): string
	for _, heroId in TeamSlots.members(data.team) do
		local hero = data.heroes[heroId]
		if hero and HeroDefinitions[heroId] and hero.bondLevel < BondConfig.MAX_LEVEL then
			return heroId
		end
	end
	return ""
end

-- Keeps `data.bondingHero` on an owned, unmaxed hero in the equipped team: preserves the current
-- pick if it is still on `data.team` and below MAX_LEVEL, otherwise auto-picks the first unmaxed
-- hero on `data.team` (or "" when everyone on the team is maxed).
function Progress.syncBondingHero(data: SaveData): string
	local current = data.bondingHero
	if current ~= "" and table.find(data.team, current) ~= nil then
		local hero = data.heroes[current]
		if hero and HeroDefinitions[current] and hero.bondLevel < BondConfig.MAX_LEVEL then
			return current
		end
	end
	local picked = firstUnmaxedOnTeam(data)
	data.bondingHero = picked
	return picked
end

-- Grants Bond XP to `heroId`, auto-awarding any crossed Lv 2..10 milestone rewards. Returns levels gained.
function Progress.addBondXp(data: SaveData, heroId: string, xp: number): number
	local hero: HeroSave? = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.bondLevel >= BondConfig.MAX_LEVEL or xp <= 0 then
		return 0
	end
	hero.bondXp += xp
	local gained = 0
	while hero.bondLevel < BondConfig.MAX_LEVEL do
		local need = BondConfig.xpToNext(hero.bondLevel)
		if need <= 0 or hero.bondXp < need then
			break
		end
		hero.bondXp -= need
		hero.bondLevel += 1
		gained += 1
		local reward = BondConfig.milestone(hero.bondLevel)
		if reward then
			if reward.gems then
				data.gems += reward.gems
				GemFlow.note(data, "Gems", reward.gems, "Bond")
			end
			if reward.emblemTokens then
				data.emblemTokens += reward.emblemTokens
			end
			if reward.eggs then
				data.eggs += reward.eggs
			end
			if reward.largeScrolls then
				data.scrolls.large += reward.largeScrolls
			end
		end
	end
	if hero.bondLevel >= BondConfig.MAX_LEVEL then
		hero.bondXp = 0
		if data.bondingHero == heroId then
			data.bondingHero = firstUnmaxedOnTeam(data)
		end
	end
	return gained
end

-- Selects `heroId` as the active hero whose Bond grows when it fights on the team.
function Progress.setBondingHero(data: SaveData, heroId: string): boolean
	local hero = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.bondLevel >= BondConfig.MAX_LEVEL then
		return false
	end
	data.bondingHero = heroId
	return true
end

-- Picks `heroId`, which must be owned, as the player's icon ("" follows the team's lead hero).
-- Returns whether it could.
function Progress.setIconHero(data: SaveData, heroId: string): boolean
	if heroId ~= "" and (data.heroes[heroId] == nil or HeroDefinitions[heroId] == nil) then
		return false
	end
	data.iconHero = heroId
	return true
end

-- The Infinite run was lost on `wave`: it starts again from its checkpoint (wave 1 without
-- checkpoints).
function Progress.runLost(data: SaveData, wave: number)
	data.checkpoint = Waves.checkpointFor(wave)
end

-- Gives what clearing `wave` is worth, and moves the best wave and the checkpoint on.
function Progress.clearWave(data: SaveData, wave: number): WaveRewards
	local boss = Waves.isBossWave(wave)
	local firstTime = wave > data.bestWave
	-- 2x GEMS and VIP raise every fight's gems (Passes.gems), milestones too. The hero XP comes from
	-- the XP before VIP's player XP, which has its own VIP boost.
	local baseXp = PlayerDataConfig.XP_PER_WAVE_NUMBER * wave
	local milestone = Passes.gems(data, if firstTime then PlayerDataConfig.MILESTONE_GEMS[wave] or 0 else 0)
	local milestoneEggs = if firstTime then PetConfig.MILESTONE_EGGS[wave] or 0 else 0
	local bossEggs = if boss and random:NextNumber() < PetConfig.BOSS_EGG_CHANCE then PetConfig.BOSS_EGGS else 0
	local rewards: WaveRewards = {
		gems = Passes.gems(data, PlayerDataConfig.waveGems(wave, boss)) + milestone,
		xp = Passes.playerXp(data, baseXp),
		smallScrolls = PlayerDataConfig.WAVE_SMALL_SCROLLS,
		mediumScrolls = if boss then PlayerDataConfig.BOSS_MEDIUM_SCROLLS else 0,
		milestoneGems = milestone,
		eggs = bossEggs + milestoneEggs,
		milestoneEggs = milestoneEggs,
		emblemTokens = 0,
		levelsGained = 0,
		bondHero = nil,
		bondXp = 0,
		bondLevelsGained = 0,
		heroXp = 0,
		heroLevels = {},
	}
	for _ = 1, Waves.enemyCount(wave) do
		if random:NextNumber() < EmblemConfig.TOKEN_CHANCE then
			rewards.emblemTokens += 1
		end
	end
	if data.tutorial == TutorialConfig.GOAL and wave == TutorialConfig.WAVE then
		data.tutorial = TutorialConfig.READY
		rewards.gems += TutorialConfig.REWARD_GEMS
		rewards.milestoneGems += TutorialConfig.REWARD_GEMS
		GemFlow.note(data, "Gems", TutorialConfig.REWARD_GEMS, "First Mission")
	end
	GemFlow.note(data, "Gems", milestone, "Wave Milestones")
	GemFlow.note(data, "Gems", rewards.gems - rewards.milestoneGems, "Infinite")
	data.emblemTokens += rewards.emblemTokens
	data.gems += rewards.gems
	data.eggs += rewards.eggs
	data.scrolls.small += rewards.smallScrolls
	data.scrolls.medium += rewards.mediumScrolls
	rewards.levelsGained = Progress.addXp(data, rewards.xp)
	-- The team's heroes level by fighting too.
	rewards.heroXp = Passes.heroXp(data, baseXp * PlayerDataConfig.HERO_XP_SHARE)
	rewards.heroLevels = Progress.teamXp(data, rewards.heroXp)
	-- Bond XP: grows the active bonded hero on the equipped team, auto-picking the first unmaxed
	-- hero on the team when none is set (and moving on to the next one as soon as it hits max).
	local bondHero = data.bondingHero
	local bondSave = if bondHero ~= "" then data.heroes[bondHero] else nil
	if bondSave == nil or HeroDefinitions[bondHero] == nil or bondSave.bondLevel >= BondConfig.MAX_LEVEL then
		bondHero = Progress.syncBondingHero(data)
		bondSave = if bondHero ~= "" then data.heroes[bondHero] else nil
	elseif table.find(data.team, bondHero) == nil then
		bondHero = firstUnmaxedOnTeam(data)
		bondSave = if bondHero ~= "" then data.heroes[bondHero] else nil
	end
	if bondHero ~= "" and bondSave and bondSave.bondLevel < BondConfig.MAX_LEVEL then
		local bondGain = if boss then BondConfig.BOSS_WAVE_XP else BondConfig.WAVE_XP
		rewards.bondHero = bondHero
		rewards.bondXp = bondGain
		rewards.bondLevelsGained = Progress.addBondXp(data, bondHero, bondGain)
	end
	if firstTime then
		data.bestWave = wave
		data.bestWaveAt = os.time()
	end
	-- The wave a defeat (or coming back later) restarts from.
	-- Without checkpoints (BattleConfig.CHECKPOINTS) the save keeps the run's next wave, so coming
	-- back or leaving story mode resumes it; a defeat puts it back to 1 (Progress.runLost).
	data.checkpoint = if BattleConfig.CHECKPOINTS then Waves.checkpointFor(wave + 1) else wave + 1
	return rewards
end

-- Levels the hero up once with the player's XP scrolls, smallest first, using only as many as the
-- level takes; XP a scroll gives beyond that stays with the hero for its next level. Returns
-- whether it levelled up (not if the player doesn't own the hero, it's at MAX_LEVEL or there
-- aren't enough scrolls).
function Progress.levelUpHero(data: SaveData, heroId: string): boolean
	local hero: HeroSave? = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.level >= HeroStats.MAX_LEVEL then
		return false
	end
	local scrolls = data.scrolls :: any
	local needed = HeroStats.xpToNext(hero.level) - hero.xp
	local available = 0
	for _, kind in HeroStats.SCROLL_ORDER do
		available += scrolls[kind] * HeroStats.SCROLL_XP[kind]
	end
	if available < needed then
		return false
	end
	for _, kind in HeroStats.SCROLL_ORDER do
		while needed > 0 and scrolls[kind] > 0 do
			scrolls[kind] -= 1
			hero.xp += HeroStats.SCROLL_XP[kind]
			needed -= HeroStats.SCROLL_XP[kind]
		end
	end
	-- A big scroll can be worth more than one level.
	while hero.level < HeroStats.MAX_LEVEL and hero.xp >= HeroStats.xpToNext(hero.level) do
		hero.xp -= HeroStats.xpToNext(hero.level)
		hero.level += 1
	end
	if hero.level >= HeroStats.MAX_LEVEL then
		hero.xp = 0
	end
	return true
end

-- Ascends the hero (docs/ASCENSION.md): a Rare to Mythic hero the player owns, at level
-- HeroStats.ASCEND_LEVEL or more and not yet ascended, for HeroStats.ASCEND_COST gems. Returns
-- whether it did.
function Progress.ascendHero(data: SaveData, heroId: string): boolean
	local hero: HeroSave? = data.heroes[heroId]
	if HeroDefinitions[heroId] == nil or HeroStats.ascendProblem(heroId, hero, data.gems) ~= nil then
		return false
	end
	assert(hero, "ascendProblem checks the hero is owned")
	data.gems -= HeroStats.ASCEND_COST
	GemFlow.note(data, "Gems", -HeroStats.ASCEND_COST, "Ascension")
	hero.ascended = true
	return true
end

-- SKINS on the hero's page: puts `skinId` on the hero, or takes its skin off with "". Only an owned
-- skin goes on, and only on its own hero, which the player has to own. Returns whether anything
-- changed. (Both come straight from the client.)
function Progress.wearSkin(data: SaveData, heroId: unknown, skinId: unknown): boolean
	if typeof(heroId) ~= "string" or typeof(skinId) ~= "string" then
		return false
	end
	local hero: HeroSave? = data.heroes[heroId]
	if hero == nil then
		return false
	end
	local worn: string? = nil
	if skinId ~= "" then
		worn = Skins.valid(heroId, skinId)
		if worn == nil or not data.skins[worn] then
			return false
		end
	end
	if hero.skin == worn then
		return false
	end
	hero.skin = worn
	return true
end

-- Makes `skinId` the player's for good: its hero puts it on at once, or arrives in it if they don't have
-- the hero yet (Summoning). Returns false, changing nothing, for one they own already or that isn't in the
-- game. Whatever sells or drops a skin gives a sealed one instead (giveSkinItem).
function Progress.giveSkin(data: SaveData, skinId: string): boolean
	local skin = SkinDefinitions[skinId]
	if skin == nil or data.skins[skinId] then
		return false
	end
	data.skins[skinId] = true
	Progress.wearSkin(data, skin.hero, skinId)
	return true
end

-- Puts one sealed copy of the skin in BAG > HEROES, like a Secret or Divine hero's (Summoning.giveSealed).
function Progress.giveSkinItem(data: SaveData, skinId: string)
	assert(SkinDefinitions[skinId], "that skin isn't in the game")
	data.skinItems[skinId] = (data.skinItems[skinId] or 0) + 1
end

-- Puts one sealed copy of the gamepass in BAG > MISC.
function Progress.givePassItem(data: SaveData, passId: string)
	assert(ShopConfig.PASSES[passId], "that pass isn't in the game")
	data.passItems[passId] = (data.passItems[passId] or 0) + 1
end

-- USE on a sealed gamepass (`passId` straight from the client): one copy goes and the pass is on, for good. Returns
-- false, using nothing, without a copy, with the pass on already (that copy can still be traded) or for a pass that's
-- free for everyone now.
function Progress.usePassItem(data: SaveData, passId: unknown): boolean
	local pass = ShopConfig.pass(passId)
	if pass == nil or pass.free or Passes.has(data, pass.id) then
		return false
	end
	local copies = data.passItems[pass.id] or 0
	if copies < 1 then
		return false
	end
	data.passItems[pass.id] = if copies > 1 then copies - 1 else nil
	data.passes[pass.id] = "Gift"
	return true
end

-- USE on a sealed skin (`skinId` straight from the client): one copy goes, the skin is owned and its hero
-- puts it on. Returns false, using nothing, without a copy, for a skin they own already, or without its
-- hero: the copy can still be traded then, and an owned skin can't.
function Progress.useSkinItem(data: SaveData, skinId: unknown): boolean
	if typeof(skinId) ~= "string" or SkinDefinitions[skinId] == nil then
		return false
	end
	local copies = data.skinItems[skinId] or 0
	if copies < 1 or Skins.useProblem(skinId, data.skins, data.heroes) then
		return false
	end
	data.skinItems[skinId] = if copies > 1 then copies - 1 else nil
	return Progress.giveSkin(data, skinId)
end

-- Uses up to `count` (default 1) of the player's `kind` scrolls ("small", "medium" or "large") on
-- the hero, stopping as soon as the hero reaches MAX_LEVEL so no scroll is ever wasted. Returns
-- whether at least one scroll was used.
function Progress.useScroll(data: SaveData, heroId: string, kind: string, count: number?): boolean
	local hero: HeroSave? = data.heroes[heroId]
	local scrolls = data.scrolls :: any
	local xp = HeroStats.SCROLL_XP[kind]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.level >= HeroStats.MAX_LEVEL then
		return false
	end
	local owned = scrolls[kind] or 0
	if xp == nil or owned < 1 then
		return false
	end
	local want = if count ~= nil and count == count then math.clamp(math.floor(count), 1, 100) else 1
	local limit = math.min(want, owned)
	local used = 0
	while used < limit and hero.level < HeroStats.MAX_LEVEL do
		scrolls[kind] -= 1
		used += 1
		hero.xp += xp
		while hero.level < HeroStats.MAX_LEVEL and hero.xp >= HeroStats.xpToNext(hero.level) do
			hero.xp -= HeroStats.xpToNext(hero.level)
			hero.level += 1
		end
	end
	if hero.level >= HeroStats.MAX_LEVEL then
		hero.xp = 0
	end
	return used > 0
end

-- Makes `team` the saved team, if it's a team the player can field: one entry per place, front
-- first (TeamSlots), with 1 to 4 unique heroes they own and TeamSlots.OPEN in the other places.
-- Players can take heroes off down to 1, and the others keep their places.
function Progress.setTeam(data: SaveData, team: { string }): boolean
	if #team > TeamSlots.SIZE or TeamSlots.count(team) == 0 then
		return false
	end
	local seen = {}
	for _, heroId in team do
		if heroId ~= TeamSlots.OPEN then
			if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil or seen[heroId] then
				return false
			end
			seen[heroId] = true
		end
	end
	data.team = TeamSlots.padded(team)
	syncActivePreset(data)
	Progress.syncBondingHero(data)
	return true
end

-- Saves the Heroes menu's teams (tabs 1 to 4, TeamSlots.PRESETS of them) and makes `active` the one
-- that fights. Each is cleaned like a loaded save's (a hero the player can't field leaves its place
-- open) and may be empty, but the active one needs a hero: if it has none, nothing changes.
function Progress.setTeams(data: SaveData, teams: { { string } }, active: number): boolean
	if active ~= active or active ~= math.floor(active) or active < 1 or active > TeamSlots.PRESETS then
		return false
	end
	local cleaned: { { string } } = {}
	for index = 1, TeamSlots.PRESETS do
		cleaned[index] = cleanTeam(data, teams[index])
	end
	if TeamSlots.count(cleaned[active]) == 0 then
		return false
	end
	data.teamPresets = cleaned
	data.activePreset = active
	data.team = table.clone(cleaned[active])
	Progress.syncBondingHero(data)
	return true
end

-- Where each class stands in a team picked for the player: tanks in front, ranged at the back.
local ROLE_PLACE: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }

-- The player's most powerful heroes (HeroStats.power, at their level and grade, with their gear,
-- emblem and pet), only `origin`'s when one is given, as many as a team holds, strongest first; and
-- the order a team picked for the player puts them in: tanks in front, ranged heroes at the back.
local function strongest(data: SaveData, origin: string?): ({ string }, (a: string, b: string) -> boolean)
	local power: { [string]: number } = {}
	local ids: { string } = {}
	local bonuses = EmblemStats.heroBonuses(
		data.gear,
		data.emblems,
		data.heroes,
		PetStats.equippedPassive(data.pets, data.equippedPet)
	)
	for heroId, hero in data.heroes do
		if HeroDefinitions[heroId] and (origin == nil or HeroDefinitions[heroId].origin == origin) then
			power[heroId] = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId], hero.ascended)
			table.insert(ids, heroId)
		end
	end
	local function stronger(a: string, b: string): boolean
		if power[a] ~= power[b] then
			return power[a] > power[b]
		end
		return a < b
	end
	table.sort(ids, stronger)
	local function inLine(a: string, b: string): boolean
		local placeA = ROLE_PLACE[HeroDefinitions[a].role] or 0
		local placeB = ROLE_PLACE[HeroDefinitions[b].role] or 0
		if placeA ~= placeB then
			return placeA < placeB
		end
		return stronger(a, b)
	end
	return table.move(ids, 1, math.min(#ids, TeamSlots.SIZE), 1, {}), inLine
end

-- The strongest team the player can field: their most powerful heroes, as many as a team holds,
-- tanks in front and ranged heroes at the back. Empty if they own no heroes.
function Progress.bestTeam(data: SaveData, origin: string?): { string }
	local team, inLine = strongest(data, origin)
	table.sort(team, inLine)
	return team
end

-- EQUIP BEST (the Auto Equip Best pass; owner 2026-12-18: the strongest heroes, not gear): `team`
-- (one entry per place, TeamSlots) filled with the player's most powerful heroes, as many as a team
-- holds. One already on the team keeps its place; the others take the open places front first,
-- tanks before ranged heroes (as bestTeam). The save doesn't change: the Heroes menu shows the team
-- and saves it with its other teams when it closes.
function Progress.equipBest(data: SaveData, team: { string }): { string }
	local best, inLine = strongest(data, nil)
	local picked: { [string]: boolean } = {}
	for _, heroId in best do
		picked[heroId] = true
	end
	local places = TeamSlots.padded(team)
	local kept: { [string]: boolean } = {}
	for index, heroId in places do
		if picked[heroId] and not kept[heroId] then
			kept[heroId] = true
		else
			places[index] = TeamSlots.OPEN
		end
	end
	local newcomers: { string } = {}
	for _, heroId in best do
		if not kept[heroId] then
			table.insert(newcomers, heroId)
		end
	end
	table.sort(newcomers, inLine)
	for _, heroId in newcomers do
		local open = TeamSlots.firstOpen(places)
		if open == nil then
			break
		end
		places[open] = heroId
	end
	return places
end

-- The team to fight with, each hero in its place (TeamSlots), with its level, grade and what its gear
-- and emblem add up to: the saved team without any hero that isn't in the game (any more), whose
-- place stays open, or the best team the player can field if nothing is left. Empty if they own no
-- heroes yet (their free recruits come first).
function Progress.battleTeam(data: SaveData): { TeamMember }
	local places = TeamSlots.padded(data.team)
	local fielded = false
	for index, heroId in places do
		if HeroDefinitions[heroId] and data.heroes[heroId] then
			fielded = true
		else
			places[index] = TeamSlots.OPEN
		end
	end
	if not fielded then
		places = TeamSlots.padded(Progress.bestTeam(data))
	end
	local team: { TeamMember } = {}
	for slot, heroId in places do
		local member = Progress.battleMember(data, heroId, slot)
		if member then
			table.insert(team, member)
		end
	end
	return team
end

-- One owned hero for the battle (BattleSim), in team place `slot`: its level, grade, skin and what its
-- gear, emblem and skin add. Nil if the save doesn't own it.
function Progress.battleMember(data: SaveData, heroId: string, slot: number): TeamMember?
	local hero = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil then
		return nil
	end
	local pieces = {}
	local worn = GearStats.worn(data.gear, heroId)
	for _, slotName in { "Weapon", "Armor", "Accessory" } do
		local piece = worn[slotName :: GearTypes.Slot]
		if piece then
			table.insert(pieces, { gearId = piece.gearId, quality = piece.quality })
		end
	end
	return {
		id = heroId,
		slot = slot,
		level = hero.level,
		grade = hero.grade,
		ascended = if hero.ascended then true else nil,
		skin = hero.skin,
		gear = EmblemStats.heroBonus(data.gear, data.emblems, heroId, hero.bondLevel, hero.skin),
		pieces = pieces,
	}
end

-- The equipped pet, for the battle (BattleSim), or nil when none is.
function Progress.battlePet(data: SaveData): BattleTypes.BattlePet?
	if data.equippedPet == 0 then
		return nil
	end
	for _, pet in data.pets do
		if pet.id == data.equippedPet and PetDefinitions[pet.petId] then
			return { petId = pet.petId, quality = pet.quality, stars = pet.stars or 0 }
		end
	end
	return nil
end

-- The saved teams for the player's screen, the active one being the team (in case something set
-- the team without them, such as a new player's free recruits).
local function presetsView(data: SaveData): { { string } }
	local presets: { { string } } = {}
	for index = 1, TeamSlots.PRESETS do
		local team = if index == data.activePreset then data.team else data.teamPresets[index]
		presets[index] = TeamSlots.padded(team or {})
	end
	return presets
end

-- Checkpoints move only after the save mutation succeeds. The pending gear is an
-- entitlement, so leaving before choosing a wearer cannot lose or duplicate it.
function Progress.pickStarters(data: SaveData, team: { string }): boolean
	if
		data.tutorial ~= TutorialConfig.PICK
		or #team ~= TeamSlots.SIZE
		or TeamSlots.count(team) ~= TeamSlots.SIZE
		or not Progress.setTeam(data, team)
	then
		return false
	end
	data.tutorial = TutorialConfig.BOSS
	return true
end

function Progress.winOpening(data: SaveData): boolean
	if data.tutorial ~= TutorialConfig.BOSS then
		return false
	end
	Progress.teamXp(data, HeroStats.xpToNext(1))
	data.tutorial = TutorialConfig.GEAR
	return true
end

function Progress.equipStarter(data: SaveData, id: string): boolean
	if
		data.tutorial ~= TutorialConfig.GEAR
		or not table.find(data.team, id)
		or not data.heroes[id]
		or not HeroDefinitions[id]
		or #data.gear + 2 > Passes.gearBag(data)
	then
		return false
	end
	-- There's room for both, the hero is owned and the pieces are defined, with no yields in between.
	for _, gearId in { TutorialConfig.WEAPON, TutorialConfig.ARMOR } do
		local piece = assert(Armory.give(data, gearId, TutorialConfig.QUALITY))
		assert(Armory.equip(data, piece.id, id))
	end
	data.tutorial = TutorialConfig.GOAL
	return true
end

-- The player chose where to go next: the first mission is over.
function Progress.finishMission(data: SaveData): boolean
	if data.tutorial ~= TutorialConfig.READY then
		return false
	end
	data.tutorial = TutorialConfig.DONE
	return true
end

-- The end of the first-time tutorial: pays its gems, once per save. Returns them, or nil if the
-- tutorial isn't waiting (never started, or paid already).
function Progress.finishTutorial(data: SaveData): number?
	if data.tutorial ~= TutorialConfig.PENDING then
		return nil
	end
	data.tutorial = TutorialConfig.DONE
	data.gems += TutorialConfig.REWARD_GEMS
	GemFlow.note(data, "Gems", TutorialConfig.REWARD_GEMS, "First Mission")
	return TutorialConfig.REWARD_GEMS
end

function Progress.view(data: SaveData): PlayerView
	local heroItems: { [string]: number } = {}
	for id, stack in data.heroItems do
		heroItems[id] = stack.earned
	end
	local passUpgrades: { [string]: number } = {}
	for passId in data.passUpgrades do
		passUpgrades[passId] = Passes.upgrades(data, passId)
	end
	-- First: once the event is over it may add to the Infinity Gems.
	local newYear = NewYearProgress.view(data, os.time())
	return {
		auctionMail = #data.auction.mail,
		gems = data.gems,
		scrolls = table.clone(data.scrolls),
		level = data.level,
		xp = data.xp,
		xpToNext = PlayerDataConfig.xpToNext(data.level),
		bestWave = data.bestWave,
		heroes = table.clone(data.heroes),
		skins = table.clone(data.skins),
		skinItems = table.clone(data.skinItems),
		team = table.clone(data.team),
		teamPresets = presetsView(data),
		activePreset = data.activePreset,
		pity = data.pity,
		mythicTokens = data.mythicTokens,
		luckyRecruits = data.luckyRecruits,
		arenaTickets = data.arenaTickets,
		heroItems = heroItems,
		freeRecruits = not data.starterGiven,
		tutorial = data.tutorial == TutorialConfig.PENDING,
		firstMission = TutorialConfig.mission(data.tutorial),
		eggs = data.eggs,
		pets = table.clone(data.pets),
		equippedPet = data.equippedPet,
		unlockedPets = table.clone(data.unlockedPets),
		gear = table.clone(data.gear),
		ore = data.ore,
		materials = table.clone(data.materials),
		gearAutoSell = table.clone(data.gearAutoSell),
		petAutoSell = table.clone(data.petAutoSell),
		reforge = if data.reforgeId ~= 0 then { id = data.reforgeId, quality = data.reforgeQuality } else nil,
		reforgePity = table.clone(data.reforgePity),
		emblems = table.clone(data.emblems),
		emblemTokens = data.emblemTokens,
		emblemSkip = table.clone(data.emblemSkip),
		emblemPity = data.emblemPity,
		story = {
			Normal = table.clone(data.story.Normal),
			Hard = table.clone(data.story.Hard),
			Nightmare = table.clone(data.story.Nightmare),
		},
		bondingHero = data.bondingHero,
		bossRush = table.clone(data.bossRush),
		originBoss = OriginBossRules.normalize(data.originBoss, data.heroes),
		worldBoss = WorldBossRules.normalize(data.worldBoss),
		raids = RaidsRules.normalize(data.raids, data.heroes),
		rewards = RewardsProgress.view(data, os.time()),
		doom = DoomProgress.view(data, os.time()),
		newYear = newYear,
		arena = ArenaProgress.view(data, ArenaClock.now(), Progress.giveSkinItem),
		guild = GuildProgress.view(data, ArenaClock.now(), Progress.giveSkinItem),
		heroPass = HeroPassProgress.view(data),
		routine = RoutinesProgress.view(data, os.time()),
		settings = table.clone(data.settings),
		infinityGems = data.infinityGems,
		passes = table.clone(data.passes),
		passItems = table.clone(data.passItems),
		passUpgrades = passUpgrades,
		gemUpgradesOld = data.gemUpgradesOld,
		packsBought = table.clone(data.packsBought),
		beatFloorUsed = if data.beatFloorDay == RewardsConfig.dayOf(os.time()) then data.beatFloorUsed else 0,
		skipsUsed = if data.skipDay == RewardsConfig.dayOf(os.time()) then data.skipsUsed else 0,
		vipGiftReady = Passes.has(data, "VIP") and data.vipGiftDay < RewardsConfig.dayOf(os.time()),
		vip = VipRules.view(data),
		friendsHere = Passes.friendsHere(data),
	}
end

return Progress
