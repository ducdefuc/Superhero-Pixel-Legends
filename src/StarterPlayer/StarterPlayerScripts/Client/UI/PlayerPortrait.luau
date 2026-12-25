--!strict
-- A player's picture: their hero in a VIP level's metal border, with a VIP level's crown on its
-- corner. Without VIP it's the same plain grey for everyone. The player card (PlayerCard) and the
-- window where you pick yours (HeroIconPicker) both use it, so what you pick is what others see.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipConfig = require(ReplicatedStorage.Features.Shop.VipConfig)
local MenuKit = require(script.Parent.MenuKit)
local SuperheroTheme = require(script.Parent.SuperheroTheme)
local VipCrown = require(script.Parent.VipCrown)

type CardIcon = PlayerDataTypes.CardIcon

local COLORS = SuperheroTheme.COLORS

-- The picture of a player without VIP: the same grey for everyone.
local PLAIN_BACK = Color3.fromRGB(62, 64, 72)
local PLAIN_EDGE = Color3.fromRGB(128, 130, 138)
-- How far a bordered picture sits inside its box.
local INSET = 0.05

export type PlayerPortrait = {
	root: Frame,
	-- Shows a hero (nil for none) in VIP level `border`'s metal with level `crown`'s crown; 0 for none.
	show: (icon: CardIcon?, border: number, crown: number) -> (),
}

local PlayerPortrait = {}

-- Puts a hero's head in `picture`, in the form the player has it in.
function PlayerPortrait.showHero(picture: ImageLabel, hero: CardIcon?)
	local art = if hero then HeroArt.of(hero.heroId, hero.ascended, hero.skin) else nil
	picture.Image = if art then art.icon.image else ""
end

-- A VIP level's metal: its light color, turning to a bright version of its deep one at the bottom
-- right.
local function metal(vip: VipConfig.Level): ColorSequence
	local hue, saturation = vip.deep:ToHSV()
	local far = vip.light:Lerp(Color3.fromHSV(hue, saturation, 0.92), 0.85)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, vip.light),
		ColorSequenceKeypoint.new(0.55, vip.light),
		ColorSequenceKeypoint.new(0.85, far),
		ColorSequenceKeypoint.new(1, far),
	})
end

-- A square picture that fits in `size`. `thickness` scales the metal border.
function PlayerPortrait.create(position: UDim2, size: UDim2, parent: Instance, thickness: number): PlayerPortrait
	local root = MenuKit.frame("Portrait", PLAIN_BACK, position, size, parent)
	root.ZIndex = 6
	local edge = SuperheroTheme.stroke(root, PLAIN_EDGE, 2)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = root

	local picture = MenuKit.portrait("Picture", UDim2.new(), UDim2.fromScale(1, 1), root, true)
	picture.ZIndex = 7
	local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Silver, 8, thickness)
	local colors = Instance.new("UIGradient")
	colors.Rotation = 45
	colors.Parent = trim
	local crownLabel = VipCrown.create(1, UDim2.fromScale(0.03, 0.13), UDim2.fromScale(0.44, 0.36), root, 12)

	local function show(icon: CardIcon?, border: number, crown: number)
		PlayerPortrait.showHero(picture, icon)
		local vip = VipConfig.LEVELS[border]
		local inset = if vip then INSET else 0
		picture.Position = UDim2.fromScale(inset, inset)
		picture.Size = UDim2.fromScale(1 - inset * 2, 1 - inset * 2)
		root.BackgroundColor3 = if vip then MenuKit.TILE_COLOR else PLAIN_BACK
		edge.Color = if vip then COLORS.Ink else PLAIN_EDGE
		trim.Visible = vip ~= nil
		if vip then
			colors.Color = metal(vip)
		end
		crownLabel.Visible = crown > 0
		if crown > 0 then
			VipCrown.show(crownLabel, crown)
		end
	end

	return { root = root, show = show }
end

return PlayerPortrait
