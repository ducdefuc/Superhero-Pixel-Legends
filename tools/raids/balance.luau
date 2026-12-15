-- RD11. Run on the Studio server with synthetic saves. Returns TSV.
-- Set group to one profile to run a slice. "all" includes Infinite and reward checks.
-- "clock" compares the rate calculation to the real server tick loop.
-- "before" reproduces RD4 pacing for the five before/after profiles.
local group = "all"
local trials = 12
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local defs = require(f.Raids.RaidsDefinitions)
local rules = require(f.Raids.RaidsRules)
local config = require(f.Raids.RaidsConfig)
local sim = require(s.Battle.BattleSim)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE
local progress = require(s.PlayerData.Progress)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local armory = require(s.Gear.Armory)
local origin = require(f.OriginBoss.OriginBossConfig)
local origins = require(f.OriginBoss.OriginBossDefinitions)
local playerConfig = require(f.PlayerData.PlayerDataConfig)
local waves = require(f.Battle.Waves)
local scaling = require(f.Battle.BossScaling)
local kits = {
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
local rare = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }
local myth = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }
local top = { "GauntletTitan", "InfinityMadRobot", "Athena", "DrDemice" }
local pet = { petId = "Allyoth", quality = 1, stars = 5 }
-- Entry fits the recommendation until level 100, then caps. MidKit and
-- RareKit fit independently. Duo and Party use the same seeds as Matched.
local profiles = {
	{ name = "New", ids = rare, level = 1 },
	{ name = "Growing", ids = rare, level = 65, grade = 2, bond = 4 },
	{ name = "Entry", ids = rare, grade = 2, bond = 4 },
	{ name = "MidKit", ids = myth, gear = kits, grade = 3, bond = 6, upgrade = 5 },
	{ name = "RareKit", ids = rare, gear = kits, pet = pet },
	{ name = "Trained", ids = rare, level = 100, grade = 5, bond = 10, ascend = true },
	{ name = "Bare", ids = myth, level = 100, grade = 5, bond = 10, ascend = true },
	{ name = "Matched", ids = myth, gear = kits, pet = pet },
	{ name = "Duo", ids = myth, gear = kits, pet = pet, owners = 2 },
	{ name = "Trio", ids = myth, gear = kits, pet = pet, owners = 3, mixed = true },
	{ name = "Party", ids = myth, gear = kits, pet = pet, owners = 4 },
	{ name = "Equipped", ids = myth, gear = kits, pet = pet, level = 100, ascend = true },
	{ name = "Max", ids = top, gear = divine, pet = pet, level = 100 },
	{
		name = "Carry",
		ids = { "GauntletTitan", "AgentHero", "ArrowHero", "NicholasFurios" },
		level = 100,
		gear = divine,
		owners = 4,
		pet = pet,
		carry = true,
	},
	{ name = "MaxParty", ids = top, gear = divine, pet = pet, level = 100, owners = 4 },
}
local rows = {}
local function row(...)
	table.insert(rows, table.concat({ ... }, "\t"))
end
local function roster(pr)
	local saves = {}
	for owner = 1, pr.owners or 1 do
		local data = progress.template()
		progress.giveAllHeroes(data)
		data.gear = {}
		saves[owner] = data
	end
	local team = {}
	for i, id in pr.ids do
		local owner = 1 + (i - 1) % (pr.owners or 1)
		local data = saves[owner]
		local h = data.heroes[id]
		h.level = pr.level or 1
		h.grade = pr.grade or (if pr.gear then 5 else 0)
		h.bondLevel = pr.bond or (if pr.gear then 10 else 1)
		if pr.ascend then
			assert(not stats.ascendProblem(id, h, 1e6), "Invalid ascension " .. id)
			h.ascended = true
		end
		if pr.carry and i > 1 then
			h.grade = 0
			h.bondLevel = 1
		end
		if pr.gear and not (pr.carry and i > 1) then
			data.emblems[id] = "Avengers"
			for _, pieceId in pr.gear[i] do
				local item = assert(armory.give(data, pieceId, 1), "Missing gear " .. pieceId)
				item.hero = id
				item.level = pr.upgrade or 10
			end
		end
		local m = assert(progress.battleMember(data, id, i), "Invalid hero " .. id)
		if pr.gear and not (pr.carry and i > 1) then
			assert(#m.pieces == #pr.gear[i], "Check equipment")
		end
		if pr.owners then
			m.ownerId = owner
			m.ownerEmblem = data.emblems[id]
		end
		team[i] = m
	end
	return team
end
local function fit(pr, team, target)
	local best = 0
	local chosen = {}
	local passive = if pr.pet then pets.passive(pr.pet.petId, pr.pet.quality, pr.pet.stars) else nil
	for level = pr.level or 1, pr.level or stats.MAX_LEVEL do
		local power = 0
		for i, m in team do
			m.level = if pr.carry and i > 1
				then 1
				else math.clamp(level + (if pr.mixed then ({ 6, 0, -6, 0 })[i] else 0), 1, stats.MAX_LEVEL)
			power += stats.power(
				m.id,
				m.level,
				m.grade,
				if passive then stats.addBonuses(m.gear, passive) else m.gear,
				m.ascended
			)
		end
		if best == 0 or math.abs(power - target) < math.abs(best - target) then
			best = power
			for i, m in team do
				chosen[i] = m.level
			end
		end
		if power >= target then
			break
		end
	end
	for i, m in team do
		m.level = chosen[i]
	end
	return best
end
-- Fixed stream for cross-runtime comparisons. This is a test double,
-- never a replacement for the game's reward or combat RNG.
local function stream(seed)
	local r = { state = seed + 1 }
	function r:NextNumber(a, b)
		self.state = self.state * 48271 % 2147483647
		local u = (self.state - 1) / 2147483646
		return if a then a + (b - a) * u else u
	end
	function r:NextInteger(a, b)
		return a + math.floor(self:NextNumber() * (b - a + 1))
	end
	for _ = 1, 5 do
		r:NextNumber()
	end
	return r
end
local function fight(pr, team, plan, seed, last)
	local b = sim.new(team, stream(seed), 1, plan ~= nil, pr.pet, plan)
	if pr.owners then
		b.ownerAuto = {}
		for owner = 1, pr.owners do
			b.ownerAuto[owner] = true
		end
	else
		b.auto = true
	end
	local fixed, casts, gems = 0, 0, 0
	for tick = 1, math.ceil((if last then 3600 else 600) / dt) do
		-- BattleSim.advance keeps cut-ins AND the ultimate gap at 1x.
		if sim.ultimatePlaying(b) then
			fixed += 1
		end
		for _, e in sim.step(b, dt) do
			if e.kind == "Ultimate" and b.raid and e.id == b.raid.boss.id then
				casts += 1
			end
			if e.kind == "StageOver" then
				return if e.won then 1 else 0, tick, fixed, if b.raid.view.twisted then 1 else 0, casts
			elseif last and e.kind == "Defeat" then
				return 0, tick, fixed, e.wave, gems
			elseif last and e.kind == "WaveCleared" then
				gems += playerConfig.waveGems(e.wave, waves.isBossWave(e.wave))
				if e.wave == last then
					b.restartNext = true
				end
			elseif last and e.kind == "WaveStart" and e.wave == 1 and gems > 0 then
				return 1, tick, fixed, last, gems
			end
		end
	end
	error("Battle timed out " .. pr.name)
end
if group == "clock" then
	local errors = {}
	local checks = 0
	for _, pr in profiles do
		if pr.name ~= "Matched" and pr.name ~= "MaxParty" then
			continue
		end
		local team = roster(pr)
		for j, boss in defs.BOSSES do
			for tier in config.DIFFICULTIES do
				local plan = rules.plan(boss, tier)
				fit(pr, team, config.POWERS[boss.id][tier])
				local seed = 719 + j * 37 + tier
				local win, ticks, fixed = fight(pr, team, plan, seed)
				for speed = 1, 3 do
					local b = sim.new(team, stream(seed), 1, true, pr.pet, plan)
					if pr.owners then
						b.ownerAuto = { true, true, true, true }
					else
						b.auto = true
					end
					local run = { battle = b, owed = 0, speed = speed }
					local predicted = (fixed + (ticks - fixed) / speed) * dt
					local finished = false
					for i = 1, 60 * 180 do
						local events = sim.advance(run, 1 / 60)
						for _, event in events do
							if event.kind == "StageOver" then
								assert(event.won == (win == 1), "inconsistent outcome")
								table.insert(errors, math.abs(predicted - i / 60))
								checks += 1
								finished = true
								break
							end
						end
						if finished then
							break
						end
					end
					assert(finished, "timeout")
					task.wait()
				end
			end
		end
	end
	assert(math.max(table.unpack(errors)) <= 1 / 60 + 0.00001, "Playback clock drift")
	return "Advance tests " .. checks .. " maximum error in seconds " .. math.max(table.unpack(errors))
end
local before = { Entry = true, Matched = true, MidKit = true, RareKit = true, Max = true }
for _, pr in profiles do
	if group ~= "all" and group ~= pr.name and not (group == "before" and before[pr.name]) then
		continue
	end
	local team = roster(pr)
	for j, boss in defs.BOSSES do
		for tier in config.DIFFICULTIES do
			local target = config.POWERS[boss.id][tier]
			local power = fit(pr, team, target)
			if not pr.level and team[1].level < stats.MAX_LEVEL then
				assert(math.abs(power - target) / target < 0.06, "Power mismatch " .. pr.name .. " " .. power)
			end
			local plan = rules.plan(boss, tier)
			if group == "before" then
				local share = math.clamp((target - 95000) / 130000, 0, 1)
				plan.hpScale, plan.attackScale = scaling.forPower(target, 48, 60 + 17 * share)
			end
			local wins, twists, casts, ticks, locked = 0, 0, 0, 0, 0
			for seed = 1, trials do
				local w, t, fixed, twist, cast = fight(pr, team, plan, seed * 719 + j * 37 + tier)
				wins += w
				twists += twist
				casts += cast
				ticks += t
				locked += fixed
			end
			row(
				"raid",
				pr.name,
				j,
				tier,
				target,
				power,
				team[1].level,
				wins,
				trials,
				ticks,
				locked,
				twists,
				casts,
				pr.owners or 1,
				if pr.owners then config.PARTY_COUNTDOWN else config.AUTO_COUNTDOWN,
				dt
			)
			task.wait()
		end
	end
end
if group == "all" or group == "economy" then
	for _, pr in profiles do
		if pr.name ~= "Trained" and pr.name ~= "Bare" and pr.name ~= "Equipped" and pr.name ~= "Max" then
			continue
		end
		local team = roster(pr)
		local power = fit(pr, team, 0)
		for _, last in { 50, 95 } do
			local wins, ticks, locked, gems, wave = 0, 0, 0, 0, 0
			for seed = 1, math.min(4, trials) do
				local win, t, fixed, reached, earn = fight(pr, team, nil, seed * 719, last)
				wins += win
				ticks += t
				locked += fixed
				gems += earn
				wave += reached
				task.wait()
			end
			row("infinite", pr.name, power, last, wins, math.min(4, trials), ticks, locked, gems, wave, dt)
		end
	end
	local count = #origins.BOSSES * origin.WINS_PER_HOUR
	for i, t in origin.TIERS do
		row("origin", i, count, count * t.gems, count * t.ore, count * t.legendary, count * t.mythic, count * t.secret)
	end
	for j, boss in defs.BOSSES do
		for i in config.DIFFICULTIES do
			local pay = rules.pay(boss, i)
			local byRarity = {}
			local odds = rules.dropChances(boss, i)
			for _, piece in boss.items do
				byRarity[piece.rarity] = (byRarity[piece.rarity] or 0) + odds[piece.id]
			end
			row(
				"pay",
				j,
				i,
				pay.gems,
				pay.ore,
				pay.scrolls,
				pay.tokens,
				byRarity.Legendary or 0,
				byRarity.Mythic or 0,
				byRarity.Secret or 0,
				byRarity.Divine or 0
			)
		end
	end
end
return table.concat(rows, "\n")
