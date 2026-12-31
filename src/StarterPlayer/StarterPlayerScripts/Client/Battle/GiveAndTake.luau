--!strict
-- Tenfold Sovereign's Give and Take: the sky goes deep green and his circle of ten opens behind the whole
-- battlefield. Five rings come down on the enemies ("HandTake"), five on the heroes ("HandGive"), and what the
-- first ones take the others get. Then the circle closes in his hands, and both throw it back as one lance
-- (the battle's blast).

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SkinLooks = require(script.Parent.SkinLooks)

local GiveAndTake = { noHits = true, onScreen = true, impactLater = true }

local SKY = Color3.fromRGB(4, 34, 22)
local GLARE = Color3.fromRGB(196, 255, 176)
local HANDS = { Vector2.new(-0.42, 0.84), Vector2.new(0.42, 0.84) }
local FRONT = Vector2.new(0.5, 0.6)
-- Where the circle hangs, how big it is, and how far its rings are from its middle.
local MIDDLE = UDim2.fromScale(0.5, 0.47)
local BIG = 1.95
local AROUND = Vector2.new(0.152, 0.26)
local OPEN, CLOSE, SHUT = 0.42, 1.8, 0.36
local DOWN = 0.18
-- UltimateCatalog's FINALES has it too.
local CROSS = 0.14
local LONGEST = 5

-- The five that take and the five that give (one of the ten is hidden behind another on the sheet).
local TAKE = { "fire", "ice", "dusk", "ember", "dawn" }
local GIVE = { "green", "violet", "amber", "white", "blue" }

type Night = { ground: Frame, shade: Frame, circle: ImageLabel?, scale: UIScale?, took: number, gave: number }

local nights: SceneKeeper.Keeper<Night> = SceneKeeper.new()

-- Where ring number `i` of the five on this side (1: the enemies', -1: the heroes') hangs.
local function ringAt(i: number, side: number): UDim2
	local angle = math.rad(-64 + 32 * ((i - 1) % 5))
	return UDim2.fromScale(
		MIDDLE.X.Scale + side * AROUND.X * math.cos(angle),
		MIDDLE.Y.Scale + AROUND.Y * math.sin(angle)
	)
end

function GiveAndTake.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	scene.holdPose(2.8)
	GiveAndTake.clear(layer, source)
	local h = FX.holder(layer, "GiveAndTake", 2.6)
	for i, name in { "backHand", "frontHand" } do
		local hand = scene.onHero(SkinLooks.point(scene, name, HANDS[i]))
		FX.pop(h, "Hand", p.cross, hand, 0.05 * i, { from = 0.2, to = 0.85, time = 0.5, zIndex = 6 })
	end
	if scene.waveOver then
		return
	end
	local g = FX.holder(scene.groundLayer, "GiveAndTakeSky", LONGEST)
	local shade = FX.shade(g, SkinLooks.wash(scene, SKY))
	local night: Night = { ground = g, shade = shade, circle = nil, scale = nil, took = 0, gave = 0 }
	nights.keep(layer, source, night)
	FX.tween(night.shade, 0.35, { BackgroundTransparency = 0.3 })
	local piece = p.circle
	if piece then
		local art = FX.image("Circle", piece, 3, g)
		art.Position = scene.onHero(Vector2.new(0, 1))
		night.circle = art
		night.scale = FX.grow(art, 0.1, BIG, OPEN, Enum.EasingStyle.Back)
		FX.tween(art, OPEN, { Position = MIDDLE })
		FX.tween(art, CLOSE, { Rotation = 30 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
	-- One gem after the other lights up.
	for i = 1, 5 do
		for _, side in { -1, 1 } do
			FX.pop(h, "Gem", p.twinkle, ringAt(i, side), OPEN + 0.07 * i + (if side == 1 then 0.03 else 0), {
				from = 0.4,
				to = 2.1,
				time = 0.34,
				zIndex = 4,
			})
		end
	end
	FX.after(g, CLOSE, function()
		if nights.get(layer, source) ~= night then
			return
		end
		local hands = FX.on(scene.hero, FRONT)
		local art, scale = night.circle, night.scale
		if art and scale then
			FX.tween(art, SHUT, { Position = hands, Rotation = 300 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tween(scale, SHUT, { Scale = 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(art, 0.08, SHUT)
		end
		FX.pop(h, "Seal", p.seal, hands, SHUT - 0.08, { from = 0.2, to = 0.85, time = 0.4, zIndex = 7 })
	end)
end

-- Which of the five this is. (After the wave is over there's no sky, and no count.)
local function number(night: Night?, side: number, spot: FX.Spot): number
	if night == nil then
		return math.floor(spot.feet.X.Scale * 18) % 5 + 1
	elseif side == 1 then
		night.took += 1
		return night.took
	end
	night.gave += 1
	return night.gave
end

local function take(layer: Frame, context: FX.Later, spot: FX.Spot, night: Night?)
	local p = context.pieces
	local i = number(night, 1, spot)
	local ring = p[TAKE[(i - 1) % 5 + 1]] or p.shot
	local h = FX.holder(layer, "HandTake", 1.6)
	FX.throw(h, "Down", ring, ringAt(i, 1), spot.center, DOWN, 0.03 * ((i - 1) % 5), function()
		FX.pop(h, "Round", ring, spot.center, 0, { from = 0.8, to = 1.75, time = 0.62, zIndex = 6 })
		FX.pop(h, "Sting", p.cross, spot.center, 0, { from = 0.2, to = 1, time = 0.3, zIndex = 7, rotation = 20 * i })
		FX.carry(h, spot, 0.45, function(t)
			local pressed = math.sin(t * math.pi)
			return UDim2.fromScale(0, 0.018 * pressed), 7 * math.sin(t * math.pi * 6) * (1 - t)
		end)
		-- What it takes goes up, to the rings on the other side.
		for n = 0, 2 do
			FX.throw(h, "Taken", p.twinkle, spot.center, ringAt(i, -1), 0.26, 0.16 + 0.07 * n, function() end, 200)
		end
	end, 360)
end

local function give(layer: Frame, ground: Frame, context: FX.Later, spot: FX.Spot, night: Night?)
	local p = context.pieces
	local i = number(night, -1, spot)
	local ring = p[GIVE[(i - 1) % 5 + 1]] or p.shot
	local h = FX.holder(layer, "HandGive", 1.6)
	local g = FX.holder(ground, "HandGiveFloor", 1.4)
	local over = FX.on(spot, Vector2.new(0, 1.05))
	FX.throw(h, "Down", ring, ringAt(i, -1), over, DOWN, 0.03 * ((i - 1) % 5), function()
		FX.pop(h, "Crown", ring, over, 0, { from = 0.7, to = 1.25, time = 0.8, zIndex = 6 })
		FX.pop(h, "Given", p.cross, spot.center, 0, { from = 0.3, to = 1.35, time = 0.4, zIndex = 5 })
		FX.pop(g, "Floor", p.leaves, spot.feet, 0.04, { from = 0.5, to = 1.7, time = 0.55 })
		for n = -1, 1 do
			FX.pop(h, "Up", p.leaves, FX.on(spot, Vector2.new(0.3 * n, 0.3 + 0.25 * (n + 1))), 0.08 + 0.08 * (n + 1), {
				from = 0.3,
				to = 0.8,
				time = 0.4,
				zIndex = 6,
				rotation = 40 * n,
			})
		end
	end, -360)
end

local function blast(layer: Frame, ground: Frame, context: FX.Later)
	local p, spots = context.pieces, context.spots
	local dark = nights.take(layer, context.source)
	local g = FX.holder(ground, "GiveAndTakeFloor", 2)
	for _, night in dark do
		FX.after(g, CROSS, function()
			night.ground:Destroy()
		end)
	end
	if #spots == 0 then
		return
	end
	local h = FX.holder(layer, "GiveAndTakeLance", 2)
	local left, right, floor = FX.span(spots, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor - 0.1)
	local hands = FX.on(context.hero, FRONT)
	if #dark == 0 then
		-- It waited for this wave: his hands have been full all the time.
		FX.pop(h, "Seal", p.seal, hands, 0, { from = 0.3, to = 0.85, time = 0.3, zIndex = 7 })
	end
	local lance = p.lance
	if lance then
		local far = UDim2.fromScale(math.min(right + 0.12, 1.04), middle.Y.Scale)
		local art = FX.beam(h, "Lance", lance, hands, far, 1.75, 8, CROSS + 0.03)
		FX.tweenLater(CROSS + 0.3, art, 0.22, { ImageTransparency = 1 })
	end
	FX.after(h, CROSS, function()
		context.impact(middle)
		local glare = FX.shade(g, SkinLooks.glare(context, GLARE))
		glare.BackgroundTransparency = 0.3
		FX.tween(glare, 0.5, { BackgroundTransparency = 1 })
	end)
	FX.pop(h, "Burst", p.burst, middle, CROSS, { from = 0.35, to = 1.6, time = 0.75, zIndex = 7 })
	for i, spot in spots do
		FX.pop(h, "Struck", p.cross, spot.center, CROSS + 0.03 * i, {
			from = 0.3,
			to = 1.45,
			time = 0.5,
			zIndex = 9,
			rotation = 22 * i,
		})
		FX.pop(g, "Floor", p.leaves, spot.feet, CROSS + 0.05, { from = 0.5, to = 1.6, time = 0.5 })
		FX.after(h, CROSS, function()
			FX.carry(h, spot, 0.34, function(t)
				return UDim2.fromScale(0.04 * math.sin(t * math.pi), 0), 12 * math.sin(t * math.pi)
			end)
		end)
	end
	-- The rings come out of it and fly home.
	for i, name in TAKE do
		local from = middle + UDim2.fromScale(0.05 * (i - 3), -0.05 * (i % 2))
		FX.arc(h, "Home", p[name], from, hands, 0.16 + 0.03 * i, 0.55, CROSS + 0.2 + 0.03 * i, -360)
	end
end

function GiveAndTake.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Blast" then
		blast(layer, ground, context)
		return
	end
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local night = nights.get(layer, context.source)
	if context.stage == "HandTake" then
		take(layer, context, spot, night)
	else
		give(layer, ground, context, spot, night)
	end
end

-- The wave is over: the sky clears (the lance still comes, in the next wave).
function GiveAndTake.release(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		if night.ground.Parent then
			FX.tween(night.shade, 0.3, { BackgroundTransparency = 1 })
			if night.circle then
				FX.tween(night.circle, 0.3, { ImageTransparency = 1 })
			end
			FX.after(night.ground, 0.35, function()
				night.ground:Destroy()
			end)
		end
	end
end

function GiveAndTake.clear(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		night.ground:Destroy()
	end
end

return GiveAndTake
