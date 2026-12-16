--!strict
-- The marker lives until the server announces the blast or the wave ends.
-- It stays where the target fell if the target is gone before detonation.
local TweenService = game:GetService("TweenService")
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

local DetonatorPunch = {}
local TAG = "DetonatorCharge"
local sequence = 0

-- Multiple charges on the field detonate in cast order.
function DetonatorPunch.detonate(layer: Frame)
	local oldest: Instance? = nil
	local first = math.huge
	for _, child in layer:GetChildren() do
		if child.Name == TAG then
			local order = child:GetAttribute("CastOrder")
			if order and order < first then
				oldest = child
				first = order
			end
		end
	end
	if oldest then
		oldest:Destroy()
	end
end

function DetonatorPunch.clear(layer: Frame)
	for _, child in layer:GetChildren() do
		if child.Name == TAG then
			child:Destroy()
		end
	end
end

function DetonatorPunch.play(scene: FX.Scene)
	local layer = FX.holder(scene.effectLayer, "DetonatorPunch", 2.5)
	local p = scene.pieces
	local hit = scene.hits[1]
	local spot = hit.spot
	local h = scene.hero.height
	local home = scene.home()
	local goal = FX.strikeFeet(scene, spot, 0.28)
	local flyer = FX.flyer(layer, scene.poses.idle, home)
	scene.setHidden(true)
	local marker = FX.image(TAG, p.flash, 5, scene.effectLayer)
	sequence += 1
	marker:SetAttribute("CastOrder", sequence)
	marker.Visible = false
	marker.Position = spot.center
	local function follow()
		local root = spot.root
		if root and root.Parent then
			marker.Position = root.Position - UDim2.fromScale(0, spot.height * 0.52)
		end
	end
	if spot.root then
		local tracking = spot.root:GetPropertyChangedSignal("Position"):Connect(follow)
		marker.Destroying:Once(function()
			tracking:Disconnect()
		end)
	end
	FX.tween(flyer.picture, 0.24, { Rotation = -14 })
	FX.after(layer, 0.26, function()
		local trail = FX.stretch(layer, "Rush", p.trail, scene.hero.center, spot.center, 0.9, 1)
		FX.fade(trail, 0.21, 0.16)
		FX.showPose(flyer, scene.poses.attack)
		FX.tween(flyer.picture, 0.25, { Rotation = 0 })
		FX.tween(flyer.frame, 0.28, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(layer, 0.54, function()
		hit.land()
		scene.impact(spot.center)
		FX.pop(layer, "Punch", p.punch, spot.center, 0, { time = 0.36 })
		if marker.Parent then
			follow()
			marker.Visible = true
			local pulse = SceneClock.tweenInfo(0.17, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(marker, pulse, { ImageColor3 = Color3.fromRGB(255, 45, 20), ImageTransparency = 0.38 })
				:Play()
		end
	end)
	FX.after(layer, 0.79, function()
		FX.showPose(flyer, scene.poses.ultimate)
		FX.hop(flyer, scene.home(), 0.41, h * 0.48)
	end)
	FX.after(layer, 1.21, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

function DetonatorPunch.blast(layer: Frame, p: { [string]: FX.Piece }, spots: { FX.Spot })
	local holder = FX.holder(layer, "ChargeBlast", 1.3)
	for i, spot in spots do
		FX.pop(holder, "Blast", p.blast, spot.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.46, to = 1.1 })
		FX.pop(holder, "Smoke", p.cloud, spot.feet, 0.13, { anchor = Vector2.new(0.5, 1), time = 0.82 })
		for side = -1, 1, 2 do
			local distance = (0.045 + 0.009 * (i % 3)) * side
			FX.arc(
				holder,
				"Debris",
				p.rock,
				spot.feet,
				spot.feet + UDim2.fromScale(distance, 0),
				spot.height * (1 + i % 3 * 0.14),
				0.66,
				0.03,
				side * 270
			)
		end
	end
end

return DetonatorPunch
