--!strict
-- Mad Robot's Annihilation Ray: he throws his arms wide (his ultimate pose) and the core in his chest
-- charges, red sparks streaming into it while the ground cracks under him and rocks lift off it.
-- Then a giant red beam blasts from his chest into the toughest enemy, crackling as it holds: a
-- huge explosion on the enemy (the hit), the ground cracking under it and explosions bursting
-- around it until the beam dies down. He stays in his place. Pieces: charge, star, muzzle, beam,
-- head, burst, burst2, cracks, rocks.

local RunService = game:GetService("RunService")

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene

-- The red core in his chest in his ultimate pose, in his heights from his feet.
local CHEST = Vector2.new(-0.09, 0.71)
local CHARGE_TIME = 0.6
local STARS = 7
local LIFTED_ROCKS = 4
-- The beam: how long it holds, opens and closes, and how much its thickness flickers.
local BEAM_TIME = 0.8
local OPEN_TIME = 0.07
local CLOSE_TIME = 0.15
local FLICKER = 0.15
-- The hit lands this long after the beam opens; smaller explosions burst this often after.
local HIT_DELAY = 0.06
local BURST_GAP = 0.13
local POSE_TIME = 1.8

local AnnihilationRay = {}

function AnnihilationRay.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "AnnihilationRay", 3)
	local ground = FighterScene.holder(scene.groundLayer, "AnnihilationRayGround", 3)
	local height = scene.hero.height
	local feet = scene.hero.feet
	local chest = FighterScene.fromFeet(feet, height, SkinLooks.point(scene, "chest", CHEST))
	local random = Random.new()
	scene.holdPose(POSE_TIME)

	-- The charge.
	local charge = pieces.charge
	if charge then
		local core = FighterScene.image("Charge", charge, 5, holder)
		core.Position = chest
		FighterScene.grow(core, 0.1, 1.1, CHARGE_TIME, Enum.EasingStyle.Quad)
		FighterScene.tween(core, CHARGE_TIME, { Rotation = 180 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FighterScene.fade(core, 0.1, CHARGE_TIME)
	end
	for star = 1, STARS do
		local angle = star / STARS * math.pi * 2 + 0.3
		local reach = height * 0.8
		local from = chest + UDim2.fromScale(math.cos(angle) * reach * 0.56, math.sin(angle) * reach)
		FighterScene.throw(
			holder,
			"Star",
			pieces.star,
			from,
			chest,
			0.2,
			(star - 1) * (CHARGE_TIME - 0.2) / STARS,
			function() end
		)
	end
	FighterScene.pop(
		ground,
		"Cracks",
		pieces.cracks,
		feet,
		0.1,
		{ from = 0.3, to = 1.3, time = CHARGE_TIME + 0.6, zIndex = 1 }
	)
	for rock = 1, LIFTED_ROCKS do
		local side = if rock % 2 == 0 then 1 else -1
		local from = feet + UDim2.fromScale(side * random:NextNumber(0.01, 0.04), 0)
		FighterScene.arc(
			holder,
			"Rock",
			pieces.rocks,
			from,
			from + UDim2.fromScale(side * 0.01, 0),
			random:NextNumber(0.05, 0.1),
			0.5,
			0.1 + rock * 0.06,
			random:NextNumber(-90, 90)
		)
	end

	-- The beam.
	local hits = scene.hits
	local spot = if #hits > 0 then hits[1].spot else scene.targets[1]
	local target = spot.center
	local angle = FighterScene.angle(holder, chest, target)
	FighterScene.after(holder, CHARGE_TIME, function()
		local beam = pieces.beam
		if beam then
			local ray = FighterScene.stretch(holder, "Beam", beam, chest, target, 1, 3)
			local full = ray.Size
			local started = SceneClock.clock()
			local connection: RBXScriptConnection
			connection = SceneClock.connect(RunService.Heartbeat, function()
				local time = SceneClock.clock() - started
				if ray.Parent == nil or time >= BEAM_TIME then
					connection:Disconnect()
					ray:Destroy()
					return
				end
				local open = math.min(time / OPEN_TIME, 1, (BEAM_TIME - time) / CLOSE_TIME)
				local flicker = 1 + random:NextNumber(-FLICKER, FLICKER)
				ray.Size = UDim2.new(full.X, UDim.new(full.Y.Scale * open * flicker, 0))
			end)
		end
		local muzzle = pieces.muzzle
		if muzzle then
			local flare = FighterScene.image("Muzzle", muzzle, 4, holder)
			flare.AnchorPoint = Vector2.new(0.2, 0.5)
			flare.Position = chest
			flare.Rotation = angle
			FighterScene.grow(flare, 0.3, 1, OPEN_TIME * 2, Enum.EasingStyle.Back)
			FighterScene.fade(flare, CLOSE_TIME, BEAM_TIME - CLOSE_TIME)
		end
		local head = pieces.head
		if head then
			local front = FighterScene.image("Head", head, 4, holder)
			front.AnchorPoint = Vector2.new(0.75, 0.5)
			front.Position = target
			front.Rotation = angle
			FighterScene.grow(front, 0.3, 1, OPEN_TIME * 2, Enum.EasingStyle.Back)
			FighterScene.fade(front, CLOSE_TIME, BEAM_TIME - CLOSE_TIME)
		end
	end)

	-- It hits.
	local hitAt = CHARGE_TIME + HIT_DELAY
	FighterScene.after(holder, hitAt, function()
		scene.impact(target)
		for _, hit in hits do
			hit.land()
		end
		for rock = 1, 5 do
			local away = UDim2.fromScale(random:NextNumber(-0.06, 0.12), random:NextNumber(-0.01, 0.02))
			FighterScene.arc(
				holder,
				"Rock",
				pieces.rocks,
				spot.feet,
				spot.feet + away,
				random:NextNumber(0.08, 0.18),
				random:NextNumber(0.45, 0.6),
				rock * 0.03,
				random:NextNumber(-300, 300)
			)
		end
	end)
	FighterScene.pop(holder, "Burst", pieces.burst, target, hitAt, { from = 0.3, to = 1.1, time = 0.6, zIndex = 5 })
	FighterScene.pop(
		ground,
		"Cracks",
		pieces.cracks,
		spot.feet,
		hitAt,
		{ from = 0.4, to = 1.5, time = 1.2, zIndex = 1 }
	)
	local bursts = math.floor((BEAM_TIME - HIT_DELAY - CLOSE_TIME) / BURST_GAP)
	for burst = 1, bursts do
		local around = UDim2.fromScale(
			random:NextNumber(-0.5, 0.5) * spot.height / BattleLayout.ASPECT,
			random:NextNumber(-0.5, 0.5) * spot.height
		)
		FighterScene.pop(
			holder,
			"Burst2",
			pieces.burst2,
			target + around,
			hitAt + burst * BURST_GAP,
			{ from = 0.3, to = random:NextNumber(0.7, 1), time = 0.3, zIndex = 5 }
		)
	end
end

return AnnihilationRay
