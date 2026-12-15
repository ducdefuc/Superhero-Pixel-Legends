-- RD5. Run on a Studio playtest server with synthetic saves and controlled fights.
-- Roll every item through a real raid win, then equip, upgrade and reforge it.
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local defs = require(r.Raids.RaidsDefinitions)
local config = require(r.Raids.RaidsConfig)
local sim = require(server.Battle.BattleSim)
local runner = require(server.Battle.PassiveRunner)
local gear = require(r.Gear.GearDefinitions)
local stats = require(r.Gear.GearStats)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local rewards = require(server.Raids.RaidsProgress)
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
		key = "RD5",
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
local function verifyDrops()
	local user = progress.template()
	progress.giveAllHeroes(user)
	user.gear = {}
	user.gearAutoSell = {}
	user.gems, user.ore = 1e8, 1e8
	local squad = { "Mpaku", "ArrowHero", "AgentHero", "NicholasFurios" }
	local seen = {}
	for _, boss in defs.BOSSES do
		local start = 0
		for _, rarity in config.RARITIES do
			local index = 0
			for _, item in boss.items do
				if item.rarity ~= rarity then
					continue
				end
				index += 1
				local n = 0
				local rng = {
					NextNumber = function()
						n += 1
						return if n == 1 then start + config.ODDS[1][rarity] / 2 else 1
					end,
					NextInteger = function()
						return index
					end,
				}
				local id = item.id
				assert(not seen[id] and sprites.gear[id], id .. " icon or duplicate")
				seen[id] = true
				local info = gear[id]
				assert(info.rarity == rarity and info.act == 0 and info.origin == nil, id .. " catalog")
				local run = assert(rewards.prepare(user, boss.id, "Normal", squad), "raid start")
				local loot = assert(rewards.finish(user, run, true, 40, 0, rng), "raid win")
				local piece = user.gear[#user.gear]
				assert(
					loot.drop and loot.drop.gearId == id and piece.gearId == id and piece.quality == 1,
					id .. " drop"
				)
				assert(armory.equip(user, piece.id, "ColdSoldier"), id .. " equip")
				local member = assert(progress.battleMember(user, "ColdSoldier", 1), "missing wearer")
				local worn = false
				for _, equipped in member.pieces do
					if equipped.gearId == id then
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
					if rarity == "Legendary" then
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

			if index > 0 then
				start += config.ODDS[1][rarity]
			end
		end
	end
	assert(details.pieces == 20 and details.casts == 34 and #user.raids.pending == 0, "catalog totals")
end
verifyDrops()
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

check("DeceptiveScepter", function(b, h, _, e, _, _, most)
	assert(runner.damageScale(b, h, e, false) == 1, "ordinary target")
	cast(b, h)
	assert(most.statuses.Confuse and most.statuses.Weaken and near(runner.damageScale(b, h, most, false), 1.3), "Kneel")
	e.statuses.Blind = {}
	assert(near(runner.damageScale(b, h, e, false), 1.3), "blind")
end)
check("DeceptiveDagger", function(b, h, _, e)
	for _ = 1, 2 do
		runner.tick(b, 4, {})
	end
	local _, crit = runner.beforeAttack(b, h, e)
	assert(crit and #h.passive.charges == 1, "one waiting crit")
	runner.afterAttack(b, h, e, true, true, {})
	local _, again = runner.beforeAttack(b, h, e)
	assert(e.statuses.Bleed and not again, "bleed and discharge")
end)
check("DeceptiveHelmet", function(b, h, _, e)
	for _ = 1, 60 do
		runner.beforeHit(b, h, e, false)
		runner.afterHit(b, h, e, {})
	end
	assert(e.statuses.Confuse, "enemy confused")
	cast(b, h)
	assert(h.statuses.Taunt and near(runner.dodge(b, h), 0.45), "taunt and dodge")
end)
check("DeceptiveCape", function(b, h)
	h.hp = math.floor(h.maxHp * 0.3)
	local hp = h.hp
	runner.hurt(b, h, {})
	assert(runner.hidden(b, h) and h.hp > hp, "hidden and healed")
	b.elapsed += 2
	runner.hurt(b, h, {})
	assert(not runner.hidden(b, h), "one exit per wave")
end)
check("DeceptiveCube", function(b, h, m, e)
	local hp = runner.wouldFall(b, m, {}, e.id)
	assert(hp == math.round(m.maxHp * 0.3) and e.statuses.Confuse, "save teammate and confuse source")
	assert(not runner.wouldFall(b, h, {}, e.id), "save used")
	assert(hits(cast(b, h)) == 4 and e.statuses.Blind, "rift")
	runner.waveStart(b, {})
	assert(runner.wouldFall(b, h, {}, e.id), "save restored next wave")
end)
check("MadRobotsShooter", function(b, h, _, e)
	runner.beforeAttack(b, h, e)
	runner.afterAttack(b, h, e, false, false, {})
	for _ = 1, 8 do
		attack(b, h, e)
	end
	assert(near(runner.speedScale(b, h), 1.45), "heat")
	attack(b, h, e)
	local events = {}
	h.cooldown = 0
	local attacks = h.attacks
	sim.step(b, 1 / rate)
	assert(h.attacks == attacks and h.action == "Home", "no swing while venting")
	runner.tick(b, 1.49 - 1 / rate, events)
	assert(runner.speedScale(b, h) == 0 and hits(events) == 0, "vent")
	runner.tick(b, 0.01, events)
	assert(hits(events) == 1 and runner.speedScale(b, h) == 1, "cool")
	e.statuses.Shield = { strength = 1e8, timer = 10 }
	assert(hits(cast(b, h)) == 4 and not e.statuses.Shield and e.statuses.ArmorBreak, "burn shields")
end)
check("MadRobotsSword", function(b, h, _, e)
	for i = 1, 4 do
		attack(b, h, e)
		assert((e.statuses.ArmorBreak ~= nil) == (i == 4), "cadence")
	end
end)
check("MadRobotsPlate", function(b, h, _, e)
	e.ranged = true
	assert(near(runner.damageScale(b, e, h, false), 0.78), "ranged")
	e.ranged = false
	assert(runner.damageScale(b, e, h, false) == 1, "melee")
	assert(hits(cast(b, h)) == 4 and h.statuses.Shield, "purge")
end)
check("MadRobotsHeart", function(b, h, m)
	assert(near(runner.energyScale(b, m), 1.05), "team energy")
	assert(hits(cast(b, h)) == 0 and h.statuses.Haste, "overload")
	local ev = {}
	runner.tick(b, 5.9, ev)
	assert(hits(ev) == 0, "early blast")
	runner.tick(b, 0.1, ev)
	assert(hits(ev) == 4, "overload blast")
end)
check("MadRobotsCrown", function(b, h, m, e, _, _, most)
	local ev = {}
	runner.tick(b, 8, ev)
	local marked = false
	for _, v in ev do
		if v.cue == "ThreatLock" and v.target == most.id then
			marked = true
		end
	end
	assert(marked and most.statuses.ArmorBreak and not e.statuses.ArmorBreak, "lock")
	m.statuses.Blind = { timer = 5, strength = 0.25 }
	m.statuses.Slow = { timer = 5, strength = 0.25 }
	cast(b, h)
	assert(m.statuses.Shield and h.statuses.Shield and not m.statuses.Blind and not m.statuses.Slow, "reboot")
end)
check("TitansDualsword", function(b, h, _, e)
	assert(near(runner.damageScale(b, h, e, false), 1.15), "above half")
	h.hp = h.maxHp * 0.5
	assert(runner.damageScale(b, h, e, false) == 1 and runner.damageScale(b, e, h, false) == 1, "half")
	h.hp -= 1
	assert(near(runner.damageScale(b, e, h, false), 0.85), "below half")
	assert(hits(cast(b, h)) == 8, "double cleave")
end)
check("TitansGauntlet", function(b, h, _, e, _, _, most)
	h.hp = math.floor(h.maxHp * 0.6)
	local hp = h.hp
	for i = 1, 28 do
		local n = hits(attack(b, h, e))
		assert(n == (if i == 4 or i == 8 or i == 28 then 1 else 0), "stone cadence " .. i)
		if i == 8 then
			assert(most.hp < most.maxHp, "space")
		end
		if i == 12 then
			assert(e.statuses.Blind, "reality")
		end
		if i == 16 then
			assert(h.hp > hp, "soul")
		end
		if i == 20 then
			assert(h.statuses.Haste, "time")
		end
		if i == 24 then
			assert(e.statuses.Seal, "mind")
		end
	end
	assert(hits(cast(b, h)) == 0, "early stones")
	local ev = {}
	runner.tick(b, 2, ev)
	assert(hits(ev) == 5, "stone burst")
end)
check("TitansPlate", function(b, h, _, e)
	for _, p in { 100, 97, 96, 64, 20, 5 } do
		h.hp = h.maxHp * p / 100
		assert(
			near(runner.damageScale(b, e, h, false), 1 - math.min(20, math.floor((100 - p) / 4)) * 0.01),
			"step " .. p
		)
	end
	assert(hits(cast(b, h)) == 4 and h.statuses.Taunt and e.statuses.Weaken, "challenge")
end)
check("TitansHelmet", function(b, h, m, e)
	assert(runner.damageScale(b, e, m, false) == 1 and near(runner.damageScale(b, e, m, true), 0.83), "specials only")
	h.hp, h.maxHp = 100, 1000
	m.hp, m.maxHp = 500, 1000
	cast(b, h)
	assert(h.hp == 200 and m.hp == 600 and h.statuses.Guard and not m.statuses.Guard, "balance")
end)
check("TitansGem", function(b, h, _, e)
	assert(hits(attack(b, h, e, true)) == 0, "first crit")
	attack(b, h, e)
	assert(hits(attack(b, h, e, true)) == 1 and e.statuses.ArmorBreak, "second crit")
	cast(b, h)
	assert(h.statuses.Might and h.statuses.Haste, "power")
end)
check("DemisesGlove", function(b, h, _, e, f, g, j)
	attack(b, h, e)
	assert(e.hp == e.maxHp and f.hp < f.maxHp, "nearest other")
	assert(hits(cast(b, h)) == 4, "dominion")
	f.alive, g.alive, j.alive = false, false, false
	local hp = e.hp
	attack(b, h, e)
	assert(e.hp < hp, "lone target")
end)
check("DemisesStaff", function(b, h, _, e, _, _, most)
	h.maxHp, h.hp = 1000, 115
	assert(near(runner.damageScale(b, h, e, false), 1.2), "damage")
	runner.beforeAttack(b, h, e)
	runner.afterAttack(b, h, e, false, false, {})
	assert(h.hp == 105, "hp cost")
	attack(b, h, e)
	attack(b, h, e)
	assert(h.hp == 100, "hp floor")
	assert(hits(cast(b, h)) == 0, "early pillar")
	local ev = {}
	most.hp = most.maxHp / 2
	local hp = most.hp
	runner.tick(b, 2, ev)
	assert(hits(ev) == 1 and most.hp < hp, "marked target")
end)
check("DemisesMask", function(b, h, m, e)
	e.specialTimer = 0
	local ev = {}
	for _ = 1, rate * 4 do
		ev = sim.step(b, 1 / rate)
		if e.statuses.ArmorBreak then
			break
		end
	end
	assert(e.statuses.ArmorBreak and e.hp < e.maxHp and hits(ev) == 3, "one retort for two hits")
	local a, c = h.energy, m.energy
	runner.enemySpecial(b, e, {})
	assert(h.energy == a + 2 and m.energy == c + 2, "team energy")
	b, h, m = battle("DemisesMask")
	assert(hits(cast(b, h)) == 4 and m.statuses.Might and h.statuses.Might, "unleashed")
end)
check("DemisesPlate", function(b, h, m, e)
	cast(b, h)
	assert(m.statuses.Shield and h.statuses.Reflect, "force field")
	for i = 1, 2 do
		h.alive, h.hp = false, 0
		runner.fell(b, h, e.id, {}, {})
		runner.tick(b, 2, {})
		assert(h.alive == (i == 1), "one doombot")
		if i == 1 then
			assert(math.abs(h.hp - h.maxHp / 2) <= 1, "half health")
		end
	end
end)
check("DemisesAmulet", function(b, h, _, _, _, _, most)
	cast(b, h)
	assert(most.statuses.Slow and most.statuses.ArmorBreak, "chains")
	assert(near(runner.damageScale(b, h, most, false), 1.18), "two debuffs")
	most.statuses.Weaken, most.statuses.Blind, most.statuses.Seal = {}, {}, {}
	assert(near(runner.damageScale(b, h, most, false), 1.36), "four debuff cap")
end)
assert(details.passives == 20, "passive coverage")
-- Give both sides enough HP to test full cooldowns against every boss.
local function verifyRaidCasts()
	local rules = require(r.Raids.RaidsRules)
	local dt = 1 / rate
	local items = 0
	local fights = 0
	local abilities = 0
	for _, group in defs.BOSSES do
		for _, piece in group.items do
			items += 1
			local equips = { { gearId = piece.id, quality = 1, level = 10 } }
			local team = {}
			for slot, id in { "Mpaku", "ColdSoldier", "ArrowHero", "NicholasFurios" } do
				team[slot] =
					{ id = id, slot = slot, level = 65, grade = 4, pieces = equips, gear = stats.bonus(equips, id) }
			end
			for j, boss in defs.BOSSES do
				local b = sim.new(team, Random.new(j * 100 + items), 1, true, nil, rules.plan(boss, 2))
				b.auto = true
				for _, fighter in b.fighters do
					fighter.maxHp *= if fighter.side == "Hero" then 15 else 3
					fighter.hp = fighter.maxHp
				end
				local finished, fired = false, false
				for _ = 1, 600 / dt do
					for _, v in sim.step(b, dt) do
						if v.kind == "GearAbility" and v.gearId == piece.id then
							fired = true
						end
						if v.kind == "StageOver" then
							finished = true
						end
					end
					if finished then
						break
					end
				end
				assert(finished, piece.id .. " on " .. boss.id)
				if gear[piece.id].ability then
					abilities += 1
					assert(fired, "No cast for " .. piece.id .. " on " .. boss.id)
				end
				fights += 1
				task.wait()
			end
		end
	end
	assert(fights == 80 and abilities == 68, "raid coverage")
	details.fights = fights
	details.raidCasts = abilities
end
verifyRaidCasts()
return details
