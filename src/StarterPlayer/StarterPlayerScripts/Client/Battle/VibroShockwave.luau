--!strict
-- Zapper's Vibro Shockwave (Claude, 2026-12-13): crouched in his ultimate pose with both gauntlets
-- on the ground, he charges them: twin rings pulse over his fists, glints flash on them, and a stack
-- of chevrons drives down into them. He slams (his crouch squashes): a ring cracks open on the floor
-- at his fists, a burst jumps up and two rocks fly off. Then the shockwave rolls out along the floor
-- toward the enemies: three crescent waves at its front, vibro spikes curling up under them and
-- fading echoes left behind. As its front reaches each enemy, front to back, that enemy is hit and
-- jolted back: a burst at its ribs and a ring spreading under its feet. The last enemy takes the big
-- ground burst, the widest ring and the impact. The wave runs on past it and fades; glints flash on
-- his gauntlets and he gets up.
-- Pieces: glint, rings, chevrons, groundRing, ring, bigRing, wave, spikes, burst, bigBurst,
-- slamBurst, rock, pebble.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- His fists, between them, and where the front fist meets the floor, in his ultimate pose (his
-- widths across, heights up).
local FISTS = { Vector2.new(-0.22, 0.16), Vector2.new(0.35, 0.16) }
local BETWEEN = Vector2.new(0.065, 0.16)
local FLOOR = Vector2.new(0.35, 0)
-- The charge: the rings pulse at these times, the glints flash at GLINT_TIME, and the chevrons
-- drive down CHEVRON_DROP hero heights into the fists from CHEVRON_AT until SLAM_TIME.
local RING_PULSES = { 0.02, 0.16 }
local GLINT_TIME = 0.24
local CHEVRON_AT = 0.08
local CHEVRON_DROP = 0.55
local SLAM_TIME = 0.34
-- The slam: he squashes this much (share of his height) and is back by SETTLE later.
local SQUASH = 0.08
local SETTLE = 0.3
-- The wave: it leaves the fists at SLAM_TIME and rolls SPEED canvas widths a second; it runs on
-- RUN_ON hero heights past the last enemy and fades over FADE. Its crescents ride CRESCENT_UP above
-- the floor, and it drops an echo every ECHO_GAP seconds.
local SPEED = 1.1
local RUN_ON = 0.5
local FADE = 0.16
local CRESCENT_UP = 0.46
local ECHO_GAP = 0.07
-- Where an enemy is hit (hero heights up), and how far it's jolted back (its widths).
local RIBS = 0.5
local JOLT = 0.3
-- A normal hit's burst against its piece; the rocks' flights (hero heights across and up).
local BURST = 0.8
local ROCKS = { Vector2.new(-0.5, 0.55), Vector2.new(0.45, 0.7) }
-- The close: CLOSE_TIME after the wave fades.
local CLOSE_TIME = 0.3

local VibroShockwave = {}

local function scaled(piece: Piece, scale: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
end

-- A flat ring spreading on the floor at `feet`, then fading.
local function floorRing(ground: Frame, piece: Piece?, feet: UDim2, delay: number)
	if piece == nil then
		return
	end
	FighterScene.after(ground, delay, function()
		local label = FighterScene.image("Ring", piece, 1, ground)
		label.Position = feet
		FighterScene.grow(label, 0.3, 1, 0.14)
		FighterScene.fade(label, 0.16, 0.14)
		SceneClock.delay(0.32, label.Destroy, label)
	end)
end

function VibroShockwave.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local home = scene.home()
	local fists = { scene.onHero(FISTS[1]), scene.onHero(FISTS[2]) }
	local between = scene.onHero(BETWEEN)
	local floor = scene.onHero(FLOOR)

	-- The enemies front to back, with the floor under each.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local points = { floor }
	for _, index in order do
		table.insert(points, scene.targets[index].feet)
	end
	local lastFeet = points[#points]
	local endX = FighterScene.fromFeet(lastFeet, height, Vector2.new(RUN_ON, 0)).X.Scale
	local travel = math.max(0.3, (endX - floor.X.Scale) / SPEED)
	local fadeAt = SLAM_TIME + travel
	local doneTime = fadeAt + FADE + CLOSE_TIME
	local holder = FighterScene.holder(scene.effectLayer, "VibroShockwave", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "VibroShockwaveFloor", doneTime + 0.3)

	-- The floor under the wave at `x`: along the line from his fists through each enemy's feet.
	local function floorAt(x: number): number
		for k = 1, #points - 1 do
			local a, b = points[k], points[k + 1]
			if x <= b.X.Scale then
				local span = b.X.Scale - a.X.Scale
				local share = if span > 0 then math.clamp((x - a.X.Scale) / span, 0, 1) else 1
				return a.Y.Scale + (b.Y.Scale - a.Y.Scale) * share
			end
		end
		return lastFeet.Y.Scale
	end

	-- A copy of him crouched at home that squashes with the slam.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	local size = frame.Size
	FighterScene.after(holder, SLAM_TIME, function()
		FighterScene.tween(
			frame,
			0.05,
			{ Size = UDim2.fromScale(size.X.Scale * (1 + SQUASH / 2), size.Y.Scale * (1 - SQUASH)) }
		)
		FighterScene.tweenLater(0.05, frame, SETTLE, { Size = size }, Enum.EasingStyle.Back)
	end)
	FighterScene.after(holder, doneTime, function()
		frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(doneTime + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- The charge: the twin rings pulse over his fists, glints flash on them, chevrons drive down.
	for _, at in RING_PULSES do
		FighterScene.pop(holder, "Rings", pieces.rings, between, at, { from = 0.5, to = 1, time = 0.18, zIndex = 6 })
	end
	for _, fist in fists do
		FighterScene.pop(
			holder,
			"Glint",
			pieces.glint,
			fist,
			GLINT_TIME,
			{ from = 0.3, to = 1, time = 0.16, zIndex = 6 }
		)
	end
	local chevrons = pieces.chevrons
	if chevrons then
		FighterScene.after(holder, CHEVRON_AT, function()
			local label = FighterScene.image("Chevrons", chevrons, 5, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = FighterScene.fromFeet(between, height, Vector2.new(0, CHEVRON_DROP))
			label.ImageTransparency = 0.3
			FighterScene.tween(
				label,
				SLAM_TIME - CHEVRON_AT,
				{ Position = between, ImageTransparency = 0 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			SceneClock.delay(SLAM_TIME - CHEVRON_AT, label.Destroy, label)
		end)
	end

	-- The slam: a ring cracks open at his fists, a burst jumps up and two rocks fly off.
	floorRing(ground, pieces.groundRing, floor, SLAM_TIME)
	FighterScene.rise(
		holder,
		"SlamBurst",
		pieces.slamBurst,
		floor,
		SLAM_TIME,
		{ rise = 0.06, hold = 0.06, sink = 0.14 },
		5
	)
	for k, way in ROCKS do
		FighterScene.arc(
			holder,
			"Rock",
			if k == 1 then pieces.rock else pieces.pebble,
			floor,
			FighterScene.fromFeet(floor, height, Vector2.new(way.X, 0)),
			way.Y * height,
			0.42,
			SLAM_TIME,
			if way.X < 0 then -300 else 300
		)
	end

	-- The wave: crescents and spikes ride its front along the floor, leaving echoes behind.
	local wave, spikes = pieces.wave, pieces.spikes
	local crest: ImageLabel? = nil
	local curl: ImageLabel? = nil
	FighterScene.after(holder, SLAM_TIME, function()
		if wave then
			local label = FighterScene.image("Wave", wave, 5, holder)
			label.Position = FighterScene.fromFeet(floor, height, Vector2.new(0, CRESCENT_UP))
			FighterScene.grow(label, 0.4, 1, 0.12)
			FighterScene.tweenLater(travel, label, FADE, { ImageTransparency = 1 })
			SceneClock.delay(travel + FADE, label.Destroy, label)
			crest = label
		end
		if spikes then
			local label = FighterScene.image("Spikes", spikes, 2, ground)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = floor
			FighterScene.grow(label, 0.3, 1, 0.12)
			FighterScene.tweenLater(travel, label, FADE, { ImageTransparency = 1 })
			SceneClock.delay(travel + FADE, label.Destroy, label)
			curl = label
		end
	end)

	-- The hits, as the front reaches each enemy's feet.
	local reached = 0
	local lastEcho = 0
	local function contact(rank: number)
		local index = order[rank]
		local spot: Spot = scene.targets[index]
		local last = rank == #order
		local ribs = FighterScene.fromFeet(spot.feet, spot.height, Vector2.new(0, RIBS))
		for _, hit in FighterScene.hitsOn(scene, index) do
			hit.land()
		end
		scene.knockBack(index, JOLT)
		FighterScene.pop(holder, "Burst", pieces.burst, ribs, 0, {
			from = 0.3,
			to = if last then 1.1 else BURST,
			time = if last then 0.36 else 0.26,
			zIndex = 6,
		})
		floorRing(ground, if last then pieces.bigRing else pieces.ring, spot.feet, 0)
		if last then
			FighterScene.rise(
				holder,
				"BigBurst",
				pieces.bigBurst,
				spot.feet,
				0,
				{ rise = 0.08, hold = 0.12, sink = 0.2 },
				5
			)
			scene.impact(ribs)
		end
	end
	FighterScene.after(holder, SLAM_TIME, function()
		FighterScene.travel(holder, travel, function(t: number)
			local x = floor.X.Scale + (endX - floor.X.Scale) * t
			local y = floorAt(x)
			local feet = UDim2.fromScale(x, y)
			local liveCrest, liveCurl = crest, curl
			if liveCrest then
				liveCrest.Position = FighterScene.fromFeet(feet, height, Vector2.new(0, CRESCENT_UP))
			end
			if liveCurl then
				liveCurl.Position = feet
			end
			-- An echo of the crescents left behind, fading.
			local now = t * travel
			if wave and now - lastEcho >= ECHO_GAP and t < 1 then
				lastEcho = now
				local echo = FighterScene.image("Echo", wave, 4, holder)
				echo.Position = FighterScene.fromFeet(feet, height, Vector2.new(0, CRESCENT_UP))
				echo.Size = scaled(wave, 0.85)
				echo.ImageTransparency = 0.45
				FighterScene.tween(echo, 0.16, { ImageTransparency = 1 }, Enum.EasingStyle.Linear)
				SceneClock.delay(0.16, echo.Destroy, echo)
			end
			while reached < #order and scene.targets[order[reached + 1]].feet.X.Scale <= x do
				reached += 1
				contact(reached)
			end
		end)
	end)

	-- The close: glints flash on his gauntlets.
	for _, fist in fists do
		FighterScene.pop(
			holder,
			"Glint",
			pieces.glint,
			fist,
			fadeAt + FADE,
			{ from = 0.3, to = 0.8, time = 0.16, zIndex = 6 }
		)
	end
	FighterScene.after(holder, fadeAt, function()
		FighterScene.landAll(scene)
	end)
end

return VibroShockwave
