--!strict
-- The HERO PASS and the GUILD PASS on their cards in the shop (docs/HERO_PASS.md, docs/GUILDS.md): the pass's own room behind
-- its badge, dark at the bottom, where the words are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local at = UDim2.fromScale

-- How high ELITE's skin stands on the GUILD PASS's badge.
local HIGH = 0.9

local PassLook = {}

-- The room `image` over the whole of `parent`, whose corners are rounded by `corner` pixels, under everything from `z` on.
function PassLook.backdrop(parent: GuiObject, image: string, corner: number, z: number)
	local hall = SuperheroTheme.icon("Hall", image, at(0, 0), at(1, 1), parent, false)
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

-- The HERO PASS's badge in the middle of `size` around `position`.
function PassLook.heroBadge(parent: GuiObject, position: UDim2, size: UDim2, z: number)
	local badge = SuperheroTheme.icon("Badge", UiIcons.HeroPass.Badge, position, size, parent)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.ZIndex = z
end

-- The GUILD PASS's in the same place: ELITE's skin in its light, with the medal of VALOR. The function it returns shows a
-- season's skin, `grow` as in GuildConfig.SEASONS.
function PassLook.guildBadge(
	parent: GuiObject,
	position: UDim2,
	size: UDim2,
	z: number
): (image: string, grow: number?) -> ()
	local case = Instance.new("Frame")
	case.Name = "Badge"
	case.BackgroundTransparency = 1
	case.AnchorPoint = Vector2.new(0.5, 0.5)
	case.Position = position
	case.Size = size
	case.ClipsDescendants = true
	case.ZIndex = z
	case.Parent = parent
	local light = SuperheroTheme.icon("Light", UiIcons.Guild.Spot, at(0.5, 0.5), at(1, 1.2), case, false)
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.ImageColor3 = SuperheroTheme.COLORS.PurpleLight
	light.ImageTransparency = 0.45
	light.ZIndex = z
	local skin = SuperheroTheme.icon("Skin", "", at(0.5, 1), at(4, 1), case, false)
	skin.AnchorPoint = Vector2.new(0.5, 1)
	skin.ZIndex = z + 1
	local medal = SuperheroTheme.icon("Valor", UiIcons.Guild.Valor, at(0.98, 0.98), at(0.3, 0.42), case)
	medal.AnchorPoint = Vector2.new(1, 1)
	medal.ZIndex = z + 2
	return function(image: string, grow: number?)
		skin.Image = image
		skin.Size = at(4, HIGH * (grow or 1))
	end
end

return PassLook
