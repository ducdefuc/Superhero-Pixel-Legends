--!strict
-- Shukri's Pulse Overdrive: her gauntlets charge with purple energy that streaks out over the
-- team, a great purple glyph opens on the ground under it, and on every living hero a star flares
-- and an energy badge pops up over its head as the boost goes up (BattleView keeps a smaller
-- glyph pulsing under each hero while it lasts). She stays in her place. Pieces: orb, streak,
-- glyph, star, badge, blast.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local CHARGE_TIME = 0.3
-- Seconds between one hero's badge and the next.
local BADGE_GAP = 0.08
local POSE_TIME = 1.3
-- Her gauntlets, arms spread, in her ultimate pose.
local LEFT_FIST = Vector2.new(-0.45, 0.6)
local RIGHT_FIST = Vector2.new(0.45, 0.6)

local PulseOverdrive = {}
PulseOverdrive.noHits = true

function PulseOverdrive.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PulseOverdrive", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "PulseGlyph", 1.5)
	scene.holdPose(POSE_TIME)
	for _, fist in { LEFT_FIST, RIGHT_FIST } do
		FighterScene.pop(
			holder,
			"Orb",
			pieces.orb,
			scene.onHero(fist),
			0,
			{ from = 0.2, to = 1.2, time = CHARGE_TIME + 0.2 }
		)
	end
	FighterScene.pop(
		holder,
		"Blast",
		pieces.blast,
		scene.heroFront,
		CHARGE_TIME * 0.6,
		{ from = 0.4, to = 1.2, time = 0.35 }
	)
	local living = FighterScene.living(scene)
	local middle = FighterScene.middle(living)
	FighterScene.pop(
		ground,
		"Glyph",
		pieces.glyph,
		UDim2.fromScale(middle.X.Scale, scene.hero.feet.Y.Scale),
		CHARGE_TIME * 0.5,
		{ from = 0.2, to = 2.2, time = 1.1 }
	)
	for index, spot in living do
		local delay = CHARGE_TIME + (index - 1) * BADGE_GAP
		FighterScene.pop(
			holder,
			"Star",
			pieces.star,
			spot.center,
			delay,
			{ from = 0.3, to = 1.2, time = 0.4, zIndex = 3 }
		)
		FighterScene.pop(
			holder,
			"Badge",
			pieces.badge,
			FighterScene.on(spot, Vector2.new(0, 1.15)),
			delay + 0.05,
			{ from = 0.3, to = 1.1, time = 0.8, zIndex = 4 }
		)
	end
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.impact(middle)
		scene.heal()
	end)
end

return PulseOverdrive
