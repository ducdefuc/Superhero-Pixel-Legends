--!strict
-- Invisible Warrior's Unseen Frenzy: he fades out of sight in his place, and slashes tear into the
-- enemy with the most HP out of nowhere, one after another (each a hit); the last is a huge double
-- slash with a red burst. Then he fades back in. Pieces: x, cut, cut2, slashes, finisher, burst.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local FADE_TIME = 0.15
-- How see-through he gets: almost gone.
local FADED = 0.85
local FIRST_DELAY = 0.2
local SLASH_GAP = 0.11
local SLASH_TIME = 0.35
local POSE_TIME = 1.4

local UnseenFrenzy = {}

function UnseenFrenzy.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "UnseenFrenzy", 3)
	scene.holdPose(POSE_TIME)
	scene.fade(FADED, FADE_TIME)
	local cuts = { pieces.x, pieces.cut, pieces.slashes, pieces.cut2 }
	local count = #scene.hits
	for index, hit in scene.hits do
		local at = FIRST_DELAY + (index - 1) * SLASH_GAP
		local last = index == count
		local center = hit.spot.center
		local piece = if last then pieces.finisher else cuts[(index - 1) % #cuts + 1]
		local tilt = if last then 0 else (index % 3 - 1) * 25
		FighterScene.pop(holder, "Cut", piece, center, at, {
			from = if last then 1.5 else 0.7,
			to = if last then 1.2 else 1.05,
			time = SLASH_TIME,
			rotation = tilt,
			zIndex = 3,
		})
		if last then
			FighterScene.pop(holder, "Burst", pieces.burst, center, at, { from = 0.3, to = 1.3, time = 0.5 })
		end
		task.delay(at, function()
			if index == 1 then
				scene.impact(center)
			end
			hit.land()
		end)
	end
	task.delay(FIRST_DELAY + count * SLASH_GAP + 0.15, function()
		scene.fade(0, FADE_TIME)
	end)
end

return UnseenFrenzy
