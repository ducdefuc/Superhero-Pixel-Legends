--!strict
-- Akoya's Spear Storm: she charges at the enemy at the front behind her gold streaks and drives
-- her spear into it again and again, each thrust a hit; the last is the biggest, with a gold burst.
-- A hit that went to the next enemy (the first one fell) shows on that one. Pieces: thrust,
-- thrust2, thrust3, finisher, trail, burst, sparks.

local FighterScene = require(script.Parent.FighterScene)
local HeroLeap = require(script.Parent.HeroLeap)

type Scene = FighterScene.Scene

local THRUST_GAP = 0.09
local THRUST_TIME = 0.16
-- How far each thrust slides into its target, in canvas widths.
local THRUST_SLIDE = 0.03
-- How far into the target she stops (0 touching it, 1 on it).
local OVERLAP = 0.2

local SpearStorm = {}

function SpearStorm.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SpearStorm", 3)
	local first = scene.targets[1]
	local thrusts = { pieces.thrust, pieces.thrust2, pieces.thrust3 }
	local count = #scene.hits
	scene.setHidden(true)
	HeroLeap.play(scene.effectLayer, {
		style = "Charge",
		flyPose = scene.poses.ultimate,
		landPose = scene.poses.ultimate,
		returnPose = scene.poses.idle,
		trail = pieces.trail,
		from = scene.hero.feet,
		landing = FighterScene.strikeFeet(scene, first, OVERLAP),
		home = scene.home,
		stay = count * THRUST_GAP + 0.25,
		onImpact = function()
			scene.impact(first.center)
			for index, hit in scene.hits do
				local at = (index - 1) * THRUST_GAP
				local last = index == count
				local piece = if last then pieces.finisher else thrusts[(index - 1) % #thrusts + 1]
				local center = hit.spot.center
				task.delay(at, hit.land)
				if piece then
					FighterScene.after(holder, at, function()
						local thrust = FighterScene.image("Thrust", piece, 3, holder)
						-- Its tip is at its right end: it slides in tip first.
						thrust.AnchorPoint = Vector2.new(0.85, 0.5)
						local wobble = UDim2.fromScale(0, (index % 3 - 1) * 0.012)
						thrust.Position = center + wobble - UDim2.fromScale(THRUST_SLIDE, 0)
						FighterScene.tween(thrust, THRUST_TIME, { Position = center + wobble })
						FighterScene.fade(thrust, THRUST_TIME / 2, THRUST_TIME / 2)
					end)
				end
				local jitter = UDim2.fromScale((index % 2) * 0.01, (index % 3 - 1) * 0.02)
				FighterScene.pop(holder, "Sparks", pieces.sparks, center + jitter, at, { time = 0.3, zIndex = 4 })
				if last then
					FighterScene.pop(holder, "Burst", pieces.burst, center, at, { from = 0.3, to = 1.2, time = 0.6 })
				end
			end
		end,
		onDone = function()
			scene.setHidden(false)
		end,
	})
end

return SpearStorm
