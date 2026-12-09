--!strict
-- Sorcerer Hero's Time Loop: a golden portal opens behind him and a spinning mandala of time hangs
-- over his raised hand; then on every hero, the fallen ones too, a ring of time winds backwards
-- and a column of golden light rises, as the heals and revivals show. He stays in his place.
-- Pieces: portal, mandala, sigil, ring, pillar, burst.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local CAST_TIME = 0.4
-- Seconds between one hero's ring and the next.
local RING_GAP = 0.08
local POSE_TIME = 1.4
-- His raised hand in his ultimate pose.
local HAND = Vector2.new(0.3, 1.05)

local TimeLoop = {}
TimeLoop.noHits = true

function TimeLoop.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TimeLoop", 2.5)
	local behind = FighterScene.holder(scene.groundLayer, "TimeLoopPortal", 1.5)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(behind, "Portal", pieces.portal, scene.hero.center, 0, { from = 0.2, to = 1.1, time = 1.1 })
	local mandala = pieces.mandala
	if mandala then
		local label = FighterScene.image("Mandala", mandala, 4, holder)
		label.Position = scene.onHero(HAND)
		FighterScene.grow(label, 0.3, 1.3, 0.2, Enum.EasingStyle.Back)
		FighterScene.tween(label, 0.9, { Rotation = 360 }, Enum.EasingStyle.Linear)
		FighterScene.fade(label, 0.3, 0.6)
	end
	FighterScene.pop(
		holder,
		"Sigil",
		pieces.sigil,
		scene.onHero(HAND),
		0.1,
		{ from = 0.3, to = 1, time = 0.5, zIndex = 5 }
	)
	for index, spot in scene.team do
		local delay = CAST_TIME + (index - 1) * RING_GAP
		local ring = pieces.ring
		if ring then
			FighterScene.after(holder, delay, function()
				local label = FighterScene.image("Ring", ring, 3, holder)
				label.Position = spot.center
				FighterScene.grow(label, 1.6, 0.8, 0.5)
				FighterScene.tween(label, 0.5, { Rotation = -270 }, Enum.EasingStyle.Linear)
				FighterScene.fade(label, 0.25, 0.3)
			end)
		end
		FighterScene.pop(
			holder,
			"Pillar",
			pieces.pillar,
			spot.feet,
			delay + 0.1,
			{ from = 0.4, to = 1.6, time = 0.7, anchor = Vector2.new(0.5, 1) }
		)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			spot.center,
			delay + 0.2,
			{ from = 0.2, to = 0.9, time = 0.4, zIndex = 4 }
		)
	end
	FighterScene.after(holder, CAST_TIME + 0.2, function()
		scene.impact(FighterScene.middle(scene.team))
		scene.heal()
	end)
end

return TimeLoop
