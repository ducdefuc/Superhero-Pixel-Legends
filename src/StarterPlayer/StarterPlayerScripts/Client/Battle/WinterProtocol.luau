--!strict
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local feet = Vector2.new(0.5, 1)
local m = {}
-- The arm stays charged until the server spends the last Bionic Arm strike.
function m.glow(root: Frame, piece: FX.Piece?)
	local old = root:FindFirstChild("ArmCharge")
	if old then
		old:Destroy()
	end
	if not piece then
		return
	end
	local glow = FX.image("ArmCharge", piece, 4, root)
	glow.Position = UDim2.fromScale(0.78, 0.61)
	glow.Size = UDim2.fromScale(0.51, 0.42)
	glow.ImageTransparency = 0.28
	game:GetService("TweenService")
		:Create(
			glow,
			SceneClock.tweenInfo(0.29, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ ImageTransparency = 0.72 }
		)
		:Play()
end
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "WinterProtocol", 2.3)
	local g = FX.holder(scene.groundLayer, "WinterShock", 2)
	local first = scene.hits[1]
	local front = first.spot
	local at = FX.strikeFeet(scene, front, 0.19)
	local body = FX.flyer(h, scene.poses.idle, scene.home())
	scene.setHidden(true, body)
	FX.pop(h, "Prime", p.flare, scene.heroFront, 0, { time = 0.31, to = 1.35 })
	FX.tween(body.frame, 0.16, { Position = scene.home() - UDim2.fromScale(0.025, 0) })
	FX.after(h, 0.17, function()
		FX.showPose(body, scene.poses.attack)
		FX.hop(body, at, 0.26, 0.045)
		local jet = FX.stretch(h, "Rush", p.wake, scene.heroFront, front.center, 1.3, 1)
		FX.fade(jet, 0.19, 0.09)
	end)
	FX.throw(h, "Fist", p.fist, scene.heroFront, front.center, 0.22, 0.2, function()
		first.land()
		FX.pop(h, "Metal", p.impact, front.center, 0, { time = 0.33, to = 1.17, zIndex = 5 })
		if scene.shake then
			scene.shake(0.45)
		end
	end)
	FX.after(h, 0.65, function()
		FX.showPose(body, scene.poses.ultimate)
	end)
	FX.pop(h, "Slam", p.ground, front.feet, 0.64, { anchor = feet, to = 1.16, time = 0.46, zIndex = 5 })
	local far = scene.targets[#scene.targets].feet + UDim2.fromScale(0.065, 0)
	FX.after(h, 0.7, function()
		local wave = FX.image("Shockwave", p.wave, 3, h)
		wave.AnchorPoint = feet
		wave.Position = front.feet
		FX.grow(wave, 0.3, 1.34, 0.48, Enum.EasingStyle.Quad)
		FX.tween(wave, 0.4, { Position = far }, Enum.EasingStyle.Linear)
		FX.fade(wave, 0.19, 0.31)
	end)
	for i, hit in scene.hits do
		local t = 0.71 + 0.38 * (i - 1) / math.max(1, #scene.hits - 1)
		if i > 1 then
			FX.after(h, t, hit.land)
		end
		FX.pop(g, "Wake", p.wake, hit.spot.feet, t, { anchor = feet, time = 0.47, to = 1.2 })
		FX.pop(h, "Frost", p.flare, hit.spot.feet, t, { anchor = feet, time = 0.36 })
	end
	FX.after(h, 0.95, function()
		scene.impact(FX.middle(scene.targets))
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.42, 0.135)
	end)
	FX.after(h, 1.38, function()
		scene.setHidden(false)
		body.frame:Destroy()
		scene.heal()
		local root = scene.hero.root
		if root and root.Parent then
			m.glow(root, p.flare)
		end
	end)
end
return m
