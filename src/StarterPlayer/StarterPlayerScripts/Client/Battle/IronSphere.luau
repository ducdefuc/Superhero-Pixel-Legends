--!strict
-- Professor Magnet's Iron Sphere (a Big Secret set piece, 2026-12-13): he raises his hands (his
-- ultimate pose), his palms flare and the screen sinks into a violet veil. Magnetic waves ripple out
-- from his hands across the whole screen, and scrap metal is torn loose from every side: girders,
-- plates and twisted pieces fly in off the edges of the screen, spinning, to a point high over the
-- front enemies. They pack into a knot of scrap and then into the giant sphere (about 3.6 of his
-- heights), turning slowly as it gathers the last pieces. It rises a little, then slams down onto
-- the front enemies: the veil flashes, a violet flare and a flattened field ring burst on the
-- ground, every struck enemy takes its hit front to back, and the sphere bursts apart, scrap
-- flying out in arcs. The plates stay pinned at each struck enemy's boots over a violet ring while
-- it's held (BattleView's stun art). Then the veil lifts and his palms go dark. He stays in his
-- place. Pieces: from his redrawn sheet sphere, cluster, girder, bent, pile, shatter, scrapA to
-- scrapH; from his old sheet spark, fieldRing, flare, weight and bootRing (the stun art).

local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FX.Scene
type Spot = FX.Spot
type Piece = FX.Piece

local ASPECT = BattleLayout.ASPECT
local LIFETIME = 2.9
local POSE_TIME = 2.4
-- His hands in his ultimate pose (his widths across, heights up).
local HIGH_HAND = Vector2.new(0.42, 0.78)
local LOW_HAND = Vector2.new(0.42, 0.56)
-- The veil, how dark it settles, and the flash on the slam.
local VEIL = Color3.fromRGB(34, 6, 44)
local VEIL_TRANSPARENCY = 0.42
local FLASH = Color3.fromRGB(235, 200, 255)
local FLASH_TRANSPARENCY = 0.72
-- The magnetic waves: when each leaves his hands, how long it takes to cross the screen, and how
-- big the ring grows (times its own size).
local WAVES = { 0, 0.16, 0.32 }
local WAVE_TIME = 0.7
local WAVE_GROW = 2.4
-- The scrap: how many pieces fly in, from how far off (canvas widths), and when.
local SCRAPS = 16
local SCRAP_FROM = 0.75
local GATHER_FROM = 0.18
local GATHER_TO = 0.95
-- The knot of scrap forms at KNOT_AT, the sphere at SPHERE_AT, fully grown by GROWN_AT.
local KNOT_AT = 0.45
local SPHERE_AT = 0.7
local GROWN_AT = 1.0
-- Where it gathers: its lower edge this far (his heights) over the highest struck enemy's crown,
-- but its top (lifted) no closer to the canvas's top edge than TOP_MARGIN.
local OVER_ENEMIES = 0.15
local TOP_MARGIN = 0.04
-- It lifts this much (his heights) from LIFT_AT, then slams down by SLAM_AT, ending with its middle
-- this far up from the enemies' feet (its own heights).
local LIFT_AT = 1.05
local LIFT = 0.2
local DROP_AT = 1.22
local SLAM_AT = 1.42
local SLAM_UP = 0.32
-- After the front enemy's hit, each next one's comes this much later.
local HIT_GAP = 0.04
-- The scrap flying out when it bursts.
local BURST_SCRAPS = 12
local LIFT_VEIL = 2.05

local IronSphere = {}

local function onSpot(spot: Spot, at: Vector2): UDim2
	return FX.fromFeet(spot.feet, spot.height, at)
end

function IronSphere.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local random = Random.new()
	local sky = FX.holder(scene.groundLayer, "IronSphereSky", LIFETIME)
	local front = FX.holder(scene.effectLayer, "IronSphere", LIFETIME)
	scene.holdPose(POSE_TIME)
	local high = scene.onHero(HIGH_HAND)
	local low = scene.onHero(LOW_HAND)
	local palms = FX.lerp(high, low, 0.5)

	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)

	-- The veil, and the flash on the slam.
	local veil = FX.shade(sky, VEIL)
	FX.tween(veil, 0.3, { BackgroundTransparency = VEIL_TRANSPARENCY })
	FX.tweenLater(LIFT_VEIL, veil, 0.5, { BackgroundTransparency = 1 })
	local flash = FX.shade(sky, FLASH)
	FX.tweenLater(SLAM_AT, flash, 0.04, { BackgroundTransparency = FLASH_TRANSPARENCY })
	FX.tweenLater(SLAM_AT + 0.06, flash, 0.3, { BackgroundTransparency = 1 })

	-- His palms flare.
	for _, hand in { high, low } do
		FX.pop(front, "Palm", pieces.spark, hand, 0, { from = 0.4, to = 1.4, time = 0.5, zIndex = 5 })
		FX.pop(front, "Palm", pieces.spark, hand, SPHERE_AT, { from = 0.6, to = 1.4, time = 0.3, zIndex = 5 })
	end

	-- The magnetic waves ripple out across the screen.
	local field = pieces.fieldRing
	if field then
		for _, start in WAVES do
			FX.after(sky, start, function()
				local ring = FX.image("Wave", field, 3, sky)
				ring.Position = palms
				ring.ImageTransparency = 0.15
				FX.grow(ring, 0.15, WAVE_GROW, WAVE_TIME, Enum.EasingStyle.Quad)
				FX.tween(ring, WAVE_TIME, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end
	end

	if #order == 0 then
		return
	end

	-- Where the sphere gathers: high over the struck enemies.
	local left, right, crown, feetY = math.huge, -math.huge, math.huge, -math.huge
	for _, index in order do
		local spot = scene.targets[index]
		left = math.min(left, spot.feet.X.Scale)
		right = math.max(right, spot.feet.X.Scale)
		crown = math.min(crown, spot.feet.Y.Scale - spot.height)
		feetY = math.max(feetY, spot.feet.Y.Scale)
	end
	local sphere = pieces.sphere
	local half = if sphere then sphere.size.Y.Scale / 2 else height
	local middleX = (left + right) / 2
	local gather =
		UDim2.fromScale(middleX, math.max(TOP_MARGIN + half + LIFT * height, crown - OVER_ENEMIES * height - half))
	local lifted = gather - UDim2.fromScale(0, LIFT * height)
	local slammed = UDim2.fromScale(middleX, feetY - SLAM_UP * (if sphere then sphere.size.Y.Scale else height))
	local ground = UDim2.fromScale(middleX, feetY)

	-- Scrap torn loose from every side flies in, spinning.
	local scraps = {
		pieces.scrapA,
		pieces.scrapB,
		pieces.scrapC,
		pieces.scrapD,
		pieces.scrapE,
		pieces.scrapF,
		pieces.scrapG,
		pieces.scrapH,
		pieces.girder,
		pieces.bent,
		pieces.pile,
	}
	for k = 1, SCRAPS do
		local piece: Piece? = scraps[(k - 1) % #scraps + 1]
		if piece == nil then
			continue
		end
		local angle = (k / SCRAPS) * 2 * math.pi + random:NextNumber(-0.25, 0.25)
		local from = gather + UDim2.fromScale(math.cos(angle) * SCRAP_FROM, math.sin(angle) * SCRAP_FROM * ASPECT * 0.6)
		local delay = GATHER_FROM + (GATHER_TO - GATHER_FROM - 0.3) * (k - 1) / (SCRAPS - 1)
		FX.after(front, delay, function()
			local bit = FX.image("Scrap", piece, 4, front)
			bit.Position = from
			bit.Rotation = random:NextNumber(0, 360)
			local time = random:NextNumber(0.25, 0.35)
			FX.tween(bit, time, {
				Position = gather,
				Rotation = bit.Rotation + random:NextNumber(300, 540) * (if k % 2 == 0 then 1 else -1),
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tweenLater(time - 0.06, bit, 0.06, { ImageTransparency = 1 })
			SceneClock.delay(time, bit.Destroy, bit)
		end)
	end

	-- The knot of scrap, then the sphere, turning as it grows; it lifts, then slams down.
	local cluster = pieces.cluster
	if cluster then
		FX.after(front, KNOT_AT, function()
			local knot = FX.image("Knot", cluster, 4, front)
			knot.Position = gather
			FX.grow(knot, 0.3, 1.2, SPHERE_AT - KNOT_AT, Enum.EasingStyle.Back)
			FX.tween(knot, 0.5, { Rotation = -160 }, Enum.EasingStyle.Linear)
			FX.fade(knot, 0.15, SPHERE_AT - KNOT_AT)
		end)
	end
	if sphere then
		FX.after(front, SPHERE_AT, function()
			local ball = FX.image("Sphere", sphere, 4, front)
			ball.Position = gather
			local scale = FX.grow(ball, 0.35, 1, GROWN_AT - SPHERE_AT, Enum.EasingStyle.Back)
			FX.tween(ball, SLAM_AT - SPHERE_AT, { Rotation = -120 }, Enum.EasingStyle.Linear)
			FX.tweenLater(LIFT_AT - SPHERE_AT, ball, DROP_AT - LIFT_AT, { Position = lifted }, Enum.EasingStyle.Sine)
			FX.tweenLater(
				DROP_AT - SPHERE_AT,
				ball,
				SLAM_AT - DROP_AT,
				{ Position = slammed },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			-- It squashes on the ground and bursts.
			FX.tweenLater(SLAM_AT - SPHERE_AT, ball, 0.08, {
				Size = UDim2.fromScale(sphere.size.X.Scale * 1.15, sphere.size.Y.Scale * 0.8),
				Position = slammed + UDim2.fromScale(0, sphere.size.Y.Scale * 0.1),
			})
			FX.tweenLater(SLAM_AT - SPHERE_AT + 0.08, scale, 0.2, { Scale = 1.15 })
			FX.tweenLater(SLAM_AT - SPHERE_AT + 0.08, ball, 0.2, { ImageTransparency = 1 })
			SceneClock.delay(SLAM_AT - SPHERE_AT + 0.3, ball.Destroy, ball)
		end)
	end
	-- A ring of field round it while it gathers.
	if field then
		FX.after(sky, SPHERE_AT, function()
			local ring = FX.image("Field", field, 4, sky)
			ring.Position = gather
			ring.ImageTransparency = 0.3
			FX.grow(ring, 0.4, 0.75, GROWN_AT - SPHERE_AT, Enum.EasingStyle.Back)
			FX.tween(ring, DROP_AT - SPHERE_AT, { Rotation = 200 }, Enum.EasingStyle.Linear)
			FX.fade(ring, 0.12, DROP_AT - SPHERE_AT)
		end)
	end

	-- The slam: the flare and a flattened field ring on the ground, the scrap bursting out.
	FX.after(front, SLAM_AT, function()
		scene.impact(ground - UDim2.fromScale(0, height * 0.6))
		if field then
			local ring = FX.image("Shock", field, 6, sky)
			ring.Position = ground
			ring.Size = UDim2.fromScale(field.size.X.Scale, field.size.Y.Scale * 0.28)
			FX.grow(ring, 0.3, 1.5, 0.45, Enum.EasingStyle.Quad)
			FX.fade(ring, 0.3, 0.2)
		end
		for k = 1, BURST_SCRAPS do
			local side = if k % 2 == 0 then 1 else -1
			FX.arc(
				front,
				"Debris",
				scraps[(k - 1) % 8 + 1],
				slammed,
				ground + UDim2.fromScale(side * random:NextNumber(0.08, 0.3), random:NextNumber(-0.01, 0.03)),
				random:NextNumber(0.15, 0.32),
				random:NextNumber(0.5, 0.75),
				k * 0.012,
				random:NextNumber(-540, 540)
			)
		end
	end)
	FX.pop(front, "Flare", pieces.flare, ground - UDim2.fromScale(0, height * 0.4), SLAM_AT, {
		from = 0.5,
		to = 1.4,
		time = 0.45,
		zIndex = 5,
	})
	FX.pop(front, "Shatter", pieces.shatter, slammed, SLAM_AT + 0.05, { from = 0.6, to = 1.8, time = 0.45, zIndex = 5 })

	-- Each struck enemy's hit, front to back.
	for rank, index in order do
		local spot = scene.targets[index]
		local at = SLAM_AT + (rank - 1) * HIT_GAP
		FX.pop(front, "Clank", pieces.spark, onSpot(spot, Vector2.new(0, 0.15)), at, {
			from = 0.6,
			to = 1.8,
			time = 0.3,
			zIndex = 5,
		})
		FX.after(front, at, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
	FX.after(front, SLAM_AT + #order * HIT_GAP + 0.05, function()
		FX.landAll(scene)
	end)

	-- His palms go dark.
	for _, hand in { high, low } do
		FX.pop(front, "Dim", pieces.spark, hand, LIFT_VEIL, { from = 1, to = 0.3, time = 0.25, zIndex = 5 })
	end
end

return IronSphere
