--!strict
-- Mpaku's Great Ape Spirit: a giant white ape rises up behind him as he smashes his club down, and
-- lunges at the enemies as it fades; a white shockwave tears across the ground under them, spikes
-- of white light burst up under each and dust rolls out (every hit lands at once). He stays in his
-- place. Pieces: ape, wave, cracks, spikes, dust.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local RISE_TIME = 0.3
local LUNGE_TIME = 0.25
-- How far the ape lunges forward, in canvas widths.
local LUNGE_DISTANCE = 0.12
local APE_TRANSPARENCY = 0.2
-- When the shockwave hits, from the start.
local SLAM_DELAY = 0.45
local WAVE_TIME = 0.6
local POSE_TIME = 1.3

local ApeSpirit = {}

function ApeSpirit.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ApeSpirit", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "ApeSpirit", 2.5)
	scene.holdPose(POSE_TIME)
	local feet = scene.hero.feet
	local ape = pieces.ape
	if ape then
		local spirit = FighterScene.image("Ape", ape, 0, holder)
		spirit.AnchorPoint = Vector2.new(0.5, 1)
		local stand = feet + UDim2.fromScale(scene.hero.width * 0.4, 0)
		spirit.Position = stand
		spirit.ImageTransparency = 1
		FighterScene.tween(spirit, RISE_TIME, { ImageTransparency = APE_TRANSPARENCY })
		FighterScene.grow(spirit, 0.5, 1, RISE_TIME, Enum.EasingStyle.Back)
		FighterScene.tweenLater(
			RISE_TIME,
			spirit,
			LUNGE_TIME,
			{ Position = stand + UDim2.fromScale(LUNGE_DISTANCE, 0) }
		)
		FighterScene.tweenLater(RISE_TIME, spirit, LUNGE_TIME, { ImageTransparency = 1 })
	end
	local middle = FighterScene.middleFeet(scene)
	FighterScene.pop(ground, "Wave", pieces.wave, middle, SLAM_DELAY, { from = 0.2, to = 1, time = WAVE_TIME })
	FighterScene.pop(
		ground,
		"Cracks",
		pieces.cracks,
		middle,
		SLAM_DELAY,
		{ from = 0.5, to = 1.6, time = WAVE_TIME * 1.5 }
	)
	for index, spot in scene.targets do
		local at = SLAM_DELAY + (index - 1) * 0.03
		FighterScene.pop(
			holder,
			"Spikes",
			pieces.spikes,
			spot.feet,
			at,
			{ anchor = Vector2.new(0.5, 1), from = 0.2, to = 0.8, time = 0.5 }
		)
		FighterScene.pop(holder, "Dust", pieces.dust, spot.feet, at + 0.1, { anchor = Vector2.new(0.5, 1), time = 0.6 })
	end
	task.delay(SLAM_DELAY, function()
		scene.impact(middle - UDim2.fromScale(0, scene.hero.height / 2))
		FighterScene.landAll(scene)
	end)
end

return ApeSpirit
