--!strict
-- Storm Mutant's Thunder Squall (designed by Codex, batch 9): she rises a little with her arms
-- spread, a wind curl turning at each palm, gold glints passing from her back palm to her front
-- one over her eyes, and a pale wind spiral opening under her. Then seven gusts: each time her
-- front palm pulses and throws a spinning curl with two wind streaks behind it up over the team,
-- on a low lane for odd gusts and a higher one (turning the other way) for even ones. Over that
-- gust's enemy (picked at random) it bends down beside it, on the near side for odd gusts and the
-- far side for even ones, and a gold zigzag cracks sideways out of the curl into the enemy: that
-- hit, with a sharp star at its middle. The wind blows on through the enemy and a flat spiral
-- skates under its feet. The last gust opens the broad curl, cracks a forked bolt with a big
-- white-gold burst, and is the impact. Then her palm curls unravel into streaks, the spiral under
-- her winds in and she settles. A second gust on the same enemy gets its own curl and bolt.
-- Pieces: curl, broadCurl, streak, glint, sideBolt, forkedBolt, contactStar, squallBurst,
-- floorSpiral.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- Her palms in her ultimate pose (her widths across, heights up).
local BACK_PALM = Vector2.new(-0.4, 0.63)
local FRONT_PALM = Vector2.new(0.5, 0.74)
-- How high she rises (hero heights) and how long that takes.
local LIFT = 0.12
local CHARGE_TIME = 0.38
-- The palm curls grow from PALM_FROM to PALM_TO of the curl piece (0.78 tall).
local PALM_FROM = 0.22 / 0.78
local PALM_TO = 0.44 / 0.78
-- The gusts: the first lands at FIRST_HIT, then HIT_GAP apart. Each leaves the palm LAUNCH before
-- its hit and starts bending down BEND before it.
local FIRST_HIT = 0.72
local HIT_GAP = 0.16
local LAUNCH = 0.34
local BEND = 0.1
-- The lanes over the team: the curl's bottom clears the highest head by LOW_LANE, even gusts ride
-- HIGH_LANE higher (hero heights).
local LOW_LANE = 0.2
local HIGH_LANE = 0.26
-- Where the curl bends down to, beside the enemy's middle (hero heights across and up), and for the
-- last gust.
local FLANK = Vector2.new(0.68, 0.2)
local FINAL_FLANK = Vector2.new(0.94, 0.28)
-- After the hit the wind blows this far past the enemy's middle (hero heights) and fades.
local BLOW_PAST = 0.48
local BLOW_TIME = 0.22
-- The side bolt is this thick (hero heights) and flashes this long.
local BOLT_THICK = 0.2
local BOLT_TIME = 0.08
-- The floor spiral, squashed flat (hero heights across and tall): under her, under a hit, under the
-- last hit.
local HOME_SPIRAL = Vector2.new(1.24, 0.24)
local HIT_SPIRAL = Vector2.new(1.24, 0.24)
local FINAL_SPIRAL = Vector2.new(1.66, 0.3)
-- The close: no earlier than CLOSE_AT, CLOSE_TIME long.
local CLOSE_AT = 1.28
local CLOSE_TIME = 0.4

local ThunderSquall = {}

local function scaled(piece: Piece, scale: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
end

local function flat(at: Vector2, height: number): UDim2
	return UDim2.fromScale(at.X * height / ASPECT, at.Y * height)
end

-- `point` moved `across` and `up` hero heights (forward and up are plus).
local function offset(point: UDim2, height: number, across: number, up: number): UDim2
	return FighterScene.fromFeet(point, height, Vector2.new(across, up))
end

-- Spins `label` round and round, `turn` degrees a second, until it's gone.
local function spin(label: ImageLabel, turn: number)
	local tween = TweenService:Create(
		label,
		SceneClock.tweenInfo(360 / math.abs(turn), Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = label.Rotation + (if turn > 0 then 360 else -360) }
	)
	tween:Play()
	label.Destroying:Connect(function()
		tween:Cancel()
	end)
end

-- A flat spiral lying at `at` that opens, skates `skate` hero heights across and fades.
local function spiral(
	ground: Frame,
	piece: Piece?,
	at: UDim2,
	height: number,
	size: Vector2,
	delay: number,
	skate: number
)
	if piece == nil then
		return
	end
	FighterScene.after(ground, delay, function()
		local label = FighterScene.image("Spiral", piece, 1, ground)
		label.Position = at
		label.Size = flat(size, height)
		label.ImageTransparency = 0.2
		FighterScene.grow(label, 0.4, 1, 0.1)
		FighterScene.tween(
			label,
			0.26,
			{ Position = offset(at, height, skate, 0), ImageTransparency = 1 },
			Enum.EasingStyle.Sine
		)
		SceneClock.delay(0.26, label.Destroy, label)
	end)
end

function ThunderSquall.play(scene: Scene)
	local pieces = scene.pieces
	local hits = scene.hits
	local height = scene.hero.height
	local home = scene.home()
	local up = UDim2.fromScale(0, -LIFT * height)
	local backPalm = scene.onHero(SkinLooks.point(scene, "backPalm", BACK_PALM)) + up
	local frontPalm = scene.onHero(SkinLooks.point(scene, "frontPalm", FRONT_PALM)) + up
	local count = math.min(#hits, 7)
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local closeAt = math.max(CLOSE_AT, lastHit + 0.18)
	local doneTime = closeAt + CLOSE_TIME
	local holder = FighterScene.holder(scene.effectLayer, "ThunderSquall", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "ThunderSquallFloor", doneTime + 0.3)

	-- She rises at home, holds there through the squall and settles at the close.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	FighterScene.tween(frame, CHARGE_TIME, { Position = home + up }, Enum.EasingStyle.Sine)
	FighterScene.after(holder, closeAt, function()
		FighterScene.tween(frame, CLOSE_TIME, { Position = home }, Enum.EasingStyle.Sine)
	end)
	FighterScene.after(holder, doneTime, function()
		frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(doneTime + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- A wind curl turns at each palm (the two the other way round), rising with her, and unravels
	-- into streaks at the close.
	local curl = pieces.curl
	if curl then
		for side, palm in { backPalm, frontPalm } do
			FighterScene.after(holder, 0, function()
				local label = FighterScene.image("PalmCurl", curl, 5, holder)
				label.Position = palm - up
				label.Size = scaled(curl, PALM_TO)
				FighterScene.grow(label, PALM_FROM / PALM_TO, 1, CHARGE_TIME)
				FighterScene.tween(label, CHARGE_TIME, { Position = palm }, Enum.EasingStyle.Sine)
				spin(label, if side == 1 then 540 else -540)
				FighterScene.tweenLater(
					closeAt,
					label,
					CLOSE_TIME * 0.6,
					{ ImageTransparency = 1, Size = scaled(curl, PALM_TO * 1.5) }
				)
				SceneClock.delay(closeAt + CLOSE_TIME * 0.6, label.Destroy, label)
			end)
			FighterScene.pop(holder, "Unravel", pieces.streak, palm, closeAt + 0.05, {
				from = 0.3,
				to = 0.6,
				time = 0.3,
				zIndex = 5,
				rotation = if side == 1 then 200 else -20,
			})
		end
	end

	-- Gold glints pass from her back palm to her front one, over her eyes.
	for _, at in { 0.06, 0.18 } do
		FighterScene.arc(holder, "Glint", pieces.glint, backPalm - up, frontPalm, 0.12 * height, 0.26, at, 180)
	end

	-- The wind spiral under her opens, holds and winds in at the close.
	local floorSpiral = pieces.floorSpiral
	if floorSpiral then
		FighterScene.after(ground, 0.05, function()
			local label = FighterScene.image("HomeSpiral", floorSpiral, 1, ground)
			label.Position = home
			label.Size = flat(HOME_SPIRAL, height)
			label.ImageTransparency = 0.35
			local scale = FighterScene.grow(label, 0.3, 1, CHARGE_TIME)
			FighterScene.tweenLater(
				closeAt,
				scale,
				CLOSE_TIME,
				{ Scale = 0 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			SceneClock.delay(doneTime, label.Destroy, label)
		end)
	end

	-- The team's highest head, for the gusts to clear.
	local top = home.Y.Scale - height
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local curlHalf = if curl then curl.size.Y.Scale / 2 else 0.39 * height

	for k = 1, count do
		local hit = hits[k]
		local spot: Spot = hit.spot
		local last = k == count
		local odd = k % 2 == 1
		local landAt = FIRST_HIT + (k - 1) * HIT_GAP
		local launch = landAt - LAUNCH
		local middle = spot.center

		-- The lane over the team, and the flank it bends down to (turned inward at the screen's edge).
		local laneY = top - (LOW_LANE + (if odd then 0 else HIGH_LANE)) * height - curlHalf
		local aim = if last then FINAL_FLANK else FLANK
		local sideSign = if odd then -1 else 1
		local flank = offset(middle, height, sideSign * aim.X, aim.Y)
		if flank.X.Scale < 0.03 or flank.X.Scale > 0.97 then
			sideSign = -sideSign
			flank = offset(middle, height, sideSign * aim.X, aim.Y)
		end
		local over = UDim2.fromScale(flank.X.Scale, laneY)
		local gust = if last then pieces.broadCurl else curl
		local turn = if odd then 720 else -720

		-- Her palm pulses and the gust leaves it.
		FighterScene.pop(
			holder,
			"Pulse",
			pieces.glint,
			frontPalm,
			launch,
			{ from = 0.5, to = 1.2, time = 0.14, zIndex = 6 }
		)
		if gust then
			FighterScene.after(holder, launch, function()
				local label = FighterScene.image("Gust", gust, 4, holder)
				label.Position = frontPalm
				FighterScene.grow(label, if last then 0.3 else PALM_TO, 1, LAUNCH - BEND)
				spin(label, turn)
				FighterScene.tween(label, LAUNCH - BEND, { Position = over }, Enum.EasingStyle.Sine)
				FighterScene.tweenLater(
					LAUNCH - BEND,
					label,
					BEND,
					{ Position = flank },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				SceneClock.delay(LAUNCH, label.Destroy, label)
			end)
		end
		-- Two wind streaks trail it.
		for _, lag in { 0.03, 0.07 } do
			FighterScene.throw(
				holder,
				"Streak",
				pieces.streak,
				frontPalm,
				over,
				LAUNCH - BEND,
				launch + lag,
				function() end
			)
		end

		-- The bolt cracks sideways out of the curl into the enemy: the hit.
		FighterScene.after(holder, landAt, function()
			hit.land()
			if last then
				scene.impact(middle)
			end
		end)
		if last and pieces.forkedBolt then
			local bolt = pieces.forkedBolt :: Piece
			FighterScene.after(holder, landAt, function()
				local label = FighterScene.image("Fork", bolt, 6, holder)
				label.Position = FighterScene.lerp(flank, middle, 0.5)
				-- The fork's trunk is at its top and its branches point down: turn them at the enemy.
				label.Rotation = FighterScene.angle(holder, flank, middle) - 90
				FighterScene.tween(
					label,
					BOLT_TIME * 2,
					{ ImageTransparency = 1 },
					Enum.EasingStyle.Linear,
					Enum.EasingDirection.In,
					BOLT_TIME
				)
				SceneClock.delay(BOLT_TIME * 3, label.Destroy, label)
			end)
		elseif pieces.sideBolt then
			local bolt = pieces.sideBolt :: Piece
			FighterScene.after(holder, landAt, function()
				local label = FighterScene.stretch(
					holder,
					"Bolt",
					bolt,
					flank,
					middle,
					BOLT_THICK * height / bolt.size.Y.Scale,
					6
				)
				SceneClock.delay(BOLT_TIME, label.Destroy, label)
			end)
		end
		FighterScene.pop(holder, "Contact", if last then pieces.squallBurst else pieces.contactStar, middle, landAt, {
			from = 0.3,
			to = 1,
			time = if last then 0.4 else 0.22,
			zIndex = 7,
		})

		-- The wind blows on through the enemy and fades, and a spiral skates under its feet.
		if gust then
			local past = offset(middle, height, -sideSign * BLOW_PAST, 0)
			FighterScene.after(ground, landAt, function()
				local label = FighterScene.image("Blow", gust, 2, ground)
				label.Position = flank
				label.ImageTransparency = 0.2
				spin(label, turn)
				FighterScene.tween(label, BLOW_TIME, { Position = past, ImageTransparency = 1 }, Enum.EasingStyle.Quad)
				SceneClock.delay(BLOW_TIME, label.Destroy, label)
			end)
		end
		spiral(
			ground,
			floorSpiral,
			spot.feet,
			height,
			if last then FINAL_SPIRAL else HIT_SPIRAL,
			landAt,
			-sideSign * 0.3
		)
	end

	FighterScene.after(holder, lastHit, function()
		FighterScene.landAll(scene)
	end)
end

return ThunderSquall
