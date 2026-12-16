--!strict
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local m = {}
local function charge(root: Frame, p: FX.Piece)
	local old = root:FindFirstChild("BatonGlow")
	if old then
		old:Destroy()
	end
	local glow = FX.image("BatonGlow", p, 4, root)
	glow.Position = UDim2.fromScale(0.53, 0.66)
	glow.Size = UDim2.fromScale(1.05, 0.66)
	glow.ImageTransparency = 0.16
	game:GetService("TweenService")
		:Create(
			glow,
			SceneClock.tweenInfo(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ ImageTransparency = 0.72 }
		)
		:Play()
end
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "RedRoom", 2.4)
	local g = FX.holder(scene.groundLayer, "GroundCurrent", 2.4)
	local from = scene.onHero(Vector2.new(0.1, 0.65))
	local at = scene.onHero(Vector2.new(0.2, 0))
	local last = scene.targets[#scene.targets].feet
	scene.holdPose(1.32)
	FX.pop(h, "Cross", p.ready, from, 0, { from = 0.38, to = 0.94, time = 0.4 })
	FX.throw(h, "Batons", p.slam, from, at, 0.17, 0.23, function()
		FX.pop(h, "Discharge", p.spark, at, 0, { from = 0.35, to = 1.6, time = 0.34 })
		if scene.hero.root and scene.hero.root.Parent then
			charge(scene.hero.root, p.arc)
		end
	end, 0)
	for i = 1, 3 do
		FX.after(g, 0.36 + i * 0.058, function()
			local ring = FX.image("LightningRing", p.ring, i, g)
			ring.Position = at
			ring.Size = UDim2.fromScale(p.ring.size.X.Scale, 0.135)
			FX.tween(ring, 0.54, { Position = last }, Enum.EasingStyle.Linear)
			FX.grow(ring, 0.21, 2.4 - i * 0.38, 0.62, Enum.EasingStyle.Quad)
			FX.fade(ring, 0.24, 0.45)
		end)
	end
	for _, hit in scene.hits do
		local spot = hit.spot
		local t = 0.41
			+ 0.52 * math.clamp((spot.feet.X.Scale - at.X.Scale) / math.max(0.01, last.X.Scale - at.X.Scale), 0, 1)
		FX.after(h, t, hit.land)
		FX.pop(h, "Fork", p.arc, spot.center, t - 0.04, { rotation = 90, to = 1.17, time = 0.37 })
		FX.pop(h, "Shock", p.spark, spot.center, t + 0.03, { time = 0.27, to = 1.05 })
	end
	FX.after(h, 0.97, function()
		scene.impact(FX.middle(scene.targets))
		scene.heal()
	end)
end
return m
