--!strict
-- The hero vault (owner, 2026-12-12: "those who got dropped. just vault them. Dont delete them
-- completely"): heroes taken out of the game, kept whole so one can come back.
--
-- A hero here isn't in HeroDefinitions, so the game treats it as gone everywhere: no summons, not in
-- the INDEX, the TEAM list or the test save, and a saved team fights without it (Progress.battleTeam).
-- What stays: its definition below, its art (tools/sprites/heroes.json, Sprites/SpriteSheets), its
-- ultimate's kind, rules and scene, its sounds and bond titles, and a save's level, grade, bond and
-- emblem for it. Gear it wore goes back to the bag (Progress), so nothing sits out of use.
--
-- To bring one back, move its entry back into HeroDefinitions (and its sheet into
-- src/assets/Heroes/<class>/ if the owner has a new one).

local HeroDefinitions = require(script.Parent.HeroDefinitions)

local HeroVault: { [string]: HeroDefinitions.HeroDefinition } = {
	-- Vaulted 2026-12-12: not in the owner's final roster (src/assets/Heroes). Its last sheet is
	-- src/assets/Tanks/trunk_king.webp in git.
	-- His ultimate goes for the back of the enemies' line, which the other tanks' leaps and smashes
	-- don't reach: one big hit on the enemy furthest back, which is stunned too.
	TrunkKing = {
		name = "Trunk King",
		rarity = "Legendary",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Thorn Lash",
			kind = "ThornLash",
			shape = "One",
			pick = "Back",
			power = 8,
			seconds = 2,
			hold = "Stun",
		},
		color = Color3.fromRGB(160, 105, 50),
		stats = {
			maxHp = 1800,
			attack = 54,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.1,
		},
	},
}

return HeroVault
