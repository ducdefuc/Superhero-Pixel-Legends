--!strict
-- Each participant persists the outgoing debit and BOTH possible outcomes
-- first. A single immutable decision per GUID is the only shared write.
-- A reconnect racing the first decision can safely vote to return the items.
local Stores = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local F = game:GetService("ReplicatedStorage").Features
local Data = require(F.PlayerData.PlayerDataTypes)
local Config = require(F.PlayerData.PlayerDataConfig)
local Inventory = require(script.Parent.TradeInventory)
local mock = RunService:IsStudio() and Config.STUDIO_TEST_SAVE
local memory: { [string]: string } = {}
local Journal = {}

local function decide(id: string, commit: boolean): boolean?
	local vote = if commit then "Exchange" else "Return"
	if mock then
		memory[id] = memory[id] or vote
		return memory[id] == "Exchange"
	end
	for attempt = 1, 3 do
		local ok, value = pcall(function()
			return Stores:GetDataStore(Config.STORE_NAME .. "_TradeDecisions"):UpdateAsync(id, function(old)
				return old or vote
			end)
		end)
		if ok and (value == "Exchange" or value == "Return") then
			return value == "Exchange"
		end
		task.wait(attempt)
	end
	return nil
end

function Journal.recover(data: Data.SaveData): boolean
	local pending = data.pendingTrade
	if not pending then
		return true
	end
	local result = decide(pending.id, false)
	if result == nil then
		return false
	end
	return Inventory.resolve(data, pending.id, result)
end

local function recorded(profile: any, id: string): boolean
	local saved = profile.LastSavedData
	return saved and saved.pendingTrade ~= nil and saved.pendingTrade.id == id
end

-- Invoked only after BOTH inventories have been reserved. Never turn an
-- ambiguous network error into a local refund: recovery must read the verdict.
function Journal.settle(id: string, a: any, b: any): boolean?
	a:Save()
	b:Save()
	local deadline = os.clock() + 25
	while a:IsActive() and b:IsActive() and os.clock() < deadline do
		if recorded(a, id) and recorded(b, id) then
			return decide(id, true)
		end
		task.wait(0.15)
	end
	return decide(id, false)
end
return Journal
