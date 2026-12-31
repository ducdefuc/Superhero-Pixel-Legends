--!strict
-- Metal Surfer's Power Cosmic (the owner's review, 2026-12-13: "completely new, needs uniqueness";
-- Claude, R4). Crouched on his board at home he gathers the Power Cosmic: sparks stream into his
-- open hand and a cosmic orb swells there, crackling with violet arcs. Then he kicks off in a burst
-- of light and surfs low and fast through the whole enemy line, front to back, a comet trail
-- streaming off the back of his board and sparks dropping from it. As he reaches each enemy a blast
-- leaps from his palm into it: a starburst on it and a crescent of force rolling on past it (its
-- hit, which Slows it). The last one gets a nova and the impact. Past the line he banks up, sweeps
-- back over it and drops home onto his board.
-- Pieces: orb, spark, comet, blast, star, crescent, nova.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- His open hand on his ultimate pose (he surfs in it), in hero heights from its feet.
local HAND = Vector2.new(0.68, 0.7)
-- The charge: SPARKS sparks stream into the hand from RADIUS hero heights away while the orb swells,
-- over CHARGE_TIME.
local CHARGE_TIME = 0.42
local SPARKS = 7
local RADIUS = 0.75
-- The surf: his board RIDE hero heights off the floor, from home to PAST hero heights beyond the
-- last enemy, at SPEED canvas widths a second (no shorter than MIN_PASS).
local RIDE = 0.1
local SPEED = 0.8
local MIN_PASS = 0.4
local PAST = 0.6
-- He blasts an enemy when his hand is AHEAD hero heights in front of it; the blast takes BLAST_TIME
-- to reach its ribs (RIBS hero heights up it).
local AHEAD = 0.45
local BLAST_TIME = 0.07
local RIBS = 0.55
-- The crescent rolls on ROLL hero heights past the enemy.
local ROLL = 0.7
-- The way home: up BANK hero heights and back over RETURN_TIME.
local BANK = 0.75
local RETURN_TIME = 0.46
-- The comet tail off the back of his board (BOARD_BACK hero heights behind his feet) grows to
-- TAIL hero heights long while he surfs; a spark drops off it every DROP_GAP.
local BOARD_BACK = Vector2.new(-0.05, 0.12)
local TAIL = 2.6
local DROP_GAP = 0.08

local PowerCosmic = {}

function PowerCosmic.play(scene: Scene)
	local handAt = SkinLooks.point(scene, "hand", HAND)
	local boardBack = SkinLooks.point(scene, "boardBack", BOARD_BACK)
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

	-- The surf: from home along the floor to past the last enemy.
	local rideY = home.Y.Scale - RIDE * height
	local startX = home.X.Scale
	local last: Spot? = if count > 0 then scene.targets[order[count]] else nil
	local endX = if last then last.feet.X.Scale + PAST * across else startX + 0.3
	local passTime = math.max(MIN_PASS, (endX - startX) / SPEED)
	local passStart = CHARGE_TIME
	local passEnd = passStart + passTime
	local doneTime = passEnd + RETURN_TIME
	local holder = FighterScene.holder(scene.effectLayer, "PowerCosmic", doneTime + 0.5)

	-- Where his feet are at a time in the surf (a straight line at a steady speed).
	local function feetAt(time: number): UDim2
		local share = math.clamp((time - passStart) / passTime, 0, 1)
		return UDim2.fromScale(startX + (endX - startX) * share, rideY)
	end
	-- When his hand is AHEAD in front of an enemy.
	local function blastTime(spot: Spot): number
		local x = math.clamp(spot.feet.X.Scale - (AHEAD + handAt.X) * across, startX, endX)
		return passStart + (x - startX) / (endX - startX) * passTime
	end

	-- He gathers the Power Cosmic at home: sparks stream into his hand and the orb swells there.
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local frame = flyer.frame
	local hand = FighterScene.fromFeet(home, height, handAt)
	for spark = 1, SPARKS do
		local turn = math.rad(spark * 360 / SPARKS + 15)
		local from = hand + UDim2.fromScale(math.cos(turn) * RADIUS * across, math.sin(turn) * RADIUS * height)
		FighterScene.throw(
			holder,
			"Spark",
			pieces.spark,
			from,
			hand,
			0.18,
			(spark - 1) * (CHARGE_TIME - 0.2) / SPARKS,
			function() end
		)
	end
	local orb = pieces.orb
	if orb then
		local label = FighterScene.image("Orb", orb, 6, holder)
		label.Position = hand
		local swell = FighterScene.grow(label, 0.15, 1, CHARGE_TIME - 0.05, Enum.EasingStyle.Quad)
		FighterScene.tween(label, CHARGE_TIME, { Rotation = 200 }, Enum.EasingStyle.Linear)
		FighterScene.after(holder, CHARGE_TIME, function()
			FighterScene.tween(swell, 0.08, { Scale = 1.4 })
			FighterScene.fade(label, 0.1, 0)
		end)
		SceneClock.delay(CHARGE_TIME + 0.12, label.Destroy, label)
	end
	frame.Position = home - UDim2.fromScale(0, RIDE * height * 0.3)

	-- He kicks off in a burst of light and surfs the line.
	FighterScene.pop(
		holder,
		"Kickoff",
		pieces.star,
		FighterScene.fromFeet(home, height, boardBack),
		passStart,
		{ from = 0.4, to = 1, time = 0.3, zIndex = 3 }
	)
	FighterScene.tweenLater(
		passStart,
		frame,
		passTime,
		{ Position = UDim2.fromScale(endX, rideY) },
		Enum.EasingStyle.Linear
	)
	-- Past the line he banks up and sweeps back home.
	FighterScene.after(holder, passEnd, function()
		local top = UDim2.fromScale((endX + home.X.Scale) / 2, rideY - BANK * height)
		FighterScene.tween(
			frame,
			RETURN_TIME * 0.45,
			{ Position = top },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.Out
		)
		FighterScene.tweenLater(
			RETURN_TIME * 0.45,
			frame,
			RETURN_TIME * 0.55,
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

	-- A comet tail streams off the back of his board, growing as he goes, sparks dropping from it.
	local comet = pieces.comet
	if comet then
		-- Made (all but see-through) during the charge, so its picture is drawn by the kick-off.
		local label = FighterScene.image("Comet", comet, 3, holder)
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.Position = FighterScene.fromFeet(home, height, boardBack)
		label.ImageTransparency = 0.98
		local thick = comet.size.Y.Scale
		FighterScene.after(holder, passStart, function()
			label.ImageTransparency = 0
			FighterScene.travel(holder, passTime, function(t: number)
				local back = FighterScene.fromFeet(feetAt(passStart + t * passTime), height, boardBack)
				local long = math.min(TAIL * across, back.X.Scale - (home.X.Scale + boardBack.X * across) + 0.01)
				label.Position = back
				label.Size = UDim2.fromScale(long, thick)
			end)
			FighterScene.fade(label, 0.2, passTime)
			SceneClock.delay(passTime + 0.2, label.Destroy, label)
		end)
		for drop = 0, math.floor(passTime / DROP_GAP) do
			local at = passStart + drop * DROP_GAP
			local back = FighterScene.fromFeet(feetAt(at), height, boardBack)
			FighterScene.throw(
				holder,
				"Drop",
				pieces.spark,
				back,
				back + UDim2.fromScale(-0.15 * across, 0.12 * height),
				0.25,
				at,
				function() end
			)
		end
	end

	-- A blast leaps from his palm into each enemy he reaches: a starburst on it, a crescent of force
	-- rolling on past it, and its hit.
	local lastHit = passStart
	for rank, index in order do
		local spot: Spot = scene.targets[index]
		local isLast = rank == count
		local at = blastTime(spot)
		local from = FighterScene.fromFeet(feetAt(at), height, handAt)
		local ribs = FighterScene.fromFeet(spot.feet, height, Vector2.new(0, RIBS))
		local landAt = at + BLAST_TIME
		lastHit = math.max(lastHit, landAt)
		FighterScene.throw(holder, "Blast", pieces.blast, from, ribs, BLAST_TIME, at, function() end)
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
			if isLast then "Nova" else "Star",
			if isLast then pieces.nova or pieces.star else pieces.star,
			ribs,
			landAt,
			{ from = 0.4, to = if isLast then 1.1 else 0.9, time = if isLast then 0.45 else 0.34, zIndex = 6 }
		)
		local crescent = pieces.crescent
		if crescent then
			FighterScene.after(holder, landAt, function()
				local label = FighterScene.image("Crescent", crescent, 5, holder)
				label.Position = ribs
				FighterScene.grow(label, 0.5, if isLast then 1.3 else 1, 0.1)
				FighterScene.tween(
					label,
					0.3,
					{ Position = ribs + UDim2.fromScale(ROLL * across, 0) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.Out
				)
				FighterScene.fade(label, 0.12, 0.18)
				SceneClock.delay(0.3, label.Destroy, label)
			end)
		end
	end

	-- He drops home onto his board in a last flash of sparks.
	FighterScene.pop(
		holder,
		"Landing",
		pieces.star,
		FighterScene.fromFeet(home, height, Vector2.new(0, 0.05)),
		doneTime - 0.05,
		{ from = 0.3, to = 0.6, time = 0.22, zIndex = 3 }
	)
	FighterScene.after(holder, lastHit + 0.05, function()
		FighterScene.landAll(scene)
	end)
end

return PowerCosmic
