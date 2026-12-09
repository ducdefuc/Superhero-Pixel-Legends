--!strict
-- God Killer's Necrosword Reaping: he raises his hand, and dark swords plunge from above one after
-- another, each onto the enemy with the least HP at that moment (each a hit): dark light bursts
-- from it, a ring of spikes opens on the ground and a shadow tendril rises. He stays in his place.
-- Pieces: sword, star, ring, tendril, smoke.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local FIRST_DELAY = 0.1
local SWORD_GAP = 0.22
local FALL_TIME = 0.12
-- How far above the enemy's middle each sword appears, in canvas heights.
local FALL_HEIGHT = 0.25
local POSE_TIME = 1.5

local Reaping = {}

function Reaping.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Reaping", 3)
	local ground = FighterScene.holder(scene.groundLayer, "Reaping", 3)
	scene.holdPose(POSE_TIME)
	for index, hit in scene.hits do
		local delay = FIRST_DELAY + (index - 1) * SWORD_GAP
		local center, feet = hit.spot.center, hit.spot.feet
		local sword = pieces.sword
		if sword then
			FighterScene.after(holder, delay, function()
				local blade = FighterScene.image("Sword", sword, 3, holder)
				blade.AnchorPoint = Vector2.new(0.5, 1)
				local tip = center + UDim2.fromScale(0, sword.size.Y.Scale * 0.3)
				blade.Position = tip - UDim2.fromScale(0, FALL_HEIGHT)
				FighterScene.tween(blade, FALL_TIME, { Position = tip }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FighterScene.fade(blade, 0.2, FALL_TIME + 0.15)
			end)
		end
		local at = delay + FALL_TIME
		task.delay(at, function()
			if index == 1 then
				scene.impact(center)
			end
			hit.land()
		end)
		FighterScene.pop(holder, "Star", pieces.star, center, at, { from = 0.3, to = 1.2, time = 0.4, zIndex = 4 })
		FighterScene.pop(ground, "Ring", pieces.ring, feet, at, { from = 0.4, to = 1, time = 0.6 })
		FighterScene.pop(
			holder,
			"Tendril",
			pieces.tendril,
			feet,
			at,
			{ anchor = Vector2.new(0.5, 1), from = 0.2, time = 0.6 }
		)
		FighterScene.pop(holder, "Smoke", pieces.smoke, feet, at, { time = 0.6, zIndex = 1 })
	end
end

return Reaping
