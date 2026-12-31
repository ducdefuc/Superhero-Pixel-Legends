--!strict
-- Tells every server of the game about a Secret, Divine or LIMITED hero someone recruited, or won from an event's boss
-- (owner, 2026-12-31; it was the player's own server only). Here the chat hears it at once, in the other servers a second
-- or two later (MessagingService). SummonService and BattleService say who and what, Client/Summon/PullChat makes the line.
--
-- A message that's lost is only a chat line that isn't there, so nothing is sent twice. A playtest in Studio talks to
-- nobody else: its recruits aren't real, and live players would read them.

local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TOPIC = "Pulls"
-- Seconds before listening is tried again, longer each time.
local RETRY = 5
local TRIES = 6

-- What one server tells the others.
export type Pull = { server: string, name: string, hero: string, boss: string? }

-- What it needs from outside: `say` tells everyone in this server, `send` every server (this one too).
export type Ports = {
	server: string,
	say: (name: string, heroId: string, bossId: string?) -> (),
	send: (pull: Pull) -> (),
}

export type GlobalPulls = {
	announce: (name: string, heroId: string, bossId: string?) -> (),
	-- A message came in from some server.
	received: (data: any) -> (),
}

local GlobalPulls = {}

function GlobalPulls.new(ports: Ports): GlobalPulls
	return {
		announce = function(name: string, heroId: string, bossId: string?)
			ports.say(name, heroId, bossId)
			ports.send({ server = ports.server, name = name, hero = heroId, boss = bossId })
		end,
		received = function(data: any)
			if
				typeof(data) ~= "table"
				or typeof(data.name) ~= "string"
				or typeof(data.hero) ~= "string"
				or (data.boss ~= nil and typeof(data.boss) ~= "string")
				-- Said here already.
				or data.server == ports.server
			then
				return
			end
			ports.say(data.name, data.hero, data.boss)
		end,
	}
end

local alone = RunService:IsStudio()

local pulls = GlobalPulls.new({
	server = game.JobId,
	say = function(name: string, heroId: string, bossId: string?)
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Summon") :: RemoteEvent
		remote:FireAllClients("Announced", name, heroId, bossId)
	end,
	send = function(pull: Pull)
		if alone then
			return
		end
		task.spawn(function()
			local ok, why = pcall(MessagingService.PublishAsync, MessagingService, TOPIC, pull)
			if not ok then
				warn(`GlobalPulls: the other servers weren't told ({why})`)
			end
		end)
	end,
})

-- `player` got the hero, from the boss `bossId` if it wasn't recruited.
function GlobalPulls.announce(player: Player, heroId: string, bossId: string?)
	pulls.announce(player.DisplayName, heroId, bossId)
end

-- Listens to the other servers.
function GlobalPulls.start()
	if alone then
		return
	end
	task.spawn(function()
		for try = 1, TRIES do
			local ok, why = pcall(MessagingService.SubscribeAsync, MessagingService, TOPIC, function(message: any)
				pulls.received(message.Data)
			end)
			if ok then
				return
			end
			warn(`GlobalPulls: can't listen to the other servers ({why})`)
			task.wait(RETRY * try)
		end
	end)
end

return GlobalPulls
