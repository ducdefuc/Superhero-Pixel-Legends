--!strict
-- Types shared by the server's battle and the client's battle screen.

export type Side = "Hero" | "Enemy"

export type FighterStats = {
	maxHp: number,
	attack: number,
	-- Seconds between attacks.
	attackInterval: number,
	-- In arena units. Up to BattleConfig.MELEE_RANGE is melee: the fighter dashes until its target is
	-- this close. Above it is ranged: the fighter shoots from its place at any distance.
	range: number,
	-- Walking speed in arena units per second (enemies walking in). Dashes are
	-- BattleConfig.DASH_SPEED_MULTIPLIER times faster.
	moveSpeed: number,
	-- Chance of a critical hit, 0 to 1.
	critChance: number,
}

-- What the client needs to draw one fighter.
export type FighterInfo = {
	id: number,
	side: Side,
	defId: string,
	-- Team slot for heroes, arrival order for enemies. The client uses it to pick a row.
	slot: number,
	x: number,
	hp: number,
	maxHp: number,
	ranged: boolean,
	-- Heroes' ultimate energy, 0 to BattleConfig.ENERGY_MAX. Always 0 for enemies.
	energy: number,
	-- Heroes only: the hero's level.
	level: number?,
}

-- One hero in the team a battle is fought with, front slot first.
export type TeamMember = {
	id: string,
	level: number,
	grade: number,
}

-- The whole battle at one moment: sent when the screen opens and after a defeat restarts the run.
-- Fallen heroes are included with hp 0, so a later revive has something to show.
export type Snapshot = {
	wave: number,
	fighters: { FighterInfo },
}

-- What happened during one tick of the battle.
-- Hit: ultimate is true for hits from an ultimate (the client shows the ultimate's effect instead of
-- the normal attack).
-- Energy: a hero's energy changed (whole numbers only).
-- UltimateStart: a hero fires its ultimate; the fight stands still while the client shows the
-- cut-in, then Ultimate comes, followed by what it does (Hit, TeamShield, Stun).
-- TeamShield: Shield Wall started or ended. Stun: an enemy got stuck in a web, or got free.
-- TeamChanged: the player changed the team (or levelled its heroes) and wave restarted with it; it
-- comes after the Reset and WaveStart of that restart.
-- Move: the fighter's new place on the battle line. A dash (and the way back from one) also says
-- which opponent it's aimed at (toward) and how far along it is (closeness: 0 at the fighter's own
-- place, 1 where it strikes), so the client can move it over to the opponent's row.
export type BattleEvent =
	{ kind: "Spawn", fighter: FighterInfo }
	| { kind: "Move", id: number, x: number, toward: number?, closeness: number? }
	| { kind: "Hit", source: number, target: number, damage: number, crit: boolean, hp: number, ultimate: boolean }
	| { kind: "Death", id: number }
	| { kind: "Energy", id: number, energy: number }
	| { kind: "UltimateStart", id: number }
	| { kind: "Ultimate", id: number }
	| { kind: "TeamShield", active: boolean }
	| { kind: "TeamBoost", active: boolean }
	| { kind: "Stun", id: number, active: boolean }
	| { kind: "Heal", id: number, hp: number, revived: boolean, x: number }
	| { kind: "WaveStart", wave: number }
	| { kind: "WaveCleared", wave: number }
	| { kind: "Defeat", wave: number, restartWave: number }
	| { kind: "Reset", snapshot: Snapshot }
	| { kind: "TeamChanged", wave: number }

return {}
