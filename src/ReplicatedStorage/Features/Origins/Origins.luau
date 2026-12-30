--!strict
-- The six origins every hero and villain has (the owner sorted them on 2026-12-09; the boss-fight
-- bosses are neutral and have none), and how they counter each other. They make one ring (owner, 2026-12-10):
--
--   Tech > Mutant > Skill > Science > Mystic > Cosmic > (back to Tech)
--
-- Each origin beats the next one round the ring, loses to the one before it, and is even with the
-- other four, its own included. A hit from the winner deals STRONG_DAMAGE times the damage, and a
-- hit back from the loser deals WEAK_DAMAGE times (the prototype's numbers, as starting values).
-- Origins count in every mode except Infinite (BattleSim's `origins`).

export type Origin = "Cosmic" | "Tech" | "Mutant" | "Skill" | "Science" | "Mystic"
-- How a hit stands: the attacker's origin beats the target's, loses to it, or neither.
export type Matchup = "Strong" | "Weak" | "Even"

-- Round the ring: each one beats the next, and the last beats the first.
local RING: { Origin } = { "Tech", "Mutant", "Skill", "Science", "Mystic", "Cosmic" }

local placeInRing: { [Origin]: number } = {}
for place, origin in RING do
	placeInRing[origin] = place
end

local Origins = {
	RING = RING,
	STRONG_DAMAGE = 2,
	WEAK_DAMAGE = 0.5,
	-- Each origin's color: its icon's, its name's, and its place on the ring.
	COLORS = {
		Tech = Color3.fromRGB(48, 156, 255),
		Mutant = Color3.fromRGB(255, 202, 42),
		Skill = Color3.fromRGB(238, 52, 68),
		Science = Color3.fromRGB(108, 236, 48),
		Mystic = Color3.fromRGB(214, 78, 255),
		Cosmic = Color3.fromRGB(54, 228, 255),
	} :: { [Origin]: Color3 },
	-- For who has none: a neutral boss (docs/BOSS_FIGHTS.md).
	NEUTRAL = Color3.fromRGB(206, 214, 230),
}

-- The origin this one beats.
function Origins.beats(origin: Origin): Origin
	return RING[placeInRing[origin] % #RING + 1]
end

-- The origin that beats this one.
function Origins.beatenBy(origin: Origin): Origin
	return RING[(placeInRing[origin] - 2) % #RING + 1]
end

-- How a hit from an attacker of one origin stands against a target of another. Fighters without an
-- origin (nil) are even with everyone.
function Origins.matchup(attacker: Origin?, target: Origin?): Matchup
	if attacker == nil or target == nil then
		return "Even"
	elseif Origins.beats(attacker) == target then
		return "Strong"
	elseif Origins.beats(target) == attacker then
		return "Weak"
	end
	return "Even"
end

-- What a hit's damage is multiplied by.
function Origins.damageMultiplier(matchup: Matchup): number
	if matchup == "Strong" then
		return Origins.STRONG_DAMAGE
	elseif matchup == "Weak" then
		return Origins.WEAK_DAMAGE
	end
	return 1
end

return Origins
