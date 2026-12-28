--!strict
-- Invisible Warrior's Destroyer's Spin (T1, 2026-12-12): crouched in his lunge (his ultimate pose),
-- a knife flick glints at each hand. He dashes into the enemy line and spins through it front to
-- back, a whirl of knife streaks around him; as he passes each enemy two crescent cuts sweep across
-- it and an X of knife cuts flashes on it (its hit, and its Wither). On the last one the X bursts
-- with sparks (the impact) and dust sprays off the ground at his feet. Then he dashes home. He then
-- Taunts and Reflects (their status icons show). Pieces: whirl, x, xBig, crescent, crescent2, flick,
-- dust, puff.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local CHARGE_TIME = 0.35
-- From his place to the front enemy.
local DASH_TIME = 0.18
-- From one enemy to the next, smaller on a long line so they all fit in LINE_TIME.
local PASS_GAP = 0.2
local LINE_TIME = 0.8
-- He passes this share of the way from touching each enemy to standing on it.
local OVERLAP = 0.55
-- His knives in his ultimate pose, in his heights from his feet.
local HANDS = { Vector2.new(0.42, 0.32), Vector2.new(-0.2, 0.36) }
-- The whirl turns this many degrees on each pass, and sits this high on him (his heights).
local WHIRL_TURN = 25
local WHIRL_LEVEL = 0.45
local CUT_TIME = 0.28
local HOME_TIME = 0.24

local DestroyersSpin = {}

-- A crescent cut that sweeps across `spot`, from above it down through it.
local function sweepCut(holder: Frame, piece: Piece?, spot: Spot, at: number, flip: boolean)
	if piece == nil then
		return
	end
	FighterScene.after(holder, at, function()
		local cut = FighterScene.image("Cut", piece, 4, holder)
		local side = if flip then -1 else 1
		cut.Position = FighterScene.on(spot, Vector2.new(-0.2 * side, 0.75))
		cut.Rotation = if flip then 200 else 20
		FighterScene.grow(cut, 0.6, 1.05, CUT_TIME * 0.5, Enum.EasingStyle.Back)
		FighterScene.tween(cut, CUT_TIME, {
			Position = FighterScene.on(spot, Vector2.new(0.15 * side, 0.4)),
			Rotation = cut.Rotation + 35 * side,
		})
		FighterScene.fade(cut, CUT_TIME * 0.5, CUT_TIME * 0.5)
		SceneClock.delay(CUT_TIME, cut.Destroy, cut)
	end)
end

function DestroyersSpin.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "DestroyersSpin", 3)
	local ground = FighterScene.holder(scene.groundLayer, "DestroyersSpinGround", 3)
	local home = scene.home()
	local height = scene.hero.height
	local count = #scene.targets
	if count == 0 then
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
	local gap = math.min(PASS_GAP, LINE_TIME / math.max(1, count - 1))
	local function passTime(number: number): number
		return CHARGE_TIME + DASH_TIME + (number - 1) * gap
	end
	local last = passTime(count)

	-- The crouch: a glint at each knife, a puff of dust behind him.
	scene.holdPose(CHARGE_TIME + 0.05)
	for side, hand in HANDS do
		FighterScene.pop(holder, "Flick", pieces.flick, FighterScene.fromFeet(home, height, hand), 0.05 * side, {
			from = 0.3,
			to = 0.9,
			time = 0.3,
			rotation = if side == 1 then 0 else 180,
			zIndex = 5,
		})
	end
	FighterScene.pop(
		ground,
		"Puff",
		pieces.puff,
		home - UDim2.fromScale(0.02, 0),
		CHARGE_TIME - 0.05,
		{ anchor = Vector2.new(0.7, 1), time = 0.5 }
	)

	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
	end)

	-- The whirl rides on him from the dash to the last enemy.
	local whirl = pieces.whirl
	if whirl then
		FighterScene.after(holder, CHARGE_TIME, function()
			local swirl = FighterScene.image("Whirl", whirl, 6, flyer.frame)
			swirl.Size = UDim2.fromScale(
				whirl.size.X.Scale / flyer.frame.Size.X.Scale,
				whirl.size.Y.Scale / flyer.frame.Size.Y.Scale
			)
			swirl.Position = UDim2.fromScale(0.5, 1 - WHIRL_LEVEL)
			swirl.ImageTransparency = 0.15
			FighterScene.grow(swirl, 0.5, 1, 0.12, Enum.EasingStyle.Back)
			local spin = last - CHARGE_TIME + 0.1
			FighterScene.tween(swirl, spin, { Rotation = WHIRL_TURN * count }, Enum.EasingStyle.Linear)
			FighterScene.tweenLater(spin, swirl, 0.12, { ImageTransparency = 1 })
		end)
	end

	-- The passes: from where he was to just past each enemy.
	local from = home
	local leave = CHARGE_TIME
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = passTime(number)
		local final = number == count
		local feet = FighterScene.strikeFeet(scene, spot, OVERLAP)
		local start, previous = leave, from
		FighterScene.after(holder, start, function()
			flyer.frame.Position = previous
			FighterScene.tween(flyer.frame, at - start, { Position = feet }, Enum.EasingStyle.Quad)
		end)
		sweepCut(
			holder,
			if number % 2 == 1 then pieces.crescent else pieces.crescent2,
			spot,
			at - 0.06,
			number % 2 == 0
		)
		FighterScene.pop(
			holder,
			"X",
			if final then pieces.xBig else pieces.x,
			spot.center,
			at,
			{ from = 0.3, to = if final then 1.15 else 1, time = if final then 0.55 else 0.4, zIndex = 6 }
		)
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if final then
				scene.impact(spot.center)
			end
		end)
		if final then
			FighterScene.pop(
				ground,
				"Dust",
				pieces.dust,
				feet,
				at,
				{ anchor = Vector2.new(0.5, 1), from = 0.5, time = 0.6 }
			)
		end
		from = feet
		leave = at
	end

	-- He dashes home.
	local back = last + 0.12
	FighterScene.after(holder, back, function()
		FighterScene.showPose(flyer, scene.poses.idle)
		FighterScene.tween(flyer.frame, HOME_TIME, { Position = home }, Enum.EasingStyle.Quad)
	end)
	FighterScene.after(holder, back + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	-- If the scene is cut short, he still shows again.
	SceneClock.delay(back + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return DestroyersSpin
