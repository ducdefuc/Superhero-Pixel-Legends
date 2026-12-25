-- Emperor God's fight, measured (docs/EMPEROR_GOD.md, EG4). Run on a Studio playtest's Server: synthetic
-- saves and seeded battles only. Every boss is fought at Emperor God's three recommended powers, so
-- the four raid bosses are the yardstick for him.
-- Returns TSV. `taken` is the damage the heroes lost in a fight as a share of the whole team's max HP (a
-- fight's danger: the boss's pressure times how long he lasts), then his parts one by one: seconds,
-- the damage taken for each 1% of his HP in that part, and Doom's Judgements. `hand` plays his last part as a
-- player would: an ultimate is only used while a diamond is lit.
local seeds = 16
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local defs = require(f.Raids.RaidsDefinitions)
local rules = require(f.Raids.RaidsRules)
local config = require(f.Raids.RaidsConfig)
local sim = require(s.Battle.BattleSim)
local battleConfig = require(f.Battle.BattleConfig)
local progress = require(s.PlayerData.Progress)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local armory = require(s.Gear.Armory)
local dt = 1 / battleConfig.TICK_RATE
local ID = "EmperorGodBoss"

local mythic = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local divine = {
	{ "AbsoluteMeasureOfCreation", "ArmorOfAbsoluteConsensus", "AbsoluteCosmosAstrolabe" },
	{ "TheFinalEquation", "GalacticAssimilationAegis", "EyeOfInfiniteWorlds" },
	{ "SpearOfCosmicPerfection", "ArmorOfTheSilentCosmos", "SingularitySpecimenVault" },
	{ "FinalJudgment", "DemisesMask", "EyeOfInfiniteWorlds" },
}
-- The raids' benchmark squads (tools/raids/balance.luau), each at the level that fits the power best.
local squads = {
	{ name = "Matched", ids = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }, gear = mythic },
	{ name = "RareKit", ids = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }, gear = mythic },
	{ name = "Max", ids = { "GauntletTitan", "InfinityMadRobot", "Athena", "DrDemice" }, gear = divine },
	{ name = "MaxHeal", ids = { "GauntletTitan", "Athena", "DrDemice", "JeanGravy" }, gear = divine },
}
local pet = { petId = "Allyoth", quality = 1, stars = 5 }
local passive = pets.passive(pet.petId, pet.quality, pet.stars)

local function build(squad, target)
	local data = progress.template()
	progress.maxEverything(data)
	data.gear = {}
	for i, id in squad.ids do
		data.emblems[id] = "Avengers"
		for _, gearId in squad.gear[i] do
			local piece = assert(armory.give(data, gearId, 1), "Missing gear " .. gearId)
			piece.hero, piece.level = id, 10
		end
	end
	local best, power = nil, 0
	for level = 1, stats.MAX_LEVEL do
		local team, score = {}, 0
		for i, id in squad.ids do
			data.heroes[id].level = level
			local member = assert(progress.battleMember(data, id, i), "Missing hero " .. id)
			score += stats.power(id, level, member.grade, stats.addBonuses(member.gear, passive), member.ascended)
			team[i] = member
		end
		if best == nil or math.abs(score - target) < math.abs(power - target) then
			best, power = team, score
		end
		if score >= target then
			break
		end
	end
	return best, power
end

local function fight(team, boss, index, seed, hand)
	local battle = sim.new(team, Random.new(seed), 1, true, pet, rules.plan(boss, index))
	battle.auto = true
	local him = battle.raid.boss
	local heroHp, hp = 0, {}
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			heroHp += fighter.maxHp
			hp[fighter.id] = true
		end
	end
	local result = { won = false, combat = 0, real = 0, taken = 0, falls = 0, judgements = 0, verdicts = 0 }
	local parts = {}
	for part = 1, 3 do
		parts[part] = { seconds = 0, taken = 0, from = nil, to = nil }
	end
	for tick = 1, math.ceil(600 / dt) do
		local now = battle.elapsed
		if hand then
			-- AUTO until his last part; there an ultimate waits for a light.
			local view = battle.raid.view
			battle.auto = view.part < 3 or (view.lit > 0 and view.lit < config.KITS.EMPEROR.LIGHTS)
		end
		local part = parts[battle.raid.view.part]
		part.from = part.from or him.hp / him.maxHp
		local over = nil
		for _, event in sim.step(battle, dt) do
			if event.kind == "Hit" and hp[event.target] then
				part.taken += event.damage / heroHp
				result.taken += event.damage / heroHp
			elseif event.kind == "RaidCue" and event.what == "Judgement" then
				result.judgements += 1
			elseif event.kind == "RaidCue" and event.what == "Verdict" then
				result.verdicts += 1
			elseif event.kind == "StageOver" then
				over = event
			end
		end
		part.to = him.hp / him.maxHp
		part.seconds += battle.elapsed - now
		if over then
			result.won, result.combat, result.real, result.falls = over.won, over.seconds, tick * dt, over.falls
			return result, parts
		end
	end
	error("Stalled: " .. boss.id)
end

local rows = {
	"boss\ttier\tsquad\tpower\tplays\twins\tcombat s\t1x s\ttaken\tfalls\tjudgements\tverdicts\tpart s\ttaken per 1% of him",
}
local bosses = table.clone(defs.BOSSES)
table.insert(bosses, defs.byId[ID])
-- The means over every squad: his danger against the raids', and each part's damage for 1% of his HP.
local ratios, partRates = { AUTO = {}, hand = {} }, { {}, {}, {} }
local function mean(list)
	local total = 0
	for _, value in list do
		total += value
	end
	return total / #list
end
for index in config.DIFFICULTIES do
	local target = config.POWERS[ID][index]
	for _, squad in squads do
		local team, power = build(squad, target)
		if math.abs(power - target) > target * 0.06 then
			continue
		end
		local raids = 0
		for _, boss in bosses do
			local saved = config.POWERS[boss.id]
			config.POWERS[boss.id] = config.POWERS[ID]
			for _, hand in if boss.id == ID then { false, true } else { false } do
				local sum = { wins = 0, combat = 0, real = 0, taken = 0, falls = 0, judgements = 0, verdicts = 0 }
				local parts = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
				for seed = 1, seeds do
					local result, split = fight(team, boss, index, seed, hand)
					sum.wins += if result.won then 1 else 0
					for _, key in { "combat", "real", "taken", "falls", "judgements", "verdicts" } do
						sum[key] += result[key] / seeds
					end
					for part, one in split do
						parts[part][1] += one.seconds / seeds
						parts[part][2] += one.taken / seeds
						parts[part][3] += ((one.from or 0) - (one.to or 0)) / seeds
					end
					task.wait()
				end
				local seconds, rates = {}, {}
				for part = 1, 3 do
					table.insert(seconds, string.format("%.1f", parts[part][1]))
					table.insert(rates, string.format("%.2f", parts[part][2] / math.max(parts[part][3], 1e-6)))
				end
				raids += if boss.id == ID then 0 else sum.taken / #defs.BOSSES
				if boss.id == ID then
					table.insert(ratios[if hand then "hand" else "AUTO"], sum.taken / raids)
					for part = 1, 3 do
						table.insert(partRates[part], parts[part][2] / math.max(parts[part][3], 1e-6))
					end
				end
				local mark = if boss.id == ID then string.format(" (%.2f of the raids)", sum.taken / raids) else ""
				table.insert(
					rows,
					table.concat({
						boss.id,
						config.DIFFICULTIES[index],
						squad.name,
						tostring(math.round(power)),
						if hand then "hand" else "AUTO",
						`{sum.wins}/{seeds}`,
						string.format("%.1f", sum.combat),
						string.format("%.1f", sum.real),
						string.format("%.2f", sum.taken) .. mark,
						string.format("%.2f", sum.falls),
						string.format("%.2f", sum.judgements),
						string.format("%.2f", sum.verdicts),
						if boss.id == ID then table.concat(seconds, " / ") else "",
						if boss.id == ID then table.concat(rates, " / ") else "",
					}, "\t")
				)
			end
			config.POWERS[boss.id] = saved
		end
	end
end
table.insert(
	rows,
	string.format(
		"MEAN of %d squads\tdanger against the raids: AUTO %.2f, hand %.2f\ttaken per 1%% of him by part: %.2f / %.2f / %.2f",
		#ratios.AUTO,
		mean(ratios.AUTO),
		mean(ratios.hand),
		mean(partRates[1]),
		mean(partRates[2]),
		mean(partRates[3])
	)
)
return table.concat(rows, "\n")
