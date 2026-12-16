--!strict
-- Wildheart Alpha's Alpha Instinct (AT1, ascended Beasto; docs/ASCENSION.md): crouched in his
-- pounce (the ultimate pose), he leaps high and crashes down in the middle of the enemy line. The
-- ground erupts in blue energy where he lands, rocks flying, two spikes of it bursting up either
-- side, and a shock ring rolls out along the ground; a blue claw swipe flashes on each enemy as its
-- hit lands. He stays a beat among them, then bounds home. His Taunt and dodge show after it (their
-- status icons), and each dodge's claw back is his attack's swipe. Pieces: eruption, ring, swipe,
-- spike, rock, rock2.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local CROUCH = 0.25
local LEAP_TIME = 0.42
-- How high the leap goes, in his heights.
local LEAP_LIFT = 1.3
-- The swipes land one after another, front to back, this far apart.
local SWIPE_GAP = 0.04
-- How long he stays among them, and his bound home.
local STAY = 0.45
local HOME_TIME = 0.4
local HOME_LIFT = 0.6
-- The spikes burst up this far either side of where he lands (his widths).
local SPIKE_OUT = 0.75

local AlphaInstinct = {}

function AlphaInstinct.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "AlphaInstinct", 3)
	local ground = FighterScene.holder(scene.groundLayer, "AlphaInstinctGround", 3)
	local home = scene.home()
	local height = scene.hero.height
	if #scene.targets == 0 then
		return
	end

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local landing = FighterScene.middleFeet(scene)
	local land = CROUCH + LEAP_TIME

	-- The pounce: he crouches, then leaps.
	scene.holdPose(CROUCH + 0.05)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CROUCH, function()
		scene.setHidden(true, flyer)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, landing, LEAP_TIME, height * LEAP_LIFT)
	end)

	-- The landing: the ground erupts, the ring rolls out, spikes burst up and rocks fly.
	FighterScene.pop(holder, "Eruption", pieces.eruption, landing, land - 0.02, {
		anchor = Vector2.new(0.5, 1),
		from = 0.3,
		to = 1.1,
		time = 0.75,
		zIndex = 5,
	})
	FighterScene.pop(ground, "Ring", pieces.ring, landing, land, { from = 0.3, to = 1.4, time = 0.6 })
	for side = -1, 1, 2 do
		local feet = UDim2.fromScale(landing.X.Scale + side * scene.hero.width * SPIKE_OUT, landing.Y.Scale)
		FighterScene.rise(holder, "Spike", pieces.spike, feet, land + 0.05, { rise = 0.12, hold = 0.25, sink = 0.2 }, 4)
		local from = FighterScene.fromFeet(landing, height, Vector2.new(0, 0.3))
		local to = UDim2.fromScale(landing.X.Scale + side * 0.07, landing.Y.Scale)
		FighterScene.arc(holder, "Rock", pieces.rock, from, to, height * 0.5, 0.5, land, 220 * side)
		local to2 = UDim2.fromScale(landing.X.Scale + side * 0.11, landing.Y.Scale)
		FighterScene.arc(holder, "Rock", pieces.rock2, from, to2, height * 0.35, 0.45, land + 0.04, -160 * side)
	end
	FighterScene.after(holder, land, function()
		scene.impact(FighterScene.fromFeet(landing, height, Vector2.new(0, 0.5)))
	end)

	-- A claw swipe on each enemy as its hit lands.
	for number, index in order do
		local spot = scene.targets[index]
		local at = land + 0.03 + (number - 1) * SWIPE_GAP
		FighterScene.pop(
			holder,
			"Swipe",
			pieces.swipe,
			spot.center,
			at,
			{ from = 0.5, to = 1.1, time = 0.35, zIndex = 6, rotation = if number % 2 == 0 then 15 else -15 }
		)
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end

	-- He stays a beat among them, then bounds home.
	local leave = land + STAY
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

return AlphaInstinct
