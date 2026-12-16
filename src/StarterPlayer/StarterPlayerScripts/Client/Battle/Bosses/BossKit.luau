--!strict
-- What the Origin and World Boss scenes share (OriginScenes). Each is drawn right to left: the boss stands on
-- the right and his ultimate crosses to the squad on the left. Like the Celestials' scenes, the
-- server's hits wait for the scene, which lands each one (hit.land) when its animation gets there.

local FX = require(script.Parent.Parent.FighterScene)
local SceneClock = require(script.Parent.Parent.SceneClock)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT

local BossKit = {}

-- `awakened`: the boss's twist is active (half HP for Origin, a timed change for World).
export type Cast = { awakened: boolean, count: number }

local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear

-- A piece at `height` canvas heights, its shape kept.
function BossKit.sized(piece: FX.Piece, height: number): FX.Piece
	return { image = piece.image, size = xy(height * piece.size.X.Scale / piece.size.Y.Scale, height) }
end

-- A square of color `height` canvas heights tall: a mote, an ember or a spark.
function BossKit.pixel(layer: Frame, at: UDim2, height: number, color: Color3, zIndex: number): Frame
	local part = Instance.new("Frame")
	part.Name = "Mote"
	part.BorderSizePixel = 0
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.BackgroundColor3 = color
	part.Position = at
	part.Size = xy(height / ASPECT, height)
	part.ZIndex = zIndex
	part.Parent = layer
	return part
end

-- Sparks flying out from `at` in every direction, `radius` canvas heights.
function BossKit.burst(layer: Frame, at: UDim2, radius: number, colors: { Color3 }, count: number)
	for j = 1, count do
		local degrees = j * 360 / count + 11
		local angle = math.rad(degrees)
		local spark = BossKit.pixel(layer, at, 0.008, colors[j % #colors + 1], 6)
		spark.Size = xy(radius * 0.12 / ASPECT, 0.007)
		spark.Rotation = degrees
		FX.tween(spark, 0.2 + j % 3 * 0.06, {
			Position = at + xy(math.cos(angle) * radius / ASPECT, math.sin(angle) * radius),
			BackgroundTransparency = 1,
			Size = xy(0, 0.003),
		})
	end
end

-- Embers drifting up out of a box round `at` (`spread`: its half width and half height, in canvas
-- heights), from `delay` on.
function BossKit.embers(layer: Frame, at: UDim2, spread: Vector2, count: number, colors: { Color3 }, delay: number)
	for j = 1, count do
		-- The golden angle scatters them evenly without a pattern.
		local x = ((j * 0.618) % 1 * 2 - 1) * spread.X / ASPECT
		local y = ((j * 0.347) % 1 * 2 - 1) * spread.Y
		local height = if j % 4 == 0 then 0.009 else 0.005
		FX.after(layer, delay + (j % 7) * 0.05, function()
			local ember = BossKit.pixel(layer, at + xy(x, y), height, colors[j % #colors + 1], 5)
			ember.BackgroundTransparency = 0.15
			FX.tween(ember, 0.7 + j % 3 * 0.15, {
				Position = at + xy(x - 0.01, y - 0.09 - (j % 5) * 0.02),
				BackgroundTransparency = 1,
			}, linear)
		end)
	end
end

-- A piece that shows at `at` after `delay` for `life` seconds: it pops in from `from` of its size,
-- turns `spin` degrees meanwhile, and shrinks and fades in its last `out` seconds.
function BossKit.hold(
	layer: Frame,
	name: string,
	piece: FX.Piece?,
	at: UDim2,
	delay: number,
	life: number,
	options: { from: number?, spin: number?, out: number?, zIndex: number? }?
)
	if piece == nil then
		return
	end
	local settings = options or {}
	FX.after(layer, delay, function()
		local label = FX.image(name, piece, settings.zIndex or 3, layer)
		label.Position = at
		local out = settings.out or 0.16
		local scale = FX.grow(label, settings.from or 0.3, 1, math.min(0.2, life * 0.3), Enum.EasingStyle.Back)
		if settings.spin then
			FX.tween(label, life, { Rotation = settings.spin }, linear)
		end
		FX.tweenLater(life - out, scale, out, { Scale = 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(label, out, life - out)
		SceneClock.delay(life, label.Destroy, label)
	end)
end

-- A wash over the arena behind the fighters, from the start of the scene to `stop`.
function BossKit.wash(layer: Frame, color: Color3, darkness: number, stop: number)
	local shade = FX.shade(layer, color)
	shade.Size = xy(4, 1)
	shade.Position = xy(-1.5, 0)
	FX.tween(shade, 0.26, { BackgroundTransparency = 1 - darkness })
	FX.tweenLater(stop, shade, 0.5, { BackgroundTransparency = 1 })
end

-- The share of the way from `from` to `to` (in x) at which a line crossing the arena reaches `x`.
function BossKit.share(from: UDim2, to: UDim2, x: number): number
	local span = from.X.Scale - to.X.Scale
	if math.abs(span) < 1e-4 then
		return 0
	end
	return math.clamp((from.X.Scale - x) / span, 0, 1)
end

-- The middle height of the targets' centers, and the x of the front one (nearest the boss) and of
-- the back one.
function BossKit.line(scene: FX.Scene): (number, number, number)
	local y, front, back = 0, -math.huge, math.huge
	for _, spot in scene.targets do
		y += spot.center.Y.Scale
		front = math.max(front, spot.center.X.Scale)
		back = math.min(back, spot.center.X.Scale)
	end
	if #scene.targets == 0 then
		return 0.6, 0.4, 0.2
	end
	return y / #scene.targets, front, back
end

-- A target can finish a dash after the cut-in. Keep its effects in canvas
-- units, centered on the moving fighter until the attack lands.
function BossKit.center(spot: FX.Spot): UDim2
	local root = spot.root
	return if root and root.Parent then root.Position - xy(0, spot.height / 2) else spot.center
end

function BossKit.follow(layer: Frame, spot: FX.Spot, duration: number): Frame
	local carrier = Instance.new("Frame")
	carrier.Name = "TrackedTarget"
	carrier.BackgroundTransparency = 1
	carrier.AnchorPoint = Vector2.new(0.5, 0.5)
	carrier.Size = xy(1, 1)
	carrier.Parent = layer
	FX.travel(carrier, duration, function()
		carrier.Position = BossKit.center(spot)
	end)
	return carrier
end

return BossKit
