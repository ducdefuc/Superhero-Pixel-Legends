-- The rebalance's settings (docs/CONTENT_REBALANCE.md): CB3 (Celestial Rush and the WIN A RAID daily quest),
-- CB4 (Raids), CB5 (Origin Boss), CB6 (Story's powers and its unlock) and CB7 (the World Boss's growth and bag
-- steps, Infinite's gems, REACH WAVE 150). Run on a Studio playtest server
-- (execute_luau, Server); synthetic saves only. Returns one line per check. Who wins the fights is
-- tools/battle/modes.luau.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local rush = require(f.BossRush.BossRushDefinitions)
local rewards = require(f.Rewards.RewardsConfig)
local heroStats = require(f.Heroes.HeroStats)
local storyConfig = require(f.Story.StoryConfig)
local story = require(f.Story.StoryRules)
local stages = require(f.Story.StoryDefinitions)
local raids = require(f.Raids.RaidsDefinitions)
local raidConfig = require(f.Raids.RaidsConfig)
local raidRules = require(f.Raids.RaidsRules)
local originConfig = require(f.OriginBoss.OriginBossConfig)
local originRules = require(f.OriginBoss.OriginBossRules)
local origins = require(f.OriginBoss.OriginBossDefinitions)
local worldConfig = require(f.WorldBoss.WorldBossConfig)
local worldRules = require(f.WorldBoss.WorldBossRules)
local playerConfig = require(f.PlayerData.PlayerDataConfig)
local progress = require(server.PlayerData.Progress)
local raidsProgress = require(server.Raids.RaidsProgress)
local rewardsProgress = require(server.Rewards.RewardsProgress)

local lines: { string } = {}
local failed = 0
local function check(name: string, run: () -> ())
	local ok, why = pcall(run)
	if not ok then
		failed += 1
	end
	table.insert(lines, if ok then `ok      {name}` else `FAILED  {name}: {why}`)
end
local function same(got: any, want: any, what: string)
	assert(got == want, `{what} is {got}, not {want}`)
end
local function near(got: number, want: number, what: string)
	assert(math.abs(got - want) <= 1e-6 * math.abs(want), `{what} is {got}, not {want}`)
end
-- The level the screens show for a recommended power: Story's rule, turned round.
local function levelFor(power: number): number
	local strength = 4 * (power / (4 * heroStats.POWER_SCALE)) ^ (1 / heroStats.POWER_CURVE)
	return math.round(1 + math.log(strength / storyConfig.RECOMMENDED_POWER) / math.log(storyConfig.POWER_GROWTH))
end
-- BossScaling's growth from its 30,000 reference.
local function strengthAt(power: number): number
	return (power / 30000) ^ (1 / heroStats.POWER_CURVE)
end

-- CB3.
check("Rush: ten even steps from 1,000,000 to 1,500,000", function()
	for index, boss in rush.BOSSES do
		same(boss.power, math.round((1e6 + 5e5 * (index - 1) / 9) / 1000) * 1000, boss.name)
	end
end)
check("Rush: levels by the Story and Raids rule", function()
	for _, boss in rush.BOSSES do
		same(boss.level, levelFor(boss.power), boss.name)
	end
end)
local raidQuest: any
for _, quest in rewards.QUEST_POOL do
	if quest.stat == "raidWins" then
		raidQuest = quest
	end
end
check("Quest: WIN A RAID is in, BEAT 3 CELESTIALS is out", function()
	assert(raidQuest, "no daily quest counts raidWins")
	same(raidQuest.goal, 1, "its goal")
	same(raidQuest.text, "WIN A RAID", "its text")
	same(raidQuest.reward.gems, rewards.QUEST_GEMS, "its gems")
	for _, quest in rewards.QUEST_POOL do
		assert(quest.stat ~= "rushBosses", quest.text)
		assert(table.find(rewards.STATS, quest.stat), `{quest.stat} isn't counted`)
	end
end)
check("Quest: a won raid counts once, a lost one doesn't", function()
	local data = progress.template()
	progress.giveAllHeroes(data)
	local boss = raids.BOSSES[1]
	local function raid(won: boolean)
		local run = { boss = boss, difficulty = 1, squad = {}, settled = false }
		assert(raidsProgress.finish(data, run, won, 60, 0, Random.new(1)), "not settled")
		assert(raidsProgress.finish(data, run, won, 60, 0, Random.new(1)) == nil, "settled twice")
	end
	raid(false)
	same(data.rewards.stats.raidWins or 0, 0, "after a loss")
	raid(true)
	same(data.rewards.stats.raidWins or 0, 1, "after a win")
	same(data.raids.won, 1, "RAIDS WON")
end)
check("Quest: it fills and pays on its day, and only once", function()
	local id = assert(raidQuest, "no raid quest").id
	local day = 1
	while not table.find(rewards.questsForDay(day), id) do
		day += 1
		assert(day < 200, "never comes up")
	end
	local now = day * rewards.DAY_SECONDS + 60
	local data = progress.template()
	rewardsProgress.track(data, "rushBosses", 3, now)
	same(data.rewards.questProgress[id] or 0, 0, "after three Celestials")
	rewardsProgress.track(data, "raidWins", 1, now)
	rewardsProgress.track(data, "raidWins", 1, now)
	same(data.rewards.questProgress[id], 1, "after two raids")
	local gems = data.gems
	assert(rewardsProgress.claimQuests(data, id, now), "didn't pay")
	same(data.gems - gems, rewards.QUEST_GEMS, "the gems paid")
	assert(rewardsProgress.claimQuests(data, id, now) == nil, "paid twice")
end)
check("Quest: a save from before the change still loads", function()
	local data = progress.template()
	data.rewards.questProgress = { celestials = 2, waves = 5 }
	data.rewards.questClaimed = { "celestials", "enemies" }
	rewardsProgress.normalize(data)
	same(data.rewards.questProgress.celestials, nil, "the old quest's progress")
	same(data.rewards.questProgress.waves, 5, "the waves quest")
	same(#data.rewards.questClaimed, 1, "quests claimed")
	for day = 1, 400 do
		local ids = rewards.questsForDay(day)
		same(#ids, rewards.QUESTS_PER_DAY, `quests on day {day}`)
		for _, id in ids do
			assert(rewards.questById[id], id)
		end
	end
end)

-- CB4. The approved numbers, then the fight each one makes: attack climbs from 60 at 120,000 power to 95 at
-- 500,000, times the boss's own factor.
local RAIDS = {
	RaidDeceptiveGod = { powers = { 40000, 130000, 410000 }, levels = { 70, 86, 102 }, hp = 60, attack = 0.76 },
	RaidMadRobot = { powers = { 55000, 170000, 550000 }, levels = { 74, 90, 107 }, hp = 56, attack = 0.78 },
	RaidGauntletTitan = { powers = { 75000, 230000, 750000 }, levels = { 78, 94, 111 }, hp = 46, attack = 0.9 },
	RaidDrDemise = { powers = { 100000, 310000, 1000000 }, levels = { 82, 98, 115 }, hp = 58, attack = 0.9 },
}
check("Raids: the recommended powers and the levels shown", function()
	for _, boss in raids.BOSSES do
		local want = RAIDS[boss.id]
		for index, name in raidConfig.DIFFICULTIES do
			same(raidConfig.POWERS[boss.id][index], want.powers[index], `{boss.name} {name}'s power`)
			same(raidConfig.LEVELS[boss.id][index], want.levels[index], `{boss.name} {name}'s level`)
			same(levelFor(want.powers[index]), want.levels[index], `{boss.name} {name}'s level by the rule`)
		end
	end
end)
check("Raids: every raid is a step up of 25% to 40%, and Rush starts where they end", function()
	local last = nil
	for index, name in raidConfig.DIFFICULTIES do
		for _, boss in raids.BOSSES do
			local power = raidConfig.POWERS[boss.id][index]
			local step = if last then power / last else 1.3
			assert(step > 1.25 and step < 1.4, string.format("%s %s is x%.2f the raid before", boss.name, name, step))
			last = power
		end
	end
	same(last, rush.BOSSES[1].power, "the last raid")
end)
check("Raids: the fights' HP and attack", function()
	for _, boss in raids.BOSSES do
		local want = RAIDS[boss.id]
		for index, name in raidConfig.DIFFICULTIES do
			local first = boss.id == "RaidDeceptiveGod" and index == 1
			local power = want.powers[index]
			local curve = 60 + 35 * math.clamp((power - 120000) / 380000, 0, 1)
			local plan = raidRules.plan(boss, index)
			near(plan.hpScale :: number, strengthAt(power) * (if first then 52 else want.hp), `{boss.name} {name}'s HP`)
			local factor = if first then 0.77 else want.attack
			near(plan.attackScale :: number, strengthAt(power) * curve * factor, `{boss.name} {name}'s attack`)
		end
	end
end)
check("Raids: the drop chances and pay are untouched", function()
	local ODDS = {
		{ Legendary = 0.015, Mythic = 0.0015, Secret = 0.0001, Divine = 0.00002 },
		{ Legendary = 0.03, Mythic = 0.003, Secret = 0.0002, Divine = 0.00005 },
		{ Legendary = 0.05, Mythic = 0.006, Secret = 0.0004, Divine = 0.0001 },
	}
	local GEMS, ORE = { 30, 70, 160 }, { 2, 4, 5 }
	for index, odds in ODDS do
		for rarity, chance in odds do
			same(raidConfig.ODDS[index][rarity], chance, `{rarity} on {raidConfig.DIFFICULTIES[index]}`)
		end
		same(raidConfig.PAY[index].gems, GEMS[index], "gems")
		same(raidConfig.PAY[index].ore, ORE[index], "ore")
	end
end)

-- CB5.
check("Origin: 60,000 / 250,000 / 750,000, at levels 75 / 95 / 111", function()
	local POWERS, LEVELS = { 60000, 250000, 750000 }, { 75, 95, 111 }
	same(#originConfig.TIERS, #POWERS, "tiers")
	for index, tier in originConfig.TIERS do
		same(tier.power, POWERS[index], `{tier.name}'s power`)
		same(tier.level, LEVELS[index], `{tier.name}'s level`)
		same(levelFor(tier.power), tier.level, `{tier.name}'s level by the rule`)
	end
	same(originConfig.TIERS[1].power, storyConfig.ACT_POWER[1].Normal[2], "Easy against act 1's last Normal stage")
	same(
		originConfig.TIERS[2].power,
		storyConfig.ACT_POWER[1].Nightmare[2],
		"Hard against act 1's last Nightmare stage"
	)
end)
check("Origin: the six bosses' HP and attack", function()
	local FACTOR = { XuWenxu = 0.8, MisterWicked = 1.3, ElevatedEvolusionary = 1.15 }
	local ATTACK = { 105, 105, 135 }
	-- Four of them hit softer on Nightmare only.
	local NIGHTMARE = { XuWenxu = 0.7, Odin = 0.6, MisterWicked = 0.7, ElevatedEvolusionary = 0.7 }
	same(#origins.BOSSES, 6, "bosses")
	for _, boss in origins.BOSSES do
		for index, tier in originConfig.TIERS do
			local plan = originRules.plan(boss, index)
			near(plan.hpScale :: number, strengthAt(tier.power) * 30, `{boss.name} {tier.name}'s HP`)
			local softer = if index == 3 then NIGHTMARE[boss.id] or 1 else 1
			local attack = strengthAt(tier.power) * ATTACK[index] * (FACTOR[boss.id] or 1) * softer
			near(plan.attackScale :: number, attack, `{boss.name} {tier.name}'s attack`)
		end
	end
end)
check("Origin: the drop chances and pay are untouched", function()
	local WANT = {
		{ gems = 50, ore = 10, first = 300, legendary = 0.15, mythic = 0.001, secret = 0.0002 },
		{ gems = 100, ore = 18, first = 600, legendary = 0.33, mythic = 0.003, secret = 0.0005 },
		{ gems = 150, ore = 27, first = 1000, legendary = 0.48, mythic = 0.01, secret = 0.002 },
	}
	for index, want in WANT do
		for key, value in want do
			same((originConfig.TIERS[index] :: any)[key], value, `{originConfig.TIERS[index].name}'s {key}`)
		end
	end
end)

-- CB6.
local CLIMB = {
	{ { 2000, 60000 }, { 60000, 140000 }, { 140000, 250000 } },
	-- Acts 2 to 5: the owner's ranges of 2026-12-24.
	{ { 250000, 400000 }, { 400000, 575000 }, { 575000, 750000 } },
	{ { 750000, 950000 }, { 950000, 1200000 }, { 1200000, 1450000 } },
	{ { 1450000, 1750000 }, { 1750000, 2050000 }, { 2050000, 2350000 } },
	{ { 2350000, 2700000 }, { 2700000, 3100000 }, { 3100000, 3500000 } },
}
check("Story: five acts, one climb that never drops back", function()
	local last = nil
	for act, ranges in CLIMB do
		for index, difficulty in storyConfig.DIFFICULTIES do
			local got = storyConfig.ACT_POWER[act][difficulty]
			same(got[1], ranges[index][1], `act {act} {difficulty}'s first stage`)
			same(got[2], ranges[index][2], `act {act} {difficulty}'s last stage`)
			assert(last == nil or got[1] == last, `act {act} {difficulty} doesn't start where the last step ended`)
			last = got[2]
		end
	end
	same(#storyConfig.ACT_POWER, #CLIMB, "acts")
end)
-- An act's stages, first to last.
local function actKeys(act: number): { string }
	local keys = {}
	for _, key in stages.playableKeys() do
		if string.sub(key, 1, 2) == `{act}-` then
			table.insert(keys, key)
		end
	end
	return keys
end
-- Acts 1 and 2 have 46 stages; act 3's chapters add up to 48 (docs/STORY_ACT3.md).
local STAGES = { 46, 46, 48 }
check("Story: each act's menus show its own powers, never lower than the stage before", function()
	for act in stages.ACTS do
		local keys = actKeys(act)
		same(#keys, STAGES[act], `act {act}'s stages`)
		for index, difficulty in storyConfig.DIFFICULTIES do
			local last = 0
			for number, key in keys do
				local power = story.recommendedPower(story.level(key, difficulty))
				assert(power >= last, `{key} {difficulty} shows {power}, the stage before {last}`)
				last = power
				if number == 1 then
					same(power, CLIMB[act][index][1], `act {act} {difficulty}'s first stage`)
				end
			end
			same(last, CLIMB[act][index][2], `act {act} {difficulty}'s last stage`)
		end
	end
	same(#story.problems(), 0, "problems")
end)
check("Story: act 2 opens with act 1's Nightmare, and climbs the same way", function()
	-- A save with these acts and difficulties won, each named "1 Normal".
	local function won(...: string): any
		local save: any = { Normal = {}, Hard = {}, Nightmare = {} }
		for _, name in { ... } do
			for _, key in actKeys(tonumber(string.sub(name, 1, 1)) :: number) do
				save[string.sub(name, 3)][key] = 1
			end
		end
		return save
	end
	local first = stages.key(2, 1, 1)
	local ACT1 = { "1 Normal", "1 Hard", "1 Nightmare" }
	same(story.unlocked(won(), "Normal", first), false, "with nothing won")
	same(story.unlocked(won("1 Normal"), "Normal", first), false, "after Normal")
	same(story.unlocked(won("1 Normal", "1 Hard"), "Normal", first), false, "after Hard")
	same(story.unlocked(won(table.unpack(ACT1)), "Normal", first), true, "after Nightmare")
	same(story.unlocked(won(table.unpack(ACT1)), "Normal", stages.key(2, 1, 2)), false, "2-1-2 before 2-1-1")
	same(story.unlocked(won(table.unpack(ACT1)), "Hard", first), false, "act 2 Hard after act 1")
	local act2 = { "1 Normal", "1 Hard", "1 Nightmare", "2 Normal" }
	same(story.unlocked(won(table.unpack(act2)), "Hard", first), true, "act 2 Hard after its Normal")
	same(story.unlocked(won(table.unpack(act2)), "Nightmare", first), false, "act 2 Nightmare after its Normal")
	same(story.unlocked(won("1 Normal"), "Hard", "1-1-1"), true, "act 1 Hard after Normal")
	same(story.unlocked(won(), "Hard", "1-1-1"), false, "act 1 Hard at the start")
	same(story.unlocked(won(), "Normal", "1-1-1"), true, "the first stage")
	same(story.unlocked(won(table.unpack(act2)), "Normal", "9-9-9"), false, "a stage that isn't there")
	-- PLAY's next stage follows the same climb, to its end.
	local function nextIs(save: any, wantKey: string?, wantDifficulty: string?, what: string)
		local key, difficulty = story.nextStage(save)
		same(key, wantKey, `{what}: the next stage`)
		same(difficulty, wantDifficulty, `{what}: its difficulty`)
	end
	nextIs(won(), "1-1-1", "Normal", "a new save")
	nextIs(won("1 Normal"), "1-1-1", "Hard", "after act 1 Normal")
	nextIs(won(table.unpack(ACT1)), first, "Normal", "after act 1 Nightmare")
	nextIs(won(table.unpack(act2)), first, "Hard", "after act 2 Normal")
end)

-- CB7.
check("World Boss: his damage grows by half its start every 5 seconds", function()
	same(worldConfig.RAMP_EVERY, 5, "RAMP_EVERY")
	same(worldConfig.RAMP_STEP, 0.5, "RAMP_STEP")
	same(worldConfig.CAP, 180, "the time limit")
	same(worldConfig.TWIST_AT, 40, "his special move's second")
	same(worldConfig.ATTACK_AT_30K, 15, "his attack at 30,000 power")
end)
check("World Boss: bags at 1M, 20M, 75M, 225M and 650M", function()
	local WANT = { 1e6, 20e6, 75e6, 225e6, 650e6 }
	same(#worldConfig.BAG_STEPS, 5, "steps")
	for bags, damage in WANT do
		same(worldRules.bagsFor(damage, nil, true), bags, `bags at {damage}`)
		same(worldRules.bagsFor(damage - 1, nil, true), bags - 1, `bags just under {damage}`)
	end
end)
check("Infinite: +3% gems for each wave past 100", function()
	local function before(wave: number, boss: boolean): number
		return math.round(6 + 1.6 * wave) * (if boss then 2 else 1)
	end
	for wave = 1, 100 do
		for _, boss in { false, true } do
			same(playerConfig.waveGems(wave, boss), before(wave, boss), `wave {wave}`)
		end
	end
	for wave = 101, 200 do
		local gems = playerConfig.waveGems(wave, false)
		assert(math.abs(gems - (6 + 1.6 * wave) * (1 + 0.03 * (wave - 100))) <= 1.5, `wave {wave} pays {gems}`)
		same(playerConfig.waveGems(wave, true), gems * 2, `boss wave {wave}`)
	end
	-- What a cleared wave really pays into a save (no passes, not a first time).
	local data = progress.template()
	data.bestWave = 200
	local had = data.gems
	local paid = progress.clearWave(data, 111).gems
	same(paid, playerConfig.waveGems(111, false), "wave 111's pay")
	same(data.gems - had, paid, "the gems in the save")
end)
check("Infinite: offline gems keep the old formula", function()
	for _, best in { 0, 1, 34, 100, 101, 124, 149 } do
		local rate = math.round(6 + 1.6 * math.max(best, 1)) * 21
		same(playerConfig.offlineRate(best), rate, `the rate at best wave {best}`)
		same(playerConfig.offlineGems(best, 3600 * 10), rate * 10, `ten hours at best wave {best}`)
		same(playerConfig.offlineGems(best, 3600 * 100), rate * 48, `100 hours at best wave {best}`)
	end
	same(playerConfig.offlineGems(149, 299), 0, "under five minutes")
end)
check("Infinite: REACH WAVE 150 pays the old wave 200 reward, once", function()
	local top: any
	for _, entry in rewards.ACHIEVEMENTS do
		if entry.measure == "bestWave" and (top == nil or entry.goal > top.goal) then
			top = entry
		end
	end
	same(top.goal, 150, "the last wave achievement")
	same(top.text, "REACH WAVE 150", "its text")
	same(top.reward.gems, 4000, "its gems")
	same(top.reward.eggs, 10, "its eggs")
	local data = progress.template()
	local gems, eggs = data.gems, data.eggs
	data.bestWave = 149
	same(rewardsProgress.claimAchievements(data, top.id), nil, "a claim at wave 149")
	same(data.gems, gems, "gems after the refused claim")
	data.bestWave = 150
	assert(rewardsProgress.claimAchievements(data, top.id), "refused at wave 150")
	same(data.gems - gems, 4000, "gems paid")
	same(data.eggs - eggs, 10, "eggs paid")
	same(rewardsProgress.claimAchievements(data, top.id), nil, "a second claim")
end)

table.insert(lines, `{failed} failed`)
return table.concat(lines, "\n")
