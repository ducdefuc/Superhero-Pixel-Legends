-- Run on the server in a Studio playtest. Synthetic saves only, no live players.
-- Run controlled mechanics separately from the seeded fights with normal passives.
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local defs = require(r.OriginBoss.OriginBossDefinitions)
local rules = require(r.OriginBoss.OriginBossRules)
local config = require(r.OriginBoss.OriginBossConfig)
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
	local now = os.time()
	local a = defs.BOSSES[1]
	local squad = progress.bestTeam(d, a.origin)
	local other = progress.bestTeam(d, "Skill")
	local main = table.concat(d.team, ",")
	local function prep(t, s)
		return awards.prepare(d, a.id, t, s)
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
		assert(not prep("Normal", bad), "Accepted invalid squad")
	end
	local owned = d.heroes[squad[1]]
	d.heroes[squad[1]] = nil
	assert(not prep("Normal", { squad[1] }), "Unowned")
	d.heroes[squad[1]] = owned
	assert(not prep("Hard", nil) and not prep("Nightmare", nil), "locked tiers")
	local loss = assert(prep("Normal", { squad[1] }))
	local rng = Random.new(234)
	local start = d.gems
	local result = awards.finish(d, loss, false, 20, 1, rng, now)
	assert(not result.paid and d.gems == start and result.winsLeft == 3, "defeat paid")
	for index, tier in config.TIERS do
		local run = assert(prep(tier.name, squad))
		local money, ore = d.gems, d.ore
		local res = awards.finish(d, run, true, 15, 0, rng, now)
		assert(res.first and res.winsLeft == 3 - index and res.firstGems == tier.first, "first win")
		assert(d.gems == money + tier.first + tier.gems + res.soldGems and d.ore == ore + tier.ore, "currency")
		assert(not awards.finish(d, run, true, 15, 0, rng, now), "double payment")
	end
	assert(d.originBoss.sigils.Mystic == 6 and table.concat(d.team, ",") == main, "wallet or main team")
	assert(not prep("Normal", nil) and not prep("Nightmare", nil), "shared win cap")
	assert(awards.prepare(d, "XuWenxu", "Normal", nil))
	assert(rules.winsLeft(d.originBoss, a.id, now + 86400) == 3, "UTC reset")
	d.originBoss.day -= 1
	local repeatRun = assert(prep("Normal", nil))
	local repeatWin = awards.finish(d, repeatRun, true, 16, 0, rng, now)
	assert(not repeatWin.first and repeatWin.firstGems == 0 and repeatWin.winsLeft == 2, "repeat first win")
	d.originBoss.squads.Mystic = { squad[1] }
	local view = progress.view(d)
	view.originBoss.squads.Mystic[1] = "changed"
	assert(
		d.originBoss.squads.Mystic[1] == squad[1] and #assert(prep("Normal", nil)).squad == 1,
		"saved squad isolation"
	)
	assert(not awards.craft(d, a.items[1], rng) and not awards.craft(d, "BaseballBat", rng), "invalid craft")
	for _, boss in defs.BOSSES do
		d.gear = {}
		d.originBoss.sigils[boss.origin] = 305
		for _, id in boss.items do
			local gear = assert(awards.craft(d, id, rng))
			assert(gear.gearId == id and d.gearLog[#d.gearLog].kind == "Craft", "craft log")
		end
		assert(d.originBoss.sigils[boss.origin] == 0, "origin wallet")
	end
	local bag = require(r.Gear.GearConfig).BAG
	d.gear = table.create(bag, d.gear[1])
	d.originBoss.sigils.Mystic = 200
	assert(not awards.craft(d, a.items[5], rng) and d.originBoss.sigils.Mystic == 200, "full inventory charged")
	local fixed = {
		NextNumber = function()
			return 0.001
		end,
		NextInteger = function(_, _lo, hi)
			return hi
		end,
	}
	local full = awards.finish(d, assert(prep("Normal", nil)), true, 1, 0, fixed, now)
	assert(full.drop.gearId == a.items[3] and full.soldGems > 0 and not full.autoSold, "full bag fallback")
	d.gear = {}
	local gear = require(r.Gear.GearStats)
	d.gearAutoSell = { "Legendary/" .. gear.grade(0.001) }
	local auto = awards.finish(d, assert(prep("Normal", nil)), true, 1, 0, fixed, now)
	assert(auto.autoSold and auto.soldGems > 0 and #d.gear == 0, "auto sell")
	assert(rules.rollDrop(a, 3, fixed) == a.items[5] and rules.rollDrop(a, 2, fixed) == a.items[4], "tier drop odds")
end
testEconomy()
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
					assert(s.Seal and h.energy == 0, "Seal before hit")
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
