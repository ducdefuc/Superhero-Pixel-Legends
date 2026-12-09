--!strict
-- Invisible Hero's Force Bubbles: force rings ripple from her hands and a push wave flares in front
-- of her; a force bubble floats out to each enemy and closes around it with a flash, and it's stuck
-- (BattleView draws the bubble over it while it lasts). She stays in her place. Pieces: rings, push,
-- bubble, burst, stuck.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local PUSH_TIME = 0.2
local BUBBLE_TIME = 0.28
-- Seconds between one bubble and the next.
local BUBBLE_GAP = 0.07
local POSE_TIME = 1.3
-- Her hands in her ultimate pose.
local HANDS = Vector2.new(0.4, 0.55)

local ForceBubbles = {}

function ForceBubbles.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ForceBubbles", 2.5)
	scene.holdPose(POSE_TIME)
	local hands = scene.onHero(HANDS)
	FighterScene.pop(holder, "Rings", pieces.rings, hands, 0, { from = 0.2, to = 1.4, time = 0.5 })
	FighterScene.pop(
		holder,
		"Push",
		pieces.push,
		scene.heroFront,
		PUSH_TIME * 0.5,
		{ from = 0.4, to = 1.2, time = 0.4 }
	)
	for index, spot in scene.targets do
		local delay = PUSH_TIME + (index - 1) * BUBBLE_GAP
		FighterScene.throw(holder, "Bubble", pieces.bubble, hands, spot.center, BUBBLE_TIME, delay, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			FighterScene.pop(
				holder,
				"Burst",
				pieces.burst,
				spot.center,
				0,
				{ from = 0.3, to = 0.8, time = 0.3, zIndex = 3 }
			)
			FighterScene.pop(holder, "Close", pieces.bubble, spot.center, 0, { from = 1.6, to = 1, time = 0.3 })
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end, 0)
	end
end

return ForceBubbles
