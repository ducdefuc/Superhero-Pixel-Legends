--!strict
-- Server entry point. Each feature's service lives in a folder next to this file and is started
-- here, so the start order is in one place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local AdminService = require(script.Admin.AdminService)
local AutoRejoin = require(script.Idle.AutoRejoin)
local BattleService = require(script.Battle.BattleService)
local DoomService = require(script.Events.DoomService)
local EmblemService = require(script.Emblems.EmblemService)
local ForgeService = require(script.Gear.ForgeService)
local FriendBonus = require(script.Players.FriendBonus)
local GearService = require(script.Gear.GearService)
local LeaderboardService = require(script.Leaderboard.LeaderboardService)
local PetService = require(script.Pets.PetService)
local PlayerDataService = require(script.PlayerData.PlayerDataService)
local PlayersService = require(script.Players.PlayersService)
local RewardsService = require(script.Rewards.RewardsService)
local AuctionService = require(script.Auction.AuctionService)
local ShopService = require(script.Shop.ShopService)
local SummonService = require(script.Summon.SummonService)
local TradeService = require(script.Trade.TradeService)
local WorldBossService = require(script.WorldBoss.WorldBossService)

-- Register the shop's ownership and receipt hooks before the first save can load.
ShopService.start()
AuctionService.start()
PlayerDataService.start(BattleService.playerRemoving)
BattleService.start()
SummonService.start()
PetService.start()
GearService.start()
ForgeService.start()
EmblemService.start()
RewardsService.start()
DoomService.start()
PlayersService.start()
LeaderboardService.start()
TradeService.start(BattleService.inChallenge)
FriendBonus.start()
WorldBossService.start()
AdminService.start()
AutoRejoin.start()

print(`[{GameConfig.GAME_NAME}] server started`)
