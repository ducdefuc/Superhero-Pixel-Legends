--!strict
-- Bosspin's Kingpin's Crush (T2, 2026-12-12): he crouches (his ultimate pose) and lunges at the front
-- enemy, a star of light as his hands close on it, then heaves (his punch pose): a huge burst, and the
-- front enemy is hurled back through the line, speed lines and a white whoosh behind it. Each enemy
-- behind it takes a burst and staggers as it tumbles through them (the splash), and it lands at the
-- back in a burst of fire, the ground cracking under it, rocks and dust flying (the impact; it's the
-- one stunned, and the battle keeps it in its place). He hops home and Taunts (its status icon).
-- Pieces: burst, burst2, star, lines, whoosh, ground, crack, rock, pebble, dust.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local CROUCH_TIME = 0.3
local LUNGE_TIME = 0.28
local LUNGE_LIFT = 0.25
-- He stops this share of the way from touching the front enemy to standing on it.
local OVERLAP = 0.35
-- From his landing: the grab, then the heave.
local GRAB_TIME = 0.18
-- How long the thrown enemy takes to cross the line (real seconds) and how far it's thrown past the
-- back enemy (its widths, as FighterView.knockBack's distance from its own place).
local THROW_TIME = 0.15
local MIN_THROW = 1.6
-- The ones behind stagger back this far.
local STAGGER = 0.4
local HOME_TIME = 0.35
local HOME_LIFT = 0.35
-- The rocks: how far they fly (canvas widths), how high (canvas heights) and how long.
local ROCK_THROWS = { { -0.06, 0.12, 0.5 }, { 0.07, 0.15, 0.55 }, { 0.03, 0.2, 0.6 } }

local KingpinsCrush = {}

function KingpinsCrush.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "KingpinsCrush", 3)
	local ground = FighterScene.holder(scene.groundLayer, "KingpinsCrushGround", 3)
	local home = scene.home()
	local height = scene.hero.height
	if #scene.targets == 0 then
		return
	end

	-- Front to back. The front one is the one he throws (the first hit).
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local frontIndex = order[1]
	local front: Spot = scene.targets[frontIndex]
	local back: Spot = scene.targets[order[#order]]
	local feet = FighterScene.strikeFeet(scene, front, OVERLAP)
	local land = CROUCH_TIME + LUNGE_TIME
	local heave = land + GRAB_TIME
	-- Where the thrown enemy comes down: a little past the back enemy (at least MIN_THROW of its widths).
	local throwWidths = math.max(MIN_THROW, (back.feet.X.Scale - front.feet.X.Scale) / front.width + 0.6)
	local landing = UDim2.fromScale(front.feet.X.Scale + front.width * throwWidths, front.feet.Y.Scale)
	local thrownLands = heave + THROW_TIME

	-- The crouch, then the lunge.
	scene.holdPose(CROUCH_TIME + 0.05)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CROUCH_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, feet, LUNGE_TIME, height * LUNGE_LIFT)
	end)

	-- The grab: a star of light where his hands close on it.
	FighterScene.pop(holder, "Star", pieces.star, front.center, land, { from = 0.3, to = 1, time = 0.3, zIndex = 6 })

	-- The heave: his punch pose, a huge burst, and the front enemy goes flying through the line.
	FighterScene.after(holder, heave, function()
		FighterScene.showPose(flyer, scene.poses.attack)
		for _, hit in FighterScene.hitsOn(scene, frontIndex) do
			hit.land()
		end
		scene.knockBack(frontIndex, throwWidths)
	end)
	FighterScene.pop(
		holder,
		"Burst",
		pieces.burst,
		front.center,
		heave,
		{ from = 0.4, to = 1.1, time = 0.45, zIndex = 6 }
	)
	FighterScene.pop(holder, "Whoosh", pieces.whoosh, front.center, heave + 0.03, {
		from = 0.5,
		to = 1,
		time = 0.3,
		zIndex = 5,
	})
	-- Speed lines stream behind it along its way.
	local lines = pieces.lines
	if lines then
		for step = 1, 3 do
			local share = step / 4
			local at = FighterScene.lerp(front.center, UDim2.fromScale(landing.X.Scale, front.center.Y.Scale), share)
			FighterScene.pop(holder, "Lines", lines, at, heave + THROW_TIME * share * 0.6, {
				from = 0.7,
				to = 1,
				time = 0.3,
				zIndex = 4,
			})
		end
	end

	-- Each enemy behind it takes a burst and staggers as it tumbles through them.
	local span = math.max(landing.X.Scale - front.feet.X.Scale, 0.001)
	for number, index in order do
		if number == 1 then
			continue
		end
		local spot: Spot = scene.targets[index]
		local share = math.clamp((spot.feet.X.Scale - front.feet.X.Scale) / span, 0, 1)
		local at = heave + THROW_TIME * share
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst2,
			spot.center,
			at,
			{ from = 0.4, to = 1, time = 0.35, zIndex = 6 }
		)
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			scene.knockBack(index, STAGGER)
		end)
	end

	-- It comes down at the back: fire, a crack, rocks and dust.
	FighterScene.pop(ground, "Crack", pieces.crack, landing, thrownLands, { from = 0.6, to = 1, time = 0.9 })
	FighterScene.pop(holder, "Ground", pieces.ground, landing, thrownLands, {
		anchor = Vector2.new(0.5, 1),
		from = 0.4,
		to = 1.1,
		time = 0.55,
		zIndex = 5,
	})
	FighterScene.after(holder, thrownLands, function()
		scene.impact(UDim2.fromScale(landing.X.Scale, front.center.Y.Scale))
	end)
	for number, throw in ROCK_THROWS do
		local piece = if number == 2 then pieces.pebble else pieces.rock
		local from = landing - UDim2.fromScale(0, height * 0.15)
		local to = UDim2.fromScale(landing.X.Scale + throw[1], landing.Y.Scale)
		FighterScene.arc(holder, "Rock", piece, from, to, throw[2], throw[3], thrownLands, 200 * (number % 2 * 2 - 1))
	end
	FighterScene.pop(ground, "Dust", pieces.dust, landing, thrownLands + 0.05, {
		anchor = Vector2.new(0.5, 1),
		from = 0.6,
		to = 1.1,
		time = 0.8,
	})

	-- He hops home.
	local leave = thrownLands + 0.3
	FighterScene.after(holder, leave, function()
		FighterScene.showPose(flyer, scene.poses.idle)
		FighterScene.hop(flyer, home, HOME_TIME, height * HOME_LIFT)
	end)
	FighterScene.after(holder, leave + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(leave + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return KingpinsCrush
