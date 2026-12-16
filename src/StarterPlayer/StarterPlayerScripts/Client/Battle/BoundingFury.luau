--!strict
-- Beasto's Bounding Fury (designed by Codex, batch 4): crouched in his pounce (his ultimate pose),
-- two blue paw-hooks flex at his claws and a ring tightens at his feet as he launches. He bounds
-- onto the enemies one after another, front to back: on each landing two hooks close in from
-- either side of the enemy like paws catching it (its hit), a flash between them and dust kicked
-- back off his foot, and he springs straight from that landing into the next, high and low in turn.
-- The last bound is the highest, its hooks open wider and a spiked rim bursts round his feet as he
-- lands (the impact). Then he leaps home. Pieces: leftHook, rightHook, toeRing, contact, dust,
-- landingRim.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local CHARGE_TIME = 0.35
local FIRST_HIT = 0.74
-- The time between landings, smaller on a long line so they all fit in LINE_TIME.
local HIT_GAP = 0.31
local LINE_TIME = 1.14
-- How high each bound goes, in his heights: the first, the ones between (in turn) and the last.
local FIRST_LIFT = 0.75
local MIDDLE_LIFTS = { 0.48, 0.68 }
local LAST_LIFT = 1.05
-- A bound shorter than this gets lower.
local FULL_BOUND = 0.23
local SPRING_DELAY = 0.04
-- He lands this share of the way from touching each enemy to standing on it.
local OVERLAP = 0.3
-- The hooks close in from this far either side of the enemy (its widths from its middle), stop
-- this far out, at this height (its heights from its feet).
local HOOK_FROM = 0.75
local HOOK_TO = 0.32
local HOOK_LEVEL = 0.62
local HOOK_TIME = 0.07
local LAST_OPEN = 1.25
-- His paws in his ultimate pose, in his heights from his feet.
local PAWS = { Vector2.new(-0.35, 0.55), Vector2.new(0.4, 0.5) }
-- The hooks that flex at his paws before he launches, at this share of their size.
local FLEX_SIZE = 0.55
local HOME_TIME = 0.36
local HOME_LIFT = 0.5

local BoundingFury = {}

-- A clump of dust at `feet` that scoots `distance` (canvas widths; minus is back) along the floor.
local function scoot(holder: Instance, piece: Piece?, feet: UDim2, distance: number, delay: number, scale: number)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local cloud = FighterScene.image("Dust", piece, 2, holder)
		cloud.AnchorPoint = Vector2.new(0.5, 1)
		cloud.Position = feet
		FighterScene.grow(cloud, scale * 0.5, scale, 0.15)
		FighterScene.tween(cloud, 0.4, { Position = feet + UDim2.fromScale(distance, 0) })
		FighterScene.fade(cloud, 0.25, 0.15)
		SceneClock.delay(0.4, cloud.Destroy, cloud)
	end)
end

-- Two hooks that close in on `spot` from either side over HOOK_TIME, ending at `at`.
local function closeHooks(holder: Frame, scene: Scene, spot: Spot, at: number, open: number)
	for side = -1, 1, 2 do
		local piece = if side < 0 then scene.pieces.leftHook else scene.pieces.rightHook
		if piece then
			FighterScene.after(holder, at - HOOK_TIME, function()
				local hook = FighterScene.image("Hook", piece, 5, holder)
				local from = FighterScene.on(spot, Vector2.new(side * HOOK_FROM * open, HOOK_LEVEL))
				local to = FighterScene.on(spot, Vector2.new(side * HOOK_TO * open, HOOK_LEVEL))
				hook.Position = from
				hook.Rotation = side * 12
				hook.Size = UDim2.fromScale(piece.size.X.Scale * open, piece.size.Y.Scale * open)
				FighterScene.tween(
					hook,
					HOOK_TIME,
					{ Position = to, Rotation = 0 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				FighterScene.fade(hook, 0.12, HOOK_TIME + 0.08)
				SceneClock.delay(HOOK_TIME + 0.2, hook.Destroy, hook)
			end)
		end
	end
end

function BoundingFury.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BoundingFury", 3.5)
	local ground = FighterScene.holder(scene.groundLayer, "BoundingFuryGround", 3.5)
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
	local gap = math.min(HIT_GAP, LINE_TIME / math.max(1, count - 1))
	local function hitTime(number: number): number
		return FIRST_HIT + (number - 1) * gap
	end
	local last = hitTime(count)

	-- The crouch: the hooks flex at his paws, the ring tightens, dust kicks back as he launches.
	scene.holdPose(CHARGE_TIME + 0.05)
	for side, paw in PAWS do
		local piece = if side == 1 then pieces.leftHook else pieces.rightHook
		local at = FighterScene.fromFeet(home, height, paw)
		if piece then
			FighterScene.after(holder, 0.05, function()
				local hook = FighterScene.image("Flex", piece, 3, holder)
				hook.Position = at + UDim2.fromScale(if side == 1 then -0.03 else 0.03, 0)
				hook.ImageTransparency = 0.5
				hook.Size = UDim2.fromScale(piece.size.X.Scale * FLEX_SIZE, piece.size.Y.Scale * FLEX_SIZE)
				FighterScene.tween(hook, 0.25, { Position = at })
				FighterScene.fade(hook, 0.1, 0.22)
				SceneClock.delay(0.33, hook.Destroy, hook)
			end)
		end
	end
	FighterScene.pop(ground, "ToeRing", pieces.toeRing, home, 0, { from = 1.4, to = 0.6, time = CHARGE_TIME })
	scoot(ground, pieces.dust, home, -0.05, CHARGE_TIME - 0.03, 0.8)

	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
	end)

	-- The bounds: each from where he last landed onto the next enemy.
	local from = home
	local leave = CHARGE_TIME
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = hitTime(number)
		local final = number == count
		local feet = FighterScene.strikeFeet(scene, spot, OVERLAP)
		local lift = if number == 1
			then (if final then LAST_LIFT else FIRST_LIFT)
			elseif final then LAST_LIFT
			else MIDDLE_LIFTS[(number - 2) % #MIDDLE_LIFTS + 1]
		if number > 1 then
			lift *= math.min(1, gap / FULL_BOUND)
		end
		local start = leave
		local previous = from
		FighterScene.after(holder, start, function()
			FighterScene.showPose(flyer, scene.poses.ultimate)
			flyer.frame.Position = previous
			FighterScene.hop(flyer, feet, at - start, height * lift)
		end)
		-- A dim ring where he'll come down.
		FighterScene.pop(
			ground,
			"Landing",
			pieces.toeRing,
			feet,
			start + (at - start) * 0.4,
			{ from = 1.3, to = 0.8, time = (at - start) * 0.9 }
		)

		-- The catch.
		local open = if final then LAST_OPEN else 1
		closeHooks(holder, scene, spot, at, open)
		FighterScene.after(holder, at, function()
			FighterScene.showPose(flyer, scene.poses.attack)
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if final then
				scene.impact(spot.center)
			end
		end)
		FighterScene.pop(
			holder,
			"Contact",
			pieces.contact,
			FighterScene.on(spot, Vector2.new(0, HOOK_LEVEL)),
			at,
			{ from = 0.4, to = if final then 1.3 else 1, time = 0.25, zIndex = 6 }
		)
		scoot(ground, pieces.dust, feet, -0.05, at, 0.7)
		if final then
			FighterScene.pop(ground, "Rim", pieces.landingRim, feet, at, { from = 0.3, to = 1.1, time = 0.45 })
			scoot(ground, pieces.dust, feet, -0.08, at + 0.02, 1)
			scoot(ground, pieces.dust, feet, 0.08, at + 0.02, 1)
		end

		from = feet
		leave = at + SPRING_DELAY
	end

	-- He leaps home.
	local back = math.max(1.07, last + 0.1)
	FighterScene.after(holder, back, function()
		FighterScene.showPose(flyer, scene.poses.ultimate)
		FighterScene.hop(flyer, home, HOME_TIME, height * HOME_LIFT)
	end)
	FighterScene.after(holder, back + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	scoot(ground, pieces.dust, home, 0, back + HOME_TIME, 0.6)
	-- If the scene is cut short, he still shows again.
	SceneClock.delay(back + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return BoundingFury
