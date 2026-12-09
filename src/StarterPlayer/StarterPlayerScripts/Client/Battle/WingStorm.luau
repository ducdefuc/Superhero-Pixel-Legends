--!strict
-- Winged Hero's Wing Storm (designed by Codex, batch 9): he rises at home with his wings spread, a
-- glint running out along each wing to its tip and a blue ripple of downwash opening under him.
-- Then both pistols flash, he dips with one hard wingbeat, and a white crescent peels off each wing
-- tip. The two wakes sweep up into two tracks above the enemy line, one over the other, and race
-- along it front to back. As their crests pass over each enemy, two white cuts peel off them and
-- cross at its ribs: that enemy's hit, with a gold feather fan opening down behind it and a blue
-- ripple under its feet. The last enemy's cuts are longer, its fan the widest, with a gold burst at
-- the crossing and the impact. The wakes curl on past the last enemy, narrow and fade, and he
-- settles at home onto a last ripple.
-- Pieces: glint, upperWake, lowerWake, shear, fan, downwash, goldBurst.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- Points on his ultimate pose (his widths across, heights up): the wing roots and tips, and the
-- pistol muzzles.
local ROOTS = { Vector2.new(0.1, 0.62), Vector2.new(0.45, 0.62) }
local TIPS = { Vector2.new(-0.57, 1.17), Vector2.new(1.19, 1.17) }
local MUZZLES = { Vector2.new(0.62, 0.29), Vector2.new(0.95, 0.28) }
-- How high he rises (hero heights) and when; the wingbeat dips him DIP at FIRE_TIME.
local LIFT = 0.18
local RISE_TIME = 0.36
local FIRE_TIME = 0.36
local DIP = 0.1
-- The wakes reach the front of the line at SWEEP_IN, LEAD in front of the first enemy (hero
-- heights). The lower track runs LOW_TRACK over the tallest enemy's head, the upper one GAP above it.
local SWEEP_IN = 0.6
local LEAD = 0.6
local LOW_TRACK = 0.44
local GAP = 0.25
-- The hits: the first at FIRST_HIT, then HIT_GAP apart. The crests pass over each enemy CUT_TIME
-- before its hit, when the cuts peel off.
local FIRST_HIT = 0.84
local HIT_GAP = 0.13
local CUT_TIME = 0.12
-- The cuts start this far to each side of the enemy (hero heights), cross RIBS up it, and carry on
-- PAST beyond, gone CARRY_TIME after.
local CUT_SIDE = 0.34
local RIBS = 0.55
local PAST = 0.45
local CARRY_TIME = 0.1
-- After the last enemy the wakes curl CURL_PAST on (hero heights) over CURL_TIME.
local CURL_PAST = 0.65
local CURL_TIME = 0.26
-- Sizes against the pieces' own: a normal cut (1.18), a normal fan (1.52); the downwash squashed
-- flat (hero heights across and tall).
local SHEAR = 0.92 / 1.18
local FAN = 1.1 / 1.52
local WASH = Vector2.new(1.05, 0.2)
local FINAL_WASH = Vector2.new(1.42, 0.26)
-- The close: no earlier than CLOSE_AT, CLOSE_TIME long.
local CLOSE_AT = 1.2
local CLOSE_TIME = 0.36

local WingStorm = {}

local function scaled(piece: Piece, scale: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
end

-- `point` moved `across` and `up` hero heights (forward and up are plus).
local function offset(point: UDim2, height: number, across: number, up: number): UDim2
	return FighterScene.fromFeet(point, height, Vector2.new(across, up))
end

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
		task.delay(time, label.Destroy, label)
	end)
end

function WingStorm.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local home = scene.home()
	local up = UDim2.fromScale(0, -LIFT * height)

	-- The enemies front to back.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local closeAt = math.max(CLOSE_AT, lastHit + 0.18)
	local doneTime = math.max(closeAt + CLOSE_TIME, lastHit + CURL_TIME)
	local holder = FighterScene.holder(scene.effectLayer, "WingStorm", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "WingStormFloor", doneTime + 0.3)

	-- He rises at home, dips with the wingbeat, holds, and settles at the close.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	FighterScene.tween(frame, RISE_TIME, { Position = home + up }, Enum.EasingStyle.Sine)
	local dipped = home + up + UDim2.fromScale(0, DIP * height)
	FighterScene.tweenLater(FIRE_TIME, frame, 0.06, { Position = dipped }, Enum.EasingStyle.Quad)
	FighterScene.tweenLater(FIRE_TIME + 0.06, frame, 0.2, { Position = home + up }, Enum.EasingStyle.Sine)
	FighterScene.after(holder, closeAt, function()
		FighterScene.tween(frame, CLOSE_TIME, { Position = home }, Enum.EasingStyle.Sine)
	end)
	FighterScene.after(holder, closeAt + CLOSE_TIME, function()
		frame:Destroy()
		scene.setHidden(false)
	end)
	task.delay(closeAt + CLOSE_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- A glint runs out along each wing to its tip, and the downwash opens under him.
	for side, root in ROOTS do
		local from = scene.onHero(root)
		local to = scene.onHero(TIPS[side]) + up
		FighterScene.throw(holder, "WingGlint", pieces.glint, from, to, RISE_TIME - 0.06, 0.03, function() end, 90)
	end
	ripple(ground, pieces.downwash, home, height, WASH, 0.05, RISE_TIME + 0.2)

	-- Both pistols flash with the wingbeat.
	for _, muzzle in MUZZLES do
		FighterScene.pop(
			holder,
			"Muzzle",
			pieces.glint,
			scene.onHero(muzzle) + up + UDim2.fromScale(0, DIP * height),
			FIRE_TIME,
			{
				from = 0.4,
				to = 1,
				time = 0.16,
				zIndex = 6,
			}
		)
	end

	-- The tracks over the enemy line.
	local headTop = 1
	for _, spot in scene.targets do
		headTop = math.min(headTop, spot.feet.Y.Scale - spot.height)
	end
	local lowY = headTop - LOW_TRACK * height
	local tracks = { lowY - GAP * height, lowY }
	local first: Spot? = if count > 0 then scene.targets[order[1]] else nil
	local lastSpot: Spot? = if count > 0 then scene.targets[order[count]] else nil

	-- Each wake peels off its tip, sweeps up to its track in front of the line and races along it,
	-- crest over each enemy as its cuts peel off, then curls on past the last one and fades.
	if first and lastSpot then
		for side, wake in { pieces.upperWake, pieces.lowerWake } do
			if wake then
				local y = tracks[side]
				local tip = scene.onHero(TIPS[side]) + up + UDim2.fromScale(0, DIP * height)
				-- The waypoints: (time, x on the track).
				local points = { { at = SWEEP_IN, x = first.feet.X.Scale - LEAD * height / ASPECT } }
				for rank, index in order do
					table.insert(points, {
						at = FIRST_HIT + (rank - 1) * HIT_GAP - CUT_TIME,
						x = scene.targets[index].feet.X.Scale,
					})
				end
				local endX = lastSpot.feet.X.Scale + CURL_PAST * height / ASPECT
				FighterScene.after(holder, FIRE_TIME, function()
					local label = FighterScene.image("Wake", wake, 4, holder)
					label.Position = tip
					FighterScene.grow(label, 0.4, 1, 0.12)
					local before = FIRE_TIME
					for _, point in points do
						FighterScene.tweenLater(
							before - FIRE_TIME,
							label,
							point.at - before,
							{ Position = UDim2.fromScale(point.x, y) },
							if before == FIRE_TIME then Enum.EasingStyle.Sine else Enum.EasingStyle.Linear,
							Enum.EasingDirection.Out
						)
						before = point.at
					end
					-- The curl past the last enemy: it narrows, lifts a little and fades.
					FighterScene.tweenLater(before - FIRE_TIME, label, lastHit + CURL_TIME - before, {
						Position = UDim2.fromScale(endX, y - 0.15 * height),
						Size = UDim2.fromScale(wake.size.X.Scale * 0.6, wake.size.Y.Scale * 0.3),
						ImageTransparency = 1,
					}, Enum.EasingStyle.Quad)
					task.delay(lastHit + CURL_TIME - FIRE_TIME, label.Destroy, label)
				end)
			end
		end
	end

	-- At each enemy two cuts peel off the tracks and cross at its ribs: the hit.
	local shear = pieces.shear
	for rank, index in order do
		local spot: Spot = scene.targets[index]
		local last = rank == count
		local landAt = FIRST_HIT + (rank - 1) * HIT_GAP
		local ribs = offset(spot.feet, height, 0, RIBS)
		if shear then
			for _, sign in { -1, 1 } do
				local start = UDim2.fromScale(spot.feet.X.Scale + sign * CUT_SIDE * height / ASPECT, lowY)
				local beyond = FighterScene.lerp(
					start,
					ribs,
					1 + PAST / math.max(0.01, FighterScene.length(holder, start, ribs) * ASPECT / height)
				)
				FighterScene.after(holder, landAt - CUT_TIME, function()
					local label = FighterScene.image("Shear", shear, 5, holder)
					label.Position = start
					label.Size = scaled(shear, if last then 1 else SHEAR)
					-- The cut is drawn standing up: turn it along the way it goes.
					label.Rotation = FighterScene.angle(holder, start, ribs) - 90
					FighterScene.tween(label, CUT_TIME, { Position = ribs }, Enum.EasingStyle.Linear)
					FighterScene.tweenLater(
						CUT_TIME,
						label,
						CARRY_TIME,
						{ Position = beyond, ImageTransparency = 1 },
						Enum.EasingStyle.Quad
					)
					task.delay(CUT_TIME + CARRY_TIME, label.Destroy, label)
				end)
			end
		end
		FighterScene.after(holder, landAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if last then
				scene.impact(ribs)
			end
		end)

		-- The gold feather fan opens down behind the enemy from the crossing, and a ripple underfoot.
		local fan = pieces.fan
		if fan then
			FighterScene.after(ground, landAt, function()
				local label = FighterScene.image("Fan", fan, 2, ground)
				label.AnchorPoint = Vector2.new(0.15, 0.1)
				label.Position = offset(ribs, height, 0.05, 0.1)
				label.Size = scaled(fan, if last then 1 else FAN)
				FighterScene.grow(label, 0.3, 1, 0.12, Enum.EasingStyle.Back)
				FighterScene.fade(label, 0.18, if last then 0.22 else 0.12)
				task.delay(if last then 0.4 else 0.3, label.Destroy, label)
			end)
		end
		ripple(
			ground,
			pieces.downwash,
			spot.feet,
			height,
			if last then FINAL_WASH else WASH,
			landAt,
			if last then 0.4 else 0.28
		)
		if last then
			FighterScene.pop(
				holder,
				"GoldBurst",
				pieces.goldBurst,
				ribs,
				landAt,
				{ from = 0.3, to = 1, time = 0.36, zIndex = 6 }
			)
		end
	end

	-- He settles onto a last ripple.
	ripple(ground, pieces.downwash, home, height, WASH, closeAt + CLOSE_TIME - 0.08, 0.3)
	FighterScene.after(holder, lastHit, function()
		FighterScene.landAll(scene)
	end)
end

return WingStorm
