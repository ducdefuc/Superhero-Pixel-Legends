--!strict
-- Each sting retracts before the next arc. If the victim falls the next strike
-- follows the server's new target. The last thrust spills venom at its feet.
local FX = require(script.Parent.FighterScene)

local VenomTail = {}

function VenomTail.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "VenomTail", 2.85)
	local ground = FX.holder(scene.groundLayer, "VenomPool", 2.85)
	local h = scene.hero.height
	local home = scene.home()
	local flyer = FX.flyer(layer, scene.poses.idle, home)
	scene.setHidden(true, flyer)
	-- Leave room for the tail to extend between the two silhouettes.
	local function stance(spot: FX.Spot): UDim2
		local feet = FX.fromFeet(FX.strikeFeet(scene, spot, 0), h, Vector2.new(-0.66, 0))
		local clear = scene.enemyFront - flyer.frame.Size.X.Scale / 2
		return UDim2.fromScale(math.min(feet.X.Scale, clear), feet.Y.Scale)
	end
	local first = stance(scene.hits[1].spot)
	FX.hop(flyer, first, 0.43, h * 0.56)
	FX.pop(layer, "Drip", p.drop, scene.onHero(Vector2.new(0.12, 0.92)), 0, { time = 0.36 })
	local finish = 0
	for i, hit in scene.hits do
		local spot = hit.spot
		local last = i == #scene.hits
		local at = 0.68 + (i - 1) * 0.32 + (if last then 0.13 else 0)
		finish = at
		local goal = stance(spot)
		local point = FX.on(spot, Vector2.new(-0.06, if i == 1 then 0.74 elseif i == 2 then 0.36 else 0.53))
		FX.after(layer, at - 0.24, function()
			FX.tween(flyer.frame, 0.12, { Position = goal })
			FX.showPose(flyer, scene.poses.attack)
			FX.tween(flyer.picture, 0.1, { Rotation = -9 })
		end)
		FX.after(layer, at - 0.11, function()
			FX.showPose(flyer, scene.poses.ultimate)
			FX.tween(flyer.picture, 0.1, { Rotation = 6 })
			local tip = FX.fromFeet(goal, h, Vector2.new(0.44, 0.62))
			local lash = FX.image("Lash", if last then p.whip else p.needle, 5, layer)
			lash.Position = tip
			-- Rotate the diagonal trail around its middle so its far tip meets the hit.
			local reach = FX.length(layer, tip, point)
			local diagonal = FX.length(layer, UDim2.fromScale(0, 0), lash.Size)
			local size = UDim2.fromScale(lash.Size.X.Scale * reach / diagonal, lash.Size.Y.Scale * reach / diagonal)
			lash.Rotation = FX.angle(layer, tip, point) - FX.angle(layer, UDim2.fromScale(0, 0), lash.Size)
			lash.Size = UDim2.fromScale(0, 0)
			FX.tween(
				lash,
				0.11,
				{ Position = FX.lerp(tip, point, 0.5), Size = size },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FX.fade(lash, 0.12, 0.11)
		end)
		FX.after(layer, at, function()
			hit.land()
			FX.pop(layer, "Sting", p.flash, point, 0, { time = 0.23, zIndex = 6 })
			for side = -1, 1, 2 do
				FX.arc(
					layer,
					"Drop",
					p.drop,
					point,
					spot.feet + UDim2.fromScale(side * 0.036, 0),
					h * 0.48,
					0.48,
					0,
					side * 140
				)
			end
			if last then
				scene.impact(point)
				FX.pop(layer, "Splatter", p.splash, point, 0, { time = 0.58, to = 1.2 })
				FX.pop(ground, "Pool", p.pool, spot.feet, 0.15, { anchor = Vector2.new(0.5, 0.84), time = 1.1 })
			end
		end)
	end
	FX.after(layer, finish + 0.2, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.tween(flyer.picture, 0.2, { Rotation = 0 })
		FX.hop(flyer, scene.home(), 0.38, h * 0.42)
	end)
	FX.after(layer, finish + 0.6, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return VenomTail
