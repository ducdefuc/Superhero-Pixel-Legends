--!strict
-- Arrow Hero's Explosive Arrow (designed by Codex, batch 6): holding his draw, a purple glint runs
-- along the nocked arrow to its fire tip, where the fuse flares. He lets go (his attack pose) and
-- the one flaming arrow, a purple streak behind it, flies into the front enemy's chest: a big
-- orange blast with a white core and a low smoke puff behind its boots (its 6x hit, the impact).
-- Out of the top of the blast a hot fragment arcs over the line to each enemy behind it, the
-- farther ones higher, each landing that enemy's 1.5x hit with a small flash and a puff. The smoke
-- drifts apart and is gone by the end. Pieces: drawGlint, flash, arrow, streak, explosion,
-- fragment, smoke, puff.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- His draw hand and the arrow's fire tip in his ultimate pose (his widths across, heights up).
local DRAW_HAND = Vector2.new(-0.22, 0.6)
local ARROW_TIP = Vector2.new(0.6, 0.62)
-- The glint reaches the tip and the fuse flares; then he lets go.
local FUSE_TIME = 0.3
local RELEASE_TIME = 0.36
-- The arrow strikes the front enemy this high (its heights).
local STRIKE_TIME = 0.68
local STRIKE_UP = 0.58
-- The fragments leave the blast this far above its middle (front enemy's heights) and land this
-- high on each enemy behind it: the first at FIRST_FRAGMENT, then at most FRAGMENT_GAP apart, all
-- within FRAGMENT_SPAN.
local FRAGMENT_LAUNCH = 0.72
local FRAGMENT_FROM = 0.36
local FIRST_FRAGMENT = 0.97
local FRAGMENT_GAP = 0.13
local FRAGMENT_SPAN = 0.63
-- How high above its straight path a fragment flies (hero heights): the nearest, and the farthest.
local LOW_LIFT = 0.42
local HIGH_LIFT = 0.9
-- Sizes against the pieces' own: the fuse flash, a rear enemy's flash.
local FUSE_FLASH = 0.33 / 0.88
local REAR_FLASH = 0.48 / 0.88
local DONE_TIME = 2.2

local ExplosiveArrow = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- A puff of `piece` on the ground behind `spot`'s boots that swells, drifts back and fades.
local function puff(ground: Frame, piece: Piece?, spot: Spot, delay: number, scale: number, life: number)
	if piece == nil then
		return
	end
	FighterScene.after(ground, delay, function()
		local label = FighterScene.image("Smoke", piece, 1, ground)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = onSpot(spot, Vector2.new(0.3, -0.05))
		label.Size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
		label.ImageTransparency = 0.2
		FighterScene.grow(label, 0.5, 1.15, life * 0.4)
		FighterScene.tween(label, life, {
			Position = onSpot(spot, Vector2.new(0.55, 0.15)),
			ImageTransparency = 1,
		}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		SceneClock.delay(life, label.Destroy, label)
	end)
end

-- A fragment flying from `from` to `to` over `duration` after `delay`, `lift` canvas heights above
-- the straight line at its top and turning along its path; onArrive runs when it lands.
local function fling(
	holder: Frame,
	piece: Piece?,
	from: UDim2,
	to: UDim2,
	lift: number,
	duration: number,
	delay: number,
	onArrive: () -> ()
)
	FighterScene.after(holder, delay, function()
		if piece == nil then
			SceneClock.delay(duration, onArrive)
			return
		end
		local slope = FighterScene.angle(holder, from, to)
		-- The frame goes straight across; the fragment inside it goes up and comes down.
		local frame = Instance.new("Frame")
		frame.Name = "Fragment"
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Size = piece.size
		frame.Position = from
		frame.ZIndex = 3
		frame.Parent = holder
		local art = FighterScene.image("Art", piece, 3, frame)
		art.Size = UDim2.fromScale(1, 1)
		art.Position = UDim2.fromScale(0.5, 0.5)
		local steep = math.deg(math.atan2(lift * 4, math.max(FighterScene.length(holder, from, to) * ASPECT, 0.01)))
		art.Rotation = slope - steep
		local half = duration / 2
		local up = UDim2.fromScale(0.5, 0.5 - lift / piece.size.Y.Scale)
		FighterScene.tween(art, half, { Position = up }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		FighterScene.tweenLater(half, art, half, {
			Position = UDim2.fromScale(0.5, 0.5),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FighterScene.tween(art, duration, { Rotation = slope + steep }, Enum.EasingStyle.Linear)
		FighterScene.tween(frame, duration, { Position = to }, Enum.EasingStyle.Linear)
		SceneClock.delay(duration, function()
			frame:Destroy()
			onArrive()
		end)
	end)
end

function ExplosiveArrow.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ExplosiveArrow", DONE_TIME + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "ExplosiveArrowSmoke", DONE_TIME + 0.3)
	local height = scene.hero.height
	local home = scene.home()
	local tip = scene.onHero(ARROW_TIP)
	local hand = scene.onHero(DRAW_HAND)
	scene.holdPose(RELEASE_TIME)

	-- The draw: a glint runs along the shaft to the tip, where the fuse flares.
	local glint = pieces.drawGlint
	if glint then
		FighterScene.after(holder, 0, function()
			local label = FighterScene.image("DrawGlint", glint, 4, holder)
			label.Position = hand
			FighterScene.grow(label, 0.4, 1, 0.08)
			FighterScene.tween(label, FUSE_TIME, { Position = tip }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			FighterScene.tweenLater(FUSE_TIME, label, 0.1, { ImageTransparency = 1 })
			SceneClock.delay(FUSE_TIME + 0.1, label.Destroy, label)
		end)
	end
	FighterScene.pop(holder, "Fuse", pieces.flash, tip, FUSE_TIME, {
		from = FUSE_FLASH * 0.3,
		to = FUSE_FLASH,
		time = 0.2,
		zIndex = 4,
	})

	local front = scene.targets[1]
	-- The release: his attack pose at home while the arrow flies.
	local flyer = FighterScene.flyer(holder, scene.poses.attack, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, RELEASE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
	end)
	FighterScene.after(holder, STRIKE_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(STRIKE_TIME + 0.05, function()
		-- In case the battle reloaded meanwhile.
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
	if front == nil then
		return
	end

	local strike = onSpot(front, Vector2.new(0, STRIKE_UP))
	local flight = STRIKE_TIME - RELEASE_TIME
	-- The arrow, anchored at its nose, and its streak just behind it.
	local arrow, streak = pieces.arrow, pieces.streak
	FighterScene.after(holder, RELEASE_TIME, function()
		local turn = FighterScene.angle(holder, tip, strike)
		local back = UDim2.fromScale(0, 0)
		if arrow then
			back = UDim2.fromScale(arrow.size.X.Scale * 0.55, 0)
		end
		if streak then
			local tail = FighterScene.image("Streak", streak, 3, holder)
			tail.AnchorPoint = Vector2.new(1, 0.5)
			tail.Rotation = turn
			tail.Position = tip - back
			FighterScene.tween(tail, flight, { Position = strike - back }, Enum.EasingStyle.Linear)
			SceneClock.delay(flight, tail.Destroy, tail)
		end
		if arrow then
			local shot = FighterScene.image("Arrow", arrow, 4, holder)
			shot.AnchorPoint = Vector2.new(1, 0.5)
			shot.Rotation = turn
			shot.Position = tip
			FighterScene.tween(shot, flight, { Position = strike }, Enum.EasingStyle.Linear)
			SceneClock.delay(flight, shot.Destroy, shot)
		end
	end)

	-- The front enemy: the blast, its 6x hit and the impact.
	FighterScene.after(holder, STRIKE_TIME, function()
		for _, hit in FighterScene.hitsOn(scene, 1) do
			hit.land()
		end
		scene.impact(strike)
	end)
	FighterScene.pop(holder, "Explosion", pieces.explosion, strike, STRIKE_TIME, { from = 0.3, time = 0.7, zIndex = 3 })
	FighterScene.pop(holder, "Core", pieces.flash, strike, STRIKE_TIME, { from = 0.5, time = 0.35, zIndex = 4 })
	puff(ground, pieces.smoke, front, STRIKE_TIME, 1, 0.9)

	-- The fragments, one to each enemy behind the front one.
	local rear = #scene.targets - 1
	local gap = math.min(FRAGMENT_GAP, FRAGMENT_SPAN / math.max(1, rear - 1))
	local launch = onSpot(front, Vector2.new(0, STRIKE_UP + FRAGMENT_FROM))
	for index = 2, #scene.targets do
		local spot = scene.targets[index]
		local rank = index - 2
		local arrive = FIRST_FRAGMENT + rank * gap
		local lift = if rear >= 2 then LOW_LIFT + (HIGH_LIFT - LOW_LIFT) * rank / (rear - 1) else LOW_LIFT
		local land = onSpot(spot, Vector2.new(0, STRIKE_UP))
		fling(
			holder,
			pieces.fragment,
			launch,
			land,
			lift * height,
			arrive - FRAGMENT_LAUNCH,
			FRAGMENT_LAUNCH,
			function()
				for _, hit in FighterScene.hitsOn(scene, index) do
					hit.land()
				end
				if holder.Parent == nil then
					return
				end
				FighterScene.pop(holder, "RearFlash", pieces.flash, land, 0, {
					from = REAR_FLASH * 0.4,
					to = REAR_FLASH,
					time = 0.3,
					zIndex = 4,
				})
				puff(ground, pieces.puff, spot, 0, 1, DONE_TIME - arrive)
			end
		)
	end

	-- The front smoke splits into two puffs that drift apart and fade.
	local smoke = pieces.smoke
	if smoke then
		for side = -1, 1, 2 do
			FighterScene.after(ground, 1.6, function()
				local label = FighterScene.image("Drift", smoke, 1, ground)
				label.AnchorPoint = Vector2.new(0.5, 1)
				label.Position = onSpot(front, Vector2.new(0.4, 0.1))
				label.Size = UDim2.fromScale(smoke.size.X.Scale * 0.6, smoke.size.Y.Scale * 0.6)
				label.ImageTransparency = 0.4
				FighterScene.tween(label, DONE_TIME - 1.6, {
					Position = onSpot(front, Vector2.new(0.4 + side * 0.35, 0.45)),
					ImageTransparency = 1,
				}, Enum.EasingStyle.Sine)
				SceneClock.delay(DONE_TIME - 1.6, label.Destroy, label)
			end)
		end
	end
end

return ExplosiveArrow
