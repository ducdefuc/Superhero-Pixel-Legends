--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Firestorm", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(93, 20, 3), 0.4, 1.85)
	local mid = FX.middle(scene.targets)
	for i, hit in scene.hits do
		local pos = hit.spot.feet
		local delay = 0.12 + i * 0.044
		FX.pop(h, "Ring", p.ring, pos, delay, { to = 1.12, time = 0.63 })
		for j = 0, 4 do
			FX.pop(h, "Vortex", if j == 0 then p.small else p.twist, pos, delay + 0.27 * j, {
				anchor = Vector2.new(0.5, 1),
				from = 0.58,
				to = 0.97,
				time = 0.42,
				rotation = if j % 2 == 0 then 5 else -5,
			})
		end
		FX.after(h, delay + 0.14, hit.land)
		FX.throw(h, "Converge", p.whirl, hit.spot.center, mid, 0.29, 1.36, function() end, 270)
	end
	FX.after(h, 1.63, function()
		local funnel = FX.image("Firestorm", p.tornado, 5, h)
		funnel.AnchorPoint = Vector2.new(0.5, 1)
		funnel.Position = scene.targets[1].feet
		FX.grow(funnel, 0.35, 1.27, 0.23)
		FX.tween(funnel, 0.45, { Position = scene.targets[#scene.targets].feet, Rotation = 12 })
		FX.fade(funnel, 0.21, 0.42)
		scene.impact(mid)
	end)
end
return m
