--!strict
-- The shield follows the server's bounce order. A single remaining opponent
-- gets a looping rebound between hits. The sword follows the final target.
local FX = require(script.Parent.FighterScene)
local CopycatCombo = {}

function CopycatCombo.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "CopycatCombo", 2.85)
	local h = scene.hero.height
	local flyer = FX.flyer(layer, scene.poses.idle, scene.home())
	scene.setHidden(true, flyer)
	local stance = FX.fromFeet(FX.strikeFeet(scene, scene.targets[1], 0), h, Vector2.new(-0.56, 0))
	local hand = FX.fromFeet(stance, h, Vector2.new(0.45, 0.54))
	local count = math.min(scene.openingHits, #scene.hits)
	local final = scene.hits[count + 1]
	FX.hop(flyer, stance, 0.31, h * 0.24)
	FX.after(layer, 0.3, function()
		FX.showPose(flyer, scene.poses.ultimate)
		local shield = FX.image("Shield", p.shield, 5, layer)
		local nextHit = 1
		FX.travel(layer, 1.12, function(t)
			local legs = t * (count + 1)
			local i = math.min(count + 1, math.floor(legs) + 1)
			local u = legs - i + 1
			local from = if i == 1 then hand else scene.hits[i - 1].spot.center
			local to = if i > count then hand else scene.hits[i].spot.center
			local arc = math.sin(u * math.pi)
			local point = FX.lerp(from, to, u)
			if from == to then
				point = FX.fromFeet(point, h, Vector2.new(-0.72 * arc, 0.4 * math.sin(u * math.pi * 2)))
			else
				point -= UDim2.fromScale(0, h * arc * (if i > count then 0.84 else 0.34))
			end
			shield.Position = point
			shield.Rotation = t * 1260
			while nextHit <= count and nextHit <= legs do
				local hit = scene.hits[nextHit]
				hit.land()
				local center = hit.spot.center
				FX.pop(layer, "Rebound", p.rebound, center, 0, { time = 0.28, rotation = nextHit * 60, zIndex = 6 })
				if not final and nextHit == count then
					scene.impact(center)
				end
				nextHit += 1
			end
			if t == 1 then
				shield:Destroy()
				FX.showPose(flyer, scene.poses.idle)
			end
		end)
	end)
	if final then
		local goal = FX.strikeFeet(scene, final.spot, 0.13)
		FX.after(layer, 1.48, function()
			local streak =
				FX.stretch(layer, "Dash", p.rush, FX.fromFeet(stance, h, Vector2.new(0, 0.4)), final.spot.center, 1, 2)
			FX.fade(streak, 0.22, 0.08)
			FX.showPose(flyer, scene.poses.attack)
			FX.tween(flyer.frame, 0.17, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		FX.after(layer, 1.65, function()
			final.land()
			scene.impact(final.spot.center)
			FX.pop(layer, "Sword", p.cut, final.spot.center, 0, { time = 0.48, rotation = -16, zIndex = 6 })
			for side = -1, 1, 2 do
				FX.arc(
					layer,
					"Spark",
					p.spark,
					final.spot.center,
					FX.on(final.spot, Vector2.new(0.9, side * 0.54 + 0.55)),
					0.04,
					0.34,
					0,
					side * 85
				)
			end
		end)
	end
	local back = if final then 1.9 else 1.49
	FX.after(layer, back, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.35, h * 0.38)
	end)
	FX.after(layer, back + 0.37, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end
return CopycatCombo
