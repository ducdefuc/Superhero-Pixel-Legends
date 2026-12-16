--!strict
-- Gravelman's Sand Giant (T2, 2026-12-12): he throws his arms up (his ultimate pose) and the sand
-- swirls up around him until he crumbles into it. A sand giant rises out of the ground where he
-- stood and roars (the impact, a wave of sand rolling out over the ground), and he stays the giant
-- for 5 s (BattleView turns FighterView's giant form on at scene.heal; while it lasts each of his
-- attacks hits every enemy, a sand fist slamming down on each). He stays in his place. No enemy
-- hits. Pieces: swirl, wave, rise, roar (and giant, slam, fist, fists, sink, pile in FighterView
-- and BattleView for the form itself).

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local SWIRL_TIME = 0.5
-- The giant rises out of the sand, then roars.
local RISE_TIME = 0.4
local ROAR_TIME = 0.7
-- From the roar, when the giant form takes over (the roar is fading by then).
local TAKE_OVER = 0.4

local SandGiant = {}
SandGiant.noHits = true

function SandGiant.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SandGiant", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "SandGiantGround", 2.6)
	local feet = scene.hero.feet
	scene.holdPose(SWIRL_TIME + 0.05)

	-- The sand swirls up around him.
	local swirl = pieces.swirl
	if swirl then
		local label = FighterScene.image("Swirl", swirl, 4, holder)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = feet
		FighterScene.grow(label, 0.4, 1.1, SWIRL_TIME, Enum.EasingStyle.Quad)
		FighterScene.fade(label, 0.2, SWIRL_TIME)
	end

	-- He crumbles into it, and the giant rises out of the ground.
	FighterScene.after(holder, SWIRL_TIME, function()
		scene.setHidden(true)
	end)
	FighterScene.rise(holder, "Rise", pieces.rise, feet, SWIRL_TIME, {
		rise = RISE_TIME,
		hold = 0.05,
		sink = 0,
	}, 3)

	-- The roar: the impact, and a wave of sand rolling out over the ground.
	local roar = SWIRL_TIME + RISE_TIME
	FighterScene.pop(holder, "Roar", pieces.roar, feet, roar, {
		anchor = Vector2.new(0.5, 1),
		from = 0.85,
		to = 1,
		time = ROAR_TIME,
		zIndex = 3,
	})
	FighterScene.after(holder, roar, function()
		scene.impact(scene.onHero(Vector2.new(0, 0.9)))
	end)
	FighterScene.pop(ground, "Wave", pieces.wave, feet, roar + 0.05, { from = 0.3, to = 1.4, time = 0.8 })

	-- The giant form takes over.
	local takeOver = roar + TAKE_OVER
	FighterScene.after(holder, takeOver, function()
		scene.heal()
		scene.setHidden(false)
	end)
	SceneClock.delay(takeOver + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return SandGiant
