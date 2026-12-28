--!strict
-- The VIP levels' rules (VipConfig, docs/MONETIZATION.md), on plain data so they stay testable:
-- anything with `passes` and `vip` tables (the save or the client's PlayerView) answers.
--
-- VIP XP is what the player has spent in Robux: `vip.xp` for developer products (added with each
-- receipt, in the same save as the receipt) and `vip.passXp` for the gamepasses they bought
-- (syncPasses, so one bought on Roblox's website counts and a refunded one doesn't).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AuctionConfig = require(ReplicatedStorage.Features.Auction.AuctionConfig)
local ShopConfig = require(script.Parent.ShopConfig)
local VipConfig = require(script.Parent.VipConfig)
local VipSeason = require(script.Parent.VipSeason)

export type Owner = { passes: { [string]: string } }
type VipSave = VipConfig.VipSave
type Level = VipConfig.Level
-- What a VIP can pick any reached level's version of (their picture on the player card), or a season's they have
-- (VipSeason): those are numbers past every level's.
export type Look = "border" | "crown"

local LEVELS = VipConfig.LEVELS

local VipRules = {}

VipRules.MAX_LEVEL = #LEVELS

local function saveOf(owner: Owner?): VipSave?
	local vip = if owner then (owner :: any).vip else nil
	return if typeof(vip) == "table" then vip else nil
end

function VipRules.newSave(): VipSave
	return { xp = 0, passXp = {}, claimed = {}, counted = false, border = 0, crown = 0, season = VipSeason.newSave() }
end

-- VIP XP in all, counted with or without the VIP pass.
function VipRules.xp(owner: Owner?): number
	local vip = saveOf(owner)
	if vip == nil then
		return 0
	end
	local total = vip.xp
	for _, xp in vip.passXp do
		total += xp
	end
	return total
end

-- The level `xp` reaches with the VIP pass (1 to MAX_LEVEL).
function VipRules.levelFor(xp: number): number
	local level = 1
	for index, info in LEVELS do
		if xp >= info.xp then
			level = index
		end
	end
	return level
end

-- The player's VIP level: 0 without the VIP pass.
function VipRules.level(owner: Owner?): number
	if owner == nil or typeof(owner.passes) ~= "table" or owner.passes.VIP == nil then
		return 0
	end
	return VipRules.levelFor(VipRules.xp(owner))
end

-- What the player's level gives them, or nil without the VIP pass.
function VipRules.perks(owner: Owner?): Level?
	return LEVELS[VipRules.level(owner)]
end

function VipRules.isClaimed(owner: Owner?, level: number): boolean
	local vip = saveOf(owner)
	return vip ~= nil and table.find(vip.claimed, level) ~= nil
end

-- The lowest level reached whose Infinity Gems wait, or nil.
function VipRules.claimable(owner: Owner?): number?
	for level = 1, VipRules.level(owner) do
		if not VipRules.isClaimed(owner, level) then
			return level
		end
	end
	return nil
end

-- The level (or season's look) whose border or crown the player picked, or 0 to follow their own level (also when
-- they no longer reach the one they picked, or have no VIP pass).
function VipRules.pickedLook(owner: Owner?, look: Look): number
	local vip = saveOf(owner)
	if vip == nil then
		return 0
	end
	local picked = if look == "border" then vip.border else vip.crown
	local level = VipRules.level(owner)
	if level > 0 and VipSeason.fits(picked, look) and VipSeason.owns(owner, picked) then
		return picked
	end
	return if picked <= level then picked else 0
end

-- The level (or season's look) whose border or crown the player shows, 0 for none (no VIP pass).
function VipRules.look(owner: Owner?, look: Look): number
	local picked = VipRules.pickedLook(owner, look)
	return if picked > 0 then picked else VipRules.level(owner)
end

-- Picks level `level`'s border or crown, if the player reaches it, or a season's they have. Their own level's is
-- saved as 0: it goes on following their level when they level up. Returns whether it was picked. `level` comes from
-- the client.
function VipRules.setLook(data: Owner, look: Look, level: unknown): boolean
	local vip = saveOf(data)
	local own = VipRules.level(data)
	if vip == nil or own == 0 or typeof(level) ~= "number" or level ~= level then
		return false
	end
	local seasons = VipSeason.fits(level, look) and VipSeason.owns(data, level)
	if not seasons and (level < 0 or level > own or level % 1 ~= 0) then
		return false
	end
	local picked = if level == own then 0 else level
	if look == "border" then
		vip.border = picked
	else
		vip.crown = picked
	end
	return true
end

-- A border or crown off a stored card of a player on level `level` (LeaderboardRules): theirs, or a season's.
function VipRules.cleanLook(value: unknown, look: Look, level: number): number
	if typeof(value) ~= "number" or value ~= value or level < 1 then
		return 0
	end
	return if VipSeason.fits(value, look) then value else math.clamp(math.floor(value), 0, level)
end

-- Extra Auction House slots.
function VipRules.auctionSlots(owner: Owner?): number
	local perks = VipRules.perks(owner)
	return if perks then perks.auctionSlots else 0
end

-- Counts `robux` spent on a developer product.
function VipRules.addRobux(data: Owner, robux: number)
	local vip = saveOf(data)
	if vip and robux > 0 then
		vip.xp += math.floor(robux * VipConfig.XP_PER_ROBUX)
	end
end

-- Gives level `level`'s Infinity Gems. Returns how many (0 if it isn't reached or was claimed).
function VipRules.claim(data: Owner & { infinityGems: number }, level: number): number
	local vip = saveOf(data)
	local info = LEVELS[level]
	if vip == nil or info == nil or level > VipRules.level(data) or VipRules.isClaimed(data, level) then
		return 0
	end
	table.insert(vip.claimed, level)
	data.infinityGems += info.gems
	return info.gems
end

-- Keeps the gamepasses' VIP XP in step with the passes bought: each counts what it cost when it was
-- first seen, and a pass that's gone (a refund) stops counting.
function VipRules.syncPasses(data: Owner)
	local vip = saveOf(data)
	if vip == nil then
		return
	end
	for passId in vip.passXp do
		if data.passes[passId] ~= "Bought" then
			vip.passXp[passId] = nil
		end
	end
	for passId, how in data.passes do
		local pass = ShopConfig.PASSES[passId]
		if how == "Bought" and pass and vip.passXp[passId] == nil then
			vip.passXp[passId] = math.floor(pass.price * VipConfig.XP_PER_ROBUX)
		end
	end
end

-- What a save from before the VIP levels spent on developer products, as far as it knows: its
-- purchase log (the last ShopConfig.LOG_LENGTH entries), each pack bought at least once, and the
-- auction slots bought.
local function spentBefore(data: any): number
	local robux = 0
	local logged: { [string]: boolean } = {}
	for _, entry in if typeof(data.shopLog) == "table" then data.shopLog else {} do
		if typeof(entry) ~= "table" then
			continue
		end
		if entry.kind == "Pack" then
			local pack = ShopConfig.pack(entry.id)
			if pack then
				robux += pack.price
				logged[pack.id] = true
			end
		elseif entry.kind == "Gift" or entry.kind == "GiftSelf" or entry.kind == "GiftRefund" then
			local pass = ShopConfig.pass(entry.id)
			if pass then
				robux += pass.price
			end
		end
	end
	for _, packId in if typeof(data.packsBought) == "table" then data.packsBought else {} do
		local pack = ShopConfig.pack(packId)
		if pack and not logged[pack.id] then
			robux += pack.price
		end
	end
	local slots = if typeof(data.auction) == "table" then data.auction.slots else 0
	if typeof(slots) == "number" and slots == slots then
		robux += math.clamp(math.floor(slots), 0, AuctionConfig.MAX_SLOTS) * ShopConfig.AUCTION_SLOT_PRICE
	end
	return robux
end

local function wholeNumber(value: unknown): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge then
		return 0
	end
	return math.max(math.floor(value), 0)
end

-- Fills in and tidies a loaded save's VIP part, and counts what was bought before the VIP levels
-- once. Run after the save's passes are tidied.
function VipRules.normalize(data: Owner)
	local loose = (data :: any).vip
	local old: any = if typeof(loose) == "table" then loose else {}
	local vip = VipRules.newSave()
	vip.xp = wholeNumber(old.xp)
	vip.counted = old.counted == true
	vip.season = VipSeason.normalize(old.season, data.passes)
	vip.border = VipRules.cleanLook(old.border, "border", VipRules.MAX_LEVEL)
	vip.crown = VipRules.cleanLook(old.crown, "crown", VipRules.MAX_LEVEL)
	for passId, xp in if typeof(old.passXp) == "table" then old.passXp else {} do
		if ShopConfig.PASSES[passId] then
			vip.passXp[passId] = wholeNumber(xp)
		end
	end
	for _, level in if typeof(old.claimed) == "table" then old.claimed else {} do
		if LEVELS[level] and table.find(vip.claimed, level) == nil then
			table.insert(vip.claimed, level)
		end
	end
	(data :: any).vip = vip
	if not vip.counted then
		vip.counted = true
		vip.xp += math.floor(spentBefore(data) * VipConfig.XP_PER_ROBUX)
	end
	VipRules.syncPasses(data)
end

-- The VIP part the player's screen gets.
function VipRules.view(data: Owner): VipSave
	local vip = saveOf(data) or VipRules.newSave()
	return {
		xp = vip.xp,
		passXp = table.clone(vip.passXp),
		claimed = table.clone(vip.claimed),
		counted = vip.counted,
		border = vip.border,
		crown = vip.crown,
		season = VipSeason.copy(vip.season),
	}
end

return VipRules
