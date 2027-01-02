--!strict
-- The secret boss of Infinite (owner, 2026-12-30; docs/BOSS_FIGHTS.md, "The secret boss"): after any cleared wave
-- Dunphy the Duck may show up before the next one. The player fights him or ignores him; a win can drop one of his
-- eight pieces, a loss sends the Infinite run back to wave 1. His kit and his fight are BossFights'; this has when
-- he comes, what he pays and his drops. The server runs it (Server/SecretBoss, BattleService).
local BattleTypes = require(script.Parent.Parent.Battle.BattleTypes)
local BossFights = require(script.Parent.Parent.Bosses.BossFights)

local SecretBoss = {}

SecretBoss.ID = "DunphyBoss"
SecretBoss.BOSS = BossFights.byId[SecretBoss.ID]
-- His chance to show up after a cleared wave (owner's example: 0.5%).
SecretBoss.CHANCE = 0.005
-- Seconds after the wave is cleared before he shows up, so its rewards can be seen.
SecretBoss.DELAY = 1.2
-- Seconds to choose, once his pop-up is on the screen. Nobody chose: he leaves, as with IGNORE.
SecretBoss.CHOOSE = 20
-- MORE INFO stops that clock once, for at most this long.
SecretBoss.READ = 90
-- With a menu open the pop-up waits for it to close, for at most this long.
SecretBoss.HOLD = 60
-- After his fight Infinite goes on by itself, this many seconds after the result.
SecretBoss.RESULT = 12
-- He's as strong as the team's power makes him, but his attack stops growing at this power (owner, 2026-12-30: past a
-- certain point a strong team, one full of Secrets say, wins basically every time). Below it the setup decides: a
-- tank, a healer. His HP goes on growing, so a strong team still gets to see his fight.
SecretBoss.STRONGEST = 80000
-- What a win pays besides the roll (proposal: a little, Infinite is where gems come from). It was 2 large scrolls until
-- 2027-01-01: he comes about 4 times an hour, so that was as much XP as all of Infinite's waves pay now.
SecretBoss.PAY = { gems = 500, scroll = "medium", scrolls = 3 }
-- Each piece's chance on a win (owner's example). One roll, rarest first, so a win drops one piece at most.
SecretBoss.RARITIES = { "Divine", "Secret", "Mythic", "Legendary" }
SecretBoss.ODDS = {
	Divine = 1 / 100000,
	Secret = 1 / 20000,
	Mythic = 0.00033,
	Legendary = 0.0997,
} :: { [string]: number }

-- What the result screen is told ("SecretBossResult").
export type Result = {
	won: boolean,
	-- His HP left in percent, on a loss.
	bossLeft: number?,
	gems: number,
	scroll: string,
	scrolls: number,
	-- The piece that dropped, nil for none.
	drop: { gearId: string, quality: number }?,
	-- AUTO SELL sold it, for this.
	soldGems: number,
	-- The bag was full: it's kept, and goes in when there's room.
	kept: boolean,
	seconds: number,
	falls: number,
	-- Seconds until Infinite goes on by itself, and the wave it goes on with.
	next: number,
	wave: number,
}

SecretBoss.byPiece = {} :: { [string]: boolean }
for _, piece in SecretBoss.BOSS.items do
	SecretBoss.byPiece[piece.id] = true
end

-- The fight at a team's power.
function SecretBoss.plan(power: number): BattleTypes.StagePlan
	local plan = BossFights.plan(SecretBoss.ID, power)
	plan.attackScale = BossFights.plan(SecretBoss.ID, math.min(power, SecretBoss.STRONGEST)).attackScale
	return plan
end

-- The chance of everything rarer than `rarity` in the same roll (Passes.dropChance wants it).
function SecretBoss.rarer(rarity: string): number
	local sum = 0
	for _, other in SecretBoss.RARITIES do
		if other == rarity then
			break
		end
		for _, piece in SecretBoss.BOSS.items do
			if piece.rarity == other then
				sum += SecretBoss.ODDS[other]
			end
		end
	end
	return sum
end

-- A win's roll: the piece it drops, or nil. `times` (Passes.dropTimes) multiplies every chance.
function SecretBoss.rollDrop(rng: Random, times: number?): string?
	local roll = rng:NextNumber() / (times or 1)
	local floor = 0
	for _, rarity in SecretBoss.RARITIES do
		for _, piece in SecretBoss.BOSS.items do
			if piece.rarity == rarity then
				floor += SecretBoss.ODDS[rarity]
				if roll < floor then
					return piece.id
				end
			end
		end
	end
	return nil
end

return SecretBoss
