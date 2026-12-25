--!strict
-- The faint pink light around what opens the shop on the battle screen: the SHOP tile, and the + by the Infinity
-- Gems. Add it once, then `step` it each frame so it breathes. It's meant to stay fainter than the lights of
-- LIMITED EVENT! and FREE HERO.

local SuperheroTheme = require(script.Parent.SuperheroTheme)

local COLOR, LAYERS = Color3.fromRGB(255, 120, 214), 4
-- How strong it is on average, how far that moves, and how fast.
local LIGHT, SWING, SPEED = 0.20, 0.14, 2.2

local ShopGlow = {}

-- Each layer stands out `spread` more of the button's size than the one inside it.
function ShopGlow.add(button: GuiObject, spread: number): { Frame }
	local layers: { Frame } = {}
	for layer = 1, LAYERS do
		local light = Instance.new("Frame")
		light.Name = `Glow{layer}`
		light.AnchorPoint = Vector2.new(0.5, 0.5)
		light.Position = UDim2.fromScale(0.5, 0.5)
		light.Size = UDim2.fromScale(1 + layer * spread, 1 + layer * spread)
		light.BackgroundColor3 = COLOR
		light.BorderSizePixel = 0
		light.ZIndex = 0
		light.Parent = button
		SuperheroTheme.corner(light, 3 + layer * 3)
		table.insert(layers, light)
	end
	return layers
end

function ShopGlow.step(layers: { Frame }, now: number)
	local light = LIGHT + SWING * math.sin(now * SPEED)
	for layer, frame in layers do
		frame.BackgroundTransparency = 1 - light * (1 - (layer - 1) / LAYERS)
	end
end

return ShopGlow
