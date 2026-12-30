--!strict
-- The HERO PASS on its card in the shop (docs/HERO_PASS.md): its own hall behind the badge, dark at the bottom, where the
-- words are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local at = UDim2.fromScale

local HeroPassLook = {}

-- Over the whole of `parent`, whose corners are rounded by `corner` pixels, under everything from `z` on.
function HeroPassLook.backdrop(parent: GuiObject, corner: number, z: number)
	local hall = SuperheroTheme.icon("Hall", UiIcons.HeroPass.Hall, at(0, 0), at(1, 1), parent, false)
	hall.ScaleType = Enum.ScaleType.Crop
	hall.ZIndex = z - 2
	SuperheroTheme.corner(hall, corner)
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.BackgroundColor3 = Color3.fromRGB(16, 10, 34)
	shade.BorderSizePixel = 0
	shade.Size = at(1, 1)
	shade.ZIndex = z - 1
	shade.Parent = parent
	SuperheroTheme.corner(shade, corner)
	local fall = Instance.new("UIGradient")
	fall.Rotation = 90
	fall.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(0.4, 0.6),
		NumberSequenceKeypoint.new(0.62, 0.12),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	fall.Parent = shade
end

-- The badge in the middle of `size` around `position`.
function HeroPassLook.badge(parent: GuiObject, position: UDim2, size: UDim2, z: number)
	local badge = SuperheroTheme.icon("Badge", UiIcons.HeroPass.Badge, position, size, parent)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.ZIndex = z
end

return HeroPassLook
