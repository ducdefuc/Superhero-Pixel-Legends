--!strict
-- Stone Giant's Seismic Slam, the mountain-breaker: he leaps high with his club raised over his head
-- (his ultimate pose) and comes down just in front of the front enemy, his club's swoosh sweeping
-- down into the ground. The ground cracks open under the blow, a jagged crater rings out, a white
-- blast erupts, boulders and rocks fly up in arcs and dust rolls out both ways. Then a wave of stone
-- spikes runs along the ground from the blow, bursting up under each enemy in turn with a ring and a
-- puff of dust: its hit and stun land then. He hops back home. Pieces: swoosh, cracks, crater, ring,
-- blast, spikes, boulder, rocks, dust, puff.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local LEAP_TIME = 0.42
-- Canvas heights.
local LEAP_HEIGHT = 0.3
-- Where his club hits the ground in his attack pose, in his widths in front of his feet.
local CLUB_REACH = 0.7
-- How far in front of the front enemy he lands: this share of the way from touching it to standing
-- on it.
local LANDING_OVERLAP = 0.1
-- The spike wave runs this many canvas widths a second; small spikes come up between the enemies
-- every SPIKE_STEP canvas widths, at SMALL_SPIKES of the big ones' size.
local WAVE_SPEED = 1.1
local SPIKE_STEP = 0.055
local SMALL_SPIKES = 0.55
local SPIKE_TIMES = { rise = 0.07, hold = 0.5, sink = 0.2 }
local SMALL_SPIKE_TIMES = { rise = 0.06, hold = 0.2, sink = 0.15 }
local CRACKS_TIME = 1.6
local DUST_TIME = 0.9
-- He stays down on his blow this long, then hops home.
local STAY_TIME = 0.8
local RETURN_TIME = 0.4
local RETURN_HEIGHT = 0.12

local SeismicSlam = {}

function SeismicSlam.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SeismicSlam", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "SeismicSlamGround", 2.8)

	-- He lands in front of the enemy nearest him.
	local front = scene.targets[1]
	for _, spot in scene.targets do
		if spot.feet.X.Scale < front.feet.X.Scale then
			front = spot
		end
	end
	local landing = FighterScene.strikeFeet(scene, front, LANDING_OVERLAP)
	local blow = UDim2.fromScale(landing.X.Scale + scene.hero.width * CLUB_REACH, landing.Y.Scale)

	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, scene.home())
	FighterScene.hop(flyer, landing, LEAP_TIME, LEAP_HEIGHT)

	-- The club comes down.
	FighterScene.pop(
		holder,
		"Swoosh",
		pieces.swoosh,
		blow,
		LEAP_TIME - 0.1,
		{ from = 0.7, to = 1.1, time = 0.3, anchor = Vector2.new(0.75, 1), zIndex = 5 }
	)

	FighterScene.after(holder, LEAP_TIME, function()
		FighterScene.showPose(flyer, scene.poses.attack)
		scene.impact(blow - UDim2.fromScale(0, scene.hero.height * 0.3))

		local cracks = pieces.cracks
		if cracks then
			local split = FighterScene.image("Cracks", cracks, 1, ground)
			split.Position = blow
			FighterScene.grow(split, 0.3, 1, 0.12, Enum.EasingStyle.Back)
			FighterScene.fade(split, 0.5, CRACKS_TIME - 0.5)
		end
		local crater = pieces.crater
		if crater then
			local rim = FighterScene.image("Crater", crater, 2, ground)
			rim.Position = blow
			FighterScene.grow(rim, 0.3, 1.3, 0.35)
			FighterScene.fade(rim, 0.35, 0.3)
		end
		FighterScene.pop(
			holder,
			"Blast",
			pieces.blast,
			blow,
			0,
			{ from = 0.3, to = 1.1, time = 0.5, anchor = Vector2.new(0.5, 1), zIndex = 3 }
		)

		-- Boulders and rocks fly up out of the blow and come down around it.
		local random = Random.new()
		for rock = 1, 5 do
			local piece = if rock <= 2 then pieces.boulder else pieces.rocks
			local landAt = blow + UDim2.fromScale(random:NextNumber(-0.14, 0.24), random:NextNumber(-0.01, 0.02))
			FighterScene.arc(
				holder,
				"Rock",
				piece,
				blow - UDim2.fromScale(0, 0.02),
				landAt,
				random:NextNumber(0.12, 0.24),
				random:NextNumber(0.5, 0.7),
				(rock - 1) * 0.03,
				random:NextNumber(-240, 240)
			)
		end

		-- Dust rolls out both ways.
		local dust = pieces.dust
		if dust then
			for _, side in { -1, 1 } do
				local cloud = FighterScene.image("Dust", dust, 4, holder)
				cloud.AnchorPoint = Vector2.new(0.5, 1)
				cloud.Position = blow + UDim2.fromScale(0, 0.01)
				FighterScene.tween(cloud, DUST_TIME, { Position = blow + UDim2.fromScale(side * 0.1, 0.01) })
				FighterScene.grow(cloud, 0.5, 1.4, DUST_TIME)
				FighterScene.fade(cloud, DUST_TIME * 0.6, DUST_TIME * 0.4)
			end
		end

		-- The spike wave: small spikes along the ground, a big one under each enemy.
		local farX = blow.X.Scale
		for _, spot in scene.targets do
			farX = math.max(farX, spot.feet.X.Scale)
		end
		local x = blow.X.Scale + SPIKE_STEP
		while x < farX do
			local near = false
			for _, spot in scene.targets do
				near = near or math.abs(spot.feet.X.Scale - x) < SPIKE_STEP * 0.7
			end
			if not near then
				local share = (x - blow.X.Scale) / math.max(farX - blow.X.Scale, 0.001)
				local y = blow.Y.Scale + (front.feet.Y.Scale - blow.Y.Scale) * share
				FighterScene.rise(
					holder,
					"SmallSpikes",
					pieces.spikes,
					UDim2.fromScale(x, y + 0.005),
					(x - blow.X.Scale) / WAVE_SPEED,
					SMALL_SPIKE_TIMES,
					2,
					SMALL_SPIKES
				)
			end
			x += SPIKE_STEP
		end
		for index, spot in scene.targets do
			local delay = 0.04 + math.abs(spot.feet.X.Scale - blow.X.Scale) / WAVE_SPEED
			local feet = spot.feet + UDim2.fromScale(0, 0.005)
			FighterScene.rise(holder, "Spikes", pieces.spikes, feet, delay, SPIKE_TIMES, 4)
			FighterScene.pop(ground, "Ring", pieces.ring, feet, delay, { from = 0.3, to = 1.2, time = 0.5, zIndex = 2 })
			FighterScene.pop(
				holder,
				"Puff",
				pieces.puff,
				feet,
				delay + 0.05,
				{ from = 0.4, to = 1.3, time = 0.6, anchor = Vector2.new(0.5, 1), zIndex = 5 }
			)
			FighterScene.after(holder, delay, function()
				for _, hit in FighterScene.hitsOn(scene, index) do
					hit.land()
				end
			end)
		end
	end)

	-- Home again.
	FighterScene.after(holder, LEAP_TIME + STAY_TIME, function()
		FighterScene.showPose(flyer, scene.poses.idle)
		FighterScene.hop(flyer, scene.home(), RETURN_TIME, RETURN_HEIGHT)
	end)
	FighterScene.after(holder, LEAP_TIME + STAY_TIME + RETURN_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return SeismicSlam
