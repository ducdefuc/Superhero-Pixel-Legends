--!strict
-- Red Skeleton's Cube Surge (designed by Codex, batch 9): he floats in his ultimate pose with the
-- blue cube held up in one hand. Three glints rise from his open palm into the cube while a tilted
-- ring turns behind it and tightens. Then, four times, the cube flashes and sheds a solid copy that
-- swings up over the team and flies to a point above that hit's enemy (the one with the least HP
-- left), leaving two fading echoes. Over the enemy it splits into four small cubes that jump out
-- to the corners of a square and snap shut on it: that hit, with a white-blue burst, four glints
-- kicking back out and a blue lattice flashing under its feet. The fourth (last) hit is the wider
-- square, the bigger burst and lattice, and the impact. Then the ring pinches into the cube and a
-- last glint drops back into his palm. Hits on the same enemy close a fresh square each time.
-- Pieces: glint, ring, cube, burst, lattice.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- The held cube and his open palm in his ultimate pose (his widths across, heights up).
local CUBE_HAND = Vector2.new(0.5, 0.96)
local PALM = Vector2.new(-0.42, 0.62)
-- The charge: glints leave the palm at these times and take GLINT_TIME to reach the cube; the ring
-- turns a quarter and tightens to RING_TIGHT of its size by CHARGE_TIME.
local GLINTS = { 0.02, 0.12, 0.22 }
local GLINT_TIME = 0.16
local CHARGE_TIME = 0.38
local RING_TIGHT = 0.42 / 0.96
-- The hits: the first at FIRST_HIT, then HIT_GAP apart. Each cube is released RELEASE before its
-- hit, flies up over the team (UP_TIME) then on to the enemy, and splits SPLIT before the hit.
local FIRST_HIT = 0.72
local HIT_GAP = 0.3
local RELEASE = 0.34
local UP_TIME = 0.11
local SPLIT = 0.09
local SPREAD_TIME = 0.025
-- The flying cube clears the team's highest head by OVER_TEAM and stops ABOVE over the enemy's middle
-- (hero heights).
local OVER_TEAM = 0.3
local ABOVE = 0.78
-- The square's corners, across and up from the enemy's middle (hero heights), and the corner cubes'
-- size against the cube piece (0.54 tall): normal, then the finisher.
local CORNER = Vector2.new(0.52, 0.39)
local FINAL_CORNER = Vector2.new(0.68, 0.51)
local CORNER_SIZE = 0.28 / 0.54
local FINAL_CORNER_SIZE = 0.36 / 0.54
local ECHO_SIZE = 0.38 / 0.54
-- The burst against its piece (1.15 tall) and the lattice (1.6 long) on a normal hit; the lattice
-- is squashed flat to these heights (hero heights).
local BURST = 0.88 / 1.15
local LATTICE = 1.24 / 1.6
local LATTICE_TALL = 0.22
local FINAL_LATTICE_TALL = 0.28
-- The close: no earlier than CLOSE_AT, CLOSE_TIME long.
local CLOSE_AT = 1.3
local CLOSE_TIME = 0.36

local CubeSurge = {}

local function scaled(piece: Piece, scale: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
end

-- `point` moved `across` and `up` hero heights (forward and up are plus).
local function offset(point: UDim2, height: number, across: number, up: number): UDim2
	return FighterScene.fromFeet(point, height, Vector2.new(across, up))
end

-- A piece at `scale` of its size flying from `from` to `to` over `duration` after `delay`, gone as it
-- gets there.
local function fly(
	holder: Frame,
	name: string,
	piece: Piece?,
	from: UDim2,
	to: UDim2,
	delay: number,
	duration: number,
	scale: number,
	zIndex: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image(name, piece, zIndex, holder)
		label.Position = from
		label.Size = scaled(piece, scale)
		FighterScene.tween(label, duration, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(duration, label.Destroy, label)
	end)
end

-- A still copy of the cube at `at` that fades out: the flying cube's echo.
local function echo(holder: Frame, cube: Piece?, at: UDim2, delay: number)
	if cube == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image("Echo", cube, 3, holder)
		label.Position = at
		label.Size = scaled(cube, ECHO_SIZE)
		label.ImageTransparency = 0.4
		FighterScene.tween(label, 0.14, { ImageTransparency = 1 }, Enum.EasingStyle.Linear)
		task.delay(0.14, label.Destroy, label)
	end)
end

function CubeSurge.play(scene: Scene)
	local pieces = scene.pieces
	local hits = scene.hits
	local height = scene.hero.height
	local count = math.min(#hits, 4)
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local closeAt = math.max(CLOSE_AT, lastHit + 0.16)
	local doneTime = closeAt + CLOSE_TIME
	local holder = FighterScene.holder(scene.effectLayer, "CubeSurge", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "CubeSurgeFloor", doneTime + 0.3)
	local cubeAt = scene.onHero(CUBE_HAND)
	local palm = scene.onHero(PALM)
	scene.holdPose(doneTime)

	-- The charge: glints rise from the palm into the cube.
	for _, at in GLINTS do
		fly(holder, "Charge", pieces.glint, palm, cubeAt, at, GLINT_TIME, 0.7, 5)
	end
	FighterScene.pop(
		holder,
		"Charged",
		pieces.glint,
		cubeAt,
		CHARGE_TIME - 0.06,
		{ from = 0.4, to = 1, time = 0.2, zIndex = 5 }
	)

	-- The tilted ring behind the cube turns a quarter and tightens, holds, and pinches into the cube.
	local ring = pieces.ring
	if ring then
		FighterScene.after(ground, 0, function()
			local label = FighterScene.image("Ring", ring, 2, ground)
			label.Position = cubeAt
			label.ImageTransparency = 0.15
			local scale = FighterScene.grow(label, 1, RING_TIGHT, CHARGE_TIME, Enum.EasingStyle.Quad)
			FighterScene.tween(label, CHARGE_TIME, { Rotation = 90 }, Enum.EasingStyle.Quad)
			FighterScene.tweenLater(
				closeAt,
				scale,
				CLOSE_TIME,
				{ Scale = 0 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			FighterScene.tweenLater(closeAt, label, CLOSE_TIME, { Rotation = 180 }, Enum.EasingStyle.Quad)
			task.delay(doneTime, label.Destroy, label)
		end)
	end

	-- The team's highest head, for the cubes to swing over.
	local top = scene.hero.feet.Y.Scale - height
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end

	local cube = pieces.cube
	for k = 1, count do
		local hit = hits[k]
		local spot = hit.spot
		local last = k == count
		local landAt = FIRST_HIT + (k - 1) * HIT_GAP
		local release = landAt - RELEASE
		local splitAt = landAt - SPLIT
		local middle = spot.center
		local above = offset(middle, height, 0, ABOVE)
		local apex =
			UDim2.fromScale((cubeAt.X.Scale + above.X.Scale) / 2, math.min(top - OVER_TEAM * height, above.Y.Scale))

		-- The held cube flashes as it sheds the copy.
		FighterScene.pop(
			holder,
			"Shed",
			pieces.glint,
			cubeAt,
			release,
			{ from = 0.5, to = 1.1, time = 0.16, zIndex = 5 }
		)

		-- The copy swings up over the team, then on to its enemy, leaving two echoes.
		if cube then
			FighterScene.after(holder, release, function()
				local label = FighterScene.image("Cube", cube, 4, holder)
				label.Position = cubeAt
				FighterScene.tween(label, UP_TIME, { Position = apex }, Enum.EasingStyle.Quad)
				FighterScene.tween(label, UP_TIME, { Rotation = -45 }, Enum.EasingStyle.Linear)
				local onward = splitAt - release - UP_TIME
				FighterScene.tweenLater(
					UP_TIME,
					label,
					onward,
					{ Position = above, Rotation = 0 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				task.delay(splitAt - release, label.Destroy, label)
			end)
			echo(holder, cube, apex, release + UP_TIME)
			echo(
				holder,
				cube,
				FighterScene.lerp(apex, above, 0.5),
				release + UP_TIME + (splitAt - release - UP_TIME) / 2
			)
		end

		-- It splits into four corners that jump out and snap shut on the enemy.
		local corner = if last then FINAL_CORNER else CORNER
		local cornerSize = if last then FINAL_CORNER_SIZE else CORNER_SIZE
		if cube then
			for _, sign in { Vector2.new(-1, 1), Vector2.new(1, 1), Vector2.new(-1, -1), Vector2.new(1, -1) } do
				FighterScene.after(holder, splitAt, function()
					local label = FighterScene.image("Corner", cube, 4, holder)
					label.Position = above
					label.Size = scaled(cube, cornerSize)
					local out = offset(middle, height, sign.X * corner.X, sign.Y * corner.Y)
					FighterScene.tween(label, SPREAD_TIME, { Position = out }, Enum.EasingStyle.Linear)
					FighterScene.tweenLater(
						SPREAD_TIME,
						label,
						SPLIT - SPREAD_TIME,
						{ Position = middle },
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.In
					)
					task.delay(SPLIT, label.Destroy, label)
				end)
			end
		end

		-- The square shuts: the hit, a burst, glints kicking back out and a lattice under the feet.
		FighterScene.after(holder, landAt, function()
			hit.land()
			if last then
				scene.impact(middle)
			end
		end)
		FighterScene.pop(holder, "Burst", pieces.burst, middle, landAt, {
			from = 0.3,
			to = if last then 1 else BURST,
			time = if last then 0.32 else 0.22,
			zIndex = 5,
		})
		for _, sign in { Vector2.new(-1, 1), Vector2.new(1, 1), Vector2.new(-1, -1), Vector2.new(1, -1) } do
			local out = offset(middle, height, sign.X * corner.X, sign.Y * corner.Y)
			fly(holder, "Kick", pieces.glint, middle, out, landAt, 0.2, 0.6, 5)
		end
		local lattice = pieces.lattice
		if lattice then
			FighterScene.after(ground, landAt, function()
				local label = FighterScene.image("Lattice", lattice, 1, ground)
				label.Position = spot.feet
				local long = if last then 1 else LATTICE
				local tall = (if last then FINAL_LATTICE_TALL else LATTICE_TALL) * height
				label.Size = UDim2.fromScale(lattice.size.X.Scale * long, tall)
				FighterScene.grow(label, 0.5, 1, 0.08, Enum.EasingStyle.Back)
				FighterScene.fade(label, 0.14, 0.12)
				task.delay(0.26, label.Destroy, label)
			end)
		end
	end

	-- The close: a last glint drops back into his palm.
	fly(holder, "Return", pieces.glint, cubeAt, palm, closeAt, CLOSE_TIME * 0.6, 0.8, 5)
	FighterScene.pop(
		holder,
		"Wink",
		pieces.glint,
		palm,
		closeAt + CLOSE_TIME * 0.6,
		{ from = 0.8, to = 0.3, time = 0.14, zIndex = 5 }
	)
	FighterScene.after(holder, lastHit, function()
		FighterScene.landAll(scene)
	end)
end

return CubeSurge
