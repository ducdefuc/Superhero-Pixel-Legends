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
-- (PlayerDataService.bossRushDrop, previewed as "RushDrop"). Between bosses the player may CASH OUT
-- ("BankBossRush"); the run ends there, when the tenth boss falls or when every hero is down, and
-- what it paid (PlayerDataService.bossRushOver) goes to the client as "BossRushResult". The battle
-- then waits for "LeaveStage". Leaving an unfinished attempt discards its pile and drops.
-- "CraftDivine" (a boss's number) spends CELESTIAL SEEDS on
-- that boss's Divine piece, at any time: "BossRushCrafted" (the gear id and quality) or
-- "BossRushCraftRefused" (why).
--
-- World Boss (docs/WORLD_BOSS.md): the client asks for a fight ("StartWorldBoss"); the battle becomes
-- the main team against this window's boss with what's left of the shared HP (WorldBossRules.plan),
-- or the client hears why not ("WorldBossRefused"). The damage dealt him goes to the shared HP, the
-- leaderboard and the save every SEND_EVERY seconds (WorldBossService.addDamage), which also brings
-- the HP other players took off him; he falls mid-fight when it runs out. When the fight ends (he
-- falls, the team falls, the CAP, or the window closes), the rest is sent and the client gets
-- "WorldBossResult" (how it ended, the damage it counted, the window's total and its bags so far).
-- Leaving a fight, or the game, still sends its damage.
--
-- Raids (docs/RAIDS.md, RD4, solo): the client asks for a raid ("StartRaid", the boss's id, the
-- difficulty and the team, or nil for the last raid team); the battle becomes that boss alone
-- (RaidsRules.plan), or the client hears why not ("RaidRefused"). When it ends, the save is paid
-- (RaidsProgress.finish) and the client gets "RaidResult". With AUTO RAID on ("SetAutoRaid", on or
-- off: "AutoRaid" answers), a win starts the same raid again after AUTO_COUNTDOWN seconds
-- ("RaidAgain", the seconds), unless the player left it or turned AUTO RAID off meanwhile; a full
-- gear bag stops it ("AutoRaidStopped", why). A loss ends it.
--
-- The secret boss (docs/BOSS_FIGHTS.md, "The secret boss"): after a cleared Infinite wave he may show up
-- (SecretBoss.CHANCE). The battle stands still and the client gets "SecretBoss" (the seconds to choose), and
-- answers with "SecretBoss": "Seen" (the pop-up is on the screen), "Info" (MORE INFO, open or closed), "Fight" or
-- "Ignore"; "SecretBossGone" says he's gone again. His fight takes the run's place. When it ends the client gets
-- "SecretBossResult", and Infinite goes on after SecretBoss.RESULT seconds or on "LeaveStage": with the next wave
-- after a win, from wave 1 after a loss or if the player left the fight.
--
-- Coming back (docs/IDLE_REJOIN.md): what AUTO was fighting (resumePoint) goes in the save as the
-- player leaves. On the first "Ready" of their next visit that stage, raid or World Boss starts in place
-- of Infinite, with AUTO as it was ("StoryAuto", "AutoRaid", "WorldAuto"). The client says when Story's or
-- World Boss's AUTO changes ("ModeAutos", Story's and whether World Boss's is on). For the idle rejoin,
-- AutoRejoin also asks what the battle is doing (idleState).
--
-- Analytics: every fight's start and end, and the time spent in each mode, go to Roblox's analytics
-- (ModeAnalytics), to see which modes are played most.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StageSkips = require(script.Parent.Parent.Shop.StageSkips)
local InfinitySpend = require(script.Parent.Parent.Shop.InfinitySpend)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local ArenaSession = require(script.Parent.Parent.Arena.ArenaSession)
local BattleSim = require(script.Parent.BattleSim)
local DuelSession = require(script.Parent.DuelSession)
local ModeAnalytics = require(script.Parent.ModeAnalytics)
local TradeService = require(script.Parent.Parent.Trade.TradeService)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)

local OriginBossProgress = require(script.Parent.Parent.OriginBoss.OriginBossProgress)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local WorldBossRules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildService = require(script.Parent.Parent.Guild.GuildService)
local GlobalPulls = require(script.Parent.Parent.Summon.GlobalPulls)
local WorldBossService = require(script.Parent.Parent.WorldBoss.WorldBossService)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)
local RaidsConfig = require(ReplicatedStorage.Features.Raids.RaidsConfig)
local RaidsRules = require(ReplicatedStorage.Features.Raids.RaidsRules)
local RaidsProgress = require(script.Parent.Parent.Raids.RaidsProgress)
local RaidParty = require(script.Parent.Parent.Raids.RaidParty)
local ResumeData = require(script.Parent.Parent.Idle.ResumeData)
local SecretBoss = require(ReplicatedStorage.Features.SecretBoss.SecretBoss)
local SecretBossOffer = require(script.Parent.Parent.SecretBoss.SecretBossOffer)
local SecretBossProgress = require(script.Parent.Parent.SecretBoss.SecretBossProgress)
local originRandom = Random.new()
local raidRandom = Random.new()

type StagePlan = BattleTypes.StagePlan

-- A World Boss fight's link to the shared HP: its window and boss, the damage taken from the battle
-- and not yet sent, whether a send is on its way, the damage the shared HP accepted, seconds until
-- the next send, and whether the fight was settled (the rest sent, the result told).
type WorldLink = {
	save: PlayerDataTypes.SaveData,
	window: number,
	boss: string,
	pending: number,
	sending: boolean,
	counted: number,
	sendTimer: number,
	settled: boolean,
}

-- A guild boss fight's link to his shared HP (GuildService), as a WorldLink.
type GuildLink = {
	save: PlayerDataTypes.SaveData,
	fight: GuildService.Fight,
	pending: number,
	sending: boolean,
	counted: number,
	sendTimer: number,
	settled: boolean,
}

type Running = {
	entrance: number?,
	-- Its number, from the first time it's sent, and how long it still waits for the player's device to have its
	-- pictures (BattleConfig.LOAD_HOLD, or LOAD_JOIN if they're `joining`), from `since`; nil once they're in.
	joining: boolean?,
	load: number?,
	loading: { left: number, since: number }?,
	origin: OriginBossProgress.Run?,
	-- A raid (RaidsProgress): its boss, difficulty and team, and whether it was settled.
	raid: RaidsProgress.Run?,
	raidCountdown: boolean?,
	world: WorldLink?,
	guild: GuildLink?,
	-- The secret boss's fight, and, in Infinite, him waiting for an answer (the battle stands still).
	secret: SecretBossProgress.Run?,
	offer: SecretBossOffer.Offer?,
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
		sales: { PlayerDataTypes.GearSale },
		sold: number,
		soldGems: number,
		autoSold: number,
		autoSoldGems: number,
		-- How it ended, nil while it's being fought.
		won: boolean?,
	}?,
	-- Pending drops live only on this attempt, never on a player save.
	rush: {
		drops: { PlayerDataTypes.StoryDrop },
		choice: number?,
		settled: boolean,
	}?,
}

local BattleService = {}
local breakSequence = 0

-- Defined below (with the World Boss fight's sending, the raids, and the idle rejoin).
local flushQueued: (Player, any) -> ()
local raidOver: (Player, Running, boolean, number, number) -> ()
local playing: (Player) -> ModeAnalytics.Mode?
local teamPowerOf: (PlayerDataTypes.SaveData, squad: { string }?) -> number
-- Hear of every fight that starts, and of every one that ends and every Infinite run that's lost (BattleService.onFight
-- and onResult).
local fightHandler: ((Player, ModeAnalytics.Mode) -> ())? = nil
local resultHandler: ((Player, boolean, ModeAnalytics.Mode?) -> ())? = nil

local running: { [Player]: Running } = {}
-- The BattleEvents remote, once start has found it.
local eventsRemote: RemoteEvent? = nil
-- Players who turned on admin mode's UNKILLABLE: their heroes don't drop below 1 HP.
local unkillable: { [Player]: boolean } = {}
-- A piece admin mode forced for each player's next raid win, or win over the secret boss (forceRaidPiece).
local forcedPiece: { [Player]: string } = {}
-- Players whose first "Ready" of the visit came: false while the last visit's fight is being taken up
-- (resumeFight), then true.
local greeted: { [Player]: boolean } = {}
-- Players for whom admin mode brings the secret boss after this wave.
local secretForced: { [Player]: boolean } = {}
-- Story's and World Boss's AUTO, which run on the client; nil for both off.
local modeAutos: { [Player]: { story: ResumeData.StoryAuto?, world: boolean } } = {}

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

-- The Heroes menu's saved teams (TeamSlots.PRESETS of them), each read like readTeam; nil if any
-- isn't a team.
local function readTeams(value: unknown): { { string } }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [any]: any }
	local teams = {}
	for index = 1, TeamSlots.PRESETS do
		local team = readTeam(list[index])
		if team == nil then
			return nil
		end
		teams[index] = team
	end
	return teams
end

-- A new battle for the player from their save: their Infinite run from its checkpoint, or a story
-- stage. Nil if they have no team yet.
local function newRun(
	player: Player,
	save: PlayerDataTypes.SaveData,
	story: StagePlan?,
	origin: OriginBossProgress.Run?,
	raid: RaidsProgress.Run?
): Running?
	local team: { BattleTypes.TeamMember } = {}
	local squad = if origin then origin.squad elseif raid and not raid.useActiveTeam then raid.squad else nil
	if squad then
		for slot, id in squad do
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
	-- Origins are off in a World Boss fight (W1).
	local countOrigins = story ~= nil and story.worldBoss == nil
	local rush = story ~= nil and story.rush == true
	local opening = save.tutorial == TutorialConfig.BOSS and story == nil
	local battle = BattleSim.new(
		team,
		Random.new(),
		if opening then 1 else save.checkpoint,
		countOrigins,
		Progress.battlePet(save),
		story,
		nil,
		opening
	)
	battle.auto = not opening and save.settings.auto
	battle.unkillable = opening or unkillable[player] == true
	battle.revivable = not opening
	return {
		battle = battle,
		entrance = if opening then TutorialConfig.ENTRANCE_MAX else nil,
		speed = if table.find(BattleConfig.SPEEDS, save.settings.speed) then save.settings.speed else 1,
		owed = 0,
		paused = false,
		rush = if rush then { drops = {}, settled = false } else nil,
		origin = origin,
		raid = raid,
		story = if story
				and not rush
				and not origin
				and not raid
				and story.worldBoss == nil
				and story.raidBoss == nil
			then {
				key = story.key,
				difficulty = StoryRules.readDifficulty(story.difficulty) or "Normal",
				drops = {},
				sales = {},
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
	if save == nil or save.tutorial == TutorialConfig.PICK or save.tutorial == TutorialConfig.GEAR then
		return nil
	end
	local existing = running[player]
	if existing then
		return existing
	end
	-- A new player has no team until recruiting. PickStarters starts the first fight.
	local run = newRun(player, save, nil)
	run.joining = true
	running[player] = run
	return run
end

-- Sends the player's screen their whole battle as it is now. A new one stands still until the client says "Loaded".
local loads = 0
local function sendSnapshot(player: Player, run: Running)
	local remote = eventsRemote
	if remote then
		if run.load == nil then
			loads += 1
			run.load = loads
			run.loading = {
				left = if run.joining then BattleConfig.LOAD_JOIN else BattleConfig.LOAD_HOLD,
				since = os.clock(),
			}
		end
		local snapshot = BattleSim.snapshot(run.battle)
		snapshot.load = run.load
		remote:FireClient(player, "Snapshot", snapshot, run.speed, run.battle.auto, run.paused)
		local offer = run.offer
		if offer and SecretBossOffer.up(offer) then
			remote:FireClient(player, "SecretBoss", math.ceil(offer.left))
		end
	end
end

local modes = ModeAnalytics.new({
	now = os.clock,
	guid = function()
		return game:GetService("HttpService"):GenerateGUID(false)
	end,
	players = function()
		return Players:GetPlayers()
	end,
	playing = function(player)
		return playing(player)
	end,
	own = function(player)
		local save = PlayerDataService.get(player)
		return save ~= nil and save == PlayerDataService.ownSave(player)
	end,
	played = function(player, mode, seconds)
		if mode == "Infinite" then
			PlayerDataService.infinitePlayed(player, seconds)
		end
	end,
	began = function(player, mode)
		if fightHandler then
			fightHandler(player, mode)
		end
	end,
	ended = function(player, won, mode)
		if resultHandler then
			resultHandler(player, won, mode)
		end
	end,
	-- Set by PlayerAnalyticsService, from what the client says.
	handsOn = function(player)
		return player:GetAttribute("HandsOn") == true
	end,
})

-- The client has the pictures of fight `load` (any value it sent), or gave up on some of them (`whole` is false).
-- `waited`: the seconds it says it took, which leave out how long a device that's joining was busy before.
local function loaded(player: Player, load: unknown, whole: boolean, waited: unknown)
	local run = running[player]
	local loading = if run then run.loading else nil
	if run and loading and (load == nil or run.load == load) then
		run.loading = nil
		local held = os.clock() - loading.since
		local seconds = if type(waited) == "number" and waited >= 0 and waited < held then waited else held
		modes.waited(player, playing(player) or "Infinite", seconds, whole)
	end
end

-- Party runs own a separate clock. Infinite stays parked, including its pause and wave.
local function partyPlayer(id: number): Player
	return assert(Players:GetPlayerByUserId(id), "Missing party player")
end

-- An event boss's win dropped its hero: everyone in every server gets the chat line (Client/Summon/
-- PullChat), as for a Secret or Divine recruit. Admin mode's throwaway save never announces.
local function announceHero(player: Player, heroId: string, bossId: string)
	if PlayerDataService.ownSave(player) == PlayerDataService.get(player) then
		GlobalPulls.announce(player, heroId, bossId)
	end
end

local parties = RaidParty.new({
	get = function(id)
		local player = Players:GetPlayerByUserId(id)
		return if player then PlayerDataService.get(player) else nil
	end,
	admin = function(id)
		local player = partyPlayer(id)
		return PlayerDataService.ownSave(player) ~= PlayerDataService.get(player)
	end,
	available = function(id)
		local run = running[partyPlayer(id)]
		return run ~= nil
			and not BattleService.inChallenge(partyPlayer(id))
			and not (run.story or run.raid or run.rush or run.world or run.guild or run.origin or run.battle.lab)
			and not (run.secret or run.offer)
	end,
	name = function(id)
		return partyPlayer(id).DisplayName
	end,
	send = function(id, key, ...)
		local player = Players:GetPlayerByUserId(id)
		if eventsRemote and player then
			eventsRemote:FireClient(player, key, ...)
		end
	end,
	restore = function(id)
		local player = partyPlayer(id)
		local run = running[player]
		local save = PlayerDataService.get(player)
		if run and save then
			run.battle.auto = save.settings.auto
			run.speed = save.settings.speed
			sendSnapshot(player, run)
			if eventsRemote then
				eventsRemote:FireClient(player, "AutoRaid", save.raids.auto)
			end
		end
	end,
	changed = function(id)
		PlayerDataService.changed(partyPlayer(id))
	end,
	ultimate = function(id)
		PlayerDataService.track(partyPlayer(id), "ultimates", 1)
	end,
	force = function(id)
		local player = partyPlayer(id)
		local piece = forcedPiece[player]
		forcedPiece[player] = nil
		return piece
	end,
	began = function(id, boss, difficulty)
		modes.started(partyPlayer(id), "Raids", `{boss} {difficulty}`, "In a Party")
	end,
	ended = function(id, won)
		modes.ended(partyPlayer(id), won)
	end,
	heroDropped = function(id, heroId, bossId)
		announceHero(partyPlayer(id), heroId, bossId)
	end,
	hold = BattleConfig.LOAD_HOLD,
})
local nextInvite: { [Player]: number } = {}
local challenge = ReplicatedStorage.Remotes:WaitForChild("Challenge") :: RemoteEvent
-- The arena's fights (ArenaService), once it has started.
local arena: ArenaSession.Session? = nil
local duels = DuelSession.new({
	hold = BattleConfig.LOAD_WAIT,
	now = function()
		return workspace:GetServerTimeNow()
	end,
	guid = function()
		return game:GetService("HttpService"):GenerateGUID(false)
	end,
	find = function(id)
		return Players:GetPlayerByUserId(id)
	end,
	available = function(player)
		local run = running[player]
		if
			player.Parent ~= Players
			or not DuelSession.infinite(run)
			or parties.contains(player.UserId)
			or (arena and arena.active(player))
		then
			return "BOTH PLAYERS MUST BE IN INFINITE MODE"
		end
		if TradeService.busy(player) then
			return "FINISH TRADING FIRST"
		end
		if not PlayerDataService.get(player) then
			return "PLAYER UNAVAILABLE"
		end
		return nil
	end,
	team = function(player)
		local save = assert(PlayerDataService.get(player), "Missing player profile")
		return Progress.battleTeam(save), Progress.battlePet(save)
	end,
	send = function(player, action, message)
		if action == "Start" then
			modes.started(player, "Duel")
		elseif action == "Result" then
			modes.ended(player, message.outcome == "VICTORY")
		end
		if player.Parent == Players then
			challenge:FireClient(player, action, message)
		end
	end,
})

-- In a challenge or an arena fight, or on its result: the player's own run waits.
local function parked(player: Player): boolean
	return duels.active(player) or (arena ~= nil and arena.active(player))
end

-- The same, and also while a challenge is still being asked.
function BattleService.inChallenge(player: Player): boolean
	return duels.busy(player) or parked(player)
end

function BattleService.setArena(session: ArenaSession.Session)
	arena = session
end

local challengeThrottle: { [Player]: number } = {}

-- Sends the World Boss fight's damage so far to the shared HP (yields). With `last`, everything left,
-- waiting for a send already on its way; otherwise only if none is, and the fight hears the HP left
-- (other players' damage, which can fell him) or that the window closed.
local function sendWorld(player: Player, run: Running, last: boolean)
	local world = run.world
	if world == nil then
		return
	end
	if last then
		while world.sending do
			task.wait()
		end
	elseif world.sending or world.settled then
		return
	end
	world.pending += BattleSim.worldTake(run.battle)
	local amount = world.pending
	if amount <= 0 then
		return
	end
	world.pending = 0
	world.sending = true
	local accepted, left, stopped = WorldBossService.addDamage(player, amount, world.window, world.save)
	world.sending = false
	world.counted += accepted
	if accepted == 0 and left == nil and not stopped then
		-- The stores failed: it goes with the next send.
		world.pending += amount
	end
	if last or running[player] ~= run then
		return
	end
	if left then
		BattleSim.worldSync(run.battle, left)
	end
	if stopped and left ~= 0 then
		BattleSim.worldEnd(run.battle, "Closed")
	end
	flushQueued(player, run)
end

-- A World Boss fight is over, or the player left it: the rest of its damage is sent, the save keeps
-- the best fight on this boss, and (if `tell`) the client gets its result (yields).
local function finishWorld(
	player: Player,
	run: Running,
	world: WorldLink,
	tell: boolean,
	seconds: number?,
	falls: number?
)
	sendWorld(player, run, true)
	-- A failed periodic send normally rides the next one. Give the final batch
	-- one retry too, but never retry damage the store already accepted.
	if world.pending > 0 then
		sendWorld(player, run, true)
	end
	local data = world.save
	local total = world.counted
	if data == PlayerDataService.get(player) or data == PlayerDataService.ownSave(player) then
		local best = data.worldBoss.best
		best[world.boss] = math.max(best[world.boss] or 0, world.counted)
		local entry = WorldBossRules.owedFor(data.worldBoss, world.window)
		if entry then
			total = entry.damage
		end
		if player.Parent == Players and running[player] == run then
			PlayerDataService.changed(player)
		end
	end
	local remote = eventsRemote
	if tell and remote and player.Parent == Players and running[player] == run then
		remote:FireClient(player, "WorldBossResult", {
			window = world.window,
			boss = world.boss,
			ending = BattleSim.worldEnding(run.battle) or "Defeated",
			damage = world.counted,
			total = total,
			bags = WorldBossRules.damageBags(total),
			seconds = seconds or 0,
			falls = falls or 0,
		})
	end
end

-- A previous fight may still be writing when the player starts another or disconnects.
-- Register the work before spawning it and always release the wait, even on an error.
local settling: { [Player]: number } = {}
local function settleWorld(player: Player, run: Running, tell: boolean, seconds: number?, falls: number?)
	local world = run.world
	if world == nil or world.settled then
		return
	end
	world.settled = true
	settling[player] = (settling[player] or 0) + 1
	task.spawn(function()
		local ok, err = pcall(finishWorld, player, run, world, tell, seconds, falls)
		local remaining = settling[player] - 1
		settling[player] = if remaining > 0 then remaining else nil
		if not ok then
			warn(`[WorldBoss] Failed to settle fight for {player.UserId}: {err}`)
		end
	end)
end

-- Sends a guild boss fight's damage so far (yields), as sendWorld does.
local function sendGuild(player: Player, run: Running, last: boolean)
	local link = run.guild
	if link == nil then
		return
	end
	if last then
		while link.sending do
			task.wait()
		end
	elseif link.sending or link.settled then
		return
	end
	link.pending += BattleSim.worldTake(run.battle)
	local amount = link.pending
	if amount <= 0 then
		return
	end
	link.pending = 0
	link.sending = true
	local outcome, level, left = GuildService.damage(player.UserId, link.save, link.fight, amount)
	link.sending = false
	if outcome == "Counted" then
		link.counted += amount
	elseif outcome == "Later" then
		link.pending += amount
	end
	if last or running[player] ~= run then
		return
	end
	if outcome == "Counted" then
		BattleSim.guildSync(run.battle, level, left)
	elseif outcome == "Refused" then
		BattleSim.worldEnd(run.battle, "Closed")
	end
	flushQueued(player, run)
end

-- A guild boss fight is over, or the player left it: the rest of its damage is sent and it pays, and with `tell` the
-- client gets its result.
local function settleGuild(player: Player, run: Running, tell: boolean)
	local link = run.guild
	if link == nil or link.settled then
		return
	end
	link.settled = true
	GuildService.fightEnded(link.save)
	settling[player] = (settling[player] or 0) + 1
	task.spawn(function()
		local ok, err = pcall(function()
			sendGuild(player, run, true)
			if link.pending > 0 then
				sendGuild(player, run, true)
			end
			local save = link.save
			if save ~= PlayerDataService.get(player) and save ~= PlayerDataService.ownSave(player) then
				return
			end
			local prize, valor, best = GuildService.fightOver(player, save, link.fight, link.counted)
			local remote = eventsRemote
			if tell and remote and player.Parent == Players and running[player] == run then
				remote:FireClient(player, "GuildBossResult", {
					ending = BattleSim.worldEnding(run.battle) or "Defeated",
					boss = link.fight.boss,
					damage = link.counted,
					best = best,
					from = link.fight.level,
					to = BattleSim.guildLevel(run.battle) or link.fight.level,
					prize = prize,
					valor = valor,
				})
			end
		end)
		local remaining = settling[player] - 1
		settling[player] = if remaining > 0 then remaining else nil
		if not ok then
			warn(`[Guild] Failed to settle a boss fight for {player.UserId}: {err}`)
		end
	end)
end

local function leaving(player: Player, run: Running?)
	parties.leave(player.UserId, false)
	if run and run.world then
		settleWorld(player, run, false)
	elseif run and run.guild then
		settleGuild(player, run, false)
	elseif run and run.secret and running[player] == run and run.secret.save == PlayerDataService.get(player) then
		-- Leaving the secret boss's fight is losing it. Leaving the game isn't (playerRemoving).
		SecretBossProgress.lose(run.secret)
	end
end

-- Puts what AUTO is fighting in the player's own save as they leave, for their next visit. Not before
-- their battle came up: what the last visit left is still waiting then. Admin mode's throwaway save ends
-- with the visit, so nothing started on it is kept.
local function keepResume(player: Player, own: PlayerDataTypes.SaveData)
	if greeted[player] then
		own.resume = if PlayerDataService.get(player) == own then BattleService.resumePoint(player) else nil
	end
end

-- Called by PlayerDataService while the profile is still available. Detach first so the
-- simulation cannot produce more damage while the outstanding sends are being drained.
function BattleService.playerRemoving(player: Player)
	local own = PlayerDataService.ownSave(player)
	if own then
		keepResume(player, own)
	end
	nextInvite[player] = nil
	challengeThrottle[player] = nil
	duels.remove(player)
	if arena then
		arena.remove(player)
	end
	modes.remove(player)
	local run = running[player]
	running[player] = nil
	unkillable[player] = nil
	forcedPiece[player] = nil
	secretForced[player] = nil
	greeted[player] = nil
	modeAutos[player] = nil
	leaving(player, run)
	while settling[player] do
		task.wait()
	end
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
	local plan = StoryRules.plan(key, level)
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
	leaving(player, before)
	running[player] = run
	sendSnapshot(player, run)
	local act, chapter = StoryDefinitions.numbers(key)
	modes.started(
		player,
		"Story",
		`Act {act} Chapter {chapter} {level}`,
		AnalyticsConfig.match(teamPowerOf(save), StoryRules.stagePower(key, level))
	)
	return true, ""
end

-- What a battle is, for the shop log's line on a REVIVE.
local function battleMode(run: Running): string
	if run.story then
		return "Story " .. run.story.key
	elseif run.raid then
		return "Raid"
	elseif run.rush then
		return "Boss Rush"
	elseif run.origin then
		return "Origin Boss"
	elseif run.secret then
		return "Secret Boss"
	end
	return "Infinite"
end

-- REVIVE in a solo battle waiting on one: takes its Infinity Gems and stands the team back up.
-- Returns why not, or nil once it did.
function BattleService.revive(player: Player, run: Running): string?
	local save = PlayerDataService.get(player)
	local cost = BattleSim.reviveCost(run.battle)
	if save == nil or cost == nil or not BattleSim.reviveOffered(run.battle) then
		return "NO REVIVE RIGHT NOW"
	end
	if not InfinitySpend.spend(save, cost, "Revive", battleMode(run)) then
		return "NOT ENOUGH INFINITY GEMS"
	end
	BattleSim.revive(run.battle)
	PlayerDataService.changed(player)
	flushQueued(player, run)
	return nil
end

-- SKIP (the Skip Fight pass, on a stage cleared before) or BEAT FLOOR (Infinity Gems, on one not
-- cleared yet): the stage `key` on `difficulty` is won at once, and whatever the player is fighting
-- goes on. Its enemies roll their drops as if they fell, then it pays as a win (Shop/StageSkips), though
-- SKIP gives no player XP. Returns whether it did, and why not.
function BattleService.instantStage(player: Player, key: unknown, difficulty: unknown, how: unknown): (boolean, string)
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if save == nil or remote == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local level = StoryRules.readDifficulty(difficulty)
	if typeof(key) ~= "string" or level == nil or (how ~= "Skip" and how ~= "Beat") then
		return false, "NO SUCH STAGE"
	end
	local way: StageSkips.How = if how == "Skip" then "Skip" else "Beat"
	local now = os.time()
	local problem, stars = StageSkips.check(save, key, level, way, now)
	if problem then
		return false, problem
	end
	local _, _, stage = StoryDefinitions.find(key)
	if stage == nil or not StageSkips.spend(save, key, way, now) then
		return false, "NO SUCH STAGE"
	end
	local drops: { PlayerDataTypes.StoryDrop } = {}
	local sales: { PlayerDataTypes.GearSale } = {}
	local sold, soldGems, autoSold, autoSoldGems = 0, 0, 0, 0
	for _, round in stage.rounds do
		for _, enemyId in round do
			local drop, gems, auto = PlayerDataService.storyDrop(player, key, level, enemyId)
			if drop then
				if gems > 0 then
					table.insert(sales, { gearId = drop.gearId, quality = drop.quality, auto = auto, gems = gems })
				end
				if auto then
					autoSold += 1
					autoSoldGems += gems
				elseif gems > 0 then
					sold += 1
					soldGems += gems
				else
					table.insert(drops, drop)
				end
			end
		end
	end
	local result = PlayerDataService.stageOver(
		player,
		key,
		level,
		true,
		0,
		0,
		drops,
		sold,
		soldGems,
		autoSold,
		autoSoldGems,
		stars,
		way == "Skip"
	)
	if result then
		result.sales = sales
		result.instant = way
		result.skipsLeft = if way == "Skip" then StageSkips.skipsLeft(save, now) else nil
		remote:FireClient(player, "StageResult", result)
	end
	return true, ""
end

-- The player leaves story mode or Boss Rush: their Infinite run starts again from its checkpoint.
-- Leaving abandons an unpaid attempt. Only an explicit cash-out or a win pays.
function BattleService.leaveStage(player: Player)
	local run = running[player]
	if
		run == nil
		or (
			run.story == nil
			and run.rush == nil
			and run.origin == nil
			and run.raid == nil
			and run.world == nil
			and run.guild == nil
			and run.secret == nil
		)
	then
		return
	end
	local save = PlayerDataService.get(player)
	if save == nil then
		return
	end
	leaving(player, run)
	local infinite = newRun(player, save, nil)
	running[player] = infinite
	if infinite then
		infinite.speed = run.speed
		sendSnapshot(player, infinite)
	end
end

-- Whether the player can go into an arena fight now: nil, or why not. Whatever else they're fighting is left for
-- it (enterArena), as when they pick another mode.
function BattleService.arenaProblem(player: Player): string?
	if parties.contains(player.UserId) then
		return "LEAVE THE PARTY FIRST"
	elseif duels.busy(player) then
		return "FINISH YOUR CHALLENGE FIRST"
	elseif TradeService.busy(player) then
		return "FINISH TRADING FIRST"
	end
	return nil
end

-- An arena fight starts: any stage is left, and Infinite waits until it's over. `rival` (Safe, Even or Risky, or a
-- revenge) is for the analytics.
function BattleService.enterArena(player: Player, rival: string?)
	BattleService.leaveStage(player)
	BattleService.dropSecret(player)
	modes.started(player, "Arena", rival)
end

function BattleService.leaveArena(player: Player, won: boolean)
	modes.ended(player, won)
end

-- A story stage ended: its result goes to the save and to the player's screen.
local function stageOver(player: Player, run: Running, won: boolean, seconds: number, falls: number)
	local story = run.story
	local remote = eventsRemote
	if story == nil or remote == nil then
		return
	end
	story.won = won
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
		result.sales = story.sales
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
				if soldGems > 0 then
					table.insert(
						story.sales,
						{ gearId = drop.gearId, quality = drop.quality, auto = autoSold, gems = soldGems }
					)
				end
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
			local drop = PlayerDataService.bossRushDrop(player, boss.number)
			if drop then
				table.insert(rush.drops, drop)
				remote:FireClient(player, "RushDrop", id, drop.gearId, drop.quality)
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
	modes.rushed(player, beaten, ending)
	local result = PlayerDataService.bossRushOver(player, ending, beaten, rush.drops, seconds, falls)
	if result then
		remote:FireClient(player, "BossRushResult", result)
	end
end

-- What the battle's events pay, after the client was sent them (so the screen shows the wave
-- cleared first). Infinite's waves pay as they're cleared. A story stage's rounds pay nothing; the
-- stage pays when it's won, and its enemies drop gear as they fall. Rush gear stays pending until the
-- final boss falls.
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
	if run.battle.opening then
		-- No Infinite checkpoint, drops, quest credit or regular wave earnings for the tutorial.
		for _, event in events do
			if event.kind == "WaveCleared" then
				running[player] = nil
				local data = PlayerDataService.get(player)
				if data and Progress.winOpening(data) then
					PlayerDataService.changed(player)
				end
				return
			end
		end
		return
	end
	for _, event in events do
		if event.kind == "StageOver" then
			modes.ended(player, event.won)
		end
		if
			event.kind == "WaveCleared"
			and run.story == nil
			and run.rush == nil
			and run.origin == nil
			and run.raid == nil
			and run.secret == nil
		then
			PlayerDataService.waveCleared(player, event.wave)
			syncLevels(player, run)
			-- SETTINGS' INFINITE: RESTART AT WAVE: the break ends back on wave 1.
			if run.battle.lab == nil and PlayerDataService.restartsAfter(player, event.wave) then
				run.battle.restartNext = true
				if eventsRemote then
					eventsRemote:FireClient(player, "InfiniteRestart", event.wave)
				end
			else
				BattleService.rollSecret(player, run)
			end
		elseif event.kind == "WaveCleared" and run.rush and BattleSim.rushBreak(run.battle) then
			breakSequence += 1
			run.rush.choice = breakSequence
			if eventsRemote then
				eventsRemote:FireClient(
					player,
					"RushBreak",
					{ id = breakSequence, wave = event.wave, seconds = run.battle.phaseTimer, items = run.rush.drops }
				)
			end
		elseif event.kind == "Ultimate" then
			if run.battle.lab == nil and isHero(run.battle, event.id) then
				PlayerDataService.track(player, "ultimates", 1)
			end
		elseif
			event.kind == "Defeat"
			and run.story == nil
			and run.rush == nil
			and run.origin == nil
			and run.raid == nil
			and run.secret == nil
		then
			PlayerDataService.runLost(player, event.wave)
			local hear = resultHandler
			if hear then
				hear(player, false, "Infinite")
			end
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
		elseif event.kind == "StageOver" and run.raid then
			raidOver(player, run, event.won, event.seconds, event.falls)
		elseif event.kind == "StageOver" and run.secret then
			BattleService.secretOver(player, run, run.secret, event.won, event.seconds, event.falls)
		elseif event.kind == "StageOver" and run.world then
			PlayerDataService.track(player, "worldPlays", 1)
			settleWorld(player, run, true, event.seconds, event.falls)
		elseif event.kind == "StageOver" and run.guild then
			settleGuild(player, run, true)
		elseif event.kind == "StageOver" and run.rush then
			rushOver(player, run, event.won, event.banked == true, event.seconds, event.falls)
		elseif event.kind == "StageOver" then
			stageOver(player, run, event.won, event.seconds, event.falls)
		end
	end
end

-- Sends the battle's waiting events (BattleSim's queue) to the player's screen at once, and pays
-- what they're worth.
function flushQueued(player: Player, run: Running)
	local remote = eventsRemote
	local events = run.battle.queued
	if remote == nil or #events == 0 then
		return
	end
	run.battle.queued = {}
	remote:FireClient(player, "Events", events)
	handleRewards(player, run, events)
end

-- CASH OUT: a Boss Rush run between bosses ends there, keeping its whole pile. Returns whether
-- it did.
function BattleService.bankBossRush(player: Player): boolean
	local run = running[player]
	if run == nil or run.rush == nil or not BattleSim.bank(run.battle) then
		return false
	end
	flushQueued(player, run)
	return true
end

-- A retry gets a fresh battle and its own empty drop list.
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
	local run = newRun(player, save, BossRushRules.plan())
	if run == nil then
		return false, "RECRUIT YOUR TEAM FIRST"
	end
	if before then
		run.speed = before.speed
	end
	leaving(player, before)
	running[player] = run
	sendSnapshot(player, run)
	modes.started(
		player,
		"Boss Rush",
		"Ten Celestials",
		AnalyticsConfig.match(teamPowerOf(save), BossRushDefinitions.BOSSES[1].power)
	)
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
	if before then
		run.speed = before.speed
	end
	save.originBoss.squads[spec.boss.origin] = table.clone(spec.squad)
	leaving(player, before)
	running[player] = run
	PlayerDataService.changed(player)
	sendSnapshot(player, run)
	modes.started(
		player,
		"Origin Boss",
		`{spec.boss.name} {OriginBossConfig.TIERS[spec.tier].name}`,
		AnalyticsConfig.match(teamPowerOf(save, spec.squad), OriginBossConfig.TIERS[spec.tier].power)
	)
	return true, ""
end

-- A solo raid: the boss alone, the team snapshotted with its gear, emblems and the equipped pet, for
-- this fight only. Returns whether it started, and why not.
function BattleService.startRaid(
	player: Player,
	id: unknown,
	difficulty: unknown,
	squad: unknown,
	repeated: boolean?
): (boolean, string)
	local save = PlayerDataService.get(player)
	if not save then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local spec, reason = RaidsProgress.prepare(save, id, difficulty, squad)
	if not spec then
		return false, reason
	end
	if repeated and RaidsProgress.bagFull(save) then
		return false, "YOUR GEAR BAG IS FULL"
	end
	spec.repeated = repeated
	local run = newRun(player, save, RaidsRules.plan(spec.boss, spec.difficulty), nil, spec)
	if not run then
		return false, "INVALID TEAM"
	end
	local before = running[player]
	if before then
		run.speed = before.speed
	end
	if not spec.useActiveTeam then
		save.raids.squad = table.clone(spec.squad)
	end
	leaving(player, before)
	running[player] = run
	PlayerDataService.changed(player)
	sendSnapshot(player, run)
	modes.started(
		player,
		"Raids",
		`{spec.boss.name} {RaidsRules.tierName(spec.difficulty)}`,
		AnalyticsConfig.match(teamPowerOf(save, spec.squad), RaidsConfig.POWERS[spec.boss.id][spec.difficulty])
	)
	return true, ""
end

-- Admin mode: the player's next raid win drops this piece, instead of the roll.
function BattleService.forceRaidPiece(player: Player, gearId: string)
	forcedPiece[player] = gearId
end

-- AUTO RAID: the same raid again after the countdown, if the player is still on its result (nothing
-- else started meanwhile) and still wants it, and the bag has room.
local function raidAgain(player: Player, run: Running)
	local raid = run.raid
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if raid == nil or save == nil or remote == nil or not save.raids.auto then
		return
	end
	if RaidsProgress.bagFull(save) then
		remote:FireClient(player, "AutoRaidStopped", "YOUR GEAR BAG IS FULL")
		return
	end
	-- A limited event can end between two fights.
	local open, why = RaidsRules.open(save.raids, raid.boss.id, raid.difficulty)
	if not open then
		remote:FireClient(player, "AutoRaidStopped", why)
		return
	end
	run.raidCountdown = true
	remote:FireClient(player, "RaidAgain", RaidsConfig.AUTO_COUNTDOWN)
	task.delay(RaidsConfig.AUTO_COUNTDOWN, function()
		local now = PlayerDataService.get(player)
		if
			not run.raidCountdown
			or running[player] ~= run
			or now == nil
			or not now.raids.auto
			or player.Parent ~= Players
		then
			return
		end
		run.raidCountdown = nil
		local ok, reason = BattleService.startRaid(
			player,
			raid.boss.id,
			RaidsRules.tierName(raid.difficulty),
			if raid.useActiveTeam then nil else raid.squad,
			true
		)
		if not ok and eventsRemote then
			eventsRemote:FireClient(player, "AutoRaidStopped", reason)
		end
	end)
end

-- A raid ended: its pay goes to the save, the result to the player's screen, and AUTO RAID goes again
-- after a win.
function raidOver(player: Player, run: Running, won: boolean, seconds: number, falls: number)
	local raid = run.raid
	local save = PlayerDataService.get(player)
	if raid == nil or raid.settled or save == nil then
		return
	end
	if won then
		raid.forced = forcedPiece[player]
		forcedPiece[player] = nil
	end
	local result = RaidsProgress.finish(
		save,
		raid,
		won,
		seconds,
		falls,
		raidRandom,
		if run.battle.raid then run.battle.raid.boss else nil
	)
	if result == nil then
		return
	end
	PlayerDataService.changed(player)
	if eventsRemote then
		eventsRemote:FireClient(player, "RaidResult", result)
	end
	if result.hero then
		announceHero(player, result.hero, raid.boss.id)
	end
	if won then
		raidAgain(player, run)
	end
end

-- Turns AUTO RAID on or off (it's kept in the save).
function BattleService.setAutoRaid(player: Player, on: boolean)
	local save = PlayerDataService.get(player)
	if save == nil then
		return
	end
	save.raids.auto = on
	local run = running[player]
	if not on and run then
		run.raidCountdown = nil
	end
	PlayerDataService.changed(player)
	if eventsRemote then
		eventsRemote:FireClient(player, "AutoRaid", on)
	end
end

-- What the player's battle is doing, for the idle rejoin (AutoRejoin):
--   "Rest"      nothing is being fought: the break between two Infinite waves, a fight that ended, or
--               no team yet
--   "Fighting"  an Infinite wave, a story stage or a solo raid, which can be started again
--   "Busy"      a fight that can't (Boss Rush, Origin Boss, World Boss), one with other players (a
--               raid party, a challenge), one the player paused, or a TEST LAB
function BattleService.idleState(player: Player): "Rest" | "Fighting" | "Busy"
	if BattleService.inChallenge(player) or parties.contains(player.UserId) then
		return "Busy"
	end
	local run = running[player]
	if run == nil or run.battle.phase == "Over" then
		return "Rest"
	end
	if run.paused or run.battle.lab or run.rush or run.origin or run.world or run.guild or run.secret or run.offer then
		return "Busy"
	end
	return if run.battle.phase == "WaveBreak" then "Rest" else "Fighting"
end

-- The mode the player is fighting in at this moment, for the analytics' minutes: nil on a result,
-- while paused, in the TEST LAB or before their first team. A parked Infinite run doesn't count.
function playing(player: Player): ModeAnalytics.Mode?
	if duels.active(player) then
		return if duels.fighting(player) then "Duel" else nil
	elseif arena and arena.active(player) then
		return if arena.fighting(player) then "Arena" else nil
	elseif parties.active(player.UserId) then
		return if parties.fighting(player.UserId) then "Raids" else nil
	end
	local run = running[player]
	if run == nil or run.battle.opening or run.paused or run.battle.lab or run.battle.phase == "Over" then
		return nil
	elseif run.offer and SecretBossOffer.up(run.offer) then
		return nil
	elseif run.story then
		return "Story"
	elseif run.raid then
		return "Raids"
	elseif run.rush then
		return "Boss Rush"
	elseif run.origin then
		return "Origin Boss"
	elseif run.world then
		return "World Boss"
	elseif run.guild then
		return "Guild Boss"
	elseif run.secret then
		return "Secret Boss"
	end
	return "Infinite"
end

-- For the analytics (Analytics/PlayerAnalytics): the mode a player is fighting in now, nil between fights.
function BattleService.modeOf(player: Player): ModeAnalytics.Mode?
	return playing(player)
end

-- How far the first mission's boss fight is: his entrance, the fight, or from when it stands still for the tap on the
-- first ultimate. Nil outside it.
function BattleService.openingOf(player: Player): ("Film" | "Fight" | "Ultimate")?
	local run = running[player]
	if run == nil or not run.battle.opening then
		return nil
	end
	local battle = run.battle
	return if run.entrance then "Film" elseif battle.awaitingUltimate and battle.held == nil then "Fight" else "Ultimate"
end

-- `handler` hears of each fight a player starts (any mode but Infinite).
function BattleService.onFight(handler: (Player, ModeAnalytics.Mode) -> ())
	fightHandler = handler
end

-- `handler` hears whether each fight that ends was won, and of every Infinite run that's lost.
function BattleService.onResult(handler: (Player, boolean, ModeAnalytics.Mode?) -> ())
	resultHandler = handler
end

-- What AUTO is fighting, to go on with in the player's next visit; nil for Infinite, or if AUTO is off
-- or stops here (ResumeData).
function BattleService.resumePoint(player: Player): ResumeData.Point?
	local run = running[player]
	local save = PlayerDataService.get(player)
	if run == nil or save == nil then
		return nil
	end
	local autos = modeAutos[player]
	if run.story then
		local auto = if autos then autos.story else nil
		local story = ResumeData.story(save, run.story.key, run.story.difficulty, run.story.won, auto)
		return if story then { story = story } else nil
	elseif run.raid then
		local raid = ResumeData.raid(save, run.raid)
		return if raid then { raid = raid } else nil
	elseif run.world and autos and autos.world then
		return { world = true }
	end
	return nil
end

-- The team's power, as the Heroes menu shows it (gear, emblems, Bond and the pet's passive): the active team's, or
-- `squad`'s.
function teamPowerOf(save: PlayerDataTypes.SaveData, squad: { string }?): number
	return HeroStats.teamPower(
		squad or save.team,
		save.heroes,
		EmblemStats.heroBonuses(
			save.gear,
			save.emblems,
			save.heroes,
			PetStats.equippedPassive(save.pets, save.equippedPet)
		)
	)
end

-- A World Boss fight: the main team against this window's boss, with what's left of the shared HP
-- (yields on the stores). Returns whether it started, and why not.
function BattleService.startWorldBoss(player: Player, expected: unknown?): (boolean, string)
	if PlayerDataService.get(player) == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local window = WorldBossService.window()
	if expected ~= nil and expected ~= window then
		return false, "WORLD BOSS CHANGED. TRY AGAIN"
	end
	local boss = WorldBossRules.bossOf(window)
	local maxHp, left, reason = WorldBossService.fightState(window)
	if maxHp == nil or left == nil then
		return false, reason
	end
	-- The save again: the stores yielded.
	local save = PlayerDataService.get(player)
	if save == nil or player.Parent ~= Players then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	if WorldBossService.window() ~= window then
		return false, "WORLD BOSS CHANGED: TRY AGAIN"
	end
	if parties.active(player.UserId) then
		return false, "LEAVE THE PARTY FIRST"
	end
	if parked(player) then
		return false, "FINISH YOUR DUEL FIRST"
	end
	local run = newRun(player, save, WorldBossRules.plan(boss, teamPowerOf(save), maxHp, left))
	if run == nil then
		return false, "RECRUIT YOUR TEAM FIRST"
	end
	run.world = {
		save = save,
		window = window,
		boss = boss.id,
		pending = 0,
		sending = false,
		counted = 0,
		sendTimer = WorldBossConfig.SEND_EVERY,
		settled = false,
	}
	local before = running[player]
	if before then
		run.speed = before.speed
	end
	leaving(player, before)
	running[player] = run
	sendSnapshot(player, run)
	modes.started(player, "World Boss", boss.name)
	return true, ""
end

-- A guild boss fight: the main team against this week's at its level now, for one of the day's fights or a boss ticket.
-- Returns whether it started, and why not.
function BattleService.startGuildBoss(player: Player): (boolean, string)
	local save = PlayerDataService.get(player)
	if save == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	elseif parties.active(player.UserId) then
		return false, "LEAVE THE PARTY FIRST"
	elseif parked(player) then
		return false, "FINISH YOUR DUEL FIRST"
	end
	-- A second tap on FIGHT mustn't use another fight.
	local current = running[player]
	if current and current.guild and not current.guild.settled then
		return false, "YOU'RE FIGHTING IT ALREADY"
	end
	local fight, reason = GuildService.beginFight(player)
	if fight == nil then
		return false, reason or ""
	end
	local plan = GuildBoss.plan(fight.boss, teamPowerOf(save), fight.level, fight.hp, fight.times)
	local run = newRun(player, save, plan)
	if run == nil then
		GuildService.returnFight(player)
		return false, "RECRUIT YOUR TEAM FIRST"
	end
	run.guild = {
		save = save,
		fight = fight,
		pending = 0,
		sending = false,
		counted = 0,
		sendTimer = GuildConfig.SEND_EVERY,
		settled = false,
	}
	local before = running[player]
	if before then
		run.speed = before.speed
	end
	leaving(player, before)
	running[player] = run
	sendSnapshot(player, run)
	modes.started(player, "Guild Boss", GuildBoss.byId[fight.boss].name)
	PlayerDataService.changed(player)
	return true, ""
end

-- After a cleared Infinite wave: whether the secret boss shows up before the next one. Not with SETTINGS' IGNORE
-- SECRET BOSS on, not in the TEST LAB or the tutorial, and not while another player waits for this one (a raid
-- party's lobby, a challenge).
function BattleService.rollSecret(player: Player, run: Running)
	local save = PlayerDataService.get(player)
	if save == nil or run.battle.lab or run.offer then
		return
	end
	local forced = secretForced[player]
	if not forced then
		if
			save.settings.secretIgnore
			or TutorialConfig.mission(save.tutorial)
			or parties.contains(player.UserId)
			or duels.busy(player)
			or raidRandom:NextNumber() >= SecretBoss.CHANCE
		then
			return
		end
	end
	secretForced[player] = nil
	run.offer = SecretBossOffer.new()
end

-- He's gone without a fight: the run goes on, and the pop-up closes.
function BattleService.dropSecret(player: Player)
	local run = running[player]
	if run and run.offer then
		run.offer = nil
		if eventsRemote then
			eventsRemote:FireClient(player, "SecretBossGone")
		end
	end
end

-- FIGHT (or AUTO FIGHT SECRET BOSS): the main team against him, as strong as its power makes him. The Infinite run
-- goes on from the save when it's over.
function BattleService.startSecretBoss(player: Player): boolean
	local save = PlayerDataService.get(player)
	local before = running[player]
	if save == nil or before == nil or before.offer == nil or not SecretBossOffer.up(before.offer) then
		return false
	end
	local run = newRun(player, save, SecretBoss.plan(teamPowerOf(save)))
	if run == nil then
		BattleService.dropSecret(player)
		return false
	end
	run.secret = SecretBossProgress.new(save, before.battle.wave)
	run.speed = before.speed
	running[player] = run
	sendSnapshot(player, run)
	modes.started(player, "Secret Boss")
	return true
end

-- His fight ended: the save is paid, or Infinite goes back to wave 1, and the client gets the result.
function BattleService.secretOver(
	player: Player,
	run: Running,
	secret: SecretBossProgress.Run,
	won: boolean,
	seconds: number,
	falls: number
)
	local forced: string? = nil
	if won and SecretBoss.byPiece[forcedPiece[player]] then
		forced = forcedPiece[player]
		forcedPiece[player] = nil
	end
	local result = SecretBossProgress.finish(
		secret,
		won,
		seconds,
		falls,
		raidRandom,
		if run.battle.raid then run.battle.raid.boss else nil,
		forced
	)
	if result then
		PlayerDataService.changed(player)
		if eventsRemote then
			eventsRemote:FireClient(player, "SecretBossResult", result)
		end
	end
end

-- The clock of a player's secret boss moves on: he shows up, or leaves when nobody answered.
local function stepOffer(player: Player, run: Running, offer: SecretBossOffer.Offer, deltaTime: number)
	local moment = SecretBossOffer.step(offer, deltaTime)
	if moment == "Leave" then
		BattleService.dropSecret(player)
	elseif moment == "Appear" then
		local save = PlayerDataService.get(player)
		if save and save.settings.secretFight then
			BattleService.startSecretBoss(player)
		elseif eventsRemote then
			eventsRemote:FireClient(player, "SecretBoss", math.ceil(offer.left))
		end
	end
end

-- What the client's pop-up answers.
local function answerSecret(player: Player, value: unknown, extra: unknown)
	local run = running[player]
	local offer = if run then run.offer else nil
	if offer == nil or not SecretBossOffer.up(offer) then
		return
	end
	if value == "Seen" then
		SecretBossOffer.seen(offer)
	elseif value == "Info" then
		SecretBossOffer.info(offer, extra == true)
	elseif value == "Fight" then
		BattleService.startSecretBoss(player)
	elseif value == "Ignore" then
		BattleService.dropSecret(player)
	end
end

-- The player's first "Ready" of a visit: starts what AUTO was fighting when they left, and says whether
-- it did (its snapshot is sent). If it can't start any more, Infinite goes on.
local function resumeFight(player: Player): boolean
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if save == nil or remote == nil then
		return false
	end
	local point: ResumeData.Point = ResumeData.point(ResumeData.of(player) or save.resume)
	local story, raid = point.story, point.raid
	if story and BattleService.startStage(player, story.key, story.difficulty) then
		modeAutos[player] = { story = story.auto, world = false }
		remote:FireClient(player, "StoryAuto", story.auto)
		return true
	elseif raid and BattleService.startRaid(player, raid.id, raid.difficulty, raid.squad, true) then
		remote:FireClient(player, "AutoRaid", save.raids.auto)
		return true
	elseif point.world then
		-- Asking for the boss takes a moment. The screen has no battle yet, so Infinite waits.
		local infinite = running[player]
		if infinite then
			infinite.paused = true
		end
		if BattleService.startWorldBoss(player) then
			modeAutos[player] = { story = nil, world = true }
			remote:FireClient(player, "WorldAuto")
			return true
		end
		if infinite then
			infinite.paused = false
		end
	end
	return false
end

-- The player's team or equipped pet may have changed in their save: their battle takes them, which
-- restarts the wave being fought if anything is different (BattleSim.changeTeam).
function BattleService.refresh(player: Player)
	parties.refresh(player.UserId)
	local run = running[player]
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if run == nil or save == nil or remote == nil then
		return
	end
	if run.battle.opening or run.battle.lab or run.origin or run.raid or run.secret then
		-- The TEST LAB picks its own team; the save's comes back when it ends.
		return
	end
	local events = BattleSim.changeTeam(run.battle, Progress.battleTeam(save), Progress.battlePet(save))
	if #events > 0 and not parties.active(player.UserId) then
		remote:FireClient(player, "Events", events)
	end
end

-- Sends what the battle has waiting at once (the admin tools), so it shows even while paused. In a
-- Boss Rush run it's paid too (a boss felled by CLEAR WAVE drops its gear and goes on the pile).
local function sendQueued(player: Player, run: Running)
	if run.rush or run.origin or run.raid or run.secret then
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
	parties.leave(player.UserId, false)
	forcedPiece[player] = nil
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
	BattleService.dropSecret(player)
	if
		run
		and (
			run.battle.opening
			or run.story
			or run.rush
			or run.origin
			or run.raid
			or run.world
			or run.guild
			or run.secret
		)
	then
		-- A story stage or Boss Rush run stops (unpaid): the new save's Infinite run starts. A World
		-- Boss fight's damage still counts.
		leaving(player, run)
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
	if command == "RaidFill" then
		return parties.fill(player.UserId)
	end
	if parties.active(player.UserId) and command ~= "Unkillable" then
		if command == "RaidWin" then
			return parties.win(player.UserId)
		end
		return false, "LEAVE THE PARTY FIRST"
	end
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
	if (command == "Wave" or command == "Boss") and (run.story or run.rush or run.origin or run.raid or run.secret) then
		return false, "NOT IN A STORY STAGE: LEAVE IT FIRST"
	end
	if command == "SecretBoss" then
		if run.story or run.rush or run.origin or run.raid or run.world or run.guild or run.secret or battle.lab then
			return false, "ONLY IN INFINITE"
		end
		secretForced[player] = true
		return true, "HE SHOWS UP AFTER THIS WAVE"
	elseif command == "Wave" or command == "Boss" then
		BattleService.dropSecret(player)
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
	elseif command == "RaidWin" then
		-- The raid's boss (and his fakes) fall now: the win is paid as any other.
		if run.raid == nil then
			return false, "NOT IN A RAID"
		end
		local cleared = BattleSim.clearEnemies(battle)
		sendQueued(player, run)
		return cleared, if cleared then "RAID WON" else "NOT NOW: TRY AGAIN WHEN THE FIGHT IS ON"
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
	-- The hero fights ascended (docs/ASCENSION.md) or in its base form, whether the save's ascended
	-- or not.
	ascended: boolean?,
	-- With `allies`: the team behind it fights (else it just stands there, TeamMember.idle), and fights
	-- ascended or in base form (owner, 2026-12-15).
	teamActive: boolean?,
	teamAscended: boolean?,
}

-- Admin mode's TEST LAB (BattleSim.startLab), on the admin save:
--   "Start" (value: a LabSpec) starts it over with that hero or pet. A hero stands in the front place
--   at its level on the save, with the save's team in the places behind it if `allies`; a pet comes
--   with the save's team, at grade S. AUTO goes off for it, so only the subject fires.
--   "Fire" fires the subject now, "Repeat" (value: on or off) fires it again and again.
--   "Exit" ends it: the battle starts over on the save's checkpoint, with its team, pet and AUTO.
-- Returns whether it did it, and what to tell the player.
function BattleService.lab(player: Player, command: string, value: any): (boolean, string)
	if parked(player) then
		return false, "FINISH YOUR DUEL FIRST"
	end
	if parties.contains(player.UserId) then
		return false, "LEAVE THE PARTY FIRST"
	end
	local run = running[player]
	local save = PlayerDataService.get(player)
	local remote = eventsRemote
	if run == nil or save == nil or remote == nil then
		return false, "NO BATTLE RUNNING"
	end
	local battle = run.battle
	if run.story or run.rush or run.origin or run.raid or run.secret then
		return false, "NOT IN A STORY STAGE: LEAVE IT FIRST"
	end
	if command == "Start" then
		BattleService.dropSecret(player)
		local spec = value :: LabSpec
		local team: { BattleTypes.TeamMember } = {}
		local pet: BattleTypes.BattlePet? = nil
		local name
		if spec.kind == "Hero" then
			local subject = Progress.battleMember(save, spec.id, 1)
			if subject == nil then
				return false, "THE SAVE DOESN'T OWN THAT HERO"
			end
			subject.ascended = if spec.ascended and HeroStats.canAscend(spec.id) then true else nil
			table.insert(team, subject)
			if spec.allies then
				for _, member in Progress.battleTeam(save) do
					if member.id ~= spec.id and #team < #BattleConfig.HERO_HOME_X then
						member.slot = #team + 1
						member.idle = if spec.teamActive then nil else true
						member.ascended = if spec.teamAscended and HeroStats.canAscend(member.id) then true else nil
						table.insert(team, member)
					end
				end
			end
			name = HeroStats.displayName(spec.id, subject.ascended)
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
--   Invoke("Leave", player) -> what the save kept for the next visit (ResumeData.Point), nil for Infinite
-- The second gives a fighter a status effect (BattleSim.applyStatus), as nothing in the game gives
-- most of them yet. The third is the player leaving, as far as the battle can tell: their client's next
-- "Ready" is a new visit's.
local function makeStudioHook()
	local hook = Instance.new("BindableFunction")
	hook.Name = "BattleTest"
	hook.OnInvoke = function(command: string, player: Player, ...: any): any
		if command == "Leave" then
			BattleService.playerRemoving(player)
			local own = PlayerDataService.ownSave(player)
			return if own then own.resume else nil
		end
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
	-- A closing server lets the saves go before playerRemoving.
	PlayerDataService.onLeaving(keepResume)

	challenge.OnServerEvent:Connect(function(player, action, id)
		if action == "Request" then
			if os.clock() < (challengeThrottle[player] or 0) then
				return
			end
			challengeThrottle[player] = os.clock() + 0.5
		end
		duels.handle(player, action, id)
	end)
	battleRequest.OnServerEvent:Connect(
		function(player: Player, action: unknown, value: unknown, extra: unknown, squad: unknown)
			local id = player.UserId
			if action == "ModeAutos" then
				modeAutos[player] = { story = ResumeData.readAuto(value), world = extra == true }
				return
			elseif action == "Loaded" then
				-- (A party's raid has no number.)
				if value ~= nil then
					loaded(player, value, extra == true, squad)
				elseif parties.active(id) then
					parties.loaded(id)
				end
				return
			end
			if parked(player) then
				return
			end
			local save = PlayerDataService.get(player)
			if action == "TutorialReady" then
				if save and Progress.finishMission(save) then
					PlayerDataService.changed(player)
				end
				return
			end
			if action == "PickStarters" or action == "EquipStarter" then
				if not save then
					return
				end
				local accepted = false
				if action == "PickStarters" and typeof(value) == "table" and #value == TeamSlots.SIZE then
					local selected = readTeam(value)
					accepted = selected ~= nil and Progress.pickStarters(save, selected)
				elseif action == "EquipStarter" and typeof(value) == "string" then
					accepted = Progress.equipStarter(save, value)
				end
				if accepted then
					PlayerDataService.changed(player)
					local started = getOrStart(player)
					if started then
						if action == "EquipStarter" then
							started.entrance = TutorialConfig.GEAR_MAX
						end
						sendSnapshot(player, started)
					end
				else
					battleEvents:FireClient(player, "MissionRefused", action)
				end
				return
			end
			if
				save
				and (save.tutorial == TutorialConfig.PICK or save.tutorial == TutorialConfig.BOSS or save.tutorial == TutorialConfig.GEAR)
				and action ~= "Ready"
				and action ~= "Ultimate"
				and action ~= "EntranceDone"
			then
				return
			end
			if action == "RaidParty" then
				if value == "Invite" then
					if os.clock() < (nextInvite[player] or 0) then
						return
					end
					nextInvite[player] = os.clock() + 2
				end
				local ok, reason = parties.request(id, value, extra, squad)
				if not ok then
					battleEvents:FireClient(player, "RaidPartyRefused", reason)
				end
				return
			elseif parties.active(id) or (action == "SetAutoRaid" and parties.contains(id)) then
				local ok, reason = parties.input(id, action, value, extra)
				if not ok and action == "Revive" then
					battleEvents:FireClient(player, "ReviveRefused", reason)
				elseif not ok and action ~= "Ultimate" and action ~= "Ability" then
					battleEvents:FireClient(player, "RaidPartyRefused", reason)
				end
				return
			end
			if action == "Ready" then
				-- Also covers a client that reopens its screen: it gets the battle as it is now.
				local run = getOrStart(player)
				if run == nil then
					return
				end
				if greeted[player] == nil then
					greeted[player] = false
					local resumed = resumeFight(player)
					local save = PlayerDataService.get(player)
					if save == nil or player.Parent ~= Players then
						return
					end
					greeted[player] = true
					save.resume = nil
					if resumed then
						return
					end
				end
				sendSnapshot(player, running[player] or run)
				return
			elseif action == "StartStage" then
				local started, reason = BattleService.startStage(player, value, extra)
				if not started then
					battleEvents:FireClient(player, "StageRefused", reason)
				end
				return
			elseif action == "InstantStage" then
				local done, reason = BattleService.instantStage(player, value, extra, squad)
				if not done then
					battleEvents:FireClient(player, "StageRefused", reason)
				end
				return
			elseif action == "LeaveStage" then
				BattleService.leaveStage(player)
				return
			elseif action == "SecretBoss" then
				answerSecret(player, value, extra)
				return
			elseif action == "StartOriginBoss" then
				local ok, reason = BattleService.startOriginBoss(player, value, extra, squad)
				if not ok then
					battleEvents:FireClient(player, "OriginBossRefused", reason)
				end
				return
			elseif action == "StartRaid" then
				local ok, reason = BattleService.startRaid(player, value, extra, squad)
				if not ok then
					battleEvents:FireClient(player, "RaidRefused", reason)
				end
				return
			elseif action == "SetAutoRaid" then
				if typeof(value) == "boolean" then
					BattleService.setAutoRaid(player, value)
				end
				return
			elseif action == "StartWorldBoss" then
				local ok, reason = BattleService.startWorldBoss(player, value)
				if not ok then
					battleEvents:FireClient(player, "WorldBossRefused", reason)
				end
				return
			elseif action == "StartGuildBoss" then
				local ok, reason = BattleService.startGuildBoss(player)
				if not ok then
					battleEvents:FireClient(player, "GuildBossRefused", reason)
				end
				return
			elseif action == "StartBossRush" then
				local started, reason = BattleService.startBossRush(player)
				if not started then
					battleEvents:FireClient(player, "StageRefused", reason)
				end
				return
			elseif action == "BankBossRush" or action == "ContinueRush" then
				local active = running[player]
				local rush = if active then active.rush else nil
				if
					active
					and rush
					and rush.choice
					and rush.choice == value
					and BattleSim.rushBreak(active.battle)
					and not rush.settled
				then
					rush.choice = nil
					if action == "BankBossRush" then
						BattleService.bankBossRush(player)
					else
						active.battle.phaseTimer = 0
						if active.paused then
							active.paused = false
							battleEvents:FireClient(player, "Paused", false)
						end
					end
				elseif typeof(value) == "number" then
					battleEvents:FireClient(player, "RushExpired", value)
				end
				return
			elseif action == "SetTeams" then
				-- The Heroes menu closed: its saved teams (tabs 1 to 4) and the one that fights. Saved
				-- whether or not a battle is running; a running one picks the team up (refresh).
				local teams = readTeams(value)
				if
					teams
					and typeof(extra) == "number"
					and PlayerDataService.setTeams(player, teams, extra :: number)
				then
					BattleService.refresh(player)
				end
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
					-- 3x needs the 3X SPEED pass: without it the button wraps round to 1x and the
					-- client points at the pass.
					local speed = value
					if not Passes.speedAllowed(PlayerDataService.get(player), speed) then
						battleEvents:FireClient(player, "SpeedLocked", speed)
						speed = BattleConfig.SPEEDS[1]
					end
					run.speed = speed
					battleEvents:FireClient(player, "Speed", speed)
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
			elseif action == "Revive" then
				-- REVIVE (docs/MONETIZATION.md): the whole team is down and the player pays Infinity Gems
				-- to stand it back up.
				local problem = BattleService.revive(player, run)
				if problem then
					battleEvents:FireClient(player, "ReviveRefused", problem)
				end
			elseif action == "GiveUp" then
				BattleSim.declineRevive(run.battle)
			elseif action == "SetTeam" then
				local team = readTeam(value)
				if team and PlayerDataService.setTeam(player, team) then
					BattleService.refresh(player)
				end
			elseif action == "EntranceDone" then
				-- The first mission's film is over, or was tapped away.
				run.entrance = nil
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

	RunService.Heartbeat:Connect(function(deltaTime)
		duels.step(deltaTime)
		if arena then
			arena.step(deltaTime)
		end
		parties.step(deltaTime)
		modes.step(deltaTime)
		for player, run in running do
			if parked(player) or parties.active(player.UserId) then
				continue
			end
			local world = run.world
			if world and not world.settled and WorldBossService.now() >= WorldBossRules.windowEnd(world.window) then
				-- The store's grace period is only for damage dealt before the cutoff.
				BattleSim.worldEnd(run.battle, "Closed")
				flushQueued(player, run)
				continue
			end
			local loading = run.loading
			if loading then
				loading.left -= deltaTime
				if loading.left <= 0 then
					loaded(player, nil, false, nil)
				end
				continue
			end
			if run.paused then
				continue
			end
			if run.entrance then
				run.entrance -= deltaTime
				if run.entrance <= 0 then
					run.entrance = nil
				end
				continue
			end
			if run.offer then
				stepOffer(player, run, run.offer, deltaTime)
				continue
			end
			local secret = run.secret
			if secret and secret.leave then
				secret.leave -= deltaTime
				if secret.leave <= 0 then
					BattleService.leaveStage(player)
					continue
				end
			end
			local events, interval = BattleSim.advance(run, deltaTime)
			if #events > 0 then
				-- With the real seconds between steps, which the client glides moves over.
				battleEvents:FireClient(player, "Events", events, interval)
			end
			handleRewards(player, run, events)
			if world and not world.settled then
				world.sendTimer -= deltaTime
				if world.sendTimer <= 0 then
					world.sendTimer = WorldBossConfig.SEND_EVERY
					task.spawn(sendWorld, player, run, false)
				end
			end
			local link = run.guild
			if link and not link.settled then
				link.sendTimer -= deltaTime
				if link.sendTimer <= 0 then
					link.sendTimer = GuildConfig.SEND_EVERY
					task.spawn(sendGuild, player, run, false)
				end
			end
		end
	end)
end

return BattleService
