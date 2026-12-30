--!strict
-- Opening the guilds' loot bags (docs/GUILDS.md, "The bag"): each gives one thing, by GuildConfig.BAGS' odds. Worked out
-- on plain save data, so tests can open thousands. GuildService's "OpenBag" asks for it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Armory = require(script.Parent.Parent.Gear.Armory)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local Summoning = require(script.Parent.Parent.Summon.Summoning)

type SaveData = PlayerDataTypes.SaveData

-- What one bag gave: `drop` is its place in the bag's list. Gear has the quality it rolled, and the gems AUTO SELL got
-- for it (0: it was kept).
export type Got = { drop: number, quality: number?, soldGems: number? }
export type Opened = {
	bag: string,
	got: { Got },
	-- Bags of the kind left, and why it stopped before the count asked for ("" if it didn't).
	left: number,
	stopped: string,
}

local GuildBags = {}

local FULL = "YOUR GEAR BAG IS FULL"

-- Opens up to `count` of a bag. nil and why not if none could be.
function GuildBags.open(data: SaveData, bagId: unknown, count: unknown, rng: Random): (Opened?, string?)
	local bag = if typeof(bagId) == "string" then GuildBag.byId[bagId] else nil
	if bag == nil or typeof(count) ~= "number" or count ~= count then
		return nil, nil
	end
	local bags = data.guild.bags
	local held = bags[bag.id] or 0
	if held <= 0 then
		return nil, "NO BAGS TO OPEN"
	end
	local opened: Opened = { bag = bag.id, got = {}, left = held, stopped = "" }
	for _ = 1, math.clamp(math.floor(count), 1, math.min(held, GuildConfig.BAG_OPEN_MOST)) do
		-- Before the roll, so what's in a bag never decides whether it opens.
		if #data.gear >= Passes.gearBag(data) then
			opened.stopped = FULL
			break
		end
		local drop = GuildBag.roll(bag, rng)
		local got: Got = { drop = table.find(bag.drops, drop) :: number }
		if drop.hero then
			Summoning.giveSealed(data, drop.hero)
		elseif drop.gear then
			local quality = Armory.rollQuality(rng)
			got.quality, got.soldGems = quality, 0
			if GearUpgrade.autoSells(data, drop.gear, quality) then
				got.soldGems = Armory.sellDrop(data, drop.gear, quality)
			else
				Armory.give(data, drop.gear, quality)
			end
		else
			data.mythicTokens += drop.mythicTokens or 0
			data.emblemTokens += drop.emblemTokens or 0
			data.ore += drop.ore or 0
		end
		table.insert(opened.got, got)
		opened.left -= 1
	end
	if #opened.got == 0 then
		return nil, opened.stopped
	end
	bags[bag.id] = if opened.left > 0 then opened.left else nil :: any
	RewardsProgress.track(data, "lootBags", #opened.got)
	return opened, nil
end

return GuildBags
