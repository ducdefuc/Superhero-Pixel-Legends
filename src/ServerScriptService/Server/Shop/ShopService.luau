--!strict
-- The Robux shop's server (docs/MONETIZATION.md, owner 2026-12-16).
--
-- - Infinity Gem packs are developer products. MarketplaceService.ProcessReceipt follows
--   ProfileStore's receipt pattern: the purchase id goes into the player's own save (SaveData.receipts)
--   with what it gave, and PurchaseGranted is returned only once a save holding it has gone through,
--   so a crash can neither lose a purchase nor give it twice. The first buy of each pack is doubled.
-- - Gamepasses are checked with UserOwnsGamePassAsync when a save loads and after a purchase
--   (PromptGamePassPurchaseFinished), and kept in the save (SaveData.passes: "Bought"), so the rest of
--   the game asks Passes.has on plain save data. Studio's test purchases count, as Roblox doesn't
--   keep them; a live server drops a "Bought" pass Roblox says isn't owned (a refund).
-- - GIFT: the buyer picks a player in this server ("Gift"); the player is kept in the buyer's save
--   (SaveData.giftTarget) and the pass's gift product is prompted. Its receipt sends the pass to the
--   receiver's save with ProfileStore:MessageAsync (PlayerDataService.message), so it arrives even if
--   they leave meanwhile; the receiver keeps it as "Gift". A gift with nobody to go to goes to the
--   buyer, or becomes Infinity Gems if they have the pass too (ShopConfig.GIFT_REFUND_PER_ROBUX).
-- - Paid random items (Roblox's rules): PolicyService says per player whether they're restricted;
--   if so (or if it can't be asked), the Infinity recruit and 2x Recruit Luck aren't sold to them
--   (ShopService.restricted, which the recruit server asks too).
-- - VIP (VipRules, VipConfig): every Robux spent is VIP XP, added in the same change of the save as the
--   receipt, or worked out from the gamepasses bought. VIP's daily gift ("ClaimVip") and each VIP
--   level's Infinity Gems ("ClaimVipLevel") are claimed here. The player's "VipLevel" attribute tells
--   every screen their level (the chat tag).
--
-- The "Shop" remote: the client sends "BuyPack" (pack id), "BuyPass" (pass id), "Gift" (pass id,
-- the receiver's user id), "ClaimVip", "ClaimVipLevel" (level) and "State"; it hears "State" ({ restricted }), "Bought"
-- (pack id, gems, first buy), "PassGot" (pass id), "GiftSent" (pass id, name), "GiftReceived" (pass
-- id, from name, Infinity Gems if they had it already), "GiftRefunded" (pass id, gems), "VipClaimed"
-- (gems, Infinity Gems), "VipLevel" (the level just reached), "VipLevelClaimed" (level, Infinity
-- Gems) and "Refused" (why).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)

type SaveData = PlayerDataTypes.SaveData
type Pass = ShopConfig.Pass
type Pack = ShopConfig.Pack

local ShopService = {}

local remote: RemoteEvent? = nil
-- Whether paid random items are restricted for each player in the server (PolicyService). A
-- player not in here yet counts as restricted.
local paidTrades: { [Player]: boolean } = {}
local restrictedFor: { [Player]: boolean } = {}

local pendingGift: { [Player]: PlayerDataTypes.GiftTarget } = {}
local NO_TARGET: PlayerDataTypes.GiftTarget = { pass = "", userId = 0, name = "", time = 0 }

local function tell(player: Player, kind: string, ...: any)
	if remote then
		remote:FireClient(player, kind, ...)
	end
end

local function refuse(player: Player, reason: string)
	tell(player, "Refused", reason)
end

local function log(data: SaveData, kind: string, id: string, gems: number, userId: number)
	table.insert(data.shopLog, { time = os.time(), kind = kind, id = id, gems = gems, userId = userId })
	while #data.shopLog > ShopConfig.LOG_LENGTH do
		table.remove(data.shopLog, 1)
	end
end

local function rememberReceipt(data: SaveData, purchaseId: string)
	table.insert(data.receipts, purchaseId)
	while #data.receipts > ShopConfig.RECEIPTS_KEPT do
		table.remove(data.receipts, 1)
	end
end

-- Gives the pass to the save (`how`: "Bought" or "Gift"). Returns whether it was new.
local function givePass(data: SaveData, passId: string, how: string): boolean
	if data.passes[passId] then
		return false
	end
	data.passes[passId] = how
	return true
end

-- Brings the player's VIP up to date after their own save's passes or VIP XP changed: the gamepasses'
-- VIP XP and the "VipLevel" attribute. `before` is the level they had, to tell them of a new one.
local function vipChanged(player: Player, data: SaveData, before: number?)
	VipRules.syncPasses(data)
	local level = VipRules.level(data)
	player:SetAttribute("VipLevel", level)
	if before and level > before then
		tell(player, "VipLevel", level)
	end
end

-- Whether paid random items are restricted for the player (PolicyService); true until known.
function ShopService.restricted(player: Player): boolean
	local value = restrictedFor[player]
	return value == nil or value == true
end

local function sendState(player: Player)
	tell(player, "State", { restricted = ShopService.restricted(player) })
end

function ShopService.canTradePaid(player: Player): boolean
	return paidTrades[player] == true
end

local function checkPolicy(player: Player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	if player.Parent ~= Players then
		return
	end
	-- If the policy can't be read, play safe: treat paid random items as restricted.
	paidTrades[player] = ok and (info :: any).IsPaidItemTradingAllowed == true
	player:SetAttribute("AuctionAllowed", paidTrades[player])
	restrictedFor[player] = not ok or (info :: any).ArePaidRandomItemsRestricted == true
	sendState(player)
end

-- The player's gamepasses as Roblox has them: owned ones go into the save as "Bought"; on a live
-- server a "Bought" one Roblox says isn't owned any more is dropped (a refund). Gifts stay.
local function checkGamePasses(player: Player, data: SaveData)
	-- Resolve ownership before the offline payout and first battle. Run the independent
	-- lookups together and fall back to saved ownership if Roblox is slow or unavailable.
	local pending = 0
	local loading = true
	local deadline = os.clock() + 5
	for _, passId in ShopConfig.PASS_ORDER do
		local pass = ShopConfig.PASSES[passId]
		local previous = data.passes[passId]
		if pass.gamePassId == 0 or previous == "Gift" then
			continue
		end
		pending += 1
		task.spawn(function()
			local ok, owns =
				pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.gamePassId)
			pending -= 1
			if not ok or player.Parent ~= Players or data.passes[passId] ~= previous then
				return
			end
			if owns and previous == nil then
				-- A slow positive result can still unlock a pass in the same session.
				if loading or PlayerDataService.ownSave(player) == data then
					data.passes[passId] = "Bought"
					if not loading then
						vipChanged(player, data)
						PlayerDataService.changed(player)
					end
				end
			elseif loading and owns == false and previous == "Bought" and not RunService:IsStudio() then
				data.passes[passId] = nil
			end
		end)
	end
	while pending > 0 and player.Parent == Players and os.clock() < deadline do
		task.wait()
	end
	loading = false
	vipChanged(player, data)
	if not Passes.speedAllowed(data, data.settings.speed) then
		data.settings.speed = ShopConfig.FREE_SPEED
	end
end

-- A pack's receipt: its Infinity Gems (doubled on its first buy) go into the save.
local function grantPack(player: Player, data: SaveData, pack: Pack): boolean
	local first = table.find(data.packsBought, pack.id) == nil
	local gems = pack.gems * (if first then ShopConfig.FIRST_BUY_TIMES else 1)
	data.infinityGems += gems
	if first then
		table.insert(data.packsBought, pack.id)
	end
	log(data, "Pack", pack.id, gems, 0)
	tell(player, "Bought", pack.id, gems, first)
	return true
end

-- Infinity Gems for a gift whose pass both sides have already.
local function refundGems(pass: Pass): number
	return pass.price * ShopConfig.GIFT_REFUND_PER_ROBUX
end

-- A gift product's receipt (the buyer's side). Returns false to have Roblox try again later (the
-- message couldn't be stored).
local function grantGift(player: Player, data: SaveData, pass: Pass, purchaseId: string): boolean
	local target = data.giftTarget
	if target.userId ~= 0 and target.pass == pass.id then
		local stored = PlayerDataService.message(target.userId, {
			kind = "Gift",
			pass = pass.id,
			from = player.UserId,
			fromName = player.DisplayName,
			purchase = purchaseId,
		})
		if not stored then
			return false
		end
		log(data, "Gift", pass.id, 0, target.userId)
		if data.giftTarget == target then
			pendingGift[player] = nil
			data.giftTarget = table.clone(NO_TARGET)
		end
		tell(player, "GiftSent", pass.id, target.name)
		return true
	end
	-- Nobody to give it to: it's the buyer's, or Infinity Gems if they have it too.
	if givePass(data, pass.id, "Gift") then
		log(data, "GiftSelf", pass.id, 0, 0)
		tell(player, "PassGot", pass.id)
	else
		local gems = refundGems(pass)
		data.infinityGems += gems
		log(data, "GiftRefund", pass.id, gems, 0)
		tell(player, "GiftRefunded", pass.id, gems)
	end
	return true
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = PlayerDataService.profileOf(player)
	if profile == nil or not profile:IsActive() then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	local data = profile.Data
	local slot = ShopConfig.AUCTION_SLOT_PRODUCT > 0 and receipt.ProductId == ShopConfig.AUCTION_SLOT_PRODUCT
	if table.find(data.receipts, purchaseId) == nil and not (slot and data.auction.slotReceipts[purchaseId]) then
		local pack, giftPass = ShopConfig.product(receipt.ProductId)
		if not slot and pack == nil and giftPass == nil then
			warn(`[Shop] {player.UserId} bought product {receipt.ProductId}, which isn't in ShopConfig`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local vipBefore = VipRules.level(data)
		local ok, granted = pcall(function(): boolean
			if slot then
				data.auction.slots += 1
				player:SetAttribute("AuctionSlotsBought", data.auction.slots)
				data.auction.slotReceipts[purchaseId] = true
				log(data, "AuctionSlot", "AuctionSlot", 0, player.UserId)
				return true
			end
			if pack then
				return grantPack(player, data, pack)
			end
			return grantGift(player, data, giftPass :: Pass, purchaseId)
		end)
		if not ok then
			warn(`[Shop] Receipt {purchaseId} for {player.UserId} failed: {granted}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not granted then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		rememberReceipt(data, purchaseId)
		-- The Robux it cost are VIP XP (a gift's too, for the buyer).
		VipRules.addRobux(
			data,
			if slot then ShopConfig.AUCTION_SLOT_PRICE elseif pack then pack.price else (giftPass :: Pass).price
		)
		vipChanged(player, data, vipBefore)
		PlayerDataService.changed(player)
		profile:Save()
	end
	-- Granted only once a save that holds it has gone through.
	local function saved(last: any): boolean
		if slot then
			return last and last.auction and last.auction.slotReceipts[purchaseId] == true or false
		end
		return typeof(last) == "table"
			and typeof(last.receipts) == "table"
			and table.find(last.receipts, purchaseId) ~= nil
	end
	if saved(profile.LastSavedData) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	while profile:IsActive() do
		local last = profile.OnAfterSave:Wait()
		if saved(last) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- A gift reaching the receiver's save (PlayerDataService.message). Its purchase id is kept so a
-- message sent twice (a retried receipt) gives once.
local function onMessage(player: Player, data: SaveData, message: any, processed: () -> ())
	if typeof(message) ~= "table" or message.kind ~= "Gift" then
		processed()
		return
	end
	local pass = ShopConfig.pass(message.pass)
	local purchaseId = `gift:{tostring(message.purchase)}`
	if pass == nil or table.find(data.receipts, purchaseId) then
		processed()
		return
	end
	rememberReceipt(data, purchaseId)
	local vipBefore = VipRules.level(data)
	local from = if typeof(message.from) == "number" then message.from else 0
	local fromName = if typeof(message.fromName) == "string" then message.fromName else "A FRIEND"
	if givePass(data, pass.id, "Gift") then
		log(data, "GiftIn", pass.id, 0, from)
		tell(player, "GiftReceived", pass.id, fromName, 0)
	else
		local gems = refundGems(pass)
		data.infinityGems += gems
		log(data, "GiftInRefund", pass.id, gems, from)
		tell(player, "GiftReceived", pass.id, fromName, gems)
	end
	vipChanged(player, data, vipBefore)
	PlayerDataService.changed(player)
	processed()
end

local function onGamePassPurchased(player: Player, gamePassId: number, purchased: boolean)
	if not purchased then
		return
	end
	local pass = ShopConfig.passByGamePass(gamePassId)
	local profile = PlayerDataService.profileOf(player)
	if pass == nil or profile == nil then
		return
	end
	local vipBefore = VipRules.level(profile.Data)
	if givePass(profile.Data, pass.id, "Bought") then
		log(profile.Data, "Pass", pass.id, 0, 0)
	end
	tell(player, "PassGot", pass.id)
	vipChanged(player, profile.Data, vipBefore)
	PlayerDataService.changed(player)
end

-- Whether the player may buy `pass` for anyone (a paid random item isn't sold where restricted).
local function maySell(player: Player, pass: Pass): boolean
	return not (pass.randomItem and ShopService.restricted(player))
end

local function buyPass(player: Player, passId: unknown)
	local pass = ShopConfig.pass(passId)
	local data = PlayerDataService.ownSave(player)
	if pass == nil or data == nil then
		return
	end
	if Passes.has(data, pass.id) then
		refuse(player, "YOU HAVE THIS PASS ALREADY")
	elseif not maySell(player, pass) then
		refuse(player, "NOT AVAILABLE IN YOUR REGION")
	elseif pass.gamePassId == 0 then
		refuse(player, "THIS PASS ISN'T ON SALE YET")
	else
		MarketplaceService:PromptGamePassPurchase(player, pass.gamePassId)
	end
end

local function buyPack(player: Player, packId: unknown)
	local pack = ShopConfig.pack(packId)
	if pack == nil then
		return
	end
	if pack.productId == 0 then
		refuse(player, "THIS PACK ISN'T ON SALE YET")
		return
	end
	MarketplaceService:PromptProductPurchase(player, pack.productId)
end

-- A gift's receipt has no recipient field. Keep the selected recipient until
-- delivery or cancellation. Give interrupted prompts a short recovery window on rejoin.
local GIFT_RECOVERY_SECONDS = 120
local function onProductClosed(userId: number, productId: number, purchased: boolean)
	if purchased then
		return -- Only processReceipt can deliver or confirm a purchase.
	end
	local _, pass = ShopConfig.product(productId)
	local player = Players:GetPlayerByUserId(userId)
	local data = if player then PlayerDataService.ownSave(player) else nil
	if player and data and pass and data.giftTarget.pass == pass.id then
		pendingGift[player] = nil
		data.giftTarget = table.clone(NO_TARGET)
	end
end

local function gift(player: Player, passId: unknown, userId: unknown)
	local pass = ShopConfig.pass(passId)
	local data = PlayerDataService.ownSave(player)
	if pass == nil or data == nil or typeof(userId) ~= "number" then
		return
	end
	local receiver = Players:GetPlayerByUserId(userId)
	local receiverSave = if receiver then PlayerDataService.ownSave(receiver) else nil
	if receiver == nil or receiverSave == nil then
		refuse(player, "THAT PLAYER ISN'T HERE ANY MORE")
	elseif receiver == player then
		refuse(player, "PICK SOMEONE ELSE TO GIFT IT TO")
	elseif Passes.has(receiverSave, pass.id) then
		refuse(player, `{string.upper(receiver.DisplayName)} HAS THIS PASS ALREADY`)
	elseif not maySell(player, pass) or not maySell(receiver, pass) then
		refuse(player, "NOT AVAILABLE IN YOUR REGION")
	elseif pass.giftProductId == 0 then
		refuse(player, "GIFTS OF THIS PASS AREN'T ON SALE YET")
	elseif
		data.giftTarget.userId ~= 0
		and (
			pendingGift[player] == data.giftTarget
			or os.time() - (tonumber(data.giftTarget.time) or 0) < GIFT_RECOVERY_SECONDS
		)
	then
		refuse(player, "WAIT FOR YOUR PREVIOUS GIFT TO FINISH")
	else
		local target = { pass = pass.id, userId = receiver.UserId, name = receiver.DisplayName, time = os.time() }
		data.giftTarget = target
		pendingGift[player] = target
		local ok = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, pass.giftProductId)
		if not ok and data.giftTarget == target then
			pendingGift[player] = nil
			data.giftTarget = table.clone(NO_TARGET)
			refuse(player, "COULDN'T OPEN THE GIFT PURCHASE")
		end
	end
end

local function claimVip(player: Player)
	local data = PlayerDataService.get(player)
	if data == nil then
		return
	end
	local today = RewardsConfig.dayOf(os.time())
	local perks = VipRules.perks(data)
	if perks == nil then
		refuse(player, "VIP'S DAILY GIFT NEEDS THE VIP PASS")
	elseif data.vipGiftDay >= today then
		refuse(player, "COME BACK TOMORROW FOR THE NEXT GIFT")
	else
		data.vipGiftDay = today
		data.gems += perks.dailyGems
		data.infinityGems += perks.dailyInfinity
		PlayerDataService.changed(player)
		tell(player, "VipClaimed", perks.dailyGems, perks.dailyInfinity)
	end
end

local function claimVipLevel(player: Player, level: unknown)
	local data = PlayerDataService.get(player)
	if data == nil or typeof(level) ~= "number" or level % 1 ~= 0 then
		return
	end
	if VipRules.level(data) == 0 then
		refuse(player, "VIP REWARDS NEED THE VIP PASS")
		return
	end
	local gems = VipRules.claim(data, level)
	if gems == 0 then
		refuse(player, "THAT REWARD ISN'T READY")
		return
	end
	log(data, "VipLevel", tostring(level), gems, 0)
	PlayerDataService.changed(player)
	tell(player, "VipLevelClaimed", level, gems)
end

function ShopService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
	remote = shopRemote

	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptProductPurchaseFinished:Connect(onProductClosed)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onGamePassPurchased)
	PlayerDataService.setMessageHandler(onMessage)
	PlayerDataService.onLoaded(function(player: Player, data: SaveData)
		task.spawn(checkPolicy, player)
		checkGamePasses(player, data)
	end)
	Players.PlayerRemoving:Connect(function(player)
		restrictedFor[player] = nil
		paidTrades[player] = nil
		pendingGift[player] = nil
	end)

	shopRemote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		if action == "BuyPack" then
			buyPack(player, value)
		elseif action == "BuyPass" then
			buyPass(player, value)
		elseif action == "Gift" then
			gift(player, value, extra)
		elseif action == "ClaimVip" then
			claimVip(player)
		elseif action == "ClaimVipLevel" then
			claimVipLevel(player, value)
		elseif action == "State" then
			sendState(player)
		end
	end)
end

return ShopService
