--!strict
-- Ring Hero's Ten Rings: burning rings fly from his open hand one after another, each to its enemy
-- (each a hit, with a flare); the last lands with a big ring of fire. He stays in his place.
-- Pieces: ring, burst, blast, spark.

local FighterScene = require(script.Parent.FighterScene)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene

local RING_GAP = 0.07
local FLY_TIME = 0.14
local POSE_TIME = 1.4
-- His open hand in his ultimate pose, in his widths across and heights up from his feet.
local HAND = Vector2.new(0.55, 0.62)

local TenRings = {}

function TenRings.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TenRings", 3)
	scene.holdPose(POSE_TIME)
	local hand = scene.onHero(SkinLooks.point(scene, "hand", HAND))
	FighterScene.pop(holder, "Spark", pieces.spark, hand, 0, { from = 0.3, to = 1.5, time = 0.3, zIndex = 4 })
	local count = #scene.hits
	for index, hit in scene.hits do
		local delay = (index - 1) * RING_GAP
		local to = hit.spot.center
		FighterScene.throw(holder, "Ring", pieces.ring, hand, to, FLY_TIME, delay, function()
			if index == 1 then
				scene.impact(to)
			end
			hit.land()
		end)
		local at = delay + FLY_TIME
		FighterScene.pop(holder, "Burst", pieces.burst, to, at, { time = 0.3 })
		if index == count then
			FighterScene.pop(holder, "Blast", pieces.blast, to, at, { from = 0.3, to = 1.4, time = 0.6, zIndex = 3 })
		end
	end
end

return TenRings
