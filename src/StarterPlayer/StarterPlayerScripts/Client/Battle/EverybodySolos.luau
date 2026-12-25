--!strict
-- Scarab Virtuoso's Everybody Solos: she goes up and leads. A pink light falls on each hero as it
-- plays its solo (the battle's "Solo"), and every solo leaves a star over the enemies. Then the stars
-- meet, and the four-petal flower opens over the whole line ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local EverybodySolos = { noHits = true, impactLater = true }

local PINK = Color3.fromRGB(255, 120, 195)
local NIGHT = Color3.fromRGB(48, 6, 38)
local UP = 0.1
-- She's down by then: the finale comes 2.7 s after the cast.
local STAGE = 3.1
local MEET = 0.12

type Band = {
	holder: Frame,
	ground: Frame,
	body: FX.Flyer,
	poses: { idle: FX.Pose, attack: FX.Pose, ultimate: FX.Pose },
	stars: { ImageLabel },
	down: () -> (),
}

local bands: SceneKeeper.Keeper<Band> = SceneKeeper.new()

function EverybodySolos.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	EverybodySolos.release(layer, source)
	local h = FX.holder(layer, "EverybodySolos", STAGE + 0.4)
	local g = FX.holder(scene.groundLayer, "SolosStage", STAGE + 0.4)
	local shade = FX.shade(g, NIGHT)
	FX.tween(shade, 0.25, { BackgroundTransparency = 0.45 })
	FX.tweenLater(STAGE - 0.25, shade, 0.3, { BackgroundTransparency = 1 })

	local home = scene.home()
	local body = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, body)
	FX.tween(body.frame, 0.3, { Position = home - UDim2.fromScale(0, UP) }, Enum.EasingStyle.Back)
	FX.after(h, 0.32, function()
		local bob = SceneClock.tweenInfo(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(body.picture, bob, { Position = UDim2.fromScale(0, -0.08) }):Play()
	end)
	FX.pop(g, "Wings", p.wings, scene.hero.center - UDim2.fromScale(0, UP), 0.12, { from = 0.4, to = 3, time = 0.6 })
	FX.pop(h, "Up", p.pop, scene.hero.feet, 0, { from = 0.3, to = 1, time = 0.35 })

	local isDown = false
	local band: Band = {
		holder = h,
		ground = g,
		body = body,
		poses = scene.poses,
		stars = {},
		down = function()
			if not isDown then
				isDown = true
				body.frame:Destroy()
				scene.setHidden(false)
			end
		end,
	}
	bands.keep(layer, source, band)
	FX.after(h, STAGE - 0.3, function()
		FX.showPose(body, scene.poses.idle)
		FX.tween(body.frame, 0.24, { Position = scene.home() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	SceneClock.delay(STAGE, function()
		if bands.get(layer, source) == band then
			bands.take(layer, source)
		end
		band.down()
	end)
end

local function spotlight(ground: Frame, spot: FX.Spot)
	local g = FX.holder(ground, "SoloLight", 0.7)
	local light = Instance.new("Frame")
	light.Name = "Light"
	light.AnchorPoint = Vector2.new(0.5, 0)
	light.BackgroundColor3 = PINK
	light.BorderSizePixel = 0
	light.Position = UDim2.fromScale(spot.feet.X.Scale, 0)
	light.Size = UDim2.fromScale(spot.width * 1.25, spot.feet.Y.Scale + 0.012)
	light.BackgroundTransparency = 1
	light.Parent = g
	local fall = Instance.new("UIGradient")
	fall.Rotation = 90
	fall.Transparency = NumberSequence.new(0.75, 0.25)
	fall.Parent = light
	FX.tween(light, 0.07, { BackgroundTransparency = 0.1 })
	FX.tweenLater(0.3, light, 0.3, { BackgroundTransparency = 1 })
end

local function solo(layer: Frame, ground: Frame, context: FX.Later)
	local spot, enemy = context.spots[1], context.origin
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "Solo", 0.9)
	local band = bands.get(layer, context.source)
	spotlight(ground, spot)
	FX.pop(h, "Turn", p.wings, spot.center - UDim2.fromScale(0, spot.height * 0.72), 0, {
		from = 0.3,
		to = 1.15,
		time = 0.5,
		zIndex = 5,
	})
	if band and spot.root == context.hero.root then
		FX.showPose(band.body, band.poses.attack)
		FX.after(band.holder, 0.28, function()
			FX.showPose(band.body, band.poses.ultimate)
		end)
	end
	if enemy == nil then
		return
	end
	-- Two winged bolts beside the blow.
	for side = -1, 1, 2 do
		local aside = UDim2.fromScale(0, 0.055 * side)
		FX.throw(h, "Dart", p.dart, spot.center + aside, enemy.center + aside, 0.13, 0.02, function()
			FX.pop(h, "Pop", p.pop, enemy.center + aside, 0, { from = 0.3, to = 0.8, time = 0.28, zIndex = 6 })
		end)
	end
	local star = p.spark
	if band and star then
		local count = context.count or 1
		local art = FX.image("Star", star, 6, band.holder)
		art.Position = enemy.center
		FX.grow(art, 0.3, 1.5, 0.2, Enum.EasingStyle.Back)
		FX.tween(art, 0.3, { Position = UDim2.fromScale(0.5 + 0.085 * count, 0.2 + 0.03 * (count % 2)), Rotation = 90 })
		table.insert(band.stars, art)
	end
end

local function finale(layer: Frame, ground: Frame, context: FX.Later)
	if #context.spots == 0 then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "SolosFinale", 1.5)
	local g = FX.holder(ground, "SolosPetals", 1.5)
	local middle = FX.middle(context.spots) - UDim2.fromScale(0, 0.03)
	local band = bands.get(layer, context.source)
	if band then
		for _, star in band.stars do
			FX.tween(star, MEET, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.after(band.holder, MEET, function()
				star:Destroy()
			end)
		end
	else
		-- The band played in the last wave: only the finale is left.
		FX.throw(h, "Last", p.dart, context.hero.center, middle, MEET, 0, function() end)
	end
	FX.after(h, MEET, function()
		context.impact(middle)
		local flower = p.flower
		if flower then
			local art = FX.image("Flower", flower, 7, h)
			art.Position = middle
			art.Rotation = -40
			FX.grow(art, 0.15, 1.75, 0.22, Enum.EasingStyle.Back)
			FX.tween(art, 0.3, { Rotation = 0 }, Enum.EasingStyle.Back)
			FX.fade(art, 0.35, 0.5)
		end
		local petals = p.petals
		if petals then
			local art = FX.image("Petals", petals, 2, g)
			art.Position = middle
			FX.grow(art, 0.3, 2.5, 0.8, Enum.EasingStyle.Quart)
			FX.tween(art, 0.9, { Rotation = 150 })
			FX.fade(art, 0.4, 0.45)
		end
	end)
	for i, spot in context.spots do
		FX.pop(h, "Pop", p.pop, spot.center, MEET + 0.04 * i, { from = 0.3, to = 1.1, time = 0.4, zIndex = 8 })
		FX.pop(h, "Bits", p.bits, spot.center, MEET + 0.12 + 0.04 * i, { from = 0.5, to = 1.6, time = 0.5, zIndex = 8 })
	end
end

function EverybodySolos.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Solo" then
		solo(layer, ground, context)
	else
		finale(layer, ground, context)
	end
end

-- The wave is over, or she fell: the lights go out. (The finale still comes in the next wave.)
function EverybodySolos.release(layer: Frame, source: number?)
	for _, band in bands.take(layer, source) do
		band.down()
		band.holder:Destroy()
		band.ground:Destroy()
	end
end

EverybodySolos.clear = EverybodySolos.release

return EverybodySolos
