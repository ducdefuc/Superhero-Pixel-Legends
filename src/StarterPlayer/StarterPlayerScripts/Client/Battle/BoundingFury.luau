--!strict
-- Beasto's Bounding Fury: he bounds from his place onto the enemy at the front, rakes it with his
-- claws, and bounds on from enemy to enemy to the back of the line, clawing each (each claw is its
-- hit); then one big bound home. Pieces: claw, x, burst, splash, dust.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local FIRST_HOP_TIME = 0.32
local HOP_TIME = 0.2
local HOP_HEIGHT = 0.18
-- How long he stays on each enemy.
local STAY_TIME = 0.1
local HOME_TIME = 0.38
local OVERLAP = 0.4

local BoundingFury = {}

function BoundingFury.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BoundingFury", 3.5)
	scene.setHidden(true)
	local flyer = FighterScene.flyer(scene.effectLayer, scene.poses.ultimate, scene.hero.feet)
	FighterScene.pop(holder, "Dust", pieces.dust, scene.hero.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.5 })
	local now = 0
	for index, spot in scene.targets do
		local duration = if index == 1 then FIRST_HOP_TIME else HOP_TIME
		local height = if index == 1 then HOP_HEIGHT else HOP_HEIGHT * 0.6
		local feet = FighterScene.strikeFeet(scene, spot, OVERLAP)
		task.delay(now, function()
			if flyer.frame.Parent then
				FighterScene.hop(flyer, feet, duration, height)
			end
		end)
		now += duration
		local at = now
		FighterScene.pop(holder, "Claw", pieces.claw, spot.center, at, { from = 0.6, to = 1.1, time = 0.4, zIndex = 5 })
		FighterScene.pop(holder, "X", pieces.x, spot.center, at + 0.05, { from = 1.4, to = 1, time = 0.4, zIndex = 5 })
		FighterScene.pop(holder, "Burst", pieces.burst, spot.center, at, { time = 0.3 })
		FighterScene.pop(holder, "Splash", pieces.splash, spot.feet, at, { anchor = Vector2.new(0.5, 1), time = 0.4 })
		task.delay(at, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
		now += STAY_TIME
	end
	task.delay(now, function()
		if flyer.frame.Parent then
			FighterScene.showPose(flyer, scene.poses.idle)
			FighterScene.hop(flyer, scene.home(), HOME_TIME, HOP_HEIGHT)
		end
	end)
	task.delay(now + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return BoundingFury
