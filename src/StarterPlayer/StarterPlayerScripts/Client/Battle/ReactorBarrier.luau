--!strict
-- Giant Buster's Reactor Barrier, the reactor overload: he plants himself (his ultimate pose, arms
-- out) and the reactor in his chest charges, swelling and pulsing, while blue lightning crackles
-- over his armor and a ring glows on the ground under him. It overloads in a blue flash, and an
-- energy beam shoots from his chest to every other living hero; where each lands (and on him)
-- hex shards fly in from around the hero and snap together, a ring pulses out, and the domes go up
-- (BattleView draws his dome over each hero while the barrier lasts). He stays in his place. No
-- enemy hits. Pieces: reactor, lightning, flash, spark, beam, shards, ring, glow, dome (the domes
-- themselves).

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local ASPECT = BattleLayout.ASPECT

-- The reactor in his chest, from his feet, in his widths across and his heights up.
local REACTOR = Vector2.new(0, 0.58)
local CHARGE_TIME = 0.55
-- Lightning crackles over him this many times during the charge.
local BOLTS = 6
local BEAM_TIME = 0.32
local BEAM_THICKNESS = 1.6
-- The shards fly in to each hero from this far out (his heights) and snap together BEAM_TIME
-- after the overload.
local SHARD_DISTANCE = 0.55
local SHARD_TIME = 0.14
local POSE_TIME = 1.6

local ReactorBarrier = {}
ReactorBarrier.noHits = true

function ReactorBarrier.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ReactorBarrier", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "ReactorBarrierGround", 2.5)
	scene.holdPose(POSE_TIME)
	local chest = scene.onHero(REACTOR)

	-- The ring glowing on the ground under him.
	local glow = pieces.glow
	if glow then
		local ring = FighterScene.image("Glow", glow, 1, ground)
		ring.Position = scene.hero.feet
		FighterScene.grow(ring, 0.4, 1.2, CHARGE_TIME, Enum.EasingStyle.Quad)
		FighterScene.fade(ring, 0.5, CHARGE_TIME + 0.3)
	end

	-- The reactor swells and pulses.
	local reactor = pieces.reactor
	if reactor then
		local core = FighterScene.image("Reactor", reactor, 3, holder)
		core.Position = chest
		local size = FighterScene.grow(core, 0.3, 0.9, CHARGE_TIME * 0.6, Enum.EasingStyle.Quad)
		FighterScene.tweenLater(CHARGE_TIME * 0.6, size, 0.08, { Scale = 0.75 })
		FighterScene.tweenLater(
			CHARGE_TIME * 0.6 + 0.08,
			size,
			CHARGE_TIME * 0.4 - 0.08,
			{ Scale = 1.3 },
			Enum.EasingStyle.Back
		)
		FighterScene.tween(core, CHARGE_TIME, { Rotation = 120 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FighterScene.fade(core, 0.2, CHARGE_TIME + 0.15)
	end

	-- Lightning crackling over his armor, and sparks off the reactor.
	local random = Random.new()
	for bolt = 1, BOLTS do
		local delay = (bolt - 1) * CHARGE_TIME / BOLTS
		local spot = scene.onHero(Vector2.new(random:NextNumber(-0.5, 0.5), random:NextNumber(0.2, 0.95)))
		FighterScene.pop(
			holder,
			"Lightning",
			pieces.lightning,
			spot,
			delay,
			{ from = 0.6, to = 1.1, time = 0.16, rotation = random:NextNumber(0, 360), zIndex = 4 }
		)
		FighterScene.pop(
			holder,
			"Spark",
			pieces.spark,
			chest + UDim2.fromScale(random:NextNumber(-0.02, 0.02), random:NextNumber(-0.04, 0.04)),
			delay + 0.04,
			{ from = 0.3, to = 1, time = 0.2, zIndex = 4 }
		)
	end

	-- The overload.
	FighterScene.pop(
		holder,
		"Flash",
		pieces.flash,
		chest,
		CHARGE_TIME,
		{ from = 0.3, to = 1.6, time = 0.45, zIndex = 5 }
	)
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.impact(chest)
	end)

	-- Beams to the other heroes, and the domes built on every hero.
	local beam = pieces.beam
	for _, ally in scene.allies do
		FighterScene.after(holder, CHARGE_TIME, function()
			if beam == nil then
				return
			end
			local ray = FighterScene.stretch(holder, "Beam", beam, chest, ally.center, BEAM_THICKNESS, 2)
			local full = ray.Size
			ray.Size = UDim2.new(full.X, UDim.new(0, 0))
			FighterScene.tween(ray, 0.06, { Size = full })
			FighterScene.tweenLater(BEAM_TIME - 0.12, ray, 0.12, { Size = UDim2.new(full.X, UDim.new(0, 0)) })
			SceneClock.delay(BEAM_TIME, ray.Destroy, ray)
		end)
	end
	local built = CHARGE_TIME + BEAM_TIME * 0.5
	for _, spot in FighterScene.living(scene) do
		local shards = pieces.shards
		if shards then
			for shard = 1, 3 do
				local angle = (shard / 3 + 0.08) * math.pi * 2
				local reach = scene.hero.height * SHARD_DISTANCE
				local from = spot.center + UDim2.fromScale(math.cos(angle) * reach / ASPECT, math.sin(angle) * reach)
				FighterScene.throw(
					holder,
					"Shards",
					shards,
					from,
					spot.center,
					SHARD_TIME,
					built - SHARD_TIME,
					function() end,
					120
				)
			end
		end
		FighterScene.pop(
			holder,
			"Ring",
			pieces.ring,
			spot.center,
			built,
			{ from = 0.3, to = 1.15, time = 0.4, zIndex = 3 }
		)
		FighterScene.pop(
			holder,
			"Spark",
			pieces.spark,
			spot.center,
			built,
			{ from = 0.5, to = 1.1, time = 0.3, zIndex = 4 }
		)
	end
	FighterScene.after(holder, built, function()
		scene.heal()
	end)
end

return ReactorBarrier
