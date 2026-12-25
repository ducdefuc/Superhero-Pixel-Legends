--!strict
-- Puts a paid event offer (EventOffers) into a save: its skin or hero and its currencies, all in one go. What
-- the player has already isn't lost: a skin becomes Infinity Gems, as a doubled pass gift does, and a hero a
-- grade, or their price in Infinity Gems at the top grade.
local Features = game:GetService("ReplicatedStorage").Features
local EventOffers = require(Features.Shop.EventOffers)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local ShopConfig = require(Features.Shop.ShopConfig)
local SkinDefinitions = require(Features.Skins.SkinDefinitions)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local Summoning = require(script.Parent.Parent.Summon.Summoning)

type Offer = EventOffers.Offer

-- What the save got: whether the skin or hero was new, the grade a hero they had reached instead (0 if it
-- gave none), and how much of each currency.
export type Given = {
	new: boolean,
	grade: number,
	infinityGems: number,
	gems: number,
	ore: number,
	emblemTokens: number,
}

local OfferGrant = {}

-- What a skin is worth to someone who has it: its own offer's price in Infinity Gems.
local function skinRefund(skinId: string): number
	local offer = EventOffers.ofSkin(skinId)
	return if offer then offer.price * ShopConfig.GIFT_REFUND_PER_ROBUX else 0
end

function OfferGrant.give(data: PlayerDataTypes.SaveData, offer: Offer): Given
	local new, grade, refund = false, 0, 0
	if offer.hero then
		assert(HeroDefinitions[offer.hero], "the offer's hero isn't in the game")
		local result = Summoning.giveBought(data, offer.hero)
		new = result.outcome == "New"
		if result.outcome == "Grade" then
			grade = result.grade
		elseif result.outcome == "Maxed" then
			refund = offer.price * ShopConfig.GIFT_REFUND_PER_ROBUX
		end
	else
		assert(offer.skin and SkinDefinitions[offer.skin], "the offer's skin isn't in the game")
		new = Progress.giveSkin(data, offer.skin)
		refund = if new then 0 else skinRefund(offer.skin)
	end
	local infinityGems = offer.infinityGems + refund
	data.infinityGems += infinityGems
	data.gems += offer.gems
	data.ore += offer.ore
	data.emblemTokens += offer.emblemTokens
	return {
		new = new,
		grade = grade,
		infinityGems = infinityGems,
		gems = offer.gems,
		ore = offer.ore,
		emblemTokens = offer.emblemTokens,
	}
end

return OfferGrant
