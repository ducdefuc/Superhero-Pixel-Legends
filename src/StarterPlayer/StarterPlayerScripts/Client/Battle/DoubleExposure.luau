--!strict
-- Phantom's Double Exposure: the air cracks open on both sides of the enemies, and a second Phantom
-- steps out behind them. He strikes the last one with every attack of the first ("Double"). Then the
-- two run at each other through the whole line ("Blast"), and only one is left.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local DoubleExposure = { noHits = true, onScreen = true, impactLater = true }

local FEET = Vector2.new(0.5, 1)
local TINT = Color3.fromRGB(190, 210, 255)
local STEP_OUT = 0.3
local RUN = 0.3
-- He's gone by then even if the battle never says so (the run can wait for the next wave).
local LONGEST = 20

type Second = { holder: Frame, body: FX.Flyer, at: UDim2, idle: FX.Pose, attack: FX.Pose }

local seconds: SceneKeeper.Keeper<Second> = SceneKeeper.new()
-- The ones who haven't stepped out yet.
local coming: SceneKeeper.Keeper<{}> = SceneKeeper.new()

-- The pose facing the other way.
local function turned(pose: FX.Pose): FX.Pose
	local copy = table.clone(pose)
	copy.rectOffset = pose.rectOffset + Vector2.new(pose.rectSize.X, 0)
	copy.rectSize = Vector2.new(-pose.rectSize.X, pose.rectSize.Y)
	return copy
end

local function ghost(holder: Frame, pose: FX.Pose, at: UDim2): FX.Flyer
	local body = FX.flyer(holder, turned(pose), at)
	body.picture.ImageColor3 = TINT
	body.picture.ImageTransparency = 0.2
	local flicker = SceneClock.tweenInfo(0.11, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(body.picture, flicker, { ImageTransparency = 0.55 }):Play()
	return body
end

-- Behind the last of them.
local function behind(spots: { FX.Spot }, hero: FX.Spot): UDim2
	local last: FX.Spot? = nil
	for _, spot in spots do
		if last == nil or spot.feet.X.Scale > last.feet.X.Scale then
			last = spot
		end
	end
	if last == nil then
		return UDim2.fromScale(0.9, hero.feet.Y.Scale)
	end
	return UDim2.fromScale(math.min(last.feet.X.Scale + (last.width + hero.width) * 0.45, 0.93), last.feet.Y.Scale)
end

function DoubleExposure.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	DoubleExposure.clearOne(layer, source)
	local h = FX.holder(layer, "DoubleExposure", 1.6)
	local g = FX.holder(scene.groundLayer, "DoubleCracks", 1.6)
	scene.holdPose(0.8)
	local at = behind(scene.screenEnemies or {}, scene.hero)
	local up = UDim2.fromScale(0, scene.hero.height * 0.5)
	for i, place in { scene.hero.center, at - up } do
		local t = 0.08 * (i - 1)
		FX.pop(g, "Crack", p.crack, place, t, { from = 0.3, to = 1.35, time = 0.9 })
		FX.pop(h, "Open", p.open, place, t + 0.1, { from = 0.2, to = 1.15, time = 0.5, zIndex = 3 })
		FX.pop(h, "Bits", p.bits, place, t + 0.2, { from = 0.5, to = 1.8, time = 0.5, zIndex = 5 })
	end
	local token = {}
	coming.keep(layer, source, token)
	FX.after(h, STEP_OUT, function()
		if coming.get(layer, source) ~= token then
			return
		end
		coming.take(layer, source)
		local holder = FX.holder(layer, "SecondPhantom", LONGEST)
		local body = ghost(holder, scene.poses.ultimate, at)
		FX.grow(body.frame, 0.4, 1, 0.18, Enum.EasingStyle.Back)
		seconds.keep(layer, source, {
			holder = holder,
			body = body,
			at = at,
			idle = turned(scene.poses.idle),
			attack = turned(scene.poses.attack),
		})
		FX.after(holder, 0.45, function()
			FX.showPose(body, turned(scene.poses.idle))
		end)
	end)
end

-- He strikes the last enemy, from behind.
local function strike(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "DoubleStrike", 0.6)
	local second = seconds.get(layer, context.source)
	if second and second.holder.Parent then
		local frame = second.body.frame
		local close = UDim2.fromScale(spot.feet.X.Scale + (spot.width + frame.Size.X.Scale) * 0.32, spot.feet.Y.Scale)
		FX.showPose(second.body, second.attack)
		FX.tween(frame, 0.08, { Position = close })
		FX.after(second.holder, 0.2, function()
			FX.showPose(second.body, second.idle)
			FX.tween(frame, 0.14, { Position = second.at })
		end)
	end
	FX.pop(h, "Slash", p.crescent, spot.center, 0.07, { from = 0.5, to = 1, time = 0.26, zIndex = 6, rotation = 180 })
	FX.pop(h, "Spark", p.spark, spot.center, 0.1, { from = 0.4, to = 1, time = 0.24, zIndex = 6 })
end

-- One of them runs through the line, behind the big arrow of shards.
local function dash(h: Frame, body: FX.Flyer, arrow: FX.Piece?, from: UDim2, to: UDim2, height: number)
	body.frame.Position = from
	FX.tween(body.frame, RUN, { Position = to }, Enum.EasingStyle.Linear)
	if arrow then
		local up = UDim2.fromScale(0, height * 0.5)
		local art = FX.image("Arrow", arrow, 7, h)
		art.Position = from - up
		FX.grow(art, 0.6, 1.5, RUN)
		FX.tween(art, RUN, { Position = to - up }, Enum.EasingStyle.Linear)
		FX.fade(art, 0.12, RUN - 0.06)
	end
end

local function cross(layer: Frame, ground: Frame, context: FX.Later)
	local old = seconds.take(layer, context.source)[1]
	local from = if old then old.at else behind(context.spots, context.hero)
	if old then
		old.holder:Destroy()
	end
	if #context.spots == 0 then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "DoubleCross", 1.5)
	local g = FX.holder(ground, "DoubleCrossCracks", 1.5)
	local home = context.home()
	local middle = FX.middle(context.spots)
	local pose = context.pose
	local height = context.hero.height
	if pose then
		local other = ghost(h, pose, from)
		dash(h, other, p.wedge, from, home, height)
		FX.after(h, RUN, function()
			other.frame:Destroy()
		end)
		if context.alive then
			local body = FX.flyer(h, pose, home)
			context.setHidden(true, body)
			dash(h, body, p.arrow, home, from, height)
			-- The one who ran away from home goes out like a light; the one who ran home stays.
			FX.after(h, RUN, function()
				body.frame:Destroy()
				context.setHidden(false)
			end)
			FX.pop(
				h,
				"Close",
				p.close,
				from - UDim2.fromScale(0, height * 0.5),
				RUN,
				{ from = 1.1, to = 0.4, time = 0.35 }
			)
			FX.pop(
				h,
				"Here",
				p.spark,
				home - UDim2.fromScale(0, height * 0.5),
				RUN,
				{ from = 0.5, to = 1.6, time = 0.3 }
			)
		end
	end
	local meet = RUN * 0.5
	FX.pop(g, "Crack", p.crack, middle, meet, { from = 0.4, to = 2.6, time = 0.8 })
	FX.pop(h, "Cross", p.cross, middle, meet, { from = 0.4, to = 2.6, time = 0.5, zIndex = 8 })
	FX.after(h, meet, function()
		context.impact(middle)
	end)
	for i, spot in context.spots do
		local t = meet - 0.05 + 0.03 * i
		FX.pop(h, "Shards", p.shards, spot.center, t, {
			from = 0.5,
			to = 1.3,
			time = 0.36,
			zIndex = 8,
			rotation = if i % 2 == 0 then 180 else 0,
		})
		FX.pop(
			h,
			"Pieces",
			p.pieces,
			spot.feet,
			t + 0.08,
			{ anchor = FEET, from = 0.6, to = 1.6, time = 0.5, zIndex = 8 }
		)
	end
end

function DoubleExposure.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Double" then
		strike(layer, context)
	else
		cross(layer, ground, context)
	end
end

function DoubleExposure.clearOne(layer: Frame, source: number?)
	coming.take(layer, source)
	for _, second in seconds.take(layer, source) do
		second.holder:Destroy()
	end
end

-- The fight is over, or he fell. (After a wave the second one waits for the last run.)
function DoubleExposure.release(layer: Frame, source: number?)
	coming.take(layer, source)
	for _, second in seconds.take(layer, source) do
		if second.holder.Parent then
			FX.grow(second.body.frame, 1, 0.2, 0.25)
			SceneClock.delay(0.25, second.holder.Destroy, second.holder)
		end
	end
end

function DoubleExposure.clear(layer: Frame)
	DoubleExposure.clearOne(layer)
end

return DoubleExposure
