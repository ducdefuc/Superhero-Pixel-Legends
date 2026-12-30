-- The secret boss's eight pieces (docs/GEAR_PLAN.md, "Secret boss"): the catalog, each passive set off on purpose
-- and checked against the numbers in its text, and each ability cast. Run in Studio's Edit view or on a playtest
-- server with controlled fights, as tools/gear/verify_act3.luau. Returns what failed, and every text as the menus
-- show it.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local Definitions = require(f.Gear.GearDefinitions)
local GearStats = require(f.Gear.GearStats)
local Heroes = require(f.Heroes.HeroDefinitions)
local SecretBoss = require(f.SecretBoss.SecretBoss)
local SpriteSheets = require(f.Sprites.SpriteSheets)
local Sources = require(f.Gear.GearSources)
local Upgrade = require(f.Gear.GearUpgrade)
local Config = require(f.Battle.BattleConfig)
local sim = require(server.Battle.BattleSim)
local runner = require(server.Battle.PassiveRunner)
local RATE = Config.TICK_RATE

local failed, texts = {}, {}
local function expect(ok: any, what: string)
	if not ok then
		table.insert(failed, what)
	end
end

for _, item in SecretBoss.BOSS.items do
	local id = item.id
	local gear = Definitions[id]
	expect(gear.rarity == item.rarity and gear.act == 0, `{id}'s rarity`)
	expect(SpriteSheets.gear[id] ~= nil, `{id} has no picture`)
	expect((gear.ability ~= nil) == (gear.rarity ~= "Legendary"), `{id}'s ability doesn't fit its rarity`)
	local passiveName, passiveText = GearStats.describePassive(id, 1)
	local line = `{gear.name} ({gear.rarity} {gear.slot}): {passiveName}. {passiveText}`
	local abilityName, abilityText, cooldown = GearStats.describeAbility(id, 1)
	if abilityName then
		line ..= ` || {abilityName} ({cooldown}s): {abilityText}`
	end
	expect(passiveText and not string.find(line, "nil"), `{id}'s text: {line}`)
	table.insert(texts, line)
	local source = Sources.of(id)
	expect(source ~= nil and source.mode == "SECRET BOSS", `{id}'s source is {source and source.mode}`)
	expect(Upgrade.craftCost(id) == nil, `{id} can be crafted`)
end

-- The fight: the wearer, an ally, and four enemies in a row that can't fall by accident. The last
-- one has the most HP.
local WEARER, ALLY = "ColdSoldier", "Magika"
-- An ordinary enemy: a boss would resist the holds.
local ENEMY = "VibraniumSmuggler"
-- The energy the wearer and the ally had as the last fight began; the checks count from 0.
local startEnergy = { 0, 0 }
local function battle(id: string?): (any, any, any, any, any, any, any)
	local worn = if id then { { gearId = id, quality = 1 } } else nil
	local team = {
		{ id = WEARER, slot = 1, level = 80, grade = 0, pieces = worn },
		{ id = ALLY, slot = 2, level = 80, grade = 0 },
	}
	local b = sim.new(
		team :: any,
		Random.new(771),
		1,
		false,
		nil,
		{
			key = "DUNPHY",
			difficulty = "Normal",
			rounds = { { ENEMY, ENEMY, ENEMY, ENEMY } },
			hpScale = 1000,
			attackScale = 1,
		} :: any
	)
	b.auto = false
	for i, fighter in b.fighters do
		fighter.action = "Home"
		fighter.x = fighter.homeX
		fighter.cooldown = 1000
		fighter.specialTimer = 1000
		fighter.dodge = 0
		fighter.critChance = 0
		if i <= 2 then
			startEnergy[i] = fighter.energy
			fighter.energy = 0
		else
			fighter.maxHp = 1e7 + i * 1e5
			fighter.hp = fighter.maxHp
			fighter.x = 55 + (i - 3) * 6
			fighter.homeX = fighter.x
		end
	end
	return b, table.unpack(b.fighters)
end
-- One normal attack of the hero on the enemy: what its damage is multiplied by, and what happened.
local function attack(b: any, hero: any, enemy: any, crit: boolean?): (number, { any })
	local events = {}
	local scale = runner.beforeAttack(b, hero, enemy)
	runner.afterAttack(b, hero, enemy, crit == true, true, events)
	return scale, events
end
local function tick(b: any, seconds: number): { any }
	local events = {}
	for _ = 1, math.round(seconds * RATE) do
		runner.tick(b, 1 / RATE, events)
	end
	return events
end
local function near(got: number, want: number, what: string)
	if math.abs(got - want) > 1e-4 * math.max(1, math.abs(want)) then
		error(`{what} is {got}, not {want}`, 2)
	end
end
-- The strikes in `events` went to these enemies, in order, each for `power` times the hero's attack
-- (give or take the damage spread).
local function struck(events: { any }, hero: any, power: number, targets: { any }, scale: number?)
	local found = {}
	for _, event in events do
		if event.kind == "Hit" and event.source == hero.id then
			table.insert(found, event)
		end
	end
	if #found ~= #targets then
		error(`{#found} strikes, not {#targets}`, 2)
	end
	for index, event in found do
		local want = targets[index]
		if want ~= "any" and event.target ~= want.id then
			error(`strike {index} went to {event.target}, not {want.id}`, 2)
		end
		local share = event.damage / hero.attack / (scale or 1)
		if math.abs(share / power - 1) > Config.DAMAGE_SPREAD + 0.03 then
			error(string.format("strike %d is %.2f of attack, not %.2f", index, share, power), 2)
		end
	end
end
local function status(fighter: any, effect: string, seconds: number?, value: number?)
	local has = fighter.statuses[effect]
	if not has then
		error(`no {effect}`, 2)
	end
	if seconds then
		near(has.timer, seconds, `{effect}'s seconds`)
	end
	if value then
		near(has.value, value, `{effect}'s strength`)
	end
end

local checked: { [string]: boolean } = {}
local own: { [string]: any } = {}
for _, id in { WEARER, ALLY } do
	own[id] = Heroes[id].passive;
	(Heroes[id] :: any).passive = nil
end
local function check(id: string, run: (...any) -> ())
	checked[id] = true
	local ok, why = pcall(function()
		run(battle(id))
	end)
	expect(ok, `{id}: {why}`)
end

local function cast(id: string, run: (...any) -> ())
	checked[`{id}'s ability`] = true
	local ok, why = pcall(function()
		local b, h, m, e, g, i, most = battle(id)
		local ability = assert(h.abilities[1], "no ability")
		assert(ability.cooldown == (Definitions[id] :: any).ability.cooldown, "its cooldown")
		assert(not sim.requestAbility(b, h.id, ability.slot), "it's ready at the start")
		ability.timer = 0
		b.auto = true
		h.hp, m.hp = math.floor(h.maxHp / 2), math.floor(m.maxHp / 2)
		h.energy, m.energy = 0, 0
		local before = { h.hp, m.hp }
		local events = sim.step(b, 1 / RATE)
		local steps, fired = 0, false
		for _, event in events do
			if event.kind == "GearAbility" and event.gearId == id then
				fired = true
			elseif event.kind == "AbilityStep" then
				steps += 1
				assert(event.step == steps, "its steps are out of order")
			end
		end
		assert(fired, "it didn't fire")
		near(steps, #(Definitions[id] :: any).ability.effects, "steps")
		near(ability.timer, ability.cooldown, "the cooldown's timer")
		run(events, h, m, { e, g, i, most }, before, b)
	end)
	expect(ok, `{id}'s ability: {why}`)
end
local function strikesOf(events: { any }, hero: any): { any }
	local found = {}
	for _, event in events do
		if event.kind == "Hit" and event.source == hero.id then
			table.insert(found, event)
		end
	end
	return found
end
local function all(enemies: { any }, effect: string, seconds: number?, value: number?)
	for _, enemy in enemies do
		status(enemy, effect, seconds, value)
	end
end

check("Quackshot", function(b, h, _, e)
	for i = 1, 12 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.25, if i % 6 == 0 then table.create(6, "any") else {})
	end
end)
check("DownVest", function(b, h, _, e)
	near(runner.damageScale(b, e, h, false), 0.97, "what it takes")
	for _, effect in { "Slow", "Weaken", "Blind", "ArmorBreak" } do
		assert(runner.immune(h, effect :: any), `{effect} sticks`)
	end
	assert(not runner.immune(h, "Burn"), "Burn doesn't stick")
end)
check("PowerTie", function(b, h, m, e)
	runner.ultimate(b, m, {})
	near((attack(b, h, e)), 1, "an attack after the ally's ultimate")
	runner.ultimate(b, h, {})
	for i = 1, 4 do
		near((attack(b, h, e)), if i <= 3 then 1.8 else 1, `attack {i} after its ultimate`)
	end
end)
check("WebbedWarBoots", function(b, h, _, e)
	-- (The fights here set everybody's dodge to 0.)
	local fresh = sim.new(
		{ { id = WEARER, slot = 1, level = 80, grade = 0, pieces = { { gearId = "WebbedWarBoots", quality = 1 } } } } :: any,
		Random.new(1),
		1
	).fighters[1]
	local bare = sim.new({ { id = WEARER, slot = 1, level = 80, grade = 0 } } :: any, Random.new(1), 1).fighters[1]
	near(fresh.dodge - bare.dodge, 0.02, "the dodge it adds")
	local speed = runner.speedScale(b, h)
	runner.dodged(b, h, e, {})
	near(runner.speedScale(b, h) / speed, 1.2, "its speed after a dodge")
	tick(b, 4.1)
	near(runner.speedScale(b, h), speed, "its speed 4 s later")
end)
check("DecoyDuck", function(b, h)
	-- One at the start of the wave.
	local events = {}
	assert(runner.consumeAfterimage(h, events), "no decoy at the start")
	assert(events[1].kind == "Afterimage" and events[1].active == false, "nobody hears that it's gone")
	assert(not runner.consumeAfterimage(h, {}), "two decoys at once")
	local out = tick(b, 8.1)
	local put = nil
	for _, event in out do
		if event.kind == "Afterimage" and event.active then
			put = event
		end
	end
	assert(put and put.decoy == "DecoyDuck", "no new decoy after 8 s")
	tick(b, 8)
	assert(runner.consumeAfterimage(h, {}), "the new decoy takes no hit")
	assert(not runner.consumeAfterimage(h, {}), "decoys pile up")
end)
check("MallardPlate", function(b, h, m, e)
	assert(h.mirageGuard == nil, "it ducks at the start")
	runner.enemySpecial(b, e, {})
	assert(h.mirageGuard == h and m.mirageGuard == nil, "it doesn't duck for itself alone")
	near(runner.damageScale(b, e, h, false), 0.85, "what it takes after the special")
	tick(b, 4.1)
	near(runner.damageScale(b, e, h, false), 1, "what it takes 4 s later")
end)
check("NestEgg", function(b, h, m)
	h.hp, m.hp = math.floor(h.maxHp / 2), math.floor(m.maxHp / 2)
	local before = { h.hp, m.hp }
	tick(b, 9.8)
	near(m.hp, before[2], "the ally's HP before 10 s")
	tick(b, 0.3)
	near(h.hp - before[1], math.round(h.maxHp * 0.04), "its heal")
	near(m.hp - before[2], math.round(m.maxHp * 0.04), "the ally's heal")
	assert(m.energy >= 2.4 and h.energy >= 2.4, `{h.energy} and {m.energy} energy`)
end)
check("Quackmageddon", function(b, h, _, e)
	for i = 1, 4 do
		local _, events = attack(b, h, e)
		struck(events, h, 2, {})
		assert((#events > 0) == (i == 4), `attack {i} told {#events} things`)
	end
	struck(tick(b, 2.8), h, 2, {})
	struck(tick(b, 0.4), h, 2, { "any" })
end)

cast("WebbedWarBoots", function(events, h, _, enemies)
	struck(events, h, 1.7, enemies)
	all(enemies, "Stun", 0.4)
end)
cast("DecoyDuck", function(events, h, _, enemies, _, b)
	struck(events, h, 2.2, enemies)
	assert(runner.hidden(b, h), "it isn't hidden")
end)
cast("MallardPlate", function(events, h, m)
	struck(events, h, 1.4, table.create(4, "any"))
	status(h, "Guard", 4, 0.25)
	status(m, "Guard", 4, 0.25)
end)
cast("NestEgg", function(events, h, m)
	struck(events, h, 1, {})
	for _, hero in { h, m } do
		status(hero, "Might", 6, 0.2)
		assert(hero.statuses.Shield, "no Shield")
	end
end)
cast("Quackmageddon", function(events, h, _, enemies)
	local hits = strikesOf(events, h)
	assert(#hits == 5, `{#hits} strikes`)
	for index, one in hits do
		local power = if index == 5 then 5 else 4
		assert(
			math.abs(one.damage / h.attack / power - 1) < Config.DAMAGE_SPREAD + 0.03,
			`strike {index} did {one.damage / h.attack} of attack, not {power}`
		)
	end
	assert(hits[5].target == enemies[4].id, "the last one missed the one with the most HP")
	all(enemies, "Burn", 4, math.round(h.attack * 0.25))
end)

for _, id in { WEARER, ALLY } do
	(Heroes[id] :: any).passive = own[id]
end
for _, item in SecretBoss.BOSS.items do
	expect(checked[item.id], `{item.id} has no check`)
	expect(Definitions[item.id].ability == nil or checked[`{item.id}'s ability`], `{item.id}'s ability has no check`)
end

return `{#failed} failed\n{table.concat(failed, "\n")}\n\n{table.concat(texts, "\n")}`
