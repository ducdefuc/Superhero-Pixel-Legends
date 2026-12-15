--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local Ground = require(script.Parent.TankGround)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "TectonicMace", 2.2)
	local g = Ground.plant(scene)
	local goal = FX.middleFeet(scene)
	local spin = FX.image("Whirl", p.spin, 4, h)
	local from = scene.heroFront
	scene.holdPose(1.2)
	FX.travel(h, 0.61, function(t)
		spin.Position = FX.lerp(from, goal, t) - UDim2.fromScale(0, 0.25 * 4 * t * (1 - t))
		spin.Rotation = t * 720
	end)
	FX.after(h, 0.62, function()
		spin:Destroy()
		if g.Parent then
			local mace = FX.image("Mace", p.mace, 3, g)
			mace.AnchorPoint = feet
			mace.Position = goal
			FX.grow(mace, 0.66, 1, 0.18, Enum.EasingStyle.Back)
			for _, spot in scene.targets do
				local lava = FX.image("Lava", p.lava, 1, g)
				lava.Position = spot.feet
				FX.grow(lava, 0.1, 1, 0.34, Enum.EasingStyle.Quad)
			end
		end
		Ground.spikes(h, p, scene.targets, 1)
		FX.landAll(scene)
		scene.heal()
		scene.impact(goal)
	end)
end
return m
