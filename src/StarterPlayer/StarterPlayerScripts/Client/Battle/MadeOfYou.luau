--!strict
-- Absorbing Guy's passive: a bit of whatever he attacks comes off and he's made of that now ("MadeOf").

local FX = require(script.Parent.FighterScene)

local MadeOfYou = {}

function MadeOfYou.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "MadeOfYou", 0.9)
	local chip = p.rock or p.bits
	for i = 1, 3 do
		local from = FX.on(spot, Vector2.new(-0.2, 0.2 + 0.2 * i))
		local to = FX.on(context.hero, Vector2.new(0.15, 0.25 + 0.16 * i))
		FX.arc(h, "Chip", chip, from, to, 0.05 + 0.02 * i, 0.34, 0.18 + 0.05 * i, -200)
	end
	FX.pop(h, "Now", p.star or p.sprout, context.hero.center, 0.5, { from = 0.2, to = 0.7, time = 0.26, zIndex = 5 })
end

return MadeOfYou
