--!strict
-- Deceptive God's Trickster's Mirage: a golden sigil flares on his raised staff and a green rune
-- circle opens under him; a bolt of green magic flies to each enemy in turn and bursts into
-- illusion smoke, dazing it (its hit lands, and its stun shows the daze swirl over it). He stays in
-- his place. Pieces: rune, bolt, smoke, stuck (the swirl, drawn by BattleView), burst, sigil.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local CHARGE_TIME = 0.25
local BOLT_TIME = 0.18
-- Seconds between one bolt and the next.
local BOLT_GAP = 0.07
local POSE_TIME = 1.3
-- The gem on his raised staff in his ultimate pose, in his widths across and heights up.
local STAFF = Vector2.new(-0.25, 0.85)

local Mirage = {}

function Mirage.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Mirage", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "MirageRune", 1.2)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(holder, "Sigil", pieces.sigil, scene.onHero(STAFF), 0, { from = 0.3, to = 1.3, time = 0.6 })
	FighterScene.pop(ground, "Rune", pieces.rune, scene.hero.feet, 0, { from = 0.3, to = 1.6, time = 1 })
	for index, spot in scene.targets do
		local delay = CHARGE_TIME + (index - 1) * BOLT_GAP
		FighterScene.throw(holder, "Bolt", pieces.bolt, scene.heroFront, spot.center, BOLT_TIME, delay, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			FighterScene.pop(holder, "Burst", pieces.burst, spot.center, 0, { from = 0.3, time = 0.35, zIndex = 3 })
			FighterScene.pop(holder, "Smoke", pieces.smoke, spot.center, 0, { from = 0.5, to = 1.4, time = 0.8 })
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
end

return Mirage
