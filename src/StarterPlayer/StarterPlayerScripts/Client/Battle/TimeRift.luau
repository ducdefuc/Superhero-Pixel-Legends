--!strict
-- Conqueror's Time Rift (designed by Codex, batch 7): floating at home with his hands spread, he
-- winds light from his belt out to his palms while a tick ring turns and tightens at his forward
-- palm. The palm sends a cyan cursor (a violet echo behind it) up over the team and along the enemy
-- line, above each enemy in turn. Under each one a blue oval opens on the floor and two upright
-- rift edges pull apart behind it, then snap shut: that enemy's hit and stun, with a flash (the
-- first, front, one the biggest and the impact), and a stopped clock stays by it while it's frozen
-- (FighterView.setStunned with the tick ring). The cursor runs on past the line and folds into a
-- glint, the ovals flatten, and the light at his palms sinks back into his belt.
-- Pieces: orb, glint, tick, cursor, oval, bar, flash, clock (the clock is drawn by BattleView).

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- His belt light and palms in his ultimate pose (his widths across, heights up).
local BELT = Vector2.new(0.05, 0.5)
local BACK_HAND = Vector2.new(-0.75, 0.6)
local FRONT_HAND = Vector2.new(0.5, 0.6)
-- The wind-up, then the cursor leaves his palm.
local RELEASE_TIME = 0.36
-- The cursor is over each enemy this long before its rift snaps shut; the first snaps at
-- FIRST_HIT, the others at most HIT_GAP apart, all within HIT_SPAN.
local LEAD = 0.14
local FIRST_HIT = 0.66
local HIT_GAP = 0.07
local HIT_SPAN = 0.2
-- The cursor flies this high over an enemy's crown and over the team's heads, and runs on this far
-- past the last enemy (hero heights).
local OVER_CROWN = 0.35
local OVER_TEAM = 0.3
local RUN_ON = 0.4
-- The rift edges stand this far either side of the enemy's middle when open (hero heights).
local EDGE_OPEN = 0.45
local SNAP_TIME = 0.05
-- Sizes against the pieces' own.
local ECHO = 0.72 / 0.84
local LATER_FLASH = 0.66 / 1.04
local DONE_TIME = 1.65

local TimeRift = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- Sends `piece` along `points`, reaching points[k] at times[k] (starting at points[1] at times[1]),
-- turned along each leg, fading over its last leg's end.
local function run(
	holder: Frame,
	name: string,
	piece: Piece?,
	points: { UDim2 },
	times: { number },
	scale: number,
	transparency: number,
	color: Color3?
)
	if piece == nil or #points < 2 then
		return
	end
	FighterScene.after(holder, times[1], function()
		local label = FighterScene.image(name, piece, 4, holder)
		label.Position = points[1]
		label.Size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
		label.ImageTransparency = transparency
		if color then
			label.ImageColor3 = color
		end
		for leg = 1, #points - 1 do
			SceneClock.delay(times[leg] - times[1], function()
				if label.Parent then
					label.Rotation = FighterScene.angle(holder, points[leg], points[leg + 1])
					FighterScene.tween(
						label,
						times[leg + 1] - times[leg],
						{ Position = points[leg + 1] },
						Enum.EasingStyle.Linear
					)
				end
			end)
		end
		local total = times[#times] - times[1]
		FighterScene.tweenLater(total - 0.06, label, 0.06, { ImageTransparency = 1 })
		SceneClock.delay(total, label.Destroy, label)
	end)
end

-- A small light gliding from `from` to `to` over `duration` after `delay`, gone when it gets there.
local function glide(
	holder: Frame,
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
		local label = FighterScene.image("Glint", piece, 5, holder)
		label.Position = from
		label.Size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
		FighterScene.tween(label, duration, { Position = to }, Enum.EasingStyle.Sine)
		FighterScene.tween(label, duration, { Rotation = 180 }, Enum.EasingStyle.Linear)
		FighterScene.tweenLater(duration - 0.05, label, 0.05, { ImageTransparency = 1 })
		SceneClock.delay(duration, label.Destroy, label)
	end)
end

function TimeRift.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TimeRift", DONE_TIME + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "TimeRiftFloor", DONE_TIME + 0.3)
	local height = scene.hero.height
	local belt = scene.onHero(SkinLooks.point(scene, "belt", BELT))
	local hands = {
		scene.onHero(SkinLooks.point(scene, "backHand", BACK_HAND)),
		scene.onHero(SkinLooks.point(scene, "frontHand", FRONT_HAND)),
	}
	local palm = hands[2]
	scene.holdPose(1.3)

	-- The wind-up: the belt light swells, a glint climbs out to each palm, and the tick ring turns a
	-- quarter and tightens at the forward palm.
	local orb = pieces.orb
	if orb then
		FighterScene.after(holder, 0, function()
			local label = FighterScene.image("Belt", orb, 4, holder)
			label.Position = belt
			label.ImageTransparency = 0.1
			FighterScene.grow(label, 0.3, 1.15, 0.3, Enum.EasingStyle.Back)
			FighterScene.tweenLater(1.0, label, 0.3, { ImageTransparency = 1 })
			SceneClock.delay(1.3, label.Destroy, label)
		end)
	end
	for _, hand in hands do
		glide(holder, pieces.glint, belt, hand, 0.05, 0.25, 1)
		FighterScene.pop(holder, "Palm", pieces.glint, hand, 0.3, { from = 0.5, to = 0.8, time = 0.7, zIndex = 5 })
	end
	local tick = pieces.tick
	if tick then
		FighterScene.after(holder, 0.08, function()
			local label = FighterScene.image("Tick", tick, 4, holder)
			label.Position = palm
			label.ImageTransparency = 0.1
			FighterScene.grow(label, 1.3, 1, 0.28)
			FighterScene.tween(label, 0.28, { Rotation = 90 }, Enum.EasingStyle.Back)
			FighterScene.tweenLater(0.28, label, 0.1, { Rotation = 180, ImageTransparency = 1 })
			SceneClock.delay(0.4, label.Destroy, label)
		end)
	end

	-- The enemies front to back across the screen, each with its time.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	if count == 0 then
		return
	end
	local gap = math.min(HIT_GAP, HIT_SPAN / math.max(1, count - 1))

	-- The cursor: up over the team's heads, then over each enemy in turn and on past the last.
	local top = belt.Y.Scale - height * 0.5
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local first = scene.targets[order[1]]
	local overFirst = onSpot(first, Vector2.new(0, 1 + OVER_CROWN))
	local apex =
		UDim2.fromScale((palm.X.Scale + overFirst.X.Scale) / 2, math.min(top - OVER_TEAM * height, overFirst.Y.Scale))
	local points = { palm, apex }
	local times = { RELEASE_TIME, RELEASE_TIME + (FIRST_HIT - LEAD - RELEASE_TIME) * 0.5 }
	for rank, index in order do
		table.insert(points, onSpot(scene.targets[index], Vector2.new(0, 1 + OVER_CROWN)))
		table.insert(times, FIRST_HIT + (rank - 1) * gap - LEAD)
	end
	local last = scene.targets[order[count]]
	local beyond = onSpot(last, Vector2.new(RUN_ON, 1 + OVER_CROWN))
	table.insert(points, beyond)
	table.insert(times, math.max(times[#times] + 0.1, 0.86))
	run(holder, "Cursor", pieces.cursor, points, times, 1, 0, nil)
	local echoTimes = {}
	for k, t in times do
		echoTimes[k] = t + 0.04
	end
	run(
		holder,
		"Echo",
		pieces.cursor,
		points,
		echoTimes,
		ECHO,
		0.45,
		SkinLooks.tint(scene, Color3.fromRGB(190, 120, 255))
	)
	FighterScene.pop(
		holder,
		"Fold",
		pieces.glint,
		beyond,
		times[#times],
		{ from = 1.2, to = 0.3, time = 0.25, zIndex = 5 }
	)

	-- Each enemy's rift: the floor oval opens, the edges pull apart and snap shut on its hit.
	for rank, index in order do
		local spot = scene.targets[index]
		local hitAt = FIRST_HIT + (rank - 1) * gap
		local openAt = hitAt - LEAD
		local oval = pieces.oval
		if oval then
			FighterScene.after(ground, openAt, function()
				local label = FighterScene.image("Floor", oval, 1, ground)
				label.Position = onSpot(spot, Vector2.new(0, 0.02))
				label.ImageTransparency = 0.15
				label.Size = UDim2.fromScale(oval.size.X.Scale * 0.2, oval.size.Y.Scale * 0.2)
				FighterScene.tween(label, 0.12, { Size = oval.size }, Enum.EasingStyle.Back)
				FighterScene.tweenLater(0.86 - openAt + 0.05, label, 0.25, {
					Size = UDim2.fromScale(oval.size.X.Scale * 1.15, 0),
					ImageTransparency = 1,
				})
				SceneClock.delay(0.86 - openAt + 0.3, label.Destroy, label)
			end)
		end
		local bar = pieces.bar
		if bar then
			for _, side in { -1, 1 } do
				FighterScene.after(ground, openAt, function()
					local middle = onSpot(spot, Vector2.new(0, 0.5))
					local open = onSpot(spot, Vector2.new(side * EDGE_OPEN, 0.5))
					local label = FighterScene.image("Edge", bar, 2, ground)
					label.Rotation = 90
					label.Position = middle
					label.ImageTransparency = 0.05
					FighterScene.tween(label, 0.06, { Position = open }, Enum.EasingStyle.Quad)
					FighterScene.tweenLater(LEAD - SNAP_TIME, label, SNAP_TIME, {
						Position = middle,
					}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					FighterScene.tweenLater(LEAD, label, 0.08, { ImageTransparency = 1 })
					SceneClock.delay(LEAD + 0.08, label.Destroy, label)
				end)
			end
		end
		FighterScene.after(holder, hitAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if rank == 1 then
				scene.impact(spot.center)
			end
		end)
		local size = if rank == 1 then 1 else LATER_FLASH
		FighterScene.pop(holder, "Snap", pieces.flash, spot.center, hitAt, {
			from = size * 0.3,
			to = size,
			time = 0.3,
			zIndex = 4,
		})
	end

	-- The light at his palms sinks back into his belt.
	for _, hand in hands do
		glide(holder, pieces.glint, hand, belt, 0.95, 0.3, 0.8)
	end
end

return TimeRift
