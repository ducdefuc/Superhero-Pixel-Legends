--!strict
-- Which enemies each wave has, and how much stronger they get as the waves go up.

local BattleConfig = require(script.Parent.BattleConfig)

local Waves = {}

-- HP and attack multipliers for every enemy in a wave.
function Waves.statScale(wave: number): (number, number)
	local steps = wave - 1
	return BattleConfig.WAVE_HP_GROWTH ^ steps, BattleConfig.WAVE_ATTACK_GROWTH ^ steps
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
	return (wave - 1) // BattleConfig.BOSS_EVERY * BattleConfig.BOSS_EVERY + 1
end

-- Enemy ids in the order they arrive. A wave always has the same enemies. Boss waves are the
-- henchmen, then the boss; the boss gets stronger each time because every wave does.
function Waves.enemiesFor(wave: number): { string }
	if Waves.isBossWave(wave) then
		local enemies = table.clone(BattleConfig.BOSS_HENCHMEN)
		table.insert(enemies, BattleConfig.BOSS_ID)
		return enemies
	end
	local count = math.min(
		BattleConfig.WAVE_BASE_ENEMIES + (wave - 1) // BattleConfig.WAVE_EXTRA_ENEMY_EVERY,
		BattleConfig.WAVE_MAX_ENEMIES
	)
	local enemies = {}
	for order = 1, count do
		if wave >= BattleConfig.BRUTES_FROM_WAVE and order % 4 == 0 then
			table.insert(enemies, "Brute")
		elseif order % 3 == 0 then
			table.insert(enemies, "Drone")
		else
			table.insert(enemies, "Thug")
		end
	end
	return enemies
end

return Waves
