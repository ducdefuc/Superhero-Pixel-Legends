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
-- Its TEST LAB (lab) puts one hero or pet against dummies that never attack or fall, to look at
-- its ultimate or skill; the save's team and AUTO come back when it ends.
--
-- Story mode: the client asks for a stage ("StartStage", key, difficulty). If the player has it
-- open (StoryRules.unlocked), their battle becomes that stage (BattleSim with a StagePlan), in place
-- of their Infinite run, whose rewards stop meanwhile. When the stage ends, its result
-- (PlayerDataService.stageOver: stars, rewards) goes to the client as "StageResult", and the battle
-- waits for the next stage or for "LeaveStage", which starts their Infinite run again from its
-- checkpoint (as coming back to the game does). Each enemy that falls in a stage may drop gear
-- (PlayerDataService.storyDrop): it goes to the bag at once (a full bag sells it), and the client is
-- told ("GearDrop", the enemy's id, the gear id and the gems it was sold for, 0 if it went in the
-- bag) so it pops out of the enemy.
--
-- Boss Rush: the client asks for a run ("StartBossRush"); the battle becomes its ten bosses in a
-- row (BossRushRules.plan), as a story stage does. A boss's fall rarely drops one of its pieces
-- (PlayerDataService.bossRushDrop, told as "GearDrop"). Between bosses the player may QUIT & BANK
-- ("BankBossRush"); the run ends there, when the tenth boss falls or when every hero is down, and
-- what it paid (PlayerDataService.bossRushOver) goes to the client as "BossRushResult". The battle
-- then waits for "LeaveStage", as after a story stage. Leaving mid-run banks it between bosses and
-- counts as a defeat during a fight. "CraftDivine" (a boss's number) spends CELESTIAL SEEDS on
-- that boss's Divine piece, at any time: "BossRushCrafted" (the gear id and quality) or
-- "BossRushCraftRefused" (why).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local BattleSim = require(script.Parent.BattleSim)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)

local OriginBossProgress = require(script.Parent.Parent.OriginBoss.OriginBossProgress)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local originRandom = Random.new()

type StagePlan = BattleTypes.StagePlan

-- When the server falls behind, a battle catches up at most this many ticks in one frame and
-- skips the rest, instead of piling up work.
local MAX_TICKS_PER_FRAME = 8

type Running = {
	origin: OriginBossProgress.Run?,
	battle: BattleSim.Battle,
	-- 1, 2 or 3: how many ticks run in the time one tick takes at normal speed.
	speed: number,
	-- Battle time owed since the last tick, in seconds.
	owed: number,
	-- Whether the player paused the battle from the HUD.
	paused: boolean,
	-- The story stage being fought, nil in Infinite, with the gear its enemies have dropped so far
	-- (already in the bag), the pieces a full bag sold and their gems, and the pieces AUTO SELL
	-- sold and their gems.
	story: {
		key: string,
		difficulty: StoryConfig.Difficulty,
		drops: { PlayerDataTypes.StoryDrop },
		sold: number,
		soldGems: number,
		autoSold: number,
		autoSoldGems: number,
	}?,
	-- A Boss Rush run, nil otherwise: the pieces its bosses dropped into the bag so far, those that
	-- were sold (a full bag or AUTO SELL) and their gems, and whether its result was sent.
	rush: {
		drops: { PlayerDataTypes.StoryDrop },
		sold: number,
		soldGems: number,
		settled: boolean,
	}?,
}

local BattleService = {}

local running: { [Player]: Running } = {}
-- The BattleEvents remote, once start has found it.
local eventsRemote: RemoteEvent? = nil
-- Players who turned on admin mode's UNKILLABLE: their heroes don't drop below 1 HP.
local unkillable: { [Player]: boolean } = {}
-- Ends a Boss Rush run the player leaves (defined below).
local settleLeaving: (Player, Running) -> ()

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

-- A new battle for the player from their save: their Infinite run from its checkpoint, or a story
-- stage. Nil if they have no team yet.
local function newRun(
	player: Player,
	save: PlayerDataTypes.SaveData,
	story: StagePlan?,
	origin: OriginBossProgress.Run?
): Running?
	local team: { BattleTypes.TeamMember } = {}
	if origin then
		for slot, id in origin.squad do
			local member = Progress.battleMember(save, id, slot)
			if not member then
				return nil
			end
			table.insert(team, member)
		end
	else
		team = Progress.battleTeam(save)
	end
	if #team == 0 then
		return nil
	end
	-- Origins don't count in Infinite (owner, 2026-12-10); in story mode and Boss Rush they do
	-- (proposal).
	local countOrigins = story ~= nil
	local rush = story ~= nil and story.rush == true
	local battle = BattleSim.new(team, Random.new(), save.checkpoint, countOrigins, Progress.battlePet(save), story)
	battle.auto = save.settings.auto
	battle.unkillable = unkillable[player] == true
	return {
		battle = battle,
		speed = if table.find(BattleConfig.SPEEDS, save.settings.speed) then save.settings.speed else 1,
		owed = 0,
		paused = false,
		rush = if rush then { drops = {}, sold = 0, soldGems = 0, settled = false } else nil,
		origin = origin,
		story = if story
				and not rush
				and not origin
			then {
				key = story.key,
				difficulty = StoryRules.readDifficulty(story.difficulty) or "Normal",
				drops = {},
				sold = 0,
				soldGems = 0,
				autoSold = 0,
				autoSoldGems = 0,
			}
			else nil,
	}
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
	-- A new player, before their free recruits, has no team: their screen says Ready again after them.
	local run = newRun(player, save, nil)
	running[player] = run
	return run
end

-- Sends the player's screen their whole battle as it is now.
local function sendSnapshot(player: Player, run: Running)
	local remote = eventsRemote
	if remote then
		remote:FireClient(player, "Snapshot", BattleSim.snapshot(run.battle), run.speed, run.battle.auto, run.paused)
	end
end

-- The story stage's plan for a battle: its rounds, at its level on the difficulty.
local function stagePlan(key: string, difficulty: StoryConfig.Difficulty): StagePlan?
	local _, _, stage = StoryDefinitions.find(key)
	if stage == nil then
		return nil
	end
	local hpScale, attackScale = StoryRules.statScale(StoryDefinitions.level(stage, difficulty))
	return { key = key, difficulty = difficulty, rounds = stage.rounds, hpScale = hpScale, attackScale = attackScale }
end

-- Starts the story stage `key` on `difficulty` for the player, in place of whatever they're
-- fighting, if they have it open. Returns whether it did, and why not.
function BattleService.startStage(player: Player, key: unknown, difficulty: unknown): (boolean, string)
	local save = PlayerDataService.get(player)
	if save == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local level = StoryRules.readDifficulty(difficulty)
	if typeof(key) ~= "string" or level == nil then
		return false, "NO SUCH STAGE"
	end
	if not StoryRules.unlocked(save.story, level, key) then
		return false, "THAT STAGE IS LOCKED"
	end
	local plan = stagePlan(key, level)
	if plan == nil then
		return false, "NO SUCH STAGE"
	end
	local before = running[player]
	local run = newRun(player, save, plan)
	if run == nil then
		return false, "RECRUIT YOUR TEAM FIRST"
	end
	if before then
		-- The speed button carries over.
		run.speed = before.speed
	end
	running[player] = run
	sendSnapshot(player, run)
	return true, ""
end

-- The player leaves story mode or Boss Rush: their Infinite run starts again from its checkpoint.
-- A Boss Rush run that's still going ends first (settleLeaving).
function BattleService.leaveStage(player: Player)
	local run = running[player]
	if run == nil or (run.story == nil and run.rush == nil and run.origin == nil) then
		return
	end
	if run.rush then
		settleLeaving(player, run)
	end
	local save = PlayerDataService.get(player)
	if save == nil then
		return
	end
	local infinite = newRun(player, save, nil)
	running[player] = infinite
	if infinite then
		infinite.speed = run.speed
		sendSnapshot(player, infinite)
	end
end

-- A story stage ended: its result goes to the save and to the player's screen.
local function stageOver(player: Player, run: Running, won: boolean, seconds: number, falls: number)
	local story = run.story
	local remote = eventsRemote
	if story == nil or remote == nil then
		return
	end
	local result = PlayerDataService.stageOver(
		player,
		story.key,
		story.difficulty,
		won,
		falls,
		seconds,
		story.drops,
		story.sold,
		story.soldGems,
		story.autoSold,
		story.autoSoldGems
	)
	if result then
		remote:FireClient(player, "StageResult", result)
	end
end

-- An enemy (fighter `id`) fell in the story stage the player is fighting: it may drop gear, which
-- the client shows popping out of it.
local function enemyFell(player: Player, run: Running, id: number)
	local story = run.story
	local remote = eventsRemote
	if story == nil or remote == nil then
		return
	end
	for _, fighter in run.battle.fighters do
		if fighter.id == id then
			if fighter.side ~= "Enemy" then
				return
			end
			local drop, soldGems, autoSold =
				PlayerDataService.storyDrop(player, story.key, story.difficulty, fighter.defId)
			if drop then
				if autoSold then
					story.autoSold += 1
					story.autoSoldGems += soldGems
				elseif soldGems > 0 then
					story.sold += 1
					story.soldGems += soldGems
				else
					table.insert(story.drops, drop)
				end
				remote:FireClient(player, "GearDrop", id, drop.gearId, soldGems)
			end
			return
		end
	end
end

-- A Boss Rush boss (fighter `id`) fell: it may drop one of its pieces (rarely), which the client
-- shows popping out of it.
local function bossFell(player: Player, run: Running, id: number)
	local rush = run.rush
	local remote = eventsRemote
	if rush == nil or remote == nil then
		return
	end
	for _, fighter in run.battle.fighters do
		if fighter.id == id then
			if fighter.side ~= "Enemy" then
				return
			end
			local boss = BossRushDefinitions.get(run.battle.wave)
			if boss == nil or boss.id ~= fighter.defId then
				return
			end
			local drop, soldGems = PlayerDataService.bossRushDrop(player, boss.number)
			if drop then
				if soldGems > 0 then
					rush.sold += 1
					rush.soldGems += soldGems
				else
					table.insert(rush.drops, drop)
				end
				remote:FireClient(player, "GearDrop", id, drop.gearId, soldGems)
			end
			return
		end
	end
end

-- A Boss Rush run ended: cleared (won), banked, or lost. What it paid goes to the save and the
-- player's screen ("BossRushResult").
local function rushOver(player: Player, run: Running, won: boolean, banked: boolean, seconds: number, falls: number)
	local rush = run.rush
	local remote = eventsRemote
	if rush == nil or remote == nil or rush.settled then
		return
	end
	rush.settled = true
	local battle = run.battle
	local ending = if won then "Cleared" elseif banked then "Banked" else "Defeated"
	-- Banked: after the wave just cleared. Lost: in the middle of the wave being fought.
	local beaten = if won then #BossRushDefinitions.BOSSES elseif banked then battle.wave else battle.wave - 1
	local result =
		PlayerDataService.bossRushOver(player, ending, beaten, rush.drops, rush.sold, rush.soldGems, seconds, falls)
	if result then
		remote:FireClient(player, "BossRushResult", result)
	end
end

-- What the battle's events pay, after the client was sent them (so the screen shows the wave
-- cleared first). Infinite's waves pay as they're cleared. A story stage's rounds pay nothing; the
-- stage pays when it's won, and its enemies drop gear as they fall. A Boss Rush boss drops its gear
-- as it falls, and the run pays when it ends.
-- The team's heroes that levelled up by fighting (Progress.teamXp) take their new level in the
-- battle at once (BattleSim.setLevels), and the screen is told.
local function syncLevels(player: Player, run: Running)
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if save == nil or remote == nil then
		return
	end
	local events = BattleSim.setLevels(run.battle, Progress.battleTeam(save))
	if #events > 0 then
		remote:FireClient(player, "Events", events)
	end
end

-- Whether the fighter with this id is a hero (MORE > REWARDS counts the heroes' ultimates).
local function isHero(battle: BattleSim.Battle, id: number): boolean
	for _, fighter in battle.fighters do
		if fighter.id == id then
			return fighter.side == "Hero"
		end
	end
	return false
end

local function handleRewards(player: Player, run: Running, events: { BattleTypes.BattleEvent })
	for _, event in events do
		if event.kind == "WaveCleared" and run.story == nil and run.rush == nil and run.origin == nil then
			PlayerDataService.waveCleared(player, event.wave)
			syncLevels(player, run)
			-- MORE > SETTINGS' INFINITE: RESTART AT WAVE: the break ends back on wave 1.
			if run.battle.lab == nil and PlayerDataService.restartsAfter(player, event.wave) then
				run.battle.restartNext = true
			end
		elseif event.kind == "Ultimate" then
			if run.battle.lab == nil and isHero(run.battle, event.id) then
				PlayerDataService.track(player, "ultimates", 1)
			end
		elseif event.kind == "Defeat" and run.story == nil and run.rush == nil and run.origin == nil then
			PlayerDataService.runLost(player, event.wave)
		elseif event.kind == "Death" and run.story then
			enemyFell(player, run, event.id)
		elseif event.kind == "Death" and run.rush then
			bossFell(player, run, event.id)
		elseif event.kind == "StageOver" and run.origin then
			local save = PlayerDataService.get(player)
			if save then
				local result =
					OriginBossProgress.finish(save, run.origin, event.won, event.seconds, event.falls, originRandom)
				if result then
					PlayerDataService.changed(player)
					if eventsRemote then
						eventsRemote:FireClient(player, "OriginBossResult", result)
					end
				end
			end
		elseif event.kind == "StageOver" and run.rush then
			rushOver(player, run, event.won, event.banked == true, event.seconds, event.falls)
		elseif event.kind == "StageOver" then
			stageOver(player, run, event.won, event.seconds, event.falls)
		end
	end
end

-- Sends the battle's waiting events (BattleSim's queue) to the player's screen at once, and pays
-- what they're worth.
local function flushQueued(player: Player, run: Running)
	local remote = eventsRemote
	local events = run.battle.queued
	if remote == nil or #events == 0 then
		return
	end
	run.battle.queued = {}
	remote:FireClient(player, "Events", events)
	handleRewards(player, run, events)
end

-- QUIT & BANK: a Boss Rush run between bosses ends there, keeping its whole pile. Returns whether
-- it did.
function BattleService.bankBossRush(player: Player): boolean
	local run = running[player]
	if run == nil or run.rush == nil or not BattleSim.bank(run.battle) then
		return false
	end
	flushQueued(player, run)
	return true
end

-- Leaving a Boss Rush run that's still going: between bosses it's banked, during a fight it's lost
-- (the pile's DEFEAT_KEEP is kept).
settleLeaving = function(player: Player, run: Running)
	local rush = run.rush
	if rush == nil or rush.settled then
		return
	end
	local battle = run.battle
	if BattleSim.bank(battle) then
		flushQueued(player, run)
		return
	end
	if battle.phase ~= "Over" then
		battle.phase = "Over"
		rushOver(player, run, false, false, math.round(battle.elapsed * 10) / 10, battle.falls)
	end
end

-- Starts a Boss Rush run for the player, in place of whatever they're fighting. Subject to the
-- post-clear hourly cooldown (BossRushConfig.CLEAR_COOLDOWN). Returns whether it did, and why not.
function BattleService.startBossRush(player: Player): (boolean, string)
	local save = PlayerDataService.get(player)
	if save == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local waitSeconds = BossRushRules.cooldownLeft(save.bossRush)
	if waitSeconds > 0 then
		return false, `CELESTIAL RUSH LOCKED ({BossRushRules.formatCooldown(waitSeconds)})`
	end
	local before = running[player]
	if before and before.rush then
		settleLeaving(player, before)
	end
	local run = newRun(player, save, BossRushRules.plan())
	if run == nil then
		return false, "RECRUIT YOUR TEAM FIRST"
	end
	if before then
		run.speed = before.speed
	end
	running[player] = run
	sendSnapshot(player, run)
	return true, ""
end

-- Origin Boss snapshots the validated squad and equipped pet for this fight only.
function BattleService.startOriginBoss(
	player: Player,
	id: unknown,
	difficulty: unknown,
	squad: unknown
): (boolean, string)
	local save = PlayerDataService.get(player)
	if not save then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local spec, reason = OriginBossProgress.prepare(save, id, difficulty, squad)
	if not spec then
		return false, reason
	end
	local run = newRun(player, save, OriginBossRules.plan(spec.boss, spec.tier), spec)
	if not run then
		return false, "INVALID SQUAD"
	end
	local before = running[player]
	if before and before.rush then
		settleLeaving(player, before)
	end
	if before then
		run.speed = before.speed
	end
	save.originBoss.squads[spec.boss.origin] = table.clone(spec.squad)
	running[player] = run
	PlayerDataService.changed(player)
	sendSnapshot(player, run)
	return true, ""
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
	if run.battle.lab or run.origin then
		-- The TEST LAB picks its own team; the save's comes back when it ends.
		return
	end
	local events = BattleSim.changeTeam(run.battle, Progress.battleTeam(save), Progress.battlePet(save))
	if #events > 0 then
		remote:FireClient(player, "Events", events)
	end
end

-- Sends what the battle has waiting at once (the admin tools), so it shows even while paused. In a
-- Boss Rush run it's paid too (a boss felled by CLEAR WAVE drops its gear and goes on the pile).
local function sendQueued(player: Player, run: Running)
	if run.rush or run.origin then
		flushQueued(player, run)
		return
	end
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
	if run and (run.story or run.rush or run.origin) then
		-- A story stage or Boss Rush run stops (unpaid): the new save's Infinite run starts.
		running[player] = nil
		run = nil
	end
	if run == nil then
		local started = getOrStart(player)
		if started then
			sendSnapshot(player, started)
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
	if (command == "Wave" or command == "Boss") and (run.story or run.rush or run.origin) then
		return false, "NOT IN A STORY STAGE: LEAVE IT FIRST"
	end
	if command == "Wave" or command == "Boss" then
		if battle.lab then
			-- The TEST LAB ends (jumpTo): AUTO comes back.
			battle.auto = save.settings.auto
			remote:FireClient(player, "Auto", battle.auto)
		end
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
		if battle.lab then
			return false, "NOT IN THE TEST LAB: ITS DUMMIES STAY UP"
		end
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

-- What the TEST LAB tests, as AdminService checked it: a hero or pet by id, against 1 to 5 dummies,
-- the hero with or without the save's team behind it, and whether it fires again by itself.
export type LabSpec = {
	kind: "Hero" | "Pet",
	id: string,
	dummies: number,
	allies: boolean,
	repeats: boolean,
}

-- Admin mode's TEST LAB (BattleSim.startLab), on the admin save:
--   "Start" (value: a LabSpec) starts it over with that hero or pet. A hero stands in the front place
--   at its level on the save, with the save's team in the places behind it if `allies`; a pet comes
--   with the save's team, at grade S. AUTO goes off for it, so only the subject fires.
--   "Fire" fires the subject now, "Repeat" (value: on or off) fires it again and again.
--   "Exit" ends it: the battle starts over on the save's checkpoint, with its team, pet and AUTO.
-- Returns whether it did it, and what to tell the player.
function BattleService.lab(player: Player, command: string, value: any): (boolean, string)
	local run = running[player]
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if run == nil or save == nil or remote == nil then
		return false, "NO BATTLE RUNNING"
	end
	local battle = run.battle
	if run.story or run.rush or run.origin then
		return false, "NOT IN A STORY STAGE: LEAVE IT FIRST"
	end
	if command == "Start" then
		local spec = value :: LabSpec
		local team: { BattleTypes.TeamMember } = {}
		local pet: BattleTypes.BattlePet? = nil
		local name
		if spec.kind == "Hero" then
			local subject = Progress.battleMember(save, spec.id, 1)
			if subject == nil then
				return false, "THE SAVE DOESN'T OWN THAT HERO"
			end
			table.insert(team, subject)
			if spec.allies then
				for _, member in Progress.battleTeam(save) do
					if member.id ~= spec.id and #team < #BattleConfig.HERO_HOME_X then
						member.slot = #team + 1
						table.insert(team, member)
					end
				end
			end
			name = HeroDefinitions[spec.id].name
		else
			team = Progress.battleTeam(save)
			if #team == 0 then
				return false, "THE SAVE HAS NO TEAM"
			end
			pet = { petId = spec.id, quality = 1 }
			name = PetDefinitions[spec.id].name
		end
		battle.auto = false
		local lab: BattleSim.Lab = { kind = spec.kind, id = spec.id, dummies = spec.dummies, repeats = spec.repeats }
		remote:FireClient(player, "Events", BattleSim.startLab(battle, lab, team, pet))
		remote:FireClient(player, "Auto", false)
		return true, `TEST LAB: {string.upper(name)}`
	end
	if battle.lab == nil then
		return false, "THE TEST LAB ISN'T RUNNING"
	end
	if command == "Fire" then
		local fired = BattleSim.labFire(battle)
		sendQueued(player, run)
		return fired, if fired then "FIRE!" else "NOTHING TO FIRE"
	elseif command == "Repeat" then
		BattleSim.setLabRepeat(battle, value == true)
		return true, if value == true then "REPEAT ON" else "REPEAT OFF"
	elseif command == "Exit" then
		battle.auto = save.settings.auto
		remote:FireClient(
			player,
			"Events",
			BattleSim.jumpTo(battle, save.checkpoint, Progress.battleTeam(save), Progress.battlePet(save))
		)
		remote:FireClient(player, "Auto", battle.auto)
		return true, "TEST LAB CLOSED"
	end
	return false, "UNKNOWN COMMAND"
end

-- Whether the player's battle is a TEST LAB.
function BattleService.labRunning(player: Player): boolean
	local run = running[player]
	return run ~= nil and run.battle.lab ~= nil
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

	battleRequest.OnServerEvent:Connect(
		function(player: Player, action: unknown, value: unknown, extra: unknown, squad: unknown)
			if action == "Ready" then
				-- Also covers a client that reopens its screen: it gets the battle as it is now.
				local run = getOrStart(player)
				if run == nil then
					return
				end
				sendSnapshot(player, run)
				return
			elseif action == "StartStage" then
				local started, reason = BattleService.startStage(player, value, extra)
				if not started then
					battleEvents:FireClient(player, "StageRefused", reason)
				end
				return
			elseif action == "LeaveStage" then
				BattleService.leaveStage(player)
				return
			elseif action == "StartOriginBoss" then
				local ok, reason = BattleService.startOriginBoss(player, value, extra, squad)
				if not ok then
					battleEvents:FireClient(player, "OriginBossRefused", reason)
				end
				return
			elseif action == "CraftOriginPiece" then
				local save = PlayerDataService.get(player)
				if not save then
					return
				end
				local piece, reason = OriginBossProgress.craft(save, value, originRandom)
				if piece then
					PlayerDataService.changed(player)
					battleEvents:FireClient(player, "OriginPieceCrafted", piece.gearId, piece.quality)
				else
					battleEvents:FireClient(player, "OriginPieceRefused", reason)
				end
				return
			elseif action == "StartBossRush" then
				local started, reason = BattleService.startBossRush(player)
				if not started then
					battleEvents:FireClient(player, "StageRefused", reason)
				end
				return
			elseif action == "BankBossRush" then
				BattleService.bankBossRush(player)
				return
			elseif action == "CraftDivine" then
				if typeof(value) ~= "number" or value ~= value then
					return
				end
				local piece, reason = PlayerDataService.bossRushCraft(player, value :: number)
				if piece then
					battleEvents:FireClient(player, "BossRushCrafted", piece.gearId, piece.quality)
				else
					battleEvents:FireClient(player, "BossRushCraftRefused", reason)
				end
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
			elseif action == "Ability" then
				-- A tap on one of a hero's ability squares (its fighter id and the piece's slot); the battle
				-- ignores it while paused or unless that ability is ready.
				if not run.paused and typeof(value) == "number" and typeof(extra) == "string" then
					BattleSim.requestAbility(run.battle, value, extra)
				end
			end
		end
	)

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
			-- An ultimate (its cut-in pause, then its animation) and a Boss Rush break between bosses
			-- last the same real time at every speed.
			local rate = if BattleSim.ultimatePlaying(run.battle) or BattleSim.rushBreak(run.battle)
				then 1
				else run.speed
			run.owed += deltaTime * rate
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
				-- With the real seconds between steps, which the client glides moves over.
				battleEvents:FireClient(player, "Events", events, tickLength / rate)
			end
			handleRewards(player, run, events)
		end
	end)
end

return BattleService
