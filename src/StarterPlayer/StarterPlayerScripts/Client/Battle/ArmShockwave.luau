--!strict
-- Cold Soldier's Iron Arm Shockwave: he charges at the enemy at the front and lands one huge punch
-- with his metal arm; the shockwave from it rolls on through the rest of the line, each enemy's
-- (smaller) hit landing as it passes. Pieces: trail, burst, rings, dust, blast, crackle.

local FighterScene = require(script.Parent.FighterScene)
local HeroLeap = require(script.Parent.HeroLeap)

type Scene = FighterScene.Scene

local WAVE_TIME = 0.35
-- How far past the last enemy the shockwave rolls, in canvas widths.
local WAVE_PAST = 0.08
local OVERLAP = 0.3

local ArmShockwave = {}

function ArmShockwave.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ArmShockwave", 2.5)
	local front = scene.targets[1]
	scene.setHidden(true)
	HeroLeap.play(scene.effectLayer, {
		style = "Charge",
		flyPose = scene.poses.attack,
		landPose = scene.poses.ultimate,
		returnPose = scene.poses.idle,
		trail = pieces.trail,
		from = scene.hero.feet,
		landing = FighterScene.strikeFeet(scene, front, OVERLAP),
		home = scene.home,
		onImpact = function()
			for _, hit in FighterScene.hitsOn(scene, 1) do
				hit.land()
			end
			scene.impact(front.center)
			FighterScene.pop(
				holder,
				"Burst",
				pieces.burst,
				front.center,
				0,
				{ from = 0.3, to = 1.3, time = 0.5, zIndex = 3 }
			)
			FighterScene.pop(holder, "Rings", pieces.rings, front.center, 0, { from = 0.5, to = 1.3, time = 0.4 })
			FighterScene.pop(holder, "Dust", pieces.dust, front.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.6 })
			local startX = front.center.X.Scale
			local endX = startX
			for _, spot in scene.targets do
				endX = math.max(endX, spot.center.X.Scale)
			end
			endX += WAVE_PAST
			local blast = pieces.blast
			if blast then
				local wave = FighterScene.image("Blast", blast, 2, holder)
				wave.Position = front.center
				FighterScene.tween(wave, WAVE_TIME, { Position = UDim2.fromScale(endX, front.center.Y.Scale) })
				FighterScene.grow(wave, 0.6, 1.4, WAVE_TIME)
				FighterScene.fade(wave, WAVE_TIME / 2, WAVE_TIME / 2)
			end
			for index = 2, #scene.targets do
				local spot = scene.targets[index]
				local at = (spot.center.X.Scale - startX) / (endX - startX) * WAVE_TIME
				FighterScene.pop(holder, "Crackle", pieces.crackle, spot.center, at, { time = 0.4 })
				task.delay(math.max(at, 0), function()
					for _, hit in FighterScene.hitsOn(scene, index) do
						hit.land()
					end
				end)
			end
		end,
		onDone = function()
			scene.setHidden(false)
		end,
	})
end

return ArmShockwave
