--!strict
-- Reptile's Tail Sweep (T1, 2026-12-12): a green streak whips past him as he springs to the front
-- enemy. Low in his tail-sweep pose (his ultimate pose), he swings: a huge green arc of his tail
-- sweeps through the enemies at the front, front to back, and a green burst pops on each as the arc
-- passes it (its hit, and its Slow); a second, smaller arc follows on the way back. The first hit
-- is the impact (a big green burst), and dust and a crack open under the line. Then he springs home,
-- where his Regen shows (its status icon). Pieces: arc, arc2, streak, burst, spark, dust, crack.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local CHARGE_TIME = 0.3
local LEAP_TIME = 0.3
local LEAP_LIFT = 0.45
-- He lands this share of the way from touching the front enemy to standing on it.
local OVERLAP = 0.1
-- The arc runs from his tail through the line to the back enemy hit in this long.
local SWEEP_TIME = 0.3
local RETURN_TIME = 0.25
-- The arc sits this high on the enemies (their heights), and his tail this high on him.
local ARC_LEVEL = 0.35
local HOME_TIME = 0.32
local HOME_LIFT = 0.4

local TailSweep = {}

function TailSweep.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TailSweep", 3)
	local ground = FighterScene.holder(scene.groundLayer, "TailSweepGround", 3)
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
	local front: Spot = scene.targets[order[1]]
	local back: Spot = scene.targets[order[#order]]
	local feet = FighterScene.strikeFeet(scene, front, OVERLAP)
	local swing = CHARGE_TIME + LEAP_TIME
	local level = height * ARC_LEVEL
	local startAt = UDim2.fromScale(feet.X.Scale, feet.Y.Scale - level)
	local endAt = UDim2.fromScale(back.feet.X.Scale + back.width * 0.3, back.feet.Y.Scale - level)

	-- The spring: a green streak whips past him.
	scene.holdPose(CHARGE_TIME + 0.05)
	FighterScene.pop(
		holder,
		"Streak",
		pieces.streak,
		FighterScene.fromFeet(home, height, Vector2.new(0.1, 0.35)),
		0.05,
		{
			from = 0.4,
			to = 1,
			time = 0.35,
			zIndex = 5,
		}
	)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, feet, LEAP_TIME, height * LEAP_LIFT)
	end)

	-- The sweep through the line, and the smaller one back.
	local arc = pieces.arc
	if arc then
		FighterScene.after(holder, swing, function()
			local sweep = FighterScene.image("Arc", arc, 5, holder)
			sweep.Position = startAt
			FighterScene.grow(sweep, 0.5, 1, 0.1, Enum.EasingStyle.Back)
			FighterScene.tween(sweep, SWEEP_TIME, { Position = endAt }, Enum.EasingStyle.Quad)
			FighterScene.fade(sweep, 0.15, SWEEP_TIME - 0.05)
			SceneClock.delay(SWEEP_TIME + 0.15, sweep.Destroy, sweep)
		end)
	end
	local arc2 = pieces.arc2
	if arc2 then
		FighterScene.after(holder, swing + SWEEP_TIME - 0.05, function()
			local sweep = FighterScene.image("Arc2", arc2, 4, holder)
			sweep.Position = endAt
			sweep.Rotation = 180
			sweep.ImageTransparency = 0.3
			FighterScene.grow(sweep, 0.5, 0.75, 0.1)
			FighterScene.tween(sweep, RETURN_TIME, { Position = startAt }, Enum.EasingStyle.Quad)
			FighterScene.fade(sweep, 0.12, RETURN_TIME - 0.05)
			SceneClock.delay(RETURN_TIME + 0.12, sweep.Destroy, sweep)
		end)
	end

	-- Each enemy is hit as the arc passes it.
	local span = math.max(endAt.X.Scale - startAt.X.Scale, 0.001)
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local share = math.clamp((spot.center.X.Scale - startAt.X.Scale) / span, 0, 1)
		local at = swing + SWEEP_TIME * share
		FighterScene.pop(holder, "Spark", pieces.spark, spot.center, at, { from = 0.3, to = 1, time = 0.3, zIndex = 6 })
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if number == 1 then
				scene.impact(spot.center)
			end
		end)
		if number == 1 then
			FighterScene.pop(
				holder,
				"Burst",
				pieces.burst,
				spot.center,
				at,
				{ from = 0.3, to = 1.1, time = 0.5, zIndex = 3 }
			)
		end
	end
	FighterScene.pop(
		ground,
		"Crack",
		pieces.crack,
		FighterScene.middleFeet(scene),
		swing + 0.1,
		{ from = 0.6, time = 0.8 }
	)
	FighterScene.pop(ground, "Dust", pieces.dust, feet, swing, {
		anchor = Vector2.new(0.5, 1),
		from = 0.5,
		to = 1.1,
		time = 0.7,
	})

	-- He springs home.
	local leave = swing + SWEEP_TIME + RETURN_TIME + 0.05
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

return TailSweep
