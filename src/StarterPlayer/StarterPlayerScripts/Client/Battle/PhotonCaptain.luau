--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "PhotonCaptain", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local start = scene.heroFront
	local mid = FX.middle(scene.targets)
	Art.wash(h, Color3.fromRGB(88, 42, 5), 0.38, 1.09)
	Art.spin(h, p.halo, start, 1.38, 220, 1.25)
	FX.pop(h, "Charge", p.star, start, 0, { time = 0.61 })
	local edge = mid.X.Scale
	for _, spot in scene.targets do
		edge = math.max(edge, spot.center.X.Scale)
	end
	local tip = UDim2.fromScale(math.min(1.18, edge + 0.09), mid.Y.Scale)
	for pass = 1, 2 do
		local t = if pass == 1 then 0.26 else 0.79
		local from, to = if pass == 1 then start else tip, if pass == 1 then tip else start
		FX.after(h, t, function()
			local trail = FX.stretch(h, "Light", p.bolt, from, to, if pass == 1 then 0.78 else 1.3, 2)
			FX.fade(trail, 0.26, 0.12)
		end)
		FX.throw(h, "Comet", p.bolt, from, to, 0.38, t, function()
			FX.pop(h, "Flare", p.flash, to, 0, { to = 1.3 })
		end)
	end
	for i, hit in scene.hits do
		local t = 0.32 + 0.89 * (i - 1) / math.max(1, #scene.hits - 1)
		local pos = hit.spot.center
		FX.after(h, t, hit.land)
		FX.pop(h, "Star", p.star, pos, t, { time = 0.31, to = 0.9 })
		FX.pop(h, "Spark", p.spark, pos - UDim2.fromScale(0, 0.15), t + 0.12)
		FX.pop(h, "Jet", p.jet, pos, t + 0.05, { rotation = if i > #scene.targets then 215 else 35, to = 0.72 })
	end
	FX.after(h, 1.1, function()
		scene.impact(mid)
	end)
end
return m
