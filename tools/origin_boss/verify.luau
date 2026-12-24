-- Run on the server in a Studio playtest. Synthetic saves only, no live players.
-- Run controlled mechanics separately from the seeded fights with normal passives.
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local defs = require(r.OriginBoss.OriginBossDefinitions)
local rules = require(r.OriginBoss.OriginBossRules)
local config = require(r.OriginBoss.OriginBossConfig)
local energyStart = require(r.Battle.BattleConfig).ENERGY_START
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local awards = require(server.OriginBoss.OriginBossProgress)
local function make()
	local d = progress.template()
	progress.giveAllHeroes(d)
	return d
end
local data = make()
local function fight(i, tier, n, controlled)
	local boss = defs.BOSSES[i]
	local team = {}
	local ids = progress.bestTeam(data, boss.origin)
	for k = 1, n do
		local h = ids[k]
		data.heroes[h].level = 80
		local m = progress.battleMember(data, h, k)
		assert(m, "Missing member")
		table.insert(team, m)
	end
	local b = sim.new(team, Random.new(i * 91 + tier), 1, true, nil, rules.plan(boss, tier))
	local enemy = b.originBoss
	assert(enemy and enemy.defId == boss.id, "Missing boss")
	if controlled then
		b.unkillable = true
		for _, h in b.fighters do
			h.cooldown = 1000
			h.specialTimer = 1000
			h.critChance = 0
			h.action = "Home"
			h.x = h.homeX
			if h.side == "Hero" then
				h.passive = nil
				h.maxHp = 1000000
				h.hp = h.maxHp
				h.attack = 500
				h.dodge = 0
				h.damageCut = 0
			end
		end
	end
	return b, enemy
end
local function advance(b, steps)
	local events = {}
	for _ = 1, steps do
		for _, ev in sim.step(b, 0.05) do
			table.insert(events, ev)
		end
	end
	return events
end
local function testEconomy()
	local d = make()
	d.originBoss = nil
	progress.normalize(d)
	local now = 20000 * 86400 + 100
	local a = defs.BOSSES[1]
	local squad = progress.bestTeam(d, a.origin)
	local other = progress.bestTeam(d, "Skill")
	local main = table.concat(d.team, ",")
	local function prep(t, s)
		return awards.prepare(d, a.id, t, s, now)
	end
	for _, bad in
		{
			{},
			{ squad[1], squad[1] },
			other,
			{ "NotOwned" },
			{ [2] = squad[1] },
			{ squad[1], squad[2], squad[3], squad[4], squad[1] },
			{ bad = true },
			true,
			0,
		}
	do
		assert(not prep("Easy", bad), "Accepted invalid squad")
	end
	local owned = d.heroes[squad[1]]
	d.heroes[squad[1]] = nil
	assert(not prep("Easy", { squad[1] }), "Unowned")
	d.heroes[squad[1]] = owned
	assert(not prep("Hard", nil) and not prep("Nightmare", nil), "locked tiers")
	local loss = assert(prep("Easy", { squad[1] }))
	local rng = Random.new(234)
	local start = d.gems
	local result = awards.finish(d, loss, false, 20, 1, rng, now)
	assert(not result.paid and d.gems == start and result.winsLeft == 1, "defeat paid")
	for _, tier in config.TIERS do
		local run = assert(prep(tier.name, squad))
		local money, ore = d.gems, d.ore
		local res = awards.finish(d, run, true, 15, 0, rng, now)
		assert(res.first and res.winsLeft == 0 and res.firstGems == tier.first, "first win")
		assert(d.gems == money + tier.first + tier.gems + res.soldGems and d.ore == ore + tier.ore, "currency")
		assert(not awards.finish(d, run, true, 15, 0, rng, now), "double payment")
		assert(not prep("Easy", nil) and not prep(tier.name, nil), "shared hourly cap")
		assert(awards.prepare(d, "XuWenxu", "Easy", nil, now))
		local reset = now + rules.secondsToReset(now)
		assert(
			rules.winsLeft(d.originBoss, a.id, reset - 1) == 0 and rules.winsLeft(d.originBoss, a.id, reset) == 1,
			"hourly reset"
		)
		now = reset
	end
	assert(table.concat(d.team, ",") == main, "main team changed")
	local repeatRun = assert(prep("Easy", nil))
	local repeatWin = awards.finish(d, repeatRun, true, 16, 0, rng, now)
	assert(not repeatWin.first and repeatWin.firstGems == 0 and repeatWin.winsLeft == 0, "repeat first win")
	now += 3600
	d.originBoss.squads.Mystic = { squad[1] }
	local view = progress.view(d)
	view.originBoss.squads.Mystic[1] = "changed"
	assert(d.originBoss.squads.Mystic[1] == squad[1] and #assert(prep("Easy", nil)).squad == 1, "saved squad isolation")
	local legacy = make()
	legacy.originBoss = {
		day = 1,
		wins = { [a.id] = 3 },
		highest = { [a.id] = 2 },
		firstPaid = { [a.id .. "/Normal"] = true },
		sigils = { Mystic = 300 },
		squads = { Mystic = { squad[1] } },
	}
	progress.normalize(legacy)
	assert(not legacy.originBoss.sigils and not awards.craft and not config.CRAFT, "retired currency or crafting")
	assert(
		legacy.originBoss.highest[a.id] == 2 and legacy.originBoss.squads.Mystic[1] == squad[1],
		"legacy progression"
	)
	local migrated = assert(awards.prepare(legacy, a.id, "Easy", nil, now))
	assert(not awards.finish(legacy, migrated, true, 1, 0, rng, now).first, "duplicate Easy bonus")
	local bag = require(r.Gear.GearConfig).BAG
	d.gear = table.create(bag, d.gear[1])
	local fixed = {
		NextNumber = function()
			-- Choose a Legendary above the combined Secret and Mythic bands.
			return 0.01
		end,
		NextInteger = function(_, _lo, hi)
			return hi
		end,
	}
	local full = awards.finish(d, assert(prep("Easy", nil)), true, 1, 0, fixed, now)
	assert(full.drop.gearId == a.items[3] and full.soldGems > 0 and not full.autoSold, "full bag fallback")
	d.gear = {}
	local gear = require(r.Gear.GearStats)
	d.gearAutoSell = { "Legendary/" .. gear.grade(0.01) }
	d.passes.AutoSell = "Gift"
	now += 3600
	local auto = awards.finish(d, assert(prep("Easy", nil)), true, 1, 0, fixed, now)
	assert(auto.autoSold and auto.soldGems > 0 and #d.gear == 0, "auto sell")
end
testEconomy()

local function testRush()
	local rush = require(r.BossRush.BossRushRules)
	local rewards = require(server.BossRush.BossRushProgress)
	local count = #require(r.BossRush.BossRushDefinitions).BOSSES
	local midnight = 20001 * 86400
	local now = midnight - 1
	local daily = make()
	-- Studio's all-heroes fixture also grants a starter bag.
	daily.gear = {}
	local gems, ore, tokens = daily.gems, daily.ore, daily.emblemTokens
	local fixed = {
		NextNumber = function()
			return 0.00001
		end,
	}
	local drop = assert(rewards.drop(1, fixed))
	assert(not rewards.finish(daily, "Banked", 0, {}, 20, 0, now), "cash out before first win")
	assert(not rewards.finish(daily, "Cleared", count - 1, { drop }, 20, 0, now), "partial clear")
	for i = 1, count - 1 do
		local loss = assert(rewards.finish(daily, "Defeated", i, { drop }, 20, 1, now))
		assert(#loss.gear == 0 and loss.forfeitedGear[1] == drop and loss.gearSold == 0, "lost drop")
		assert(daily.gems == gems and daily.ore == ore and daily.emblemTokens == tokens, "loss paid")
		assert(#daily.gear == 0 and #daily.gearLog == 0 and rush.cooldownLeft(daily.bossRush, now) == 0, "retry")
	end
	local pile = rush.pile(2)
	local cash = assert(rewards.finish(daily, "Banked", 2, { drop }, 20, 0, now))
	assert(
		daily.gems == gems + pile.gems
			and daily.ore == ore + pile.ore
			and daily.emblemTokens == tokens + pile.emblemTokens,
		"cash payout"
	)
	assert(
		#daily.gear == 0
			and #daily.gearLog == 0
			and cash.gearSold == 0
			and cash.seeds == 0
			and not daily.bossRush.firstCleared,
		"cashed gear"
	)
	progress.normalize(daily)
	assert(
		rush.cooldownLeft(daily.bossRush, now) == 1 and rush.cooldownLeft(daily.bossRush, midnight) == 0,
		"daily reset"
	)
	assert(not rewards.finish(daily, "Cleared", count, { drop }, 20, 0, now), "duplicate daily claim")
	gems, ore, tokens = daily.gems, daily.ore, daily.emblemTokens
	local clear = assert(rewards.finish(daily, "Cleared", count, { drop }, 20, 0, midnight))
	local whole = rush.pile(count)
	assert(
		daily.gems == gems + whole.gems
			and daily.ore == ore + whole.ore
			and daily.emblemTokens == tokens + whole.emblemTokens,
		"a full clear pays the pile and nothing on top"
	)
	assert(
		daily.bossRush.firstCleared
			and clear.seeds == 1
			and #clear.gear == 1
			and #daily.gear == 1
			and daily.gear[1].quality == drop.quality,
		"clear gear"
	)
	assert(
		daily.bossRush.cooldownUntil == midnight + 86400 and not rewards.finish(daily, "Banked", 1, {}, 20, 0, midnight),
		"clear lock"
	)
	local retry = make()
	retry.gear = {}
	rewards.finish(retry, "Defeated", 2, { drop }, 20, 1, now)
	local fresh = assert(rewards.finish(retry, "Cleared", count, {}, 20, 0, now))
	assert(#fresh.gear == 0 and #retry.gear == 0, "previous attempt leaked")
	local bag = require(r.Gear.GearConfig).BAG
	daily.gear = table.create(bag, daily.gear[1])
	local before = daily.gems
	local loss = assert(rewards.finish(daily, "Defeated", 1, { drop }, 20, 1, midnight + 86400))
	assert(loss.gearSold == 0 and daily.gems == before, "full bag sold a lost drop")
	local full = assert(rewards.finish(daily, "Cleared", count, { drop }, 20, 0, midnight + 86400))
	assert(full.gearSold == 1 and full.gearSoldGems > 0 and #full.gear == 0, "full bag sale")
	assert(#full.sales == 1 and not full.sales[1].auto and full.sales[1].gems == full.gearSoldGems, "overflow receipt")
	local rarity = require(r.Gear.GearDefinitions)[drop.gearId].rarity
	local grade = require(r.Gear.GearStats).grade(drop.quality)
	local auto = make()
	auto.gear = {}
	auto.gearAutoSell = { rarity .. "/" .. grade }
	auto.passes.AutoSell = "Gift"
	local bank = assert(rewards.finish(auto, "Banked", 1, { drop }, 20, 0, now))
	assert(bank.gearSold == 0 and #auto.gearLog == 0, "cash-out auto sale")
	local sold = assert(rewards.finish(auto, "Cleared", count, { drop }, 20, 0, midnight))
	assert(sold.gearSold == 1 and #auto.gear == 0, "clear auto sale")
	assert(sold.sales[1].auto and sold.sales[1].gearId == drop.gearId, "automatic sale receipt")
	-- CELESTIAL CRAFTING: CRAFT_SEEDS seeds make the picked boss's Divine, and a refusal takes nothing.
	local need = require(r.BossRush.BossRushConfig).CRAFT_SEEDS
	local crafter = make()
	crafter.gear = {}
	crafter.bossRush.seeds = need - 1
	local none, why = rewards.craft(crafter, 2, Random.new(1))
	assert(none == nil and why == "NOT ENOUGH SEEDS" and crafter.bossRush.seeds == need - 1, "craft without seeds")
	crafter.bossRush.seeds = need + 1
	none, why = rewards.craft(crafter, count + 1, Random.new(1))
	assert(none == nil and why == "NO SUCH BOSS" and crafter.bossRush.seeds == need + 1, "craft for no boss")
	for number, boss in require(r.BossRush.BossRushDefinitions).BOSSES do
		crafter.bossRush.seeds = need + 1
		local piece = assert(rewards.craft(crafter, number, Random.new(number)))
		assert(piece.gearId == rush.divine(boss) and crafter.bossRush.seeds == 1, "crafted the wrong piece")
		assert(#crafter.gear == number, "crafted piece isn't in the bag")
	end
	crafter.gear = table.create(require(r.Shop.Passes).gearBag(crafter), crafter.gear[1])
	crafter.bossRush.seeds = need
	none, why = rewards.craft(crafter, 1, Random.new(1))
	assert(none == nil and why == "YOUR BAG IS FULL" and crafter.bossRush.seeds == need, "craft with a full bag")
end
testRush()

-- Evenly spaced midpoints resolve all rarity boundaries without random noise.
local function testRates()
	local roll, slot = 0, 1
	local fixed = {
		NextNumber = function()
			return roll
		end,
		NextInteger = function(_, lo, hi)
			assert(lo == 1 and hi == 3, "Legendary piece selection")
			return slot
		end,
	}
	local expected = { { 3000, 20, 4 }, { 6600, 60, 10 }, { 9600, 200, 40 } }
	for _, boss in defs.BOSSES do
		for tier, totals in expected do
			local counts = { 0, 0, 0, 0, 0 }
			for i = 1, 20000 do
				roll = (i - 0.5) / 20000
				slot = 1 + (i - 1) % 3
				local id = rules.rollDrop(boss, tier, fixed)
				if id then
					counts[assert(table.find(boss.items, id))] += 1
				end
			end
			for i = 1, 3 do
				assert(math.abs(counts[i] - totals[1] / 3) < 1, "Legendary share")
			end
			assert(
				counts[1] + counts[2] + counts[3] == totals[1] and counts[4] == totals[2] and counts[5] == totals[3],
				"Origin rates"
			)
		end
	end
	local rush = require(r.BossRush.BossRushRules)
	local gear = require(r.Gear.GearDefinitions)
	for _, boss in require(r.BossRush.BossRushDefinitions).BOSSES do
		local counts = { 0, 0, 0, 0 }
		for i = 1, 30000 do
			roll = (i - 0.5) / 30000
			local id = rush.rollDrop(fixed, boss)
			if id then
				counts[assert(table.find(boss.items, id))] += 1
			end
		end
		for i, id in boss.items do
			assert(counts[i] == (if gear[id].rarity == "Divine" then 30 else 150), "Rush rate for " .. id)
		end
	end
end
testRates()
local function testSpecials()
	for i, def in defs.BOSSES do
		for _, n in { 1, 4 } do
			local b, e = fight(i, 2, n, true)
			e.specialTimer = 0
			local events = advance(b, 23)
			local count = 0
			for _, ev in events do
				if ev.kind == "Hit" and ev.source == e.id and ev.ultimate then
					count += 1
				end
			end
			assert(count == n + (if i == 2 then 10 elseif i == 4 then 1 else 0), def.id .. " special hits " .. count)
			local cracked = 0
			for k = 1, n do
				local h = b.fighters[k]
				local s = h.statuses
				if i == 1 then
					assert(s.Burn, "Burn")
				elseif i == 2 then
					assert(s.Slow and s.Slow.value == 0.3, "Slow")
				elseif i == 3 then
					-- Sealed before the hit: it gives no energy, so they still have what they started with.
					assert(s.Seal and h.energy == energyStart, "Seal before hit")
				elseif i == 4 then
					if s.ArmorBreak then
						cracked += 1
					end
				elseif i == 5 then
					assert(s.Weaken or s.Slow or s.ArmorBreak or s.Blind or s.Seal, "curse")
				elseif i == 6 then
					assert(s.Slow and s.Slow.value == 0.4, "Gravity")
				end
			end
			if i == 4 then
				assert(cracked == 1, "one focus")
			end
		end
	end
end

local function testTwists()
	for i, def in defs.BOSSES do
		local b, e = fight(i, 2, 4, true)
		e.hp = math.floor(e.maxHp / 2)
		advance(b, 1)
		local v = e.originFight.view
		assert(v.twisted and sim.snapshot(b).stage.originState.twisted, def.id)
		assert(not sim.applyStatus(b, e.id, "Stun", 3), "boss should resist holds")
		e.specialTimer = 1000
		local h = b.fighters[1]
		if i == 1 then
			assert(h.statuses.Burn and h.statuses.Burn.value == math.round(e.attack * 0.25), "realm strength")
			advance(b, 61)
			assert(h.statuses.Burn.timer > 4.8, "renewal")
		elseif i == 2 then
			assert(v.rings == 10, "initial rings")
			h.ranged = true
			h.cooldown = 0
			h.attackInterval = 0.1
			local events = advance(b, 80)
			local missed, returns = 0, 0
			for _, ev in events do
				if ev.kind == "Miss" then
					missed += 1
				end
				if ev.kind == "Hit" and ev.passive and ev.source == e.id then
					returns += 1
				end
			end
			assert(missed > 0 and returns == 10 and v.rings == 0, "footwork/return " .. missed .. "/" .. returns)
			h.cooldown = 1000
			advance(b, 120)
			assert(v.rings == 10, "rings recharge")
		elseif i == 3 then
			h.ranged = true
			h.cooldown = 0
			advance(b, 160)
			assert(v.resistance == "Attack", "first window")
			h.cooldown = 1000
			sim.fillEnergy(b)
			assert(sim.requestUltimate(b, h.id), "ult request")
			advance(b, 190)
			assert(v.resistance == "Ultimate", "second window " .. v.resistance)
		elseif i == 4 then
			local hp = e.hp
			assert(v.sleeping, "Odinsleep")
			h.cooldown = 0
			h.ranged = true
			e.cooldown = 0
			advance(b, 79)
			assert(e.hp == hp + 3 * math.round(e.maxHp * 0.025) and v.sleeping and e.attacks == 0, "sleep")
			h.cooldown = 1000
			advance(b, 1)
			assert(not v.sleeping and e.hp == hp + 4 * math.round(e.maxHp * 0.025) and e.statuses.Might, "wake")
		elseif i == 5 then
			assert(#b.fighters == 7 and b.fighters[6].maxHp == math.round(e.maxHp * 0.1), "clones")
			assert(sim.applyStatus(b, b.fighters[6].id, "Stun", 2), "stunnable")
			e.hp = 1
			h.ranged = true
			h.cooldown = 0
			sim.applyStatus(b, e.id, "Taunt", 2)
			advance(b, 1)
			assert(b.phase == "Over" and b.fighters[6].alive, "clone victory")
			continue
		elseif i == 6 then
			assert(v.evolution == 5 and e.statuses.Shield.value == math.round(e.maxHp * 0.1), "perfect form")
		end
		b.elapsed = 74.99
		advance(b, 1)
		assert(v.fury == 1 and e.rushSpeed == 1.25, "fury")
		b.elapsed = 84.99
		advance(b, 1)
		assert(v.fury == 2 and math.abs(e.rushDamage - 1.75 * (if i == 6 then 1.4 else 1)) < 0.001, "fury step")
	end
end
testSpecials()
testTwists()
local function testTraits()
	local a, d = fight(1, 1, 1, true)
	d.cooldown = 0
	d.attackInterval = 0.1
	advance(a, 100)
	assert(a.fighters[1].statuses.Burn, "Dread Flame")
	local b, c = fight(3, 1, 4, true)
	c.cooldown = 0
	advance(b, 1)
	assert(b.fighters[4].hp < 1000000 and b.fighters[1].hp == 1000000, "back")
	sim.applyStatus(b, 1, "Taunt", 4)
	c.cooldown = 0
	advance(b, 1)
	assert(b.fighters[1].hp < 1000000, "Taunt")
	local o, odin = fight(4, 1, 4, true)
	odin.attacks = 3
	odin.cooldown = 0
	sim.applyStatus(o, odin.id, "Blind", 6, 1)
	for i = 1, 4 do
		o.fighters[i].dodge = 1
	end
	advance(o, 23)
	assert(o.fighters[1].hp < 1000000 and o.fighters[2].hp < 1000000 and o.fighters[3].hp == 1000000, "pierce")
	local w, m = fight(5, 1, 1, true)
	sim.applyStatus(w, 1, "Haste", 4)
	sim.applyStatus(w, 1, "Guard", 4)
	m.attacks = 2
	m.cooldown = 0
	advance(w, 1)
	assert(w.fighters[1].statuses.Haste and not w.fighters[1].statuses.Guard and m.statuses.Might, "theft")
	local z, g = fight(6, 1, 1, true)
	advance(z, 239)
	assert(g.originFight.view.evolution == 0, "early evolution")
	advance(z, 1)
	assert(g.originFight.view.evolution == 1 and g.rushDamage == 1.08, "first evolution")
	advance(z, 1000)
	assert(g.originFight.view.evolution == 5 and g.rushDamage == 1.4, "evolution cap")
end
testTraits()
local function testOtherModes()
	local team = { progress.battleMember(data, "Athena", 1) }
	local b = sim.new(team, Random.new(94), 1, true, nil, require(r.BossRush.BossRushRules).plan())
	b.unkillable = true
	local e = b.fighters[2]
	e.hp = math.floor(e.maxHp * 0.49)
	e.x = e.homeX
	e.action = "Home"
	e.specialTimer = 0
	local events = advance(b, 25)
	local found = false
	for _, ev in events do
		if ev.kind == "Ultimate" and ev.celestial then
			found = true
		end
	end
	assert(found and b.rush.celestial and not b.originBoss, "Celestial Rush changed")
	local rushPlan = require(r.BossRush.BossRushRules).plan()
	local dungeon = sim.new(team, Random.new(95), 1, true, nil, rushPlan)
	dungeon.unkillable = true
	for wave = 1, #rushPlan.rounds do
		assert(dungeon.wave == wave and not sim.bank(dungeon), "cash out during fight")
		assert(sim.clearEnemies(dungeon), "failed to clear boss")
		local outcome = sim.step(dungeon, 1 / 60)
		local death, win = false, false
		for _, event in outcome do
			if event.kind == "Death" then
				death = true
			elseif event.kind == "StageOver" then
				assert(death and event.won, "clear before final drop")
				win = true
			end
		end
		assert(death and win == (wave == #rushPlan.rounds), "boss event order")
		if not win then
			assert(sim.rushBreak(dungeon), "missing cash-out window")
			dungeon.phaseTimer = 0
			sim.step(dungeon, 1 / 60)
		end
	end
	assert(dungeon.phase == "Over" and not sim.bank(dungeon), "double cash-out")
	local infinite = sim.new(team, Random.new(2026), 1, false, nil, nil)
	advance(infinite, 30)
	assert(not infinite.originBoss and not infinite.rush and not infinite.plan, "Infinite inherited a stage")
	local story = sim.new(
		team,
		Random.new(13),
		1,
		true,
		nil,
		{ key = "test", difficulty = "Normal", rounds = { { "Teflan" } }, hpScale = 10, attackScale = 1 }
	)
	assert(sim.clearEnemies(story))
	advance(story, 1)
	assert(story.phase == "Over" and not story.originBoss and not story.rush, "stage did not end")
end
testOtherModes()
local wins, losses, casts, twists = 0, 0, 0, 0
for i, boss in defs.BOSSES do
	for _, tier in { 2, 1, 3 } do
		local b, enemy = fight(i, tier, 4, false)
		b.auto = true
		local outcome
		for _ = 1, 8000 do
			for _, ev in sim.step(b, 0.05) do
				if ev.kind == "Ultimate" and ev.id == enemy.id then
					casts += 1
				end
				if ev.kind == "StageOver" then
					outcome = ev.won
				end
			end
			if b.phase == "Over" then
				break
			end
		end
		assert(outcome ~= nil, boss.id .. " timed out")
		if outcome then
			wins += 1
		else
			losses += 1
		end
		if enemy.originFight.view.twisted then
			twists += 1
		end
	end
end
return { wins = wins, losses = losses, casts = casts, twists = twists }
