-- The Silent King's Bag's seven pieces (docs/GUILDS.md, "The bag"; docs/GEAR_PLAN.md, "Guilds"). Run on a Studio
-- playtest server (execute_luau, Server) with controlled fights, as tools/gear/verify_act3.luau: the wearer's own
-- passive is taken off for the run, enemies stand still, and each piece's passive is set off on purpose and checked
-- against the numbers in its text. Then every Mythic and Secret ability is cast. Returns what failed, and every text
-- as the menus show it.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local Definitions = require(f.Gear.GearDefinitions)
local GearStats = require(f.Gear.GearStats)
local Heroes = require(f.Heroes.HeroDefinitions)
local SpriteSheets = require(f.Sprites.SpriteSheets)
local Sources = require(f.Gear.GearSources)
local Upgrade = require(f.Gear.GearUpgrade)
local GuildConfig = require(f.Guild.GuildConfig)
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

-- The catalog: what the owner asked for (2026-12-30), each with its picture, texts and where it comes from.
local pieces: { [string]: boolean } = {}
local shape = {}
for _, bag in GuildConfig.BAGS do
	for _, drop in bag.drops do
		local id = drop.gear
		if id == nil then
			continue
		end
		local gear = Definitions[id]
		pieces[id] = true
		local kind = `{gear.rarity} {gear.slot}`
		shape[kind] = (shape[kind] or 0) + 1
		expect(SpriteSheets.gear[id] ~= nil, `{id} has no picture`)
		local strong = gear.rarity ~= "Legendary"
		expect((gear.ability ~= nil) == strong, `{id}'s ability doesn't fit its rarity`)
		local passiveName, passiveText = GearStats.describePassive(id, 1)
		local line = `{gear.name} ({gear.rarity} {gear.slot}): {passiveName}. {passiveText}`
		local abilityName, abilityText, cooldown = GearStats.describeAbility(id, 1)
		if abilityName then
			line ..= ` || {abilityName} ({cooldown}s): {abilityText}`
		end
		expect(passiveText and not string.find(line, "nil"), `{id}'s text: {line}`)
		local _, weaker = GearStats.describePassive(id, 0)
		expect(weaker ~= passiveText, `{id} is as strong at grade F`)
		table.insert(texts, line)
		local source = Sources.of(id)
		expect(source ~= nil and source.mode == "GUILD", `{id} has no source`)
		expect(Upgrade.craftCost(id) == nil, `{id} can be crafted`)
	end
end
for _, slot in { "Weapon", "Armor", "Accessory" } do
	expect(shape[`Mythic {slot}`] == 1, `Mythic {slot}s: {shape[`Mythic {slot}`]}`)
	expect(shape[`Legendary {slot}`] == 1, `Legendary {slot}s: {shape[`Legendary {slot}`]}`)
end
expect(shape["Secret Weapon"] == 1, "the Secret weapon")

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
			key = "SILENT",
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
-- One hit of the enemy on the hero: what it's multiplied by, and what happened.
local function hit(b: any, hero: any, enemy: any, special: boolean?): (number, { any })
	local events = {}
	local scale = runner.beforeHit(b, hero, enemy, special)
	runner.afterHit(b, hero, enemy, events)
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
-- The enemy falls by the hero's hand.
local function kill(b: any, hero: any, enemy: any): { any }
	local events = {}
	enemy.alive, enemy.hp = false, 0
	runner.fell(b, enemy, hero.id, {}, events)
	return events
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

check("KingsTuningFork", function(b, h, _, e, g, i)
	local _, events = attack(b, h, e)
	struck(events, h, 0.8, {})
	_, events = attack(b, h, e, true)
	struck(events, h, 0.8, { g, i })
end)
check("SoundproofPlate", function(b, h, m, e)
	near(runner.damageScale(b, e, h, false), 1, "an ordinary hit")
	near(runner.damageScale(b, e, h, true), 0.74, "a special's")
	near(runner.damageScale(b, e, m, true), 1, "a special's on the ally")
end)
check("RoyalEarpiece", function(b, h, m)
	runner.ultimate(b, h, {})
	near(h.energy, 0, "its energy after its own ultimate")
	runner.ultimate(b, m, {})
	near(h.energy, 5.5, "after the ally's")
	near(m.energy, 0, "the ally's own")
end)
check("Shoutbreaker", function(b, h, _, e)
	-- (One with a special, every 8 s.)
	local cooldown = 8
	e.defId = "ArmsDealer"
	local went, tries = 0, 4000
	for _ = 1, tries do
		e.specialTimer = 2
		local _, events = attack(b, h, e)
		local strikes = 0
		for _, event in events do
			if event.kind == "Hit" and event.source == h.id then
				strikes += 1
			end
		end
		near(e.specialTimer, if strikes == 1 then 3.2 else 2, "its special's wait")
		went += strikes
	end
	assert(math.abs(went / tries - 0.25) < 0.035, `it went off {went / tries * 100}% of the time`)
	-- Never more than one whole cooldown away.
	for _ = 1, 60 do
		e.specialTimer = cooldown - 0.1
		attack(b, h, e)
		assert(e.specialTimer <= cooldown + 1e-6, `its special waits {e.specialTimer}`)
	end
end)
check("VowOfSilence", function(b, h, m, e)
	runner.enemySpecial(b, e, {})
	for _, hero in { h, m } do
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.055))
	end
end)
check("TheUnspoken", function(b, h, _, e)
	tick(b, 5.9)
	near((attack(b, h, e)), 1, "before 6 s")
	tick(b, 0.2)
	near((attack(b, h, e)), 2.7, "after them")
	near((attack(b, h, e)), 1, "the next one")
end)
check("TheLastWord", function(b, h, m, e, g)
	local events = {}
	e.hp = e.maxHp * 0.081
	assert(not runner.executes(h, e, events), "above 8%")
	e.hp = e.maxHp * 0.079
	assert(not runner.executes(m, e, events), "the ally did it too")
	assert(runner.executes(h, e, events), "below 8%")
	local said = false
	for _, event in events do
		for _, value in event do
			said = said or value == "End of Discussion" or value == "END OF DISCUSSION"
		end
	end
	assert(said, "it doesn't say its name")
	kill(b, m, g)
	near(h.energy, 0, "after the ally's kill")
	kill(b, h, e)
	near(h.energy, 2, "its energy")
	near(m.energy, 2, "the ally's energy")
end)

-- The abilities, cast through the battle as the AUTO button does.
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

cast("Shoutbreaker", function(events, h, _, enemies)
	struck(events, h, 1.5, enemies)
	all(enemies, "Stun", 0.5)
end)
cast("VowOfSilence", function(events, h, _, enemies)
	struck(events, h, 1, {})
	all(enemies, "Seal", 4)
	all(enemies, "Weaken", 4, 0.2)
end)
cast("TheUnspoken", function(events, h, _, enemies)
	local hits = strikesOf(events, h)
	assert(#hits == 5, `{#hits} strikes`)
	for n = 1, 4 do
		assert(
			math.abs(hits[n].damage / h.attack / 1.8 - 1) < Config.DAMAGE_SPREAD + 0.03,
			`{hits[n].damage / h.attack}`
		)
	end
	assert(hits[5].target == enemies[4].id, "the last missed the one with the most HP")
	assert(math.abs(hits[5].damage / h.attack / 3.6 - 1) < Config.DAMAGE_SPREAD + 0.03, `{hits[5].damage / h.attack}`)
end)
cast("TheLastWord", function(events, h, _, enemies)
	struck(events, h, 2.6, enemies)
	all(enemies, "Seal", 3)
end)

for _, id in { WEARER, ALLY } do
	(Heroes[id] :: any).passive = own[id]
end
local count = 0
for _ in checked do
	count += 1
end
for id in pieces do
	expect(checked[id], `{id} has no check`)
	expect(Definitions[id].ability == nil or checked[`{id}'s ability`], `{id}'s ability has no check`)
end
expect(count == 11, `{count} checks, not 11`)

return `{count} checks, {#failed} failed\n{table.concat(failed, "\n")}\n\n{table.concat(texts, "\n")}`
