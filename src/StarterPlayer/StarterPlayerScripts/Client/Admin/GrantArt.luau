--!strict
-- The picture and color of something in the admin panel's catalog (GrantCatalog), for the panel's tiles (GivePage) and the
-- player's window about a gift (GiftWindow).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GrantCatalog = require(ReplicatedStorage.Features.Admin.GrantCatalog)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local GrantArt = {}

function GrantArt.show(
	parent: Instance,
	entry: GrantCatalog.Entry,
	position: UDim2,
	size: UDim2,
	zIndex: number
): ImageLabel
	local image = MenuKit.portrait("Picture", position, size, parent, false)
	image.ZIndex = zIndex
	local pet = if entry.kind == "Pet" then SpriteSheets.pets[entry.id] else nil
	if entry.kind == "Gear" then
		MenuKit.showGear(image, entry.id)
	elseif entry.kind == "Hero" then
		MenuKit.showArt(image, entry.id, true, true)
	elseif entry.skin then
		MenuKit.showArt(image, SkinDefinitions[entry.skin].hero, true, true, entry.skin)
	elseif entry.hero then
		MenuKit.showArt(image, entry.hero, true, true)
	elseif pet then
		image.Image = pet.portrait.image
	else
		image.Image = entry.icon or ""
	end
	return image
end

function GrantArt.look(entry: GrantCatalog.Entry): string?
	return if entry.kind == "Hero" then HeroDefinitions[entry.id].look else entry.rarity
end

function GrantArt.color(entry: GrantCatalog.Entry): Color3
	local skin = if entry.skin then SkinDefinitions[entry.skin] else nil
	return if skin
		then skin.color
		else MenuKit.RARITY_COLORS[GrantArt.look(entry) or ""] or SuperheroTheme.COLORS.GoldLight
end

return GrantArt
