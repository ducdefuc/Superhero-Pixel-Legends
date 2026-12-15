--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Resonance", 2.15)
	local body = FX.flyer(h, scene.poses.idle, scene.home())
	scene.setHidden(true, body)
	local front = scene.targets[1]
	local at = FX.strikeFeet(scene, front, 0.12)
	FX.hop(body, at, 0.19, 0.09)
	local finish = 0.98
	for i, hit in scene.hits do
		local spot = hit.spot
		if hit.pass == 2 then
			local delay = finish + 0.09 + 0.046 * (hit.target - 1)
			FX.after(h, delay, hit.land)
			FX.pop(h, "Shock", p.shock, spot.center, delay, { time = 0.32, to = 0.94 })
		else
			local t = 0.21 + 0.137 * (i - 1)
			local aim = FX.strikeFeet(scene, spot, 0.28)
			at = aim
			local tip = spot.center + UDim2.fromScale(0, (i % 2 - 0.5) * 0.044)
			local start = tip - UDim2.fromScale(0.1, 0)
			FX.after(h, t - 0.047, function()
				FX.showPose(body, scene.poses.attack)
				FX.tween(body.frame, 0.06, { Position = aim })
				FX.pop(h, "Trail", p.trail, start, 0, { from = 0.4, to = 0.48 + i * 0.14, time = 0.19, zIndex = 5 })
			end)
			FX.throw(h, "Thrust", p.thrust, start, tip, 0.074, t - 0.055, function()
				hit.land()
				FX.pop(h, "Point", p.shock, tip, 0, { time = 0.14, to = 0.27 + i * 0.095 })
				FX.tween(body.frame, 0.065, { Position = aim - UDim2.fromScale(0.024, 0) })
			end)
		end
	end
	local middle = FX.middle(scene.targets)
	local endPoint = scene.targets[#scene.targets].center + UDim2.fromScale(0.08, 0)
	FX.after(h, 0.84, function()
		FX.showPose(body, scene.poses.ultimate)
	end)
	FX.pop(h, "Charged", p.charge, at, 0.81, { anchor = feet, to = 1.36, time = 0.42, zIndex = 5 })
	FX.pop(h, "Slash", p.slash, front.center, finish - 0.03, { to = 1.32, time = 0.45 })
	FX.throw(h, "Chevrons", p.wave, front.center, endPoint, 0.33, finish, function()
		scene.impact(middle)
	end)
	FX.after(h, 1.14, function()
		scene.heal()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.32, 0.12)
	end)
	FX.after(h, 1.47, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end
return m
