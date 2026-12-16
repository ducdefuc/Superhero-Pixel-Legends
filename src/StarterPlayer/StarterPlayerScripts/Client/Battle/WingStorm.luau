--!strict
-- Winged Hero's Wing Storm (the owner's review, 2026-12-13: "have him fly over enemies and shoot";
-- redone by Claude, R2). He spreads his wings at home, a glint running out along each to its tip and
-- a ripple of downwash opening under him, and lifts off. He flies out over the enemy line, front to
-- back, blue speed lines streaming off behind him, and as he passes over each enemy both pistols
-- flash and two tracers shoot down into it: its hit, with a burst at its ribs and a ripple under its
-- feet. The last one gets a gold burst and the impact. Past the line he climbs, swoops back over it
-- and settles at home onto a last ripple.
-- Pieces: glint, flash, tracer, burst, trail, downwash, goldBurst.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- Points on his ultimate pose (he flies in it), in hero heights from its feet: the wing roots and
-- tips, and the two pistol muzzles.
local ROOTS = { Vector2.new(0.05, 0.62), Vector2.new(0.4, 0.62) }
local TIPS = { Vector2.new(-0.75, 1.12), Vector2.new(0.75, 1.12) }
local MUZZLES = { Vector2.new(0.2, 0.2), Vector2.new(0.52, 0.3) }
-- The lift-off: he rises LIFT hero heights by LIFT_TIME.
local LIFT = 0.2
local LIFT_TIME = 0.32
-- He reaches the start of his pass at OUT_TIME, his feet CRUISE hero heights over the tallest
-- enemy's head and LEAD hero heights in front of the first enemy.
local OUT_TIME = 0.56
local CRUISE = 0.12
local LEAD = 0.9
-- The pass runs at SPEED canvas widths a second (no shorter than MIN_PASS), on to PAST hero heights
-- beyond the last enemy. He shoots at an enemy when his feet are AHEAD hero heights in front of it.
local SPEED = 0.62
local MIN_PASS = 0.45
local PAST = 0.5
local AHEAD = 0.55
-- The tracers take TRACER_TIME to reach the enemy's ribs (RIBS hero heights up it); the second
-- pistol fires SECOND later.
local TRACER_TIME = 0.08
local SECOND = 0.04
local RIBS = 0.55
-- The way home: he climbs CLIMB hero heights over RETURN_TIME, back to his place.
local CLIMB = 0.5
local RETURN_TIME = 0.42
-- A speed line comes off him every TRAIL_GAP while he flies.
local TRAIL_GAP = 0.05
-- The downwash squashed flat (hero heights across and tall).
local WASH = Vector2.new(1.05, 0.2)
local FINAL_WASH = Vector2.new(1.4, 0.26)

local WingStorm = {}

-- A blue ripple lying at `at`, `size` hero heights across and tall, that opens and fades.
local function ripple(
	ground: Frame,
	piece: Piece?,
	at: UDim2,
	height: number,
	size: Vector2,
	delay: number,
	time: number
)
	if piece == nil then
		return
	end
	FighterScene.after(ground, delay, function()
		local label = FighterScene.image("Downwash", piece, 1, ground)
		label.Position = at
		label.Size = UDim2.fromScale(size.X * height / ASPECT, size.Y * height)
		FighterScene.grow(label, 0.4, 1, time * 0.4)
		FighterScene.fade(label, time * 0.5, time * 0.5)
		SceneClock.delay(time, label.Destroy, label)
	end)
end

function WingStorm.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local home = scene.home()
	local across = height / ASPECT

	-- The enemies front to back.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order

	-- The pass: its height and its two ends.
	local headTop = home.Y.Scale - height
	for _, spot in scene.targets do
		headTop = math.min(headTop, spot.feet.Y.Scale - spot.height)
	end
	local cruiseY = headTop - CRUISE * height
	local first: Spot? = if count > 0 then scene.targets[order[1]] else nil
	local last: Spot? = if count > 0 then scene.targets[order[count]] else nil
	local startX = if first then first.feet.X.Scale - LEAD * across else home.X.Scale + 0.2
	local endX = if last then last.feet.X.Scale + PAST * across else startX + 0.2
	local passTime = math.max(MIN_PASS, (endX - startX) / SPEED)
	local passEnd = OUT_TIME + passTime
	local doneTime = passEnd + RETURN_TIME
	local holder = FighterScene.holder(scene.effectLayer, "WingStorm", doneTime + 0.4)
	local ground = FighterScene.holder(scene.groundLayer, "WingStormFloor", doneTime + 0.4)

	-- When he's over each enemy (and shoots it): his feet AHEAD in front of it along the pass.
	local function shotTime(spot: Spot): number
		local x = math.clamp(spot.feet.X.Scale - AHEAD * across, startX, endX)
		return OUT_TIME + (x - startX) / (endX - startX) * passTime
	end

	-- He lifts off at home, flies out to the start of the pass, and along it.
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local frame = flyer.frame
	local lifted = home - UDim2.fromScale(0, LIFT * height)
	local passStart = UDim2.fromScale(startX, cruiseY)
	FighterScene.tween(frame, LIFT_TIME, { Position = lifted }, Enum.EasingStyle.Sine)
	FighterScene.tweenLater(LIFT_TIME, frame, OUT_TIME - LIFT_TIME, { Position = passStart }, Enum.EasingStyle.Sine)
	FighterScene.tweenLater(
		OUT_TIME,
		frame,
		passTime,
		{ Position = UDim2.fromScale(endX, cruiseY) },
		Enum.EasingStyle.Linear
	)
	-- Past the line he climbs and swoops back over it to his place.
	FighterScene.after(holder, passEnd, function()
		local top = UDim2.fromScale((endX + home.X.Scale) / 2, cruiseY - CLIMB * height)
		FighterScene.tween(
			frame,
			RETURN_TIME * 0.4,
			{ Position = top },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.Out
		)
		FighterScene.tweenLater(
			RETURN_TIME * 0.4,
			frame,
			RETURN_TIME * 0.6,
			{ Position = home },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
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

	-- A glint runs out along each wing to its tip, and the downwash opens under him.
	for side, root in ROOTS do
		FighterScene.throw(
			holder,
			"WingGlint",
			pieces.glint,
			FighterScene.fromFeet(home, height, root),
			FighterScene.fromFeet(lifted, height, TIPS[side]),
			LIFT_TIME - 0.06,
			0.03,
			function() end,
			90
		)
	end
	ripple(ground, pieces.downwash, home, height, WASH, 0.05, LIFT_TIME + 0.2)

	-- Blue speed lines stream off behind him while he flies.
	local trail = pieces.trail
	if trail then
		local lines = math.floor((doneTime - LIFT_TIME) / TRAIL_GAP)
		for line = 0, lines do
			FighterScene.after(holder, LIFT_TIME + line * TRAIL_GAP, function()
				local back =
					FighterScene.fromFeet(frame.Position, height, Vector2.new(-0.45, 0.55 + (line % 3 - 1) * 0.18))
				local label = FighterScene.image("Trail", trail, 2, holder)
				label.Position = back
				FighterScene.tween(
					label,
					0.22,
					{ Position = back - UDim2.fromScale(0.25 * across, 0) },
					Enum.EasingStyle.Linear
				)
				FighterScene.fade(label, 0.16, 0.06)
				SceneClock.delay(0.22, label.Destroy, label)
			end)
		end
	end

	-- Over each enemy both pistols flash and two tracers shoot down into it: its hit.
	local lastHit = OUT_TIME
	for rank, index in order do
		local spot: Spot = scene.targets[index]
		local isLast = rank == count
		local at = shotTime(spot)
		local ribs = FighterScene.fromFeet(spot.feet, height, Vector2.new(0, RIBS))
		local landAt = at + TRACER_TIME
		lastHit = math.max(lastHit, landAt)
		-- Where he is when he fires (the pass is a straight line at a steady speed).
		local share = (at - OUT_TIME) / passTime
		local feet = UDim2.fromScale(startX + (endX - startX) * share, cruiseY)
		for gun, muzzle in MUZZLES do
			local from = FighterScene.fromFeet(feet, height, muzzle)
			local delay = at + (gun - 1) * SECOND
			FighterScene.pop(holder, "Flash", pieces.flash, from, delay, { from = 0.5, to = 1, time = 0.1, zIndex = 6 })
			FighterScene.throw(holder, "Tracer", pieces.tracer, from, ribs, TRACER_TIME, delay, function() end)
		end
		FighterScene.after(holder, landAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if isLast then
				scene.impact(ribs)
			end
		end)
		FighterScene.pop(
			holder,
			"Burst",
			if isLast then pieces.goldBurst or pieces.burst else pieces.burst,
			ribs,
			landAt,
			{ from = 0.4, to = if isLast then 1.2 else 0.9, time = 0.26, zIndex = 6 }
		)
		ripple(
			ground,
			pieces.downwash,
			spot.feet,
			height,
			if isLast then FINAL_WASH else WASH,
			landAt,
			if isLast then 0.4 else 0.28
		)
	end

	-- He settles onto a last ripple.
	ripple(ground, pieces.downwash, home, height, WASH, doneTime - 0.08, 0.3)
	FighterScene.after(holder, lastHit + 0.05, function()
		FighterScene.landAll(scene)
	end)
end

return WingStorm
