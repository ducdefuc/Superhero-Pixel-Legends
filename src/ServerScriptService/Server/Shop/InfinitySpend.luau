--!strict
-- Spending Infinity Gems (docs/MONETIZATION.md), on plain save data: every use (BEAT FLOOR, the
-- INFINITY recruit tier, a revive) takes its gems here, so each spend is checked the same way and
-- lands in the save's shop log (SaveData.shopLog) next to the purchases.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ShopLog = require(script.Parent.ShopLog)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData

local InfinitySpend = {}

-- Takes `cost` Infinity Gems for `kind` ("BeatFloor", "Recruit", "Revive") of `id` (the stage, tier
-- or battle), logged as a negative amount. False, and nothing changes, if there aren't enough.
function InfinitySpend.spend(data: SaveData, cost: number, kind: string, id: string): boolean
	if cost < 0 or data.infinityGems < cost then
		return false
	end
	data.infinityGems -= cost
	GemFlow.note(data, "Infinity Gems", -cost, kind)
	ShopLog.add(data, kind, id, -cost, 0)
	return true
end

return InfinitySpend
