-- Run on the Studio server with a throwaway save.
return function(t)
	local server = game.ServerScriptService.Server
	local features = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local Summoning = require(server.Summon.Summoning)
	local Config = require(features.Tutorial.TutorialConfig)
	local Sim = require(server.Battle.BattleSim)
	local expect = t.expect
	local function fresh(seed)
		local data = Progress.template()
		Progress.normalize(data)
		local pulls = Summoning.freeRecruits(data, Random.new(seed), 1800000000)
		expect.equal(#pulls, 10)
		expect.equal(Progress.view(data).firstMission, "Pick")
		return data
	end
	t.test("only four distinct owned heroes can enter and old requests cannot pay", function()
		local data = fresh(33)
		local team = table.clone(data.team)
		expect.falsy(Progress.finishTutorial(data))
		expect.falsy(Progress.pickStarters(data, { team[1] }))
		expect.falsy(Progress.pickStarters(data, { team[1], team[1], team[3], team[4] }))
		expect.falsy(Progress.pickStarters(data, { team[1], team[2], team[3], "fake" }))
		expect.falsy(Progress.equipStarter(data, team[1]))
		team[1], team[4] = team[4], team[1]
		expect.truthy(Progress.pickStarters(data, team))
		expect.equal(data.team[1], team[1])
		expect.falsy(Progress.pickStarters(data, team))
		Progress.normalize(data)
		expect.equal(Progress.view(data).firstMission, "Boss")
		expect.equal(data.gems, 0)
	end)
	t.test("only the opener uses a weak Dr Demise without his sealing special", function()
		local data = fresh(13)
		Progress.pickStarters(data, data.team)
		local defs = require(features.Enemies.EnemyDefinitions)
		local id = require(features.Battle.BattleConfig).HERO_BOSS_PREFIX .. "DrDemice"
		local standard = defs[id]
		local attack = standard.stats.attack
		local fight = Sim.new(Progress.battleTeam(data), Random.new(13), 1, false, nil, nil, nil, true)
		local boss = fight.fighters[5]
		expect.equal(boss.defId, id)
		local teamAttack = 0
		for i = 1, 4 do
			teamAttack += fight.fighters[i].attack
		end
		expect.truthy(boss.maxHp <= math.ceil(teamAttack * Config.BOSS_HP_PER_TEAM_ATTACK))
		expect.truthy(boss.attack > 0 and boss.attack <= attack * 0.1)
		for _ = 1, 140 do
			for _, event in Sim.step(fight, 0.1) do
				expect.falsy(event.kind == "UltimateStart" and event.id == boss.id)
			end
		end
		expect.truthy(boss.alive)
		expect.equal(defs[id].stats.attack, attack)
		expect.truthy(defs[id].special)
	end)
	t.test("opening boss waits for a real cast and clears without an Infinite payout", function()
		for seed = 1, 12 do
			local data = fresh(seed)
			Progress.pickStarters(data, data.team)
			local b = Sim.new(Progress.battleTeam(data), Random.new(seed), 1, false, nil, nil, nil, true)
			local id = b.starId
			expect.equal(#b.fighters, 5)
			expect.truthy(b.fighters[5].alive)
			-- No cast counts before the prompt, and then only the taught hero's.
			expect.falsy(Sim.requestUltimate(b, id))
			local prompted = false
			for _ = 1, 100 do
				for _, event in Sim.step(b, 0.1) do
					prompted = prompted or (event.kind == "OpeningPrompt" and event.id == id)
				end
				if prompted then
					break
				end
			end
			expect.truthy(prompted)
			expect.truthy(b.fighters[5].alive)
			expect.falsy(Sim.requestUltimate(b, if id == 1 then 2 else 1))
			expect.truthy(Sim.requestUltimate(b, id))
			-- One tap is enough: the ultimate goes off right after its cut-in.
			local cast, won = false, false
			for i = 1, 300 do
				for _, event in Sim.step(b, 0.1) do
					if event.kind == "Ultimate" and event.id == id and not cast then
						expect.truthy(i <= 20)
						cast = true
					end
					if event.kind == "WaveCleared" then
						won = true
					end
				end
				if won then
					break
				end
			end
			expect.truthy(cast and won)
		end
	end)
	t.test("no tap still casts and ends the opener without a second wave", function()
		local data = fresh(7)
		Progress.pickStarters(data, data.team)
		local b = Sim.new(Progress.battleTeam(data), Random.new(7), 1, false, nil, nil, nil, true)
		expect.truthy(Sim.snapshot(b).opening)
		local wins, cast = 0, false
		for i = 1, 400 do
			for _, event in Sim.step(b, 0.1) do
				if event.kind == "Ultimate" and event.id <= 4 then
					expect.truthy(i >= Config.AUTO_AFTER * 10)
					cast = true
				elseif event.kind == "WaveCleared" then
					expect.truthy(cast)
					wins += 1
				end
			end
		end
		expect.equal(wins, 1)
		expect.equal(b.wave, 1)
	end)
	t.test("rejoining preserves XP, a single gear choice and the Wave 5 goal", function()
		local data = fresh(1)
		Progress.normalize(data)
		expect.truthy(Progress.pickStarters(data, data.team))
		expect.truthy(Progress.winOpening(data))
		expect.falsy(Progress.winOpening(data))
		for _, id in data.team do
			expect.equal(data.heroes[id].level, 2)
		end
		expect.equal(data.bestWave, 0)
		Progress.normalize(data)
		expect.equal(Progress.view(data).firstMission, "Gear")
		expect.falsy(Progress.equipStarter(data, "invalid"))
		expect.equal(#data.gear, 0)
		expect.truthy(Progress.equipStarter(data, data.team[3]))
		expect.falsy(Progress.equipStarter(data, data.team[1]))
		Progress.normalize(data)
		expect.equal(#data.gear, 2)
		expect.equal(data.gear[1].hero, data.team[3])
		expect.equal(data.gear[1].gearId, "ReinforcedCrowbar")
		expect.equal(data.gear[2].hero, data.team[3])
		expect.equal(data.gear[2].gearId, "VigilanteVest")
		expect.equal(Progress.view(data).firstMission, "Goal")
		local ordinary = Progress.template()
		for wave = 1, 6 do
			local gain = Progress.clearWave(data, wave).gems - Progress.clearWave(ordinary, wave).gems
			expect.equal(gain, if wave == 5 then Config.REWARD_GEMS else 0)
		end
		-- Where to go next is shown until the player has chosen, also after a rejoin.
		Progress.normalize(data)
		expect.equal(Progress.view(data).firstMission, "Ready")
		expect.equal(Progress.clearWave(data, 5).gems, Progress.clearWave(ordinary, 5).gems)
		expect.truthy(Progress.finishMission(data))
		expect.falsy(Progress.finishMission(data))
		expect.equal(data.tutorial, Config.DONE)
	end)
	t.test("existing saves skip the mission and legacy pending rewards still pay once", function()
		local data = Progress.template()
		data.starterGiven = true
		for _, old in { false, 5, "Other", "", Config.DONE } do
			data.tutorial = old
			Progress.normalize(data)
			expect.falsy(Progress.view(data).firstMission)
			expect.falsy(Progress.finishTutorial(data))
		end
		data.tutorial = Config.PENDING
		Progress.normalize(data)
		expect.equal(Progress.finishTutorial(data), 5000)
		expect.falsy(Progress.finishTutorial(data))
	end)
end
