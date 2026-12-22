-- W5's headless checks: run on the Studio server in Play (execute_luau, Server). Synthetic saves only;
-- the disconnect test uses an isolated in-memory store. Returns { measured = ..., checks = { name = "ok" or why } }.
--
-- 1. Measures an average team's damage a second (WorldBossConfig.TEAM_DPS_AT_30K): four profiles of
--    four heroes against each boss with a pool too big to fall, the damage of the first TWIST_AT
--    fight seconds, brought to 30,000 power by BossScaling's curve.
-- 2. Checks each kit part, the ramp, the cap, a fall from outside (worldSync) and the window closing
--    (worldEnd), with admin mode's UNKILLABLE so the team lasts.
local mode = "all" -- "measure", "checks" or "all"
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(r.Heroes.HeroStats)
local pets = require(r.Pets.PetStats)
local config = require(r.WorldBoss.WorldBossConfig)
local defs = require(r.WorldBoss.WorldBossDefinitions)
local rules = require(r.WorldBoss.WorldBossRules)
local rate = require(r.Battle.BattleConfig).TICK_RATE

-- The balance script's ten benchmark Mythics (tools/origin_boss/balance.luau).
local kits = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local function squad(level, grade, bond, upgrade, maxed)
	local data = progress.template()
	progress.giveAllHeroes(data)
	if maxed then
		progress.maxEverything(data)
	end
	if upgrade then
		-- The test save holds only the first 100 pieces, not all of the kits' ones.
		data.gear = {}
	end
	local team, power = {}, 0
	for k, id in progress.bestTeam(data, nil) do
		if k > 4 then
			break
		end
		local h = data.heroes[id]
		h.level = level
		h.grade = grade or 0
		h.bondLevel = bond or 1
		if upgrade then
			for _, gearId in kits[k] do
				local piece = assert(armory.give(data, gearId, 1), "Missing benchmark gear " .. gearId)
				piece.hero = id
				piece.level = upgrade
			end
		end
		if maxed then
			data.emblems[id] = "Avengers"
		end
		local m = assert(progress.battleMember(data, id, k))
		power += stats.power(
			id,
			level,
			h.grade,
			if maxed then stats.addBonuses(m.gear, pets.passive("Allyoth", 1, 5)) else m.gear
		)
		table.insert(team, m)
	end
	return team, power, if maxed then { petId = "Allyoth", quality = 1, stars = 5 } else nil
end

local function fight(team, power, pet, boss, seed, hp, unkillable)
	local plan = rules.plan(boss, power, hp or 1e15, hp or 1e15)
	local b = sim.new(team, Random.new(seed), 1, false, pet, plan)
	b.auto = true
	b.unkillable = unkillable == true
	return b
end

-- Steps until `stop(battle, events)` says so or `seconds` real seconds pass; every event goes to `seen`.
local function play(b, seconds, seen, stop)
	for frame = 1, seconds * rate do
		local events = sim.step(b, 1 / rate)
		for _, e in events do
			table.insert(seen, e)
		end
		if stop and stop(b, events) then
			return true
		end
		if frame % 600 == 0 then
			task.wait()
		end
	end
	return false
end

-- Use an isolated copy of the server modules and a fresh stand-in. Delay the store
-- write so PlayerRemoving must wait both for its own fight and a previous one.
local function testDisconnect()
	local copy = server:Clone()
	local battles = require(copy.Battle.BattleService)
	local saves = require(copy.PlayerData.PlayerDataService)
	local service = require(copy.WorldBoss.WorldBossService)
	local store = service.store()
	assert(store.standIn, "Studio only")
	local player = { UserId = 987654, Name = "W5Fixture", Parent = game.Players }
	local data = progress.template()
	progress.giveAllHeroes(data)
	local window = service.window()
	local boss = rules.bossOf(window)
	local active = true
	saves.get = function(who)
		assert(who == player and active, "save accessed after release")
		return data
	end
	local engine = require(copy.Battle.BattleSim)
	local create = engine.new
	local amount = 0
	engine.new = function(...)
		local battle = create(...)
		if battle.world then
			amount += 1000
			battle.world.unsent = amount
		end
		return battle
	end
	local update = store.backend.updateTotal
	local started, finished = 0, 0
	store.backend.updateTotal = function(...)
		started += 1
		task.wait()
		local result = update(...)
		finished += 1
		return result
	end
	assert(battles.startWorldBoss(player))
	assert(battles.startWorldBoss(player))
	assert(started == 1 and finished == 0, "previous batch not in flight")
	player.Parent = nil
	battles.playerRemoving(player)
	active = false
	local entry = rules.owedFor(data.worldBoss, window)
	local total = store.backend.getTotal(window)
	assert(started == 2 and finished == 2, "profile released during final batch")
	assert(entry and entry.damage == 3000 and total and total.damage == 3000, "lost or doubled damage")
	assert(data.worldBoss.best[boss.id] == 2000, "best fight lost")
	copy:Destroy()
end

local out = { measured = {}, checks = {} }
local function check(name, ok, why)
	out.checks[name] = if ok then "ok" else ("FAILED: " .. tostring(why))
end

if mode == "measure" or mode == "all" then
	local profiles = { { 55 }, { 100, 5, 10 }, { 100, 5, 10, 10 }, { 100, 5, 10, 10, true } }
	local sum, count = 0, 0
	for _, pr in profiles do
		local team, power, pet = squad(table.unpack(pr))
		local row = { power = math.round(power) }
		for i, boss in defs.BOSSES do
			local total = 0
			for trial = 1, 3 do
				local b = fight(team, power, pet, boss, i * 97 + trial * 13)
				local seen = {}
				play(b, 120, seen, function(battle)
					return battle.elapsed >= config.TWIST_AT - 0.5 or battle.phase ~= "Fighting"
				end)
				total += b.world.view.dealt / math.max(b.elapsed, 1)
			end
			local dps = total / 3
			local _, at30 = require(r.Battle.BossScaling).forPower(power, 1, 1)
			local dps30 = dps / at30
			row[boss.id] = math.round(dps30)
			sum += dps30
			count += 1
		end
		table.insert(out.measured, row)
		task.wait()
	end
	out.measuredAverage = math.round(sum / count)
	check(
		"DPS calibration matches measured average",
		config.TEAM_DPS_AT_30K == out.measuredAverage,
		out.measuredAverage
	)
end

if mode == "checks" or mode == "all" then
	local team, power, pet = squad(100, 5, 10)
	local byId = defs.byId
	-- He's alive for only the first hour of his window: keep him up, so this runs at any time of day.
	local alive = config.ALIVE_SECONDS
	config.ALIVE_SECONDS = config.WINDOW_SECONDS
	local disconnected, err = pcall(testDisconnect)
	config.ALIVE_SECONDS = alive
	check("disconnect drains active and replaced fights", disconnected, err)

	-- Galaxus: Hunger, Planet Eater, Titan Form, the ramp, the cap.
	do
		local b = fight(team, power, pet, byId.Galaxus, 11, nil, true)
		local boss = b.world.boss
		local seen = {}
		local drained, splashes, grew = 0, 0, false
		local lastEnergy = {}
		local ramp60
		play(b, 400, seen, function(battle, events)
			local hitsByBoss = 0
			for _, e in events do
				if e.kind == "Energy" then
					if lastEnergy[e.id] and e.energy < lastEnergy[e.id] then
						drained += 1
					end
					lastEnergy[e.id] = e.energy
				elseif e.kind == "Grow" and e.id == boss.id then
					grew = true
				elseif e.kind == "Hit" and e.source == boss.id and not e.ultimate then
					hitsByBoss += 1
				end
			end
			if battle.world.view.twisted and hitsByBoss >= 3 then
				splashes += 1
			end
			if battle.elapsed >= 60 and ramp60 == nil then
				ramp60 = battle.world.view.ramp
			end
			return battle.phase ~= "Fighting"
		end)
		local over
		for _, e in seen do
			if e.kind == "StageOver" then
				over = e
			end
		end
		check("galaxus drains energy", drained > 0, drained)
		check("galaxus titan form grows", grew, "no Grow")
		check("galaxus titan splash", splashes > 0, splashes)
		check("ramp is 7 at 60 s", ramp60 == 7, ramp60)
		check(
			"cap ends at 180 s as Time",
			over and over.ending == "Time" and math.abs(over.seconds - 180) < 0.2,
			over and `{over.ending} {over.seconds}`
		)
		local took = sim.worldTake(b)
		check(
			"worldTake gives all the damage",
			took == b.world.view.dealt and took > 0,
			`{took} vs {b.world.view.dealt}`
		)
		check("worldTake empties", sim.worldTake(b) == 0, "not empty")
	end

	-- Infinity: Constellation, Galaxy Collapse's stars, the Star Twin.
	do
		local b = fight(team, power, pet, byId.Infinity, 12, nil, true)
		local boss = b.world.boss
		local seen = {}
		local bursts, stars, spawned, twinFell, might = 0, 0, 0, 0, false
		local twinDamageMoved = false
		local restored = false
		play(b, 400, seen, function(battle, events)
			for _, e in events do
				if e.kind == "Stars" then
					if not restored and e.count > 0 then
						for _, saved in sim.snapshot(battle).fighters do
							if saved.id == e.id and saved.constellationStars == e.count then
								restored = true
							end
						end
					end
					stars += 1
					if e.count == 0 then
						bursts += 1
					end
				elseif e.kind == "Spawn" and e.fighter.defId == "InfinityTwin" then
					spawned += 1
				elseif e.kind == "WorldTwist" and e.what == "TwinFell" then
					twinFell += 1
					for _, f in battle.fighters do
						if f.side == "Hero" and f.alive and f.statuses.Might then
							might = true
						end
					end
				elseif e.kind == "WorldHp" and e.id == boss.id then
					twinDamageMoved = true
				end
			end
			return battle.phase ~= "Fighting"
		end)
		check("infinity sets stars", stars > 0, stars)
		check("snapshot keeps constellation stars", restored, "missing mark")
		check("infinity stars burst", bursts > 0, bursts)
		check("star twin forms", spawned >= 1, spawned)
		check("star twin damage counts for him", twinDamageMoved, "no WorldHp")
		check("star twin falls and gives Might", twinFell >= 1 and might, `{twinFell} {might}`)
		check("star twin forms again", spawned >= 2 or twinFell == 0, `{spawned} spawned, {twinFell} fell`)
		local afterEnd, lateHits = false, 0
		for _, event in seen do
			if event.kind == "StageOver" then
				afterEnd = true
			elseif afterEnd and event.kind == "Hit" then
				lateHits += 1
			end
		end
		check("cap emits no late hits", afterEnd and lateHits == 0, lateHits)
		check(
			"boss HP = pool - dealt",
			boss.hp == 1e15 - b.world.view.dealt,
			`{boss.hp} vs {1e15 - b.world.view.dealt}`
		)
	end

	-- The Above All: Prism Light, Pillars of Creation, Final Judgement.
	do
		local b = fight(team, power, pet, byId.TheAboveAll, 13, nil, true)
		local boss = b.world.boss
		local seen = {}
		local prism, armorBroken, judgements, broken, falls, humbledSeen = 0, false, 0, 0, 0, false
		play(b, 400, seen, function(battle, events)
			local passiveHits = 0
			local split
			for _, e in events do
				if e.kind == "PrismLight" and e.source == boss.id then
					split = e
				elseif e.kind == "Hit" and e.source == boss.id and e.passive then
					passiveHits += 1
					assert(
						split and split.target ~= e.target and split.behind[passiveHits] == e.target,
						"Prism Light and damage targets differ"
					)
				elseif e.kind == "WorldTwist" then
					if e.what == "Judgement" then
						judgements += 1
					elseif e.what == "JudgementBroken" then
						broken += 1
					elseif e.what == "JudgementFalls" then
						falls += 1
					end
				end
			end
			if passiveHits >= 2 then
				prism += 1
			end
			for _, f in battle.fighters do
				if f.side == "Hero" and f.statuses.ArmorBreak then
					armorBroken = true
				end
			end
			if boss.humbled then
				humbledSeen = true
			end
			return battle.phase ~= "Fighting"
		end)
		check("prism light hits two behind", prism > 0, prism)
		check("pillars break armor", armorBroken, "no ArmorBreak")
		check("five judgements in 180 s", judgements == 5, judgements)
		check("each judgement ends", broken + falls == judgements, `{broken} broken, {falls} fell of {judgements}`)
		check("broken judgement humbles him", broken == 0 or humbledSeen, `{broken} {humbledSeen}`)
		out.judgement = { broken = broken, fell = falls }
	end

	-- Force an unbroken Judgement with a team that cannot fill the bar (it's set from the team's own
	-- damage at the twist, W11, so the bar is raised once it opens).
	do
		local b = fight(team, power, pet, byId.TheAboveAll, 24, nil, true)
		local fell = false
		play(b, 150, {}, function(_, events)
			for _, e in events do
				if e.kind == "WorldTwist" and e.what == "Judgement" then
					b.world.judgementNeed = 1e15
				elseif e.kind == "WorldTwist" and e.what == "JudgementFalls" then
					fell = true
					return true
				end
			end
			return false
		end)
		check("missed judgement falls", fell and not b.world.boss.humbled, "no blow")
	end

	-- A fall from outside: other players' damage takes the pool to 0 mid-fight.
	do
		local b = fight(team, power, pet, byId.Galaxus, 14, 5e9)
		local seen = {}
		play(b, 5, seen)
		sim.worldSync(b, 1e9)
		local hpAfter = b.world.boss.hp
		check("sync lowers him", hpAfter <= 1e9 and hpAfter > 0, hpAfter)
		sim.worldSync(b, 2e9)
		check("sync never raises him", b.world.boss.hp == hpAfter, b.world.boss.hp)
		sim.worldSync(b, 0)
		check("shared kill stops the fight immediately", b.phase == "Over" and sim.worldEnding(b) == "Fell", b.phase)
		local over
		play(b, 2, seen, function(_, events)
			for _, e in events do
				if e.kind == "StageOver" then
					over = e
					return true
				end
			end
			return false
		end)
		check("he falls mid-fight as Fell", over and over.won and over.ending == "Fell", over and over.ending)
	end

	-- The window closes mid-fight.
	do
		local b = fight(team, power, pet, byId.Infinity, 15, 5e9)
		local seen = {}
		play(b, 5, seen)
		sim.worldEnd(b, "Closed")
		local over
		for _, e in b.queued do
			if e.kind == "StageOver" then
				over = e
			end
		end
		check("window close ends as Closed", over and over.ending == "Closed" and not over.won, over and over.ending)
		check(
			"no damage counts after the end",
			(function()
				local before = b.world.view.dealt
				play(b, 3, seen)
				return b.world.view.dealt == before
			end)(),
			"dealt moved"
		)
	end

	-- A small pool he can fall from by the team's own hits; the twin's damage can't take more than he has.
	do
		local b = fight(team, power, pet, byId.Infinity, 16, 50000)
		local seen = {}
		local over
		play(b, 120, seen, function(_, events)
			for _, e in events do
				if e.kind == "StageOver" then
					over = e
					return true
				end
			end
			return false
		end)
		check("the team fells a small pool", over and over.ending == "Fell", over and over.ending)
		check("dealt never passes the pool", b.world.view.dealt <= 50000, b.world.view.dealt)
	end
end

return out
