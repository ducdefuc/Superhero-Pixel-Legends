--!strict
-- Nicholas Furios's Orbital Strike: he calls it in on his radio with his badge flashing over him;
-- red target marks lock onto the enemies it will hit, then missiles drop out of the sky one after
-- another, each exploding on its target (its hit lands) in fire and smoke. As the last one lands,
-- sparks fly up on his teammates as they get energy. He stays in his place. Pieces: card, reticle,
-- marker, missile, explosion, smoke, spark.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local CALL_TIME = 0.3
local FALL_TIME = 0.22
-- Seconds between one missile and the next.
local MISSILE_GAP = 0.13
-- How high above its target a missile starts, in canvas heights.
local DROP_HEIGHT = 0.7
local POSE_TIME = 1.4
local HEAD = Vector2.new(0, 1.15)

local OrbitalStrike = {}

function OrbitalStrike.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "OrbitalStrike", 3)
	local ground = FighterScene.holder(scene.groundLayer, "OrbitalStrikeMarks", 1.5)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(holder, "Card", pieces.card, scene.onHero(HEAD), 0, { from = 0.3, to = 1.1, time = 0.7 })
	for _, spot in scene.targets do
		FighterScene.pop(holder, "Reticle", pieces.reticle, spot.center, 0.1, { from = 2, to = 1, time = 0.6 })
		FighterScene.pop(ground, "Marker", pieces.marker, spot.feet, 0.1, { from = 0.5, to = 1.2, time = 0.8 })
	end
	local missile = pieces.missile
	for number, hit in scene.hits do
		local spot = hit.spot
		local delay = CALL_TIME + (number - 1) * MISSILE_GAP
		FighterScene.after(holder, delay, function()
			local function explode()
				if number == 1 then
					scene.impact(spot.center)
				end
				FighterScene.pop(
					holder,
					"Explosion",
					pieces.explosion,
					spot.center,
					0,
					{ from = 0.3, to = 1.1, time = 0.5, zIndex = 3 }
				)
				FighterScene.pop(holder, "Smoke", pieces.smoke, spot.center, 0.1, { from = 0.6, to = 1.4, time = 0.7 })
				hit.land()
			end
			if missile == nil then
				explode()
				return
			end
			-- It's drawn nose down, so it falls as it is.
			local label = FighterScene.image("Missile", missile, 4, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = spot.center - UDim2.fromScale(0, DROP_HEIGHT)
			FighterScene.tween(
				label,
				FALL_TIME,
				{ Position = spot.center },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(FALL_TIME, function()
				label:Destroy()
				explode()
			end)
		end)
	end
	local last = CALL_TIME + (#scene.hits - 1) * MISSILE_GAP + FALL_TIME
	for index, ally in scene.allies do
		FighterScene.pop(
			holder,
			"Spark",
			pieces.spark,
			ally.center,
			last + index * 0.05,
			{ from = 0.3, to = 1.2, time = 0.5 }
		)
	end
end

return OrbitalStrike
