--!strict
-- The Robux shop's server (docs/MONETIZATION.md, owner 2026-12-16).
--
-- - Infinity Gem packs are developer products. MarketplaceService.ProcessReceipt follows
--   ProfileStore's receipt pattern: the purchase id goes into the player's own save (SaveData.receipts)
--   with what it gave, and PurchaseGranted is returned only once a save holding it has gone through,
--   so a crash can neither lose a purchase nor give it twice. The first buy of each pack is doubled.
-- - Passes are items (owner, 2026-12-31): the shop sells each with its own developer product (ShopConfig.Pass.productId),
--   whose receipt puts one sealed copy in the BAG (SaveData.passItems). USE there ("UsePass") turns the pass on for good
--   (SaveData.passes: "Gift"); a sealed copy can be traded or auctioned instead. It isn't sold through the gamepass:
--   Roblox sells that once per player, can take it back, and its docs say to sell what players can trade as a
--   developer product. Upgrades aren't items: they go straight onto the pass.
-- - The gamepasses still count for whoever has them (everyone who bought one before that day, and whoever buys one on
--   Roblox itself): checked with UserOwnsGamePassAsync when a save loads and after a purchase there
--   (PromptGamePassPurchaseFinished), and kept in the save ("Bought"), so the rest of the game asks Passes.has on
--   plain save data. They're on at once and aren't items. Studio's test purchases count, as Roblox doesn't keep them; a
--   live server drops a "Bought" pass Roblox says isn't owned (a refund). A player who had the pass on from a copy
--   gets that copy back, sealed.
-- - GIFT: the buyer picks a player in this server ("Gift"); the player is kept in the buyer's save
--   (SaveData.giftTarget) and the pass's product is prompted. Its receipt sends the copy to the receiver's save with
--   ProfileStore:MessageAsync (PlayerDataService.message), so it arrives even if they leave meanwhile. Buying for
--   yourself is the same product, with yourself as the target. A gift with nobody to go to goes to the buyer.
-- - A limited event's offers (EventOffers: the LIMITED tab) are developer products too, sold only while the
--   event runs, as often as a player likes: a skin or a hero is a sealed BAG item. A paid one always gives
--   (OfferGrant), also after the event. Its GIFT works like a pass's: SaveData.giftTarget and the message hold
--   the offer's id in the pass's place.
-- - SUPER LUCK's refill (EventOffers.REFILL) is a developer product too, as often as a player likes. It buys
--   chances at a hero, so it counts as a paid random item.
-- - The event's Doom Token packs (DoomTokens.PACKS) are developer products, as often as a player likes, sold while
--   the event runs. One whose receipt comes after it gives Infinity Gems.
-- - The New Year event's fireworks (NewYearConfig.PACKS, docs/NEW_YEAR_EVENT.md) are sold the same way, and count as a
--   paid random item: each can hold a random hero or skin.
-- - Arena Tickets (ArenaConfig.TICKET_PACKS) are developer products, as often as a player likes, sold once the arena
--   is open. A fight pays fixed points and tokens, so they aren't a paid random item.
-- - Boss tickets (GuildConfig.TICKET_PACKS, docs/GUILDS.md) are the same for the guild boss, sold once the guilds'
--   season is open. A fight pays fixed tokens and VALOR.
-- - ELITE of the guild pass (GuildConfig.ELITE_PRODUCT, docs/GUILDS.md) is a developer product for the season going
--   on. Every tier shows what it gives, so it isn't a paid random item either.
-- - The HERO PASS (HeroPassConfig.PASSES, docs/HERO_PASS.md) is a developer product as well, bought once: its hero comes
--   with it. A second receipt gives Infinity Gems. SKIP TIER (HeroPassConfig.SKIP_PRODUCT) is one more, for who has it,
--   bought as often as they like; one with no tier left to skip gives Infinity Gems as well.
-- - A pass's upgrades (ShopConfig.UPGRADES) are developer products too, for players who have the pass: bought
--   up to UPGRADES_MOST times each and kept. A receipt past that (two prompts open at once) gives Infinity
--   Gems instead.
-- - Paid random items (Roblox's rules): PolicyService says per player whether they're restricted;
--   if so (or if it can't be asked), the Infinity recruit, 2x Recruit Luck, its upgrades, the refill and fireworks aren't sold to them, and
--   Doom Crystals stay closed (ShopService.restricted, which the recruit server and DoomService ask too).
-- - VIP (VipRules, VipConfig): every Robux spent is VIP XP, and points of the VIP season (VipSeasonService), added in
--   the same change of the save as the receipt, or worked out from the gamepasses bought. VIP's daily gift ("ClaimVip") and each VIP
--   level's Infinity Gems ("ClaimVipLevel") are claimed here. The player's "VipLevel" attribute (VipPrivacy) tells
--   every screen their level (the chat tag).
--
-- The "Shop" remote: the client sends "BuyPack" (pack id), "BuyPass" and "UsePass" (pass id), "BuyOffer" (offer id), "BuyLuck",
-- "BuyTokens" (token pack id), "BuyFireworks" (firework pack id), "BuyTickets" and "BuyBossTickets" (ticket pack id), "BuyHeroPass", "BuyHeroPassSkip",
-- "BuyUpgrade" (pass id), "Gift" (pass or offer id, the receiver's user id), "ClaimVip", "ClaimVipLevel" (level) and
-- "State"; it hears "State" ({ restricted }), "Bought" (pack id, gems, first buy), "PassGot" (pass id: a sealed copy), "PassOn" (pass id, whether a
-- copy came back: the gamepass bought on Roblox), "PassUsed" (pass id), "PassUseRefused" (why), "OfferGot" (offer id,
-- OfferGrant.Given), "LuckGot" (SUPER LUCK fights), "TokensGot" (Doom Tokens, or 0 and Infinity Gems),
-- "FireworksGot" (fireworks, or 0 and Infinity Gems),
-- "TicketsGot" (Arena Tickets; ArenaMenu shows it), "BossTicketsGot" (boss tickets; GuildMenu shows it),
-- "HeroPassGot" (its hero's id, or nil and Infinity Gems for one they have already),
-- "HeroPassSkipped" (the tier reached, or nil and Infinity Gems if there was none to skip),
-- "UpgradeGot" (pass id, how many they have now, Infinity Gems if they had them all already),
-- "GiftSent" (pass or offer id, name), "GiftReceived" (pass or offer id, from name, the offer's Infinity
-- Gems), "VipClaimed"
-- (gems, Infinity Gems), "VipLevel" (the level just reached), "VipLevelClaimed" (level, Infinity
-- Gems) and "Refused" (why).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local DoomTokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local NewYearConfig = require(ReplicatedStorage.Features.Events.NewYearConfig)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local HeroPassConfig = require(ReplicatedStorage.Features.HeroPass.HeroPassConfig)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RaidsRules = require(ReplicatedStorage.Features.Raids.RaidsRules)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ArenaClock = require(script.Parent.Parent.Arena.ArenaClock)
local DoomProgress = require(script.Parent.Parent.Events.DoomProgress)
local NewYearProgress = require(script.Parent.Parent.Events.NewYearProgress)
local GuildProgress = require(script.Parent.Parent.Guild.GuildProgress)
local HeroPassProgress = require(script.Parent.Parent.HeroPass.HeroPassProgress)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local OfferGrant = require(script.Parent.OfferGrant)
local ShopLog = require(script.Parent.ShopLog)
local VipSeasonService = require(script.Parent.VipSeasonService)
local VipPrivacy = require(script.Parent.Parent.Players.VipPrivacy)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type Pass = ShopConfig.Pass
type Pack = ShopConfig.Pack
type Offer = EventOffers.Offer

local ShopService = {}

-- Studio's test save can start without the account's own gamepasses (PlayerDataConfig.STUDIO_NO_PASSES).
local noPasses = RunService:IsStudio() and PlayerDataConfig.STUDIO_TEST_SAVE and PlayerDataConfig.STUDIO_NO_PASSES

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

local log = ShopLog.add

local function rememberReceipt(data: SaveData, purchaseId: string)
	table.insert(data.receipts, purchaseId)
	while #data.receipts > ShopConfig.RECEIPTS_KEPT do
		table.remove(data.receipts, 1)
	end
end

-- Turns the player's own gamepass on in the save. If the pass was on already from a copy they used, that copy comes
-- back sealed, so the money bought something. Returns whether it did.
local function gamePassOn(data: SaveData, passId: string): boolean
	local before = data.passes[passId]
	data.passes[passId] = "Bought"
	if before ~= "Gift" then
		return false
	end
	Progress.givePassItem(data, passId)
	return true
end

-- Whether the player really bought the gamepass: a free trial of one counts as owned for UserOwnsGamePassAsync, and
-- must never give an item. False if Roblox can't say.
local function boughtOnRoblox(player: Player, pass: Pass): boolean
	local ok, ownership = pcall(function(): any
		return (MarketplaceService :: any):GetPassOwnershipAsync(player, pass.gamePassId)
	end)
	return ok and typeof(ownership) == "table" and ownership.Owned == true
end

-- Brings the player's VIP up to date after their own save's passes or VIP XP changed: the gamepasses'
-- VIP XP and the "VipLevel" attribute (VipPrivacy), and the season. `before` is the level they had, to tell them of a
-- new one; `bought` is the pass they just bought.
local function vipChanged(player: Player, data: SaveData, before: number?, bought: string?)
	VipRules.syncPasses(data)
	VipSeasonService.sync(player, data, bought)
	local level = VipRules.level(data)
	VipPrivacy.update(player, data)
	if before and level > before then
		tell(player, "VipLevel", level)
	end
end

-- Whether paid random items are restricted for the player (PolicyService); true until known.
function ShopService.restricted(player: Player): boolean
	local value = restrictedFor[player]
	return value == nil or value == true
end

-- Whether PolicyService has answered for the player, so `restricted` is their region's and not only the safe guess.
function ShopService.policyKnown(player: Player): boolean
	return restrictedFor[player] ~= nil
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
-- server a "Bought" one Roblox says isn't owned any more is dropped (a refund). Used copies stay.
local function checkGamePasses(player: Player, data: SaveData)
	-- Resolve ownership before the offline payout and first battle. Run the independent
	-- lookups together and fall back to saved ownership if Roblox is slow or unavailable.
	local pending = 0
	local loading = true
	local deadline = os.clock() + 5
	if noPasses then
		warn(`[dev] {player.Name} starts without their gamepasses (PlayerDataConfig.STUDIO_NO_PASSES)`)
	end
	for _, passId in if noPasses then {} else ShopConfig.PASS_ORDER do
		local pass = ShopConfig.PASSES[passId]
		local previous = data.passes[passId]
		if pass.gamePassId == 0 then
			continue
		end
		if previous == "Gift" then
			-- On from a copy. Nothing waits for this: it only matters if they bought the gamepass as well since.
			task.spawn(function()
				if boughtOnRoblox(player, pass) and PlayerDataService.ownSave(player) == data then
					if data.passes[passId] == previous and gamePassOn(data, passId) then
						log(data, "PassBack", passId, 0, 0)
						tell(player, "PassOn", passId, true)
						vipChanged(player, data)
						PlayerDataService.changed(player)
					end
				end
			end)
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
	GemFlow.note(data, "Infinity Gems", gems, "Purchase")
	if first then
		table.insert(data.packsBought, pack.id)
	end
	log(data, "Pack", pack.id, gems, 0)
	tell(player, "Bought", pack.id, gems, first)
	return true
end

-- An event offer's receipt: all of it goes into the save.
local function grantOffer(player: Player, data: SaveData, offer: Offer): boolean
	local given = OfferGrant.give(data, offer)
	log(data, "Offer", offer.id, given.infinityGems, 0)
	tell(player, "OfferGot", offer.id, given)
	return true
end

-- The refill's receipt: its SUPER LUCK fights go on top of the day's.
local function grantLuck(player: Player, data: SaveData): boolean
	local fights = EventOffers.REFILL.fights
	RaidsRules.addLuck(data.raids, fights)
	log(data, "Luck", "SuperLuck", 0, 0)
	tell(player, "LuckGot", fights)
	return true
end

-- A Doom Token pack's receipt.
local function grantTokens(player: Player, data: SaveData, pack: DoomTokens.Pack): boolean
	local tokens, infinityGems = DoomProgress.bought(data, pack, workspace:GetServerTimeNow())
	log(data, "Tokens", pack.id, infinityGems, 0)
	tell(player, "TokensGot", tokens, infinityGems)
	return true
end

-- A firework pack's receipt (the New Year event).
local function grantFireworks(player: Player, data: SaveData, pack: NewYearConfig.Pack): boolean
	local fireworks, infinityGems = NewYearProgress.bought(data, pack, workspace:GetServerTimeNow())
	log(data, "Fireworks", pack.id, infinityGems, 0)
	tell(player, "FireworksGot", fireworks, infinityGems)
	return true
end

-- An Arena Ticket pack's receipt.
local function grantTickets(player: Player, data: SaveData, pack: ArenaConfig.TicketPack): boolean
	data.arenaTickets += pack.tickets
	log(data, "Tickets", pack.id, 0, 0)
	tell(player, "TicketsGot", pack.tickets)
	return true
end

-- A boss ticket pack's receipt: they wait in the save, also without a guild.
local function grantBossTickets(player: Player, data: SaveData, pack: GuildConfig.TicketPack): boolean
	data.guild.tickets += pack.tickets
	log(data, "BossTickets", pack.id, 0, 0)
	tell(player, "BossTicketsGot", pack.tickets)
	return true
end

-- ELITE of the guild pass (docs/GUILDS.md): for the season going on, or Infinity Gems for a player who has it.
local function grantElite(player: Player, data: SaveData): boolean
	GuildProgress.refresh(data, ArenaClock.now(), Progress.giveSkinItem)
	local gems = if GuildProgress.unlockElite(data) then 0 else GuildConfig.ELITE_REFUND
	data.infinityGems += gems
	GemFlow.note(data, "Infinity Gems", gems, "Purchase")
	log(data, "GuildElite", "GuildElite", gems, 0)
	tell(player, "EliteGot", gems)
	return true
end

-- The HERO PASS's receipt: it opens and its hero comes, or Infinity Gems for a player who has it.
local function grantHeroPass(player: Player, data: SaveData, pass: HeroPassConfig.Pass): boolean
	local new = HeroPassProgress.unlock(data, pass)
	local gems = if new then 0 else pass.price * ShopConfig.GIFT_REFUND_PER_ROBUX
	data.infinityGems += gems
	GemFlow.note(data, "Infinity Gems", gems, "Purchase")
	log(data, "HeroPass", pass.id, gems, 0)
	tell(player, "HeroPassGot", if new then pass.hero else nil, gems)
	return true
end

-- SKIP TIER's receipt: the next tier of the HERO PASS, or Infinity Gems if there's none left to skip.
local function grantHeroPassSkip(player: Player, data: SaveData): boolean
	local tier = HeroPassProgress.skip(data)
	local gems = if tier then 0 else HeroPassConfig.SKIP_PRICE * ShopConfig.GIFT_REFUND_PER_ROBUX
	data.infinityGems += gems
	GemFlow.note(data, "Infinity Gems", gems, "Purchase")
	log(data, "HeroPassSkip", data.heroPass.id, gems, 0)
	tell(player, "HeroPassSkipped", tier, gems)
	return true
end

-- A pass upgrade's receipt: one more, or Infinity Gems for a player who has them all.
local function grantUpgrade(player: Player, data: SaveData, passId: string): boolean
	local gems = 0
	if Passes.upgrades(data, passId) < ShopConfig.UPGRADES_MOST then
		data.passUpgrades[passId] = (data.passUpgrades[passId] or 0) + 1
	else
		gems = ShopConfig.UPGRADES[passId].price * ShopConfig.GIFT_REFUND_PER_ROBUX
		data.infinityGems += gems
		GemFlow.note(data, "Infinity Gems", gems, "Purchase")
	end
	log(data, "Upgrade", passId, gems, 0)
	tell(player, "UpgradeGot", passId, Passes.upgrades(data, passId), gems)
	return true
end

-- The receipt of a pass's product, or of an event offer's gift product (`offer`), on the buyer's side: a sealed copy for
-- who it was bought for (SaveData.giftTarget). Returns false to have Roblox try again later (the message couldn't be
-- stored).
local function grantGift(player: Player, data: SaveData, id: string, offer: Offer?, purchaseId: string): boolean
	local target = data.giftTarget
	local own = target.pass == id and target.userId == player.UserId
	if target.userId ~= 0 and target.pass == id and not own then
		local stored = PlayerDataService.message(target.userId, {
			kind = "Gift",
			pass = id,
			from = player.UserId,
			fromName = player.DisplayName,
			purchase = purchaseId,
		})
		if not stored then
			return false
		end
		log(data, "Gift", id, 0, target.userId)
		if data.giftTarget == target then
			pendingGift[player] = nil
			data.giftTarget = table.clone(NO_TARGET)
		end
		tell(player, "GiftSent", id, target.name)
		return true
	end
	-- The buyer's own, or a gift with nobody to go to.
	if own then
		pendingGift[player] = nil
		data.giftTarget = table.clone(NO_TARGET)
	end
	if offer then
		return grantOffer(player, data, offer)
	end
	Progress.givePassItem(data, id)
	log(data, "PassItem", id, 0, 0)
	tell(player, "PassGot", id)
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
		local offer, offerGift = EventOffers.product(receipt.ProductId)
		local refill = EventOffers.REFILL.productId ~= 0 and receipt.ProductId == EventOffers.REFILL.productId
		local tokenPack = DoomTokens.product(receipt.ProductId)
		local fireworkPack = NewYearConfig.product(receipt.ProductId)
		local ticketPack = ArenaRules.ticketProduct(receipt.ProductId)
		local bossPack = GuildRules.ticketProduct(receipt.ProductId)
		local upgraded = ShopConfig.upgradeOf(receipt.ProductId)
		local elite = GuildConfig.ELITE_PRODUCT ~= 0 and receipt.ProductId == GuildConfig.ELITE_PRODUCT
		local heroPass = HeroPassRules.ofProduct(receipt.ProductId)
		local passSkip = HeroPassConfig.SKIP_PRODUCT ~= 0 and receipt.ProductId == HeroPassConfig.SKIP_PRODUCT
		local known = slot
			or refill
			or upgraded
			or pack
			or giftPass
			or offer
			or tokenPack
			or fireworkPack
			or ticketPack
			or bossPack
			or elite
			or heroPass
			or passSkip
		if not known then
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
			if refill then
				return grantLuck(player, data)
			end
			if elite then
				return grantElite(player, data)
			end
			if heroPass then
				return grantHeroPass(player, data, heroPass)
			end
			if passSkip then
				return grantHeroPassSkip(player, data)
			end
			if tokenPack then
				return grantTokens(player, data, tokenPack)
			end
			if fireworkPack then
				return grantFireworks(player, data, fireworkPack)
			end
			if ticketPack then
				return grantTickets(player, data, ticketPack)
			end
			if bossPack then
				return grantBossTickets(player, data, bossPack)
			end
			if upgraded then
				return grantUpgrade(player, data, upgraded)
			end
			if pack then
				return grantPack(player, data, pack)
			end
			if offer and not offerGift then
				return grantOffer(player, data, offer)
			end
			return grantGift(player, data, if offer then offer.id else (giftPass :: Pass).id, offer, purchaseId)
		end)
		if not ok then
			warn(`[Shop] Receipt {purchaseId} for {player.UserId} failed: {granted}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not granted then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		rememberReceipt(data, purchaseId)
		-- The Robux it cost are VIP XP and season points (a gift's too, for the buyer).
		local robux = if slot
			then ShopConfig.AUCTION_SLOT_PRICE
			elseif refill then EventOffers.REFILL.price
			elseif elite then GuildConfig.ELITE_PRICE
			elseif heroPass then heroPass.price
			elseif passSkip then HeroPassConfig.SKIP_PRICE
			elseif tokenPack then tokenPack.price
			elseif fireworkPack then fireworkPack.price
			elseif ticketPack then ticketPack.price
			elseif bossPack then bossPack.price
			elseif upgraded then ShopConfig.UPGRADES[upgraded].price
			elseif pack then pack.price
			elseif offer then offer.price
			else (giftPass :: Pass).price
		VipRules.addRobux(data, robux)
		VipSeasonService.spent(player, data, robux)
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
	local offer = EventOffers.get(message.pass)
	local purchaseId = `gift:{tostring(message.purchase)}`
	if (pass == nil and offer == nil) or table.find(data.receipts, purchaseId) then
		processed()
		return
	end
	rememberReceipt(data, purchaseId)
	local vipBefore = VipRules.level(data)
	local from = if typeof(message.from) == "number" then message.from else 0
	local fromName = if typeof(message.fromName) == "string" then message.fromName else "A FRIEND"
	if offer then
		local gems = OfferGrant.give(data, offer).infinityGems
		log(data, if gems > 0 then "GiftInRefund" else "GiftIn", offer.id, gems, from)
		tell(player, "GiftReceived", offer.id, fromName, gems)
	elseif pass then
		Progress.givePassItem(data, pass.id)
		log(data, "GiftIn", pass.id, 0, from)
		tell(player, "GiftReceived", pass.id, fromName, 0)
	end
	vipChanged(player, data, vipBefore)
	PlayerDataService.changed(player)
	processed()
end

-- A gamepass bought on Roblox itself while the player is here (the game's own shop sells the product).
local function onGamePassPurchased(player: Player, gamePassId: number, purchased: boolean)
	if not purchased then
		return
	end
	local pass = ShopConfig.passByGamePass(gamePassId)
	local profile = PlayerDataService.profileOf(player)
	if pass == nil or profile == nil then
		return
	end
	local data = profile.Data
	if data.passes[pass.id] == "Gift" and not boughtOnRoblox(player, pass) then
		return
	end
	local vipBefore = VipRules.level(data)
	local new = data.passes[pass.id] ~= "Bought"
	local back = gamePassOn(data, pass.id)
	if new then
		log(data, "Pass", pass.id, 0, 0)
	end
	tell(player, "PassOn", pass.id, back)
	vipChanged(player, data, vipBefore, pass.id)
	PlayerDataService.changed(player)
end

-- Whether the player may buy `pass` for anyone (a paid random item isn't sold where restricted).
local function maySell(player: Player, pass: Pass): boolean
	return not (pass.randomItem and ShopService.restricted(player))
end

-- A receipt doesn't say who its product was bought for, so one purchase of a pass or a gift goes at a time: the target
-- stays in the save until the receipt or a cancel, and an interrupted prompt's for a short while on rejoin.
local GIFT_RECOVERY_SECONDS = 120
local function purchaseWaits(player: Player, data: SaveData): boolean
	local target = data.giftTarget
	return target.userId ~= 0
		and (pendingGift[player] == target or os.time() - (tonumber(target.time) or 0) < GIFT_RECOVERY_SECONDS)
end

-- Prompts `productId`, a pass's or an offer's gift, for `receiver` (the player themself for their own pass).
local function promptFor(player: Player, data: SaveData, id: string, receiver: Player, productId: number)
	local target = { pass = id, userId = receiver.UserId, name = receiver.DisplayName, time = os.time() }
	data.giftTarget = target
	pendingGift[player] = target
	local ok = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, productId)
	if not ok and data.giftTarget == target then
		pendingGift[player] = nil
		data.giftTarget = table.clone(NO_TARGET)
		refuse(player, "COULDN'T OPEN THE PURCHASE")
	end
end

local function buyPass(player: Player, passId: unknown)
	local pass = ShopConfig.pass(passId)
	local data = PlayerDataService.ownSave(player)
	if pass == nil or data == nil then
		return
	end
	if Passes.has(data, pass.id) then
		refuse(player, "YOU HAVE THIS PASS ALREADY")
	elseif pass.free then
		refuse(player, pass.blurb)
	elseif Passes.sealed(data, pass.id) > 0 then
		refuse(player, "IT'S IN YOUR BAG: USE IT THERE")
	elseif not maySell(player, pass) then
		refuse(player, "NOT AVAILABLE IN YOUR REGION")
	elseif pass.productId == 0 then
		refuse(player, "THIS PASS ISN'T ON SALE YET")
	elseif purchaseWaits(player, data) then
		refuse(player, "WAIT FOR YOUR PREVIOUS PURCHASE TO FINISH")
	else
		promptFor(player, data, pass.id, player, pass.productId)
	end
end

-- USE on a sealed pass in the BAG.
local function usePass(player: Player, passId: unknown)
	local pass = ShopConfig.pass(passId)
	local data = PlayerDataService.ownSave(player)
	if pass == nil or data == nil or PlayerDataService.get(player) ~= data then
		tell(player, "PassUseRefused", "ITEM NOT USED")
		return
	end
	-- 2x Recruit Luck is a paid random item: a traded copy doesn't get around Roblox's rule either.
	if not maySell(player, pass) then
		tell(player, "PassUseRefused", "NOT AVAILABLE IN YOUR REGION")
		return
	end
	local vipBefore = VipRules.level(data)
	if not Progress.usePassItem(data, pass.id) then
		tell(player, "PassUseRefused", "ITEM NOT USED")
		return
	end
	log(data, "PassUsed", pass.id, 0, 0)
	tell(player, "PassUsed", pass.id)
	vipChanged(player, data, vipBefore)
	PlayerDataService.changed(player)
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

-- An event offer for the player themself.
local function buyOffer(player: Player, offerId: unknown)
	local offer = EventOffers.get(offerId)
	local data = PlayerDataService.ownSave(player)
	if offer == nil or data == nil then
		return
	end
	local refusal = EventOffers.refusal(offer, nil, false)
	if refusal then
		refuse(player, refusal)
	else
		MarketplaceService:PromptProductPurchase(player, offer.productId)
	end
end

-- SUPER LUCK's refill, for the player themself.
local function buyLuck(player: Player)
	if PlayerDataService.ownSave(player) == nil then
		return
	end
	local refusal = EventOffers.refillRefusal(ShopService.restricted(player))
	if refusal then
		refuse(player, refusal)
	else
		MarketplaceService:PromptProductPurchase(player, EventOffers.REFILL.productId)
	end
end

-- Why the guilds' season sells nothing now.
local function guildClosed(): string
	return if GuildRules.clock(ArenaClock.now()).over then "THE SEASON HAS ENDED" else "THE SEASON OPENS SOON"
end

-- ELITE of the guild pass, for the player themself. It has nothing random in it, so everyone can buy it.
local function buyElite(player: Player)
	local data = PlayerDataService.ownSave(player)
	if data == nil then
		return
	elseif GuildConfig.ELITE_PRODUCT == 0 then
		refuse(player, "ELITE ISN'T ON SALE YET")
	elseif not GuildRules.clock(ArenaClock.now()).open then
		refuse(player, guildClosed())
	elseif data.guild.id == "" then
		refuse(player, "JOIN A GUILD FIRST")
	elseif data.guild.elite then
		refuse(player, "ELITE IS YOURS ALREADY")
	else
		MarketplaceService:PromptProductPurchase(player, GuildConfig.ELITE_PRODUCT)
	end
end

-- The HERO PASS, for the player themself. It has nothing random in it, so everyone can buy it.
local function buyHeroPass(player: Player)
	local data = PlayerDataService.ownSave(player)
	if data == nil then
		return
	end
	HeroPassProgress.refresh(data)
	local pass = HeroPassRules.current()
	if pass.product == 0 then
		refuse(player, "THE HERO PASS ISN'T ON SALE YET")
	elseif data.heroPass.owned then
		refuse(player, "THE HERO PASS IS YOURS ALREADY")
	else
		MarketplaceService:PromptProductPurchase(player, pass.product)
	end
end

-- SKIP TIER, for the player themself. What each tier gives is on the page, so it isn't a paid random item either.
local function buyHeroPassSkip(player: Player)
	local data = PlayerDataService.ownSave(player)
	if data == nil then
		return
	end
	HeroPassProgress.refresh(data)
	if HeroPassConfig.SKIP_PRODUCT == 0 then
		refuse(player, "TIER SKIPS AREN'T ON SALE YET")
	elseif not data.heroPass.owned then
		refuse(player, "GET THE HERO PASS FIRST")
	elseif HeroPassRules.skipTo(data.heroPass) == nil then
		refuse(player, "YOU REACHED EVERY TIER ALREADY")
	else
		MarketplaceService:PromptProductPurchase(player, HeroPassConfig.SKIP_PRODUCT)
	end
end

-- A Doom Token pack, for the player themself.
local function buyTokens(player: Player, packId: unknown)
	local pack = DoomTokens.pack(packId)
	if pack == nil or PlayerDataService.ownSave(player) == nil then
		return
	end
	if not DoomTokens.on() then
		refuse(player, DoomTokens.offReason())
	elseif pack.productId == 0 then
		refuse(player, "THIS PACK ISN'T ON SALE YET")
	else
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end
end

-- A firework pack, for the player themself. What a firework holds is random, so it isn't sold where paid random items
-- are restricted.
local function buyFireworks(player: Player, packId: unknown)
	local pack = NewYearConfig.pack(packId)
	if pack == nil or PlayerDataService.ownSave(player) == nil then
		return
	end
	local refusal = NewYearConfig.refusal(pack, ShopService.restricted(player))
	if refusal then
		refuse(player, refusal)
	else
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end
end

-- An Arena Ticket pack, for the player themself, once they can fight in the arena.
local function buyTickets(player: Player, packId: unknown)
	local pack = ArenaRules.ticketPack(packId)
	if pack == nil or PlayerDataService.ownSave(player) == nil then
		return
	end
	local open = ArenaRules.clock(workspace:GetServerTimeNow()).open
	if not open and player:GetAttribute("ArenaTester") ~= true then
		refuse(player, "THE ARENA OPENS SOON")
	elseif pack.productId == 0 then
		refuse(player, "THIS PACK ISN'T ON SALE YET")
	else
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end
end

-- A boss ticket pack, for the player themself, once they can fight the guild boss.
local function buyBossTickets(player: Player, packId: unknown)
	local pack = GuildRules.ticketPack(packId)
	local data = PlayerDataService.ownSave(player)
	if pack == nil or data == nil then
		return
	end
	local clock = GuildRules.clock(ArenaClock.now())
	if not clock.open and (clock.over or player:GetAttribute("GuildTester") ~= true) then
		refuse(player, guildClosed())
	elseif data.guild.id == "" then
		refuse(player, "JOIN A GUILD FIRST")
	elseif pack.productId == 0 then
		refuse(player, "THIS PACK ISN'T ON SALE YET")
	else
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end
end

-- One more upgrade of a pass the player has.
local function buyUpgrade(player: Player, passId: unknown)
	local pass = ShopConfig.pass(passId)
	local data = PlayerDataService.ownSave(player)
	local upgrade = if pass then ShopConfig.UPGRADES[pass.id] else nil
	if pass == nil or upgrade == nil or data == nil then
		return
	end
	if not Passes.has(data, pass.id) then
		refuse(player, `GET {pass.name} FIRST`)
	elseif Passes.upgrades(data, pass.id) >= ShopConfig.UPGRADES_MOST then
		refuse(player, `YOUR {pass.name} IS MAXED ALREADY`)
	elseif not maySell(player, pass) then
		refuse(player, "NOT AVAILABLE IN YOUR REGION")
	elseif upgrade.productId == 0 then
		refuse(player, "THIS UPGRADE ISN'T ON SALE YET")
	else
		MarketplaceService:PromptProductPurchase(player, upgrade.productId)
	end
end

local function onProductClosed(userId: number, productId: number, purchased: boolean)
	if purchased then
		return -- Only processReceipt can deliver or confirm a purchase.
	end
	local _, pass = ShopConfig.product(productId)
	local offer, offerGift = EventOffers.product(productId)
	local id = if pass then pass.id elseif offer and offerGift then offer.id else nil
	local player = Players:GetPlayerByUserId(userId)
	local data = if player then PlayerDataService.ownSave(player) else nil
	if player and data and id and data.giftTarget.pass == id then
		pendingGift[player] = nil
		data.giftTarget = table.clone(NO_TARGET)
	end
end

-- `id`: a pass's, or an event offer's.
local function gift(player: Player, id: unknown, userId: unknown)
	local pass = ShopConfig.pass(id)
	local offer = EventOffers.get(id)
	local data = PlayerDataService.ownSave(player)
	if (pass == nil and offer == nil) or data == nil or typeof(userId) ~= "number" then
		return
	end
	local receiver = Players:GetPlayerByUserId(userId)
	local receiverSave = if receiver then PlayerDataService.ownSave(receiver) else nil
	local productId = if offer then offer.giftProductId else (pass :: Pass).productId
	local offerRefusal = if offer then EventOffers.refusal(offer, nil, true) else nil
	if receiver == nil or receiverSave == nil then
		refuse(player, "THAT PLAYER ISN'T HERE ANY MORE")
	elseif receiver == player then
		refuse(player, "PICK SOMEONE ELSE TO GIFT IT TO")
	elseif pass and pass.free then
		refuse(player, pass.blurb)
	elseif offerRefusal then
		refuse(player, offerRefusal)
	elseif pass and (Passes.has(receiverSave, pass.id) or Passes.sealed(receiverSave, pass.id) > 0) then
		refuse(player, `{string.upper(receiver.DisplayName)} HAS THIS PASS ALREADY`)
	elseif pass and (not maySell(player, pass) or not maySell(receiver, pass)) then
		refuse(player, "NOT AVAILABLE IN YOUR REGION")
	elseif productId == 0 then
		refuse(player, "GIFTS OF THIS PASS AREN'T ON SALE YET")
	elseif purchaseWaits(player, data) then
		refuse(player, "WAIT FOR YOUR PREVIOUS PURCHASE TO FINISH")
	else
		promptFor(player, data, if offer then offer.id else (pass :: Pass).id, receiver, productId)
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
		GemFlow.note(data, "Gems", perks.dailyGems, "VIP")
		GemFlow.note(data, "Infinity Gems", perks.dailyInfinity, "VIP")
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
	GemFlow.note(data, "Infinity Gems", gems, "VIP")
	log(data, "VipLevel", tostring(level), gems, 0)
	PlayerDataService.changed(player)
	tell(player, "VipLevelClaimed", level, gems)
end

-- Studio only (AdminService): counts `robux` as if a product at that price had been bought.
function ShopService.testSpend(player: Player, robux: number): (boolean, string)
	local data = PlayerDataService.ownSave(player)
	if data == nil or not RunService:IsStudio() then
		return false, "ONLY IN STUDIO"
	end
	local before = VipRules.level(data)
	VipRules.addRobux(data, robux)
	VipSeasonService.spent(player, data, robux)
	vipChanged(player, data, before)
	PlayerDataService.changed(player)
	return true, `R$ {robux} COUNTED`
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
		elseif action == "UsePass" then
			usePass(player, value)
		elseif action == "BuyOffer" then
			buyOffer(player, value)
		elseif action == "BuyLuck" then
			buyLuck(player)
		elseif action == "BuyTokens" then
			buyTokens(player, value)
		elseif action == "BuyFireworks" then
			buyFireworks(player, value)
		elseif action == "BuyTickets" then
			buyTickets(player, value)
		elseif action == "BuyBossTickets" then
			buyBossTickets(player, value)
		elseif action == "BuyElite" then
			buyElite(player)
		elseif action == "BuyHeroPass" then
			buyHeroPass(player)
		elseif action == "BuyHeroPassSkip" then
			buyHeroPassSkip(player)
		elseif action == "BuyUpgrade" then
			buyUpgrade(player, value)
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
