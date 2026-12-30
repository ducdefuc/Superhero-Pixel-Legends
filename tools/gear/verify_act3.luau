-- Act 3's gear, crafting materials and drops (docs/GEAR_PLAN.md, "Story Act 3"). Run on a Studio
-- playtest server (execute_luau, Server) with controlled fights, as tools/gear/verify_act2.luau: the
-- wearer's own passive is taken off for the run, enemies stand still, and each piece's passive is set off
-- on purpose and checked against the numbers in its text. Then every Mythic and Secret ability is cast.
-- Before that: each chapter's pieces (rarities, icons, material, where to get them) and act 3's own drop
-- table, with acts 1 and 2's unchanged. Returns what failed, and every text as the menus show it.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local Definitions = require(f.Gear.GearDefinitions)
local Materials = require(f.Gear.GearMaterials)
local GearStats = require(f.Gear.GearStats)
local Heroes = require(f.Heroes.HeroDefinitions)
local SpriteSheets = require(f.Sprites.SpriteSheets)
local UiIcons = require(f.UI.UiIcons)
local Rules = require(f.Story.StoryRules)
local StoryConfig = require(f.Story.StoryConfig)
local Stages = require(f.Story.StoryDefinitions)
local Sources = require(f.Gear.GearSources)
local Upgrade = require(f.Gear.GearUpgrade)
local Statuses = require(f.Battle.StatusEffects)
local Config = require(f.Battle.BattleConfig)
local sim = require(server.Battle.BattleSim)
local runner = require(server.Battle.PassiveRunner)
local Progress = require(server.Story.StoryProgress)
local RATE = Config.TICK_RATE

local failed, texts = {}, {}
local function expect(ok: any, what: string)
	if not ok then
		table.insert(failed, what)
	end
end

-- The catalog. The owner's shape (2026-12-29): 3 Epics, 2 Legendaries, 2 Mythics (one of them an armor)
-- and 1 Secret a chapter.
local WANT = { Epic = 3, Legendary = 2, Mythic = 2, Secret = 1 }
local pieces: { [string]: boolean } = {}
for chapter = 1, 10 do
	local ids = Rules.chapterGear(3, chapter)
	expect(#ids == 8, `chapter {chapter} has {#ids} pieces`)
	local count, slots, mythicArmor = {}, {}, 0
	for _, id in ids do
		local gear = Definitions[id]
		pieces[id] = true
		count[gear.rarity] = (count[gear.rarity] or 0) + 1
		slots[gear.slot] = (slots[gear.slot] or 0) + 1
		if gear.rarity == "Mythic" and gear.slot == "Armor" then
			mythicArmor += 1
		end
		expect(SpriteSheets.gear[id] ~= nil, `{id} has no picture`)
		local strong = gear.rarity == "Mythic" or gear.rarity == "Secret"
		expect((gear.ability ~= nil) == strong, `{id}'s ability doesn't fit its rarity`)
		local act, itsChapter = Materials.gearChapter(id)
		expect(act == 3 and itsChapter == chapter, `{id} is of {act}-{itsChapter}`)
		local passiveName, passiveText = GearStats.describePassive(id, 1)
		local line = `{chapter} {gear.name} ({gear.rarity} {gear.slot}): {passiveName}. {passiveText}`
		local abilityName, abilityText, cooldown = GearStats.describeAbility(id, 1)
		if abilityName then
			line ..= ` || {abilityName} ({cooldown}s): {abilityText}`
		end
		expect(passiveText and not string.find(line, "nil"), `{id}'s text: {line}`)
		-- A weaker grade shows and has weaker numbers.
		local _, weaker = GearStats.describePassive(id, 0)
		expect(
			weaker ~= passiveText or gear.passive.blocks[1].effects[1].kind == "Halve",
			`{id} is as strong at grade F`
		)
		table.insert(texts, line)
		-- Where to get it, and what crafts it: Epics and Legendaries only.
		local source = Sources.of(id)
		local bosses = source and string.find(source.how, "BOSSES", 1, true) ~= nil
		expect(source ~= nil and source.mode == "STORY", `{id} has no source`)
		if gear.rarity == "Secret" then
			expect(bosses and not string.find((source :: any).how, "GOONS", 1, true), `{id}: {(source :: any).how}`)
		end
		local cost = Upgrade.craftCost(id)
		expect((cost ~= nil) == not strong, `{id}'s craft cost is {cost}`)
	end
	for rarity, want in WANT do
		expect(count[rarity] == want, `chapter {chapter} has {count[rarity] or 0} {rarity} pieces`)
	end
	expect(mythicArmor == 1, `chapter {chapter} has {mythicArmor} Mythic armors`)
	expect(count.Rare == nil, `chapter {chapter} has a Rare`)
	expect(slots.Weapon and slots.Armor and slots.Accessory, `chapter {chapter} misses a slot`)
	local material = Materials.forChapter(3, chapter)
	expect(
		material ~= nil and material.act == 3 and UiIcons.Materials[material.id] ~= nil,
		`chapter {chapter}'s material or its icon`
	)
end

-- The drops: act 3's own chances, no more than one piece, and what a roll really gives.
local TOUGH = "ConquerorBoss"
for _, difficulty in StoryConfig.DIFFICULTIES do
	for act = 1, 2 do
		expect(Rules.drops(act, difficulty) == StoryConfig.RULES[difficulty].drops, `act {act}'s drops changed`)
	end
	local table3 = Rules.drops(3, difficulty)
	expect(table3 ~= StoryConfig.RULES[difficulty].drops, `act 3 has no drops of its own on {difficulty}`)
	for rank, chances in table3 do
		local sum = 0
		for rarity, chance in chances do
			expect(WANT[rarity] ~= nil, `a {rank} drops a {rarity} on {difficulty}`)
			sum += chance
		end
		expect(sum > 0 and sum < 1, `a {rank}'s chances on {difficulty} add up to {sum}`)
		expect((chances.Secret ~= nil) == (rank == "Boss"), `a {rank}'s Secret chance on {difficulty}`)
	end
end
do
	local last = Stages.ACTS[3].chapters[1]
	local stage = last.stages[#last.stages]
	local boss = nil
	for _, id in Rules.enemiesIn(stage) do
		if Rules.enemyRank(id) == "Boss" then
			boss = id
		end
	end
	expect(boss ~= nil, "chapter 1 has no boss")
	-- (With 2x DROPS, so the rare ones show up sooner.)
	local rng, found, none = Random.new(33), {}, 0
	for n = 1, 20000 do
		local id = Progress.rollDrop(rng, `3-1-{#last.stages}`, boss :: any, "Nightmare", 2)
		if id then
			found[Definitions[id].rarity] = (found[Definitions[id].rarity] or 0) + 1
			expect(pieces[id], `{id} dropped in act 3`)
		else
			none += 1
		end
		if n % 5000 == 0 then
			task.wait()
		end
	end
	local want = Rules.drops(3, "Nightmare").Boss
	for rarity, chance in want do
		local share = (found[rarity] or 0) / 20000
		local spread = 4 * math.sqrt(chance * 2 / 20000)
		expect(
			math.abs(share - chance * 2) <= spread,
			`{rarity} dropped {share * 100}% of the time, not {chance * 200}%`
		)
	end
	expect(found.Rare == nil, "a Rare dropped in act 3")
	for _ = 1, 3000 do
		local id = Progress.rollDrop(rng, "1-1-1", "StreetPunk", "Normal", 1)
		if id then
			local act = Materials.gearChapter(id)
			expect(act == 1 and Definitions[id].rarity ~= "Secret", `{id} dropped in act 1`)
		end
	end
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
			key = "ACT3",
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
local function none(fighter: any, effect: string)
	if fighter.statuses[effect] then
		error(`it has {effect}`, 2)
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

-- Chapter 1.
check("BrotherhoodKnife", function(b, h, m, e)
	local busy, mine = 0, 0
	for _, x in { h.x, 60 } do
		h.x = x
		m.x = if x == 60 then 5 else 60
		local scale = runner.damageScale(b, h, e, false)
		if math.abs(scale - 1.11) < 1e-6 then
			busy += 1
		elseif math.abs(scale - 1) < 1e-6 then
			mine += 1
		end
	end
	assert(busy == 1 and mine == 1, `{busy} times with the bonus, {mine} without`)
end)
check("BrotherhoodVest", function(b, h, m, e)
	for i = 1, 8 do
		hit(b, h, e)
		near(m.energy, 1.5 * math.floor(i / 4), `the ally's energy after hit {i}`)
		near(h.energy, 1.5 * math.floor(i / 4), `its energy after hit {i}`)
	end
end)
check("PsionicCirclet", function(b, _, _, e, g)
	runner.enemySpecial(b, g, {})
	status(g, "Weaken", 2, 0.2)
	none(e, "Weaken")
end)
check("CrescentReaper", function(b, h, m, e, g, i, most)
	struck(kill(b, m, e), h, 1.5, {})
	struck(kill(b, h, g), h, 1.5, { i, most })
end)
check("HornguardCarapace", function(b, h, _, e, g)
	for i = 1, 6 do
		local _, events = hit(b, h, if i > 3 then g else e)
		struck(events, h, 0.9, if i == 3 then { e } elseif i == 6 then { g } else {})
	end
end)
check("MetamorphBlades", function(b, h, _, e)
	h.hp = math.floor(h.maxHp / 2)
	for i = 1, 6 do
		local before = h.hp
		near((attack(b, h, e)), if i % 2 == 1 then 1.45 else 1, `attack {i}`)
		near(h.hp - before, if i % 2 == 0 then math.round(h.maxHp * 0.009) else 0, `the heal of attack {i}`)
	end
end)
check("CrownOfEvolution", function(b, h, _, e)
	tick(b, 0.05)
	for turn = 1, 4 do
		local energy = h.energy
		tick(b, 5)
		near(runner.damageScale(b, h, e, false), if turn == 1 or turn == 4 then 1.25 else 1, `its damage, turn {turn}`)
		near(runner.damageScale(b, e, h, false), if turn == 2 then 0.88 else 1, `what it takes, turn {turn}`)
		near(h.energy - energy, if turn == 3 then 7 else 0, `its energy, turn {turn}`)
	end
end)
check("ShapeshiftersHide", function(b, h, _, e)
	for i = 1, 12 do
		none(e, "Confuse")
		near((hit(b, h, e)), if i % 6 == 0 then 0 else 1, `hit {i}`)
		if i % 6 == 0 then
			status(e, "Confuse", 3, 0.15)
			e.statuses.Confuse = nil
		end
	end
end)

-- Chapter 2.
check("HunterRifle", function(b, h, _, e, g)
	for i = 1, 7 do
		attack(b, h, e)
		near(runner.speedScale(b, h), 1 + 0.02 * math.min(i, 5), `after {i}`)
	end
	attack(b, h, g)
	near(runner.speedScale(b, h), 1.02, "on a new target")
end)
check("HunterPlating", function(b, h, _, e)
	for i = 1, 8 do
		hit(b, h, e)
		near(runner.damageScale(b, e, h, false), 1 - 0.01 * math.min(i, 6), `after {i}`)
	end
	runner.waveStart(b, {})
	near(runner.damageScale(b, e, h, false), 1, "next wave")
end)
check("HunterVisor", function(b, _, _, e, _, _, most)
	tick(b, 5.9)
	none(most, "ArmorBreak")
	tick(b, 0.2)
	status(most, "ArmorBreak", 2, 0.13)
	none(e, "ArmorBreak")
end)
check("HunterBeamCannon", function(b, h, _, _, g, i, most)
	for n = 1, 6 do
		local _, events = attack(b, h, g)
		struck(events, h, 0.37, if n % 3 == 0 then { i, most } else {})
	end
end)
check("PrimeHunterArmor", function(b, h, m, e)
	runner.enemySpecial(b, e, {})
	status(h, "Guard", 3, 0.14)
	none(m, "Guard")
end)
check("AdaptiveCore", function(b, h, m, e)
	for i = 1, 5 do
		runner.enemySpecial(b, e, {})
		near(runner.damageScale(b, h, e, false), 1 + 0.05 * math.min(i, 4), `after {i}`)
	end
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, e, false), 1.2, "next wave")
	near(runner.damageScale(b, m, e, false), 1, "the ally's")
end)
check("FinalDirective", function(b, h, _, e, g)
	near(runner.damageScale(b, h, e, false), 1, "at full HP")
	e.hp = e.maxHp * 0.39
	near(runner.damageScale(b, h, e, false), 1.4, "at 39% HP")
	kill(b, h, g)
	status(h, "Haste", 4, 0.2)
end)
check("OverseerWarplate", function(b, h, _, e, g)
	for i = 1, 6 do
		local scale, events = hit(b, h, if i > 3 then g else e)
		near(scale, if i % 3 == 0 then 0.5 else 1, `hit {i}`)
		struck(events, h, 0.6, if i == 3 then { e } elseif i == 6 then { g } else {})
	end
end)

-- Chapter 3.
check("PistonHammer", function(b, h, _, e)
	for i = 1, 6 do
		none(e, "Stun")
		near((attack(b, h, e)), if i == 6 then 1.4 else 1, `attack {i}`)
	end
	status(e, "Stun", 0.3)
end)
check("EnhancedCombatVest", function(b, h)
	h.hp = h.maxHp * 0.6
	runner.hurt(b, h, {})
	none(h, "Regen")
	h.hp = h.maxHp * 0.4
	runner.hurt(b, h, {})
	status(h, "Regen", 4, math.round(h.maxHp * 0.017))
	h.statuses.Regen = nil
	runner.hurt(b, h, {})
	none(h, "Regen")
end)
check("EnhancerSerum", function(b, h, _, e)
	near(runner.damageScale(b, h, e, false), 1.18, "at the start")
	tick(b, 4.9)
	near(runner.damageScale(b, h, e, false), 1.18, "after 4.9 s")
	tick(b, 0.3)
	near(runner.damageScale(b, h, e, false), 1, "after 5.2 s")
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, e, false), 1.18, "next wave")
end)
check("MagmaMace", function(b, h, _, e, g, i, most)
	for n = 1, 4 do
		none(e, "Burn")
		local _, events = attack(b, h, e)
		struck(events, h, 0.35, if n == 4 then { g, i, most } else {})
	end
	status(e, "Burn", 3, math.round(h.attack * 0.1))
	none(g, "Burn")
end)
check("UnstoppableArmor", function(b, h, _, e, g)
	for i = 1, 12 do
		attack(b, h, if i % 2 == 0 then e else g)
		near(runner.damageScale(b, h, e, false), 1 + 0.015 * math.min(i, 10), `after {i}`)
	end
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, e, false), 1, "next wave")
end)
check("TitansRubyHeart", function(b, h, _, e)
	tick(b, 7.9)
	none(h, "Shield")
	near((attack(b, h, e)), 1, "before")
	tick(b, 0.2)
	status(h, "Shield", nil, math.round(h.maxHp * 0.08))
	near((attack(b, h, e)), 1.8, "the next attack")
	near((attack(b, h, e)), 1, "the one after")
end)
check("CataclysmAxe", function(b, h, _, e, g)
	for i = 1, 3 do
		near(runner.damageScale(b, h, e, false), 1, `its damage before attack {i}`)
		attack(b, h, e)
	end
	status(e, "Burn", 4, math.round(h.attack * 0.15))
	near(runner.damageScale(b, h, e, false), 1.12, "on a Burning enemy")
	near(runner.damageScale(b, h, g, false), 1, "on another")
end)
check("LivingMagmaArmor", function(b, h, _, e, g)
	hit(b, h, e)
	status(e, "Burn", 3, math.round(h.attack * 0.2))
	hit(b, h, g)
	none(g, "Burn")
	tick(b, 3.1)
	hit(b, h, g)
	status(g, "Burn", 3)
	near(runner.damageScale(b, e, h, false), 1, "at full HP")
	h.hp = h.maxHp * 0.49
	near(runner.damageScale(b, e, h, false), 0.9, "at 49% HP")
end)

-- Chapter 4.
check("MagneticLance", function(b, h, _, e, _, _, most)
	e.hp *= 3
	for i = 1, 5 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.8, if i == 5 then { most } else {})
	end
end)
check("ScrapIronPlate", function(b, h, m, e, g)
	kill(b, m, e)
	status(h, "Shield", nil, math.round(h.maxHp * 0.03))
	none(m, "Shield")
	h.statuses.Shield = nil
	kill(b, h, g)
	status(h, "Shield", nil, math.round(h.maxHp * 0.03))
end)
check("LodestonePendant", function(b, h, _, e, g)
	e.ranged, g.ranged = false, true
	local _, events = hit(b, h, e)
	struck(events, h, 0.5, {})
	_, events = hit(b, h, g)
	struck(events, h, 0.5, { g })
end)
check("BladetoothsClaws", function(b, h, _, e)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	attack(b, h, e)
	none(e, "Bleed")
	attack(b, h, e, true)
	status(e, "Bleed", 4, math.round(h.attack * 0.3))
	near(h.hp - before, math.round(h.maxHp * 0.02), "its heal")
end)
check("MagnetsRegalia", function(b, h, _, e, g, i, most)
	for _ = 1, 5 do
		none(g, "ArmorBreak")
		hit(b, h, e)
	end
	for _, enemy in { e, g, i, most } do
		status(enemy, "ArmorBreak", 3, 0.08)
	end
end)
check("CrownOfPolarity", function(b, h, m, e, g, i, most)
	tick(b, 6.05)
	for _, enemy in { e, g, i, most } do
		status(enemy, "ArmorBreak", 3, 0.1)
		enemy.statuses.ArmorBreak = nil
	end
	none(h, "Shield")
	tick(b, 6)
	none(e, "ArmorBreak")
	status(h, "Shield", nil, math.round(h.maxHp * 0.025))
	status(m, "Shield", nil, math.round(m.maxHp * 0.025))
	tick(b, 6)
	status(e, "ArmorBreak", 3, 0.1)
end)
check("PoleshiftBlade", function(b, h, _, e, _, _, most)
	e.hp *= 3
	for _ = 1, 3 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.42, { most })
	end
end)
check("MagneticSovereignArmor", function(b, h, _, e)
	local pushed = 0
	for _ = 1, 1000 do
		e.statuses.Stun = nil
		local _, events = hit(b, h, e)
		if e.statuses.Stun then
			struck(events, h, 0.6, { e })
			status(e, "Stun", 0.5)
			pushed += 1
		else
			struck(events, h, 0.6, {})
		end
	end
	assert(math.abs(pushed - 250) < 56, `{pushed} pushes in 1000 hits`)
end)

-- Chapter 5.
check("GammaKnuckles", function(b, h, _, e)
	near(runner.damageScale(b, h, e, false), 1, "at full HP")
	h.hp = h.maxHp * 0.49
	near(runner.damageScale(b, h, e, false), 1.25, "at 49% HP")
end)
check("GammaHazardPlate", function(b, h, _, e)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	for i = 1, 8 do
		hit(b, h, e)
		near(h.hp - before, math.floor(i / 4) * math.round(h.maxHp * 0.033), `after hit {i}`)
	end
end)
check("GammaShardNecklace", function(b, h, m, e, g, i, most)
	kill(b, h, e)
	none(g, "Poison")
	runner.dealt(b, h, g, {})
	kill(b, m, g)
	local want = math.max(1, math.round(math.min(i.maxHp * 0.01, h.attack * Statuses.POISON_CAP)))
	status(i, "Poison", 4, want)
	status(most, "Poison", 4)
end)
check("IrradiatedGauntlet", function(b, h, _, e, g)
	for i = 1, 5 do
		none(e, "Poison")
		near((attack(b, h, e)), if i == 5 then 1.35 else 1, `attack {i}`)
	end
	status(e, "Poison", 6)
	none(g, "Poison")
end)
check("GammaReactorPlate", function(b, h, _, e, g, i, most)
	local events = {}
	h.hp = h.maxHp * 0.6
	runner.hurt(b, h, events)
	struck(events, h, 0.8, {})
	h.hp = h.maxHp * 0.4
	runner.hurt(b, h, events)
	struck(events, h, 0.8, { e, g, i, most })
	events = {}
	runner.hurt(b, h, events)
	struck(events, h, 0.8, {})
end)
check("AbominableHeart", function(b, h, m, e, g, i)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	for count, enemy in { e, g } do
		kill(b, if count == 1 then m else h, enemy)
		near(runner.damageScale(b, h, i, false), 1 + 0.02 * count, `after {count}`)
		near(h.hp - before, count * math.round(h.maxHp * 0.015), `the heal after {count}`)
	end
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, i, false), 1.04, "next wave")
end)
check("GammaKingsGauntlet", function(b, h, _, e)
	for i = 1, 4 do
		none(e, "Poison")
		near((attack(b, h, e)), if i == 4 then 2.1 else 1, `attack {i}`)
	end
	status(e, "Poison", 4)
end)
check("AbsorbingHide", function(b, h, _, e)
	for i = 1, 13 do
		hit(b, h, e)
		near(runner.damageScale(b, e, h, false), 1 - 0.012 * math.min(i, 10), `after {i}`)
	end
	runner.waveStart(b, {})
	near(runner.damageScale(b, e, h, false), 1, "next wave")
end)

-- Chapter 6.
check("BreachingHammer", function(b, h, _, e, g, i, most)
	for _ = 1, 2 do
		runner.waveStart(b, {})
		local _, events = attack(b, h, e)
		struck(events, h, 0.55, { e, g, i, most })
		_, events = attack(b, h, e)
		struck(events, h, 0.55, {})
	end
end)
check("GammaTrooperArmor", function(b, h, m, e)
	near(runner.damageScale(b, e, h, false), 0.91, "at the start")
	near(runner.damageScale(b, e, m, false), 1, "the ally")
	tick(b, 6.2)
	near(runner.damageScale(b, e, h, false), 1, "after 6.2 s")
	runner.waveStart(b, {})
	near(runner.damageScale(b, e, h, false), 0.91, "next wave")
end)
check("CommandersAmulet", function(b, h, m)
	runner.ultimate(b, m, {})
	none(m, "Might")
	runner.ultimate(b, h, {})
	status(m, "Might", 4, 0.08)
	none(h, "Might")
end)
check("RedHotAxe", function(b, h)
	near(runner.speedScale(b, h), 1, "before its ultimate")
	runner.ultimate(b, h, {})
	near(runner.speedScale(b, h), 1.21, "after it")
	tick(b, 5.2)
	near(runner.speedScale(b, h), 1, "5 s later")
end)
check("PressurePlateArmor", function(b, h, _, e)
	for i = 1, 12 do
		hit(b, h, e)
		near(runner.damageScale(b, h, e, false), 1 + 0.015 * math.min(i, 10), `after {i}`)
	end
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, e, false), 1, "next wave")
end)
check("RedlineCore", function(b, h, m, e, g, i, most)
	for n = 1, 5 do
		struck(tick(b, 0.5), h, 0.9, {})
		runner.allyCrit(b, if n % 2 == 0 then h else m, {})
	end
	struck(tick(b, 1), h, 0.9, { e, g, i, most })
	struck(tick(b, 1), h, 0.9, {})
end)
check("AxeOfTheRedGeneral", function(b, h, _, e)
	attack(b, h, e)
	none(e, "Burn")
	attack(b, h, e, true)
	status(e, "Burn", 4, math.round(h.attack * 0.45))
	near(runner.damageScale(b, h, e, false), 1, "on a goon")
	e.defId = TOUGH
	near(runner.damageScale(b, h, e, false), 1.2, "on a boss")
end)
check("SupergammaArmor", function(b, h, _, e)
	h.hp = math.floor(h.maxHp * 0.6)
	local before = h.hp
	near(runner.damageScale(b, h, e, false), 1, "at 60% HP")
	tick(b, 2)
	near(h.hp, before, "its HP over half")
	h.hp = math.floor(h.maxHp * 0.3)
	before = h.hp
	near(runner.damageScale(b, h, e, false), 1.3, "at 30% HP")
	tick(b, 4)
	assert(math.abs((h.hp - before) / h.maxHp - 0.052) < 0.004, `{(h.hp - before) / h.maxHp} of its HP in 4 s`)
end)

-- Chapter 7.
check("InfiltratorsKris", function(b, h, _, e, g)
	runner.waveStart(b, {})
	attack(b, h, e)
	status(e, "Confuse", 3, 0.2)
	attack(b, h, g)
	none(g, "Confuse")
	runner.waveStart(b, {})
	attack(b, h, g)
	status(g, "Confuse", 3, 0.2)
end)
check("SkrollSkinsuit", function(b, h, _, e)
	for i = 1, 9 do
		near((hit(b, h, e)), if i % 3 == 0 then 0.5 else 1, `hit {i}`)
	end
end)
check("SkrollGenomeMedallion", function(b, h, m)
	runner.ultimate(b, h, {})
	near(h.energy, 0, "after its own")
	runner.ultimate(b, m, {})
	near(h.energy, 4, "after the ally's")
end)
check("FrostclawGauntlet", function(b, h, _, e, g)
	for _ = 1, 4 do
		local _, events = attack(b, h, e)
		struck(events, h, 1.2, {})
		none(e, "Freeze")
	end
	attack(b, h, g)
	none(g, "Freeze")
	attack(b, h, e)
	status(e, "Freeze", 0.6)
end)
check("CrystalbackArmor", function(b, h, _, e)
	for i = 1, 4 do
		none(e, "Slow")
		local _, events = hit(b, h, e)
		struck(events, h, 0.5, if i == 4 then { e } else {})
	end
	status(e, "Slow", 2, 0.17)
end)
check("FourfoldSigil", function(b, h, _, _, _, _, most)
	struck(tick(b, 4.05), h, 1.1, {})
	status(h, "Shield", nil, math.round(h.maxHp * 0.06))
	struck(tick(b, 4), h, 1.1, { "any" })
	none(most, "Freeze")
	tick(b, 4)
	status(most, "Freeze", 0.55)
	near(h.energy, 0, "its energy before Force")
	tick(b, 4)
	near(h.energy, 7, "its energy")
end)
check("WonderFist", function(b, h, _, e)
	for i = 1, 12 do
		e.statuses.Burn, e.statuses.Slow = nil, nil
		local step = (i - 1) % 6 + 1
		near((attack(b, h, e)), if step == 2 then 1.9 else 1, `attack {i}`)
		if step == 4 then
			status(e, "Burn", 3, math.round(h.attack * 0.28))
		else
			none(e, "Burn")
		end
		if step == 6 then
			status(e, "Slow", 1.5, 0.25)
		else
			none(e, "Slow")
		end
	end
end)
check("UnseenMantle", function(b, h, m)
	m.hp = math.floor(m.maxHp / 2)
	tick(b, 9.9)
	none(m, "Shield")
	tick(b, 0.2)
	status(m, "Shield", nil, math.round(m.maxHp * 0.18))
	none(h, "Shield")
end)

-- Chapter 8.
check("CelestialKhopesh", function(b, h, _, e, g)
	for i = 1, 4 do
		local _, events = attack(b, h, g)
		struck(events, h, 0.65, if i == 4 then { e } else {})
	end
end)
check("TempleGuardianCuirass", function(b, h, m)
	h.hp, m.hp = math.floor(h.maxHp / 2), math.floor(m.maxHp / 2)
	local before, other = h.hp, m.hp
	runner.waveStart(b, {})
	near(h.hp - before, math.round(h.maxHp * 0.065), "its heal")
	near(m.hp, other, "the ally's HP")
end)
check("GeneSealPendant", function(b, h, m, e, g)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	kill(b, m, e)
	near(h.hp, before, "HP after one it never hit")
	runner.dealt(b, h, g, {})
	kill(b, m, g)
	near(h.hp - before, math.round(h.maxHp * 0.044), "its heal")
end)
check("ArkangelsWingblade", function(b, h, _, e)
	local strikes = 0
	for _ = 1, 1000 do
		local _, events = attack(b, h, e)
		if #events > 0 then
			struck(events, h, 0.7, { "any" })
			strikes += 1
		end
	end
	assert(math.abs(strikes - 350) < 62, `{strikes} feathers in 1000 attacks`)
end)
check("HorsemansPlate", function(b, h, m)
	runner.ultimate(b, m, {})
	none(h, "Guard")
	runner.ultimate(b, h, {})
	status(h, "Guard", 3, 0.28)
end)
check("CrownOfTheFirstOne", function(b, h, m)
	h.attack, m.attack = 100, 200
	tick(b, 8.05)
	status(m, "Might", 4, 0.25)
	none(h, "Might")
	h.attack = 300
	tick(b, 8)
	status(h, "Might", 4, 0.25)
end)
check("ScepterOfEvolution", function(b, h, _, e)
	for i = 1, 4 do
		none(e, "Weaken")
		near((attack(b, h, e)), if i == 4 then 1.4 else 1, `attack {i}`)
	end
	status(e, "Weaken", 4, 0.15)
end)
check("CelestialColossusArmor", function(b, h, m, e, g, i)
	near(runner.damageScale(b, i, h, false), 0.97, "what it takes")
	local first = h.maxHp
	h.hp = math.floor(first / 2)
	local before = h.hp
	for n = 1, 12 do
		local enemy = if n % 2 == 0 then e else g
		local events = kill(b, if n % 3 == 0 then m else h, enemy)
		local share = 0.02 * math.min(n, 10)
		near(h.maxHp, math.round(first * (1 + share)), `its max HP after {n}`)
		near(h.hp - before, h.maxHp - first, `its HP after {n}`)
		local grew = false
		for _, event in events do
			grew = grew or event.kind == "Grow"
		end
		assert(grew == (n <= 10), `it grew on the screen after {n}: {grew}`)
	end
end)

-- Chapter 9.
check("MoloidCleaver", function(b, h)
	struck(tick(b, 5.9), h, 0.85, {})
	struck(tick(b, 0.2), h, 0.85, { "any" })
end)
check("StonehideArmor", function(b, h, _, e)
	near(runner.damageScale(b, e, h, false), 1, "at full HP")
	h.hp = h.maxHp * 0.49
	near(runner.damageScale(b, e, h, false), 0.85, "at 49% HP")
end)
check("EmeraldClawAmulet", function(b, h, _, e)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	attack(b, h, e)
	near(h.hp, before, "HP after a plain hit")
	attack(b, h, e, true)
	near(h.hp - before, math.round(h.maxHp * 0.045), "its heal")
end)
check("VolcanicMaul", function(b, h, _, e, g, i, most)
	for n = 1, 4 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.33, {})
		struck(tick(b, 0.9), h, 0.33, {})
		struck(tick(b, 0.2), h, 0.33, if n == 4 then { e, g, i, most } else {})
	end
end)
check("ThreeHeadedDragonMail", function(b, h, _, e)
	for i = 1, 4 do
		local _, events = hit(b, h, e)
		struck(events, h, 0.4, if i == 4 then { "any", "any", "any" } else {})
	end
end)
check("ScepterOfTheUnderground", function(b, h, _, e, g, i, most)
	struck(tick(b, 6.9), h, 0.65, {})
	struck(tick(b, 0.2), h, 0.65, { e, g, i, most })
end)
check("HeartOfTheDeep", function(b, h, m, e)
	near(runner.damageScale(b, h, e, false), 1.045, "its damage")
	near(runner.damageScale(b, m, e, false), 1.045, "the ally's damage")
	h.alive = false
	near(runner.damageScale(b, m, e, false), 1, "once it falls")
end)
check("CrystalGolemArmor", function(b, h, m)
	tick(b, 3.9)
	none(h, "Shield")
	tick(b, 0.2)
	status(h, "Shield", nil, math.round(h.maxHp * 0.06))
	none(m, "Shield")
end)

-- Chapter 10.
check("ChronalBlade", function(b, h, _, e)
	for _ = 1, 4 do
		none(e, "Slow")
		near(runner.speedScale(b, h), 1, "its speed before")
		attack(b, h, e)
	end
	status(e, "Slow", 2, 0.1)
	near(runner.speedScale(b, h), 1.05, "its speed")
	tick(b, 2.1)
	near(runner.speedScale(b, h), 1, "2 s later")
end)
check("TimekeepersSuit", function(b, h)
	h.hp = math.floor(h.maxHp * 0.4)
	local before = h.hp
	runner.hurt(b, h, {})
	near(h.hp - before, math.round(h.maxHp * 0.067), "its heal")
	h.hp = before
	runner.hurt(b, h, {})
	near(h.hp, before, "a second time")
end)
check("WingsOfTimeAmulet", function(b, h, m)
	h.statuses.Haste, m.statuses.Haste = nil, nil
	runner.waveStart(b, {})
	status(h, "Haste", 3, 0.06)
	status(m, "Haste", 3, 0.06)
end)
check("CenturisWarAxe", function(b, h, _, e)
	near((attack(b, h, e, true)), 1, "the crit")
	near((attack(b, h, e)), 2.6, "the next attack")
	near((attack(b, h, e)), 1, "the one after")
end)
check("CenturisWarPlate", function(b, h, m)
	runner.ultimate(b, m, {})
	status(h, "Shield", nil, math.round(h.maxHp * 0.034))
	none(m, "Shield")
	h.statuses.Shield = nil
	runner.ultimate(b, h, {})
	status(h, "Shield", nil, math.round(h.maxHp * 0.034))
end)
check("Chronosphere", function(b, h, m)
	tick(b, 5.9)
	near(h.energy, 0, "before 6 s")
	tick(b, 0.2)
	near(h.energy, 3, "its energy")
	near(m.energy, 3, "the ally's energy")
end)
check("EternitysEdge", function(b, h, _, e, g)
	local _, events = attack(b, h, e)
	struck(events, h, 0.45, {})
	struck(tick(b, 1), h, 0.45, {})
	attack(b, h, g)
	struck(tick(b, 1.1), h, 0.45, { e })
	struck(tick(b, 1), h, 0.45, { g })
	attack(b, h, e)
	e.alive, e.hp = false, 0
	struck(tick(b, 2.1), h, 0.45, {})
end)
check("ConquerorsChronalArmor", function(b, h)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	runner.ultimate(b, h, {})
	near(h.hp - before, math.round(h.maxHp * 0.07), "its heal")
	-- Its first fall in a wave is no fall at all: the HP it's left with.
	near(runner.wouldFall(b, h, {}) or 0, math.round(h.maxHp * 0.15), "its HP after falling")
	assert(runner.wouldFall(b, h, {}) == nil, "it got up twice in one wave")
	runner.waveStart(b, {})
	assert(runner.wouldFall(b, h, {}) ~= nil, "it fell in the next wave")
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
local function join(...): { any }
	local list = {}
	for _, part in { ... } do
		table.move(part, 1, #part, #list + 1, list)
	end
	return list
end
cast("MetamorphBlades", function(events, h, _, enemies)
	struck(events, h, 1.5, enemies)
	all(enemies, "Confuse", 3, 0.15)
end)
-- The wearer's own guard: every enemy goes for it (Taunt), and what it takes is less (Guard).
local function guarded(h: any, taunt: number?, guard: number, seconds: number)
	if taunt then
		status(h, "Taunt", taunt)
	end
	status(h, "Guard", seconds, guard)
end
cast("ShapeshiftersHide", function(events, h, m, enemies)
	struck(events, h, 1.5, { enemies[4] })
	guarded(h, 4, 0.35, 4)
	status(h, "Reflect", 4, 0.3)
	none(m, "Guard")
end)
cast("OverseerWarplate", function(events, h, m)
	struck(events, h, 1, {})
	guarded(h, 5, 0.3, 5)
	assert(h.energy >= 10 and m.energy < 10, `{h.energy} and {m.energy} energy`)
end)
cast("LivingMagmaArmor", function(_, h, _, enemies)
	guarded(h, 4, 0.25, 4)
	all(enemies, "Burn", 4, math.round(h.attack * 0.25))
end)
cast("MagneticSovereignArmor", function(_, h, m)
	for _, hero in { h, m } do
		status(hero, "Guard", 4, 0.2)
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.04))
	end
end)
cast("AbsorbingHide", function(_, h, m)
	guarded(h, nil, 0.4, 5)
	status(h, "Reflect", 5, 0.4)
	none(m, "Guard")
end)
cast("SupergammaArmor", function(_, h, m)
	status(h, "Might", 6, 0.4)
	status(h, "Haste", 6, 0.2)
	none(m, "Might")
end)
cast("UnseenMantle", function(_, h, m, _, before, b)
	assert(runner.hidden(b, h) and not runner.hidden(b, m), "it isn't hidden")
	assert(math.abs((h.hp - before[1]) / h.maxHp - 0.05) < 0.002, `it healed {(h.hp - before[1]) / h.maxHp}`)
	for _, hero in { h, m } do
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.06))
	end
end)
cast("CelestialColossusArmor", function(_, h, m, _, before)
	guarded(h, 5, 0.3, 5)
	assert(math.abs((h.hp - before[1]) / h.maxHp - 0.05) < 0.002, `it healed {(h.hp - before[1]) / h.maxHp}`)
	near(m.hp, before[2], "the ally's HP")
end)
cast("CrystalGolemArmor", function(events, h, m, enemies)
	struck(events, h, 1.1, enemies)
	for _, hero in { h, m } do
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.07))
	end
end)
cast("ConquerorsChronalArmor", function(events, h, m)
	struck(events, h, 1, {})
	for _, hero in { h, m } do
		status(hero, "Haste", 5, 0.15)
	end
end)
cast("CrownOfEvolution", function(events, h, m)
	struck(events, h, 1, {})
	for _, hero in { h, m } do
		status(hero, "Might", 5, 0.15)
		status(hero, "Haste", 5, 0.1)
		assert(hero.energy >= 2, `{hero.energy} energy`)
	end
end)
cast("AdaptiveCore", function(events, h, _, enemies)
	struck(events, h, 2, enemies)
	all(enemies, "ArmorBreak", 3, 0.1)
end)
cast("FinalDirective", function(events, h, _, enemies)
	struck(events, h, 5, { enemies[4] })
	status(enemies[4], "Stun", 0.75)
	status(enemies[4], "ArmorBreak", 4, 0.2)
	none(enemies[1], "Stun")
end)
cast("TitansRubyHeart", function(events, h, _, enemies)
	struck(events, h, 1.75, enemies)
	all(enemies, "Stun", 0.5)
end)
cast("CataclysmAxe", function(events, h, _, enemies)
	struck(events, h, 2, enemies)
	all(enemies, "Burn", 4, math.round(h.attack * 0.3))
	all(enemies, "ArmorBreak", 3, 0.1)
end)
cast("CrownOfPolarity", function(events, h, _, enemies)
	struck(events, h, 0.75, table.create(8, "any"))
	all(enemies, "ArmorBreak", 4, 0.12)
end)
cast("PoleshiftBlade", function(events, h, _, enemies)
	struck(events, h, 2.4, enemies)
	all(enemies, "Stun", 0.75)
end)
cast("AbominableHeart", function(events, h, _, enemies)
	struck(events, h, 1.85, enemies)
	all(enemies, "Poison", 6)
end)
cast("GammaKingsGauntlet", function(events, h, _, enemies)
	local hits = strikesOf(events, h)
	assert(#hits == 5, `{#hits} strikes`)
	assert(hits[1].target == enemies[4].id, "the fist missed the one with the most HP")
	assert(math.abs(hits[1].damage / h.attack - 4.5) < 0.8, `the fist did {hits[1].damage / h.attack} of attack`)
	all(enemies, "Poison", 6)
end)
cast("RedlineCore", function(events, h, _, enemies)
	struck(events, h, 1, table.create(5, "any"))
	all(enemies, "Burn", 4, math.round(h.attack * 0.35))
end)
cast("AxeOfTheRedGeneral", function(events, h, _, enemies)
	local hits = strikesOf(events, h)
	assert(#hits == 12, `{#hits} strikes`)
	for index, power in { 0.8, 1, 1.4 } do
		for n = 1, 4 do
			local one = hits[(index - 1) * 4 + n]
			assert(one.target == enemies[n].id, "out of order")
			assert(
				math.abs(one.damage / h.attack / power - 1) < Config.DAMAGE_SPREAD + 0.03,
				`{one.damage / h.attack} of attack, not {power}`
			)
		end
	end
end)
cast("FourfoldSigil", function(events, h, m, enemies)
	struck(events, h, 1.2, enemies)
	all(enemies, "Burn", 4, math.round(h.attack * 0.2))
	all(enemies, "Slow", 2, 0.2)
	for _, hero in { h, m } do
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.02))
	end
end)
cast("WonderFist", function(events, h, _, enemies)
	struck(events, h, 2.8, enemies)
	all(enemies, "Burn", 4, math.round(h.attack * 0.2))
end)
cast("CrownOfTheFirstOne", function(events, h, _, enemies)
	local hits = strikesOf(events, h)
	assert(#hits == 5, `{#hits} strikes`)
	assert(math.abs(hits[5].damage / h.attack - 3) < 0.6, `the last did {hits[5].damage / h.attack} of attack`)
	assert(hits[5].target == enemies[1].id, "the last missed the one with the least HP")
end)
cast("ScepterOfEvolution", function(events, h, _, enemies)
	struck(events, h, 1.6, enemies)
	all(enemies, "Despair", 4, 0.2)
end)
cast("ScepterOfTheUnderground", function(events, h, _, enemies)
	struck(events, h, 2.2, enemies)
	all(enemies, "Stun", 0.5)
end)
cast("HeartOfTheDeep", function(events, h, _, enemies)
	-- (King of Monsters counts for its own tremors.)
	struck(events, h, 0.9, join(enemies, enemies, enemies), 1.045)
	all(enemies, "Slow", 3, 0.25)
end)
cast("Chronosphere", function(events, h, _, enemies)
	struck(events, h, 1, {})
	all(enemies, "TimeStop", 1.3, 0.2)
end)
cast("EternitysEdge", function(events, h, m, enemies)
	struck(events, h, 2.2, enemies)
	assert(h.energy >= 10 and m.energy >= 10, `{h.energy} and {m.energy} energy`)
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
expect(count == 110, `{count} checks, not 110`)

return `{count} checks, {#failed} failed\n{table.concat(failed, "\n")}\n\n{table.concat(texts, "\n")}`
