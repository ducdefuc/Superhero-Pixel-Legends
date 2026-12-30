--!strict
-- Abom's passive, Misery Loves Company: when he's hurt, everybody's hurt. A green wave goes from him through the line.

local FX = require(script.Parent.FighterScene)

local MiseryLovesCompany = {}

-- A lot of them hit him at once: not more than one wave in this time.
local AGAIN = 0.35
local FEET = Vector2.new(0.5, 1)

local last: { [Frame]: { [number]: number } } = setmetatable({}, { __mode = "k" }) :: any

function MiseryLovesCompany.update(layer: Frame, ground: Frame, context: FX.Later)
	local times = last[layer] or {}
	last[layer] = times
	local now = os.clock()
	if now - (times[context.source] or 0) < AGAIN then
		return
	end
	times[context.source] = now
	local p = context.pieces
	local g = FX.holder(ground, "Misery", 0.7)
	local line = context.line()
	FX.pop(g, "Ouch", p.ring, context.hero.feet, 0, { from = 0.2, to = 0.6, time = 0.3 })
	for i, spot in line do
		FX.pop(g, "Too", p.surge, spot.feet + UDim2.fromScale(0, 0.012), 0.05 + 0.02 * i, {
			from = 0.15,
			to = 0.36,
			time = 0.32,
			anchor = FEET,
		})
	end
end

return MiseryLovesCompany
