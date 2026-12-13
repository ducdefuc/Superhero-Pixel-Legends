--!strict
-- A single spinning glaive travels out along the upper arc and comes back low.
-- The first pass includes every target. The return skips anyone it felled.
local FX = require(script.Parent.FighterScene)
local GlaiveCrescent = {}

function GlaiveCrescent.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "GlaiveCrescent", 2.9)
	local h = scene.hero.height
	local flyer = FX.flyer(layer, scene.poses.idle, scene.home())
	scene.setHidden(true, flyer)
	local stance = FX.fromFeet(FX.strikeFeet(scene, scene.targets[1], 0), h, Vector2.new(-0.47, 0))
	FX.hop(flyer, stance, 0.34, h * 0.32)
	FX.after(layer, 0.28, function()
		FX.showPose(flyer, scene.poses.attack)
	end)
	local hand = FX.fromFeet(stance, h, Vector2.new(0.55, 0.44))
	FX.pop(layer, "Windup", p.windup, hand, 0.27, { time = 0.34 })
	local n = #scene.targets
	local far = scene.targets[n]
	local endPoint = FX.on(far, Vector2.new(0.78, 0.53))
	local middle = FX.middle(scene.targets)
	FX.after(layer, 0.49, function()
		FX.showPose(flyer, scene.poses.ultimate)
		local blade = FX.image("Glaive", p.glaive, 6, layer)
		local nextHit = 1
		local turned = false
		FX.travel(layer, 1.34, function(t)
			local returning = t >= 0.5
			local u = (1 - math.cos(t * math.pi * 2)) * 0.5
			local path = u * (n + 1)
			local j = math.min(math.floor(path) + 1, n + 1)
			local a = if j == 1 then hand else scene.targets[j - 1].center
			local b = if j > n then endPoint else scene.targets[j].center
			local position = FX.lerp(a, b, path - j + 1) - UDim2.fromScale(0, h * 0.22 * math.sin(t * math.pi * 2))
			blade.Position = position
			blade.Rotation = t * 1080
			local limit = if returning then #scene.hits else n
			if returning and not turned then
				turned = true
				FX.pop(layer, "Turn", p.turn, endPoint, 0, { time = 0.34 })
				scene.impact(middle)
			end
			while nextHit <= limit do
				local hit = scene.hits[nextHit]
				local back = nextHit > n
				local share = hit.target / (n + 1)
				if (not back and not returning and u < share) or (back and u > share) then
					break
				end
				hit.land()
				FX.pop(
					layer,
					"Crescent",
					p.crescent,
					hit.spot.center,
					0,
					{ rotation = if back then 180 else 0, time = 0.29 }
				)
				FX.pop(layer, "Contact", p.impact, hit.spot.center, 0, { time = 0.22, zIndex = 5 })
				nextHit += 1
			end
			if t == 1 then
				blade:Destroy()
				FX.pop(layer, "Catch", p.shine, hand, 0, { time = 0.33, zIndex = 6 })
				FX.showPose(flyer, scene.poses.idle)
				FX.hop(flyer, scene.home(), 0.39, h * 0.28)
				FX.after(layer, 0.41, function()
					flyer.frame:Destroy()
					scene.setHidden(false)
				end)
			end
		end)
	end)
end
return GlaiveCrescent
