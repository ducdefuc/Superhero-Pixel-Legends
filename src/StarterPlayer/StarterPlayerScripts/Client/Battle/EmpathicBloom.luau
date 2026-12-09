--!strict
-- Empathy Alien's Empathic Bloom: a starburst flares over her head and a ring of light spreads out
-- from her over the team; on every living hero a glowing ring opens at its feet, a column of light
-- rises, green chevrons float up and a sparkle twinkles, as its heal shows. She stays in her place.
-- Pieces: starburst, ring, ground, sparkle, chevrons, pillar.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local BLOOM_TIME = 0.3
-- Seconds between one hero's glow and the next.
local GLOW_GAP = 0.08
local POSE_TIME = 1.3
local HEAD = Vector2.new(0, 1)

local EmpathicBloom = {}
EmpathicBloom.noHits = true

function EmpathicBloom.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "EmpathicBloom", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "EmpathicBloomGround", 2)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(holder, "Starburst", pieces.starburst, scene.onHero(HEAD), 0, { from = 0.2, to = 1.2, time = 0.6 })
	FighterScene.pop(
		holder,
		"Ring",
		pieces.ring,
		scene.hero.center,
		0.1,
		{ from = 0.3, to = 3, time = 0.7, zIndex = 1 }
	)
	local living = FighterScene.living(scene)
	for index, spot in living do
		local delay = BLOOM_TIME + (index - 1) * GLOW_GAP
		FighterScene.pop(ground, "Ground", pieces.ground, spot.feet, delay, { from = 0.3, to = 1.5, time = 0.9 })
		FighterScene.pop(
			holder,
			"Pillar",
			pieces.pillar,
			spot.feet,
			delay,
			{ from = 0.4, to = 1.2, time = 0.7, anchor = Vector2.new(0.5, 1) }
		)
		local chevrons = pieces.chevrons
		if chevrons then
			FighterScene.after(holder, delay + 0.1, function()
				local label = FighterScene.image("Chevrons", chevrons, 3, holder)
				label.Position = spot.center
				FighterScene.tween(label, 0.6, { Position = FighterScene.on(spot, Vector2.new(0, 1.1)) })
				FighterScene.fade(label, 0.3, 0.3)
			end)
		end
		FighterScene.pop(
			holder,
			"Sparkle",
			pieces.sparkle,
			FighterScene.on(spot, Vector2.new(0.3, 0.9)),
			delay + 0.15,
			{ from = 0.2, time = 0.5, zIndex = 4 }
		)
	end
	FighterScene.after(holder, BLOOM_TIME, function()
		scene.impact(FighterScene.middle(living))
		scene.heal()
	end)
end

return EmpathicBloom
