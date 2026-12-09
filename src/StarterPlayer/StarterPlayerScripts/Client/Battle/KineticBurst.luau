--!strict
-- Panther Hero's Kinetic Burst: he drops into a crouch (his ultimate pose) as his suit soaks up
-- energy, a purple ring closing in on him and arrows flashing at his feet. Then he sprints from
-- enemy to enemy, front to back, leaving purple afterimages and speed streaks behind, and claws
-- each one as he reaches it (each a hit): a different claw mark on each, a big X on the last. He
-- springs back to his place, and the energy his suit stored bursts out of him: a spiked ring flares
-- and purple sparks shoot to every other living hero (the energy they get). Pieces: ring, chevrons,
-- wave, streak, claws, claws2, claws3, x, burst, spark, spikyRing.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Flyer = FighterScene.Flyer

local CHARGE_TIME = 0.3
-- Each dash takes DASH_TIME, then he stays STAY_TIME clawing; fewer seconds each when the line is
-- long, so the whole run takes no more than RUN_TIME.
local DASH_TIME = 0.1
local STAY_TIME = 0.16
local RUN_TIME = 2.0
-- He stops this share of the way from touching each enemy to standing on it.
local OVERLAP = 0.3
-- Afterimages left along each dash.
local GHOSTS = 3
local GHOST_TIME = 0.22
local GHOST_TINT = Color3.fromRGB(200, 150, 255)
local HOME_TIME = 0.3
local HOME_HOP = 0.08
local SPARK_TIME = 0.25
-- His chest, in his heights from his feet.
local CHEST = Vector2.new(0.05, 0.5)

local KineticBurst = {}

-- A fading purple copy of his pose at `feet`.
local function ghost(holder: Frame, flyer: Flyer, feet: UDim2, transparency: number)
	local copy = flyer.picture:Clone()
	copy.Name = "Afterimage"
	copy.AnchorPoint = Vector2.new(0.5, 1)
	copy.Position = feet
	copy.Size = flyer.frame.Size
	copy.ImageColor3 = GHOST_TINT
	copy.ImageTransparency = transparency
	copy.ZIndex = 3
	copy.Parent = holder
	FighterScene.tween(copy, GHOST_TIME, { ImageTransparency = 1 }, Enum.EasingStyle.Linear)
	task.delay(GHOST_TIME, copy.Destroy, copy)
end

function KineticBurst.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "KineticBurst", 4.5)
	local home = scene.home()
	local height = scene.hero.height
	local random = Random.new()
	local chest = function(feet: UDim2): UDim2
		return FighterScene.fromFeet(feet, height, CHEST)
	end

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local step = math.min(DASH_TIME + STAY_TIME, RUN_TIME / math.max(#order, 1))
	local dash = step * DASH_TIME / (DASH_TIME + STAY_TIME)
	local claws = { pieces.claws, pieces.claws2, pieces.claws3 }

	-- The charge, in his place.
	scene.holdPose(CHARGE_TIME + 0.1)
	FighterScene.pop(holder, "Ring", pieces.ring, chest(home), 0, { from = 2.2, to = 0.4, time = CHARGE_TIME * 1.2 })
	for arrow = 0, 1 do
		FighterScene.pop(
			holder,
			"Chevrons",
			pieces.chevrons,
			FighterScene.fromFeet(home, height, Vector2.new(0.35 + arrow * 0.3, 0.1)),
			0.05 + arrow * 0.08,
			{ from = 0.4, to = 1.1, time = 0.3 }
		)
	end

	-- The run: he's a copy that sprints along the line.
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
	end)

	local from = home
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local start = CHARGE_TIME + step * (number - 1)
		local arrive = start + dash
		local feet = FighterScene.strikeFeet(scene, spot, OVERLAP)
		local previous = from
		from = feet
		local last = number == #order

		-- The dash: streaks, the rush of energy around him and afterimages behind.
		FighterScene.after(holder, start, function()
			FighterScene.showPose(flyer, scene.poses.ultimate)
			flyer.frame.Position = previous
			FighterScene.tween(flyer.frame, dash, { Position = feet }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local streak = pieces.streak
			if streak then
				local line = FighterScene.stretch(holder, "Streak", streak, chest(previous), chest(feet), 0.8, 2)
				FighterScene.fade(line, 0.15, dash)
			end
			for copy = 1, GHOSTS do
				local share = copy / (GHOSTS + 1)
				task.delay(dash * share, function()
					if holder.Parent then
						ghost(holder, flyer, FighterScene.lerp(previous, feet, share), 0.2 + 0.15 * (GHOSTS - copy))
					end
				end)
			end
		end)
		FighterScene.pop(
			holder,
			"Wave",
			pieces.wave,
			chest(feet),
			start + dash * 0.5,
			{ from = 0.6, to = 1, time = dash + 0.08, zIndex = 2 }
		)

		-- The claws.
		FighterScene.after(holder, arrive, function()
			FighterScene.showPose(flyer, scene.poses.attack)
			if number == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FighterScene.pop(
			holder,
			"Claws",
			if last then pieces.x else claws[(number - 1) % #claws + 1],
			spot.center,
			arrive,
			{
				from = 0.5,
				to = if last then 1.2 else 1.05,
				time = 0.35,
				rotation = if last then 0 else random:NextNumber(-20, 20),
				zIndex = 5,
			}
		)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			spot.center,
			arrive + 0.02,
			{ from = 0.3, to = if last then 1.3 else 0.8, time = 0.3, zIndex = 4 }
		)
		FighterScene.pop(
			holder,
			"Spark",
			pieces.spark,
			FighterScene.on(spot, Vector2.new(random:NextNumber(-0.3, 0.3), random:NextNumber(0.6, 0.9))),
			arrive + 0.05,
			{ from = 0.4, to = 1.2, time = 0.25, zIndex = 5 }
		)
		if last then
			FighterScene.pop(
				holder,
				"SpikyRing",
				pieces.spikyRing,
				spot.center,
				arrive,
				{ from = 0.3, to = 1.4, time = 0.4 }
			)
		end
	end

	-- He springs home and the stored energy bursts out of him to the team.
	local back = CHARGE_TIME + step * #order
	FighterScene.after(holder, back, function()
		FighterScene.showPose(flyer, scene.poses.ultimate)
		FighterScene.hop(flyer, home, HOME_TIME, HOME_HOP)
	end)
	FighterScene.after(holder, back + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
		scene.holdPose(0.5)
		local core = chest(home)
		FighterScene.pop(holder, "Release", pieces.spikyRing, core, 0, { from = 0.3, to = 1.3, time = 0.45 })
		FighterScene.pop(holder, "ReleaseRing", pieces.ring, core, 0.05, { from = 0.3, to = 1.6, time = 0.4 })
		for number, ally in scene.allies do
			local delay = (number - 1) * 0.05
			FighterScene.throw(holder, "Energy", pieces.spark, core, ally.center, SPARK_TIME, delay, function()
				if holder.Parent then
					FighterScene.pop(
						holder,
						"Charged",
						pieces.ring,
						ally.center,
						0,
						{ from = 0.2, to = 0.8, time = 0.35 }
					)
					FighterScene.pop(
						holder,
						"ChargedSpark",
						pieces.spark,
						ally.center,
						0,
						{ from = 0.4, to = 1.3, time = 0.3 }
					)
				end
			end, 360)
		end
	end)
	-- If the scene is cut short, he still shows again.
	task.delay(back + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return KineticBurst
