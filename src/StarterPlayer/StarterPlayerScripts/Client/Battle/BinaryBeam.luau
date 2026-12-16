--!strict
-- Star Hero's Binary Beam: light rings flare at her fist and a blazing beam shoots out through the
-- whole enemy line, bursting on each enemy as it reaches it (each a hit) and ending in a star.
-- She stays in her place. Pieces: rings, beam, burst, star.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local CHARGE_TIME = 0.12
local REACH_TIME = 0.15
local BEAM_TIME = 0.55
-- How far past the back enemy the beam reaches, in canvas widths.
local BEAM_PAST = 0.08
local POSE_TIME = 1.3
-- Her punching fist in her ultimate pose, in her widths across and heights up from her feet.
local FIST = Vector2.new(0.6, 0.62)

local BinaryBeam = {}

function BinaryBeam.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BinaryBeam", 2.5)
	scene.holdPose(POSE_TIME)
	local fist = scene.onHero(FIST)
	FighterScene.pop(holder, "Rings", pieces.rings, fist, 0, { from = 0.4, to = 1.2, time = 0.5, zIndex = 3 })
	local farX, y = fist.X.Scale, 0
	for _, spot in scene.targets do
		farX = math.max(farX, spot.center.X.Scale)
		y += spot.center.Y.Scale
	end
	local finish = UDim2.fromScale(farX + BEAM_PAST, y / #scene.targets)
	local beam = pieces.beam
	if beam then
		FighterScene.after(holder, CHARGE_TIME, function()
			local ray = FighterScene.stretch(holder, "Beam", beam, fist, finish, 1.6, 2)
			FighterScene.grow(ray, 0.2, 1, REACH_TIME)
			FighterScene.fade(ray, 0.25, BEAM_TIME - 0.25)
		end)
	end
	for index, spot in scene.targets do
		local share = (spot.center.X.Scale - fist.X.Scale) / math.max(finish.X.Scale - fist.X.Scale, 0.01)
		local at = CHARGE_TIME + math.clamp(share, 0, 1) * REACH_TIME
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			spot.center,
			at,
			{ from = 0.3, to = 1.1, time = 0.45, zIndex = 3 }
		)
		SceneClock.delay(at, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
	-- Show Haste as the beam reaches the far end.
	FighterScene.after(holder, CHARGE_TIME + REACH_TIME, scene.heal)
	FighterScene.pop(
		holder,
		"Star",
		pieces.star,
		finish,
		CHARGE_TIME + REACH_TIME,
		{ from = 0.3, to = 1.2, time = 0.5, zIndex = 3 }
	)
end

return BinaryBeam
