--!strict
-- VIP players' chat tag: "[VIP 5]" in their level's color in front of the name (VipConfig). The level
-- comes from the player's "VipLevel" attribute, which only the server sets (ShopService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)

local VipChat = {}

function VipChat.start()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		local player = if source then Players:GetPlayerByUserId(source.UserId) else nil
		local level = if player then player:GetAttribute("VipLevel") else nil
		local info = VipConfig.LEVELS[level]
		if info == nil then
			return nil
		end
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = `<font color="#{info.light:ToHex()}">[VIP {level}]</font> {message.PrefixText}`
		return properties
	end
end

return VipChat
