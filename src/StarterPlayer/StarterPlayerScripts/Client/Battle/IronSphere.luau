--!strict
-- Professor Magnet's Iron Sphere (designed by Codex, batch 8): his palms light and pull loose scrap
-- in from above and below his hands; it packs into a loose bundle, a small ball and then the full
-- scrap sphere, spinning, in front of him. He hoists it over the team and over the front of the
-- enemy line, a violet field ring turning behind it. Then he reverses its spin and it flattens into
-- a disc that feeds two steel plates out over each enemy there, and the disc pinches out. The
-- plates drop onto each enemy's boots in turn, front to back: that enemy's hit and stun. The front
-- pair lands with a big violet flare (the impact), the others with a spark. The plates stay
-- pinned at the enemy's boots over a violet ring while it's stunned (FighterView.setStunned).
-- Pieces: spark, flatScrap, uprightScrap, bundle, smallSphere, sphereA to sphereD, fieldRing,
-- weight, bootRing, flare (the plates and ring left on a stunned enemy are drawn by BattleView).

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- His hands in his ultimate pose (his widths across, heights up).
local HIGH_HAND = Vector2.new(0.42, 0.78)
local LOW_HAND = Vector2.new(0.42, 0.56)
-- The sphere forms this far ahead of his hands (hero heights).
local FORM_AHEAD = 0.4
-- When the scrap meets as a bundle, packs into a small ball, becomes the sphere and starts its
-- hoist; it hangs over the enemies at HOVER_AT and flattens into the disc at DISC_AT.
local BUNDLE_AT = 0.2
local PACK_AT = 0.29
local SPHERE_AT = 0.36
local HOVER_AT = 0.78
local SPREAD_AT = 0.87
local PINCH_AT = 0.94
-- The sphere's frames turn every SPIN seconds.
local SPIN = 0.06
-- It clears the team's heads by this much on the way (its lower edge) and hangs this far over the
-- highest enemy crown (its middle), hero heights.
local OVER_TEAM = 0.18
local OVER_ENEMIES = 0.8
-- The disc against the sphere's own size, and the flat field ring against its own.
local DISC = Vector2.new(1.38 / 1.26, 0.24 / 1.26)
local FLAT_RING = 0.3 / 1.55
-- The plates: they wait this high over an enemy's feet, then drop DROP_TIME before its hit to sit
-- this far out either side of its feet and up (its heights, matching FighterView's stun weights).
local WAIT_UP = 0.48
local SEAT_OUT = 0.26
local SEAT_UP = 0.14
local DROP_TIME = 0.07
-- The hits: the first when the disc pinches out, then HIT_GAP apart.
local HIT_GAP = 0.07
local LATER_SPARK = 0.46 / 0.28

local IronSphere = {}

local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

local function sized(piece: Piece, x: number, y: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * x, piece.size.Y.Scale * y)
end

function IronSphere.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local high = scene.onHero(HIGH_HAND)
	local low = scene.onHero(LOW_HAND)
	local form = FighterScene.lerp(high, low, 0.5) + UDim2.fromScale(FORM_AHEAD * height / ASPECT, 0)

	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	local lastHit = PINCH_AT + math.max(0, count - 1) * HIT_GAP
	local dimAt = math.max(1.38, lastHit + 0.1)
	local doneTime = dimAt + 0.46
	local holder = FighterScene.holder(scene.effectLayer, "IronSphere", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "IronSphereField", doneTime + 0.3)
	scene.holdPose(doneTime)

	-- His palms light, and three plates apiece fly in from short arcs above and below his hands.
	for _, hand in { high, low } do
		FighterScene.pop(holder, "Palm", pieces.spark, hand, 0, { from = 0.4, to = 1, time = 0.36, zIndex = 5 })
	end
	for k = 1, 6 do
		local fromHigh = k <= 3
		local hand = if fromHigh then high else low
		local spread = ((k - 1) % 3 - 1) * 0.22
		local start = hand
			+ UDim2.fromScale(
				spread * height / ASPECT,
				(if fromHigh then -0.24 else 0.2) * height - math.abs(spread) * 0.2 * height
			)
		local piece = if k % 2 == 0 then pieces.uprightScrap else pieces.flatScrap
		if piece then
			FighterScene.after(holder, 0.02 * k, function()
				local label = FighterScene.image("Scrap", piece, 4, holder)
				label.Position = start
				label.Rotation = 40 * k
				local time = BUNDLE_AT - 0.02 * k
				FighterScene.tween(
					label,
					time,
					{ Position = form, Rotation = 40 * k + 180 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				task.delay(time, label.Destroy, label)
			end)
		end
	end
	-- It packs: the loose bundle, the small ball, then the sphere.
	for _, step in { { pieces.bundle, BUNDLE_AT, PACK_AT }, { pieces.smallSphere, PACK_AT, SPHERE_AT } } do
		local piece: Piece?, from: number, to: number = step[1], step[2], step[3]
		if piece then
			FighterScene.after(holder, from, function()
				local label = FighterScene.image("Pack", piece, 4, holder)
				label.Position = form
				label.Size = sized(piece, 0.8, 0.8)
				FighterScene.tween(label, to - from, { Size = piece.size, Rotation = 60 }, Enum.EasingStyle.Back)
				task.delay(to - from, label.Destroy, label)
			end)
		end
	end
	local frames = {}
	for _, name in { "sphereA", "sphereB", "sphereC", "sphereD" } do
		local piece = pieces[name]
		if piece then
			table.insert(frames, piece)
		end
	end
	if count == 0 or #frames == 0 then
		return
	end
	local sphere = frames[1]

	-- Where it hangs: over the middle of the struck enemies, OVER_ENEMIES over the highest crown,
	-- on its way clearing the team's heads.
	local left, right, crown = math.huge, -math.huge, math.huge
	for _, index in order do
		local spot = scene.targets[index]
		left = math.min(left, spot.feet.X.Scale)
		right = math.max(right, spot.feet.X.Scale)
		crown = math.min(crown, spot.feet.Y.Scale - spot.height)
	end
	local hover = UDim2.fromScale((left + right) / 2, crown - OVER_ENEMIES * height)
	local top = form.Y.Scale
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local radius = sphere.size.Y.Scale / 2
	local apex =
		UDim2.fromScale((form.X.Scale + hover.X.Scale) / 2, math.min(top - OVER_TEAM * height - radius, hover.Y.Scale))
	local hoistHalf = (HOVER_AT - SPHERE_AT) / 2

	-- The sphere: spinning frames, hoisted over to hang there, then flattened into the disc,
	-- spinning the other way, that pinches out.
	FighterScene.pop(holder, "Hoist", pieces.spark, high, SPHERE_AT, { from = 0.6, to = 1.4, time = 0.25, zIndex = 5 })
	FighterScene.pop(holder, "Reverse", pieces.spark, low, HOVER_AT, { from = 0.6, to = 1.4, time = 0.25, zIndex = 5 })
	FighterScene.after(holder, SPHERE_AT, function()
		local label = FighterScene.image("Sphere", sphere, 4, holder)
		label.Position = form
		label.Size = sized(sphere, 0.9, 0.9)
		FighterScene.tween(label, 0.08, { Size = sphere.size }, Enum.EasingStyle.Back)
		FighterScene.tween(label, hoistHalf, { Position = apex }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		FighterScene.tweenLater(
			hoistHalf,
			label,
			hoistHalf,
			{ Position = hover },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut
		)
		FighterScene.tweenLater(HOVER_AT - SPHERE_AT, label, 0.06, { Size = sized(sphere, DISC.X, DISC.Y) })
		FighterScene.tweenLater(SPREAD_AT - SPHERE_AT, label, PINCH_AT - SPREAD_AT, {
			Size = UDim2.fromScale(0, sphere.size.Y.Scale * DISC.Y),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.spawn(function()
			local step = 0
			while label.Parent do
				step += 1
				local reversed = SPHERE_AT + step * SPIN >= HOVER_AT
				label.Image = frames[((if reversed then -step else step) % #frames) + 1].image
				task.wait(SPIN)
			end
		end)
		task.delay(PINCH_AT - SPHERE_AT, label.Destroy, label)
	end)
	local field = pieces.fieldRing
	if field then
		FighterScene.after(ground, SPHERE_AT, function()
			local label = FighterScene.image("Field", field, 2, ground)
			label.Position = form
			label.ImageTransparency = 0.25
			label.Size = sized(field, 0.6, 0.6)
			FighterScene.tween(label, 0.12, { Size = field.size }, Enum.EasingStyle.Back)
			FighterScene.tween(label, hoistHalf, { Position = apex }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			FighterScene.tweenLater(
				hoistHalf,
				label,
				hoistHalf,
				{ Position = hover },
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut
			)
			FighterScene.tween(label, HOVER_AT - SPHERE_AT, { Rotation = 180 }, Enum.EasingStyle.Linear)
			FighterScene.tweenLater(HOVER_AT - SPHERE_AT, label, 0.08, {
				Size = sized(field, 1, FLAT_RING),
				Rotation = 0,
			})
			FighterScene.tweenLater(dimAt - SPHERE_AT, label, 0.4, { ImageTransparency = 1 })
			task.delay(dimAt - SPHERE_AT + 0.4, label.Destroy, label)
		end)
	end

	-- Two plates per enemy: fed out of the disc, they wait over it and drop onto its boots on its hit.
	local weight = pieces.weight
	for rank, index in order do
		local spot = scene.targets[index]
		local hitAt = PINCH_AT + (rank - 1) * HIT_GAP
		if weight then
			for _, side in { -1, 1 } do
				FighterScene.after(holder, HOVER_AT, function()
					local label = FighterScene.image("Weight", weight, 4, holder)
					label.Position = hover
					label.Size = sized(weight, 0.4, 0.4)
					label.Rotation = if side < 0 then 90 else -90
					FighterScene.tween(label, SPREAD_AT - HOVER_AT, {
						Position = onSpot(spot, Vector2.new(side * SEAT_OUT * 1.3, WAIT_UP)),
						Size = weight.size,
						Rotation = if side < 0 then 0 else 180,
					}, Enum.EasingStyle.Back)
					FighterScene.tweenLater(hitAt - DROP_TIME - HOVER_AT, label, DROP_TIME, {
						Position = onSpot(spot, Vector2.new(side * SEAT_OUT, SEAT_UP)),
					}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					task.delay(hitAt - HOVER_AT, label.Destroy, label)
				end)
			end
		end
		FighterScene.after(holder, hitAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if rank == 1 then
				scene.impact(onSpot(spot, Vector2.new(0, 0.25)))
			end
			if rank == count then
				FighterScene.landAll(scene)
			end
		end)
		if rank == 1 then
			FighterScene.pop(holder, "Press", pieces.flare, onSpot(spot, Vector2.new(0, 0.2)), hitAt, {
				from = 0.4,
				to = 1,
				time = 0.4,
				zIndex = 5,
			})
		else
			FighterScene.pop(holder, "Clank", pieces.spark, onSpot(spot, Vector2.new(0, 0.12)), hitAt, {
				from = 0.5,
				to = LATER_SPARK,
				time = 0.25,
				zIndex = 5,
			})
		end
	end

	-- His upper palm dims first; a last glint drops to his lower palm and both go dark.
	FighterScene.pop(holder, "Dim", pieces.spark, high, dimAt, { from = 1, to = 0.3, time = 0.2, zIndex = 5 })
	local spark = pieces.spark
	if spark then
		FighterScene.after(holder, dimAt + 0.12, function()
			local label = FighterScene.image("Drop", spark, 5, holder)
			label.Position = high
			label.Size = sized(spark, 0.6, 0.6)
			FighterScene.tween(label, 0.16, { Position = low }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FighterScene.tweenLater(0.16, label, 0.14, { Size = UDim2.fromScale(0, 0) })
			task.delay(0.3, label.Destroy, label)
		end)
	end
end

return IronSphere
