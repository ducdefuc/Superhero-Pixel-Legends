--!strict
-- VIP players' chat tag: "[VIP 5]" in their level's color in front of the name (VipConfig), or "[S2 #1]" for one of a
-- VIP season's first three (VipSeason). They come from the player's "VipLevel" and "VipChampion" attributes, which only
-- the server sets (VipPrivacy). A player who hides their level (HIDE MY VIP) has no tag, on their own screen neither.
-- Only admins are told it: "[VIP 5 HIDDEN]".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)

local VipChat = {}

-- What an admin's screen knows of hidden levels, by user id; empty for everyone else.
local hidden: { [number]: number } = {}

function VipChat.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Players") :: RemoteEvent
	remote.OnClientEvent:Connect(function(kind: string, list: any)
		if kind == "HiddenVips" and typeof(list) == "table" then
			table.clear(hidden)
			for _, entry in list do
				hidden[entry.userId] = entry.level
			end
		end
	end)
	remote:FireServer("HiddenVips")

	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		local player = if source then Players:GetPlayerByUserId(source.UserId) else nil
		local secret = if player then hidden[player.UserId] else nil
		local level = secret or (if player then player:GetAttribute("VipLevel") else nil)
		local info = VipConfig.LEVELS[level]
		if info == nil then
			return nil
		end
		local champion = if player and not secret then player:GetAttribute("VipChampion") else nil
		local kind, season = VipSeason.lookOf(champion)
		local tag, color = if secret then `[VIP {level} HIDDEN]` else `[VIP {level}]`, info.light
		if kind and kind.place then
			tag, color = `[S{season} #{kind.place}]`, VipSeason.colorOf(champion :: number)
		end
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = `<font color="#{color:ToHex()}">{tag}</font> {message.PrefixText}`
		return properties
	end
end

return VipChat
