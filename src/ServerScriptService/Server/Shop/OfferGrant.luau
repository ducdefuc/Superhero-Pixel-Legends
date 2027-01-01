--!strict
-- Puts a paid event offer (EventOffers) into a save: its skin, its hero and its currencies, all in one go. Both go
-- into the BAG sealed, however many the player has.
local Features = game:GetService("ReplicatedStorage").Features
local EventOffers = require(Features.Shop.EventOffers)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(Features.Skins.SkinDefinitions)
local SummonConfig = require(Features.Summon.SummonConfig)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local Summoning = require(script.Parent.Parent.Summon.Summoning)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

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
	-- (Checked first, so that a wrong offer gives nothing rather than half of it.)
	local hero = if offer.hero then HeroDefinitions[offer.hero] else nil
	assert(offer.hero or offer.skin, "the offer has neither a hero nor a skin")
	assert(offer.hero == nil or (hero and SummonConfig.isHeroItem(hero.rarity)), "the offer's hero can't be a BAG item")
	assert(offer.skin == nil or SkinDefinitions[offer.skin], "the offer's skin isn't in the game")
	if offer.hero then
		Summoning.giveSealed(data, offer.hero)
	end
	if offer.skin then
		Progress.giveSkinItem(data, offer.skin)
	end
	data.infinityGems += offer.infinityGems
	data.gems += offer.gems
	GemFlow.note(data, "Infinity Gems", offer.infinityGems, "Purchase")
	GemFlow.note(data, "Gems", offer.gems, "Purchase")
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
