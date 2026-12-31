--!strict
-- Thunder Hero's Thunder Storm: lightning strikes his raised hammer, a storm cloud rolls in over the
-- enemies, and bolts crash down onto each of them in turn (each a hit), bursting at their feet and
-- cracking the ground. It reaches every enemy on the screen. He stays in his place. Pieces:
-- skyBolt, cloud, bolt, bolt2, bolt3, bolt4, burst, cracks.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene

local SKY_BOLT_TIME = 0.3
local CLOUD_TIME = 0.25
local CLOUD_STAY = 1.2
-- How high the cloud hangs, in canvas heights from the top, and how big it shows.
local CLOUD_Y = 0.2
local CLOUD_SCALE = 1.6
local FIRST_STRIKE = 0.3
local STRIKE_GAP = 0.07
local BOLT_SCALE = 1.3
local POSE_TIME = 1.5
-- The top of his raised hammer, in his widths across and heights up from his feet.
local HAMMER = Vector2.new(-0.05, 1.2)

local ThunderStorm = {}

function ThunderStorm.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ThunderStorm", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "ThunderStorm", 2.5)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(holder, "SkyBolt", pieces.skyBolt, scene.onHero(SkinLooks.point(scene, "hammer", HAMMER)), 0, {
		anchor = Vector2.new(0.5, 1),
		from = 1,
		to = 1,
		time = SKY_BOLT_TIME,
		zIndex = 3,
	})
	local middle = FighterScene.middleFeet(scene)
	local cloud = pieces.cloud
	if cloud then
		local storm = FighterScene.image("Cloud", cloud, 1, holder)
		local spot = UDim2.fromScale(middle.X.Scale, CLOUD_Y)
		storm.Position = spot + UDim2.fromScale(0.2, 0)
		storm.ImageTransparency = 1
		FighterScene.grow(storm, CLOUD_SCALE, CLOUD_SCALE, 0)
		FighterScene.tween(storm, CLOUD_TIME, { Position = spot, ImageTransparency = 0 })
		FighterScene.tweenLater(CLOUD_STAY, storm, 0.3, { ImageTransparency = 1 })
	end
	-- Keep even the last bolt within the half-second hold on a crowded screen.
	local gap = math.min(STRIKE_GAP, 0.14 / math.max(1, #scene.targets - 1))
	local bolts = { pieces.bolt, pieces.bolt2, pieces.bolt3, pieces.bolt4 }
	for index, spot in scene.targets do
		local at = FIRST_STRIKE + (index - 1) * gap
		FighterScene.pop(holder, "Bolt", bolts[(index - 1) % #bolts + 1], spot.feet, at, {
			anchor = Vector2.new(0.5, 1),
			from = BOLT_SCALE,
			to = BOLT_SCALE,
			time = 0.35,
			zIndex = 3,
		})
		FighterScene.pop(holder, "Burst", pieces.burst, spot.feet, at, { anchor = Vector2.new(0.5, 1), time = 0.45 })
		FighterScene.pop(ground, "Cracks", pieces.cracks, spot.feet, at, { from = 0.5, to = 1, time = 0.8 })
		SceneClock.delay(at, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if index == #scene.targets then
				scene.heal()
			end
		end)
	end
end

return ThunderStorm
