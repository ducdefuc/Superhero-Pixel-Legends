--!strict
-- The World Boss screens share the arcade theme and BAG art.
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local Gear = require(game:GetService("ReplicatedStorage").Features.Gear.GearDefinitions)
local C = Theme.COLORS
local scale = UDim2.fromScale

local UI = {}

function UI.box(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	edge: Color3?,
	fill: Color3?
): Frame
	local frame = Kit.frame(name, fill or C.Inset, scale(x, y), scale(w, h), parent)
	frame.ZIndex = 5
	Theme.corner(frame, 4)
	if edge then
		Theme.stroke(frame, edge, 1.5)
	end
	return frame
end

function UI.text(
	parent: Instance,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3?,
	align: Enum.TextXAlignment?
): TextLabel
	return Theme.text(
		name,
		value,
		color or C.White,
		scale(x, y),
		scale(w, h),
		parent,
		{ align = align, strokeThickness = 1.25, zIndex = 7 }
	)
end

function UI.image(parent: Instance, name: string, asset: string, x: number, y: number, w: number, h: number): ImageLabel
	local icon = Theme.icon(name, asset, scale(x, y), scale(w, h), parent, false)
	icon.ZIndex = 6
	return icon
end

function UI.gear(parent: Instance, id: string, x: number, y: number, w: number, h: number): Frame
	local rarity = Gear[id].rarity
	local tile = UI.box(parent, id, x, y, w, h, nil, C.White)
	Theme.rarityStroke(Theme.stroke(tile, C.White, 1.8), rarity)
	Theme.styleRarityPlate(Theme.gradient(tile, C.PlateTop, C.PlateBottom), rarity)
	local icon = UI.image(tile, "Art", "", 0.05, 0.05, 0.9, 0.9)
	Kit.showGear(icon, id)
	return tile
end

function UI.button(
	parent: Instance,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	palette: Theme.ButtonPalette
)
	return Theme.arcadeButton({
		name = name,
		text = value,
		position = scale(x, y),
		size = scale(w, h),
		parent = parent,
		palette = palette,
		zIndex = 8,
	})
end

function UI.list(parent: Instance, name: string, x: number, y: number, w: number, h: number): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = scale(x, y)
	list.Size = scale(w, h)
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = C.SteelLight
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = scale(0, 0)
	list.ZIndex = 6
	list.Parent = parent
	return list
end

function UI.show(modal: Theme.Modal)
	modal.shade.Visible = true
	modal.panelScale.Scale = 0.93
	game:GetService("TweenService")
		:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 })
		:Play()
end
return UI
