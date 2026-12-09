--!strict
-- Spider Hero's Web Barrage: in mid-leap he fires a web line at each enemy, one after another; each
-- splats on its enemy as its hit lands and it's stuck under a web (BattleView draws the web piece
-- over it while the stun lasts), and a giant web flashes over the whole line. He stays in his
-- place. Pieces: shot, splat, web, bigWeb.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local SHOT_GAP = 0.06
local FLY_TIME = 0.15
local POSE_TIME = 1.2
-- His web-shooting hand in his ultimate pose, in his widths across and heights up from his feet.
local HAND = Vector2.new(0.55, 0.7)

local WebBarrage = {}

function WebBarrage.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WebBarrage", 2.5)
	scene.holdPose(POSE_TIME)
	local hand = scene.onHero(HAND)
	local x, y = 0, 0
	for index, spot in scene.targets do
		x += spot.center.X.Scale
		y += spot.center.Y.Scale
		local delay = (index - 1) * SHOT_GAP
		FighterScene.throw(holder, "Shot", pieces.shot, hand, spot.center, FLY_TIME, delay, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FighterScene.pop(
			holder,
			"Splat",
			pieces.splat,
			spot.center,
			delay + FLY_TIME,
			{ from = 0.3, to = 1.2, time = 0.4 }
		)
	end
	local middle = UDim2.fromScale(x / #scene.targets, y / #scene.targets)
	FighterScene.pop(
		holder,
		"BigWeb",
		pieces.bigWeb,
		middle,
		FLY_TIME + 0.1,
		{ from = 0.4, to = 1.4, time = 0.7, zIndex = 1 }
	)
end

return WebBarrage
