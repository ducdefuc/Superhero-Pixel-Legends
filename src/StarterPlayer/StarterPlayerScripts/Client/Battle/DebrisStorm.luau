--!strict
-- Ebony Mao's Debris Storm (designed by Claude, R3, 2026-12-13): he raises his hands (his ultimate
-- pose) and a flash of power leaves each one. A mound of rubble heaves up out of the floor in front
-- of him, and one piece of debris for each hit tears loose from it (shards, rocks, bent rebar) and
-- floats up into the air over him, turning slowly as his mind holds it. Then he hurls them, one
-- after another, each speeding up as it flies, spinning, at the enemy the battle drew for it: a
-- shattering burst and a puff of dust on that enemy (its hit, and his whisper: Despair). The last and
-- biggest, a slab, lands hardest.
-- Pieces: flash, rubble, dust, slab, rock, shard, rebar, stone, chip.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- His raised hands on his ultimate pose (his widths across, heights up from his feet).
local HANDS = { Vector2.new(-0.62, 0.69), Vector2.new(0.67, 0.61) }
-- The rubble rises this far in front of his feet (hero heights), RISE_AT in.
local RUBBLE_AHEAD = 0.75
local RISE_AT = 0.08
-- The debris tears loose from it from LIFT_AT, LIFT_GAP apart, each LIFT_TIME rising to its place in
-- an arc over him (above his HP bar): CENTER hero heights from his feet, RADIUS hero heights out,
-- over SPREAD degrees.
local LIFT_AT = 0.2
local LIFT_GAP = 0.05
local LIFT_TIME = 0.24
local CENTER = Vector2.new(0.55, 1.5)
local RADIUS = 0.85
local SPREAD = 150
-- The hold: HOLD after the last piece is up. Then the throws, THROW_GAP apart, each FLIGHT long.
local HOLD = 0.18
local THROW_GAP = 0.09
local FLIGHT = 0.26
-- The shapes, in the order they're used (the last hit always gets the slab).
local SHAPES = { "shard", "rock", "rebar", "stone", "chip", "shard", "rock", "rebar", "stone" }

local DebrisStorm = {}

function DebrisStorm.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local hits = scene.hits
	local count = #hits
	local home = scene.home()
	local liftEnd = LIFT_AT + math.max(0, count - 1) * LIFT_GAP + LIFT_TIME
	local throwStart = liftEnd + HOLD
	local lastLand = throwStart + math.max(0, count - 1) * THROW_GAP + FLIGHT
	local holder = FighterScene.holder(scene.effectLayer, "DebrisStorm", lastLand + 0.8)
	local ground = FighterScene.holder(scene.groundLayer, "DebrisStormFloor", lastLand + 0.8)
	scene.holdPose(lastLand + 0.1)

	-- A flash of power from each hand.
	for _, at in HANDS do
		FighterScene.pop(
			holder,
			"Flash",
			pieces.flash,
			scene.onHero(at),
			0,
			{ from = 0.3, to = 0.7, time = 0.3, zIndex = 6 }
		)
	end

	-- The rubble heaves up in front of him, with a puff of dust, and sinks again once it's empty.
	local rubbleAt = home + UDim2.fromScale(RUBBLE_AHEAD * height / ASPECT, 0)
	FighterScene.rise(
		ground,
		"Rubble",
		pieces.rubble,
		rubbleAt,
		RISE_AT,
		{ rise = 0.16, hold = liftEnd - RISE_AT - 0.1, sink = 0.2 },
		2
	)
	FighterScene.pop(
		ground,
		"Dust",
		pieces.dust,
		rubbleAt,
		RISE_AT,
		{ from = 0.5, to = 1.2, time = 0.5, zIndex = 3, anchor = Vector2.new(0.5, 1) }
	)
	local rubbleTop = rubbleAt - UDim2.fromScale(0, 0.2 * height)

	-- Each hit's piece tears loose and floats up into the arc over him.
	local center = FighterScene.fromFeet(home, height, CENTER)
	local floating: { ImageLabel? } = {}
	local places: { UDim2 } = {}
	for index = 1, count do
		local share = if count > 1 then (index - 1) / (count - 1) else 0.5
		local angle = math.rad(-SPREAD / 2 + share * SPREAD)
		local place = center
			+ UDim2.fromScale(math.sin(angle) * RADIUS * height / ASPECT, -math.cos(angle) * RADIUS * height * 0.55)
		places[index] = place
		local name = if index == count then "slab" else SHAPES[(index - 1) % #SHAPES + 1]
		local piece = pieces[name] or pieces.rock
		if piece then
			local liftAt = LIFT_AT + (index - 1) * LIFT_GAP
			local turn = (index % 2) * 2 - 1
			FighterScene.after(holder, liftAt, function()
				local label = FighterScene.image("Debris", piece, 5, holder)
				label.Position = rubbleTop
				label.Rotation = turn * 20
				FighterScene.grow(label, 0.4, 1, LIFT_TIME, Enum.EasingStyle.Back)
				FighterScene.tween(label, LIFT_TIME, { Position = place }, Enum.EasingStyle.Quad)
				-- His mind holds it: it turns slowly while it waits.
				FighterScene.tweenLater(
					LIFT_TIME,
					label,
					throwStart - liftAt,
					{ Rotation = turn * -25, Position = place - UDim2.fromScale(0, 0.04 * height) },
					Enum.EasingStyle.Sine
				)
				floating[index] = label
			end)
		end
	end

	-- The throws, in the order the battle dealt the hits.
	for index, hit in hits do
		local target = hit.spot.center
		local throwAt = throwStart + (index - 1) * THROW_GAP
		local landAt = throwAt + FLIGHT
		local isLast = index == count
		FighterScene.after(holder, throwAt, function()
			local label = floating[index]
			if label and label.Parent then
				local spin = label.Rotation + (if index % 2 == 0 then 1 else -1) * 540
				FighterScene.tween(
					label,
					FLIGHT,
					{ Position = target, Rotation = spin },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				SceneClock.delay(FLIGHT, label.Destroy, label)
			end
		end)
		FighterScene.after(holder, landAt, function()
			hit.land()
			if isLast then
				scene.impact(target)
			end
		end)
		local size = if isLast then 1.4 else 1
		FighterScene.pop(
			holder,
			"Shatter",
			pieces.flash,
			target,
			landAt,
			{ from = 0.4, to = size, time = 0.3, zIndex = 6 }
		)
		FighterScene.pop(
			ground,
			"Dust",
			pieces.dust,
			hit.spot.feet,
			landAt,
			{ from = 0.5, to = size, time = 0.45, zIndex = 3, anchor = Vector2.new(0.5, 1) }
		)
	end

	FighterScene.after(holder, lastLand + 0.05, function()
		FighterScene.landAll(scene)
	end)
end

return DebrisStorm
