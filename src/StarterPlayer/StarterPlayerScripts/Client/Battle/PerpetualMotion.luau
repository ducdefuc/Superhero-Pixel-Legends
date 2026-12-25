--!strict
-- Redline Reactor's Perpetual Motion: he pulls the spinning wheel out of his own reactor, sets it down and
-- punches it. It rolls through the line and comes back ("WheelPass", odd ones go out), he punches it again,
-- and every time it's quicker. After the last one he puts it back.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local PerpetualMotion = { noHits = true, onScreen = true, impactLater = true }

local CHEST = Vector2.new(0.1, 0.62)
-- BattleSim's wheel (HeroDefinitions'): how many passes, the first one's seconds, how much quicker each is,
-- and how far past the last enemy it turns (WHEEL_PAST).
local PASSES, FIRST, QUICKER, PAST = 8, 1.3, 0.09, 0.06
-- He takes it out in this share of the first pass, and it has caught up at that one.
local OUT, CAUGHT = 0.24, 0.44
-- It's gone by then even if the battle never says so (it goes on in the next wave).
local LONGEST = 40

type Wheel = {
	holder: Frame,
	art: ImageLabel,
	scale: UIScale,
	pass: number,
	-- The far end of its road: it may have to come back from there with nobody left.
	far: UDim2,
	clock: number,
	struck: boolean,
}

local wheels: SceneKeeper.Keeper<Wheel> = SceneKeeper.new()

-- Where it stands in front of him, on the ground.
local function near(context: FX.Later, tall: number): UDim2
	return context.home() + UDim2.fromScale(context.hero.width * 0.62, 0.015 - tall / 2)
end

local function build(layer: Frame, source: number, piece: FX.Piece, at: UDim2): Wheel
	PerpetualMotion.clear(layer, source)
	local h = FX.holder(layer, "PerpetualMotion", LONGEST)
	local art = FX.image("Wheel", piece, 6, h)
	art.Position = at
	local scale = Instance.new("UIScale")
	scale.Scale = 0.15
	scale.Parent = art
	local wheel: Wheel = {
		holder = h,
		art = art,
		scale = scale,
		pass = 0,
		far = at,
		clock = os.clock(),
		struck = false,
	}
	wheels.keep(layer, source, wheel)
	return wheel
end

-- Turns it as fast as this pass goes, forward or back.
local function spin(wheel: Wheel, way: number)
	local now = os.clock()
	local passed = math.min(now - wheel.clock, 0.1)
	wheel.clock = now
	wheel.art.Rotation = (wheel.art.Rotation + way * passed * (420 + 130 * wheel.pass)) % 360
end

function PerpetualMotion.play(scene: FX.Scene)
	local p = scene.pieces
	scene.holdPose(FIRST * OUT + 0.05)
	local h = FX.holder(scene.effectLayer, "PerpetualStart", 1.4)
	local chest = scene.onHero(CHEST)
	FX.pop(h, "Open", p.flash, chest, 0, { from = 0.3, to = 1.25, time = 0.36, zIndex = 7 })
	FX.pop(h, "Star", p.star, chest, 0.06, { from = 0.4, to = 1.5, time = 0.34, zIndex = 8, rotation = 20 })
	for i = 1, 5 do
		local turn = math.rad(72 * i)
		local from = chest + UDim2.fromScale(math.cos(turn) * 0.07, math.sin(turn) * 0.12)
		FX.throw(h, "In", p.spark, from, chest, 0.14, 0.02 * i, function() end)
	end
end

-- Back into his chest.
local function putAway(layer: Frame, context: FX.Later, wheel: Wheel)
	local p = context.pieces
	wheels.take(layer, context.source)
	local chest = FX.on(context.hero, CHEST)
	FX.tween(wheel.art, 0.2, { Position = chest })
	FX.tween(wheel.scale, 0.2, { Scale = 0.1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.after(wheel.holder, 0.2, function()
		wheel.art.Visible = false
		FX.pop(wheel.holder, "Shut", p.flash, chest, 0, { from = 1.2, to = 0.4, time = 0.35, zIndex = 7 })
		FX.pop(wheel.holder, "Star", p.star, chest, 0.05, { from = 0.4, to = 1.6, time = 0.35, zIndex = 8 })
		FX.after(wheel.holder, 0.6, function()
			wheel.holder:Destroy()
		end)
	end)
end

function PerpetualMotion.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local piece = p.wheel
	if piece == nil then
		return
	end
	local pass = context.count or 1
	local tall = piece.size.Y.Scale
	local wheel = wheels.get(layer, context.source)
	if wheel == nil or wheel.holder.Parent == nil or (pass == 1 and wheel.pass > 0) then
		wheel = build(layer, context.source, piece, FX.on(context.hero, CHEST))
	end
	wheel.pass = pass
	local mine = wheel
	local h = wheel.holder
	local out = pass % 2 == 1
	local line = context.line()
	local size = 1 + 0.045 * (pass - 1)
	if out and #line > 0 then
		local _, right, floor = FX.span(line, context.hero)
		mine.far = UDim2.fromScale(right + PAST, floor + 0.015 - tall / 2)
	end
	local seconds = math.max(FIRST - QUICKER * (pass - 1), 0.2)
	local hit: { [Frame]: boolean } = {}
	local dropped = 0
	local lead = if pass == 1 then OUT else 0

	-- His fist meets it.
	local function punch()
		context.strike()
		local at = near(context, tall)
		FX.pop(h, "Punch", p.star, at - UDim2.fromScale(0.02, 0), 0, {
			from = 0.4,
			to = 1.5 + 0.1 * pass,
			time = 0.26,
			zIndex = 8,
			rotation = 35 * pass,
		})
		FX.pop(h, "Tail", p.tail, at + UDim2.fromScale(0.03, 0), 0.02, { from = 0.5, to = 1, time = 0.24, zIndex = 5 })
	end
	if pass == 1 then
		FX.tween(mine.scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		mine.scale.Scale = size
		if out then
			punch()
		end
	end
	local punched = pass > 1
	FX.travel(h, seconds, function(t)
		if mine.pass ~= pass or not mine.art.Parent then
			return
		end
		spin(mine, if out then 1 else -1)
		local start = near(context, tall)
		local at: UDim2
		if t < lead then
			-- Out of his chest and onto the ground.
			local share = t / lead
			at = FX.lerp(FX.on(context.hero, CHEST), start, share * share)
		else
			if not punched then
				punched = true
				punch()
			end
			-- (The battle counts from the start of the pass: the first one catches up.)
			local along = if t < CAUGHT and lead > 0 then (t - lead) / (CAUGHT - lead) * CAUGHT else t
			at = FX.lerp(start, mine.far, if out then along else 1 - along)
			-- Sparks where it has been, more of them every time.
			if along * (3 + pass / 2) >= dropped then
				dropped += 1
				FX.pop(ground, "Track", p.trail, UDim2.fromScale(at.X.Scale, at.Y.Scale + tall * 0.42), 0, {
					from = 0.4,
					to = 0.55 + 0.04 * pass,
					time = 0.4,
					rotation = if out then 0 else 180,
				})
			end
		end
		mine.art.Position = at
		for i, spot in line do
			local root = spot.root
			local x = spot.feet.X.Scale
			if root and not hit[root] and t > lead and (if out then at.X.Scale >= x else at.X.Scale <= x) then
				hit[root] = true
				FX.pop(h, "Hit", if i % 2 == 0 then p.star else p.boom or p.star, spot.center, 0, {
					from = 0.3,
					to = if i % 2 == 0 then 1.4 else 0.5 + 0.03 * pass,
					time = 0.3,
					zIndex = 7,
					rotation = 50 * (i + pass),
				})
				FX.pop(
					h,
					"Bit",
					p.bit,
					FX.on(spot, Vector2.new(0, 0.8)),
					0.03,
					{ from = 0.4, to = 1.1, time = 0.3, zIndex = 8 }
				)
				if not mine.struck then
					mine.struck = true
					context.impact(spot.center)
				end
			end
		end
		if t >= 1 and not out then
			if pass >= PASSES then
				putAway(layer, context, mine)
			else
				-- It waits beside him, still turning, until the battle sends it out again.
				FX.travel(h, LONGEST, function()
					if mine.pass == pass and mine.art.Parent then
						spin(mine, 0.5)
						mine.art.Position = near(context, tall)
					end
				end)
			end
		end
	end)
end

-- He fell, or the fight is over: it falls apart.
function PerpetualMotion.release(layer: Frame, source: number?)
	for _, wheel in wheels.take(layer, source) do
		if wheel.holder.Parent then
			wheel.pass = -1
			FX.tween(wheel.scale, 0.2, { Scale = wheel.scale.Scale * 1.25 })
			FX.fade(wheel.art, 0.2, 0)
			FX.after(wheel.holder, 0.25, function()
				wheel.holder:Destroy()
			end)
		end
	end
end

function PerpetualMotion.clear(layer: Frame, source: number?)
	for _, wheel in wheels.take(layer, source) do
		wheel.holder:Destroy()
	end
end

return PerpetualMotion
