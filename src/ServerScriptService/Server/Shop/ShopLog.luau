--!strict
-- The save's purchase log (SaveData.shopLog), for support questions: what was bought, gifted or claimed in the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)

local ShopLog = {}

function ShopLog.add(data: PlayerDataTypes.SaveData, kind: string, id: string, gems: number, userId: number)
	table.insert(data.shopLog, { time = os.time(), kind = kind, id = id, gems = gems, userId = userId })
	while #data.shopLog > ShopConfig.LOG_LENGTH do
		table.remove(data.shopLog, 1)
	end
end

return ShopLog
