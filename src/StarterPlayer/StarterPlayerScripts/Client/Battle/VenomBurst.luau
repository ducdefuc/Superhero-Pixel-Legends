--!strict
local FX = require(script.Parent.FighterScene)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "VenomBurst", 2.36)
	local g = FX.holder(scene.groundLayer, "VenomPools", 2.13)
	local line = scene.screenEnemies
	if not line or #line == 0 then
		line = scene.targets
	end
	local nozzle = scene.onHero(Vector2.new(0.14, 0.92))
	scene.holdPose(1.45)
	FX.pop(h, "Spray", p.spray, nozzle, 0, { time = 0.51, to = 1.1 })
	for i, spot in line do
		local t = 0.06 + 0.025 * i
		FX.arc(h, "Spit", p.venom, nozzle, spot.feet, 0.115, 0.4, t, 60)
		FX.pop(g, "Pool", p.pool, spot.feet, t + 0.35, { to = 1.3, time = 1.04 })
	end
	local last = scene.hits[#scene.hits]
	for i, hit in scene.hits do
		if hit.pass == 2 then
			continue
		end
		local t = 0.61 + 0.23 * (i - 1)
		local tip = hit.spot.center
		local start = tip - UDim2.fromScale(0.088, 0.085)
		FX.throw(h, "Sting", p.tail, start, tip, 0.12, t, hit.land, 0)
		FX.pop(h, "Stab", p.sting, tip - UDim2.fromScale(0.043, 0.027), t + 0.09, { time = 0.28, to = 1.08 })
	end
	if last.pass == 2 then
		FX.after(h, 1.22, last.land)
		FX.rise(h, "Venom", p.burst, last.spot.feet, 1.08, { rise = 0.14, hold = 0.31, sink = 0.25 }, 4, 1.29)
		for i = -2, 2 do
			FX.arc(
				h,
				"Droplets",
				p.venom,
				last.spot.center,
				last.spot.feet + UDim2.fromScale(i * 0.058, 0),
				0.24 - 0.026 * math.abs(i),
				0.57,
				1.18,
				190 * i
			)
		end
	end
	FX.after(h, if last.pass == 2 then 1.23 else 0.98, function()
		scene.impact(last.spot.center)
		scene.heal()
	end)
end
return m
