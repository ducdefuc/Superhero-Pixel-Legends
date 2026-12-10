--!strict
-- Runs one wave battle per player and sends what happens to that player's client.
-- A player's battle starts when their client says the battle screen is ready, from their save: their
-- team (with its heroes' levels), starting at their checkpoint wave, with their speed and AUTO. A
-- new player has no team until their free recruits (SummonService); their client says it's ready
-- again after them.
-- Every cleared wave's rewards go to their save (PlayerDataService). When the Heroes menu closes,
-- the client sends the team it shows; a changed team, or one whose heroes levelled up, restarts the
-- wave being fought. So does equipping another pet (PetService calls refresh).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BattleSim = require(script.Parent.BattleSim)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)

-- When the server falls behind, a battle catches up at most this many ticks in one frame and
-- skips the rest, instead of piling up work.
local MAX_TICKS_PER_FRAME = 8

type Running = {
	battle: BattleSim.Battle,
	-- 1, 2 or 3: how many ticks run in the time one tick takes at normal speed.
	speed: number,
	-- Battle time owed since the last tick, in seconds.
	owed: number,
	-- Whether the player paused the battle from the HUD.
	paused: boolean,
}

local BattleService = {}

local running: { [Player]: Running } = {}
-- The BattleEvents remote, once start has found it.
local eventsRemote: RemoteEvent? = nil

-- The hero ids a client sent as its team, if that's what they are: a list of strings, no longer
-- than a full team. Whether the player can field them is up to PlayerDataService.setTeam.
local function readTeam(value: unknown): { string }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [any]: any }
	local team = {}
	for index = 1, #BattleConfig.HERO_HOME_X do
		local heroId = list[index]
		if heroId == nil then
			break
		end
		if typeof(heroId) ~= "string" then
			return nil
		end
		table.insert(team, heroId)
	end
	return team
end

-- The player's battle, started from their save the first time. Waits for the save to load; nil if
-- it can't be loaded.
local function getOrStart(player: Player): Running?
	local save = PlayerDataService.waitFor(player)
	if save == nil then
		return nil
	end
	local existing = running[player]
	if existing then
		return existing
	end
	local team = Progress.battleTeam(save)
	if #team == 0 then
		-- A new player, before their free recruits: their screen says Ready again after them.
		return nil
	end
	-- This is Infinite, where origins don't count (owner, 2026-12-10).
	local countOrigins = false
	local battle = BattleSim.new(team, Random.new(), save.checkpoint, countOrigins, Progress.battlePet(save))
	battle.auto = save.settings.auto
	local run: Running = {
		battle = battle,
		speed = if table.find(BattleConfig.SPEEDS, save.settings.speed) then save.settings.speed else 1,
		owed = 0,
		paused = false,
	}
	running[player] = run
	return run
end

-- The player's team or equipped pet may have changed in their save: their battle takes them, which
-- restarts the wave being fought if anything is different (BattleSim.changeTeam).
function BattleService.refresh(player: Player)
	local run = running[player]
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if run == nil or save == nil or remote == nil then
		return
	end
	local events = BattleSim.changeTeam(run.battle, Progress.battleTeam(save), Progress.battlePet(save))
	if #events > 0 then
		remote:FireClient(player, "Events", events)
	end
end

function BattleService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local battleEvents = remotes:WaitForChild("BattleEvents") :: RemoteEvent
	local battleRequest = remotes:WaitForChild("BattleRequest") :: RemoteEvent
	eventsRemote = battleEvents

	battleRequest.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		if action == "Ready" then
			-- Also covers a client that reopens its screen: it gets the battle as it is now.
			local run = getOrStart(player)
			if run == nil then
				return
			end
			battleEvents:FireClient(
				player,
				"Snapshot",
				BattleSim.snapshot(run.battle),
				run.speed,
				run.battle.auto,
				run.paused
			)
			return
		end
		local run = running[player]
		if run == nil then
			return
		end
		if action == "SetSpeed" then
			if typeof(value) == "number" and table.find(BattleConfig.SPEEDS, value) then
				run.speed = value
				battleEvents:FireClient(player, "Speed", value)
				PlayerDataService.saveSettings(player, run.speed, run.battle.auto)
			end
		elseif action == "SetAuto" then
			if typeof(value) == "boolean" then
				run.battle.auto = value
				battleEvents:FireClient(player, "Auto", value)
				PlayerDataService.saveSettings(player, run.speed, run.battle.auto)
			end
		elseif action == "SetPaused" then
			if typeof(value) == "boolean" then
				run.paused = value
				battleEvents:FireClient(player, "Paused", value)
			end
		elseif action == "SetTeam" then
			local team = readTeam(value)
			if team and PlayerDataService.setTeam(player, team) then
				BattleService.refresh(player)
			end
		elseif action == "Ultimate" then
			-- A tap on a hero card; the battle ignores it while paused or unless charged.
			if not run.paused and typeof(value) == "number" then
				BattleSim.requestUltimate(run.battle, value)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		running[player] = nil
	end)

	local tickLength = 1 / BattleConfig.TICK_RATE
	RunService.Heartbeat:Connect(function(deltaTime)
		for player, run in running do
			if run.paused then
				continue
			end
			-- An ultimate (its cut-in pause, then its animation) lasts the same real time at every speed.
			run.owed += deltaTime * (if BattleSim.ultimatePlaying(run.battle) then 1 else run.speed)
			local events: { BattleTypes.BattleEvent } = {}
			local ticks = 0
			while run.owed >= tickLength and ticks < MAX_TICKS_PER_FRAME do
				run.owed -= tickLength
				ticks += 1
				local stepEvents = BattleSim.step(run.battle, tickLength)
				table.move(stepEvents, 1, #stepEvents, #events + 1, events)
			end
			if run.owed >= tickLength then
				run.owed = 0
			end
			if #events > 0 then
				battleEvents:FireClient(player, "Events", events)
			end
			-- Rewards after the events, so the screen shows the wave cleared first.
			for _, event in events do
				if event.kind == "WaveCleared" then
					PlayerDataService.waveCleared(player, event.wave)
				end
			end
		end
	end)
end

return BattleService
