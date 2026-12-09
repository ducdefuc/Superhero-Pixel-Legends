--!strict
-- Stretchy Hero's Elastic Wall: he flings his arms out wide (his ultimate pose), stretching across
-- the front of the team with streaks of motion; a shield badge flashes over the team and a ring
-- pulses on every living hero as the domes go up over them (BattleView draws his dome over each
-- hero while the shield lasts). He stays in his place. Pieces: streaks, star, shield, ring, dome.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local STRETCH_TIME = 0.3
-- Seconds between one hero's ring and the next.
local RING_GAP = 0.07
local POSE_TIME = 1.3

local ElasticWall = {}
ElasticWall.noHits = true

function ElasticWall.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ElasticWall", 2.5)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(holder, "Streaks", pieces.streaks, scene.heroFront, 0, { from = 0.5, to = 1.3, time = 0.4 })
	FighterScene.pop(
		holder,
		"Star",
		pieces.star,
		scene.onHero(Vector2.new(1.2, 0.7)),
		STRETCH_TIME * 0.5,
		{ from = 0.3, time = 0.35 }
	)
	local living = FighterScene.living(scene)
	local middle = FighterScene.middle(living)
	FighterScene.pop(
		holder,
		"Shield",
		pieces.shield,
		middle - UDim2.fromScale(0, scene.hero.height * 0.6),
		STRETCH_TIME,
		{ from = 0.3, to = 1.4, time = 0.8, zIndex = 4 }
	)
	for index, spot in living do
		FighterScene.pop(
			holder,
			"Ring",
			pieces.ring,
			spot.center,
			STRETCH_TIME + (index - 1) * RING_GAP,
			{ from = 0.3, to = 1.6, time = 0.5 }
		)
	end
	FighterScene.after(holder, STRETCH_TIME, function()
		scene.impact(middle)
		scene.heal()
	end)
end

return ElasticWall
