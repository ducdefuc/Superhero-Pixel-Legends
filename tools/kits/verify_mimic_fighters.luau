-- Run on a Studio playtest server. These isolated fights don't use a player's save.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
local mimic = require(battle.Mimic)
local heroes = game.ReplicatedStorage.Features.Heroes
local defs = require(heroes.HeroDefinitions)
local stats = require(heroes.HeroStats)
local function setup(id, other)
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = other or "Trunk", slot = 2, level = 1, grade = 0, ascended = true },
	}
	local b = sim.new(team, Random.new(2026))
	sim.startLab(b, { kind = "Hero", id = id, dummies = 5, repeats = false }, team, nil)
	b.lab.fireIn = nil
	local enemies = {}
	for _, f in b.fighters do
		f.cooldown = 100
		f.critChance = 0
		if f.side == "Enemy" then
			f.hp = 100000
			f.maxHp = 100000
			table.insert(enemies, f)
		end
	end
	return b, b.fighters[1], b.fighters[2], enemies
end
local function cast(b, h, lethal)
	b.lab.id = h.defId
	assert(sim.labFire(b), "Request the ultimate")
	if lethal then
		b.lab = nil
	end
	local hits = {}
	for _ = 1, 210 do
		local fired = nil
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Ultimate" and e.id == h.id then
				fired = e
			end
			if e.kind == "Hit" and e.source == h.id and e.ultimate then
				table.insert(hits, e)
			end
		end
		if fired then
			return hits, fired.copied
		end
	end
	error("No cast " .. h.defId)
end
local b, h, a, enemies = setup("AmericaMaria")
h.hp = math.floor(h.maxHp / 2)
local before = h.hp
local hits = cast(b, h)
assert(#hits == 10 and hits[5].pass == nil and hits[6].pass == 2, "Five punches followed by the line burst")
assert(h.hp == before + 5 * math.round(0.02 * h.maxHp), "Star Trail once per enemy including repeat visits")
before = h.hp
pass.dealt(b, h, enemies[2], {})
assert(h.hp == before, "No repeat heal")
b, h, a, enemies = setup("CorveGlavius")
hits = cast(b, h)
assert(#hits == 10 and hits[1].pass == 1 and hits[6].pass == 2, "Each pass hits the full line")
assert(h.statuses.Undying.timer == 4 and enemies[1].statuses.Wither.timer == 4, "Four seconds of Wither and Undying")
assert(pass.lifesteal(b, h) == 0.25, "Temporary lifesteal")
for _ = 1, 6 do
	pass.beforeAttack(b, h, enemies[1], {})
	pass.afterAttack(b, h, enemies[1], false, true, {})
end
pass.beforeAttack(b, h, enemies[2], {})
local bonus = 0
for _, v in h.passive.stacks do
	bonus += v
end
assert(math.abs(bonus - 0.2) < 0.00001, "Keep half of capped Zeal")
for _ = 1, 200 do
	sim.step(b, 1 / 30)
end
assert(pass.lifesteal(b, h) == 0, "Timed lifesteal expires")
b, h, a, enemies = setup("ProximaNight")
enemies[4].hp = 12000
hits = cast(b, h)
assert(#hits == 9, "Four spears and five burst hits")
for i = 1, 4 do
	assert(
		hits[i].target == enemies[4].id and hits[i].damage > hits[8].damage * 2.7,
		"Execute multiplier on spears only"
	)
end
pass.fell(b, enemies[1], a.id, {}, {})
pass.fell(b, enemies[2], a.id, {}, {})
assert(
	pass.beforeAttack(b, h, enemies[3], {}) == 1.5 and pass.beforeAttack(b, h, enemies[3], {}) == 1,
	"One empowered attack after a multi-kill"
)
b, h, a, enemies = setup("ProximaNight")
enemies[4].hp = 1
enemies[2].hp = 9000
hits = cast(b, h, true)
assert(hits[1].target == enemies[4].id and hits[2].target == enemies[2].id, "Hand remaining spears to the next weakest")
b, h, a, enemies = setup("JobMasterHero", "CorveGlavius")
local copy
hits, copy = cast(b, h)
assert(#hits == 5 and not copy, "Opening Copycat Combo")
local victim = enemies[1]
for i = 1, 8 do
	local hp = victim.hp
	assert(pass.beforeHit(b, h, victim) == (if i == 8 then 0.5 else 1), "Mirror Guard timing")
	pass.afterHit(b, h, victim, {})
	assert((victim.hp < hp) == (i == 8), "Only the eighth hit counters")
end
cast(b, a)
hits, copy = cast(b, h)
assert(
	copy == a.id and #hits == 10 and not h.statuses.Undying and pass.lifesteal(b, h) == 0,
	"Copy both passes without the buffs"
)
assert(enemies[1].statuses.Wither and enemies[1].statuses.Wither.source == h, "Wither belongs to the mimic")
hits, copy = cast(b, h)
assert(copy == a.id and #hits == 10, "His own cast cannot overwrite memory")
sim.jumpTo(b, 1, b.team, nil)
assert(not b.fighters[1].observed, "Restart clears the copy")
assert(
	mimic.copy({ shape = "None", kind = "TimeLoop", name = "Heal", power = 0, heal = 0.25 }) == nil,
	"Support-only casts have no payload"
)
local scaled = mimic.copy(defs.AmericaMaria.ascendedUltimate)
assert(math.abs(scaled.power * 5 * 0.9 + scaled.burstPower * 3 - 16.5) < 1e-5, "Scale to 16.5 BP")
local checked = 0
for id in defs do
	for _, ascended in { false, true } do
		if ascended and not stats.canAscend(id) then
			continue
		end
		local source = stats.ultimateOf(id, ascended)
		local clone = mimic.copy(source)
		-- Exercise the resolved move against real combat targets, including delayed phases.
		local trial, actor, other = setup("JobMasterHero")
		actor.observed = { id = other.id, move = source }
		local _, sourceId = cast(trial, actor)
		assert((sourceId ~= nil) == (clone ~= nil), id)
		for _ = 1, 165 do
			sim.step(trial, 1 / 30)
		end
		if clone then
			assert(clone ~= source and clone.power >= 0 and clone.power < math.huge, "Valid independent copy")
			assert(
				not (
						clone.selfHeal
						or clone.heal
						or clone.selfBuffs
						or clone.teamEmpower
						or clone.energy
						or clone.giant
						or clone.reviveFirst
						or clone.reviveAll
						or clone.teamSteal
						or clone.sanctuary
						or clone.hpCost
						or clone.damageDealt
						or clone.blocks
						or clone.bounty
					),
				"No friendly payload"
			)
			for _, effect in clone.statuses or {} do
				assert(effect.to ~= "Self" and effect.to ~= "Team", "Only hostile statuses")
			end
		end
		checked += 1
	end
end
return "AF3 passed four kits and " .. checked .. " source forms"
