--!strict
-- Agent Hero's Shock Chain: an electric orb charges between her crossed batons and flies to the
-- enemy at the front; lightning jumps from it to each enemy behind it in turn, bursting and
-- crackling on each as its hit (and stun) lands. She stays in her place. Pieces: orb, bolt, burst,
-- crackle.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local CHARGE_TIME = 0.15
local ORB_TIME = 0.2
-- Seconds between one enemy's hit and the next one's.
local LINK_TIME = 0.1
local POSE_TIME = 1.2
-- Her crossed batons in her ultimate pose, in her widths across and heights up from her feet.
local BATONS = Vector2.new(0.15, 0.55)

local ShockChain = {}

function ShockChain.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ShockChain", 2.5)
	scene.holdPose(POSE_TIME)
	local batons = scene.onHero(BATONS)
	local first = scene.targets[1]
	FighterScene.pop(holder, "Charge", pieces.orb, batons, 0, { from = 0.2, to = 0.7, time = CHARGE_TIME * 2 })
	FighterScene.throw(holder, "Orb", pieces.orb, batons, first.center, ORB_TIME, CHARGE_TIME, function()
		scene.impact(first.center)
		for index, spot in scene.targets do
			local at = (index - 1) * LINK_TIME
			local bolt = pieces.bolt
			if index > 1 and bolt then
				local before = scene.targets[index - 1]
				FighterScene.after(holder, at - LINK_TIME, function()
					local link = FighterScene.stretch(holder, "Bolt", bolt, before.center, spot.center, 1.5, 2)
					FighterScene.fade(link, 0.2, 0.15)
				end)
			end
			FighterScene.pop(holder, "Burst", pieces.burst, spot.center, at, { from = 0.3, time = 0.4, zIndex = 3 })
			FighterScene.pop(holder, "Crackle", pieces.crackle, spot.center, at + 0.05, { time = 0.5 })
			task.delay(at, function()
				for _, hit in FighterScene.hitsOn(scene, index) do
					hit.land()
				end
			end)
		end
	end)
end

return ShockChain
