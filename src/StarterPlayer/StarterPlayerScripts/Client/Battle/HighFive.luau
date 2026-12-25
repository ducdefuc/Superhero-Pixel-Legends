--!strict
-- Amethyst Idol's High Five: a spiked ring of light opens behind every hero, and a fist flies out of
-- it with each of their attacks (the battle's "HighFive"). When the time is up all the fists join
-- into one that goes through the whole line ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local HighFive = { noHits = true, impactLater = true }

local FEET = Vector2.new(0.5, 1)
local RING = "HighFiveRing"
local PUNCH = 0.11
local CHARGE = 0.13
-- They're gone by then even if the battle never says so.
local LONGEST = 24

type Rings = { arts: { ImageLabel } }

local rings: SceneKeeper.Keeper<Rings> = SceneKeeper.new()

local function close(set: Rings, time: number)
	for _, art in set.arts do
		if art.Parent then
			FX.tween(art, time, { Size = UDim2.fromScale(0, 0), Rotation = art.Rotation + 120 })
			SceneClock.delay(time, art.Destroy, art)
		end
	end
end

-- A ring behind the hero, on its own frame so it goes along when it dashes.
local function open(spot: FX.Spot, piece: FX.Piece, delay: number): ImageLabel?
	local root = spot.root
	if root == nil then
		return nil
	end
	local old = root:FindFirstChild(RING)
	if old then
		old:Destroy()
	end
	local art = FX.image(RING, piece, 0, root)
	art.Position = UDim2.fromScale(0.5, 0.42)
	art.Size = UDim2.fromScale(0, 0)
	local size = UDim2.fromScale(piece.size.X.Scale * 1.25 / spot.width, piece.size.Y.Scale * 1.25 / spot.height)
	FX.tween(art, 0.25, { Size = size }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
	local spin = SceneClock.tweenInfo(4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
	TweenService:Create(art, spin, { Rotation = 360 }):Play()
	SceneClock.delay(LONGEST, art.Destroy, art)
	return art
end

function HighFive.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "HighFive", 1.6)
	scene.holdPose(1.1)
	local palm = scene.onHero(Vector2.new(0.55, 0.72))
	FX.pop(h, "Palm", p.star, palm, 0.05, { from = 0.2, to = 0.9, time = 0.34 })
	local source = scene.source or 0
	for _, old in rings.take(scene.effectLayer, source) do
		close(old, 0.1)
	end
	local set: Rings = { arts = {} }
	for i, spot in FX.living(scene) do
		local t = 0.12 + 0.06 * (i - 1)
		FX.pop(h, "Open", p.cross, spot.center, t + 0.08, { from = 0.3, to = 1.3, time = 0.34 })
		local ring = p.ring
		if ring then
			local art = open(spot, ring, t)
			if art then
				table.insert(set.arts, art)
			end
		end
	end
	rings.keep(scene.effectLayer, source, set)
end

local function finish(layer: Frame, ground: Frame, context: FX.Later)
	for _, set in rings.take(layer, context.source) do
		close(set, 0.16)
	end
	if #context.spots == 0 then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "HighFiveFinish", 1.7)
	local g = FX.holder(ground, "HighFiveGround", 1.7)
	local x, y, right = 0, 0, 0
	for _, spot in context.spots do
		x += spot.feet.X.Scale / #context.spots
		y += spot.feet.Y.Scale / #context.spots
		right = math.max(right, spot.feet.X.Scale)
	end
	local middle = FX.middle(context.spots)
	local from = UDim2.fromScale(math.max(context.hero.center.X.Scale, middle.X.Scale - 0.36), middle.Y.Scale - 0.03)
	local knuckles = p.knuckles
	if knuckles then
		local art = FX.image("Giant", knuckles, 7, h)
		art.Position = from
		FX.grow(art, 0.45, 0.95, CHARGE, Enum.EasingStyle.Quad)
		FX.tween(art, CHARGE, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.after(h, CHARGE, function()
			art:Destroy()
		end)
	end
	-- It lands, and goes on through them.
	local giant = p.giant
	FX.after(h, CHARGE, function()
		context.impact(middle)
		if giant then
			local art = FX.image("Through", giant, 7, h)
			art.Position = middle
			FX.grow(art, 0.8, 1, 0.12, Enum.EasingStyle.Back)
			FX.tween(art, 0.4, { Position = UDim2.fromScale(math.min(right + 0.05, 1), middle.Y.Scale) })
			FX.fade(art, 0.24, 0.2)
		end
	end)
	FX.pop(
		g,
		"Ridge",
		p.ridge,
		UDim2.fromScale(x, y + 0.015),
		CHARGE,
		{ anchor = FEET, from = 0.4, to = 1.6, time = 0.8 }
	)
	FX.pop(h, "Eruption", p.eruption, UDim2.fromScale(x, y + 0.02), CHARGE + 0.12, {
		anchor = FEET,
		from = 0.3,
		to = 0.95,
		time = 0.85,
		zIndex = 6,
	})
	for i, spot in context.spots do
		FX.pop(h, "Star", p.star, spot.center, CHARGE + 0.03 * i, { from = 0.3, to = 1.05, time = 0.4, zIndex = 8 })
		FX.pop(
			h,
			"Bits",
			p.bits,
			spot.center,
			CHARGE + 0.08 + 0.03 * i,
			{ from = 0.4, to = 1.5, time = 0.5, zIndex = 8 }
		)
	end
end

function HighFive.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage ~= "HighFive" then
		finish(layer, ground, context)
		return
	end
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "HighFivePunch", 0.6)
	local friend = context.origin or context.hero
	-- Out of the ring behind the hero who attacked; a melee hero is right there already.
	local from = friend.center - UDim2.fromScale(0, friend.height * 0.12)
	local short = FX.lerp(from, spot.center, 0.25)
	FX.throw(h, "Fist", p.fist, short, spot.center, PUNCH, 0, function()
		FX.pop(h, "Smack", p.star, spot.center, 0, { from = 0.2, to = 0.6, time = 0.24, zIndex = 5 })
	end)
end

-- The fight is over: the rings close. (After a wave they stay open for the last fist.)
function HighFive.release(layer: Frame, source: number?)
	for _, set in rings.take(layer, source) do
		close(set, 0.25)
	end
end

function HighFive.clear(layer: Frame)
	for _, set in rings.take(layer) do
		for _, art in set.arts do
			art:Destroy()
		end
	end
end

-- A hero who falls loses its ring.
function HighFive.fallen(root: Frame)
	local ring = root:FindFirstChild(RING)
	if ring then
		ring:Destroy()
	end
end

return HighFive
