--!strict
-- Oracle's Mind Gem Beam: the gem on his forehead charges up with a golden star, then a beam
-- shoots from it straight into the enemy with the most HP, which bursts with light (its hit lands)
-- as a golden ring spreads on the ground under it. He stays in his place. Pieces: star, beam, burst,
-- ring.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local CHARGE_TIME = 0.3
local BEAM_TIME = 0.4
-- How thick the beam is drawn, in its own heights.
local BEAM_THICKNESS = 2.5
local POSE_TIME = 1.3
-- The gem on his forehead in his ultimate pose.
local GEM = Vector2.new(0.1, 0.88)

local MindBeam = {}

function MindBeam.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "MindBeam", 2)
	local ground = FighterScene.holder(scene.groundLayer, "MindBeamRing", 1.5)
	scene.holdPose(POSE_TIME)
	local gem = scene.onHero(GEM)
	FighterScene.pop(
		holder,
		"Star",
		pieces.star,
		gem,
		0,
		{ from = 0.2, to = 1.3, time = CHARGE_TIME + 0.3, zIndex = 4 }
	)
	local target = scene.targets[1]
	if target == nil then
		return
	end
	FighterScene.after(holder, CHARGE_TIME, function()
		local beam = pieces.beam
		if beam then
			local ray = FighterScene.stretch(holder, "Beam", beam, gem, target.center, BEAM_THICKNESS, 3)
			FighterScene.grow(ray, 0.2, 1, 0.08)
			FighterScene.fade(ray, BEAM_TIME * 0.5, BEAM_TIME * 0.5)
		end
		scene.impact(target.center)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			target.center,
			0,
			{ from = 0.3, to = 1.6, time = 0.6, zIndex = 4 }
		)
		FighterScene.pop(ground, "Ring", pieces.ring, target.feet, 0.05, { from = 0.3, to = 1.8, time = 0.8 })
		FighterScene.landAll(scene)
	end)
end

return MindBeam
