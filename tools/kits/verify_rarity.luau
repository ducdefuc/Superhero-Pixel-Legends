-- Whoever pulls a higher rarity should want to equip it (owner, 2026-12-22): a new hero (+0, not ascended)
-- has more power than a maxed one (+5, and ascended if it can) of the rarity below, same class, both at
-- level 100 and wearing the same things. Run on a Studio playtest server; synthetic saves only. Returns, for
-- each outfit, how many pairs hold and the ones that don't.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local stats = require(f.Heroes.HeroStats)
local heroes = require(f.Heroes.HeroDefinitions)
local pets = require(f.Pets.PetStats)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)

-- The pieces of tools/battle/modes.luau, by class.
local LEGENDARY = {
	Tank = { "CowseyesThrowingCards", "CowseyesMask", "BosspinsDiamondRing" },
	Fighter = { "ZappersVibroGauntlets", "BosspinsWhiteSuit", "CrossSkeletonsSkullMask" },
	Range = { "StingersMechanicalTail", "CrossSkeletonsExoskeleton", "JobmastersShield" },
	Support = { "GreenImpsPumpkinBombs", "RedSkeletonsCommandCoat", "ColdSoldiersMask" },
}
local MYTHIC = {
	Tank = { "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	Fighter = { "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	Range = { "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	Support = { "DrSquidsMechanicalArms" },
}
local DIVINE = {
	Tank = { "AbsoluteMeasureOfCreation", "ArmorOfAbsoluteConsensus", "AbsoluteCosmosAstrolabe" },
	Fighter = { "TheFinalEquation", "GalacticAssimilationAegis", "EyeOfInfiniteWorlds" },
	Range = { "SpearOfCosmicPerfection", "ArmorOfTheSilentCosmos", "SingularitySpecimenVault" },
	Support = { "FinalJudgment", "DemisesMask", "EyeOfInfiniteWorlds" },
}
-- "full" is Bond 10, a 5-star Allyoth and S gear at +10; otherwise Bond 5 and quality 0.5 gear at +5.
local OUTFITS = {
	{ name = "nothing" },
	{ name = "Doom's Team", emblem = "DoomsTeam", full = true },
	{ name = "Legendary gear", gear = LEGENDARY },
	{ name = "Mythic gear", gear = MYTHIC },
	{ name = "best Mythic gear, Doom's Team", gear = MYTHIC, emblem = "DoomsTeam", full = true },
	{ name = "best Mythic gear, Avengers", gear = MYTHIC, emblem = "Avengers", full = true },
	{ name = "best Divine gear, Doom's Team", gear = DIVINE, emblem = "DoomsTeam", full = true },
}
local STEPS = { { "Mythic", "Legendary" }, { "Secret", "Mythic" }, { "Divine", "Secret" } }
local passive = pets.passive("Allyoth", 1, 5)

local function power(id, maxed, outfit)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local hero = data.heroes[id]
	hero.level, hero.grade = stats.MAX_LEVEL, if maxed then 5 else 0
	hero.bondLevel = if outfit.full then 10 elseif outfit.gear then 5 else 1
	hero.ascended = if maxed and stats.canAscend(id) then true else nil
	data.emblems[id] = outfit.emblem
	for _, gearId in if outfit.gear then outfit.gear[heroes[id].role] else {} do
		local piece = assert(armory.give(data, gearId, if outfit.full then 1 else 0.5), "No gear " .. gearId)
		piece.hero = id
		piece.level = if outfit.full then 10 else 5
	end
	local member = assert(progress.battleMember(data, id, 1), "Invalid hero " .. id)
	local bonus = if outfit.full then stats.addBonuses(member.gear, passive) else member.gear
	return stats.power(id, member.level, member.grade, bonus, member.ascended)
end

local lines, failed = {}, 0
for _, outfit in OUTFITS do
	local new, maxed = {}, {}
	for id in heroes do
		new[id], maxed[id] = power(id, false, outfit), power(id, true, outfit)
	end
	task.wait()
	for _, step in STEPS do
		local pairsChecked, lost = 0, {}
		for a, higher in heroes do
			for b, lower in heroes do
				if higher.rarity == step[1] and lower.rarity == step[2] and higher.role == lower.role then
					pairsChecked += 1
					if new[a] <= maxed[b] then
						table.insert(lost, `    new {a} {new[a]}, maxed {b} {maxed[b]}`)
					end
				end
			end
		end
		failed += #lost
		table.insert(lines, `{outfit.name}: {step[1]} over {step[2]} {pairsChecked - #lost} of {pairsChecked}`)
		table.move(lost, 1, #lost, #lines + 1, lines)
	end
end
return `{failed} failed\n{table.concat(lines, "\n")}`
