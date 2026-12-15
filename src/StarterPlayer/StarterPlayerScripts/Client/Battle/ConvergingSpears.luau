--!strict
local FX = require(script.Parent.FighterScene)
local Spears = {}
function Spears.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "ConvergingSpears", 2.5)
	local p = scene.pieces
	local middle = FX.middle(scene.targets)
	scene.holdPose(1.46)
	local offsets =
		{ Vector2.new(-0.245, -0.28), Vector2.new(0.17, -0.33), Vector2.new(-0.31, 0.01), Vector2.new(0.05, -0.46) }
	local burst = {}
	local last = middle
	local count = 0
	FX.pop(h, "Call", p.tip, scene.onHero(Vector2.new(0.21, 0.96)), 0, { time = 0.49 })
	for _, hit in scene.hits do
		if hit.pass then
			table.insert(burst, hit)
			continue
		end
		count += 1
		local pos = hit.spot.center
		last = pos
		local offset = offsets[count]
		local from = pos + UDim2.fromScale(offset.X, offset.Y)
		local t = 0.13 + (count - 1) * 0.151
		FX.pop(h, "Aim", p.tip, from, t - 0.11, { time = 0.25, to = 0.84, rotation = FX.angle(h, from, pos) + 90 })
		FX.after(h, t, function()
			local wake = FX.stretch(h, "Starlight", p.trail, from, pos, 0.26, 2)
			wake.ImageTransparency = 0.55
			FX.fade(wake, 0.26, 0.01)
		end)
		FX.throw(h, "Lance", if count == 4 then p.spear else p.volley, from, pos, 0.3, t, function()
			hit.land()
			FX.pop(h, "Contact", p.flare, pos, 0, { time = 0.25, to = 0.73, rotation = FX.angle(h, from, pos) })
		end)
	end
	local t = 0.45 + count * 0.151
	FX.pop(h, "Convergence", p.converge, last, t - 0.14, { from = 1.65, to = 1, time = 0.44 })
	FX.after(h, t, function()
		scene.impact(last)
		scene.heal()
		for _, hit in burst do
			hit.land()
			FX.pop(h, "Starburst", p.flare, hit.spot.center, 0, { time = 0.38, to = 1.21, rotation = hit.target * 44 })
		end
	end)
end
return Spears
