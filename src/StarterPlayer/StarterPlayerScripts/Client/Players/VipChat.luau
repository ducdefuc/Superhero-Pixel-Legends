--!strict
-- VIP players' chat tag: "[VIP 5]" in their level's color in front of the name (VipConfig). The level
-- comes from the player's "VipLevel" attribute, which only the server sets (VipPrivacy). A player who hides their
-- level (HIDE MY VIP) has no tag, on their own screen neither. Only admins are told it: "[VIP 5 HIDDEN]".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)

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
		local properties = Instance.new("TextChatMessageProperties")
		local tag = if secret then `[VIP {level} HIDDEN]` else `[VIP {level}]`
		properties.PrefixText = `<font color="#{info.light:ToHex()}">{tag}</font> {message.PrefixText}`
		return properties
	end
end

return VipChat
