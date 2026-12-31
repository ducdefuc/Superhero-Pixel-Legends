--!strict
-- Which Secret and Divine recruits the chat of every server hears about, and when (owner, 2026-12-23). The
-- pulls come from the server's own rolls and wait here in the order they're revealed. The player's
-- screen only says "the next one has been shown" (SummonService's "Revealed"), so the chat never
-- spoils a reveal, and a client can neither name a hero nor announce one it didn't pull. Pulls that
-- were never shown go out when the player recruits again or leaves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)

type SummonResult = SummonTypes.SummonResult

export type Announcer = {
	-- A recruit's results: its Secrets and Divines wait to be shown.
	queue: (player: Player, results: { SummonResult }) -> (),
	-- The player's reveal has shown the next waiting hero. Nothing happens if none waits.
	revealed: (player: Player) -> (),
	-- Announces everything still waiting for the player.
	flush: (player: Player) -> (),
}

local PullAnnouncer = {}

-- `announce` tells everyone about one pull (GlobalPulls).
function PullAnnouncer.new(announce: (player: Player, heroId: string) -> ()): Announcer
	local waiting: { [Player]: { string } } = {}

	local function revealed(player: Player)
		local heroes = waiting[player]
		if heroes == nil then
			return
		end
		local heroId = table.remove(heroes, 1) :: string
		if #heroes == 0 then
			waiting[player] = nil
		end
		announce(player, heroId)
	end

	local function flush(player: Player)
		while waiting[player] do
			revealed(player)
		end
	end

	local function queue(player: Player, results: { SummonResult })
		flush(player)
		local heroes = {}
		for _, result in results do
			-- Every Secret or higher pull is an "Item", and the reveal plays its cinematic for exactly
			-- those (SummonConfig.isHeroItem).
			if result.outcome == "Item" then
				table.insert(heroes, result.heroId)
			end
		end
		if #heroes > 0 then
			waiting[player] = heroes
		end
	end

	return { queue = queue, revealed = revealed, flush = flush }
end

return PullAnnouncer
