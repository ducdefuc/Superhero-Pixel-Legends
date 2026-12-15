--!strict
local FX = require(script.Parent.FighterScene)
local Paragon = {}
function Paragon.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Paragon", 2.65)
	local flyer = FX.flyer(h, scene.poses.ultimate, scene.home())
	local height = scene.hero.height
	scene.setHidden(true, flyer)
	FX.pop(h, "Gate", p.portal, scene.hero.center, 0, { time = 0.38, rotation = -15 })
	FX.hop(flyer, scene.home(), 0.24, height * 0.42)
	FX.after(h, 0.2, function()
		flyer.frame.Visible = false
	end)
	local count = 0
	local crash = {}
	for _, hit in scene.hits do
		if hit.pass then
			table.insert(crash, hit)
			continue
		end
		count += 1
		local t = 0.24 + (count - 1) * 0.178
		local goal = FX.strikeFeet(scene, hit.spot, 0.19)
		local from = FX.fromFeet(goal, height, Vector2.new(-0.49, 0))
		local gate = FX.fromFeet(from, height, Vector2.new(0, 0.5))
		FX.pop(h, "StarGate", p.edge, gate, t - 0.09, { time = 0.3, rotation = 12 })
		FX.after(h, t, function()
			FX.showPose(flyer, scene.poses.attack)
			flyer.frame.Position = from
			flyer.frame.Visible = true
			FX.tween(flyer.frame, 0.092, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		FX.throw(h, "Comet", p.comet, gate, hit.spot.center, 0.096, t, function()
			hit.land()
			FX.pop(h, "KnuckleFlash", p.burst, hit.spot.center, 0, { to = 0.52, time = 0.19 })
		end)
		FX.after(h, t + 0.155, function()
			flyer.frame.Visible = false
		end)
	end
	local middle = FX.middle(scene.targets)
	local t = 0.24 + count * 0.178
	FX.after(h, t, function()
		scene.setHidden(false)
		scene.holdPose(0.52)
		FX.pop(h, "Return", p.portal, scene.hero.center, 0, { time = 0.36 })
		if #crash == 0 then
			scene.impact(middle)
			scene.heal()
			return
		end
		local star = FX.image("FallingStar", p.star, 5, h)
		star.Position = UDim2.fromScale(middle.X.Scale, 0.11)
		star.Rotation = -45
		FX.grow(star, 0.28, 1.05, 0.32)
		FX.tween(star, 0.33, { Position = middle, Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(star, 0.1, 0.32)
	end)
	if #crash == 0 then
		return
	end
	FX.after(h, t + 0.33, function()
		scene.impact(middle)
		for _, hit in crash do
			hit.land()
		end
		scene.heal()
		FX.pop(h, "Supernova", p.burst, middle, 0, { time = 0.43, to = 1.36 })
		for j = -4, 4 do
			FX.arc(
				h,
				"Shower",
				p.spark,
				middle,
				middle + UDim2.fromScale(j * 0.047, 0.13),
				0.17 + 0.04 * (j % 3),
				0.54,
				0,
				j * 88
			)
		end
	end)
end
return Paragon
