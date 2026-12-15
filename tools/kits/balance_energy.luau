-- Run on a local playtest server. Three dummies, AUTO, 180 fighting
-- seconds per seed. The last lineup stresses the queue at both stat caps.
local Features = game.ReplicatedStorage.Features
local stats = require(Features.Heroes.HeroStats)
local config = require(Features.Battle.BattleConfig)
local sim = require(game.ServerScriptService.Server.Battle.BattleSim)
local battery = { "NicholasFurios", "PantherHero", "Shukri", "SorcererHero" }
local lineups = {
	{ ids = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }, ascendFrom = 5 },
	{ ids = { "ShieldHero", "PantherHero", "StormMutant", "Shukri" }, ascendFrom = 2 },
	{ ids = battery, ascendFrom = 3 },
	{ ids = battery, ascendFrom = 3, capped = true },
}
local result = {}
local seeds = 8
for i, lineup in lineups do
	local ids = lineup.ids
	local t = {}
	for slot, id in ids do
		t[slot] = {
			id = id,
			slot = slot,
			level = 60,
			grade = 2,
			ascended = slot >= lineup.ascendFrom,
			gear = if lineup.capped
				then stats.addBonuses({ energyGain = stats.CAPS.energyGain, attackSpeed = stats.CAPS.speed })
				else nil,
		}
	end
	local casts = { 0, 0, 0, 0 }
	local attacks = 0
	local damage = 0
	local overflow = 0
	for seed = 1, seeds do
		local b = sim.new(t, Random.new(seed))
		sim.startLab(b, { kind = "Hero", id = ids[1], dummies = 3, repeats = false }, t, nil)
		b.lab.fireIn = nil
		b.auto = true
		local slot = {}
		for j = 1, 4 do
			slot[b.fighters[j].id] = j
		end
		while b.elapsed < 180 do
			for _, e in sim.step(b, 1 / config.TICK_RATE) do
				if e.kind == "Ultimate" then
					casts[slot[e.id]] += 1
				elseif e.kind == "Energy" then
					overflow = math.max(overflow, e.energy)
				elseif e.kind == "Hit" then
					damage += e.damage
					if not (e.ultimate or e.status or e.passive) then
						attacks += 1
					end
				end
			end
		end
		task.wait()
	end
	for j, v in casts do
		assert(v > 0, ids[j] .. " never cast")
		casts[j] = v / seeds
	end
	assert(overflow <= config.ENERGY_MAX + config.ENERGY_RESERVE, "Exceeded energy reserve")
	result[i] = { casts = casts, attacks = attacks / seeds, damage = math.round(damage / seeds), peakEnergy = overflow }
end
return result
