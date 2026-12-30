--!strict
-- The enemies somebody has picked out, until they fall. Red Centuri's Spoiler Alert puts a crosshair on the one that
-- falls next ("Spoiler"), and he's pleased when it does ("SpoilerRight"). The ground burns under the one that asked
-- Red Angry Hero about the mustache ("Grudge"). "MarkOver": never mind.

local FX = require(script.Parent.FighterScene)

local PickedOut = {}

type Picked = { source: number, spot: FX.Spot, name: string }
local picked: { [Frame]: { Picked } } = setmetatable({}, { __mode = "k" }) :: any

local ORANGE = Color3.fromRGB(255, 176, 74)
-- The marks go round the enemy, not on it, so they show on any color: the crosshair by its height, the burning
-- ground by its width, and no bigger than this on a boss (screens).
local CROSSHAIR, CROSSHAIR_MOST = 1.45, 0.42
local LAVA, LAVA_MOST = 1.75, 0.36

local function forget(layer: Frame, seconds: number?, source: number?)
	local list = picked[layer] or {}
	for i = #list, 1, -1 do
		if source == nil or list[i].source == source then
			FX.unpin(list[i].spot, list[i].name, seconds)
			table.remove(list, i)
		end
	end
end

function PickedOut.update(layer: Frame, _ground: Frame, context: FX.Later)
	local p = context.pieces
	local spot = context.spots[1]
	forget(layer, 0.2, context.source)
	if context.stage == "MarkOver" or spot == nil then
		return
	end
	local h = FX.holder(layer, "PickedOut", 1.4)
	if context.stage == "SpoilerRight" then
		-- Told you.
		local at = if context.origin then context.origin.center else spot.center
		FX.pop(h, "Broken", p.broken, at, 0, { from = 0.5, to = 1, time = 0.4, zIndex = 7 })
		local head = FX.on(context.hero, Vector2.new(0, 1.32))
		FX.say(h, "CALLED IT!", head, 0.07, ORANGE, 0.05, 0.8)
		return
	end
	local name = `Picked{context.source}`
	local art: ImageLabel?
	if context.stage == "Spoiler" then
		local ring = p.lock or p.clock
		FX.pop(h, "Aim", p.reticle or p.clock, spot.center, 0, { from = 2.2, to = 0.75, time = 0.3, zIndex = 7 })
		local tall = math.min(spot.height * CROSSHAIR, CROSSHAIR_MOST)
		art = if ring then FX.pin(spot, name, ring, tall / ring.size.Y.Scale, Vector2.new(0, 0.5), 5) else nil
		if art then
			FX.grow(art, 2, 1, 0.24)
			FX.sway(art, 0.6, { Rotation = 45, ImageTransparency = 0.25 })
		end
	else
		-- He heard that.
		local head = FX.on(context.hero, Vector2.new(0, 1.32))
		FX.say(h, "WHAT DID YOU SAY?!", head, 0.07, ORANGE, 0, 1)
		FX.pop(h, "Steam", p.flare or p.jet, head + UDim2.fromScale(0, 0.05), 0, { from = 0.2, to = 0.4, time = 0.4 })
		FX.pop(h, "You", p.pow or p.star, spot.center, 0.12, { from = 1.4, to = 0.5, time = 0.3, zIndex = 7 })
		local lava = p.lava
		local wide = math.min(spot.width * LAVA, LAVA_MOST)
		art = if lava then FX.pin(spot, name, lava, wide / lava.size.X.Scale, Vector2.new(0, 0.02), 0) else nil
		if art then
			art.Size = UDim2.fromScale(art.Size.X.Scale, art.Size.Y.Scale * 0.7)
			FX.grow(art, 0.2, 1, 0.2, Enum.EasingStyle.Back)
			FX.sway(art, 0.3, { ImageTransparency = 0.3 })
		end
	end
	if art then
		picked[layer] = picked[layer] or {}
		table.insert(picked[layer], { source = context.source, spot = spot, name = name })
	end
end

-- The marked one fell.
function PickedOut.fallen(root: Frame)
	for _, list in picked do
		for i = #list, 1, -1 do
			if list[i].spot.root == root then
				FX.unpin(list[i].spot, list[i].name)
				table.remove(list, i)
			end
		end
	end
end

function PickedOut.release(layer: Frame, source: number?)
	forget(layer, 0.2, source)
end

function PickedOut.clear(layer: Frame)
	forget(layer)
end

return PickedOut
