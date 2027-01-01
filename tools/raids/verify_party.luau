-- RD7. Run on a Studio playtest server. All profiles, players and events here are local stand-ins.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local Parties = require(server.Raids.RaidParty)
local Progress = require(server.PlayerData.Progress)
local Rules = require(f.Raids.RaidsRules)
local Defs = require(f.Raids.RaidsDefinitions)
local Sim = require(server.Battle.BattleSim)
local config = require(f.Battle.BattleConfig)
local bag = require(f.Gear.GearConfig).BAG
local names = { "Mpaku", "ArrowHero", "AgentHero", "NicholasFurios" }
local first, second = Defs.BOSSES[1], Defs.BOSSES[2]

local function fixture(weak, hold)
	local data, last, count, restored = {}, {}, {}, {}
	for i = 1, 5 do
		local d = Progress.template()
		if weak then
			Progress.giveAllHeroes(d)
		else
			Progress.maxEverything(d)
		end
		d.gear = {}
		d.settings.auto = true
		d.settings.speed = 1
		data[i] = d
		last[i] = {}
		count[i] = {}
	end
	local party = Parties.new({
		hold = hold,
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
		send = function(id, key, value, ...)
			last[id][key] = value
			last[id][key .. "Args"] = { ... }
			count[id][key] = (count[id][key] or 0) + 1
		end,
		restore = function(id)
			restored[id] = true
		end,
		changed = function() end,
		ultimate = function() end,
		force = function(id)
			return first.items[id].id
		end,
		began = function(id)
			count[id].began = (count[id].began or 0) + 1
		end,
		ended = function(id, won)
			count[id].ended = (count[id].ended or 0) + 1
			last[id].won = won
		end,
	})
	local function ask(id, verb, a, b)
		local ok, why = party.request(id, verb, a, b)
		assert(ok, verb .. " " .. why)
	end
	local function setup(split, boss)
		ask(1, "Create", boss.id, "Normal")
		for i = 2, #split do
			ask(i, "Join", 1)
		end
		local index = 0
		for i, n in split do
			for _ = 1, n do
				index += 1
				ask(i, "Place", index, names[index])
			end
		end
	end
	local function ready(n)
		for i = 1, n do
			ask(i, "Ready", true)
		end
	end
	local function finish(id, expected)
		for _ = 1, 6000 do
			party.step(0.1)
			if count[id].RaidResult == expected then
				return last[id].RaidResult
			end
		end
		error("No result " .. expected)
	end
	return party, data, last, count, restored, ask, setup, ready, finish
end

do
	local p, d, last, _, _, ask = fixture()
	assert(not p.request(1, "Create", second.id, "Normal"), "locked leader")
	ask(1, "Create", first.id, "Normal")
	assert(not p.fill(1) and not p.win(1), "no real-save admin tools")
	ask(2, "List")
	assert(last[2].RaidParties[1].free == 4, "browse")
	ask(1, "Invite", 2)
	assert(last[2].RaidInvite.leader == 1, "invite")
	ask(2, "Join", 1)
	assert(not p.request(2, "Join", 1) and not p.request(2, "Invite", 3), "already joined or guest invite")
	assert(not p.request(2, "Configure", second.id, "Normal"), "leader only")
	assert(not p.request(2, "Place", 0 / 0, names[1]) and not p.request(2, "Place", {}, names[1]), "bad slot")
	d[2].heroes.Mpaku = nil
	assert(not p.request(2, "Place", 1, "Mpaku"), "not owned")
	ask(1, "Place", 1, "Mpaku")
	assert(not p.request(1, "Place", 2, "Mpaku") and not p.request(2, "Remove", 1), "duplicate or foreign")
	ask(1, "Place", 2, names[2])
	ask(1, "Place", 3, names[3])
	assert(not p.request(1, "Place", 4, names[4]) and not p.request(3, "Join", 1), "reserve on place and join")
	ask(1, "Remove", 3)
	ask(3, "Join", 1)
	ask(2, "Place", 4, names[2])
	ask(3, "Place", 3, names[3])
	assert(not p.request(4, "Join", 1), "full")
	ask(2, "Ready", true)
	ask(1, "Leave")
	local v = last[2].RaidParty
	assert(v.leader == 2 and #v.slots == 2 and not v.members[1].ready, "promote and reset")
	ask(2, "Configure", first.id, "Normal")
	ask(2, "Leave")
	ask(3, "Leave")
	ask(5, "List")
	assert(#last[5].RaidParties == 0, "lobby retired")
end

do
	local p, d, last, count, restored, ask, setup, ready, finish = fixture()
	d[1].raids.highest[first.id] = 1
	d[2].heroes.ArrowHero.level = 78
	d[2].heroes.ArrowHero.ascended = true
	d[2].gear = { { id = 21, gearId = "DeceptiveScepter", hero = "ArrowHero", quality = 1, level = 0 } }
	local pet = d[3].pets[2]
	pet.quality, pet.stars = 0.73, 2
	d[3].equippedPet = pet.id
	setup({ 1, 1, 1, 1 }, second)
	assert(not p.request(5, "Join", 1), "fifth player")
	ready(4)
	assert(not p.request(1, "Start") and not p.request(2, "Pet", 3), "pick required")
	ask(1, "Pet", 3)
	assert(not p.request(1, "Start"), "changed team invalidates ready")
	ready(4)
	d[3].equippedPet = 0
	assert(not p.request(1, "Start"), "changed pet")
	p.refresh(3)
	assert(not last[1].RaidParty.petOwner and not last[2].RaidParty.members[3].pet, "unequipped pet")
	d[3].equippedPet = pet.id
	p.refresh(3)
	ask(1, "Pet", 3)
	ready(4)
	assert(not p.request(2, "Start"), "guest cannot start")
	ask(1, "Start")
	assert(p.active(1) and p.fighting(1) and not p.fighting(5), "fighting")
	local snap = last[1].Snapshot
	assert(
		snap.partyId == 1 and snap.pet.petId == pet.petId and snap.pet.quality == pet.quality and snap.pet.stars == 2,
		"rolled pet"
	)
	for i = 1, 4 do
		assert(snap.fighters[i].ownerId == i and last[i].Snapshot.partyId == 1, "owner")
	end
	local hero = snap.fighters[2]
	assert(hero.ascended and hero.level == 78 and #hero.abilities == 1, "equipped hero")
	assert(not p.input(2, "SetSpeed", 3) and not p.input(2, "SetAutoRaid", true), "leader controls")
	-- 3x needs the leader's 3X SPEED pass.
	assert(p.input(1, "SetSpeed", 3) and last[1].SpeedLocked == 3 and last[4].Speed == 1, "3x without the pass")
	d[1].passes.TripleSpeed = true
	assert(p.input(1, "SetSpeed", 3) and last[4].Speed == 3 and d[4].settings.speed == 1, "shared speed")
	assert(p.input(2, "SetPaused", true) and last[2].Paused == false, "no pause")
	assert(p.input(2, "SetAuto", false) and not d[2].settings.auto and d[1].settings.auto, "separate auto")
	local gems = d[1].gems
	local pay = Rules.pay(second, 1)
	local result = finish(1, 1)
	assert(result.won, "natural win")
	p.step(9)
	for i = 1, 4 do
		local award = last[i].RaidResult
		assert(count[i].RaidResult == 1 and d[i].raids.won == 1 and d[i].gems == gems + pay.gems, "paid once")
		assert(award.scrolls == pay.scrolls and award.drop.gearId == first.items[i].id, "individual drop")
		assert(Rules.open(d[i].raids, second.id, 2) and Rules.open(d[i].raids, Defs.BOSSES[3].id, 1), "guest unlocks")
		assert(count[i].Events == count[1].Events and last[i].Events == last[1].Events, "one stream")
		assert(count[i].began == 1 and count[i].ended == 1 and last[i].won, "start and end told once")
		assert(p.active(i) and not p.fighting(i), "still fighting on the result")
	end
	assert(p.input(3, "Ready") and d[3].raids.won == 1, "reopen without repaying")
	ask(1, "Lobby")
	assert(restored[1] and restored[4] and not p.active(1) and p.contains(1), "return to lobby")
end

do
	local p, d, last, count, _, ask, setup, ready, finish = fixture()
	setup({ 2, 2 }, first)
	ready(2)
	ask(1, "Start")
	assert(finish(2, 1).won, "leader win missing")
	assert(not p.request(2, "Rematch"), "guest requested rematch")
	ask(1, "Rematch")
	assert(last[2].RaidParty.rematch and last[2].RaidParty.phase == "Lobby", "guest did not receive rematch")
	assert(not p.request(1, "Start"), "guest consent required")
	ask(2, "Ready", true)
	local old = d[2].gear
	d[2].gear = table.create(bag, old[1])
	assert(not p.request(1, "Start"), "bag filled during vote")
	d[2].gear = old
	ask(1, "Start")
	assert(finish(2, 2).won and count[1].Snapshot == 2, "manual rematch")
end
do
	local p, d, last, count, restored, ask, setup, ready, finish = fixture()
	setup({ 3, 1 }, first)
	ready(2)
	assert(p.input(1, "SetAutoRaid", true), "leader repeat")
	ask(1, "Start")
	assert(finish(1, 1).won and last[2].RaidAgain == 5, "countdown")
	p.step(4.9)
	assert(count[1].Snapshot == 1, "early repeat")
	d[1].heroes.Mpaku.level = 1
	p.step(0.11)
	assert(count[2].Snapshot == 2 and last[2].Snapshot.fighters[1].level > 1, "frozen team")
	assert(finish(1, 2).won, "repeat won")
	assert(count[2].began == 2 and count[2].ended == 2, "repeat told")
	ask(2, "Leave")
	p.step(6)
	assert(restored[2] and last[1].AutoRaidStopped and count[1].Snapshot == 2, "exit cancels")
end

do
	local p, d, last, count, _, ask, setup, ready, finish = fixture()
	setup({ 2, 1, 1 }, first)
	ready(3)
	d[1].raids.auto = true
	d[2].raids.auto = true
	ask(1, "Start")
	p.step(0.1)
	local old = d[1]
	d[1] = nil
	p.step(0.1)
	assert(not p.contains(1) and last[2].RaidParty.leader == 2, "lost connection")
	assert(p.input(2, "Ready") and last[2].Snapshot.fighters[1].ownerId == 1, "departed heroes remain")
	assert(
		finish(2, 1).won and old.raids.won == 0 and not count[1].RaidResult and d[3].raids.won == 1,
		"only present paid"
	)
	assert(last[2].Snapshot.fighters[1].ownerName == "Member1", "kept departed owner")
	assert(not last[2].RaidAgain, "interrupted")
	assert(count[1].began == 1 and not count[1].ended and count[2].ended == 1, "only present told")
end

for _, mode in { "Bag", "Disable", "Loss" } do
	local p, d, last, count, _, ask, setup, ready, finish = fixture(mode == "Loss")
	setup({ 2, 2 }, first)
	ready(2)
	d[1].raids.auto = true
	ask(1, "Start")
	local result = finish(2, 1)
	if mode == "Loss" then
		assert(
			not result.won
				and result.bossLeft > 0
				and result.bossLeft <= 100
				and not last[2].RaidAgain
				and d[1].raids.won == 0,
			"loss"
		)
	else
		assert(result.won and last[1].RaidAgain, "repeat pending")
		if mode == "Bag" then
			d[2].gear = table.create(bag, d[2].gear[1])
		else
			p.input(1, "SetAutoRaid", false)
		end
		p.step(5)
		assert(last[1].AutoRaidStopped and count[1].Snapshot == 1, "cancel " .. mode)
	end
end

-- Concurrent lobbies with the same boss must never cross streams or pay a leaver.
do
	local p, d, last, count, restored, ask, setup, ready, finish = fixture()
	setup({ 2, 2 }, first)
	ready(2)
	ask(1, "Start")
	ask(3, "Create", first.id, "Normal")
	ask(4, "Join", 2)
	for i = 1, 4 do
		ask(if i < 3 then 3 else 4, "Place", i, names[i])
	end
	ask(3, "Ready", true)
	ask(4, "Ready", true)
	ask(3, "Start")
	assert(last[3].Snapshot.partyId == 2 and last[1].Snapshot.partyId == 1, "independent parties")
	p.input(2, "SetAuto", false)
	ask(2, "Leave")
	assert(restored[2] and not p.contains(2), "voluntary exit")
	assert(finish(1, 1).won and finish(3, 1).won, "both fights won")
	assert(not count[2].RaidResult and d[2].raids.won == 0 and d[4].raids.won == 1, "independent payments")
	assert(last[1].Events ~= last[4].Events, "isolated event streams")
end

-- Force both owners ready together. Only the automatic owner should cast without a tap.
do
	local team = {}
	for i = 1, 2 do
		table.insert(team, {
			id = "Mpaku",
			slot = i,
			level = 50,
			grade = 0,
			ownerId = i,
			pieces = {
				{ gearId = "DeceptiveScepter", quality = 1 },
			},
		})
	end
	local battle = Sim.new(team, Random.new(8), 1, true, nil, Rules.plan(first, 1))
	battle.ownerAuto = { [1] = false, [2] = true }
	local a, b = battle.fighters[1], battle.fighters[2]
	for _, hero in { a, b } do
		hero.action = "Home"
		hero.abilities[1].timer = 0
	end
	for _, fighter in battle.fighters do
		fighter.x = fighter.homeX
		fighter.action = "Home"
		fighter.cooldown = 100
		fighter.specialTimer = 100
	end
	local slot = a.abilities[1].slot
	assert(
		not Sim.requestAbility(battle, a.id, slot, 2) and not Sim.requestAbility(battle, a.id, slot),
		"gear ownership"
	)
	Sim.step(battle, 1 / config.TICK_RATE)
	assert(a.abilities[1].timer <= 0 and b.abilities[1].timer > 0, "gear auto")
	assert(Sim.requestAbility(battle, a.id, slot, 1), "owner gear")
	a.energy, b.energy = config.ENERGY_MAX, config.ENERGY_MAX
	assert(not Sim.requestUltimate(battle, a.id, 2) and not Sim.requestUltimate(battle, a.id), "ultimate ownership")
	assert(Sim.requestUltimate(battle, a.id, 1), "owner ultimate")
	battle.requested = {}
	local cast = false
	for _, event in Sim.step(battle, 1 / config.TICK_RATE) do
		if event.kind == "UltimateStart" then
			cast = event.id == b.id
		end
	end
	assert(cast, "ultimate auto")
end
-- A raid waits for everyone's pictures: for those still in it, and never longer than the hold.
do
	for _, case in { "loaded", "left", "timeout" } do
		local p, _, _, count, _, ask, setup, ready = fixture(nil, 6)
		setup({ 2, 2 }, first)
		ready(2)
		ask(1, "Start")
		p.loaded(1)
		p.step(3)
		p.step(1)
		assert(not count[1].Events, "started without member 2")
		if case == "loaded" then
			p.loaded(2)
		elseif case == "left" then
			p.leave(2, true)
		else
			p.step(2.1)
		end
		for _ = 1, 20 do
			p.step(0.1)
		end
		assert(count[1].Events, "never started: " .. case)
	end
end
return "RD7 passed. Lobby, all splits, owner taps and AUTO, shared battles, profiles, unlocks, exits, loss and repeat."
