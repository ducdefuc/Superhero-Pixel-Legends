--!strict
-- Metal Hero's Pulse Barrage: his jets lift him off the ground (his ultimate pose), jet blasts
-- flaring away under his boots. Light gathers in his chest, then a blue beam shoots from it into the
-- toughest enemy and pulses: each pulse swells the beam and blasts the enemy (each a hit). The beam
-- closes and he sets down again. Pieces: beam, core, muzzle, blast, thrust, spark, streaks.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

-- How high he rises (canvas heights), and how long it takes.
local RISE = 0.07
local RISE_TIME = 0.3
local THRUST_GAP = 0.09
local CHARGE_TIME = 0.45
local SPARKS = 6
-- The beam: how long it stays, how long it takes to open, and how much a pulse swells it.
local BEAM_TIME = 0.95
local OPEN_TIME = 0.06
local PULSE_SWELL = 1.9
local PULSE_TIME = 0.16
local LAND_TIME = 0.25
-- The glow at his chest in his ultimate pose, in his heights from his feet (measured on the sheet
-- that replaced the first one on 2026-12-10, where he stands with his arms spread).
local CHEST = Vector2.new(-0.04, 0.53)

local PulseBarrage = {}

function PulseBarrage.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PulseBarrage", 3)
	local height = scene.hero.height
	local home = scene.home()
	local up = home - UDim2.fromScale(0, RISE)
	local chest = FighterScene.fromFeet(up, height, CHEST)
	local fire = RISE_TIME + CHARGE_TIME
	local done = fire + BEAM_TIME
	local random = Random.new()

	-- Up on his jets.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	FighterScene.tween(flyer.frame, RISE_TIME, { Position = up }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local thrust = pieces.thrust
	if thrust then
		local count = math.floor(done / THRUST_GAP)
		for ring = 0, count do
			FighterScene.after(holder, ring * THRUST_GAP, function()
				local feet = FighterScene.lerp(home, up, math.min(ring * THRUST_GAP / RISE_TIME, 1))
				local wave = FighterScene.image("Thrust", thrust, 2, holder)
				wave.Position = feet
				FighterScene.tween(wave, 0.3, { Position = feet + UDim2.fromScale(0, 0.04) }, Enum.EasingStyle.Linear)
				FighterScene.grow(wave, 0.5, 1.3, 0.3)
				FighterScene.fade(wave, 0.2, 0.1)
			end)
		end
	end

	-- The charge: sparks streaming into his chest, the glow swelling.
	for spark = 1, SPARKS do
		local angle = spark / SPARKS * math.pi * 2
		local reach = height * 0.7
		local from = chest + UDim2.fromScale(math.cos(angle) * reach * 0.56, math.sin(angle) * reach)
		FighterScene.throw(
			holder,
			"Spark",
			pieces.spark,
			from,
			chest,
			0.18,
			RISE_TIME + (spark - 1) * (CHARGE_TIME - 0.18) / SPARKS,
			function() end
		)
	end
	local core = pieces.core
	if core then
		FighterScene.after(holder, RISE_TIME, function()
			local glow = FighterScene.image("Core", core, 5, holder)
			glow.Position = chest
			FighterScene.grow(glow, 0.2, 1, CHARGE_TIME, Enum.EasingStyle.Quad)
			FighterScene.fade(glow, 0.15, CHARGE_TIME + BEAM_TIME - 0.15)
		end)
	end

	-- The beam.
	local hits = scene.hits
	local target = if #hits > 0 then hits[1].spot.center else scene.targets[1].center
	local beam = pieces.beam
	FighterScene.after(holder, fire, function()
		scene.impact(target)
		if beam then
			local ray = FighterScene.stretch(holder, "Beam", beam, chest, target, 1, 3)
			local full = ray.Size
			ray.Size = UDim2.new(full.X, UDim.new(0, 0))
			FighterScene.tween(ray, OPEN_TIME, { Size = full })
			FighterScene.tweenLater(BEAM_TIME - 0.12, ray, 0.12, { Size = UDim2.new(full.X, UDim.new(0, 0)) })
		end
		local muzzle = pieces.muzzle
		if muzzle then
			local star = FighterScene.image("Muzzle", muzzle, 5, holder)
			star.Position = chest
			FighterScene.grow(star, 0.4, 1.2, 0.12, Enum.EasingStyle.Back)
			FighterScene.tween(star, BEAM_TIME, { Rotation = 180 }, Enum.EasingStyle.Linear)
			FighterScene.fade(star, 0.15, BEAM_TIME - 0.15)
		end
	end)

	-- The pulses, one for each hit.
	local count = math.max(#hits, 1)
	for index = 1, count do
		local at = fire + OPEN_TIME + (index - 1) * (BEAM_TIME - 0.25) / count
		FighterScene.after(holder, at, function()
			if beam then
				local swell = FighterScene.stretch(holder, "Pulse", beam, chest, target, PULSE_SWELL, 4)
				local full = swell.Size
				swell.Size = UDim2.new(full.X, UDim.new(full.Y.Scale * 0.4, 0))
				FighterScene.tween(swell, PULSE_TIME * 0.4, { Size = full })
				FighterScene.fade(swell, PULSE_TIME * 0.6, PULSE_TIME * 0.4)
			end
			local hit = hits[index]
			if hit then
				hit.land()
			end
		end)
		FighterScene.pop(
			holder,
			"Blast",
			pieces.blast,
			target + UDim2.fromScale(random:NextNumber(-0.01, 0.01), random:NextNumber(-0.02, 0.02)),
			at,
			{ from = 0.4, to = if index == count then 1.3 else 1, time = 0.3, zIndex = 5 }
		)
		FighterScene.throw(holder, "Streaks", pieces.streaks, chest, target, 0.12, at - 0.06, function() end)
	end

	-- Down again.
	FighterScene.after(holder, done, function()
		FighterScene.tween(flyer.frame, LAND_TIME, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FighterScene.after(holder, done + LAND_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return PulseBarrage
