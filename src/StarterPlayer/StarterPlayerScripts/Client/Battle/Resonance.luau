--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SceneClock = require(script.Parent.SceneClock)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Resonance", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local mid = FX.middle(scene.targets)
	Art.wash(h, Color3.fromRGB(83, 42, 0), 0.39, 0.94)
	for side = -1, 1, 2 do
		local origin = scene.heroFront + UDim2.fromScale(0, side * 0.046)
		FX.pop(h, "Vibrate", p.ring, origin, 0, { time = 0.39 })
		FX.throw(h, "Gauntlet", p.pair, origin, mid, 0.36, 0.15, function()
			FX.pop(h, "Converge", p.flash, mid, 0)
		end)
	end
	FX.throw(h, "Surge", p.wave, scene.heroFront, scene.targets[#scene.targets].center, 0.58, 0.34, function() end)
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local t = 0.53 + 0.34 * i / #scene.hits
		FX.after(h, t, hit.land)
		FX.pop(h, "Shake", p.echo, pos, t)
		FX.pop(h, "Pulse", p.pulse, pos, t + 0.15)
		local root = hit.spot.root
		if root then
			-- Follow each moving enemy for the debuff's lifetime.
			local mark = FX.image("Resonance", p.ring, 1, root)
			mark.Position = UDim2.fromScale(0.5, 0.8)
			mark.Size = UDim2.fromScale(0.9, 0.48)
			mark.ImageTransparency = 1
			FX.tween(mark, 0.24, { ImageTransparency = 0.37 }, nil, nil, t)
			FX.tween(mark, 3, { Rotation = 180 }, Enum.EasingStyle.Linear, nil, t)
			FX.fade(mark, 0.38, 3.54)
			SceneClock.delay(4, mark.Destroy, mark)
		end
	end
	FX.after(h, 0.86, function()
		scene.impact(mid)
	end)
end
return m
