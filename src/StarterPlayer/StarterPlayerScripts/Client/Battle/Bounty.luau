--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local Bounty = {}

-- The server owns the mark's lifetime. A coin stays with the enemy through dashes.
local function coin(parent: Instance, pos: UDim2, size: UDim2): TextLabel
	local badge = Instance.new("TextLabel")
	badge.Name = "BountyCoin"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Size = size
	badge.Position = pos
	badge.BackgroundColor3 = Color3.fromRGB(255, 195, 34)
	badge.TextColor3 = Color3.fromRGB(107, 46, 16)
	badge.Text = "$"
	badge.TextScaled = true
	badge.Font = Enum.Font.Arcade
	badge.ZIndex = 9
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
	aspect.Parent = badge
	local edge = Instance.new("UICorner")
	edge.CornerRadius = UDim.new(0.5, 0)
	edge.Parent = badge
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Thickness = 2
	rim.Color = Color3.fromRGB(255, 243, 153)
	rim.Parent = badge
	badge.Parent = parent
	return badge
end

function Bounty.mark(root: Frame, active: boolean)
	local old = root:FindFirstChild("BountyCoin")
	if old then
		old:Destroy()
	end
	if active then
		local badge = coin(root, UDim2.fromScale(0.5, -0.46), UDim2.fromScale(1, 0.24))
		badge.Rotation = -35
		FX.tween(badge, 0.25, { Rotation = 0 }, Enum.EasingStyle.Back)
	end
end

function Bounty.reward(layer: Frame, spot: FX.Spot)
	local holder = FX.holder(layer, "BountyPaid", 1)
	for i = -1, 1 do
		local at = spot.center + UDim2.fromScale(0, -spot.height * 0.35)
		local badge = coin(holder, at, UDim2.fromScale(0.04, 0.034))
		FX.tween(
			badge,
			0.46,
			{ Position = at + UDim2.fromScale(0.032 * i, -0.105 + math.abs(i) * 0.03), Rotation = 35 * i }
		)
		FX.tweenLater(0.43, badge, 0.21, { Size = UDim2.fromScale(0.001, 0.001) })
	end
end

function Bounty.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "CaneSlam", 2)
	local g = FX.holder(scene.groundLayer, "GoldRing", 2)
	local boss = scene.hits[1].spot
	local land = 0.54
	scene.holdPose(1.05)
	FX.pop(h, "Gleam", p.glint, scene.onHero(Vector2.new(0.09, 0.5)), 0.06, { time = 0.35 })
	local tip = boss.feet - UDim2.fromScale(0, 0.012)
	local cane = FX.image("Cane", p.cane, 5, h)
	cane.AnchorPoint = feet
	cane.Position = tip - UDim2.fromScale(0, 0.23)
	FX.grow(cane, 0.2, 1.56, 0.29, Enum.EasingStyle.Back)
	FX.tweenLater(0.35, cane, land - 0.35, { Position = tip }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	FX.fade(cane, 0.24, land + 0.12)
	FX.pop(h, "Trail", p.drop, tip, 0.39, { from = 1.3, to = 1.8, time = 0.26, anchor = feet })
	FX.pop(h, "Smash", p.eruption, tip, land, { anchor = feet, time = 0.54 })
	FX.pop(g, "Ring", p.ring, tip, land, { from = 0.2, to = 2.3, time = 0.6 })
	FX.after(h, land, function()
		scene.impact(boss.center)
		scene.hits[1].land()
		scene.heal()
	end)
	for i, hit in scene.hits do
		if i == 1 then
			continue
		end
		local t = land + 0.035 + 0.38 * math.abs(hit.spot.center.X.Scale - boss.center.X.Scale)
		FX.pop(h, "Dust", p.dust, hit.spot.feet, t, { anchor = feet })
		FX.pop(h, "Spark", p.glint, hit.spot.center, t, { to = 1.55, time = 0.32 })
		FX.after(h, t, hit.land)
	end
end
return Bounty
