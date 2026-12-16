--!strict
-- An ultimate the hero does up close: he leaves his place, lands among the enemies it hits (the
-- hits and the ultimate's own effect show then), stays a moment and jumps back to his
-- place. A copy of the hero flies; the caller hides the hero himself meanwhile. Three ways there:
--   Drop: up off the top of the screen, then straight down onto them, with a trail (speed
--     streaks) behind him as he falls. Boulder Crash.
--   Jump: one big jump across. Rage Smash.
--   Charge: a run along the ground, speeding up, with a trail behind him. Shield Charge.
-- Times are real seconds: it looks the same at every battle speed.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
-- One frame of the hero's sheet.
export type Pose = { image: string, rectOffset: Vector2, rectSize: Vector2, size: UDim2 }
export type Style = "Drop" | "Jump" | "Charge"

export type Options = {
	style: Style,
	-- A jumping fighter may attach its live overhead to the leap.
	onFlyer: ((Frame, ImageLabel) -> ())?,
	-- The frames he shows on the way there, when he lands (until he sets off back) and on the way
	-- back. All from one sheet, so they're the same size.
	flyPose: Pose,
	landPose: Pose,
	returnPose: Pose,
	-- Behind him as he drops (Drop) or charges (Charge). Not used by Jump.
	trail: Piece?,
	-- The hero's feet when he sets off, and the ground where he lands (canvas scale).
	from: UDim2,
	landing: UDim2,
	-- Where he goes back to; asked when he sets off back, since his place on the screen can change.
	home: () -> UDim2,
	-- When he hits the ground: the hits and the ultimate's effect show then.
	onImpact: () -> (),
	-- When he's back: the hero shows again.
	onDone: () -> (),
	-- How long he stays where he landed (STAY_TIME if left out): longer for a flurry of hits.
	stay: number?,
}

-- Drop: seconds going up off the screen, and coming down. The fall goes at one speed, so he and
-- his trail are on the screen for most of it (a fall that speeds up spends most of its time above
-- the top).
local LEAP_TIME = 0.22
local FALL_TIME = 0.25
-- Drop: how high above the screen's top he starts falling from, in canvas heights, and how far
-- along the way to the landing spot he gets while going up.
local SKY_Y = -0.1
local LEAP_DRIFT = 0.2
-- Jump: seconds in the air, and how high the jump goes, in canvas heights.
local JUMP_TIME = 0.42
local JUMP_HEIGHT = 0.24
-- Charge: seconds running to the enemies.
local CHARGE_TIME = 0.3
-- How long he stays where he landed, how long the jump back takes and how high it goes.
local STAY_TIME = 0.3
local RETURN_TIME = 0.4
local RETURN_HEIGHT = 0.16

local HeroLeap = {}

local function tween(
	object: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	local info = SceneClock.tweenInfo(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	TweenService:Create(object, info, goal):Play()
end

-- Moves `frame` in a straight line to `goal` over `duration` while `picture` inside it goes `height`
-- canvas heights up and comes back down: a jump.
local function hop(frame: Frame, picture: ImageLabel, goal: UDim2, duration: number, height: number)
	tween(frame, duration, { Position = goal }, Enum.EasingStyle.Linear)
	local half = duration / 2
	local rise = height / frame.Size.Y.Scale
	tween(picture, half, { Position = UDim2.fromScale(0, -rise) })
	SceneClock.delay(half, function()
		tween(picture, half, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
end

local function show(picture: ImageLabel, pose: Pose)
	picture.Image = pose.image
	picture.ImageRectOffset = pose.rectOffset
	picture.ImageRectSize = pose.rectSize
end

-- How long after it starts he lands, for each style.
function HeroLeap.impactTime(style: Style): number
	return if style == "Drop" then LEAP_TIME + FALL_TIME elseif style == "Charge" then CHARGE_TIME else JUMP_TIME
end

-- The trail behind the flyer, hidden until it's needed: above him for a drop (he falls head first
-- through it), behind his back for a charge. Sized against the flyer so its pixels match.
local function makeTrail(flyer: Frame, art: Piece, style: Style): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = "Trail"
	label.BackgroundTransparency = 1
	label.Image = art.image
	label.ResampleMode = BattleLayout.resampleMode()
	if style == "Charge" then
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.Position = UDim2.fromScale(0.4, 0.55)
	else
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.fromScale(0.5, 0.45)
	end
	label.Size = UDim2.fromScale(art.size.X.Scale / flyer.Size.X.Scale, art.size.Y.Scale / flyer.Size.Y.Scale)
	label.ZIndex = 1
	label.Visible = false
	label.Parent = flyer
	return label
end

function HeroLeap.play(effectLayer: Frame, options: Options)
	-- The flyer: a frame the size of a frame of the sheet that moves in straight lines, with the
	-- picture inside it, which goes up and down for the jumps. Its feet are at the bottom middle,
	-- like every frame of the sheet. It's drawn over the ultimate's effect (ZIndex 1).
	local flyer = Instance.new("Frame")
	flyer.Name = "HeroLeap"
	flyer.BackgroundTransparency = 1
	flyer.AnchorPoint = Vector2.new(0.5, 1)
	flyer.Size = options.flyPose.size
	flyer.Position = options.from
	flyer.ZIndex = 2
	flyer.Parent = effectLayer

	local picture = Instance.new("ImageLabel")
	picture.Name = "Pose"
	picture.BackgroundTransparency = 1
	picture.ResampleMode = BattleLayout.resampleMode()
	picture.Size = UDim2.fromScale(1, 1)
	picture.ZIndex = 2
	picture.Parent = flyer
	show(picture, options.flyPose)
	if options.onFlyer then
		options.onFlyer(flyer, picture)
	end

	local from, landing = options.from, options.landing
	local impact = HeroLeap.impactTime(options.style)
	local trail: ImageLabel? = nil
	local trailArt = options.trail
	if trailArt and options.style ~= "Jump" then
		trail = makeTrail(flyer, trailArt, options.style)
	end
	SceneClock.delay(impact, function()
		if trail then
			trail.Visible = false
		end
	end)

	if options.style == "Drop" then
		-- Up and off the screen, drifting a little toward where he'll land.
		local driftX = from.X.Scale + (landing.X.Scale - from.X.Scale) * LEAP_DRIFT
		tween(
			flyer,
			LEAP_TIME,
			{ Position = UDim2.fromScale(driftX, SKY_Y) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		SceneClock.delay(LEAP_TIME, function()
			-- Straight down onto the enemies.
			flyer.Position = UDim2.fromScale(landing.X.Scale, SKY_Y)
			if trail then
				trail.Visible = true
			end
			tween(flyer, FALL_TIME, { Position = landing }, Enum.EasingStyle.Linear)
		end)
	elseif options.style == "Charge" then
		-- Along the ground, speeding up, trail first thing.
		if trail then
			trail.Visible = true
		end
		tween(flyer, CHARGE_TIME, { Position = landing }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	else
		hop(flyer, picture, landing, JUMP_TIME, JUMP_HEIGHT)
	end

	SceneClock.delay(impact, function()
		show(picture, options.landPose)
		options.onImpact()
	end)

	local stay = options.stay or STAY_TIME
	SceneClock.delay(impact + stay, function()
		show(picture, options.returnPose)
		hop(flyer, picture, options.home(), RETURN_TIME, RETURN_HEIGHT)
	end)

	SceneClock.delay(impact + stay + RETURN_TIME, function()
		flyer:Destroy()
		options.onDone()
	end)
end

return HeroLeap
