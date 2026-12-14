--!strict
-- O10. A team's displayed power grows faster than its combat stats. Invert
-- that curve once for both HP and attack to keep fight length comparable
-- across tiers. Use the encounter's recommendation, never the player's team.
local HeroStats = require(script.Parent.Parent.Heroes.HeroStats)

local BossScaling = {}
local REFERENCE_POWER = 30000

-- hp and attack are multiples of EnemyDefinitions stats at 30k power.
function BossScaling.forPower(power: number, hp: number, attack: number): (number, number)
	local strength = (power / REFERENCE_POWER) ^ (1 / HeroStats.POWER_CURVE)
	return hp * strength, attack * strength
end

return BossScaling
