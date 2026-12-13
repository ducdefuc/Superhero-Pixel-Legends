--!strict
-- Infinite's waves: how many enemies each has and which (random ones), and how much stronger they
-- get as the waves go up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(script.Parent.BattleConfig)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)

local Waves = {}

-- HP and attack multipliers for every enemy in a wave: each wave after the first grows them by its
-- band in BattleConfig.WAVE_GROWTH, then times WAVE_HP_TIMES and WAVE_ATTACK_TIMES.
function Waves.statScale(wave: number): (number, number)
	local hp, attack = 1, 1
	local bands = BattleConfig.WAVE_GROWTH
	for index, band in bands do
		local nextBand = bands[index + 1]
		local first = math.max(band.from, 2)
		local last = if nextBand then math.min(nextBand.from - 1, wave) else wave
		if last >= first then
			hp *= band.hp ^ (last - first + 1)
			attack *= band.attack ^ (last - first + 1)
		end
	end
	return hp * BattleConfig.WAVE_HP_TIMES, attack * BattleConfig.WAVE_ATTACK_TIMES
end

function Waves.isBossWave(wave: number): boolean
	return wave % BattleConfig.BOSS_EVERY == 0
end

-- How many waves until the next boss wave; 0 on a boss wave.
function Waves.wavesToBoss(wave: number): number
	return (BattleConfig.BOSS_EVERY - wave % BattleConfig.BOSS_EVERY) % BattleConfig.BOSS_EVERY
end

-- Where the run restarts after a defeat on this wave: the wave after the last boss beaten.
function Waves.checkpointFor(wave: number): number
	if not BattleConfig.CHECKPOINTS then
		return 1
	end
	return (wave - 1) // BattleConfig.BOSS_EVERY * BattleConfig.BOSS_EVERY + 1
end

-- How many enemies the wave has (BattleConfig.WAVE_SIZES), its boss included.
function Waves.enemyCount(wave: number): number
	local count = 0
	for _, size in BattleConfig.WAVE_SIZES do
		if wave >= size.from then
			count = size.count
		end
	end
	return count
end

-- The heroes that can fight on this wave, as a boss or a foe, in a fixed order: up to Mythic, and
-- from TOP_RARITIES_FROM_WAVE on every rarity.
local lowerHeroes: { string } = {}
local allHeroes: { string } = {}
for heroId, hero in HeroDefinitions do
	table.insert(allHeroes, heroId)
	if not BattleConfig.TOP_RARITIES[hero.rarity] then
		table.insert(lowerHeroes, heroId)
	end
end
table.sort(lowerHeroes)
table.sort(allHeroes)

function Waves.heroPool(wave: number): { string }
	return if wave >= BattleConfig.TOP_RARITIES_FROM_WAVE then allHeroes else lowerHeroes
end

-- A random hero of the pool that isn't in `used` yet (any of them once all are).
local function pickHero(pool: { string }, used: { [string]: boolean }, rng: Random): string
	local free = {}
	for _, heroId in pool do
		if not used[heroId] then
			table.insert(free, heroId)
		end
	end
	local from = if #free > 0 then free else pool
	local heroId = from[rng:NextInteger(1, #from)]
	used[heroId] = true
	return heroId
end

-- The wave's enemies, front first, picked at random with `rng`: Waves.enemyCount of them, each a
-- story goon or a hero fighting as an enemy (BattleConfig.HERO_FOE_SHARE), the melee ones in front
-- and the ranged ones behind. A boss wave's last one (at the back) is a random hero's boss form,
-- which is also returned on its own.
function Waves.enemiesFor(wave: number, rng: Random): ({ string }, string?)
	local count = Waves.enemyCount(wave)
	local boss = Waves.isBossWave(wave)
	local pool = Waves.heroPool(wave)
	local goons = BattleConfig.INFINITE_GOONS
	local used: { [string]: boolean } = {}
	local bossId: string? = nil
	if boss then
		bossId = BattleConfig.HERO_BOSS_PREFIX .. pickHero(pool, used, rng)
	end
	local line: { { id: string, order: number } } = {}
	for order = 1, if boss then count - 1 else count do
		local enemyId = if rng:NextNumber() < BattleConfig.HERO_FOE_SHARE
			then BattleConfig.HERO_FOE_PREFIX .. pickHero(pool, used, rng)
			else goons[rng:NextInteger(1, #goons)]
		table.insert(line, { id = enemyId, order = order })
	end
	-- Melee in front, ranged behind; otherwise in the order they were picked.
	table.sort(line, function(a, b)
		local rangeA, rangeB = EnemyDefinitions[a.id].stats.range, EnemyDefinitions[b.id].stats.range
		if rangeA ~= rangeB then
			return rangeA < rangeB
		end
		return a.order < b.order
	end)
	local enemies = {}
	for _, entry in line do
		table.insert(enemies, entry.id)
	end
	if bossId then
		table.insert(enemies, bossId)
	end
	return enemies, bossId
end

return Waves
