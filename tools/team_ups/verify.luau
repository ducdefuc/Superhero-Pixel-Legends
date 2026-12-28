-- Checks the team-ups (docs/TEAM_UPS.md). Run it from a Studio playtest's server (execute_luau, Server):
-- the modules load fresh there and only local simulations are touched. Returns one line per check that
-- failed, then every pair with its text and how it did.
local RS = game:GetService("ReplicatedStorage")
local Features = RS.Features
local Battle = game:GetService("ServerScriptService").Server.Battle
local BattleSim = require(Battle.BattleSim)
local Heroes = require(Features.Heroes.HeroDefinitions)
local HeroStats = require(Features.Heroes.HeroStats)
local StatusEffects = require(Features.Battle.StatusEffects)
local TeamUpDefinitions = require(Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(Features.TeamUps.TeamUps)

local STATS = { attack = true, maxHp = true, attackSpeed = true, energyGain = true, special = true }
local FIGHT_SECONDS = 40
-- Hard enough that enemies live through several attacks: on an easy wave an "every 4th attack" effect
-- lands on enemies that are already down.
local WAVE = 45
local DT = 1 / 30
-- An "every nth attack" effect finds nobody when that attack fells its target, so one fight can pass
-- without it. A pair fails only if this many fights in a row don't show it from both heroes.
local TRIES = 5

local failed = {}
local function check(ok, text)
	if not ok then
		table.insert(failed, "FAILED: " .. text)
	end
end

local function member(id, slot, level)
	return { id = id, slot = slot, level = level or 30, grade = 0 }
end

-- The same without any team-up, by switching them off in this script's own copy of the rules.
local activeFor = TeamUps.activeFor
local function without(run)
	TeamUps.activeFor = function()
		return nil
	end
	local ok, result = pcall(run)
	TeamUps.activeFor = activeFor
	assert(ok, result)
	return result
end

-- The value the battle keeps for the status (BattleSim's applyStatus).
local function expected(status, source, target)
	local effect, strength = status.effect, status.strength
	if effect == "Burn" or effect == "Wither" then
		return math.max(1, math.round(source.attack * strength))
	elseif effect == "Poison" then
		return math.max(1, math.round(math.min(target.maxHp * strength, source.attack * StatusEffects.POISON_CAP)))
	elseif effect == "Regen" then
		return math.max(1, math.round(target.maxHp * strength))
	end
	return strength
end

-- Fights with these heroes, who can't fall, and counts how often the pair's status shows up as it
-- should: from one of the pair, at its strength, on the right side. Shields soak, so any counts.
local function fight(ids, teamUp, seed)
	local team = {}
	for slot, id in ids do
		table.insert(team, member(id, slot))
	end
	local battle: any = BattleSim.new(team, Random.new(seed), WAVE)
	battle.auto = true
	battle.unkillable = true
	local status = teamUp.status
	local onEnemy = status.on == "Attack"
	local seen: { [string]: number } = {}
	-- The first wave starts inside BattleSim.new.
	for _, fighter in battle.fighters do
		local now = fighter.statuses[status.effect]
		if now and now.source and fighter.side == "Hero" and status.on == "WaveStart" then
			seen[fighter.defId] = 1
		end
	end
	for _ = 1, FIGHT_SECONDS / DT do
		local before = {}
		for _, fighter in battle.fighters do
			local now = fighter.statuses[status.effect]
			before[fighter] = if now then now.timer else 0
		end
		BattleSim.step(battle, DT)
		for _, fighter in battle.fighters do
			local now = fighter.statuses[status.effect]
			if now and now.timer > (before[fighter] or 0) + DT / 2 then
				local source = now.source
				local right = (fighter.side == "Enemy") == onEnemy
				if right and source and table.find(teamUp.heroes, source.defId) then
					local want = expected(status, source, fighter)
					if status.effect == "Shield" or math.abs(now.value - want) < 0.001 then
						local id = if onEnemy then source.defId else fighter.defId
						seen[id] = (seen[id] or 0) + 1
					end
				end
			end
		end
	end
	return seen, battle
end

-- The data --------------------------------------------------------------------------------------
check(#TeamUpDefinitions == 45, `45 team-ups, got {#TeamUpDefinitions}`)
local used, ids, names = {}, {}, {}
local byRank = {}
for _, teamUp in TeamUpDefinitions do
	check(#teamUp.heroes == 2, `{teamUp.id} has two heroes`)
	check(not ids[teamUp.id] and not names[teamUp.name], `{teamUp.id} is unique`)
	ids[teamUp.id], names[teamUp.name] = true, true
	check(STATS[teamUp.stat], `{teamUp.id}'s stat {teamUp.stat} is allowed`)
	local rank = 0
	for _, heroId in teamUp.heroes do
		check(Heroes[heroId] ~= nil, `{heroId} exists`)
		check(not used[heroId], `{heroId} is in one pair only`)
		used[heroId] = true
		rank += TeamUps.RANKS[Heroes[heroId].rarity]
	end
	local share = TeamUps.share(teamUp)
	check(share >= 0.2 and share <= 0.3, `{teamUp.id} gives {share}`)
	check(byRank[rank] == nil or byRank[rank] == share, `rank {rank} always gives the same`)
	byRank[rank] = share
	local definition = StatusEffects.DEFINITIONS[teamUp.status.effect]
	check(definition ~= nil, `{teamUp.id}'s effect exists`)
	check(definition.buff == (teamUp.status.on ~= "Attack"), `{teamUp.id}: debuffs on attacks, buffs on the pair`)
	check((definition.strength == 0) == (teamUp.status.strength == 0), `{teamUp.id}'s strength fits its effect`)
end
local last = 0
for rank = 2, 12 do
	if byRank[rank] then
		-- Above MOST_RANK every pair gives the most.
		check(
			byRank[rank] > last or (rank > TeamUps.MOST_RANK and byRank[rank] == TeamUps.MOST),
			`rank {rank} gives more than the rank below`
		)
		last = byRank[rank]
	end
end

-- The rules ---------------------------------------------------------------------------------------
check(#TeamUps.active({ "FlameHero", "", "RockHero", "" }) == 1, "a pair with open places counts")
check(#TeamUps.active({ "FlameHero", "Trunk", "RockHero", "RocketVermin" }) == 2, "two pairs count")
check(#TeamUps.active({ "FlameHero", "Trunk", "Beasto", "Akoya" }) == 0, "strangers don't")
check(TeamUps.bonus({ "FlameHero", "RockHero", "AngryHero" }, "AngryHero") == nil, "a third hero gets nothing")
check(TeamUps.bonus({ "FlameHero", "RockHero" }, "Trunk") == nil, "a hero off the team gets nothing")
local saved = { FlameHero = { level = 30, grade = 0 }, RockHero = { level = 30, grade = 0 } }
local together = HeroStats.teamPower({ "FlameHero", "RockHero" }, saved)
local apart = HeroStats.teamPower({ "FlameHero" }, saved) + HeroStats.teamPower({ "RockHero" }, saved)
check(together > apart, `team power counts it ({apart} apart, {together} together)`)

-- Every pair in a fight ---------------------------------------------------------------------------
local lines = {}
for index, teamUp in TeamUpDefinitions do
	local a, b = teamUp.heroes[1], teamUp.heroes[2]
	local seen, battle = fight({ a, b }, teamUp, 100 + index)
	local tries = 1
	while tries < TRIES and ((seen[a] or 0) == 0 or (seen[b] or 0) == 0) do
		local more = fight({ a, b }, teamUp, 100 + index + tries * 1000)
		for id, count in more do
			seen[id] = (seen[id] or 0) + count
		end
		tries += 1
		task.wait()
	end
	local share = TeamUps.share(teamUp)
	for slot, id in teamUp.heroes do
		check((seen[id] or 0) > 0, `{teamUp.id}: {id} brings or gets {teamUp.status.effect} (seen {seen[id] or 0})`)
		-- Its stats: its sheet's with the bonus, against the same two heroes without the team-up.
		local alone = HeroStats.sheet(id, 30, 0)
		local paired = HeroStats.sheet(id, 30, 0, HeroStats.addBonuses({ [teamUp.stat] = share }))
		local function start()
			local new: any = BattleSim.new({ member(a, 1), member(b, 2) }, Random.new(1), 12)
			return new.fighters[slot]
		end
		local mine, plain = start(), without(start)
		local ratios = {
			attack = { mine.attack / plain.attack, paired.attack / alone.attack },
			maxHp = { mine.maxHp / plain.maxHp, paired.maxHp / alone.maxHp },
			attackSpeed = { plain.attackInterval / mine.attackInterval, alone.attackInterval / paired.attackInterval },
			energyGain = { mine.energyRate / plain.energyRate, 1 + paired.energyGain.value },
			special = { mine.special / plain.special, paired.special.value / alone.special.value },
		}
		for stat, pair in ratios do
			check(
				math.abs(pair[1] - pair[2]) < 0.01,
				`{teamUp.id}: {id}'s {stat} changes by {pair[1]}, wanted {pair[2]}`
			)
		end
		check(mine.teamUp == teamUp.id, `{id} knows its team-up`)
		local lone: any = BattleSim.new({ member(id, 1) }, Random.new(1), 12)
		check(lone.fighters[1].teamUp == nil, `{id} has no team-up without its partner`)
	end
	local off = without(function()
		return (fight({ a, b }, teamUp, 100 + index))
	end)
	table.insert(
		lines,
		`{teamUp.name} | {TeamUps.describe(a)} | seen {seen[a] or 0}/{seen[b] or 0}, off {off[a] or 0}/{off[b] or 0} | wave {battle.wave} | fights {tries}`
	)
	task.wait()
end

-- A level gained in the fight keeps the bonus.
do
	local battle: any = BattleSim.new({ member("Mpaku", 1), member("Akoya", 2) }, Random.new(3), 5)
	BattleSim.setLevels(battle, { member("Mpaku", 1, 40), member("Akoya", 2, 40) })
	local fresh: any = BattleSim.new({ member("Mpaku", 1, 40), member("Akoya", 2, 40) }, Random.new(3), 5)
	for slot = 1, 2 do
		local now, want = battle.fighters[slot].maxHp, fresh.fighters[slot].maxHp
		check(math.abs(now - want) <= 2, `level up keeps the HP bonus ({now}, wanted {want})`)
	end
end

-- Duels: each side's team-ups help that side only, and two pairs against two pairs fight it out.
do
	local left = BattleSim.duel(
		{ member("StretchyHero", 1), member("InvisibleHero", 2) },
		{ member("Mpaku", 1), member("Akoya", 2) },
		nil,
		nil,
		Random.new(1)
	)
	for _, fighter in left.fighters do
		local mine = fighter.defId == "StretchyHero" or fighter.defId == "InvisibleHero"
		check((fighter.statuses.Guard ~= nil) == mine, `duel: {fighter.defId} has Guard only on its own side`)
		check((fighter.statuses.Might ~= nil) == not mine, `duel: {fighter.defId} has Might only on its own side`)
	end
end
-- Enough rounds for every team-up to be in a duel.
for round = 1, math.ceil(#TeamUpDefinitions / 2) do
	local function pick(offset)
		local one = TeamUpDefinitions[(round * 2 + offset) % #TeamUpDefinitions + 1].heroes
		local two = TeamUpDefinitions[(round * 2 + offset + 7) % #TeamUpDefinitions + 1].heroes
		return { member(one[1], 1), member(one[2], 2), member(two[1], 3), member(two[2], 4) }
	end
	local ok, why = pcall(function()
		local left = BattleSim.duel(pick(0), pick(3), nil, nil, Random.new(round))
		local alive = true
		for tick = 1, 60 / DT do
			local _, a, b = BattleSim.duelStep(left, DT, tick % 2 == 0)
			if not a or not b then
				alive = false
				break
			end
		end
		return alive
	end)
	check(ok, `duel {round}: {why}`)
	task.wait()
end

return (if #failed == 0 then "ALL PASS" else table.concat(failed, "\n")) .. "\n" .. table.concat(lines, "\n")
