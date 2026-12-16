--!strict
-- Jugg Titan's Unstoppable Charge (T3, 2026-12-12): he hunches (his ultimate pose, the charge) and
-- charges straight through the whole line, red speed lines streaming behind him and a wedge of fire
-- in front. Each enemy takes a burst as he ploughs through it (its hit); the back one takes a huge
-- explosion as he slams into it (its hit and his finisher: the impact), a ring of fire and a crack
-- in the ground under it, rocks and dust flying. He skids to a stop past it, then runs home. His
-- Guard shows after it (its status icon). Pieces: push, lines, burst, burst2, boom, ring, crack, dust,
-- rock, puff.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local HUNCH_TIME = 0.3
-- How fast he charges, in canvas widths a second, and the least time the charge takes.
local CHARGE_SPEED = 1.4
local MIN_RUN = 0.3
-- He stops this far (his widths) past the back enemy.
local OVERRUN = 0.5
-- The push and the lines sit this high on him (his heights).
local PUSH_LEVEL = 0.45
local SKID_TIME = 0.3
local HOME_TIME = 0.35
local HOME_LIFT = 0.3
-- The rocks thrown up at the back: how far (canvas widths), how high (canvas heights), how long.
local ROCK_THROWS = { { -0.06, 0.13, 0.5 }, { 0.05, 0.17, 0.55 }, { 0.09, 0.1, 0.45 } }

local UnstoppableCharge = {}

function UnstoppableCharge.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "UnstoppableCharge", 3)
	local ground = FighterScene.holder(scene.groundLayer, "UnstoppableChargeGround", 3)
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
	local backIndex = order[#order]
	local back: Spot = scene.targets[backIndex]
	local stop = UDim2.fromScale(back.feet.X.Scale + scene.hero.width * OVERRUN, home.Y.Scale)
	local distance = math.max(stop.X.Scale - home.X.Scale, 0.01)
	local run = math.max(MIN_RUN, distance / CHARGE_SPEED)
	-- When his front reaches the canvas X `x`.
	local function reach(x: number): number
		local front = x - scene.hero.width * 0.45
		return HUNCH_TIME + run * math.clamp((front - home.X.Scale) / distance, 0, 1)
	end

	-- The hunch: a puff of dust as he digs in.
	scene.holdPose(HUNCH_TIME + 0.05)
	FighterScene.pop(ground, "Puff", pieces.puff, home - UDim2.fromScale(scene.hero.width * 0.35, 0), 0.05, {
		anchor = Vector2.new(0.6, 1),
		from = 0.5,
		to = 1,
		time = 0.45,
	})

	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, HUNCH_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.tween(flyer.frame, run, { Position = stop }, Enum.EasingStyle.Linear)
		-- The wedge of fire in front of him and the lines behind him ride with him.
		local frameSize = flyer.frame.Size
		local function ride(name: string, piece: FighterScene.Piece?, x: number, anchorX: number, zIndex: number)
			if piece == nil then
				return
			end
			local art = FighterScene.image(name, piece, zIndex, flyer.frame)
			art.AnchorPoint = Vector2.new(anchorX, 0.5)
			art.Size = UDim2.fromScale(piece.size.X.Scale / frameSize.X.Scale, piece.size.Y.Scale / frameSize.Y.Scale)
			art.Position = UDim2.fromScale(x, 1 - PUSH_LEVEL)
			art.ImageTransparency = 0.15
			FighterScene.grow(art, 0.5, 1, 0.1)
			FighterScene.tweenLater(run, art, 0.12, { ImageTransparency = 1 })
		end
		ride("Lines", pieces.lines, 0.2, 1, 3)
		ride("Push", pieces.push, 0.8, 0.3, 5)
	end)

	-- Each enemy as he ploughs through it; the back one takes the explosion.
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = reach(spot.feet.X.Scale - spot.width * 0.3)
		local last = index == backIndex
		if not last then
			FighterScene.pop(
				holder,
				"Burst",
				if number % 2 == 1 then pieces.burst else pieces.burst2,
				spot.center,
				at,
				{ from = 0.3, to = 1, time = 0.35, zIndex = 6 }
			)
		end
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if last then
				scene.impact(spot.center)
			end
		end)
	end

	-- The explosion at the back: fire, a ring and a crack under it, rocks and dust.
	local slam = reach(back.feet.X.Scale - back.width * 0.3)
	FighterScene.pop(holder, "Boom", pieces.boom, back.center, slam, { from = 0.3, to = 1.15, time = 0.55, zIndex = 6 })
	FighterScene.pop(ground, "Ring", pieces.ring, back.feet, slam, { from = 0.3, to = 1.15, time = 0.55 })
	FighterScene.pop(ground, "Crack", pieces.crack, back.feet, slam, { from = 0.6, to = 1, time = 1.0 })
	for number, throw in ROCK_THROWS do
		local from = back.feet - UDim2.fromScale(0, height * 0.2)
		local to = UDim2.fromScale(back.feet.X.Scale + throw[1], back.feet.Y.Scale)
		FighterScene.arc(
			holder,
			"Rock",
			pieces.rock,
			from,
			to,
			throw[2],
			throw[3],
			slam + 0.02,
			220 * (number % 2 * 2 - 1)
		)
	end

	-- He skids to a stop past it in a cloud of dust, then runs home.
	local halt = HUNCH_TIME + run
	FighterScene.pop(ground, "Dust", pieces.dust, stop, halt - 0.05, {
		anchor = Vector2.new(0.5, 1),
		from = 0.5,
		to = 1.1,
		time = 0.7,
	})
	local leave = halt + SKID_TIME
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

return UnstoppableCharge
