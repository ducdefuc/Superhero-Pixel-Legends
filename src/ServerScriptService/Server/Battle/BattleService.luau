--!strict
-- Runs one wave battle per player and sends what happens to that player's client.
-- A player's battle starts when their client says the battle screen is ready, from their save: their
-- team (with its heroes' levels), starting at their checkpoint wave, with their speed and AUTO. A
-- new player has no team until their free recruits (SummonService); their client says it's ready
-- again after them.
-- Every cleared wave's rewards go to their save (PlayerDataService). When the Heroes menu closes,
-- the client sends the team it shows; a changed team, or one whose heroes levelled up, restarts the
-- wave being fought. So does equipping another pet (PetService calls refresh).
-- Admin mode (AdminService) swaps the save, which starts the battle over (restartFromSave), and
-- uses the battle tools here (admin).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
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
-- Players who turned on admin mode's UNKILLABLE: their heroes don't drop below 1 HP.
local unkillable: { [Player]: boolean } = {}

-- The hero ids a client sent as its team, if that's what they are: a list of strings (one per place,
-- "" for an open one: TeamSlots), no longer than a full team. Whether the player can field them is
-- up to PlayerDataService.setTeam.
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
	battle.unkillable = unkillable[player] == true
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

-- Sends what the battle has waiting at once (the admin tools), so it shows even while paused.
local function sendQueued(player: Player, run: Running)
	local remote = eventsRemote
	local events = run.battle.queued
	if remote and #events > 0 then
		run.battle.queued = {}
		remote:FireClient(player, "Events", events)
	end
end

-- The player's save was swapped (admin mode on or off): their battle starts over from it, on its
-- checkpoint wave with its team, pet, speed and AUTO. A save without a team stops the battle.
function BattleService.restartFromSave(player: Player)
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if save == nil or remote == nil then
		return
	end
	local team = Progress.battleTeam(save)
	if #team == 0 then
		running[player] = nil
		return
	end
	local run = running[player]
	if run == nil then
		local started = getOrStart(player)
		if started then
			remote:FireClient(
				player,
				"Snapshot",
				BattleSim.snapshot(started.battle),
				started.speed,
				started.battle.auto,
				started.paused
			)
		end
		return
	end
	run.battle.auto = save.settings.auto
	run.speed = if table.find(BattleConfig.SPEEDS, save.settings.speed) then save.settings.speed else 1
	run.battle.unkillable = unkillable[player] == true
	remote:FireClient(player, "Events", BattleSim.jumpTo(run.battle, save.checkpoint, team, Progress.battlePet(save)))
	remote:FireClient(player, "Speed", run.speed)
	remote:FireClient(player, "Auto", run.battle.auto)
end

-- Admin mode's battle tools; AdminService checks that the player may use them and what they sent.
--   "Wave" (value: the wave) and "Boss" (the boss of the wave being fought) start it over there.
--   "Energy" charges every hero's ultimate, "ClearWave" fells every enemy.
--   "Unkillable" (value: on or off) keeps the heroes from falling, in this battle and the next.
--   "Status" (value: an effect, target: "Heroes", "Enemies", "FrontEnemy" or a fighter id) gives
--   that effect; "ClearStatuses" takes every effect off everyone.
-- Returns whether it did it, and what to tell the player.
function BattleService.admin(player: Player, command: string, value: any, target: any): (boolean, string)
	if command == "Unkillable" then
		local on = value == true
		unkillable[player] = if on then true else nil
		local run = running[player]
		if run then
			run.battle.unkillable = on
		end
		return true, if on then "HEROES CAN'T FALL" else "HEROES CAN FALL AGAIN"
	end
	local run = running[player]
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if run == nil or save == nil or remote == nil then
		return false, "NO BATTLE RUNNING"
	end
	local battle = run.battle
	if command == "Wave" or command == "Boss" then
		local wave = if typeof(value) == "number" then value else battle.wave
		if command == "Boss" then
			-- Between waves, the boss of the next one.
			local now = battle.wave + (if battle.phase == "WaveBreak" then 1 else 0)
			wave = now + Waves.wavesToBoss(now)
		end
		remote:FireClient(
			player,
			"Events",
			BattleSim.jumpTo(battle, wave, Progress.battleTeam(save), Progress.battlePet(save))
		)
		return true, `WAVE {wave}`
	elseif command == "Energy" then
		local count = BattleSim.fillEnergy(battle)
		sendQueued(player, run)
		return count > 0, if count > 0 then "ULTIMATES CHARGED" else "NO HERO STANDING"
	elseif command == "ClearWave" then
		local cleared = BattleSim.clearEnemies(battle)
		sendQueued(player, run)
		return cleared, if cleared then "WAVE CLEARED" else "NOT NOW: TRY AGAIN WHEN THE FIGHT IS ON"
	elseif command == "Status" then
		local count = BattleSim.testStatus(battle, value, target)
		sendQueued(player, run)
		local name = string.upper(StatusEffects.DEFINITIONS[value :: StatusEffects.Effect].name)
		return count > 0, if count > 0 then `{name} ON {count}` else `NO ONE TOOK {name}`
	elseif command == "ClearStatuses" then
		local count = BattleSim.clearStatuses(battle)
		sendQueued(player, run)
		return true, `{count} EFFECTS TAKEN OFF`
	end
	return false, "UNKNOWN COMMAND"
end

-- In Studio only: ServerStorage.BattleTest, a BindableFunction for tests run from Studio (a test
-- script gets its own copy of every module, so it can't reach the running battles any other way).
--   Invoke("Fighters", player) -> { {id, side, defId, alive, hp, maxHp, statuses} }
--   Invoke("Status", player, fighterId, effect, seconds?, strength?, sourceId?) -> whether it took
-- The second gives a fighter a status effect (BattleSim.applyStatus), as nothing in the game gives
-- most of them yet.
local function makeStudioHook()
	local hook = Instance.new("BindableFunction")
	hook.Name = "BattleTest"
	hook.OnInvoke = function(command: string, player: Player, ...: any): any
		local run = running[player]
		if run == nil then
			return nil
		end
		local battle = run.battle
		if command == "Fighters" then
			local list = {}
			for _, info in BattleSim.snapshot(battle).fighters do
				table.insert(list, {
					id = info.id,
					side = info.side,
					defId = info.defId,
					alive = info.hp > 0,
					hp = info.hp,
					maxHp = info.maxHp,
					statuses = info.statuses,
				})
			end
			return list
		elseif command == "Status" then
			local fighterId, effect, seconds, strength, sourceId = ...
			return BattleSim.applyStatus(battle, fighterId, effect, seconds, strength, sourceId)
		end
		return nil
	end
	hook.Parent = game:GetService("ServerStorage")
end

function BattleService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local battleEvents = remotes:WaitForChild("BattleEvents") :: RemoteEvent
	local battleRequest = remotes:WaitForChild("BattleRequest") :: RemoteEvent
	eventsRemote = battleEvents
	if RunService:IsStudio() then
		makeStudioHook()
	end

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
		unkillable[player] = nil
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
