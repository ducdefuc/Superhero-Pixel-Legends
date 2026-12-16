--!strict
-- Gear, worked out on plain save data (no Roblox instances) so it can be tested on its own: adding
-- a piece to the bag, putting it on a hero and taking it off, selling pieces, and the gear log.
-- Powering up, reforging and crafting are in Forge.
-- Story stages drop gear (Story/StoryProgress, 2026-12-11), with `give` and `rollQuality`, and sell
-- what drops into a full bag (`sellDrop`). Studio's
-- test save also starts with pieces (PlayerData/Progress.giveAllHeroes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)

type SaveData = PlayerDataTypes.SaveData
type GearSave = GearTypes.GearSave

local Armory = {}

local function find(data: SaveData, id: number): (GearSave?, number?)
	for index, piece in data.gear do
		if piece.id == id then
			return piece, index
		end
	end
	return nil, nil
end

-- Adds a line to the save's gear log: `kind` is "Gain", "Sell", "Craft" or "LimitBreak".
function Armory.log(data: SaveData, kind: string, pieces: { GearSave }, gems: number)
	local gearIds = {}
	local grades = {}
	for _, piece in pieces do
		table.insert(gearIds, piece.gearId)
		table.insert(grades, GearStats.grade(piece.quality))
	end
	table.insert(data.gearLog, { time = os.time(), kind = kind, gear = gearIds, grades = grades, gems = gems })
	while #data.gearLog > GearConfig.LOG_LENGTH do
		table.remove(data.gearLog, 1)
	end
end

-- A new piece's quality: anything from 0 to 1, each equally likely.
function Armory.rollQuality(rng: Random): number
	return rng:NextNumber()
end

-- Puts a new piece in the bag. Returns it, or nil (and nothing changes) if the piece isn't in the
-- game or the bag is full.
function Armory.give(data: SaveData, gearId: string, quality: number): GearSave?
	if GearDefinitions[gearId] == nil or #data.gear >= Passes.gearBag(data) then
		return nil
	end
	local piece: GearSave =
		{ id = data.nextGearId, gearId = gearId, quality = math.clamp(quality, 0, 1), hero = "", level = 0 }
	data.nextGearId += 1
	table.insert(data.gear, piece)
	Armory.log(data, "Gain", { piece }, 0)
	return piece
end

-- Keep an earned raid roll intact until its item exists and the player has room.
-- Pending gear was already rolled, so never reroll or auto-sell it during recovery.
function Armory.claimRaidDrops(data: SaveData)
	local pending = data.raids.pending
	local left = {}
	for _, piece in pending do
		if not Armory.give(data, piece.gearId, piece.quality) then
			table.insert(left, piece)
		end
	end
	data.raids.pending = left
end

-- A piece that dropped while the bag was full (GearConfig.BAG) is sold on the spot, as the owner's
-- prototype does (owner, 2026-12-11): its gems (GearConfig.SELL_GEMS, by rarity) go to the save and
-- the sale goes in the gear log. Returns the gems.
function Armory.sellDrop(data: SaveData, gearId: string, quality: number): number
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return 0
	end
	local gems = GearConfig.SELL_GEMS[definition.rarity] or 0
	data.gems += gems
	Armory.log(
		data,
		"Sell",
		{ { id = 0, gearId = gearId, quality = math.clamp(quality, 0, 1), hero = "", level = 0 } },
		gems
	)
	return gems
end

-- Puts the piece with this id on `heroId`. Whatever the hero wore in that slot goes back to the
-- bag, and a piece another hero wore comes off them. False, and nothing changes, if the player
-- doesn't own the piece or the hero, or the hero already wears it.
function Armory.equip(data: SaveData, id: number, heroId: string): boolean
	local piece = find(data, id)
	local definition = if piece then GearDefinitions[piece.gearId] else nil
	if piece == nil or definition == nil or piece.hero == heroId then
		return false
	end
	if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil then
		return false
	end
	for _, other in data.gear do
		local otherDefinition = GearDefinitions[other.gearId]
		if other.hero == heroId and otherDefinition and otherDefinition.slot == definition.slot then
			other.hero = ""
		end
	end
	piece.hero = heroId
	return true
end

-- EQUIP BEST (the Auto Equip Best pass): the heroes in `team`, first to last, get the strongest
-- pieces the player owns, slot by slot. A piece's strength for a hero is the hero's power wearing it
-- (HeroStats.power), so it counts the hero's own stats. The team's pieces are shared out again and
-- a benched hero's piece can be taken; on a tie a hero keeps what it wore. Returns how many pieces
-- changed hands (0: nothing to do).
function Armory.equipBest(data: SaveData, team: { string }): number
	local heroes: { string } = {}
	local inTeam: { [string]: boolean } = {}
	for _, heroId in team do
		if HeroDefinitions[heroId] and data.heroes[heroId] and not inTeam[heroId] then
			table.insert(heroes, heroId)
			inTeam[heroId] = true
		end
	end
	local before: { [GearSave]: string } = {}
	for _, piece in data.gear do
		before[piece] = piece.hero
		if inTeam[piece.hero] then
			piece.hero = ""
		end
	end
	for _, slot in GearConfig.SLOTS do
		for _, heroId in heroes do
			local hero = data.heroes[heroId]
			local best: GearSave? = nil
			local bestPower = -math.huge
			for _, piece in data.gear do
				local definition = GearDefinitions[piece.gearId]
				if definition == nil or definition.slot ~= slot or inTeam[piece.hero] then
					continue
				end
				local wearing = table.clone(piece)
				wearing.hero = heroId
				local power = HeroStats.power(
					heroId,
					hero.level,
					hero.grade,
					GearStats.bonus({ wearing }, heroId),
					hero.ascended == true
				)
				if power > bestPower or (power == bestPower and before[piece] == heroId) then
					best, bestPower = piece, power
				end
			end
			if best then
				best.hero = heroId
			end
		end
	end
	local moved = 0
	for piece, hero in before do
		if piece.hero ~= hero then
			moved += 1
		end
	end
	return moved
end

-- Takes the piece with this id off its hero, back to the bag. False if no hero wears it.
function Armory.unequip(data: SaveData, id: number): boolean
	local piece = find(data, id)
	if piece == nil or piece.hero == "" then
		return false
	end
	piece.hero = ""
	return true
end

-- Sells the pieces with these ids for gems (GearConfig.SELL_GEMS, by rarity). Returns the gems.
-- Nil, and nothing is sold, if any id isn't an owned piece, is listed twice or is worn by a hero.
function Armory.sell(data: SaveData, ids: { number }): number?
	if #ids == 0 or #ids > Passes.gearBag(data) then
		return nil
	end
	local seen: { [number]: boolean } = {}
	local selling: { GearSave } = {}
	local gems = 0
	for _, id in ids do
		local piece = find(data, id)
		if piece == nil or seen[id] or piece.hero ~= "" then
			return nil
		end
		seen[id] = true
		table.insert(selling, piece)
		local definition = GearDefinitions[piece.gearId]
		gems += if definition then GearConfig.SELL_GEMS[definition.rarity] or 0 else 0
	end
	for _, piece in selling do
		local _, index = find(data, piece.id)
		if index then
			table.remove(data.gear, index)
		end
	end
	data.gems += gems
	Armory.log(data, "Sell", selling, gems)
	Armory.claimRaidDrops(data)
	return gems
end

return Armory
