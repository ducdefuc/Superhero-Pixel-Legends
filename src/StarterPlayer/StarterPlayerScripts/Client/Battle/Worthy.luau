--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local Worthy = {}

function Worthy.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Worthy", 2.6)
	local g = FX.holder(scene.groundLayer, "ThunderRings", 2.6)
	local p = scene.pieces
	local hand = scene.onHero(Vector2.new(-0.2, 0.83))
	scene.holdPose(1.63)
	FX.pop(h, "Channel", p.bolt, hand, 0.04, { anchor = feet, from = 0.83, time = 0.54 })
	FX.pop(h, "Charge", p.charged, hand, 0.2, { time = 0.36, to = 0.67 })
	-- The finisher revisits one survivor. When the line falls to lightning there's no return hit.
	local finish = scene.hits[#scene.targets + 1]
	for i, spot in scene.targets do
		local t = 0.44 + 0.065 * (i - 1)
		FX.pop(
			h,
			"Fork",
			if i % 2 == 1 then p.bolt else p.fork,
			spot.feet,
			t,
			{ anchor = feet, from = 0.9, time = 0.29 }
		)
		FX.pop(h, "Spark", p.shock, spot.feet, t, { anchor = feet, time = 0.44 })
		FX.pop(g, "Ring", p.ring, spot.feet, t, { from = 0.1, to = 1.4, time = 0.51 })
		FX.after(h, t, function()
			scene.hits[i].land()
			if not finish and i == #scene.targets then
				scene.impact(spot.center)
			end
		end)
	end
	local release = 0.65 + 0.065 * #scene.targets
	local catch = release
	if finish then
		local to = finish.spot.center
		catch = release + 0.62
		FX.throw(h, "Hammer", p.hammer, hand, to, 0.3, release, function()
			finish.land()
			if h.Parent then
				scene.impact(to)
				scene.knockBack(finish.target, 0.53)
				FX.pop(h, "HammerFlash", p.flash, to, 0, { to = 1.52 })
				FX.pop(h, "Strike", p.fork, to, 0, { anchor = feet, time = 0.26 })
			end
		end, 540)
		FX.throw(h, "Return", p.hammer, to, hand, 0.32, release + 0.3, function()
			if h.Parent then
				FX.pop(h, "Catch", p.flash, hand, 0, { to = 0.6 })
			end
		end, -540)
	end
	for _, ally in FX.living(scene) do
		for j = 0, 2 do
			local at = ally.center + UDim2.fromScale(ally.width * (0.05 + 0.12 * j), ally.height * (0.2 - j * 0.16))
			FX.pop(
				h,
				"Charged",
				p.arc,
				at,
				catch + j * 0.083,
				{ rotation = if j == 1 then 24 else -24, time = 0.36, zIndex = 6 }
			)
		end
	end
	FX.after(h, catch, scene.heal)
end
return Worthy
