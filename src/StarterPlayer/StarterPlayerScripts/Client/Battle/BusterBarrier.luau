--!strict
-- Giant Buster's Buster Barrier (T3, 2026-12-12): he drops into a crouch and drives both fists into
-- the ground (his ultimate pose): a burst of fire erupts at his fists, a ring flashes out, rocks fly
-- and dust rolls. The rock walls rise in front of every hero then (BattleView draws them while the
-- team's Guard lasts, FighterView's rock wall). A line of fire races along the ground to the enemies
-- at the front and bursts under each (the hits; the front one is the impact). He Taunts after (its
-- status icon). He stays in his place. Pieces: wall (the walls themselves), slam, line, ring, burst,
-- rock, pebble, dust.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local CROUCH_TIME = 0.25
-- Where his fists hit the ground, his heights in front of his feet.
local FISTS = 0.45
-- How fast the line of fire runs along the ground (canvas widths a second), and the least time.
local LINE_SPEED = 1.4
local MIN_LINE = 0.2
-- The rocks thrown up at his fists: how far (canvas widths), how high (canvas heights), how long.
local ROCK_THROWS = { { -0.05, 0.12, 0.45 }, { 0.04, 0.16, 0.5 }, { 0.08, 0.1, 0.4 } }

local BusterBarrier = {}
-- The walls go up even with no enemy in reach.
BusterBarrier.noHits = true

function BusterBarrier.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BusterBarrier", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "BusterBarrierGround", 2.6)
	local home = scene.home()
	local height = scene.hero.height
	local fists = FighterScene.fromFeet(home, height, Vector2.new(FISTS, 0))
	scene.holdPose(CROUCH_TIME + 0.6)

	-- The slam: fire at his fists, a ring, rocks and dust.
	FighterScene.pop(holder, "Slam", pieces.slam, fists, CROUCH_TIME, {
		anchor = Vector2.new(0.5, 1),
		from = 0.4,
		to = 1.05,
		time = 0.55,
		zIndex = 5,
	})
	FighterScene.pop(ground, "Ring", pieces.ring, fists, CROUCH_TIME, { from = 0.3, to = 1.2, time = 0.5 })
	FighterScene.pop(ground, "Dust", pieces.dust, fists, CROUCH_TIME + 0.05, {
		anchor = Vector2.new(0.5, 1),
		from = 0.6,
		to = 1.1,
		time = 0.8,
	})
	for number, throw in ROCK_THROWS do
		local piece = if number == 2 then pieces.pebble else pieces.rock
		local from = fists - UDim2.fromScale(0, height * 0.15)
		local to = UDim2.fromScale(fists.X.Scale + throw[1], fists.Y.Scale)
		FighterScene.arc(holder, "Rock", piece, from, to, throw[2], throw[3], CROUCH_TIME, 220 * (number % 2 * 2 - 1))
	end

	-- The walls rise in front of the team.
	FighterScene.after(holder, CROUCH_TIME + 0.08, function()
		scene.heal()
	end)

	if #scene.targets == 0 then
		return
	end

	-- A line of fire races along the ground to the enemies at the front and bursts under each.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local front: Spot = scene.targets[order[1]]
	local distance = math.max(front.feet.X.Scale - fists.X.Scale, 0.01)
	local run = math.max(MIN_LINE, distance / LINE_SPEED)
	local line = pieces.line
	if line then
		FighterScene.after(ground, CROUCH_TIME + 0.05, function()
			local label = FighterScene.image("Line", line, 2, ground)
			label.AnchorPoint = Vector2.new(1, 1)
			label.Position = fists
			FighterScene.tween(label, run, { Position = front.feet }, Enum.EasingStyle.Linear)
			FighterScene.fade(label, 0.15, run)
		end)
	end
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = CROUCH_TIME + 0.05 + run * math.max(1, (spot.feet.X.Scale - fists.X.Scale) / distance)
		FighterScene.pop(holder, "Burst", pieces.burst, spot.center, at, {
			from = 0.4,
			to = if number == 1 then 1.1 else 0.9,
			time = 0.4,
			zIndex = 6,
		})
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if number == 1 then
				scene.impact(spot.center)
			end
		end)
	end
end

return BusterBarrier
