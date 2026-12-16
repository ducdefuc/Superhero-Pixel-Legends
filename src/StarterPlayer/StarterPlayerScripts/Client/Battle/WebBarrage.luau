--!strict
-- Spider Hero's Web Barrage (designed by Codex, batch 5): in his spread-eagle pose a glint grows at
-- each wrist and web loops tighten round them. He leaps forward and fires a towline from his raised
-- wrist that catches on a web knot high over the enemy line, and swings along it through the
-- enemies front to back: as he passes each one he slips a web dart onto its hips, its hit lands, the
-- binding cinches on (BattleView keeps it on while the stun lasts) and a web pins flat under its
-- feet. At the last one he dips and kicks a crossband into the binding and a broad web stamp snaps
-- open on the floor behind it (the impact). Then he reels the line in and springs home. Pieces:
-- glint, coil, towline, knot, dart, stuck, crossband, stamp.

local RunService = game:GetService("RunService")

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

local CHARGE_TIME = 0.34
-- The line catches on the knot.
local CATCH_TIME = 0.5
local FIRST_HIT = 0.76
-- The time between contacts, smaller on a long line so they all fit in LINE_TIME.
local HIT_GAP = 0.24
local LINE_TIME = 0.9
local DART_TIME = 0.06
-- He passes this share of the way from touching each enemy to standing on it, this high above the
-- floor (his heights), and dips lower for the last one.
local OVERLAP = 0.1
local SWING_UP = 0.4
local LAST_UP = 0.1
-- His leap up to the line, and the line's sag between enemies (his heights).
local LEAP_LIFT = 0.5
local SAG = 0.15
-- The knot is this many of his heights above the highest enemy feet.
local ANCHOR_UP = 2.3
-- After the last contact: he springs home, reeling the line in first.
local HOME_DELAY = 0.14
local HOME_TIME = 0.5
local HOME_LIFT = 0.65
local REEL_TIME = 0.16
local KICK_POSE = 0.08
-- On each enemy: where the binding sits (its heights up).
local HIPS = 0.42
-- His wrists in his ultimate pose (his widths across, heights up), and where his darts start.
local RAISED_WRIST = Vector2.new(-0.12, 0.78)
local FREE_WRIST = Vector2.new(-1.41, 0.48)
local CHEST = Vector2.new(0.3, 0.5)
-- Sizes in his heights.
local PIN = Vector2.new(0.72, 0.2)
local STAMP = Vector2.new(2.45, 0.5)
local HEEL_FLASH = 0.62
local GLINT = 0.28

local WebBarrage = {}

-- A web loop at `at` that spins inward and tightens away.
local function coil(holder: Instance, piece: Piece?, at: UDim2, delay: number, duration: number)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local loop = FighterScene.image("Coil", piece, 3, holder)
		loop.Position = at
		FighterScene.grow(loop, 1.4, 0.4, duration)
		FighterScene.tween(loop, duration, { Rotation = 200 })
		FighterScene.fade(loop, duration * 0.4, duration * 0.6)
		SceneClock.delay(duration, loop.Destroy, loop)
	end)
end

function WebBarrage.play(scene: Scene)
	local pieces = scene.pieces
	local count = #scene.targets
	if count == 0 then
		FighterScene.landAll(scene)
		return
	end
	local home = scene.home()
	local height = scene.hero.height
	local width = scene.hero.width
	-- `size` of his heights across and up, on the canvas.
	local function heights(size: Vector2): UDim2
		return UDim2.fromScale(size.X * height / ASPECT, size.Y * height)
	end

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local gap = if count > 1 then math.min(HIT_GAP, LINE_TIME / (count - 1)) else HIT_GAP
	local function hitTime(number: number): number
		return FIRST_HIT + (number - 1) * gap
	end
	local last = hitTime(count)
	local back = last + HOME_DELAY
	local done = back + HOME_TIME
	local finish = math.max(1.55, last + 0.78)

	local holder = FighterScene.holder(scene.effectLayer, "WebBarrage", finish + 0.5)
	local ground = FighterScene.holder(scene.groundLayer, "WebBarrageGround", finish + 0.5)

	-- The knot over the middle of the line.
	local highest = math.huge
	for _, spot in scene.targets do
		highest = math.min(highest, spot.feet.Y.Scale)
	end
	local anchor = UDim2.fromScale(FighterScene.middleFeet(scene).X.Scale, math.max(0.04, highest - ANCHOR_UP * height))

	-- The charge: glints at his wrists, loops tightening round them (the raised one last).
	scene.holdPose(CHARGE_TIME + 0.05)
	for _, wrist in { RAISED_WRIST, FREE_WRIST } do
		FighterScene.pop(
			holder,
			"Glint",
			pieces.glint,
			scene.onHero(wrist),
			0,
			{ from = 0.2, to = 1, time = CHARGE_TIME }
		)
	end
	coil(holder, pieces.coil, scene.onHero(FREE_WRIST), 0, CHARGE_TIME * 0.8)
	coil(holder, pieces.coil, scene.onHero(RAISED_WRIST), CHARGE_TIME * 0.2, CHARGE_TIME * 0.8)

	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	-- A point on the flyer, `at` his widths across and heights up (it rides up and down in hops).
	local function onFlyer(at: Vector2): UDim2
		local feet = flyer.frame.Position
		local lift = flyer.picture.Position.Y.Scale * flyer.frame.Size.Y.Scale
		return UDim2.fromScale(feet.X.Scale + at.X * width, feet.Y.Scale + lift - at.Y * height)
	end

	-- The towline: from his raised wrist out to the knot, then reeled back in.
	local towline = pieces.towline
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true, flyer)
		flyer.frame.Visible = true
		if towline == nil then
			return
		end
		local line = FighterScene.image("Towline", towline, 3, holder)
		local started = SceneClock.clock()
		local connection: RBXScriptConnection
		connection = SceneClock.connect(RunService.Heartbeat, function()
			if line.Parent == nil or flyer.frame.Parent == nil then
				connection:Disconnect()
				line:Destroy()
				return
			end
			local now = SceneClock.clock() - started + CHARGE_TIME
			local from = onFlyer(RAISED_WRIST)
			local out = math.clamp((now - CHARGE_TIME) / (CATCH_TIME - CHARGE_TIME), 0, 1)
			local reel = math.clamp((now - back) / REEL_TIME, 0, 1)
			if reel >= 1 then
				connection:Disconnect()
				line:Destroy()
				return
			end
			local to = FighterScene.lerp(FighterScene.lerp(from, anchor, out), from, reel)
			line.Position = FighterScene.lerp(from, to, 0.5)
			line.Size = UDim2.fromScale(math.max(FighterScene.length(holder, from, to), 0.002), towline.size.Y.Scale)
			line.Rotation = FighterScene.angle(holder, from, to)
		end)
	end)

	-- The knot it catches on, shrinking to a point as he heads home.
	local knot = pieces.knot
	if knot then
		FighterScene.after(holder, CATCH_TIME, function()
			local label = FighterScene.image("Knot", knot, 3, holder)
			label.Position = anchor
			local scale = FighterScene.grow(label, 0.3, 1, 0.12, Enum.EasingStyle.Back)
			FighterScene.tweenLater(back - CATCH_TIME, scale, 0.3, { Scale = 0 })
			SceneClock.delay(back - CATCH_TIME + 0.3, label.Destroy, label)
		end)
	end

	-- The swing: from contact to contact, sagging on the line between.
	local from = home
	local leave = CHARGE_TIME
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = hitTime(number)
		local final = number == count
		local strike = FighterScene.strikeFeet(scene, spot, OVERLAP)
		local feet = strike - UDim2.fromScale(0, (if final then LAST_UP else SWING_UP) * height)
		local lift = if number == 1 then height * LEAP_LIFT else -height * SAG * math.min(1, gap / HIT_GAP)
		local start = leave
		local previous = from
		FighterScene.after(holder, start, function()
			FighterScene.showPose(flyer, scene.poses.ultimate)
			flyer.frame.Position = previous
			FighterScene.hop(flyer, feet, at - start, lift)
		end)
		if final then
			FighterScene.after(holder, at - KICK_POSE, function()
				FighterScene.showPose(flyer, scene.poses.attack)
			end)
		end

		-- The dart onto its hips, and the hit as it touches.
		local hips = FighterScene.on(spot, Vector2.new(0, HIPS))
		FighterScene.after(holder, at - DART_TIME, function()
			FighterScene.throw(holder, "Dart", pieces.dart, onFlyer(CHEST), hips, DART_TIME, 0, function() end)
		end)
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if final then
				scene.impact(spot.center)
			end
		end)

		-- The web pinned flat under its feet until the scene ends.
		if knot then
			FighterScene.after(ground, at, function()
				local pin = FighterScene.image("Pin", knot, 1, ground)
				pin.Position = spot.feet
				pin.Size = heights(PIN)
				FighterScene.grow(pin, 0.4, 1, 0.1, Enum.EasingStyle.Back)
				FighterScene.fade(pin, 0.16, finish - at)
				SceneClock.delay(finish - at + 0.16, pin.Destroy, pin)
			end)
		end

		if final then
			-- The kick: a crossband driven into the binding, a heel flash, and the web stamp.
			FighterScene.pop(
				holder,
				"Crossband",
				pieces.crossband,
				hips,
				at,
				{ from = 1.5, to = 1, time = 0.4, zIndex = 4, rotation = -15 }
			)
			FighterScene.pop(holder, "HeelFlash", pieces.glint, hips, at, {
				from = 0.3,
				to = HEEL_FLASH / GLINT,
				time = 0.3,
				zIndex = 5,
			})
			local stamp = pieces.stamp
			if stamp then
				FighterScene.after(ground, at, function()
					local label = FighterScene.image("Stamp", stamp, 1, ground)
					label.Position = spot.feet + UDim2.fromScale(spot.width * 0.3, 0)
					label.Size = heights(STAMP)
					FighterScene.grow(label, 0.3, 1, 0.12, Enum.EasingStyle.Back)
					FighterScene.fade(label, 0.3, finish - at - 0.3)
					SceneClock.delay(finish - at, label.Destroy, label)
				end)
			end
		end

		from = feet
		leave = at
	end

	-- He springs home, the line reeling in as he goes.
	FighterScene.after(holder, back, function()
		FighterScene.showPose(flyer, scene.poses.ultimate)
		flyer.frame.Position = from
		FighterScene.hop(flyer, scene.home(), HOME_TIME, height * HOME_LIFT)
	end)
	FighterScene.after(holder, done, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	coil(holder, pieces.coil, scene.onHero(RAISED_WRIST), done, finish - done + 0.1)
	-- If the scene is cut short, he still shows again.
	SceneClock.delay(done + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return WebBarrage
