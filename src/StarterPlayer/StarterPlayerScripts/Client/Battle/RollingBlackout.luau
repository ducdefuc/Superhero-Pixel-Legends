--!strict
-- Red Dynamo's Rolling Blackout: the lights go down, and then the enemies go out one by one down the line
-- (the battle's "SwitchOff"). When the last one is dark he gives it all back at once (the battle's blast).

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local RollingBlackout = { noHits = true, onScreen = true, impactLater = true }

local DARK = Color3.fromRGB(8, 5, 14)
local GLARE = Color3.fromRGB(255, 222, 130)
local HANDS = { Vector2.new(-0.48, 0.66), Vector2.new(0.48, 0.66) }
-- UltimateCatalog's FINALES has it too.
local BACK = 0.16
-- The lights are on again by then even if the battle never says so.
local LONGEST = 6

type Night = {
	ground: Frame,
	shade: Frame,
	-- Where it went out last: the next jump starts there.
	at: UDim2?,
	-- Turns each enemy that's out back on.
	on: { () -> () },
}

local nights: SceneKeeper.Keeper<Night> = SceneKeeper.new()

local function start(layer: Frame, ground: Frame, source: number): Night
	RollingBlackout.clear(layer, source)
	local g = FX.holder(ground, "Blackout", LONGEST)
	local night: Night = { ground = g, shade = FX.shade(g, DARK), at = nil, on = {} }
	nights.keep(layer, source, night)
	-- It goes down in two flickers.
	FX.tween(night.shade, 0.06, { BackgroundTransparency = 0.45 })
	FX.tweenLater(0.08, night.shade, 0.05, { BackgroundTransparency = 0.85 })
	FX.tweenLater(0.16, night.shade, 0.12, { BackgroundTransparency = 0.38 })
	FX.after(g, LONGEST - 0.5, function()
		if nights.get(layer, source) == night then
			RollingBlackout.release(layer, source)
		end
	end)
	return night
end

function RollingBlackout.play(scene: FX.Scene)
	local p = scene.pieces
	scene.holdPose(1.1)
	local h = FX.holder(scene.effectLayer, "BlackoutStart", 1.4)
	for i, at in HANDS do
		local hand = scene.onHero(at)
		FX.pop(h, "Coils", p.coils, hand, 0.05 * i, { from = 0.3, to = 1.15, time = 0.7, zIndex = 5 })
		FX.pop(h, "Flare", p.flare, hand, 0.12, { from = 0.4, to = 1.1, time = 0.4, zIndex = 6, rotation = 40 * i })
	end
	-- One arc from hand to hand, over his head.
	local crook = p.crook
	if crook then
		FX.after(h, 0.14, function()
			local art = FX.stretch(h, "Arc", crook, scene.onHero(HANDS[1]), scene.onHero(HANDS[2]), 0.8, 6)
			FX.fade(art, 0.2, 0.3)
		end)
	end
	if not scene.waveOver then
		start(scene.effectLayer, scene.groundLayer, scene.source or 0)
	end
end

local function switchOff(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local night = nights.get(layer, context.source)
	if night == nil or night.ground.Parent == nil then
		night = start(layer, ground, context.source)
	end
	local count = context.count or 1
	local h = FX.holder(layer, "SwitchOff", 1)
	local at = FX.on(spot, Vector2.new(0, 0.62))
	local from = night.at or FX.on(context.hero, HANDS[2])
	night.at = at
	local crook = if count == 1 then p.point or p.crook else p.crook
	if crook then
		local art = FX.beam(h, "Jump", crook, from, at, 0.75, 7, 0.06)
		FX.fade(art, 0.16, 0.1)
	end
	context.dim(true)
	table.insert(night.on, function()
		context.dim(false)
	end)
	FX.tween(night.shade, 0.15, { BackgroundTransparency = 0.38 - 0.045 * count })
	-- The last of its light goes out over its head.
	local on = FX.riding(layer, spot, "SwitchOffSpark", 1)
	local over = FX.on(spot, Vector2.new(0, 1.02))
	FX.pop(on, "Spark", p.spark, over, 0.02, { from = 1.5, to = 0.5, time = 0.34, zIndex = 7 })
	FX.pop(on, "Claw", p.claw, at, 0.02, { from = 0.4, to = 0.8, time = 0.28, zIndex = 7, rotation = 70 * count })
	FX.pop(on, "Out", p.glint, over, 0.3, { from = 1.6, to = 0.4, time = 0.4, zIndex = 7 })
	FX.arc(h, "Bit", p.bit, at, spot.feet + UDim2.fromScale(0.03, 0), 0.08, 0.4, 0.03, 200)
end

local function lightsOn(night: Night)
	for _, on in night.on do
		on()
	end
	table.clear(night.on)
end

local function blast(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local spots = context.spots
	local dark = nights.take(layer, context.source)
	local g = FX.holder(ground, "BlackoutBlastFloor", 2)
	FX.after(g, BACK, function()
		for _, night in dark do
			lightsOn(night)
			night.ground:Destroy()
		end
	end)
	if #spots == 0 then
		return
	end
	local h = FX.holder(layer, "BlackoutBlast", 2)
	local left, right, floor = FX.span(spots, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor - 0.1)
	local hand = FX.on(context.hero, HANDS[2])
	FX.pop(h, "Hoop", p.hoop, context.hero.center, 0, { from = 0.4, to = 1.3, time = 0.32, zIndex = 5 })
	local far = p.far
	if far then
		local art =
			FX.beam(h, "Back", far, hand, UDim2.fromScale(math.min(right + 0.05, 0.98), middle.Y.Scale), 1.2, 6, BACK)
		FX.fade(art, 0.25, BACK + 0.15)
	end
	FX.after(h, BACK, function()
		context.impact(middle)
		local glare = FX.shade(g, GLARE)
		glare.BackgroundTransparency = 0.25
		FX.tween(glare, 0.45, { BackgroundTransparency = 1 })
		local net = p.net
		if net then
			local art = FX.image("Net", net, 7, h)
			art.Position = middle
			local size = math.clamp((right - left + 0.12) / net.size.X.Scale, 0.75, 1.5)
			FX.grow(art, size * 0.5, size, 0.12, Enum.EasingStyle.Back)
			FX.fade(art, 0.3, 0.3)
		end
	end)
	for i, spot in spots do
		local t = BACK + 0.02 * (i - 1)
		FX.pop(
			h,
			"Burst",
			p.burst,
			spot.center,
			t,
			{ from = 0.3, to = 1.05, time = 0.5, zIndex = 8, rotation = 24 * i }
		)
		FX.pop(g, "Ring", p.ring, spot.feet, t, { from = 0.4, to = 1.3, time = 0.45 })
		FX.pop(h, "Spark", p.spark, FX.on(spot, Vector2.new(0, 1.02)), t + 0.15, {
			from = 0.4,
			to = 1.5,
			time = 0.45,
			zIndex = 9,
		})
	end
end

function RollingBlackout.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "SwitchOff" then
		switchOff(layer, ground, context)
	else
		blast(layer, ground, context)
	end
end

-- The wave is over: the lights come back on (what he has saved up still comes, in the next wave).
function RollingBlackout.release(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		lightsOn(night)
		if night.ground.Parent then
			FX.tween(night.shade, 0.3, { BackgroundTransparency = 1 })
			FX.after(night.ground, 0.35, function()
				night.ground:Destroy()
			end)
		end
	end
end

function RollingBlackout.clear(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		lightsOn(night)
		night.ground:Destroy()
	end
end

return RollingBlackout
