--!strict
-- The rules of Heroes > UPGRADE > GEAR (owner, 2026-12-11), shared so the screen shows what the
-- server will do: what a power up costs, which copy a limit break uses up, what a reforge and a craft
-- cost, and which drops AUTO SELL sells. The server does it (Server/Gear/Forge); the numbers are in
-- GearConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)

type GearSave = GearTypes.GearSave

-- What taking a piece up one level takes: gems (up to +GearConfig.GEM_LEVELS), a copy of the same
-- piece (LIMIT BREAK, up to +MAX_LEVEL), or nothing more (it's maxed).
export type Step = "Gems" | "Copy" | "Max"

local GearUpgrade = {}

-- What the next level of `piece` takes, and the gems if that's gems.
function GearUpgrade.nextStep(piece: GearSave): (Step, number)
	local level = piece.level or 0
	if level >= GearConfig.MAX_LEVEL then
		return "Max", 0
	elseif level >= GearConfig.GEM_LEVELS then
		return "Copy", 0
	end
	return "Gems", GearConfig.POWER_UP_GEMS[level + 1] or 0
end

-- Whether the player can sell the piece: no hero wears it and it isn't locked (GearSave.locked).
function GearUpgrade.canSell(piece: GearSave): boolean
	return piece.hero == "" and not piece.locked
end

-- Whether `other` is a copy of `piece` lying in the bag, locked or not: the same gear, worn by no hero
-- and not waiting on a reforge choice (`reforgeId`).
local function isCopy(other: GearSave, piece: GearSave, reforgeId: number?): boolean
	return other.id ~= piece.id and other.gearId == piece.gearId and other.hero == "" and other.id ~= reforgeId
end

-- The copy of `piece` its limit break would use up: another piece of the same gear that no hero
-- wears, isn't locked and isn't waiting on a reforge choice (`reforgeId`), the lowest level first,
-- then the worst roll, then the newest. Nil if there's none.
function GearUpgrade.spareCopy(pieces: { GearSave }, piece: GearSave, reforgeId: number?): GearSave?
	local best: GearSave? = nil
	for _, other in pieces do
		if isCopy(other, piece, reforgeId) and not other.locked then
			local pick = best
			if
				pick == nil
				or (other.level or 0) < (pick.level or 0)
				or ((other.level or 0) == (pick.level or 0) and other.quality < pick.quality)
				or ((other.level or 0) == (pick.level or 0) and other.quality == pick.quality and other.id > pick.id)
			then
				best = other
			end
		end
	end
	return best
end

-- How many spare copies of `piece` there are (see spareCopy).
function GearUpgrade.spareCount(pieces: { GearSave }, piece: GearSave, reforgeId: number?): number
	local count = 0
	for _, other in pieces do
		if isCopy(other, piece, reforgeId) and not other.locked then
			count += 1
		end
	end
	return count
end

-- Whether a copy of `piece` would be a spare one if it weren't locked, so the screen can say why a
-- limit break finds none.
function GearUpgrade.hasLockedCopy(pieces: { GearSave }, piece: GearSave, reforgeId: number?): boolean
	for _, other in pieces do
		if other.locked and isCopy(other, piece, reforgeId) then
			return true
		end
	end
	return false
end

-- The ore a reforge of the piece costs, by its rarity (GearConfig.REFORGE_ORE; 0 if there's no
-- such gear).
function GearUpgrade.reforgeCost(gearId: string): number
	local definition = GearDefinitions[gearId]
	return if definition then GearConfig.REFORGE_ORE[definition.rarity] or 0 else 0
end

-- A reforge's new quality from two rolls (each 0 to below 1): `pick` chooses the grade by
-- GearConfig.REFORGE_ODDS, `within` the quality inside that grade's band (GearConfig.GRADES). Never 1.
function GearUpgrade.reforgeQuality(pick: number, within: number): number
	local grade = GearConfig.REFORGE_ODDS[1].grade
	local sum = 0
	for _, entry in GearConfig.REFORGE_ODDS do
		sum += entry.chance
		grade = entry.grade
		if pick < sum then
			break
		end
	end
	return GearUpgrade.gradeQuality(grade, within)
end

-- A quality inside `grade`'s band (GearConfig.GRADES), `within` (0 to below 1) of the way up. Never 1.
function GearUpgrade.gradeQuality(grade: string, within: number): number
	-- The band: from its `from` up to the next better grade's (1 for S).
	local top = 1
	for _, band in GearConfig.GRADES do
		if band.grade == grade then
			return band.from + (top - band.from) * math.clamp(within, 0, 0.999999)
		end
		top = band.from
	end
	return within
end

-- The material a craft of the piece costs, and which material; nil if it can't be crafted (Mythic
-- and rarer, or no chapter material).
function GearUpgrade.craftCost(gearId: string): (number?, GearMaterials.Material?)
	local definition = GearDefinitions[gearId]
	local material = GearMaterials.forGear(gearId)
	local cost = if definition then GearConfig.CRAFT_MATERIALS[definition.rarity] else nil
	if cost == nil or material == nil then
		return nil, nil
	end
	return cost, material
end

-- AUTO SELL's key for a rarity and grade box: "Rare/D".
function GearUpgrade.autoSellKey(rarity: string, grade: string): string
	return `{rarity}/{grade}`
end

-- Whether `key` is a box that can be ticked.
function GearUpgrade.isAutoSellKey(key: string): boolean
	for _, rarity in GearConfig.AUTO_SELL_RARITIES do
		for _, grade in GearConfig.AUTO_SELL_GRADES do
			if key == GearUpgrade.autoSellKey(rarity, grade) then
				return true
			end
		end
	end
	return false
end

-- Whether AUTO SELL sells a piece that just dropped for `owner` (the save): they have the Auto Sell
-- pass (owner, 2026-12-24) and its box is ticked. Boxes ticked before the pass existed stay in the
-- save and work again once it's bought.
function GearUpgrade.autoSells(
	owner: Passes.Owner & { gearAutoSell: { string } },
	gearId: string,
	quality: number
): boolean
	local definition = GearDefinitions[gearId]
	if definition == nil or not Passes.has(owner, "AutoSell") then
		return false
	end
	local key = GearUpgrade.autoSellKey(definition.rarity, GearStats.grade(quality))
	return table.find(owner.gearAutoSell, key) ~= nil
end

return GearUpgrade
