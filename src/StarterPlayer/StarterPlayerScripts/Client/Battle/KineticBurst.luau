--!strict
-- A spear sweep feeds the raised shield. Its concentric pulses reach the
-- enemy line and the smaller violet sparks travel back to the other heroes.
local FX = require(script.Parent.FighterScene)
local Layout = require(script.Parent.BattleLayout)
local KineticBurst = {}

local VIOLET = Color3.fromRGB(173, 75, 255)
local LIGHT = Color3.fromRGB(235, 188, 255)

-- The radius is in canvas widths, like FX.length.
local function ring(layer: Frame, center: UDim2, from: number, to: number, time: number, color: Color3, width: number)
	local function size(radius: number): UDim2
		return UDim2.fromScale(2 * radius, 2 * radius * Layout.ASPECT)
	end
	local circle = Instance.new("Frame")
	circle.Name = "KineticRing"
	circle.BackgroundTransparency = 1
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = center
	circle.Size = size(from)
	circle.ZIndex = 2
	local curve = Instance.new("UICorner")
	curve.CornerRadius = UDim.new(0.5, 0)
	curve.Parent = circle
	local edge = Instance.new("UIStroke")
	edge.Color = color
	edge.Thickness = math.max(1, layer.AbsoluteSize.Y * width)
	edge.Parent = circle
	circle.Parent = layer
	FX.tween(circle, time, { Size = size(to) }, Enum.EasingStyle.Linear)
	FX.tween(edge, time * 0.42, { Transparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, time * 0.58)
	FX.after(layer, time, function()
		circle:Destroy()
	end)
end

function KineticBurst.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "KineticBurst", 2.85)
	local ground = FX.holder(scene.groundLayer, "KineticGround", 2.85)
	local h = scene.hero.height
	local flyer = FX.flyer(layer, scene.poses.idle, scene.home())
	scene.setHidden(true, flyer)
	local feet = FX.fromFeet(FX.strikeFeet(scene, scene.targets[1], 0), h, Vector2.new(-0.51, 0))
	local core = FX.fromFeet(feet, h, Vector2.new(0.4, 0.53))
	local unit = h / Layout.ASPECT
	FX.hop(flyer, feet, 0.35, h * 0.42)
	FX.after(layer, 0.25, function()
		FX.showPose(flyer, scene.poses.attack)
		FX.pop(layer, "SpearSweep", p.sweep, core, 0, { time = 0.36, rotation = -15, zIndex = 5 })
	end)
	FX.pop(ground, "Dust", p.dust, feet, 0.34, { time = 0.52, anchor = Vector2.new(0.5, 1) })
	FX.after(layer, 0.49, function()
		FX.showPose(flyer, scene.poses.ultimate)
		ring(layer, core, unit * 1.15, unit * 0.23, 0.36, VIOLET, 0.009)
		ring(layer, core, unit * 0.87, unit * 0.25, 0.36, LIGHT, 0.004)
	end)
	for i = 1, 8 do
		local theta = i * math.pi / 4
		local start = core + UDim2.fromScale(math.cos(theta) * unit * 0.96, math.sin(theta) * h * 0.96)
		FX.after(layer, 0.47 + i * 0.018, function()
			local spark = FX.image("Charge", p.spark, 5, layer)
			spark.ImageColor3 = LIGHT
			spark.Position = start
			spark.Rotation = FX.angle(layer, start, core)
			FX.tween(spark, 0.24, { Position = core }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(spark, 0.08, 0.21)
		end)
	end
	local radius = unit
	for _, hit in scene.hits do
		radius = math.max(radius, FX.length(layer, core, hit.spot.center))
	end
	radius += unit * 0.27
	local release = 0.86
	local duration = 0.71
	FX.after(layer, release, function()
		scene.impact(core)
		scene.heal()
		FX.pop(layer, "Shield", p.guard, core, 0, { time = 0.29, from = 0.97, to = 1.13, zIndex = 6 })
		ring(layer, core, 0, radius, duration, VIOLET, 0.017)
		ring(layer, core, 0, radius, duration, LIGHT, 0.005)
		FX.after(layer, 0.1, function()
			ring(layer, core, 0, radius, duration, VIOLET, 0.007)
		end)
		local arc = FX.image("KineticFront", p.wave, 3, layer)
		arc.ImageColor3 = VIOLET
		arc.Position = core
		arc.AnchorPoint = Vector2.new(0.96, 0.5)
		FX.tween(arc, duration, { Position = core + UDim2.fromScale(radius, 0) }, Enum.EasingStyle.Linear)
		FX.fade(arc, 0.22, duration - 0.22)
		for _, ally in scene.allies do
			local spark = FX.image("Energy", p.spark, 4, layer)
			spark.ImageColor3 = LIGHT
			spark.Position = core
			spark.Rotation = FX.angle(layer, core, ally.center)
			FX.tween(spark, 0.39, { Position = ally.center })
			FX.fade(spark, 0.09, 0.34)
			FX.after(layer, 0.39, function()
				ring(layer, ally.center, 0, unit * 0.65, 0.32, LIGHT, 0.005)
			end)
		end
	end)
	for _, hit in scene.hits do
		local at = release + duration * FX.length(layer, core, hit.spot.center) / radius
		FX.after(layer, at, function()
			hit.land()
			FX.pop(layer, "PulseHit", p.burst, hit.spot.center, 0, { time = 0.36, zIndex = 5 })
		end)
	end
	FX.after(layer, 1.69, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.39, h * 0.42)
	end)
	FX.after(layer, 2.11, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end
return KineticBurst
