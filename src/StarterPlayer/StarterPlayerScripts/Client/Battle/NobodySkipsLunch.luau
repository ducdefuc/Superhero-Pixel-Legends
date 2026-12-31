--!strict
-- Happy Homan's passive (`HappyHogan`), Nobody Skips Lunch: a burger flies over to whoever needs it most ("OrderUp"). And his Head
-- of Security ("Bouncer"): he's in front of a hero who's nearly down, and the first enemy in line gets his fist.

local FX = require(script.Parent.FighterScene)

local NobodySkipsLunch = {}

local FLY = 0.34
local FEET = Vector2.new(0.5, 1)

function NobodySkipsLunch.update(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p, hero = context.pieces, context.hero
	local up = spot.center + UDim2.fromScale(spot.width * 0.12, 0)
	if context.stage == "OrderUp" then
		local on = FX.riding(layer, spot, "LunchServed", 1.2)
		local own = math.abs(spot.feet.X.Scale - hero.feet.X.Scale) < 0.005
		if not own then
			local h = FX.holder(layer, "OrderUp", 1)
			FX.lob(h, "Burger", p.treat, hero.center, spot.center, 0.1, FLY, 0, 0.75, function() end)
		end
		local t = if own then 0 else FLY
		FX.pop(on, "Bite", p.bite, up, t, { from = 0.35, to = 0.48, time = 0.5, zIndex = 8 })
		FX.pop(
			on,
			"Spark",
			p.spark,
			up + UDim2.fromScale(0.02, -0.03),
			t + 0.08,
			{ from = 0.4, to = 0.9, time = 0.35, zIndex = 8 }
		)
		return
	end
	local on = FX.riding(layer, spot, "HeadOfSecurity", 1.2)
	local g = FX.holder(ground, "SecurityFloor", 1.2)
	FX.pop(on, "Seal", p.emblem, spot.center, 0, { from = 0.55, to = 0.36, time = 0.6, zIndex = 7 })
	FX.pop(g, "Floor", p.crown, spot.feet, 0, { from = 0.4, to = 1, time = 0.5, anchor = FEET })
	local first: FX.Spot? = nil
	for _, enemy in context.line() do
		if first == nil or enemy.feet.X.Scale < first.feet.X.Scale then
			first = enemy
		end
	end
	if first then
		local h = FX.holder(layer, "SecurityPunch", 1)
		local at = first.center
		FX.pop(
			h,
			"Punch",
			p.sweep,
			at - UDim2.fromScale(0.03, 0),
			0.04,
			{ from = 0.2, to = 0.5, time = 0.3, zIndex = 7 }
		)
		FX.pop(h, "Star", p.star, at, 0.08, { from = 0.2, to = 0.6, time = 0.3, zIndex = 8 })
	end
end

return NobodySkipsLunch
