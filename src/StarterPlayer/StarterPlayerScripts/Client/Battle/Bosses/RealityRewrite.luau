--!strict
-- The Creator's drones split into four corners per target. The cage seals
-- before the damage event, then a single sweep breaks every lattice in turn.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)
local RealityRewrite = {}
local xy = UDim2.fromScale
local center = xy(0.5, 0.5)
local cyan = Color3.fromRGB(21, 228, 255)
local ice = Color3.fromRGB(201, 255, 255)
local colors = { cyan, ice, Color3.fromRGB(48, 143, 255) }
local LIFE = 2.43

local function scan(layer: Frame, art: FX.Piece, duration: number)
	local panel = FX.image("FillGrid", art, 3, layer)
	panel.Position = center
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(0.49, 0.22),
		NumberSequenceKeypoint.new(0.51, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Offset = Vector2.new(0, -0.51)
	gradient.Parent = panel
	FX.tween(gradient, duration, { Offset = Vector2.new(0, 0.51) }, Enum.EasingStyle.Linear)
	local half = xy(0, art.size.Y.Scale * 0.49)
	local bar = Kit.pixel(layer, center - half, 0.009, ice, 4)
	bar.Size = xy(art.size.X.Scale, 0.009)
	FX.tween(bar, duration, { Position = center + half }, Enum.EasingStyle.Linear)
	FX.tweenLater(duration, bar, 0.09, { BackgroundTransparency = 1 })
	return panel
end

function RealityRewrite.play(scene: FX.Scene, cast: Kit.Cast)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "RewriteSky", LIFE)
	local front = FX.holder(scene.effectLayer, "RealityRewrite", LIFE)
	Kit.wash(sky, Color3.fromRGB(1, 12, 35), 0.83, 1.77)
	scene.holdPose(1.48)
	local hand = scene.onHero(Vector2.new(-0.57, 0.59))
	local hub = hand - xy(0.054, 0.095)
	Kit.hold(front, "CommandNodes", Kit.sized(p.fan, 0.12), hub, 0, 0.59, { from = 0.1 })
	Kit.burst(front, hand, 0.11, colors, 12)

	-- A second, arena-sized grid projects behind Recalculate's targets.
	if cast.awakened then
		local grid = FX.image("Projection", Kit.sized(p.grid, 0.62), 2, sky)
		grid.Position = FX.middle(scene.targets) - xy(0, 0.145)
		grid.ImageTransparency = 0.59
		grid.Rotation = 45
		FX.grow(grid, 0.03, 1, 0.62)
		FX.tween(grid, 0.85, { Rotation = 0 })
		FX.fade(grid, 0.33, 1.28)
	end

	local n = #scene.hits
	for i, hit in scene.hits do
		local spot = hit.spot
		local lock = 0.67 + 0.045 * (i - 1)
		local breakAt = 1.27 + 0.115 * (i - 1)
		local height = math.clamp(spot.height * 1.14, 0.157, 0.235)
		local box = Kit.sized(p.frame, height)
		local carrier = Kit.follow(front, spot, breakAt)
		for j = 1, 4 do
			local sx = if j % 2 == 1 then -1 else 1
			local sy = if j <= 2 then -1 else 1
			local corner = xy(sx * box.size.X.Scale * 0.39, sy * height * 0.39)
			local launch = 0.18 + 0.038 * i + 0.019 * j
			FX.after(front, launch, function()
				local node = FX.image("Drone", Kit.sized(p.droneSide, 0.051), 5, front)
				local start = hub + xy(sx * 0.026, sy * 0.026)
				FX.travel(front, lock - launch, function(u)
					local bend = math.sin(math.pi * u)
					node.Position = FX.lerp(start, Kit.center(spot) + corner, u)
						+ xy(sx * 0.04 * bend, sy * 0.146 * bend - 0.09 * bend)
					node.Rotation = sy * 30 * bend
					if u > 0.63 then
						node.Image = p.drone.image
					end
					if u >= 1 then
						node:Destroy()
					end
				end)
			end)
		end

		FX.after(carrier, lock, function()
			local frame = FX.image("Cage", box, 2, carrier)
			frame.Position = center
			FX.grow(frame, 1.22, 1, 0.1)
			local panel = scan(carrier, Kit.sized(p.gridFrame, height), 0.29)
			FX.after(carrier, 0.34, function()
				frame:Destroy()
				panel.Image = p.grid.image
				FX.tween(panel, 0.12, { ImageColor3 = ice })
			end)
			FX.after(carrier, breakAt - lock - 0.08, function()
				FX.tween(panel, 0.08, { Size = xy(box.size.X.Scale * 0.48, height * 1.08) })
			end)
			FX.after(carrier, breakAt - lock, function()
				panel:Destroy()
			end)
		end)
		FX.after(front, breakAt, function()
			local pos = Kit.center(spot)
			FX.pop(
				front,
				"Fracture",
				Kit.sized(p.shatter, height * 1.5),
				pos,
				0,
				{ from = 0.48, time = 0.24, zIndex = 5 }
			)
			FX.pop(
				front,
				"Shards",
				Kit.sized(p.shards, height * 1.9),
				pos,
				0.075,
				{ from = 0.28, time = 0.46, rotation = 12 * i, zIndex = 6 }
			)
			Kit.burst(front, pos, height * 1.1, colors, 10)
			hit.land()
			if i == n then
				scene.impact(pos)
			end
		end)
	end
	-- Seal events precede every Hit. BattleView holds them in the support queue.
	FX.after(front, 0.67 + 0.045 * (n - 1), scene.heal)
end
return RealityRewrite
