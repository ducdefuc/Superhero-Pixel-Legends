--!strict
-- The faint pink light on the battle screen around the SHOP tile, and behind the Infinity Gem at the top right.
-- Add it once, then `step` it each frame so it breathes. It's meant to stay fainter than the lights of LIMITED
-- EVENT! and FREE HERO.

local SuperheroTheme = require(script.Parent.SuperheroTheme)

local COLOR = Color3.fromRGB(255, 120, 214)
-- Circles need more layers than a box for the light to look soft.
local BOX_LAYERS, ROUND_LAYERS = 4, 8
-- How strong it is on average, how far that moves, and how fast.
local LIGHT, SWING, SPEED = 0.20, 0.14, 2.2

local ShopGlow = {}

-- Each layer stands out `spread` more of `target`'s size than the one inside it. `round` makes them circles, for
-- a picture with no box around it.
function ShopGlow.add(target: GuiObject, spread: number, round: boolean?): { Frame }
	local layers: { Frame } = {}
	for layer = 1, if round then ROUND_LAYERS else BOX_LAYERS do
		local light = Instance.new("Frame")
		light.Name = `Glow{layer}`
		light.AnchorPoint = Vector2.new(0.5, 0.5)
		light.Position = UDim2.fromScale(0.5, 0.5)
		light.Size = UDim2.fromScale(1 + layer * spread, 1 + layer * spread)
		light.BackgroundColor3 = COLOR
		light.BorderSizePixel = 0
		light.ZIndex = 0
		light.Parent = target
		SuperheroTheme.corner(light, if round then 999 else 3 + layer * 3)
		table.insert(layers, light)
	end
	return layers
end

function ShopGlow.step(layers: { Frame }, now: number)
	-- The layers lie on top of each other, so the more there are, the less each one has.
	local light = (LIGHT + SWING * math.sin(now * SPEED)) * BOX_LAYERS / #layers
	for layer, frame in layers do
		frame.BackgroundTransparency = 1 - light * (1 - (layer - 1) / #layers)
	end
end

return ShopGlow
