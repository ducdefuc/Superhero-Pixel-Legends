-- W6. Run on a Studio playtest server. Uses only synthetic saves and controlled fights.
-- Every bag entry goes through the real drop, equip, upgrade and reforge paths.
-- For each ability check both manual activation at S and automatic activation at D.
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local defs = require(r.WorldBoss.WorldBossDefinitions)
local config = require(r.WorldBoss.WorldBossConfig)
local sim = require(server.Battle.BattleSim)
local runner = require(server.Battle.PassiveRunner)
local gear = require(r.Gear.GearDefinitions)
local stats = require(r.Gear.GearStats)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local rewards = require(server.WorldBoss.WorldBossProgress)
local rate = require(r.Battle.BattleConfig).TICK_RATE
local function battle(id, q)
	local p = { { gearId = id, quality = q or 1 } }
	local team = {
		{ id = "ColdSoldier", slot = 1, level = 80, grade = 0, pieces = p },
		{
			id = "Magika",
			slot = 2,
			level = 80,
			grade = 0,
		},
	}
	local b = sim.new(team, Random.new(771), 1, false, nil, {
		key = "W6",
		difficulty = "Normal",
		rounds = { { "Teflan", "Teflan", "Teflan", "Teflan" } },
		hpScale = 1000,
		attackScale = 1,
	})
	b.auto = false
	for i, f in b.fighters do
		f.action = "Home"
		f.x = f.homeX
		f.cooldown = 1000
		f.specialTimer = 1000
		f.energy = 0
		f.dodge = 0
		if i > 2 then
			f.maxHp = 1e7 + i * 1e5
			f.hp = f.maxHp
			f.x = 55 + (i - 3) * 6
		end
	end
	return b, table.unpack(b.fighters)
end
local function attack(b, h, e, crit)
	local ev = {}
	runner.beforeAttack(b, h, e)
	runner.afterAttack(b, h, e, crit == true, true, ev)
	return ev
end
local function cast(b, h, auto)
	local a = assert(h.abilities[1], "missing gear ability")
	assert(not sim.requestAbility(b, h.id, a.slot), "early cast")
	a.timer = 0
	b.auto = auto == true
	if not auto then
		assert(sim.requestAbility(b, h.id, a.slot), "manual request")
	end
	local ev = sim.step(b, 1 / rate)
	local found = 0
	for _, x in ev do
		if x.kind == "GearAbility" and x.gearId == a.gearId then
			found += 1
		end
	end
	assert(found == 1 and a.timer == a.cooldown, "failed to cast " .. a.gearId)
	return ev
end
local forge = require(server.Gear.Forge)
local sprites = require(r.Sprites.SpriteSheets)
local details = { pieces = 0, casts = 0, passives = 0 }
local function verifyBags()
	local user = progress.template()
	progress.giveAllHeroes(user)
	user.gear = {}
	user.gearAutoSell = {}
	user.gems, user.ore = 1e8, 1e8
	local seen = {}
	for _, boss in defs.BOSSES do
		user.worldBoss.bags[boss.bag] = 6
		local start = 0
		for _, odds in config.PIECE_ODDS do
			local list = boss.pieces[odds.rarity]
			for index, id in list do
				local n = 0
				local rng = {
					NextNumber = function()
						n += 1
						return if n == 1 then start + odds.chance / 2 else 1
					end,
					NextInteger = function()
						return index
					end,
				}
				assert(not seen[id] and sprites.gear[id], id .. " icon or duplicate")
				seen[id] = true
				local info = gear[id]
				assert(info.rarity == odds.rarity and info.act == 0 and info.origin == nil, id .. " catalog")
				local loot = assert(rewards.open(user, boss.bag, 1, rng))
				local piece = user.gear[#user.gear]
				assert(loot.opened == 1 and piece.gearId == id and piece.quality == 1, id .. " drop")
				assert(armory.equip(user, piece.id, "ColdSoldier"), id .. " equip")
				local member = assert(progress.battleMember(user, "ColdSoldier", 1), "missing wearer")
				local worn = false
				for _, item in member.pieces do
					if item.gearId == id then
						worn = true
					end
				end
				assert(worn and info.passive, id .. " passive")
				assert(forge.powerUp(user, piece.id) == 1, id .. " upgrade")
				assert(forge.reforge(user, piece.id, Random.new(10)), id .. " reforge")
				assert(forge.choose(user, false), id .. " reforge choice")
				for _, quality in { 0, 1 } do
					local name, text = stats.describePassive(id, quality)
					assert(name and text and #text > 0 and not string.find(text, "nil"), id .. " passive text")
					local ability, description, cd = stats.describeAbility(id, quality)
					if odds.rarity == "Legendary" then
						assert(not ability and not info.ability, id .. " Legendary ability")
					else
						assert(
							ability
								and description
								and #description > 0
								and not string.find(description, "nil")
								and cd == info.ability.cooldown,
							id .. " ability text"
						)
						local b, h = battle(id, quality)
						cast(b, h, quality == 0)
						details.casts += 1
					end
				end
				details.pieces += 1
			end
			start += odds.chance
		end
		assert(not user.worldBoss.bags[boss.bag], "unopened bags")
	end
	assert(details.pieces == 18 and details.casts == 24, "catalog totals")
end
verifyBags()
local function hits(events)
	local amount = 0
	for _, ev in events do
		if ev.kind == "Hit" then
			amount += 1
		end
	end
	return amount
end
local function near(a, b)
	return math.abs(a - b) < 0.00001
end
local function check(id, fn)
	local ok, reason = pcall(fn, battle(id))
	assert(ok, id .. " " .. tostring(reason))
	details.passives += 1
end

check("WorldDevourersScepter", function(b, h, _, e)
	for i = 1, 4 do
		assert(hits(attack(b, h, e)) == (if i == 4 then 1 else 0), "bite cadence")
	end
	assert(h.energy == 3, "bite energy")
end)
check("PlanetbreakerGauntlet", function(b, h, _, e)
	assert(near(runner.damageScale(b, h, e, false), 1.15), "bonus against larger enemy")
	e.maxHp = h.maxHp
	assert(runner.damageScale(b, h, e, false) == 1, "equal HP threshold")
end)
check("DevourersHelmet", function(b, h, a, e)
	for i = 1, 6 do
		runner.beforeHit(b, h, e)
		runner.afterHit(b, h, e, {})
		assert((e.statuses.Weaken ~= nil) == (i == 6), "sixth hit weakens")
	end
	assert(h.energy == 9 and hits(cast(b, h)) == 4 and a.energy == 6 and h.energy == 15, "hit and feast energy")
end)
check("CosmicTitanChestplate", function(b, h, _, e)
	h.hp = h.maxHp / 2
	assert(hits(attack(b, h, e)) == 0, "growth at half health")
	h.hp -= 1
	assert(near(runner.damageScale(b, e, h, false), 0.85) and hits(attack(b, h, e)) == 3, "growth under half health")
	cast(b, h)
	assert(
		h.titan and h.statuses.Guard and h.statuses.Taunt and hits(attack(b, h, e)) == 6,
		"splash stacks with growth"
	)
	assert(sim.snapshot(b).fighters[1].titanScale > 1, "titan snapshot")
	h.hp = h.maxHp
	assert(hits(attack(b, h, e)) == 3, "healthy titan splash")
	for _ = 1, 5 * rate - 1 do
		sim.step(b, 1 / rate)
	end
	assert(h.titan, "titan expired early")
	local events = sim.step(b, 1 / rate)
	local shrank = false
	for _, ev in events do
		if ev.kind == "Grow" and ev.scale == 1 then
			shrank = true
		end
	end
	assert(shrank and not h.titan and hits(attack(b, h, e)) == 0, "titan did not expire")
	local weak, w = battle("CosmicTitanChestplate", 0)
	cast(weak, w)
	assert(w.titan.power == 0.2 and w.titan.timer == 5, "grade affects power only")
end)
check("WorldHeartPendant", function(b, h, a)
	a.hp = 1
	h.hp = 1
	runner.ultimate(b, a, {})
	assert(a.hp == 1 + math.round(a.maxHp * 0.02) and h.hp == 1 + math.round(h.maxHp * 0.02), "ultimate team heal")
	h.hp = h.maxHp
	cast(b, h)
	assert(a.energy == 15 and h.energy == 0 and a.statuses.Shield and h.statuses.Regen, "living world target")
end)
check("PowerCosmicRing", function(b, h, a, e)
	runner.ultimate(b, h, {})
	assert(a.energy == 6 and h.energy == 0, "other heroes receive energy")
	for _ = 1, 3 do
		assert(near(runner.beforeAttack(b, h, e), 1.6), "three empowered attacks")
	end
	assert(hits(cast(b, h)) == 4 and h.statuses.Might and h.energy == 20, "cosmic energy and might")
end)
check("InfinityEdge", function(b, h, _, e, f)
	for _ = 1, 3 do
		assert(hits(attack(b, h, e)) == 0, "premature burst")
	end
	attack(b, h, f)
	assert(e.gearStars == 3 and f.gearStars == 1 and sim.snapshot(b).fighters[3].gearStars == 3, "independent marks")
	assert(hits(attack(b, h, e)) == 1 and e.gearStars == 0 and f.gearStars == 1, "fourth star burst")
	local weak = stats.passive("InfinityEdge", 0).blocks[1].effects[1]
	assert(weak.power == 0.5 and weak.count == 4, "grade preserves burst count")
end)
check("CelestialScepter", function(b, h, _, e)
	assert(hits(attack(b, h, e)) == 0, "comet before ultimate")
	runner.ultimate(b, h, {})
	assert(hits(attack(b, h, e)) == 1, "comet after ultimate")
	runner.tick(b, 6.1, {})
	assert(hits(attack(b, h, e)) == 0, "comet after expiration")
end)
check("EternalGalaxyArmor", function(b, h, a, e, _second, _third, last)
	local ev = {}
	runner.dodged(b, h, e, ev)
	assert(hits(ev) == 1 and h.energy == 3 and a.energy == 3, "dodge retaliation")
	assert(hits(cast(b, h)) == 5 and last.statuses.ArmorBreak and not e.statuses.ArmorBreak, "black hole focus")
end)
check("CrownOfTheCosmos", function(b, h, a, e)
	assert(near(runner.damageScale(b, a, e, true), 1.04) and runner.damageScale(b, a, e, false) == 1, "ultimate aura")
	assert(hits(cast(b, h)) == 4 and e.statuses.Blind, "starfall blind")
	h.alive = false
	assert(runner.damageScale(b, a, e, true) == 1, "aura ended on death")
end)
check("OrbOfEternity", function(b, h, a, e)
	for i = 1, 7 do
		runner.tick(b, 10, {})
		local expected = 1 + math.min(i, 6) * 0.03
		assert(
			near(runner.energyScale(b, h), expected) and near(runner.damageScale(b, h, e, false), expected),
			"ten second stacks"
		)
	end
	runner.waveStart(b, {})
	assert(near(runner.energyScale(b, h), 1.18), "energy stack persistence")
	cast(b, h)
	assert(a.energy == 15 and a.statuses.Haste and h.statuses.Haste, "haste and energy")
end)
check("PendantOfTheInfinite", function(b, h, _, e)
	assert(hits(attack(b, h, e, false)) == 0 and hits(attack(b, h, e, true)) == 1, "critical proc")
	assert(hits(cast(b, h)) == 4 and e.statuses.ArmorBreak, "supernova break")
end)
check("GenesisBlade", function(b, h, _, e, f)
	for _ = 1, 7 do
		attack(b, h, e)
	end
	assert(near(runner.damageScale(b, h, e, false), 1.2), "target stack cap")
	attack(b, h, f)
	assert(
		near(runner.damageScale(b, h, f, false), 1.04) and runner.damageScale(b, h, e, false) == 1,
		"target swap reset"
	)
end)
check("StaffOfCreation", function(b, h, _, e, f, g, last)
	local procs = 0
	for _ = 1, 60 do
		local count = hits(attack(b, h, e))
		assert(count == 0 or count == 2, "prism count")
		if count == 2 then
			procs += 1
		end
	end
	assert(procs > 0 and procs < 60 and f.hp < f.maxHp and g.hp < g.maxHp and last.hp == last.maxHp, "prism proximity")
end)
check("ArmorOfOmnipotence", function(b, h, _, e)
	assert(hits(cast(b, h)) == 4 and h.statuses.Taunt and e.statuses.ArmorBreak, "pillars taunt")
	for i = 1, 2 do
		h.hp = 0
		h.alive = false
		runner.fell(b, h, e.id, {}, {})
		runner.tick(b, 2.9, {})
		assert(not h.alive, "revived too early")
		runner.tick(b, 0.1, {})
		assert(h.alive == (i == 1), "revive limit")
		if i == 1 then
			assert(h.hp == math.round(h.maxHp * 0.3), "revive health")
		end
	end
	assert(stats.passive("ArmorOfOmnipotence", 0).blocks[2].effects[1].share == 0.15, "revive grade")
end)
check("CrownOfEternity", function(b, h, a, e, _second, _third, last)
	assert(h.statuses.Might and a.statuses.Might, "wave might")
	assert(
		hits(cast(b, h)) == 1 and last.statuses.Weaken and not e.statuses.Weaken and a.energy == 4,
		"judgement focus"
	)
end)
check("HeartOfCreation", function(b, h, a, e)
	a.hp = 1
	runner.tick(b, 1, {})
	assert(a.hp == 1 + math.round(a.maxHp * 0.005), "regeneration tick")
	local before = a.hp
	cast(b, h)
	assert(
		a.hp == before + math.round(a.maxHp * 0.1) and a.statuses.Might and e.statuses.Blind,
		"creation heal and blind"
	)
end)
check("RingOfAbsoluteInfinity", function(b, h, a, e)
	runner.tick(b, 12, {})
	assert(near(runner.damageScale(b, h, e, false), 1.35), "untouched cap")
	runner.beforeHit(b, h, e)
	runner.afterHit(b, h, e, {})
	assert(
		runner.damageScale(b, h, e, false) == 1 and hits(cast(b, h)) == 4 and a.energy == 6,
		"untouched reset and energy"
	)
end)
assert(details.passives == 18, "passive totals")
return details
