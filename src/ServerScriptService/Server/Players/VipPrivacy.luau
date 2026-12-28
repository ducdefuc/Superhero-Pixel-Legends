--!strict
-- HIDE MY VIP (SETTINGS; docs/MONETIZATION.md, "Hiding it"): who sees a player's VIP level. While it's on, nothing
-- about the level or the VIP seasons leaves the server but to the player and to admins (AdminConfig.USER_IDS): not the
-- "VipLevel" and "VipChampion" attributes behind the chat tag, not the player card (PlayersService), not the VIP board
-- (LeaderboardService) and not TOP SPENDERS (VipSeasonService).
-- A card carries what's hidden in `hiddenVip`, and has to go through `cardFor` on its way to a screen.
--
-- Players remote: an admin's screen asks with "HiddenVips" and gets it back, now and whenever it changes, with
-- everyone here who hides their level: { { userId, level } }. Others get no answer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local AdminConfig = require(script.Parent.Parent.Admin.AdminConfig)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)

type SaveData = PlayerDataTypes.SaveData
type PlayerCard = PlayerDataTypes.PlayerCard

local VipPrivacy = {}

-- The levels hidden in this server, for the admins' chat tags.
local hidden: { [Player]: number } = {}
local handlers: { (Player) -> () } = {}

-- Whether the save's VIP level is hidden. Always asked of a player's own save, never admin mode's.
function VipPrivacy.hides(own: SaveData): boolean
	return own.settings.hideVip and VipRules.level(own) > 0
end

-- Whether this player sees levels others hide: admins do. In Studio everyone is one, as in AdminService.
function VipPrivacy.sees(viewer: Player): boolean
	return RunService:IsStudio() or AdminConfig.USER_IDS[viewer.UserId] == true
end

-- A card as a screen may have it: with `sees` a hidden level is back in its place, marked `vipHidden`, and
-- otherwise it's gone and the card is one of a player without VIP.
function VipPrivacy.cardFor(card: PlayerCard, sees: boolean): PlayerCard
	local secret = card.hiddenVip
	if secret == nil then
		return card
	end
	local shown = table.clone(card)
	shown.hiddenVip = nil
	if sees then
		shown.vip = secret.level
		shown.vipBorder = secret.border
		shown.vipCrown = secret.crown
		shown.vipTitle = secret.title
		shown.vipHidden = true
	end
	return shown
end

-- Sends an admin everyone's hidden levels.
function VipPrivacy.tell(viewer: Player)
	if not VipPrivacy.sees(viewer) then
		return
	end
	local list = {}
	for player, level in hidden do
		table.insert(list, { userId = player.UserId, level = level })
	end
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Players") :: RemoteEvent
	remote:FireClient(viewer, "HiddenVips", list)
end

local function setHidden(player: Player, level: number?)
	if hidden[player] == level then
		return
	end
	hidden[player] = level
	for _, viewer in Players:GetPlayers() do
		VipPrivacy.tell(viewer)
	end
end

-- Brings the chat tag up to date with the player's own save: everyone's through the attribute, a hidden one only
-- for admins.
function VipPrivacy.update(player: Player, own: SaveData)
	local level = VipRules.level(own)
	local hides = VipPrivacy.hides(own)
	player:SetAttribute("VipLevel", if hides then 0 else level)
	-- The champion's crown behind the tag of a VIP season's first three, 0 for none.
	player:SetAttribute("VipChampion", if hides or level == 0 then 0 else VipSeason.champion(own))
	-- Their gamepasses can come in after they left.
	setHidden(player, if hides and player.Parent == Players then level else nil)
end

-- The player's switch. It goes into their own save, also while admin mode has them on another one.
function VipPrivacy.set(player: Player, value: unknown)
	local own = PlayerDataService.ownSave(player)
	if own == nil or own.settings.hideVip == value or not SettingsConfig.set(own.settings, "hideVip", value) then
		return
	end
	VipPrivacy.update(player, own)
	for _, handler in handlers do
		task.spawn(handler, player)
	end
end

-- Calls `handler` when a player switched it.
function VipPrivacy.onChanged(handler: (Player) -> ())
	table.insert(handlers, handler)
end

function VipPrivacy.left(player: Player)
	setHidden(player, nil)
end

return VipPrivacy
