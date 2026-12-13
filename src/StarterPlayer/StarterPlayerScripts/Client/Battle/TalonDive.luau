--!strict
-- A wing flare, a rake of feathers, then a single dive on the survivor picked by the server.
local FX = require(script.Parent.FighterScene)

local TalonDive = {}

function TalonDive.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "TalonDive", 2.65)
	local ground = FX.holder(scene.groundLayer, "DiveCrater", 2.5)
	local h = scene.hero.height
	local home = scene.home()
	local dive = if #scene.hits > #scene.targets then scene.hits[#scene.hits] else nil
	local target = (dive or scene.hits[#scene.hits]).spot
	local apex = UDim2.fromScale(target.center.X.Scale - 0.13, math.max(0.26, target.feet.Y.Scale - h * 2.15))
	local flyer = FX.flyer(layer, scene.poses.ultimate, home)
	scene.setHidden(true)
	FX.pop(ground, "Launch", p.crash, home, 0.15, { anchor = Vector2.new(0.5, 1), time = 0.48 })
	FX.pop(layer, "Spread", p.wings, scene.hero.center, 0, { time = 0.48, to = 1.26 })
	FX.after(layer, 0.18, function()
		FX.hop(flyer, apex, 0.58, h * 0.24)
		FX.tween(flyer.picture, 0.55, { Rotation = -17 })
	end)
	for i, spot in scene.targets do
		local at = 0.82 + (i - 1) * 0.32 / #scene.targets
		for j = -1, 1 do
			local from = spot.center - UDim2.fromScale(0.08 + j * 0.025, h * 1.95)
			local to = spot.center + UDim2.fromScale(j * 0.013, j * 0.012)
			FX.throw(layer, "Feather", p.feather, from, to, 0.29, at - 0.29 + 0.04 * j, function()
				if j == 0 then
					FX.pop(layer, "Spark", p.burst, to, 0, { time = 0.3 })
					scene.hits[i].land()
				end
			end)
		end
	end
	if dive then
		local goal = FX.strikeFeet(scene, target, 0.6)
		FX.after(layer, 1.08, function()
			FX.tween(flyer.picture, 0.14, { Rotation = 24 })
			FX.pop(layer, "Jets", p.jet, apex - UDim2.fromScale(0.04, h * 0.6), 0, { rotation = 55, time = 0.38 })
		end)
		FX.after(layer, 1.23, function()
			FX.tween(flyer.frame, 0.25, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local streak = FX.stretch(layer, "Contrail", p.jet, apex, target.center, 1, 1)
			FX.fade(streak, 0.23, 0.14)
		end)
		FX.after(layer, 1.48, function()
			FX.showPose(flyer, scene.poses.attack)
			flyer.picture.Rotation = 0
			FX.pop(layer, "Talons", p.claws, target.center, 0, { time = 0.48, to = 1.28, zIndex = 5 })
			FX.pop(ground, "Landing", p.crash, target.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.65 })
			scene.impact(target.center)
			dive.land()
		end)
	else
		FX.after(layer, 1.14, function()
			scene.impact(target.center)
		end)
	end
	FX.after(layer, 1.68, function()
		FX.showPose(flyer, scene.poses.ultimate)
		FX.hop(flyer, scene.home(), 0.52, h * 0.55)
		FX.tween(flyer.picture, 0.48, { Rotation = 0 })
	end)
	FX.after(layer, 2.21, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return TalonDive
