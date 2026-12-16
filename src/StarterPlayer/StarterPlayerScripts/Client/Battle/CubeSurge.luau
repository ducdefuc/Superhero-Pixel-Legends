--!strict
-- Red Skeleton's Cube Surge (Claude, 2026-12-13, on the owner's note: he doesn't throw the cube any
-- more, he shoots beams from his gun). He raises the cube in his ultimate pose: it flashes twice and
-- three sparks run down from it into the gun at his side, which flares. He snaps the gun up into his
-- aiming pose and fires three beams, one after another, at the enemy with the most HP: each one a
-- long blue beam from the muzzle to that enemy's middle (behind his teammates) that snaps on and
-- thins out, a muzzle flare that kicks his arm back, and a burst on the enemy (that hit). The last
-- beam is the thickest, its burst the big one with sparks, and the impact. Then he gives the order:
-- a blue star pops over every hero's head (the team's Might), and he lowers the gun.
-- Pieces (his redrawn sheet): spark, flare, beam, burst.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- The held cube and the gun at his side in his ultimate pose (his widths across, heights up).
local CUBE = Vector2.new(0.58, 0.83)
local SIDE_GUN = Vector2.new(-0.67, 0.27)
-- The muzzle in his aiming pose (hero heights forward and up from his feet).
local MUZZLE = Vector2.new(0.43, 0.65)
-- The charge: the cube flashes at these times; sparks leave it at these and take SPARK_TIME to
-- reach the gun, which flares at GUN_FLARE. He brings the gun up at AIM_TIME.
local CUBE_FLASHES = { 0.02, 0.16 }
local SPARKS = { 0.06, 0.13, 0.2 }
local SPARK_TIME = 0.14
local GUN_FLARE = 0.34
local AIM_TIME = 0.42
-- The shots: the first at FIRST_SHOT, then SHOT_GAP apart. Each beam snaps on over BEAM_OPEN, holds
-- BEAM_HOLD and thins out over BEAM_FADE; its hit lands LAND_AFTER the shot.
local FIRST_SHOT = 0.56
local SHOT_GAP = 0.3
local BEAM_OPEN = 0.05
local BEAM_HOLD = 0.1
local BEAM_FADE = 0.12
local LAND_AFTER = 0.04
-- The beam's thickness against its piece's, on a normal shot and the last one.
local BEAM_THICK = 0.8
local LAST_THICK = 1.15
-- A normal shot's burst against its piece (the last one's is the piece's own size).
local BURST = 0.7
-- The kick back of his arm on each shot (degrees), and the last one's.
local KICK = 5
local LAST_KICK = 9
-- The order: ORDER_AFTER the last shot a star pops HEAD hero heights above each hero's feet.
local ORDER_AFTER = 0.18
local HEAD = 1.15
-- The close: he lowers the gun CLOSE_TIME after the order.
local CLOSE_TIME = 0.34

local CubeSurge = {}

local function scaled(piece: Piece, scale: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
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
	scale: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image(name, piece, 5, holder)
		label.Position = from
		label.Size = scaled(piece, scale)
		FighterScene.tween(label, duration, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		SceneClock.delay(duration, label.Destroy, label)
	end)
end

-- One beam from `muzzle` to `to` on the ground layer (behind the fighters): it snaps on, holds and
-- thins out.
local function beam(ground: Frame, piece: Piece?, muzzle: UDim2, to: UDim2, delay: number, thickness: number)
	if piece == nil then
		return
	end
	FighterScene.after(ground, delay, function()
		local label = FighterScene.stretch(ground, "Beam", piece, muzzle, to, thickness, 2)
		local full = label.Size
		label.Size = UDim2.fromScale(full.X.Scale, full.Y.Scale * 0.2)
		FighterScene.tween(label, BEAM_OPEN, { Size = full }, Enum.EasingStyle.Quad)
		FighterScene.tweenLater(
			BEAM_OPEN + BEAM_HOLD,
			label,
			BEAM_FADE,
			{ Size = UDim2.fromScale(full.X.Scale, 0), ImageTransparency = 0.6 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		SceneClock.delay(BEAM_OPEN + BEAM_HOLD + BEAM_FADE, label.Destroy, label)
	end)
end

function CubeSurge.play(scene: Scene)
	local pieces = scene.pieces
	local hits = scene.hits
	local height = scene.hero.height
	local home = scene.home()
	local count = math.min(#hits, 4)
	local lastShot = FIRST_SHOT + math.max(0, count - 1) * SHOT_GAP
	local orderAt = lastShot + ORDER_AFTER
	local doneTime = orderAt + CLOSE_TIME
	local holder = FighterScene.holder(scene.effectLayer, "CubeSurge", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "CubeSurgeFloor", doneTime + 0.3)
	local cube = scene.onHero(CUBE)
	local sideGun = scene.onHero(SIDE_GUN)
	local muzzle = FighterScene.fromFeet(home, height, MUZZLE)

	-- A copy of him: his ultimate pose with the cube raised, then his aiming pose.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	FighterScene.after(holder, AIM_TIME, function()
		local aim = scene.poses.attack
		flyer.frame.Size = aim.size
		FighterScene.showPose(flyer, aim)
	end)
	FighterScene.after(holder, doneTime, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(doneTime + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- The charge: the cube flashes and its power runs down into the gun, which flares.
	for _, at in CUBE_FLASHES do
		FighterScene.pop(holder, "CubeFlash", pieces.spark, cube, at, { from = 0.4, to = 1.2, time = 0.16, zIndex = 6 })
	end
	for _, at in SPARKS do
		fly(holder, "Charge", pieces.spark, cube, sideGun, at, SPARK_TIME, 0.6)
	end
	FighterScene.pop(
		holder,
		"GunFlare",
		pieces.flare,
		sideGun,
		GUN_FLARE,
		{ from = 0.3, to = 0.8, time = 0.16, zIndex = 6 }
	)

	-- The shots.
	for k = 1, count do
		local hit = hits[k]
		local spot: Spot = hit.spot
		local last = k == count
		local shot = FIRST_SHOT + (k - 1) * SHOT_GAP
		local middle = spot.center

		-- The kick of his arm.
		local kick = if last then LAST_KICK else KICK
		FighterScene.after(holder, shot, function()
			FighterScene.tween(flyer.frame, 0.03, { Rotation = -kick })
			FighterScene.tweenLater(0.03, flyer.frame, 0.16, { Rotation = 0 }, Enum.EasingStyle.Back)
		end)

		-- The muzzle flare, the beam and the burst on the enemy.
		FighterScene.pop(holder, "Muzzle", pieces.flare, muzzle, shot, {
			from = 0.4,
			to = if last then 1.1 else 0.8,
			time = 0.18,
			zIndex = 6,
		})
		beam(ground, pieces.beam, muzzle, middle, shot, if last then LAST_THICK else BEAM_THICK)
		FighterScene.pop(holder, "Burst", pieces.burst, middle, shot + LAND_AFTER, {
			from = 0.3,
			to = if last then 1 else BURST,
			time = if last then 0.36 else 0.24,
			zIndex = 5,
		})
		FighterScene.after(holder, shot + LAND_AFTER, function()
			hit.land()
			if last then
				scene.impact(middle)
			end
		end)
	end

	-- The order: a star over every standing hero's head, his own first.
	FighterScene.pop(
		holder,
		"Order",
		pieces.spark,
		FighterScene.fromFeet(home, height, Vector2.new(0, HEAD)),
		orderAt,
		{ from = 0.3, to = 1, time = 0.4, zIndex = 6 }
	)
	for _, spot in scene.allies do
		FighterScene.pop(
			holder,
			"Order",
			pieces.spark,
			FighterScene.fromFeet(spot.feet, spot.height, Vector2.new(0, HEAD)),
			orderAt + 0.04,
			{ from = 0.3, to = 1, time = 0.4, zIndex = 6 }
		)
	end
	FighterScene.after(holder, orderAt, scene.heal)
	FighterScene.after(holder, lastShot + LAND_AFTER, function()
		FighterScene.landAll(scene)
	end)
end

return CubeSurge
