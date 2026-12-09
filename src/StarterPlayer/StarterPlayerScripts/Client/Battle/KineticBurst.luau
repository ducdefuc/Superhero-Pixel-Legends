--!strict
-- Panther Hero's Kinetic Burst: a purple ring closes in on him as his suit soaks up energy, which
-- flares out of him and flies at the enemies at the front as a claw-shaped wave; it bursts on each
-- (every hit lands as it arrives) and purple sparks light up on his teammates as they get energy.
-- He stays in his place. Pieces: ring, spikyRing, wave, burst, claws, spark.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local ABSORB_TIME = 0.35
local WAVE_TIME = 0.18
local POSE_TIME = 1.3
-- His chest, in his widths across and heights up from his feet.
local CHEST = Vector2.new(0, 0.55)

local KineticBurst = {}

function KineticBurst.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "KineticBurst", 2.5)
	scene.holdPose(POSE_TIME)
	local chest = scene.onHero(CHEST)
	FighterScene.pop(holder, "Ring", pieces.ring, chest, 0, { from = 2.4, to = 0.3, time = ABSORB_TIME * 1.3 })
	FighterScene.pop(holder, "SpikyRing", pieces.spikyRing, chest, ABSORB_TIME, { from = 0.3, to = 1.5, time = 0.4 })
	local front = scene.targets[1]
	FighterScene.throw(holder, "Wave", pieces.wave, scene.heroFront, front.center, WAVE_TIME, ABSORB_TIME, function()
		scene.impact(front.center)
		FighterScene.landAll(scene)
		for index, spot in scene.targets do
			local at = (index - 1) * 0.04
			FighterScene.pop(holder, "Burst", pieces.burst, spot.center, at, { from = 0.3, to = 1.1, time = 0.45 })
			FighterScene.pop(
				holder,
				"Claws",
				pieces.claws,
				spot.center,
				at,
				{ from = 0.7, to = 1.1, time = 0.4, zIndex = 3 }
			)
		end
		for index, ally in scene.allies do
			FighterScene.pop(
				holder,
				"Spark",
				pieces.spark,
				ally.center,
				0.1 + index * 0.05,
				{ from = 0.3, to = 1.3, time = 0.5 }
			)
		end
	end)
end

return KineticBurst
