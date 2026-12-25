--!strict
-- Gossamer Queen's Growing Pains: blue darts shrink every enemy and gold ones grow every hero (the
-- battle draws them at their sizes). When it wears off the enemies snap back to full size, and that
-- hurts ("Blast").

local FX = require(script.Parent.FighterScene)

local GrowingPains = { noHits = true, onScreen = true, impactLater = true }

local LEAVE, FLIGHT = 0.2, 0.2

function GrowingPains.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "GrowingPains", 1.7)
	local home = scene.home()
	local body = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, body)
	-- Up on her wings, both hands full.
	local top = home - UDim2.fromScale(0, 0.09)
	FX.tween(body.frame, 0.18, { Position = top }, Enum.EasingStyle.Back)
	local chest = top - UDim2.fromScale(0, scene.hero.height * 0.55)
	for side = -1, 1, 2 do
		FX.pop(h, "Wing", p.wing, chest + UDim2.fromScale(-0.05, 0.03 * side), 0.1, {
			to = 1.1,
			time = 0.3,
			rotation = 20 * side,
			zIndex = 3,
		})
	end
	FX.pop(
		h,
		"Load",
		p.double,
		chest + UDim2.fromScale(0.03, 0),
		0.08,
		{ from = 0.2, to = 0.6, time = 0.26, zIndex = 5 }
	)

	local enemies = scene.screenEnemies or {}
	if #enemies > 0 then
		local middle = FX.middle(enemies)
		FX.throw(h, "Swarm", p.swarm, chest, FX.lerp(chest, middle, 0.72), FLIGHT, LEAVE, function() end)
	end
	for i, spot in enemies do
		FX.throw(h, "Shrink", p.dart, chest, spot.center, FLIGHT, LEAVE + 0.02 * (i - 1), function() end)
		-- It closes in on them.
		FX.pop(h, "Small", p.pop, spot.center, LEAVE + FLIGHT + 0.02 * (i - 1), {
			from = 1.2,
			to = 0.5,
			time = 0.36,
			zIndex = 6,
		})
	end
	for i, spot in FX.living(scene) do
		if spot ~= scene.hero then
			FX.throw(h, "Grow", p.gold, chest, spot.center, FLIGHT, LEAVE + 0.02 * (i - 1), function() end)
		end
		FX.pop(h, "Big", p.prick, spot.center, LEAVE + FLIGHT, { from = 0.3, to = 1.15, time = 0.4, zIndex = 3 })
	end
	FX.after(h, LEAVE + FLIGHT, scene.heal)
	FX.after(h, 0.95, function()
		FX.showPose(body, scene.poses.idle)
		FX.tween(body.frame, 0.16, { Position = scene.home() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(h, 1.14, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

-- Back to full size, all at once.
function GrowingPains.update(layer: Frame, _ground: Frame, context: FX.Later)
	if #context.spots == 0 then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "GrowingPainsSnap", 1.2)
	for i, spot in context.spots do
		local t = 0.02 * (i - 1)
		FX.pop(h, "Star", p.star, spot.center, t, { from = 0.15, to = 0.72, time = 0.5, zIndex = 6 })
		FX.pop(h, "Double", p.double, spot.center, t + 0.07, { from = 0.3, to = 0.85, time = 0.34, zIndex = 7 })
		FX.pop(h, "Bits", p.bits, spot.center, t + 0.05, { from = 0.4, to = 1.9, time = 0.5, zIndex = 7 })
	end
	context.impact(FX.middle(context.spots))
end

return GrowingPains
