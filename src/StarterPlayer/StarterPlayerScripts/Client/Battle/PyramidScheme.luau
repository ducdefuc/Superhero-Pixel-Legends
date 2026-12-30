--!strict
-- Rama Tit's passive: a coin from every other hero, into the pocket of the one closest to its ultimate
-- ("Payday").

local FX = require(script.Parent.FighterScene)

local PyramidScheme = {}

local FLY = 0.42

function PyramidScheme.update(layer: Frame, _ground: Frame, context: FX.Later)
	local lucky = context.spots[1]
	if lucky == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "PyramidScheme", 1.4)
	local coin = p.coin or p.ankh
	local n = 0
	for _, spot in context.team() do
		if spot.root ~= lucky.root then
			local from = FX.on(spot, Vector2.new(0, 0.7))
			FX.arc(h, "Coin", coin, from, lucky.center, 0.16 + 0.02 * n, FLY, 0.05 * n, 220)
			n += 1
		end
	end
	local paid = FLY * 0.9 + 0.05 * math.max(n - 1, 0)
	FX.pop(h, "Paid", p.glow, lucky.center, paid, { from = 0.2, to = 0.75, time = 0.36, zIndex = 6 })
	FX.pop(h, "Twinkle", p.twinkle, lucky.center, paid + 0.06, { from = 0.4, to = 1.2, time = 0.45, zIndex = 7 })
end

return PyramidScheme
