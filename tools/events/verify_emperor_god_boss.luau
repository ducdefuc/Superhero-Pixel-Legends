-- The Emperor God fight (docs/EMPEROR_GOD.md, batch EG4). Run on a Studio playtest's Server: made-up
-- saves and seeded battles only, no player data and no live services.
-- Checks what he is (his numbers, pay, gear and odds), that the event's dates open and close him, that
-- he leaves the raid ladder, its achievements and its quest alone, that Dr Demise's own roll pays the
-- sealed hero, and that each of the three parts does what the doc says. GROUPS picks what to run:
-- "heroes" fires all 88 ultimates at his seals and "fights" plays real fights (both take a minute).
-- The numbers below are the doc's. The balance tables are tools/events/emperor_god_balance.luau's.
local GROUPS = { "data", "window", "pay", "party", "kit", "heroes", "fights" }

local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local features = replicated.Features
local Definitions = require(features.Raids.RaidsDefinitions)
local ID, HERO, EVENT = "EmperorGodBoss", "DrDemice", "EmperorGod"
local boss = Definitions.byId[ID]
if boss == nil then
	return "FAILED: Emperor God isn't a boss anyone can fight"
end
local Config = require(features.Raids.RaidsConfig)
local Rules = require(features.Raids.RaidsRules)
local LimitedEvents = require(features.Events.LimitedEvents)
local GearDefinitions = require(features.Gear.GearDefinitions)
local GearConfig = require(features.Gear.GearConfig)
local GearSources = require(features.Gear.GearSources)
local HeroDefinitions = require(features.Heroes.HeroDefinitions)
local HeroStats = require(features.Heroes.HeroStats)
local EnemyDefinitions = require(features.Enemies.EnemyDefinitions)
local RewardsConfig = require(features.Rewards.RewardsConfig)
local SpriteSheets = require(features.Sprites.SpriteSheets)
local BattleConfig = require(features.Battle.BattleConfig)
local Tradeable = require(features.Auction.Tradeable)
local Progress = require(server.PlayerData.Progress)
local RaidsProgress = require(server.Raids.RaidsProgress)
local RaidParty = require(server.Raids.RaidParty)
local RewardsProgress = require(server.Rewards.RewardsProgress)
local Armory = require(server.Gear.Armory)
local BattleSim = require(server.Battle.BattleSim)

-- Normal, Hard, Nightmare and SUPER LUCK, whose own rules are in verify_super_luck.luau.
local POWERS = { 40000, 250000, 1000000, 40000 }
local GEMS = { 30, 70, 160 }
local HERO_ONE_IN = { 999999, 666666, 333333 }
local TWINS = {
	EmperorsHand = { "DemisesGlove", "Emperor's Hand", "Golden Lightning", "Emperor's Dominion" },
	EmperorsScepter = { "DemisesStaff", "Emperor's Scepter", "Divine Arts", "Pillar of Judgement" },
	MaskOfTheEmperorGod = { "DemisesMask", "Mask of the Emperor God", "Emperor's Retort", "Godhood Unleashed" },
	EmperorsRegalia = { "DemisesPlate", "Emperor's Regalia", "Immortal Emperor", "Golden Aegis" },
	GoldenCrescent = { "DemisesAmulet", "Golden Crescent", "Imperial Malice", "Chains of Heaven" },
}
local SQUAD = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }
local dt = 1 / BattleConfig.TICK_RATE

local checks, problems, notes = 0, {}, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
	return passed
end
local function near(value, wanted, what, slack)
	check(math.abs(value - wanted) <= (slack or 1e-6), `{what}: {value}, not {wanted}`)
end
local function same(a, b)
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end
-- The event's dates, moved for one call and always put back (the battle and party code reads the clock).
local function during(startsIn, endsIn, run)
	local window = LimitedEvents[EVENT]
	local startsAt, endsAt = window.startsAt, window.endsAt
	local now = math.floor(workspace:GetServerTimeNow())
	window.startsAt, window.endsAt = now + startsIn, now + endsIn
	local ok, why = pcall(run, window)
	window.startsAt, window.endsAt = startsAt, endsAt
	if not ok then
		error(why, 0)
	end
end
local function save()
	local data = Progress.template()
	Progress.giveAllHeroes(data)
	data.gear = {}
	data.heroItems = {}
	data.settings.auto = true
	return data
end
-- A random source that gives these numbers in turn, then the last one for ever.
local function rolls(...)
	local list, index = { ... }, 0
	return {
		NextNumber = function(_, low, high)
			index = math.min(index + 1, #list)
			local value = list[index]
			return if low then low + (high - low) * value else value
		end,
		NextInteger = function(_, low, high)
			index = math.min(index + 1, #list)
			return math.min(high, low + math.floor(list[index] * (high - low + 1)))
		end,
	}
end

local groups = {}

-- What he is: a boss of the event, not of the ladder; his numbers, looks and gear.
function groups.data()
	check(#Definitions.BOSSES == 4, "the raid ladder has another boss")
	check(Definitions.rung[ID] == nil, "he has a place on the raid ladder")
	check(boss.event == EVENT and boss.hero == HERO, "he isn't the event's boss, or not Dr Demise")
	check(boss.name == "Emperor God", `he's called {boss.name}`)
	check(RewardsConfig.RAID_BOSSES == 4, "the raid achievements count him")
	check(same(Config.POWERS[ID], POWERS), "his recommended powers aren't the owner's")
	check(#Config.LEVELS[ID] == 4 and Config.LEVELS[ID][1] < Config.LEVELS[ID][3], "his shown levels")
	local enemy = EnemyDefinitions[ID]
	check(enemy ~= nil and enemy.boss and enemy.name == "Emperor God", "his enemy entry")
	check(enemy.stats.range == 30 and enemy.stats.attackInterval == 1.5, "his range and pace")
	near(enemy.stats.critChance, 0.16, "his crit")
	check(SpriteSheets.enemies[ID] ~= nil, "he has no art")
	check(SpriteSheets.backgrounds[boss.background] ~= nil, "his arena has no picture")
	for _, field in { "title", "story", "tip", "traitName", "trait", "specialName", "special", "twistName", "twist" } do
		check(typeof(boss[field]) == "string" and #boss[field] > 0, `he has no {field}`)
	end
	check(boss.last ~= nil and #boss.last.name > 0 and #boss.last.text > 0, "his third part has no name or text")
	-- What the texts tell a player is what the engine does.
	local kit = Config.KITS.EMPEROR
	local function says(text, part)
		check(string.find(text, part, 1, true) ~= nil, `a text about him doesn't say "{part}"`)
	end
	says(boss.trait, `every {kit.TRIBUTE_EVERY}th bolt takes {kit.TRIBUTE_ENERGY} energy`)
	says(
		boss.trait,
		`{math.round(kit.TRIBUTE_BONUS * 100)}% harder, up to {math.round(kit.TRIBUTE_BONUS * kit.TRIBUTE_CAP * 100)}%`
	)
	says(boss.special, `Stunned for {kit.VERDICT_STUN} s`)
	says(boss.twist, `{math.round(kit.SEAL_GUARD * 100)}% less damage`)
	says(boss.twist, `{kit.SEAL_HITS} normal hits`)
	says(
		boss.twist,
		`Stunned for {kit.BROKEN_STUN} s and takes {math.round(kit.BROKEN_TAKEN * 100)}% more damage for {kit.BROKEN_SECONDS} s`
	)
	says(boss.twist, `closes again {kit.REFORM} s later`)
	says(boss.twist, `comes every {kit.SEALED_COOLDOWN} s`)
	check(kit.BOLT_HIT[1] == 1 and kit.BOLT_HIT[2] == 2, "the text says his attacks hit twice as hard in part 2")
	check(kit.LIGHT_EVERY == 1 and kit.HOLD == 1 and kit.LIGHTS == 4, "the text says 4 diamonds, one a second")
	says(boss.last.text, `{kit.BOLT_HIT[3]}x his attack`)
	says(boss.last.text, `{kit.JUDGEMENT_HIT}x his attack to every hero`)
	says(boss.last.text, `Weaken ({math.round(kit.WEAKEN.strength * 100)}%, {kit.WEAKEN.seconds} s)`)
	check(boss.last.specialName == "Doom's Judgement", "his last ultimate isn't Doom's Judgement")
	check(#boss.items == 5, "he doesn't have five pieces")
	for index in Config.DIFFICULTIES do
		local plan = Rules.plan(boss, index)
		check(plan.raidBoss == ID and plan.hpScale > 0 and plan.attackScale > 0, "his fight at " .. index)
		local pay = Rules.pay(boss, index)
		check(pay.gems == GEMS[index], `a win on {index} pays {pay.gems} gems`)
		local first = Rules.pay(Definitions.BOSSES[1], index)
		check(same(pay, first), `his pay on {index} isn't the raids' own`)
	end
	for _, piece in boss.items do
		local twin = TWINS[piece.id]
		if not check(twin ~= nil, "a piece the doc doesn't have: " .. piece.id) then
			continue
		end
		local base, made = GearDefinitions[twin[1]], GearDefinitions[piece.id]
		if not check(made ~= nil, `{piece.id} isn't in the game`) then
			continue
		end
		check(made.name == twin[2], `{piece.id} is called {made.name}`)
		check(made.passive.name == twin[3] and made.ability.name == twin[4], `{piece.id}'s passive and ability names`)
		check(made.rarity == base.rarity and made.rarity == piece.rarity, `{piece.id}'s rarity`)
		for _, field in { "slot", "act", "main", "favored" } do
			check(made[field] == base[field], `{piece.id}'s {field} isn't {twin[1]}'s`)
		end
		check(same(made.passive.blocks, base.passive.blocks), `{piece.id}'s passive isn't {twin[1]}'s`)
		check(
			same(made.ability.effects, base.ability.effects) and made.ability.cooldown == base.ability.cooldown,
			`{piece.id}'s ability isn't {twin[1]}'s`
		)
		check(SpriteSheets.gear[piece.id] ~= nil, `{piece.id} has no picture`)
		check(Definitions.byPiece[piece.id] == boss, `{piece.id} isn't known as his`)
		local source = GearSources.of(piece.id)
		check(source ~= nil and source.boss == ID and source.mode ~= "RAIDS", `{piece.id} doesn't say it's the event's`)
	end
end

-- The event's dates open and close him, and a win opens the next difficulty of him alone.
function groups.window()
	local window = LimitedEvents[EVENT]
	local raids = Rules.newSave()
	local function open(index, now)
		return (Rules.open(raids, ID, index, now))
	end
	check(not open(1, window.startsAt - 1), "he's open before the event")
	check(open(1, window.startsAt), "he isn't open as the event starts")
	check(open(1, window.endsAt - 1), "he isn't open in the event's last second")
	check(not open(1, window.endsAt), "he's open after the event")
	local _, why = Rules.open(raids, ID, 1, window.endsAt)
	check(why == "THE EVENT IS OVER", `after the event it says {why}`)
	local now = window.startsAt
	check(not open(2, now) and not open(3, now), "a harder one is open at the start")
	check(open(4, now) and not open(5, now), "SUPER LUCK isn't open at the start, or there's a fifth")
	raids.highest[ID] = 1
	check(open(2, now) and not open(3, now), "a Normal win doesn't open Hard alone")
	raids.highest[ID] = 2
	check(open(3, now), "a Hard win doesn't open Nightmare")
	raids.highest[ID] = 3
	check(not Rules.open(raids, Definitions.BOSSES[2].id, 1), "beating him opens a raid")
	check(Rules.open(raids, Definitions.BOSSES[1].id, 1), "the first raid isn't open")
	-- The save keeps his wins, through a load too, and drops nonsense.
	raids.wins[Rules.key(ID, 2)] = 7
	raids.wins["Nobody/Normal"] = 3
	raids.highest[ID] = 9
	raids.pending = { { gearId = "EmperorsHand", quality = 0.5 }, { gearId = "Nothing", quality = 0.5 } }
	local loaded = Rules.normalize(raids, {})
	check(loaded.wins[Rules.key(ID, 2)] == 7 and loaded.highest[ID] == 3, "his wins don't survive a load")
	check(loaded.wins["Nobody/Normal"] == nil, "a made-up boss survives a load")
	check(#loaded.pending == 1, "his waiting piece doesn't survive a load")
	-- The server asks the same rules.
	local data = save()
	during(-60, 60, function()
		check(RaidsProgress.prepare(data, ID, "Normal", SQUAD) ~= nil, "a player can't start him in the event")
		check(RaidsProgress.prepare(data, ID, "Hard", SQUAD) == nil, "a new player can start Hard")
	end)
	during(-60, 0, function()
		check(RaidsProgress.prepare(data, ID, "Normal", SQUAD) == nil, "a player can start him after the event")
	end)
end

-- A win's pay, the gear's odds and Dr Demise's own roll, and what a win must leave alone.
function groups.pay()
	for index in Config.DIFFICULTIES do
		local chances = Rules.dropChances(boss, index)
		for _, piece in boss.items do
			near(chances[piece.id], Config.ODDS[index][piece.rarity], `{piece.id}'s odds on {index}`, 1e-12)
		end
		local chance = 1 / HERO_ONE_IN[index]
		near(Rules.heroChance(boss, index), chance, `Dr Demise's chance on {index}`, 1e-15)
		check(Rules.rollHero(boss, index, rolls(chance * 0.999)) == HERO, `the lucky roll on {index} gives no hero`)
		check(Rules.rollHero(boss, index, rolls(chance * 1.001)) == nil, `an unlucky roll on {index} gives him`)
		for _, raid in Definitions.BOSSES do
			check(Rules.heroChance(raid, index) == 0, `{raid.id} can drop a hero`)
			check(Rules.rollHero(raid, index, rolls(0)) == nil, `{raid.id} dropped a hero`)
		end
	end
	local function win(data, index, rng, options)
		local run = { boss = boss, difficulty = index, squad = SQUAD, settled = false }
		for key, value in options or {} do
			run[key] = value
		end
		return RaidsProgress.finish(data, run, true, 20, 0, rng), run
	end
	-- An ordinary win: no gear (0.9), no hero (0.9).
	local data = save()
	local won, before = data.raids.won, data.gems
	local measures = {}
	for _, measure in { "raidsWon", "raidBosses", "raidTop" } do
		measures[measure] = RewardsProgress.measure(data, measure)
	end
	local tracked = data.rewards.stats.raidWins or 0
	for index in Config.DIFFICULTIES do
		local result, run = win(data, index, rolls(0.9))
		check(result.won and result.gems == GEMS[index] and result.hero == nil, `the pay of a win on {index}`)
		check(result.drop == nil, "a roll of 0.9 dropped a piece")
		check(RaidsProgress.finish(data, run, true, 20, 0, rolls(0.9)) == nil, "a win is paid twice")
	end
	check(data.gems == before + 260, "the gems don't add up")
	check(data.raids.highest[ID] == 3 and data.raids.wins[Rules.key(ID, 3)] == 1, "his wins aren't counted")
	check(data.raids.won == won, "RAIDS WON counts him")
	check((data.rewards.stats.raidWins or 0) == tracked, "the raid quest counts him")
	for measure, value in measures do
		check(RewardsProgress.measure(data, measure) == value, `the {measure} achievement counts him`)
	end
	-- A win opens his next difficulty, and says so while the event runs.
	during(-60, 60, function()
		local fresh = save()
		local result = win(fresh, 1, rolls(0.9))
		check(#result.opened == 1 and result.opened[1] == Rules.key(ID, 2), "a Normal win doesn't say Hard opened")
	end)
	-- A fight still going at the end is paid.
	during(-60, 0, function()
		local late = save()
		local result = win(late, 1, rolls(0.9))
		check(result ~= nil and result.gems == GEMS[1], "a win just after the event isn't paid")
	end)
	-- The hero, on top of whatever else dropped: gear, a full bag and AUTO's waiting piece.
	local lucky = save()
	local result = win(lucky, 3, rolls(0.9, 0))
	check(result.hero == HERO and lucky.heroItems[HERO].earned == 1, "the hero doesn't reach the bag")
	check(lucky.heroes[HERO] ~= nil and result.drop == nil, "the hero roll gave a piece")
	win(lucky, 3, rolls(0.9, 0))
	check(lucky.heroItems[HERO].earned == 2, "a second one doesn't stack")
	local both = save()
	-- Piece, hero, then the piece's quality.
	result = win(both, 3, rolls(0, 0, 0.5))
	check(result.hero == HERO and both.heroItems[HERO].earned == 1, "no hero when a piece drops too")
	check(result.drop ~= nil and #both.gear == 1, "no piece when the hero drops too")
	local full = save()
	for _ = 1, GearConfig.BAG do
		Armory.give(full, "EmperorsHand", 0.5)
	end
	result = win(full, 3, rolls(0, 0, 0.5), { repeated = true })
	check(result.pending ~= nil and #full.raids.pending == 1, "AUTO's piece isn't kept when the bag is full")
	check(result.hero == HERO and full.heroItems[HERO].earned == 1, "a full gear bag loses the hero")
	-- 2x Gear & Boss Drops doubles the gear, never him.
	local doubled = save()
	doubled.passes.DoubleDrops = "Test"
	local between = 1.5 / HERO_ONE_IN[3]
	check(win(doubled, 3, rolls(0.9 * Config.ODDS[3].Mythic, 0.9)).drop ~= nil, "the pass doesn't double the gear")
	check(win(doubled, 3, rolls(0.9, between)).hero == nil, "2x Gear & Boss Drops doubles the hero's chance")
	-- A loss costs and pays nothing.
	local lost = save()
	local gems = lost.gems
	local run = { boss = boss, difficulty = 1, squad = SQUAD, settled = false }
	result = RaidsProgress.finish(lost, run, false, 20, 4, rolls(0), { hp = 30, maxHp = 100 })
	check(result.gems == 0 and result.hero == nil and lost.gems == gems, "a loss pays")
	check(result.bossLeft == 30 and next(lost.heroItems) == nil, "a loss gives the hero")
	-- He can be traded and auctioned like any sealed hero.
	local listed = false
	for _, item in Tradeable.list(lucky) do
		listed = listed or item.id == HERO
	end
	check(listed, "the sealed hero can't be sold in the Auction House")
end

-- A party of two: only while the event runs, AUTO stops when it ends, and each member rolls alone.
function groups.party()
	local data, last = { save(), save() }, { {}, {} }
	for _, one in data do
		Progress.maxEverything(one)
		one.gear = {}
		one.settings.auto = true
		one.raids.auto = true
	end
	local heard = {}
	local party = RaidParty.new({
		get = function(id)
			return data[id]
		end,
		available = function()
			return true
		end,
		admin = function()
			return false
		end,
		name = function(id)
			return "Member" .. id
		end,
		send = function(id, key, value)
			last[id][key] = value
		end,
		restore = function() end,
		changed = function() end,
		ultimate = function() end,
		force = function()
			return nil
		end,
		began = function() end,
		ended = function() end,
		heroDropped = function(id, heroId)
			table.insert(heard, { id, heroId })
		end,
	})
	during(-60, 0, function()
		local ok, why = party.request(1, "Create", ID, "Normal")
		check(not ok and why == "THE EVENT IS OVER", "a party can be made after the event")
	end)
	during(-60, 600, function(window)
		check((party.request(1, "Create", ID, "Normal")), "a party can't be made in the event")
		check((party.request(2, "Join", 1)), "nobody can join it")
		for slot, heroId in SQUAD do
			check((party.request(if slot > 2 then 2 else 1, "Place", slot, heroId)), "no place for " .. heroId)
		end
		party.request(1, "Pet", 1)
		for id = 1, 2 do
			party.request(id, "Ready", true)
		end
		local ok, why = party.request(1, "Start")
		if not check(ok, `the party can't start: {why}`) then
			return
		end
		local function untilResult()
			last[1].RaidResult = nil
			for _ = 1, 6000 do
				party.step(0.1)
				if last[1].RaidResult then
					return last[1].RaidResult
				end
			end
			error("the party's fight never ended")
		end
		local result = untilResult()
		check(result.won and result.boss == ID and last[2].RaidResult.won, "a maxed party lost on Normal")
		check(last[1].RaidAgain ~= nil, "AUTO doesn't go again in the event")
		-- The event ends in the middle of the next fight: that one is paid, and AUTO stops.
		party.step(Config.PARTY_COUNTDOWN + 0.1)
		window.endsAt = math.floor(workspace:GetServerTimeNow())
		last[1].RaidAgain, last[1].AutoRaidStopped = nil, nil
		result = untilResult()
		check(result.won and result.gems > 0, "the last fight isn't paid")
		check(
			last[1].RaidAgain == nil and last[1].AutoRaidStopped == "THE EVENT IS OVER",
			"AUTO goes on after the event"
		)
	end)
	check(#heard == 0, "a hero was announced that nobody won")
end

-- His kit, part by part, against heroes that don't attack on their own.
local function step(battle, seconds)
	local list, deadline = {}, battle.elapsed + seconds
	for _ = 1, (seconds + 60) / dt do
		for _, event in BattleSim.step(battle, dt) do
			table.insert(list, event)
		end
		if battle.elapsed >= deadline - 1e-5 then
			return list
		end
	end
	error(`the battle stalled ({battle.phase}, {battle.elapsed} s of {deadline})`)
end
local function cues(events, name)
	local found = {}
	for _, event in events do
		if event.kind == "RaidCue" and event.what == name then
			table.insert(found, event)
		end
	end
	return found
end
local function arena(ids, ascended)
	local team = {}
	for slot, id in ids or SQUAD do
		team[slot] = { id = id, slot = slot, level = 60, grade = 2, ascended = ascended }
	end
	local battle = BattleSim.new(team, Random.new(2026), 1, true, nil, Rules.plan(boss, 1))
	local him = battle.raid.boss
	for _, fighter in battle.fighters do
		fighter.cooldown = 1000
		fighter.critChance = 0
		fighter.dodge = 0
		fighter.energyRate = 0
		fighter.chargeInterval = 0
		fighter.lifesteal = 0
		fighter.damageCut = 0
		fighter.energy = 0
		fighter.maxHp = 1000000
		fighter.hp = fighter.maxHp
		fighter.attack = 1000
	end
	him.specialTimer = 1000
	step(battle, 2)
	-- No spread and no luck from here: every roll is the middle one.
	battle.rng = rolls(0.5)
	return battle, battle.raid.view, him, battle.fighters
end
-- One normal attack from a hero, and what that hit alone took off him.
local function swing(battle, hero, him)
	-- Nicholas Furios' Marked Target would add its Armor break.
	him.statuses.ArmorBreak = nil
	hero.cooldown = 0
	local events = step(battle, dt)
	hero.cooldown = 1000
	local lost = 0
	for _, event in events do
		if
			event.kind == "Hit"
			and event.target == him.id
			and event.source == hero.id
			and not event.status
			and not event.passive
		then
			lost += event.damage
		end
	end
	return lost, events
end
local function bolt(battle, him)
	him.cooldown = 0
	local events = step(battle, dt)
	him.cooldown = 1000
	return events
end
local function ultimate(battle, hero, seconds)
	hero.energy = 100
	assert(BattleSim.requestUltimate(battle, hero.id), hero.defId .. " can't cast")
	return step(battle, seconds or 1)
end
-- Brings him to the line with one blow far bigger than his HP, and waits out the switch.
local function toLine(battle, him, hero, wait)
	local attack = hero.attack
	hero.attack = 1e12
	local events = select(2, swing(battle, hero, him))
	hero.attack = attack
	-- A Wither from a blow that big would fell him on its own.
	table.clear(him.statuses)
	if wait then
		for _, event in step(battle, 1.5) do
			table.insert(events, event)
		end
	end
	return events
end

-- The numbers below are the tuned ones in docs/EMPEROR_GOD.md, "His kit".
function groups.kit()
	local ranged = 4
	-- What one bolt does in part 1, to compare the later parts' with.
	local first = 0
	-- Part 1: Tribute.
	do
		local battle, view, him, team = arena()
		check(view.part == 1 and view.seals == 0 and view.lit == 0 and view.tribute == 0, "the fight's first state")
		check(BattleSim.snapshot(battle).stage.raidState.part == 1, "a rejoining player doesn't see the part")
		check(not BattleSim.applyStatus(battle, him.id, "Stun", 3), "a hero can stun him")
		local front = team[1]
		front.energy = 50
		for _ = 1, 3 do
			bolt(battle, him)
		end
		check(front.energy == 50 and view.tribute == 0, "he takes energy before his 4th bolt")
		local events = bolt(battle, him)
		check(
			front.energy == 40 and view.tribute == 1,
			`his 4th bolt left {front.energy} energy, {view.tribute} Tributes`
		)
		check(#cues(events, "Tribute") == 1, "the screen isn't told of a Tribute")
		front.energy = 0
		for _ = 1, 4 do
			bolt(battle, him)
		end
		check(view.tribute == 1, "an empty bar pays")
		front.energy = 1000
		for _ = 1, 24 do
			bolt(battle, him)
		end
		check(view.tribute == 5, `he holds {view.tribute} Tributes, not 5`)

		-- The Verdict: 2 s after the cast, 1.6x and 8% more for each Tribute.
		local function verdict()
			local hp = {}
			for slot = 1, 4 do
				team[slot].hp = 900000 - slot * 1000
				hp[slot] = team[slot].hp
			end
			team[3].hp, hp[3] = 950000, 950000
			him.specialTimer = 0
			-- The first tick starts his cut-in, the second is the one after it.
			local cast = step(battle, dt * 2)
			check(him.specialTimer > 10.5 and him.specialTimer <= 11, `his Verdict comes again in {him.specialTimer} s`)
			local early = step(battle, 1.8)
			check(#cues(early, "Verdict") == 0 and team[1].hp == hp[1], "the seal bursts too soon")
			local late = step(battle, 0.3)
			check(#cues(late, "Verdict") == 1, "the seal doesn't burst after 2 s")
			check(team[3].statuses.Stun ~= nil, "the hero with the most HP isn't Stunned")
			check(team[1].statuses.Stun == nil and team[2].statuses.Stun == nil, "another hero is Stunned")
			local lost = {}
			for slot = 1, 4 do
				lost[slot] = hp[slot] - team[slot].hp
				check(lost[slot] > 0, "his Verdict missed a hero")
			end
			local timer = team[3].statuses.Stun and team[3].statuses.Stun.timer or 0
			check(timer > 1.6 and timer <= 2, `the Stun lasts {timer} s`)
			return lost, cast
		end
		local fed = verdict()
		check(view.tribute == 0, "the Tributes aren't spent")
		step(battle, 3)
		local plain = verdict()
		for slot = 1, 4 do
			near(fed[slot] / plain[slot], 1.4, "5 Tributes on his Verdict", 0.01)
		end
		local hit = team[1].hp
		him.attacks = 0
		bolt(battle, him)
		first = hit - team[1].hp
		near(plain[1] / first, 1.6, "his Verdict against a bolt", 0.01)
	end

	-- The switch: his HP stops, nothing hurts him for 1.5 s, and the heroes keep their energy.
	do
		local battle, view, him, team = arena()
		local whole = swing(battle, team[ranged], him)
		check(whole > 0, "a hero can't hurt him")
		team[2].energy = 60
		local events = toLine(battle, him, team[ranged], false)
		near(him.hp, him.maxHp * 0.5, "his HP at the first line", 1)
		check(view.part == 2 and view.twisted and view.seals == 4, "part 2 doesn't start at half HP")
		check(#cues(events, "Part") == 1, "the screen isn't told of part 2")
		check((swing(battle, team[ranged], him)) == 0, "he can be hurt during the switch")
		check(#bolt(battle, him) >= 0 and him.attacks == 0, "he attacks during the switch")
		check(team[2].energy == 60, "the switch costs energy")
		-- An ultimate asked for now waits, instead of being wasted.
		team[3].energy = 100
		BattleSim.requestUltimate(battle, team[3].id)
		local waiting = step(battle, 0.8)
		check(team[3].energy == 100 and #waiting >= 0, "an ultimate is wasted on the switch")
		step(battle, 2.5)
		check(team[3].energy == 0 and view.seals == 3, "the ultimate that waited doesn't break a seal")

		-- Part 2: four seals, 15% each.
		battle, view, him, team = arena()
		whole = swing(battle, team[ranged], him)
		toLine(battle, him, team[ranged], true)
		local shares = { [4] = 0.4, [3] = 0.55, [2] = 0.7, [1] = 0.85 }
		for seal = 4, 1, -1 do
			for hit = 1, 10 do
				check(view.seals == seal, `{view.seals} seals after {hit - 1} hits on one of {seal}`)
				local lost = swing(battle, team[ranged], him)
				near(lost / whole, shares[seal], `damage through {seal} seals`, 0.002)
				if hit < 10 and seal == 4 then
					-- What burns him or a passive's extra hit doesn't count.
					BattleSim.applyStatus(battle, him.id, "Burn", 1, 0.01, team[1].id)
				end
			end
		end
		local broke = battle.elapsed
		check(view.seals == 0 and view.open, "breaking the last seal doesn't open him")
		check(him.statuses.Stun ~= nil, "he isn't Stunned when the ring breaks")
		near((swing(battle, team[ranged], him)) / whole, 1.3, "damage while he's open", 0.002)
		local attacks = him.attacks
		him.cooldown = 0
		step(battle, 1.6)
		check(him.attacks == attacks, "he attacks while Stunned")
		step(battle, 0.5)
		check(him.attacks > attacks and him.statuses.Stun == nil, "his Stun doesn't end after 2 s")
		him.cooldown = 1000
		him.specialTimer = 3
		step(battle, 4.2)
		check(not view.open, "he's open for longer than 6 s")
		near((swing(battle, team[ranged], him)) / whole, 1, "damage after he closes", 0.002)
		local quiet = step(battle, 2)
		check(him.specialTimer == 3 and #cues(quiet, "Verdict") == 0, "his Verdict's clock runs with no seal standing")
		check(view.seals == 0, "the ring closes again too soon")
		repeat
			step(battle, dt)
		until view.seals > 0 or battle.elapsed > 60
		check(view.seals == 4, "the ring doesn't close again")
		near(battle.elapsed - broke, 9, "seconds from the broken ring to the next", 0.3)
		check(him.specialTimer <= 1, `the ring closes and his Verdict comes in {him.specialTimer} s, not 1`)
		him.specialTimer = 0
		step(battle, dt * 2)
		check(
			him.specialTimer > 4.5 and him.specialTimer <= 5,
			`with seals up his Verdict comes in {him.specialTimer} s`
		)
		step(battle, 2.2)
		local energy = team[1].energy
		team[1].energy = 80
		for _ = 1, 8 do
			bolt(battle, him)
		end
		check(team[1].energy == 80 and view.tribute == 0, "he still takes energy in part 2")
		team[1].hp = team[1].maxHp
		him.specialTimer = 1000
		step(battle, 2.2)
		local whole2 = team[1].hp
		bolt(battle, him)
		near((whole2 - team[1].hp) / first, 2, "a bolt in part 2 against one in part 1", 0.01)
		team[1].energy = energy
		ultimate(battle, team[3], 1)
		check(view.seals == 3, "an ultimate doesn't break a seal at once")
	end

	-- Part 3: the count, Doom's Judgement and how ultimates hold it back.
	do
		local function last()
			local battle, view, him, team = arena()
			local whole = swing(battle, team[ranged], him)
			toLine(battle, him, team[ranged], true)
			-- One blow stops at the next line too, from the first part's line and through the seals.
			toLine(battle, him, team[ranged], false)
			near(him.hp, him.maxHp * 0.25, "his HP at the second line", 1)
			check(view.part == 3 and view.seals == 0 and not view.open, "part 3 doesn't start at a quarter of his HP")
			check((swing(battle, team[ranged], him)) == 0, "he can be hurt during the second switch")
			step(battle, 1.4)
			return battle, view, him, team, whole
		end
		local battle, view, him, team, whole = last()
		near((swing(battle, team[ranged], him)) / whole, 1, "damage in part 3", 0.002)
		check(view.lit == 0, "a diamond is lit from the start")
		local start = battle.elapsed
		local seen = {}
		local judged = nil
		local hp = team[2].hp
		for _ = 1, 100 do
			local events = step(battle, dt)
			if view.lit > 0 and not seen[view.lit] then
				seen[view.lit] = battle.elapsed - start
			end
			if #cues(events, "Judgement") > 0 then
				judged = battle.elapsed - start
				break
			end
		end
		for lit = 1, 3 do
			check(seen[lit] ~= nil, `diamond {lit} never lights`)
		end
		near((seen[2] or 0) - (seen[1] or 0), 1, "seconds between two diamonds", 0.11)
		near((seen[3] or 0) - (seen[2] or 0), 1, "seconds between two diamonds", 0.11)
		check(judged ~= nil and judged > 3.7 and judged < 4.6, `Doom's Judgement came after {judged} s`)
		local hit = hp - team[2].hp
		check(view.lit == 0, "the diamonds don't go dark after it")
		local weak = team[2].statuses.Weaken
		check(weak ~= nil and math.abs(weak.value - 0.3) < 1e-6, "it doesn't Weaken 30%")
		check(weak ~= nil and weak.timer > 4.5 and weak.timer <= 5, "it doesn't Weaken for 5 s")
		check(team[2].statuses.Seal == nil and team[2].statuses.Stun == nil, "it Seals or Stuns")
		-- Against one of his own bolts, on whoever it falls.
		step(battle, 1)
		local sum = 0
		for slot = 1, 4 do
			sum += team[slot].hp
		end
		bolt(battle, him)
		for slot = 1, 4 do
			sum -= team[slot].hp
		end
		near(sum / first, 2.5, "a comet against a bolt in part 1", 0.01)
		near(hit / first, 3, "Doom's Judgement against a bolt in part 1", 0.02)

		-- Nobody casts for 30 s: no Verdict, and one Judgement about every 4 s.
		battle, view, him, team = last()
		him.specialTimer = 0
		local count, verdicts = 0, 0
		for _, event in step(battle, 34) do
			if event.kind == "RaidCue" then
				count += if event.what == "Judgement" then 1 else 0
				verdicts += if event.what == "Verdict" then 1 else 0
			end
		end
		check(verdicts == 0, "he still casts his Verdict in part 3")
		check(count >= 7 and count <= 9, `{count} Judgements in 34 s with nobody casting`)

		-- An ultimate with a diamond lit puts it out and stops the count for 1 s; two at once don't add up.
		battle, view, him, team = last()
		repeat
			step(battle, dt)
		until view.lit == 2
		local events = ultimate(battle, team[3], 0.3)
		check(#cues(events, "PutOut") == 1 and view.lit == 1, `an ultimate leaves {view.lit} of 2 diamonds lit`)
		local from = battle.elapsed
		repeat
			step(battle, dt)
		until view.lit == 2 or battle.elapsed > from + 10
		local held = battle.elapsed - from
		check(held > 1.5 and held <= 2.1, `the next diamond took {held} s after one was put out`)
		-- With none lit an ultimate only does its damage: the count goes on.
		battle, view, him, team = last()
		local health = him.hp
		from = battle.elapsed
		ultimate(battle, team[3], 0.3)
		check(him.hp < health and view.lit == 0, "an ultimate with none lit does no damage")
		repeat
			step(battle, dt)
		until view.lit == 1 or battle.elapsed > from + 10
		check(battle.elapsed - from < 1.4, `an ultimate with none lit stopped the count: {battle.elapsed - from} s`)

		-- His comets fall on anyone, Taunt or not.
		battle, view, him, team = last()
		battle.rng = Random.new(5)
		local struck = {}
		for _ = 1, 40 do
			BattleSim.applyStatus(battle, team[1].id, "Taunt", 5)
			for _, event in bolt(battle, him) do
				if event.kind == "Hit" and event.source == him.id and not event.ultimate then
					struck[event.target] = (struck[event.target] or 0) + 1
				end
			end
		end
		for slot = 1, 4 do
			local times = struck[team[slot].id] or 0
			check(times >= 3 and times <= 20, `{times} of 40 comets fell on hero {slot}`)
		end
		-- He can fall, and the raid is won.
		him.hp = 1
		local over = false
		team[ranged].cooldown = 0
		-- Not step(): the clock stands still once the fight is over.
		for _ = 1, 30 do
			for _, event in BattleSim.step(battle, dt) do
				over = over or (event.kind == "StageOver" and event.won)
			end
		end
		check(over, "he doesn't fall at the end")
	end
	-- The admin tools' win still ends the fight from any part.
	local battle = arena()
	check(BattleSim.clearEnemies(battle), "RaidWin does nothing")
	local over = false
	for _, event in BattleSim.step(battle, dt) do
		over = over or (event.kind == "StageOver" and event.won)
	end
	check(over, "RaidWin doesn't win")
end

-- Every hero's ultimate against his seals: one that reaches him breaks one seal, never two.
function groups.heroes()
	local reached, support = 0, {}
	local ids = {}
	for id in HeroDefinitions do
		table.insert(ids, id)
	end
	table.sort(ids)
	for index, id in ids do
		for _, ascended in { false, true } do
			if ascended and not HeroStats.canAscend(id) then
				continue
			end
			local others = {}
			for _, other in SQUAD do
				if other ~= id and #others < 3 then
					table.insert(others, other)
				end
			end
			local battle, view, him, team = arena({ id, others[1], others[2], others[3] }, ascended)
			toLine(battle, him, team[4], true)
			local hits, landed = 0, false
			local ok, events = pcall(ultimate, battle, team[1], 7)
			if not check(ok, `{id}: {events}`) then
				continue
			end
			for _, event in events do
				if
					event.kind == "Hit"
					and event.target == him.id
					and event.source == team[1].id
					and not event.status
				then
					if event.ultimate then
						landed = true
					elseif not event.passive then
						hits += 1
					end
				end
			end
			local name = id .. (if ascended then " ascended" else "")
			if landed then
				reached += 1
				check(view.seals == 3 or hits >= 7, `{name}: {view.seals} seals after one ultimate`)
			else
				check(view.seals >= 3, `{name}: {view.seals} seals after an ultimate that never hit him`)
				table.insert(support, name .. (if view.seals == 3 then " (breaks one)" else ""))
			end
			check(view.seals >= 3 or hits >= 7, `{name} broke more than one seal at once`)
		end
		if index % 8 == 0 then
			task.wait()
		end
	end
	check(reached > 60, `only {reached} ultimates hit him`)
	table.insert(notes, `{reached} ultimates hit him; without a hit: {table.concat(support, ", ")}`)
end

-- Real fights at his recommended powers, on AUTO: won, with all three parts in every one.
function groups.fights()
	local Pets = require(features.Pets.PetStats)
	local roster = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }
	local kits = {
		{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
		{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
		{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
		{ "DrSquidsMechanicalArms" },
	}
	-- For the last power, which needs more than Mythic gear: the Divine benchmark of tools/raids/balance.luau.
	local top = { "GauntletTitan", "InfinityMadRobot", "Athena", "DrDemice" }
	local divine = {
		{ "AbsoluteMeasureOfCreation", "ArmorOfAbsoluteConsensus", "AbsoluteCosmosAstrolabe" },
		{ "TheFinalEquation", "GalacticAssimilationAegis", "EyeOfInfiniteWorlds" },
		{ "SpearOfCosmicPerfection", "ArmorOfTheSilentCosmos", "SingularitySpecimenVault" },
		{ "FinalJudgment", "DemisesMask", "EyeOfInfiniteWorlds" },
	}
	local pet = { petId = "Allyoth", quality = 1, stars = 5 }
	local passive = Pets.passive(pet.petId, pet.quality, pet.stars)
	local function squad(ids, gear, level)
		local data = Progress.template()
		Progress.maxEverything(data)
		data.gear = {}
		local team, power = {}, 0
		for slot, id in ids do
			data.emblems[id] = "Avengers"
			data.heroes[id].level = level
			for _, gearId in gear[slot] do
				local piece = assert(Armory.give(data, gearId, 1), "no " .. gearId)
				piece.hero, piece.level = id, 10
			end
			local member = assert(Progress.battleMember(data, id, slot), "no " .. id)
			power += HeroStats.power(id, level, member.grade, HeroStats.addBonuses(member.gear, passive))
			team[slot] = member
		end
		return team, power
	end
	for index, target in POWERS do
		local ids, gear = roster, kits
		if index == 3 then
			ids, gear = top, divine
		end
		local team, power = nil, 0
		for level = 1, HeroStats.MAX_LEVEL do
			local tried, score = squad(ids, gear, level)
			if team == nil or math.abs(score - target) < math.abs(power - target) then
				team, power = tried, score
			end
			if score >= target then
				break
			end
		end
		-- At the recommended power a win is likely on Normal and Hard. On Nightmare this squad beats the
		-- four raids' bosses in 28 of 64 AUTO fights (emperor_god_balance.luau), so there it must win some.
		local wins, seeds = 0, 12
		for seed = 1, seeds do
			local battle = BattleSim.new(team, Random.new(seed), 1, true, pet, Rules.plan(boss, index))
			battle.auto = true
			local parts, over = { [battle.raid.view.part] = true }, nil
			for _ = 1, math.ceil(600 / dt) do
				for _, event in BattleSim.step(battle, dt) do
					if event.kind == "RaidState" then
						parts[event.state.part] = true
					elseif event.kind == "StageOver" then
						over = event
					end
				end
				if over then
					break
				end
			end
			check(over ~= nil, `seed {seed} at power {target} never ends`)
			if over and over.won then
				wins += 1
				check(parts[1] and parts[2] and parts[3], `seed {seed} at power {target} skipped a part`)
			end
			task.wait()
		end
		table.insert(notes, `power {target}: {wins} of {seeds} won by a squad of {math.round(power)}`)
		check(wins >= (if index < 3 then seeds * 0.75 else seeds * 0.25), `{wins} of {seeds} won at power {target}`)
	end
end

for _, name in GROUPS do
	local ok, why = pcall(groups[name])
	if not ok then
		table.insert(problems, `{name} stopped: {why}`)
	end
end
local text = if #problems == 0
	then `OK: {checks} checks`
	else `FAILED {#problems} of {checks}:\n` .. table.concat(problems, "\n", 1, math.min(#problems, 40))
return text .. (if #notes > 0 then "\n" .. table.concat(notes, "\n") else "")
