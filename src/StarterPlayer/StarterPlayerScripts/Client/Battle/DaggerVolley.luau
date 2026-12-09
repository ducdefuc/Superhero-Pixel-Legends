--!strict
-- Death Monger's Vibranium Volley: blades fly from his outstretched hand one after another, daggers
-- and spears in turn, each to its enemy (each a hit, with a gold burst); the last one lands with a
-- big ring of light. He stays in his place. Pieces: dagger, spear, burst, ring.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local THROW_GAP = 0.08
local FLY_TIME = 0.16
local POSE_TIME = 1.4
-- His throwing hand in his ultimate pose, in his widths across and heights up from his feet.
local HAND = Vector2.new(0.55, 0.6)

local DaggerVolley = {}

function DaggerVolley.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "DaggerVolley", 3)
	scene.holdPose(POSE_TIME)
	local hand = scene.onHero(HAND)
	local count = #scene.hits
	for index, hit in scene.hits do
		local delay = (index - 1) * THROW_GAP
		local blade = if index % 2 == 1 then pieces.dagger else pieces.spear
		local from = hand + UDim2.fromScale(0, (index % 3 - 1) * 0.015)
		local to = hit.spot.center
		FighterScene.throw(holder, "Blade", blade, from, to, FLY_TIME, delay, function()
			if index == 1 then
				scene.impact(to)
			end
			hit.land()
		end)
		local at = delay + FLY_TIME
		FighterScene.pop(holder, "Burst", pieces.burst, to, at, { time = 0.3 })
		if index == count then
			FighterScene.pop(holder, "Ring", pieces.ring, to, at, { from = 0.3, to = 1.4, time = 0.6, zIndex = 3 })
		end
	end
end

return DaggerVolley
