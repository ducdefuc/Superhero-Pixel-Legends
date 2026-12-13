--!strict
-- One portal per punch, including repeat visits to the same enemy. Only the
-- remaining hits belong to the simultaneous burst.
local FX = require(script.Parent.FighterScene)
local StarPortalBarrage = {}

function StarPortalBarrage.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "StarPortalBarrage", 2.9)
	local h = scene.hero.height
	local home = scene.home()
	local flyer = FX.flyer(layer, scene.poses.ultimate, home)
	local count = math.min(#scene.hits, scene.openingHits)
	local gap = 1.2 / count
	scene.setHidden(true, flyer)
	FX.pop(layer, "Entrance", p.portal, scene.hero.center, 0, { time = 0.46, rotation = -12 })
	FX.hop(flyer, home, 0.3, h * 0.38)
	FX.after(layer, 0.26, function()
		flyer.frame.Visible = false
		FX.pop(layer, "Afterimage", p.exit, scene.hero.center, 0, { time = 0.21 })
	end)
	for i = 1, count do
		local hit = scene.hits[i]
		local at = 0.33 + (i - 1) * gap
		local spot = hit.spot
		local goal = FX.strikeFeet(scene, spot, 0.14)
		local start = FX.fromFeet(goal, h, Vector2.new(-0.43, 0))
		local gate = FX.fromFeet(start, h, Vector2.new(0, 0.5))
		FX.pop(layer, "Portal", p.portal, gate, at - 0.085, { time = 0.37, rotation = if i % 2 == 0 then 12 else -12 })
		FX.pop(layer, "Rim", p.ripple, gate, at, { time = 0.25, to = 1.25 })
		FX.after(layer, at, function()
			flyer.frame.Position = start
			flyer.frame.Visible = true
			FX.showPose(flyer, scene.poses.attack)
			FX.tween(flyer.frame, 0.11, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.pop(layer, "Rush", p.dash, gate, 0, { time = 0.2 })
		end)
		FX.after(layer, at + 0.11, function()
			hit.land()
			FX.pop(layer, "Contact", p.flare, spot.center, 0, { time = 0.22, to = 0.63, zIndex = 6 })
			if i == count and count == #scene.hits then
				scene.impact(spot.center)
			end
		end)
		FX.after(layer, at + 0.21, function()
			flyer.frame.Visible = false
		end)
	end
	FX.after(layer, 1.58, function()
		local feet = scene.home()
		flyer.frame.Position = feet
		FX.showPose(flyer, scene.poses.ultimate)
		flyer.frame.Visible = true
		FX.hop(flyer, feet, 0.45, h * 0.48)
		FX.pop(layer, "HomePortal", p.portal, FX.fromFeet(feet, h, Vector2.new(0, 0.5)), 0, { time = 0.5 })
	end)
	for i = count + 1, #scene.hits do
		local hit = scene.hits[i]
		local spot = hit.spot
		FX.pop(layer, "Star", p.star, spot.center, 1.49, { from = 0.2, to = 1.5, time = 0.48 })
		FX.after(layer, 1.8, function()
			hit.land()
			if i == count + 1 then
				scene.impact(FX.middle(scene.targets))
			end
			FX.pop(layer, "Burst", p.flare, spot.center, 0, { time = 0.5, to = 1.27, zIndex = 5 })
			for side = -1, 1, 2 do
				FX.arc(
					layer,
					"Ember",
					p.star,
					spot.center,
					FX.on(spot, Vector2.new(side * 0.63, 0.15)),
					h * 0.53,
					0.46,
					0,
					side * 180
				)
			end
		end)
	end
	FX.after(layer, 2.06, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end
return StarPortalBarrage
