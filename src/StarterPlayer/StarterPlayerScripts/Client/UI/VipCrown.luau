--!strict
-- A VIP level's crown (tools/ui/make_vip_crowns.py): one picture out of the sheet with all 15, for
-- the shop's VIP tab, PLAYERS and the player card. A VIP season's crown or a champion's goes in the same place
-- (SeasonLook).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SeasonLook = require(script.Parent.SeasonLook)
local SuperheroTheme = require(script.Parent.SuperheroTheme)

local SHEET = UiIcons.VipCrowns

local VipCrown = {}

-- Width over height, for a layout that has to leave room for one.
VipCrown.ASPECT = SHEET.cell.X / SHEET.cell.Y

-- Shows level `level`'s crown in `label`, or the season's look with that number.
function VipCrown.show(label: ImageLabel, level: number)
	if SeasonLook.show(label, level) then
		return
	end
	SeasonLook.clear(label)
	local index = math.max(level, 1) - 1
	label.Image = SHEET.image
	label.ImageRectSize = SHEET.cell
	label.ImageRectOffset =
		Vector2.new(index % SHEET.columns * SHEET.cell.X, math.floor(index / SHEET.columns) * SHEET.cell.Y)
end

-- A crown that fits in `size` around `position` (its middle).
function VipCrown.create(level: number, position: UDim2, size: UDim2, parent: Instance, zIndex: number): ImageLabel
	local label = SuperheroTheme.icon("Crown", "", position, size, parent, false)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.ZIndex = zIndex
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = VipCrown.ASPECT
	aspect.Parent = label
	VipCrown.show(label, level)
	return label
end

return VipCrown
