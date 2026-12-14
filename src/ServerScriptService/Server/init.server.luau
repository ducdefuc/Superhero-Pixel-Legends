--!strict
-- Server entry point. Each feature's service lives in a folder next to this file and is started
-- here, so the start order is in one place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local AdminService = require(script.Admin.AdminService)
local BattleService = require(script.Battle.BattleService)
local EmblemService = require(script.Emblems.EmblemService)
local ForgeService = require(script.Gear.ForgeService)
local GearService = require(script.Gear.GearService)
local PetService = require(script.Pets.PetService)
local PlayerDataService = require(script.PlayerData.PlayerDataService)
local PlayersService = require(script.Players.PlayersService)
local RewardsService = require(script.Rewards.RewardsService)
local SummonService = require(script.Summon.SummonService)
local WorldBossService = require(script.WorldBoss.WorldBossService)

-- Saves first: a battle starts from the player's save.
PlayerDataService.start(BattleService.playerRemoving)
BattleService.start()
SummonService.start()
PetService.start()
GearService.start()
ForgeService.start()
EmblemService.start()
RewardsService.start()
PlayersService.start()
WorldBossService.start()
AdminService.start()

print(`[{GameConfig.GAME_NAME}] server started`)
