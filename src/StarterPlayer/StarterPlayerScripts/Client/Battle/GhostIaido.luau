--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "GhostIaido", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	-- Hold the pose through the opening cut. The server sends the second edge a second later.
	Art.wash(h, Color3.fromRGB(19, 12, 25), 0.67, 0.95)
	local origin = scene.heroFront
	local last = scene.targets[#scene.targets].center + UDim2.fromScale(0.08, 0)
	FX.pop(h, "Hilt", p.glint, origin, 0.06, { to = 1.2, time = 0.33 })
	FX.after(h, 0.29, function()
		local streak = FX.stretch(h, "Draw", p.draw, origin, last, 0.75, 3)
		FX.fade(streak, 0.16, 0.07)
	end)
	FX.throw(h, "Crescent", p.crescent, origin, last, 0.28, 0.25, function()
		FX.pop(h, "Wind", p.wind, last, 0, { time = 0.31, to = 0.75 })
	end)
	for i, hit in scene.hits do
		local t = 0.32 + 0.19 * i / #scene.hits
		FX.after(h, t, hit.land)
		FX.pop(h, "Cut", p.glint, hit.spot.center, t, { time = 0.54, to = 0.9, rotation = 35 })
	end
end
return m
