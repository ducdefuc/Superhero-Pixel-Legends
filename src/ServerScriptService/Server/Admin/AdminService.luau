--!strict
-- Admin mode, for testing (owner, 2026-12-10). Players it allows (AdminConfig.USER_IDS in the live
-- game, everyone in Studio) get an ADMIN button on the battle screen that opens the admin panel
-- (Client/Admin/AdminPanel).
-- Turning admin mode on swaps their save for a throwaway one with everything maxed and plenty of
-- gems, eggs and scrolls (PlayerDataService.useAdminSave), and their battle starts over from it.
-- Their own save waits untouched and comes back when they turn it off or leave; the throwaway save
-- is kept until then, so turning it on again picks up where it was. The battle tools and the status
-- tester only work while it's on, so nothing they do reaches a real save.
--
-- Admin remote, client to server:
--   "Hello": the screen is ready. Answered with "Allowed" (whether this player may use it) and,
--     if they may, "State".
--   "SetMode" (on): admin mode on or off. "MaxAll": max everything again and refill the gems,
--     eggs and scrolls.
--   "Wave" (wave), "Boss", "Energy", "ClearWave", "Unkillable" (on), "Status" (effect, target),
--     "ClearStatuses": the battle tools (BattleService.admin).
--   "WorldBossEnd" ("Fell" or "Escaped"): ends this World Boss window now; its bags are paid
--     CLOSE_AFTER seconds later. "WorldBossNext" (Studio only): ends it and moves the World Boss
--     clock to the next window, so the next boss comes now. "WorldBossDamage" (amount, default 1
--     billion): adds that much damage to the shared HP as this player. "WorldBossBags" (count,
--     default 10): gives that many of each loot bag. The World Boss is shared by every server: in
--     the live game these change the real boss (Studio's is a stand-in).
--   "RaidsOpen": every raid boss open on every difficulty. "RaidsReset": no raid won yet (wins,
--     unlocks and RAIDS WON back to nothing, SUPER LUCK's fights back to 3). "RaidWin": the raid being fought is won now (its boss
--     falls). "RaidForce" (a raid piece's id): the next raid win drops that piece instead of the roll
--     (docs/RAIDS.md, RD4); one of the secret boss's drops from the next win over him. "SecretBoss": he shows up after
--     this Infinite wave. "RaidFill" fills an empty admin party with three stand-ins.
--   "StoryOpen" (an act's number, or nothing): every story stage before that act won with 3 stars on
--     every difficulty and none from it on, so the act starts fresh; without one, every stage won.
--   "ArenaTickets": the arena's tickets full. "ArenaPoints" (count): that many more points. "ArenaTokens": 5,000
--     more tokens. "ArenaAttack" (held): this player attacks their own defense, which holds or falls.
--     "ArenaSkip" (days; Studio only): moves the arena's clock on (ArenaService.admin).
--   "GuildValor" (count): that much VALOR for the guild and the pass. "GuildTokens": 5,000 more tokens. "GuildElite":
--     ELITE on or off. "GuildFights": the day's boss fights back. "GuildTickets" (count): more boss tickets. "GuildPatrols": every patrol is home, the
--     week's places can be patrolled again and the refresh is back. "GuildBoss": the boss loses a level. "GuildBags"
--     (count): that many of the season's loot bag. "GuildRace" (1 to 10; 101 to 104: TOP 10%, 25%, 50%, ALL): that
--     place's prize in a race (GuildService.admin; only on the player's own save, or in Studio).
--   "HeroPass" (count): that many points on the HERO PASS. "HeroPassBuy": it's bought, or not any more.
--   "Routine": finishes the step of ROUTINES in front of them.
--   "Lab" (command, value): the TEST LAB (BattleService.lab): "Start" with { kind = "Hero" or "Pet",
--     id, dummies = 1 to 5, allies, repeats, ascended, teamActive, teamAscended }, "Fire", "Repeat"
--     (on) and "Exit".
--   "VipSpend" (Robux; Studio only): counted as if they had bought something at that price (ShopService.testSpend).
-- Server to client: "Allowed" (bool), "State" ({ on, unkillable, lab }: lab says whether the TEST
-- LAB runs), and after a command "Done" or "Refused" with a line to show.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local ArenaService = require(script.Parent.Parent.Arena.ArenaService)
local BattleService = require(script.Parent.Parent.Battle.BattleService)
local DoomProgress = require(script.Parent.Parent.Events.DoomProgress)
local GuildService = require(script.Parent.Parent.Guild.GuildService)
local HeroPassProgress = require(script.Parent.Parent.HeroPass.HeroPassProgress)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local RoutinesProgress = require(script.Parent.Parent.Routines.RoutinesProgress)
local ShopService = require(script.Parent.Parent.Shop.ShopService)
local AdminConfig = require(script.Parent.AdminConfig)
local OriginBossDefinitions = require(ReplicatedStorage.Features.OriginBoss.OriginBossDefinitions)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local WorldBossService = require(script.Parent.Parent.WorldBoss.WorldBossService)
local RaidsConfig = require(ReplicatedStorage.Features.Raids.RaidsConfig)
local RaidsDefinitions = require(ReplicatedStorage.Features.Raids.RaidsDefinitions)
local RaidsRules = require(ReplicatedStorage.Features.Raids.RaidsRules)
local SecretBoss = require(ReplicatedStorage.Features.SecretBoss.SecretBoss)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)

type SaveData = PlayerDataTypes.SaveData

local AdminService = {}

-- Infinity Gems a new throwaway save starts with, to test what they buy (docs/MONETIZATION.md).
local ADMIN_INFINITY_GEMS = 10000

-- Each player's throwaway save, kept while they're here, and whether it's on.
local saves: { [Player]: SaveData } = {}
local on: { [Player]: boolean } = {}
local unkillable: { [Player]: boolean } = {}

-- Whether the player may use admin mode.
function AdminService.isAdmin(player: Player): boolean
	return RunService:IsStudio() or AdminConfig.USER_IDS[player.UserId] == true
end

-- Fills the save's gems, eggs, emblem tokens, Lucky Recruits, Arena Tickets, ore, crafting materials, Boss Rush
-- seeds and scrolls up to AdminConfig's (it never takes any away).
local function refill(data: SaveData)
	data.gems = math.max(data.gems, AdminConfig.GEMS)
	data.eggs = math.max(data.eggs, AdminConfig.EGGS)
	data.emblemTokens = math.max(data.emblemTokens, AdminConfig.EMBLEM_TOKENS)
	data.luckyRecruits = math.max(data.luckyRecruits, AdminConfig.LUCKY_RECRUITS)
	data.arenaTickets = math.max(data.arenaTickets, AdminConfig.ARENA_TICKETS)
	data.ore = math.max(data.ore, AdminConfig.ORE)
	-- Refreshed first: tokens of another run of the event would be thrown away.
	DoomProgress.refresh(data, os.time())
	data.doom.tokens = math.max(data.doom.tokens, AdminConfig.DOOM_TOKENS)
	data.bossRush.seeds = math.max(data.bossRush.seeds, AdminConfig.SEEDS)
	for _, material in GearMaterials.LIST do
		data.materials[material.id] = math.max(data.materials[material.id] or 0, AdminConfig.MATERIALS)
	end
	local scrolls = data.scrolls :: any
	for kind, count in AdminConfig.SCROLLS do
		scrolls[kind] = math.max(scrolls[kind], count)
	end
end

-- A new throwaway save, starting from where the player's own save is (its team, checkpoint, best
-- wave, level and battle settings) with everything maxed.
local function newSave(own: SaveData): SaveData
	local data = Progress.template()
	data.checkpoint = own.checkpoint
	data.bestWave = own.bestWave
	data.level = own.level
	data.settings = table.clone(own.settings)
	-- The throwaway save owns every hero, so it can field the same team.
	data.team = table.clone(own.team)
	data.teamPresets = table.clone(own.teamPresets)
	data.activePreset = own.activePreset
	-- The player's own gamepasses and VIP level still count (docs/MONETIZATION.md), and the throwaway save has
	-- Infinity Gems to test what they buy; purchases still go into the player's own save.
	data.passes = table.clone(own.passes)
	data.passUpgrades = table.clone(own.passUpgrades)
	data.gemUpgradesOld = own.gemUpgradesOld
	data.vip = VipRules.view(own)
	data.infinityGems = ADMIN_INFINITY_GEMS
	Progress.maxEverything(data)
	refill(data)
	return data
end

local function isWave(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 1 and value % 1 == 0
end

local function isTarget(value: unknown): boolean
	return value == "Heroes" or value == "Enemies" or value == "FrontEnemy" or isWave(value)
end

-- The TEST LAB's "Start" value, if it's one: a hero or pet that exists, 1 to 5 dummies, and the two
-- switches.
local function readLabSpec(value: unknown): BattleService.LabSpec?
	if typeof(value) ~= "table" then
		return nil
	end
	local spec = value :: { [any]: any }
	local kind, id, dummies = spec.kind, spec.id, spec.dummies
	if typeof(id) ~= "string" or typeof(dummies) ~= "number" or dummies ~= dummies then
		return nil
	end
	if not ((kind == "Hero" and HeroDefinitions[id]) or (kind == "Pet" and PetDefinitions[id])) then
		return nil
	end
	if dummies < 1 or dummies > 5 or dummies % 1 ~= 0 then
		return nil
	end
	return {
		kind = kind,
		id = id,
		dummies = dummies,
		allies = spec.allies == true,
		repeats = spec.repeats == true,
		ascended = spec.ascended == true,
		teamActive = spec.teamActive == true,
		teamAscended = spec.teamAscended == true,
	}
end

function AdminService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Admin") :: RemoteEvent

	local function sendState(player: Player)
		remote:FireClient(player, "State", {
			on = on[player] == true,
			unkillable = unkillable[player] == true,
			lab = BattleService.labRunning(player),
		})
	end

	local function answer(player: Player, ok: boolean, message: string)
		remote:FireClient(player, if ok then "Done" else "Refused", message)
	end

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, target: unknown)
		local allowed = AdminService.isAdmin(player)
		if action == "Hello" then
			remote:FireClient(player, "Allowed", allowed)
			if allowed then
				sendState(player)
			end
			return
		end
		-- Everything else is only for admins, whatever a client sends.
		if not allowed then
			return
		end
		if action == "SetMode" then
			local wanted = value == true
			if wanted == (on[player] == true) then
				sendState(player)
				return
			end
			local own = PlayerDataService.ownSave(player)
			if own == nil then
				answer(player, false, "YOUR SAVE ISN'T LOADED YET")
				return
			end
			if wanted then
				local save = saves[player] or newSave(own)
				saves[player] = save
				on[player] = true
				PlayerDataService.useAdminSave(player, save)
			else
				on[player] = nil
				unkillable[player] = nil
				BattleService.admin(player, "Unkillable", false)
				PlayerDataService.useAdminSave(player, nil)
			end
			BattleService.restartFromSave(player)
			sendState(player)
			answer(
				player,
				true,
				if wanted
					then "ADMIN MODE ON: THROWAWAY SAVE, EVERYTHING MAXED"
					else "ADMIN MODE OFF: BACK ON YOUR SAVE"
			)
			return
		end
		if action == "VipSpend" then
			-- Spending is always the player's own save's.
			answer(player, ShopService.testSpend(player, if typeof(value) == "number" then math.floor(value) else 0))
			return
		end
		-- The other tools only work on the throwaway save.
		local save = saves[player]
		if not on[player] or save == nil then
			answer(player, false, "TURN ADMIN MODE ON FIRST")
			return
		end
		if action == "ResetOriginWins" then
			save.originBoss.wins = {}
			PlayerDataService.changed(player)
			answer(player, true, "ORIGIN WINS RESET")
		elseif action == "OpenOriginTiers" then
			for _, boss in OriginBossDefinitions.BOSSES do
				save.originBoss.highest[boss.id] = #OriginBossConfig.TIERS
			end
			PlayerDataService.changed(player)
			answer(player, true, "ORIGIN TIERS OPEN")
		elseif action == "RaidsOpen" then
			for id in RaidsDefinitions.byId do
				save.raids.highest[id] = #RaidsConfig.DIFFICULTIES
			end
			PlayerDataService.changed(player)
			answer(player, true, "EVERY RAID OPEN")
		elseif action == "RaidsReset" then
			local fresh = RaidsRules.newSave()
			save.raids.wins, save.raids.highest, save.raids.won = fresh.wins, fresh.highest, fresh.won
			save.raids.luck = fresh.luck
			PlayerDataService.changed(player)
			answer(player, true, "RAIDS RESET")
		elseif action == "StoryOpen" then
			local act = if typeof(value) == "number" then value else nil
			local story: any = {}
			for _, difficulty in StoryConfig.DIFFICULTIES do
				local stars: { [string]: number } = {}
				for _, key in StoryDefinitions.playableKeys() do
					local number = StoryDefinitions.numbers(key)
					if act == nil or number < act then
						stars[key] = 3
					end
				end
				story[difficulty] = stars
			end
			save.story = story
			PlayerDataService.changed(player)
			answer(player, true, if act then `STORY OPEN UP TO ACT {act}` else "EVERY STORY STAGE OPEN")
		elseif action == "RaidForce" then
			if typeof(value) ~= "string" or not (RaidsDefinitions.byPiece[value] or SecretBoss.byPiece[value]) then
				answer(player, false, "NOT A RAID PIECE")
				return
			end
			BattleService.forceRaidPiece(player, value)
			local whose = if SecretBoss.byPiece[value] then "WIN OVER THE SECRET BOSS" else "RAID WIN"
			answer(player, true, `NEXT {whose} DROPS {string.upper(value)}`)
		elseif action == "WorldBossEnd" then
			answer(player, WorldBossService.adminEnd(value ~= "Escaped"))
		elseif action == "WorldBossNext" then
			answer(player, WorldBossService.adminNext())
		elseif action == "WorldBossDamage" then
			local amount = if typeof(value) == "number"
					and value == value
					and value >= 1
					and value < math.huge
				then math.floor(value)
				else 1_000_000_000
			local accepted = WorldBossService.addDamage(player, amount)
			answer(player, accepted > 0, `+{accepted} DAMAGE ON THE WORLD BOSS`)
		elseif action == "WorldBossBags" then
			local count = if typeof(value) == "number" and value == value
				then math.clamp(math.floor(value), 1, 100)
				else 10
			answer(player, WorldBossService.adminBags(player, count))
		elseif typeof(action) == "string" and string.sub(action, 1, 5) == "Arena" then
			answer(player, ArenaService.admin(player, string.sub(action, 6), value))
		elseif typeof(action) == "string" and string.sub(action, 1, 5) == "Guild" then
			answer(player, GuildService.admin(player, string.sub(action, 6), value))
		elseif action == "HeroPass" then
			HeroPassRules.earn(save.heroPass, value)
			PlayerDataService.changed(player)
			answer(player, true, `HERO PASS: TIER {(HeroPassRules.tier(save.heroPass))}`)
		elseif action == "HeroPassBuy" then
			if not HeroPassProgress.unlock(save, HeroPassRules.current()) then
				save.heroPass.owned = false
				save.heroPass.bought[save.heroPass.id] = nil
			end
			PlayerDataService.changed(player)
			answer(player, true, `HERO PASS {if save.heroPass.owned then "BOUGHT" else "NOT BOUGHT"}`)
		elseif action == "Routine" then
			RoutinesProgress.finishStep(save, os.time())
			PlayerDataService.changed(player)
			answer(player, true, `ROUTINE: {save.routine.done} STEPS DONE`)
		elseif action == "MaxAll" then
			Progress.maxEverything(save)
			refill(save)
			PlayerDataService.changed(player)
			BattleService.refresh(player)
			answer(player, true, "EVERYTHING MAXED, GEMS, EGGS AND SCROLLS REFILLED")
		elseif action == "Wave" then
			if not isWave(value) then
				answer(player, false, "TYPE A WAVE NUMBER")
				return
			end
			local wave = math.min(value :: number, AdminConfig.MAX_WAVE)
			answer(player, BattleService.admin(player, "Wave", wave))
			-- A TEST LAB that was running has ended.
			sendState(player)
		elseif action == "Boss" then
			answer(player, BattleService.admin(player, "Boss"))
			sendState(player)
		elseif
			action == "Energy"
			or action == "ClearWave"
			or action == "ClearStatuses"
			or action == "RaidWin"
			or action == "RaidFill"
			or action == "SecretBoss"
		then
			answer(player, BattleService.admin(player, action :: string))
		elseif action == "Unkillable" then
			unkillable[player] = if value == true then true else nil
			answer(player, BattleService.admin(player, "Unkillable", value == true))
			sendState(player)
		elseif action == "Status" then
			if not StatusEffects.isEffect(value) or not isTarget(target) then
				return
			end
			answer(player, BattleService.admin(player, "Status", value, target))
		elseif action == "Lab" then
			if value == "Start" then
				local spec = readLabSpec(target)
				if spec == nil then
					return
				end
				answer(player, BattleService.lab(player, "Start", spec))
			elseif value == "Fire" or value == "Exit" then
				answer(player, BattleService.lab(player, value :: string))
			elseif value == "Repeat" then
				answer(player, BattleService.lab(player, "Repeat", target == true))
			else
				return
			end
			sendState(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		saves[player] = nil
		on[player] = nil
		unkillable[player] = nil
	end)
end

return AdminService
