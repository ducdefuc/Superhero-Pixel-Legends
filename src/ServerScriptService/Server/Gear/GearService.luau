--!strict
-- Takes gear requests from the hero details' gear picker, the BAG and the GEAR screen (Gear remote):
-- "Equip" with a piece's id and a hero id, "Unequip" with a piece's id and "Sell" with a list of
-- pieces' ids. The server does it (Armory), tells the screen the new numbers (PlayerDataService), then
-- answers "Equipped", "Unequipped", "Sold" with the gems, or "Refused" if it couldn't, so the picker
-- can be used again.
-- "Lock" with a piece's id and true or false locks or unlocks it, answered "Locked" with the id and
-- which, or "LockRefused": its own word, as a sale or an EQUIP may be waiting for "Refused".
-- EQUIP BEST (the Auto Equip Best pass) comes here too, as it began as a gear button: "EquipBest"
-- with the team shown is answered "BestTeam" with that team filled with the player's strongest
-- heroes (Progress.equipBest; owner 2026-12-18), which the Heroes menu saves with its other teams.
-- Like a level-up, new gear joins the battle when the Heroes menu closes (its SetTeam restarts the
-- wave if a hero's gear changed).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local Armory = require(script.Parent.Armory)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)

local GearService = {}

local function isId(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 1 and value % 1 == 0
end

-- The piece ids a client sent to sell, if that's what they are: a list of whole numbers, no longer
-- than the bag. Whether the player can sell them is up to Armory.sell.
local function readIds(value: unknown): { number }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [unknown]: unknown }
	local ids: { number } = {}
	for index = 1, Passes.LARGEST_GEAR_BAG + 1 do
		local id = list[index]
		if id == nil then
			break
		elseif not isId(id) then
			return nil
		end
		table.insert(ids, id :: number)
	end
	return if #ids > 0 and #ids <= Passes.LARGEST_GEAR_BAG then ids else nil
end

function GearService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Gear") :: RemoteEvent

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		local data = PlayerDataService.get(player)
		if data == nil then
			return
		end
		if action == "Equip" and isId(value) and typeof(extra) == "string" then
			if Armory.equip(data, value :: number, extra) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Equipped", value)
				return
			end
		elseif action == "Unequip" and isId(value) then
			if Armory.unequip(data, value :: number) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Unequipped", value)
				return
			end
		elseif action == "Lock" then
			if isId(value) and typeof(extra) == "boolean" and Armory.setLocked(data, value :: number, extra) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Locked", value, extra)
			else
				remote:FireClient(player, "LockRefused")
			end
			return
		elseif action == "EquipBest" and typeof(value) == "table" then
			if not Passes.has(data, "AutoEquip") then
				remote:FireClient(player, "Refused", "EQUIP BEST NEEDS THE AUTO EQUIP BEST PASS")
				return
			end
			local team: { string } = {}
			for index = 1, TeamSlots.SIZE do
				local member = (value :: { [number]: unknown })[index]
				team[index] = if typeof(member) == "string" then member else TeamSlots.OPEN
			end
			remote:FireClient(player, "BestTeam", Progress.equipBest(data, team))
			return
		elseif action == "Sell" then
			local ids = readIds(value)
			local gems = if ids then Armory.sell(data, ids) else nil
			if gems then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Sold", gems)
				return
			end
		end
		remote:FireClient(player, "Refused")
	end)
end

return GearService
