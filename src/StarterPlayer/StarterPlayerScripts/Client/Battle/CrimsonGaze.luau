--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "CrimsonGaze", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(14, 15, 23), 0.54, 1.2)
	local eye = scene.onHero(Vector2.new(0.19, 0.729))
	local front = scene.hits[1].spot.center
	local far = scene.targets[#scene.targets].center + UDim2.fromScale(0.14, 0)
	FX.pop(h, "Visor", p.visor, eye, 0, { time = 0.44 })
	local beams = { p.beam, p.broad, p.triple }
	for i, piece in beams do
		local time = 0.21 + 0.355 * (i - 1)
		FX.after(h, time, function()
			local ray = FX.stretch(h, "Pulse", piece, eye, far, 1.26, 3)
			FX.grow(ray, 0.93, 1, 0.11)
			FX.fade(ray, if i == 3 then 0.27 else 0.16, if i == 3 then 0.29 else 0.18)
			FX.pop(h, "Focus", p.visor, eye, 0, { to = 0.66 + 0.25 * i, zIndex = 4 })
			FX.pop(h, "End", p.tip, far, 0, { time = 0.3 })
		end)
	end
	for _, hit in scene.hits do
		local n = hit.pass or 1
		local t = 0.24 + 0.355 * (n - 1) + 0.09 * hit.target / #scene.targets
		FX.after(h, t, hit.land)
		FX.pop(h, "Burn", p.blast, hit.spot.center, t, { to = 0.26 * n, time = 0.28, zIndex = 4 })
	end
	FX.after(h, 1.09, function()
		Art.spin(h, p.ring, front, 1.47, 120, 0.57)
		scene.impact(front)
	end)
end
return m
