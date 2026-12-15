--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "IllusionDome", 4.23)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(0, 46, 26), 0.61, 1.39)
	local mid = FX.middle(scene.screenEnemies or scene.targets)
	local dome = FX.image("Hologram", p.dome, 2, h)
	dome.Position = mid - UDim2.fromScale(0, 0.56)
	FX.tween(dome, 0.39, { Position = mid }, Enum.EasingStyle.Back)
	FX.grow(dome, 0.21, 1.14, 0.36)
	FX.tweenLater(0.79, dome, 0.45, { ImageTransparency = 0.54 })
	FX.fade(dome, 0.45, 3.46)
	for i = 1, 7 do
		local mist = FX.image("Mist", if i == 1 then p.smoke else p.orb, 1, h)
		mist.Position = mid + UDim2.fromScale((i - 4) * 0.042, 0.086)
		mist.ImageTransparency = 0.56
		FX.tween(
			mist,
			2.52,
			{ Position = mist.Position - UDim2.fromScale(0.026, 0.11 + 0.036 * (i % 3)), Rotation = i * 53 }
		)
		FX.fade(mist, 0.51, 2.15)
	end
	FX.throw(h, "Formation", p.drones, scene.hero.center, mid - UDim2.fromScale(0.21, 0.32), 0.34, 0.04, function() end)
	for i, hit in scene.hits do
		local src = mid + UDim2.fromScale((i - 2.5) * 0.11, -0.31)
		local pos = hit.spot.center
		local t = 0.37 + 0.172 * i
		FX.after(h, t, function()
			local ray = FX.stretch(h, "Drone", if i == 4 then p.twin else p.beam, src, pos, 0.67, 4)
			FX.fade(ray, 0.18, 0.11)
			FX.pop(h, "BeamHit", p.flare, pos, 0, { to = 1.25 })
			hit.land()
			if i == 4 then
				scene.impact(mid)
			end
		end)
	end
end
return m
