--!strict
-- Rowg reaches toward the chosen enemy, draws its power into her hand,
-- and carries it home before the healing light spreads through her team.
local FX = require(script.Parent.FighterScene)
local PowerDrain = {}

function PowerDrain.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "PowerDrain", 2.85)
	local ground = FX.holder(scene.groundLayer, "DrainGround", 2.85)
	local h = scene.hero.height
	local home = scene.home()
	local flyer = FX.flyer(layer, scene.poses.attack, home)
	scene.setHidden(true, flyer)
	local hit = scene.hits[1]
	local target = hit.spot
	-- Keep the absorb pose outside the line when a rear enemy has the most HP.
	local near = FX.strikeFeet(scene, target, -0.14)
	local feet = UDim2.fromScale(math.min(near.X.Scale, scene.enemyFront - scene.hero.width * 0.87), near.Y.Scale)
	local palm = FX.fromFeet(feet, h, Vector2.new(0.43, 0.59))
	local chest = FX.fromFeet(feet, h, Vector2.new(0, 0.5))
	local start = FX.fromFeet(home, h, Vector2.new(0, 0.5))
	local streak = FX.stretch(layer, "Flight", p.trail, start, chest, 0.86, 1)
	FX.fade(streak, 0.25, 0.15)
	FX.hop(flyer, feet, 0.36, h * 0.46)
	FX.after(layer, 0.36, function()
		FX.showPose(flyer, scene.poses.ultimate)
		local tether = FX.stretch(layer, "Drain", p.stream, target.center, palm, 0.92, 3)
		FX.fade(tether, 0.19, 0.62)
		local coil = FX.image("Absorb", p.vortex, 5, layer)
		coil.Position = palm
		FX.grow(coil, 0.18, 1, 0.68)
		FX.tween(coil, 0.78, { Rotation = -450 }, Enum.EasingStyle.Linear)
		FX.fade(coil, 0.16, 0.67)
		FX.pop(layer, "Grip", p.flash, target.center, 0, { time = 0.32, to = 0.73 })
	end)
	for i = 1, 6 do
		local offset = if i % 2 == 1 then 0.26 else -0.26
		local source = FX.on(target, Vector2.new(0, 0.5 + offset))
		FX.after(layer, 0.37 + (i - 1) * 0.095, function()
			local orb = FX.image("Siphon", p.orb, 6, layer)
			orb.Position = source
			FX.tween(orb, 0.24, { Position = palm }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(orb, 0.09, 0.19)
		end)
	end
	FX.after(layer, 1.08, function()
		hit.land()
		scene.impact(target.center)
		FX.pop(layer, "Release", p.flash, target.center, 0, { time = 0.44, to = 1.32, zIndex = 5 })
		FX.pop(layer, "Gather", p.orb, palm, 0, { from = 1, to = 2.2, time = 0.3, zIndex = 6 })
	end)
	FX.after(layer, 1.26, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.37, h * 0.54)
	end)
	FX.after(layer, 1.66, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
		local back = scene.home()
		local center = FX.fromFeet(back, h, Vector2.new(0, 0.55))
		FX.pop(ground, "Halo", p.halo, back, 0, { time = 0.72, to = 1.3 })
		FX.pop(ground, "Aura", p.glow, back, 0, { time = 0.78, anchor = Vector2.new(0.5, 1) })
		for _, ally in scene.allies do
			local root = ally.root
			local pos = if root and root.Parent then root.Position else ally.feet
			local goal = pos - UDim2.fromScale(0, ally.height * 0.5)
			FX.throw(layer, "Share", p.orb, center, goal, 0.24, 0, function()
				if layer.Parent then
					FX.pop(ground, "Halo", p.halo, pos, 0, { time = 0.63 })
					FX.pop(ground, "Aura", p.glow, pos, 0, { time = 0.66, anchor = Vector2.new(0.5, 1) })
					FX.pop(layer, "Shine", p.star, goal, 0, { time = 0.42, zIndex = 5 })
				end
			end)
		end
		FX.after(layer, 0.24, function()
			scene.heal()
			FX.pop(layer, "Shine", p.star, center, 0, { time = 0.45, to = 1.6, zIndex = 5 })
		end)
	end)
end
return PowerDrain
