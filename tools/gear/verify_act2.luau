-- Act 2's gear and crafting materials (docs/GEAR_PLAN.md, "Story Act 2"). Run on a Studio playtest
-- server (execute_luau, Server) with controlled fights: the wearer's own passive is taken off for the
-- run, enemies stand still, and each piece's passive is set off on purpose and checked against the
-- numbers in its text. Then every Mythic ability is cast, step by step, and each chapter's eight pieces
-- (rarities, icons, material) are looked up, in both acts. Act 1's six pieces from the chapter split are
-- checked here too. Returns what failed, and every text as the menus show it.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local Definitions = require(f.Gear.GearDefinitions)
local Materials = require(f.Gear.GearMaterials)
local GearStats = require(f.Gear.GearStats)
local Heroes = require(f.Heroes.HeroDefinitions)
local SpriteSheets = require(f.Sprites.SpriteSheets)
local UiIcons = require(f.UI.UiIcons)
local Rules = require(f.Story.StoryRules)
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

-- The catalog.
local WANT = { Rare = 3, Epic = 2, Legendary = 2, Mythic = 1 }
local pieces: { [string]: boolean } = {}
local function catalog(storyAct: number, chapter: number)
	local ids = Rules.chapterGear(storyAct, chapter)
	expect(#ids == 8, `chapter {storyAct}-{chapter} has {#ids} pieces`)
	local count = {}
	for _, id in ids do
		local gear = Definitions[id]
		pieces[id] = if storyAct == 2 then true else nil
		count[gear.rarity] = (count[gear.rarity] or 0) + 1
		expect(SpriteSheets.gear[id] ~= nil, `{id} has no picture`)
		expect((gear.ability ~= nil) == (gear.rarity == "Mythic"), `{id}'s ability doesn't fit its rarity`)
		local act, itsChapter = Materials.gearChapter(id)
		expect(act == storyAct and itsChapter == chapter, `{id} is of {act}-{itsChapter}`)
		local passiveName, passiveText = GearStats.describePassive(id, 1)
		local line = `{storyAct}-{chapter} {gear.name} ({gear.rarity} {gear.slot}): {passiveName}. {passiveText}`
		local abilityName, abilityText, cooldown = GearStats.describeAbility(id, 1)
		if abilityName then
			line ..= ` || {abilityName} ({cooldown}s): {abilityText}`
		end
		expect(passiveText and not string.find(line, "nil"), `{id}'s text: {line}`)
		table.insert(texts, line)
	end
	for rarity, want in WANT do
		expect(count[rarity] == want, `chapter {storyAct}-{chapter} has {count[rarity] or 0} {rarity} pieces`)
	end
	local material = Materials.forChapter(storyAct, chapter)
	expect(
		material ~= nil and UiIcons.Materials[material.id] ~= nil,
		`chapter {storyAct}-{chapter}'s material or its icon`
	)
end
for chapter = 1, 10 do
	catalog(1, chapter)
	catalog(2, chapter)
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
			key = "ACT2",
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
check("VibraniumPulseRifle", function(b, h, _, e)
	for i = 1, 4 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.5, {})
		struck(tick(b, 0.9), h, 0.5, {})
		struck(tick(b, 0.2), h, 0.5, if i == 4 then { e } else {})
	end
end)
check("VibraniumAegisArmor", function(b, h, m)
	for _, effect in { "Stun", "Freeze", "Slow", "Weaken" } do
		sim.applyStatus(b, h.id, effect :: any, 2)
		sim.applyStatus(b, m.id, effect :: any, 2)
		status(h, effect, if effect == "Weaken" then 2 else 1)
		status(m, effect, 2)
	end
end)
check("SonicAmplifier", function(b, h, m, e)
	runner.ultimate(b, h, {})
	near(runner.damageScale(b, h, e, false), 1, "after its own")
	runner.ultimate(b, m, {})
	near(runner.damageScale(b, h, e, false), 1.1, "after an ally's")
	near(runner.damageScale(b, m, e, false), 1, "the ally's own damage")
	tick(b, 4.1)
	near(runner.damageScale(b, h, e, false), 1, "4 s later")
end)
check("ResonanceWarplate", function(b, h, _, e)
	for i = 1, 6 do
		hit(b, h, e)
		near(h.energy, 4 * math.floor(i / 3), `energy after hit {i}`)
	end
end)
check("SonicRuptureGauntlet", function(b, h, _, e, g, i, most)
	local _, events = attack(b, h, e)
	struck(events, h, 0.5, {})
	_, events = attack(b, h, e, true)
	struck(events, h, 0.5, { g, i })
	status(g, "ArmorBreak", 2, 0.1)
	status(i, "ArmorBreak", 2, 0.1)
	none(e, "ArmorBreak")
	none(most, "ArmorBreak")
end)
check("SingularityResonator", function(b, h, _, e, _, _, most)
	struck(tick(b, 5.9), h, 0.45, {})
	struck(tick(b, 0.2), h, 0.45, { most })
	status(most, "Stun", 0.4)
	none(e, "Stun")
end)
check("OmegaResonanceCannon", function(b, h, m, e, g, i, most)
	runner.ultimate(b, m, {})
	struck(tick(b, 2.5), h, 1.1, {})
	runner.ultimate(b, h, {})
	struck(tick(b, 1.9), h, 1.1, {})
	struck(tick(b, 0.2), h, 1.1, { e, g, i, most })
end)

-- Chapter 2.
check("IronwoodWarSpear", function(b, h, _, e, g)
	for i = 1, 4 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.45, if i == 4 then { g } else {})
	end
end)
check("FrostguardCuirass", function(b, h, _, e, g)
	hit(b, h, e)
	status(e, "Slow", 2, 0.25)
	hit(b, h, g)
	none(g, "Slow")
	runner.waveStart(b, {})
	hit(b, h, g)
	status(g, "Slow", 2, 0.25)
end)
check("AvalancheFangPendant", function(b, h, m, e, g, i, most)
	for count, enemy in { e, g, i } do
		kill(b, if count == 1 then m else h, enemy)
		near(runner.damageScale(b, h, most, false), 1 + 0.05 * count, `after {count}`)
	end
	kill(b, h, most)
	near(runner.damageScale(b, h, most, false), 1.15, "at its top")
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, most, false), 1, "next wave")
end)
check("MountainbreakerMaul", function(b, h, m, e, g, i)
	struck(kill(b, m, e), h, 1.2, {})
	struck(kill(b, h, g), h, 1.2, { i })
	status(i, "Stun", 0.4)
end)
check("ApexWarMask", function(b, h, _, e, g)
	hit(b, h, e)
	status(e, "Weaken", 2, 0.15)
	tick(b, 2.9)
	hit(b, h, g)
	none(g, "Weaken")
	tick(b, 0.2)
	hit(b, h, g)
	status(g, "Weaken", 2, 0.15)
end)
check("HeartOfTheMountain", function(b, h, m)
	h.hp, m.hp = math.floor(h.maxHp * 0.41), math.floor(m.maxHp * 0.39)
	local before, low = h.hp, m.hp
	tick(b, 1.1)
	near(h.hp, before, "HP above 40%")
	expect(math.abs(m.hp - low - m.maxHp * 0.013) <= 1, `HeartOfTheMountain healed {m.hp - low} of {m.maxHp}`)
end)
check("GodpeakCleaver", function(b, h, _, e, g)
	for _, enemy in { e, g } do
		local events = {}
		runner.dealt(b, h, enemy, events)
		struck(events, h, 0.8, { enemy })
		status(enemy, "Slow", 1.5, 0.15)
		events = {}
		runner.dealt(b, h, enemy, events)
		struck(events, h, 0.8, {})
	end
end)

-- Chapter 3.
check("KineticFang", function(b, h, _, e)
	near((attack(b, h, e)), 1, "before a hit")
	hit(b, h, e)
	near((attack(b, h, e)), 1.37, "after a hit")
	near((attack(b, h, e)), 1, "the one after")
	hit(b, h, e)
	near((attack(b, h, e)), 1, "a second hit in 4 s")
	tick(b, 4.1)
	hit(b, h, e)
	near((attack(b, h, e)), 1.37, "after 4 s")
end)
check("VibraniumAegis", function(b, h, _, e)
	near(runner.damageScale(b, e, h, false), 0.9, "at full HP")
	h.hp = h.maxHp * 0.75
	near(runner.damageScale(b, e, h, false), 1, "at 75% HP")
end)
check("PulseConduit", function(b, h, m)
	tick(b, 10.1)
	near(h.energy, 0, "its own energy")
	near(m.energy, 3, "the ally's energy")
end)
check("Thunderclaw", function(b, h, _, e, _, _, most)
	for wave = 1, 2 do
		local _, events = attack(b, h, e)
		struck(events, h, 1.65, { most })
		_, events = attack(b, h, e)
		struck(events, h, 1.65, {})
		if wave == 1 then
			runner.waveStart(b, {})
		end
	end
end)
check("TyrantsCarapace", function(b, h, m, e)
	runner.enemySpecial(b, e, {})
	near(h.energy, 4, "energy")
	near(m.energy, 0, "the ally's energy")
	status(h, "Shield", nil, math.round(h.maxHp * 0.035))
end)
check("HeartOfTheEclipse", function(b, _, _, e, g, i, most)
	tick(b, 11.9)
	none(e, "Blind")
	tick(b, 0.2)
	for _, enemy in { e, g, i, most } do
		status(enemy, "Blind", 3, 0.13)
	end
end)
check("SpearOfTheEternalDawn", function(b, h, m, e)
	h.hp, m.hp = math.floor(h.maxHp / 2), math.floor(m.maxHp / 2)
	local a, c = h.hp, m.hp
	near((attack(b, h, e)), 2.5, "the first attack")
	near(h.hp - a, math.round(h.maxHp * 0.035), "its heal")
	near(m.hp - c, math.round(m.maxHp * 0.035), "the ally's heal")
	near((attack(b, h, e)), 1, "the second attack")
end)

-- Chapter 4.
check("ForgeGuardVest", function(b, h, _, e)
	near(runner.damageScale(b, e, h, false), 1, "before its ultimate")
	runner.ultimate(b, h, {})
	near(runner.damageScale(b, e, h, false), 0.93, "after it")
	tick(b, 5.2)
	near(runner.damageScale(b, e, h, false), 1, "5 s later")
end)
check("Rivetbreaker", function(b, h, _, e)
	for i = 1, 8 do
		near((attack(b, h, e)), if i % 4 == 0 then 1.45 else 1, `attack {i}`)
	end
end)
check("ArcCapacitor", function(b, h, _, e, g)
	local _, events = attack(b, h, e)
	struck(events, h, 1.1, {})
	_, events = attack(b, h, e, true)
	struck(events, h, 1.1, { g })
end)
check("TitanframeArmor", function(b, h, _, e)
	for missing, bonus in { [0] = 0, [10] = 0.02, [50] = 0.1, [90] = 0.18 } do
		h.hp = h.maxHp * (100 - missing) / 100
		near(runner.damageScale(b, h, e, false), 1 + bonus, `with {missing}% missing`)
	end
end)
check("CycloneBlades", function(b, h, _, e)
	for i = 1, 8 do
		attack(b, h, e)
		near(runner.speedScale(b, h), 1 + 0.02 * math.min(i, 6), `after {i}`)
	end
	runner.waveStart(b, {})
	near(runner.speedScale(b, h), 1, "next wave")
end)
check("OverdriveReactor", function(b, h)
	near(runner.speedScale(b, h), 1, "at full HP")
	h.hp = h.maxHp * 0.49
	near(runner.speedScale(b, h), 1.28, "at 49% HP")
end)
check("ThunderlashGauntlets", function(b, h, _, e)
	local strikes = 0
	for _ = 1, 1000 do
		local _, events = attack(b, h, e)
		strikes += #events
		if #events > 0 then
			struck(events, h, 1.1, { e })
		end
	end
	assert(math.abs(strikes - 300) < 60, `{strikes} strikes in 1000 attacks`)
end)

-- Chapter 5.
check("PhaseVisor", function(b, h, _, e)
	near(runner.critChance(b, h, e), 0, "against a fighter")
	e.defId = "BeatleHero"
	near(runner.critChance(b, h, e), 0.1, "against an elite")
	e.defId = "Phantom"
	near(runner.critChance(b, h, e), 0.1, "against a boss")
end)
check("QuantumDagger", function(b, h, _, e)
	for i = 1, 10 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.55, if i % 5 == 0 then { "any" } else {})
		for _, event in events do
			assert(event.kind ~= "Hit" or event.target ~= e.id, "it struck the target itself")
		end
	end
end)
check("PhaseweaveSuit", function(b, h, _, e)
	for i = 1, 12 do
		near((hit(b, h, e)), if i % 6 == 0 then 0 else 1, `hit {i}`)
	end
end)
check("GravimetricGauntlet", function(b, h, m, e, g, i)
	struck(kill(b, m, e), h, 0.55, { g })
	struck(kill(b, h, g), h, 0.55, { i })
end)
check("DimensionalAnchor", function(b, h, m)
	for count, effect in { "Stun", "Freeze", "Slow" } do
		sim.applyStatus(b, h.id, effect :: any, 2)
		none(h, effect)
		near(h.energy, 6 * count, `energy after {effect}`)
	end
	sim.applyStatus(b, h.id, "Weaken", 2)
	status(h, "Weaken", 2)
	near(h.energy, 18, "energy after Weaken")
	sim.applyStatus(b, m.id, "Stun", 2)
	status(m, "Stun", 2)
end)
check("PhantomExosuit", function(b, h)
	tick(b, 5.9)
	assert(not runner.consumeAfterimage(h, {}), "an early afterimage")
	local events = tick(b, 0.2)
	for _, event in events do
		assert(event.kind ~= "Passive", "it says so every time")
	end
	assert(runner.consumeAfterimage(h, {}), "no afterimage")
	assert(not runner.consumeAfterimage(h, {}), "it took two attacks")
end)
check("RealitySeverer", function(b, h, _, e)
	for i = 1, 16 do
		near((attack(b, h, e)), if i % 8 == 0 then 3.7 else 1, `attack {i}`)
	end
end)

-- Chapter 6.
check("PymParticleCapsule", function(b, h)
	h.hp = h.maxHp * 0.41
	runner.hurt(b, h, {})
	none(h, "Shield")
	h.hp = h.maxHp * 0.39
	runner.hurt(b, h, {})
	status(h, "Shield", nil, math.round(h.maxHp * 0.06))
	h.statuses.Shield = nil
	runner.hurt(b, h, {})
	none(h, "Shield")
	runner.waveStart(b, {})
	runner.hurt(b, h, {})
	status(h, "Shield")
end)
check("QuantumPulsePistol", function(b, h, _, e)
	near((attack(b, h, e)), 2.1, "the first attack")
	near((attack(b, h, e)), 1, "the second")
end)
check("MolecularWeaveSuit", function(b, h)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	sim.applyStatus(b, h.id, "Weaken", 60)
	sim.applyStatus(b, h.id, "Slow", 60)
	tick(b, 8.1)
	assert((h.statuses.Weaken == nil) ~= (h.statuses.Slow == nil), "it should end one of the two")
	near(h.hp - before, math.round(h.maxHp * 0.035), "its heal")
end)
check("PymParticleRegulator", function(b, h, _, e)
	near(runner.damageScale(b, h, e, false), 1.04, "wave 1")
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, e, false), 1.08, "wave 2")
	runner.waveStart(b, {})
	near(runner.damageScale(b, h, e, false), 1.08, "wave 3")
end)
check("StingerGauntlet", function(b, h, _, e, g)
	local strikes = 0
	for _ = 1, 1000 do
		local _, events = attack(b, h, e)
		if #events > 0 then
			strikes += 1
			struck(events, h, 0.5, { e, g })
		end
	end
	assert(math.abs(strikes - 250) < 55, `{strikes} in 1000 attacks`)
end)
check("ColossusExosuit", function(b, h, _, e, g, i, most)
	runner.ultimate(b, h, {})
	local _, events = attack(b, h, e)
	struck(events, h, 0.37, { g, i, most })
	for _ = 1, math.ceil(4.2 * RATE) do
		sim.step(b, 1 / RATE)
	end
	_, events = attack(b, h, e)
	struck(events, h, 0.37, {})
end)
check("QuantumHornetStinger", function(b, h, _, e)
	for i = 1, 6 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.4, if i == 6 then { e, e, e, e, e } else {})
	end
end)

-- Chapter 7.
check("SteelCombatVest", function(_, h, m)
	status(h, "Shield", nil, math.round(h.maxHp * 0.06))
	none(m, "Shield")
end)
check("PulseCarbine", function(b, h, _, e)
	for i = 1, 4 do
		none(e, "Weaken")
		attack(b, h, e)
		if i == 4 then
			status(e, "Weaken", 2, 0.1)
		end
	end
end)
check("CryogenicCapacitor", function(b, h, _, e, _, _, most)
	runner.ultimate(b, h, {})
	status(most, "Freeze", 0.8)
	none(e, "Freeze")
end)
check("TitaniumWarplate", function(b, h)
	local _, bare = battle(nil)
	near(h.maxHp, math.round(bare.maxHp * 1.04), "max HP")
	for _, effect in { "Freeze", "Slow", "Stun" } do
		sim.applyStatus(b, h.id, effect :: any, 2)
	end
	none(h, "Freeze")
	none(h, "Slow")
	status(h, "Stun", 2)
end)
check("AbsoluteZeroCannon", function(b, h, _, e, g)
	for i = 1, 6 do
		near(runner.damageScale(b, h, e, false), 1, `before attack {i}`)
		attack(b, h, e)
	end
	status(e, "Slow", 2, 0.2)
	near(runner.damageScale(b, h, e, false), 1.16, "against a Slowed enemy")
	near(runner.damageScale(b, h, g, false), 1, "against another")
	sim.applyStatus(b, g.id, "Freeze", 2)
	near(runner.damageScale(b, h, g, false), 1.16, "against a Frozen one")
end)
check("DynamoReactor", function(b, h, m)
	runner.ultimate(b, m, {})
	near(h.energy, 0, "energy after an ally's")
	runner.ultimate(b, h, {})
	near(h.energy, 16, "energy after its own")
end)
check("CrimsonOverlordArmor", function(b, h, _, e, g, i, most)
	for count = 1, 8 do
		local _, events = hit(b, h, e)
		struck(events, h, 0.55, if count % 4 == 0 then { e, g, i, most } else {})
	end
end)

-- Chapter 8.
check("HammerTacticalVest", function(b, h, _, e)
	near((hit(b, h, e)), 0, "the first hit")
	near((hit(b, h, e)), 1, "the second")
	runner.waveStart(b, {})
	near((hit(b, h, e)), 0, "the next wave's first")
end)
check("HammerPulseCarbine", function(b, h, m, e, g, i)
	kill(b, m, e)
	near((attack(b, h, i)), 1, "after an ally's kill")
	kill(b, h, g)
	for count = 1, 3 do
		near((attack(b, h, i)), if count <= 2 then 1.7 else 1, `attack {count} after its own`)
	end
end)
check("DroneCommandModule", function(b, h)
	struck(tick(b, 3.9), h, 0.55, {})
	struck(tick(b, 0.2), h, 0.55, { "any" })
end)
check("TitanAssaultPlating", function(b, h, _, e)
	near((hit(b, h, e, true)), 0.4, "a special")
	near((hit(b, h, e, false)), 1, "an attack")
end)
check("FirepowerSiegeCannon", function(b, h, _, e, _, _, most)
	for i = 1, 5 do
		local _, events = attack(b, h, e)
		struck(events, h, 0.6, if i == 5 then { most } else {})
	end
	status(most, "Burn", 4, math.round(h.attack * 0.15))
	none(e, "Burn")
end)
check("LivingLaserCore", function(b, h, _, e, g, i, most)
	struck(tick(b, 4.9), h, 0.34, {})
	struck(tick(b, 0.2), h, 0.34, { e, g, i, most })
end)
check("IronMongerWarplate", function(b, h, m, e, g)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	kill(b, m, e)
	kill(b, h, g)
	near(h.energy, 8, "energy after two")
	near(h.hp - before, 2 * math.round(h.maxHp * 0.02), "HP after two")
end)

-- The pieces of the old chapter 9, now in 9 and 10.
check("InitiatesSignet", function()
	near(startEnergy[1] - startEnergy[2], 20, "the energy it starts with over the ally's")
end)
check("JadeExecutionBlade", function(b, h, _, e)
	e.hp = e.maxHp * 0.3
	near(runner.damageScale(b, h, e, false), 1, "at 30%")
	e.hp = e.maxHp * 0.29
	near(runner.damageScale(b, h, e, false), 1.25, "at 29%")
end)
check("TenRingsSentinelArmor", function(b, h, m, e)
	m.hp = m.maxHp / 2
	near(runner.damageScale(b, e, m, false), 0.92, "the hero with the least HP")
	near(runner.damageScale(b, e, h, false), 1, "the other")
	h.hp = h.maxHp / 4
	near(runner.damageScale(b, e, h, false), 0.92, "the wearer, once it's lowest")
end)
check("ExtremisReactorCore", function(b, h, _, e)
	near(runner.damageScale(b, h, e, false), 1, "at the start")
	tick(b, 5)
	assert(math.abs(runner.damageScale(b, h, e, false) - 1.085) < 0.018, "after 5 s")
	tick(b, 10)
	near(runner.damageScale(b, h, e, false), 1.17, "at its top")
	hit(b, h, e)
	near(runner.damageScale(b, h, e, false), 1, "after a hit")
end)
check("InfernoGauntlet", function(b, h, _, e)
	attack(b, h, e)
	none(e, "Burn")
	attack(b, h, e, true)
	status(e, "Burn", 4, math.round(h.attack * 0.4))
end)
check("ExtremisOverlordArmor", function(b, h, _, e, g)
	hit(b, h, e)
	status(e, "Burn", 3, math.round(h.attack * 0.12))
	hit(b, h, g)
	none(g, "Burn")
	h.hp = math.floor(h.maxHp * 0.6)
	local before = h.hp
	tick(b, 1)
	near(h.hp, before, "HP above half")
	h.hp = math.floor(h.maxHp * 0.4)
	before = h.hp
	tick(b, 1)
	assert(math.abs(h.hp - before - h.maxHp * 0.012) <= 1, `regenerated {h.hp - before}`)
	tick(b, 1.1)
	hit(b, h, g)
	status(g, "Burn", 3)
end)
check("SovereignsTenRings", function(b, h)
	local events = {}
	runner.ultimate(b, h, events)
	struck(events, h, 0.35, table.create(10, "any"))
end)

-- Act 2's third Rare of each chapter.
check("SmugglersHeadset", function(b, h, m, e)
	runner.ultimate(b, h, {})
	near((attack(b, h, e)), 1, "after its own ultimate")
	runner.ultimate(b, m, {})
	near((attack(b, h, e)), 1.37, "after an ally's")
	near((attack(b, h, e)), 1, "the one after")
end)
check("MountainWarHorn", function(b, h, m)
	runner.waveStart(b, {})
	near(h.energy, 2, "its own energy")
	near(m.energy, 2, "the ally's energy")
	runner.waveStart(b, {})
	near(m.energy, 4, "the ally's energy a wave later")
end)
check("KineticBeads", function(b, h, m, e)
	runner.ultimate(b, m, {})
	near((attack(b, h, e)), 1, "after an ally's ultimate")
	runner.ultimate(b, h, {})
	near((attack(b, h, e)), 2.1, "after its own")
	near((attack(b, h, e)), 1, "the one after")
end)
check("ForgeWeldingMask", function(b, h, _, e, g)
	attack(b, h, e)
	status(e, "Blind", 2, 0.25)
	attack(b, h, g)
	none(g, "Blind")
	runner.waveStart(b, {})
	attack(b, h, g)
	status(g, "Blind", 2, 0.25)
end)
check("PhaseStriders", function(b, h, m)
	runner.waveStart(b, {})
	near(runner.speedScale(b, h), 1.12, "as the wave starts")
	near(runner.speedScale(b, m), 1, "the ally")
	tick(b, 3.9)
	near(runner.speedScale(b, h), 1.12, "after 3.9 s")
	tick(b, 0.3)
	near(runner.speedScale(b, h), 1, "after 4.2 s")
	runner.waveStart(b, {})
	near(runner.speedScale(b, h), 1.12, "as the next wave starts")
end)
check("SizeShiftHelmet", function(b, h)
	near(runner.dodge(b, h), 0, "at full HP")
	h.hp = h.maxHp * 0.49
	near(runner.dodge(b, h), 0.07, "at 49% HP")
end)
check("FrostbittenUshanka", function(b, h, _, e, g)
	for _, enemy in { e, g } do
		attack(b, h, enemy)
		status(enemy, "Slow", 2, 0.1)
		runner.dealt(b, h, enemy, {})
		enemy.statuses.Slow = nil
		attack(b, h, enemy)
		none(enemy, "Slow")
	end
end)
check("ArmsDealersCase", function(b, h, m, e)
	near(runner.damageScale(b, h, e, false), 1.07, "at full HP")
	near(runner.damageScale(b, m, e, false), 1, "the ally")
	h.hp = h.maxHp * 0.75
	near(runner.damageScale(b, h, e, false), 1, "at 75% HP")
end)
check("SingedFieldJacket", function(b, h, m)
	for _, effect in { "Burn", "Poison", "Wither" } do
		sim.applyStatus(b, h.id, effect :: any, 2, 1)
		sim.applyStatus(b, m.id, effect :: any, 2, 1)
		status(m, effect)
	end
	none(h, "Burn")
	none(h, "Poison")
	status(h, "Wither")
end)
check("InitiatesGi", function(b, h, _, e)
	for i = 1, 10 do
		near((hit(b, h, e)), if i % 5 == 0 then 0.5 else 1, `hit {i}`)
	end
end)

-- Act 1's new pieces, from when chapter 9 was split.
check("InnerDemonsDao", function(b, h, _, e, g, i, most)
	runner.waveStart(b, {})
	local _, events = attack(b, h, e)
	struck(events, h, 0.55, { g, i, most })
	_, events = attack(b, h, e)
	struck(events, h, 0.55, {})
	runner.waveStart(b, {})
	_, events = attack(b, h, g)
	struck(events, h, 0.55, { e, i, most })
end)
check("InnerDemonSuit", function(b, h, m, e, g)
	kill(b, m, e)
	none(h, "Guard")
	kill(b, h, g)
	status(h, "Guard", 3, 0.16)
end)
check("DemonMaskStaff", function(b, h, _, e, g)
	attack(b, h, e)
	none(e, "Despair")
	attack(b, h, e, true)
	status(e, "Despair", 1.6, 0.25)
	none(g, "Despair")
end)
check("MisterPositivesSuit", function(b, h, m, e)
	near(runner.damageScale(b, h, e, false), 1.1, "its damage at full HP")
	near(runner.damageScale(b, e, h, false), 1, "what it takes at full HP")
	near(runner.damageScale(b, m, e, false), 1, "the ally's damage")
	h.hp = h.maxHp * 0.4
	near(runner.damageScale(b, h, e, false), 1, "its damage at 40%")
	near(runner.damageScale(b, e, h, false), 0.92, "what it takes at 40%")
end)
check("OscorpKeycard", function(b, h, m, e)
	runner.dodged(b, m, e, {})
	near(h.energy, 0, "energy after an ally's dodge")
	runner.dodged(b, h, e, {})
	near(h.energy, 7, "energy after its own")
end)
check("GreenImpsSerum", function(b, h, m, e)
	near(runner.damageScale(b, h, e, false), 1.13, "its damage")
	near(runner.damageScale(b, e, h, false), 1.08, "what it takes")
	near(runner.damageScale(b, e, m, false), 1, "what the ally takes")
end)

-- Act 2's new pieces, chapter 9.
check("ExtremisInjector", function(b, h, _, e)
	h.hp = math.floor(h.maxHp / 2)
	local before = h.hp
	for i = 1, 5 do
		near(h.hp, before, `HP before attack {i}`)
		attack(b, h, e)
	end
	near(h.hp - before, math.round(h.maxHp * 0.022), "the 5th attack's heal")
end)
check("ScorchedDogTags", function(b, h, m)
	h.hp = h.maxHp * 0.4
	runner.hurt(b, h, {})
	none(h, "Regen")
	m.hp = m.maxHp * 0.6
	runner.hurt(b, m, {})
	none(m, "Regen")
	m.hp = m.maxHp * 0.4
	runner.hurt(b, m, {})
	status(m, "Regen", 4)
	none(h, "Regen")
	m.statuses.Regen = nil
	runner.hurt(b, m, {})
	none(m, "Regen")
end)
check("ContainmentVest", function(b, h, _, e, g, i, most)
	for count = 1, 6 do
		none(g, "Burn")
		hit(b, h, e)
		none(h, `Burn {count}`)
	end
	for _, enemy in { e, g, i, most } do
		status(enemy, "Burn", 3, math.round(h.attack * 0.14))
	end
end)
check("DragonfireFists", function(b, h, _, e, g)
	for count = 1, 3 do
		none(e, "Burn")
		local _, events = attack(b, h, e)
		struck(events, h, 0.55, if count == 3 then { e } else {})
	end
	status(e, "Burn", 3, math.round(h.attack * 0.15))
	none(g, "Burn")
end)

-- Chapter 10.
check("TempleGuardHalberd", function(b, h, _, _, g)
	local events = {}
	runner.enemySpecial(b, g, events)
	struck(events, h, 0.85, { g })
end)
check("JadeDragonStaff", function(b, h, m, _, _, _, most)
	h.hp, m.hp = math.floor(h.maxHp / 2), math.floor(m.maxHp / 4)
	local before = { h.hp, m.hp }
	struck(tick(b, 6.9), h, 0.9, {})
	near(m.hp, before[2], "HP before 7 s")
	struck(tick(b, 0.2), h, 0.9, { most })
	near(m.hp - before[2], math.round(m.maxHp * 0.02), "the heal on the hero with the least HP")
	near(h.hp, before[1], "the wearer's HP")
end)
check("CantosRoyalRobe", function(b, h, m, e)
	h.statuses.Shield = nil
	near(runner.damageScale(b, e, h, false), 1, "what it takes without a shield")
	runner.ultimate(b, m, {})
	none(h, "Shield")
	runner.ultimate(b, h, {})
	status(h, "Shield", nil, math.round(h.maxHp * 0.05))
	near(runner.damageScale(b, e, h, false), 0.92, "what it takes with one")
	h.statuses.Shield = nil
	runner.waveStart(b, {})
	status(h, "Shield", nil, math.round(h.maxHp * 0.05))
	none(m, "Shield")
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
		run(events, h, m, { e, g, i, most }, before)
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
cast("OmegaResonanceCannon", function(events, h, _, enemies)
	local twice = table.clone(enemies)
	table.move(enemies, 1, 4, 5, twice)
	struck(events, h, 0.9, twice)
	all(enemies, "Seal", 3)
end)
cast("GodpeakCleaver", function(events, h, _, enemies)
	-- Opening Rite answers its first hits: each enemy takes the 80% strike as well.
	assert(#strikesOf(events, h) == 8, `{#strikesOf(events, h)} strikes`)
	all(enemies, "Freeze", 0.75)
end)
cast("SpearOfTheEternalDawn", function(events, h, m, enemies, before)
	struck(events, h, 1.7, enemies)
	near(h.hp - before[1], math.round(h.maxHp * 0.06), "its heal")
	near(m.hp - before[2], math.round(m.maxHp * 0.06), "the ally's heal")
end)
cast("ThunderlashGauntlets", function(events, h, _, enemies)
	struck(events, h, 2.1, { enemies[1], enemies[4] })
	status(enemies[1], "Stun", 0.6)
	status(enemies[4], "Stun", 0.6)
	none(enemies[2], "Stun")
end)
cast("RealitySeverer", function(events, h, _, enemies)
	struck(events, h, 2.2, enemies)
	all(enemies, "ArmorBreak", 3, 0.1)
end)
cast("QuantumHornetStinger", function(events, h)
	struck(events, h, 1.1, table.create(5, "any"))
	assert(h.passive.hiddenUntil > 0, "it isn't untargetable")
end)
cast("CrimsonOverlordArmor", function(events, h, m)
	struck(events, h, 1, {})
	for _, hero in { h, m } do
		status(hero, "Guard", 4, 0.25)
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.04))
	end
end)
cast("IronMongerWarplate", function(events, h, _, enemies)
	local hits = strikesOf(events, h)
	assert(#hits == 7, `{#hits} strikes`)
	assert(hits[7].target == enemies[4].id, "the beam missed the one with the most HP")
	near(math.round(hits[7].damage / h.attack), 3, "the beam's share of attack")
end)
cast("SovereignsTenRings", function(events, h, m, enemies)
	struck(events, h, 2.4, enemies)
	for _, hero in { h, m } do
		status(hero, "Shield", nil, math.round(hero.maxHp * 0.06))
	end
end)
cast("DragonfireFists", function(events, h, _, enemies)
	local twice = table.clone(enemies)
	table.move(enemies, 1, 4, 5, twice)
	struck(events, h, 1, twice)
	all(enemies, "Burn", 4, math.round(h.attack * 0.3))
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
end
expect(count == 96, `{count} checks, not 96`)

return `{count} checks, {#failed} failed\n{table.concat(failed, "\n")}\n\n{table.concat(texts, "\n")}`
