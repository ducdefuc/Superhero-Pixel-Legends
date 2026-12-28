--!strict
-- Puts a paid event offer (EventOffers) into a save: its skin or hero and its currencies, all in one go. Both go
-- into the BAG sealed, however many the player has.
local Features = game:GetService("ReplicatedStorage").Features
local EventOffers = require(Features.Shop.EventOffers)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(Features.Skins.SkinDefinitions)
local SummonConfig = require(Features.Summon.SummonConfig)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local Summoning = require(script.Parent.Parent.Summon.Summoning)

type Offer = EventOffers.Offer

-- How much of each currency the save got, on top of the skin or the hero.
export type Given = {
	infinityGems: number,
	gems: number,
	ore: number,
	emblemTokens: number,
}

local OfferGrant = {}

function OfferGrant.give(data: PlayerDataTypes.SaveData, offer: Offer): Given
	if offer.hero then
		local hero = HeroDefinitions[offer.hero]
		assert(hero and SummonConfig.isHeroItem(hero.rarity), "the offer's hero can't be a BAG item")
		Summoning.giveSealed(data, offer.hero)
	else
		assert(offer.skin and SkinDefinitions[offer.skin], "the offer's skin isn't in the game")
		Progress.giveSkinItem(data, offer.skin)
	end
	data.infinityGems += offer.infinityGems
	data.gems += offer.gems
	data.ore += offer.ore
	data.emblemTokens += offer.emblemTokens
	return {
		infinityGems = offer.infinityGems,
		gems = offer.gems,
		ore = offer.ore,
		emblemTokens = offer.emblemTokens,
	}
end

return OfferGrant
