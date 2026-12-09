--!strict
-- Dr Demice's Emerald Hex: he raises his hands (his ultimate pose), green fire and runes burning on
-- them, and a huge rune circle opens in the sky. A giant green meteor bursts out of it and comes
-- down on the middle of the enemies, sparks streaming behind. It hits the ground in a pillar of
-- green fire: the ground erupts, a shockwave ring sweeps out, chunks of rock fly and green fire
-- bursts under every enemy as the blast reaches it (each a hit). He stays in his place. Pieces:
-- meteor, core, rune, handRune, flame, eruption, wave, ground, circle, splash, star, sparkle,
-- chunk, chunk2.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local ASPECT = BattleLayout.ASPECT
-- His raised hands in his ultimate pose, in his heights from his feet.
local HANDS = { Vector2.new(-0.44, 0.76), Vector2.new(0.3, 0.78) }
-- Where the meteor comes from: this far (canvas widths) back from where it lands, at this height
-- on the canvas (or at least this high): below the top bar, so it's seen the whole way down.
local SKY_BACK = 0.3
local SKY_Y = 0.3
local RUNE_TIME = 0.15
local EMERGE_TIME = 0.5
local FALL_TIME = 0.6
local TRAIL_SPARKS = 7
-- The blast reaches an enemy this long after it lands, per canvas width away.
local BLAST_SPEED = 1.4
local CHUNKS = 8
local POSE_TIME = 1.8

local EmeraldHex = {}

function EmeraldHex.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "EmeraldHex", 3)
	local ground = FighterScene.holder(scene.groundLayer, "EmeraldHexGround", 3)
	local height = scene.hero.height
	local random = Random.new()
	scene.holdPose(POSE_TIME)

	local impact = FighterScene.middleFeet(scene)
	local sky = UDim2.fromScale(impact.X.Scale - SKY_BACK, math.min(SKY_Y, impact.Y.Scale - 0.4))
	local landed = EMERGE_TIME + FALL_TIME

	-- Green fire and runes on his hands.
	for _, at in HANDS do
		local hand = FighterScene.fromFeet(scene.hero.feet, height, at)
		local flame = pieces.flame
		if flame then
			local fire = FighterScene.image("Flame", flame, 4, holder)
			fire.AnchorPoint = Vector2.new(0.5, 1)
			fire.Position = hand + UDim2.fromScale(0, height * 0.05)
			FighterScene.grow(fire, 0.3, 1, 0.2, Enum.EasingStyle.Back)
			FighterScene.fade(fire, 0.2, landed - 0.1)
		end
		local handRune = pieces.handRune
		if handRune then
			local circle = FighterScene.image("HandRune", handRune, 3, holder)
			circle.Position = hand
			FighterScene.grow(circle, 0.2, 1, 0.2)
			FighterScene.tween(circle, landed, { Rotation = 360 }, Enum.EasingStyle.Linear)
			FighterScene.fade(circle, 0.2, landed - 0.1)
		end
	end

	-- The rune circle in the sky.
	local rune = pieces.rune
	if rune then
		FighterScene.after(holder, RUNE_TIME, function()
			local circle = FighterScene.image("Rune", rune, 2, holder)
			circle.Position = sky
			FighterScene.grow(circle, 0.1, 1, 0.3, Enum.EasingStyle.Back)
			FighterScene.tween(circle, landed, { Rotation = -240 }, Enum.EasingStyle.Linear)
			FighterScene.fade(circle, 0.3, EMERGE_TIME - RUNE_TIME + 0.25)
		end)
	end
	FighterScene.pop(
		holder,
		"Sparkle",
		pieces.sparkle,
		sky,
		EMERGE_TIME - 0.05,
		{ from = 0.5, to = 2, time = 0.3, zIndex = 5 }
	)

	-- The meteor: everything on a frame the size of the canvas that falls from the sky to the
	-- ground, the core at the head and the tail streaming back from it.
	local dx = (impact.X.Scale - sky.X.Scale) * ASPECT
	local dy = impact.Y.Scale - sky.Y.Scale
	local distance = math.max(math.sqrt(dx * dx + dy * dy), 0.001)
	local angle = FighterScene.angle(holder, sky, impact)
	FighterScene.after(holder, EMERGE_TIME, function()
		local falling = Instance.new("Frame")
		falling.Name = "Meteor"
		falling.BackgroundTransparency = 1
		falling.Size = UDim2.fromScale(1, 1)
		falling.ZIndex = 4
		falling.Parent = holder
		local meteor = pieces.meteor
		if meteor then
			local back = meteor.size.X.Scale * ASPECT * 0.3
			local tail = FighterScene.image("Tail", meteor, 4, falling)
			tail.Position = sky - UDim2.fromScale(dx / distance * back / ASPECT, dy / distance * back)
			tail.Rotation = angle
			FighterScene.grow(tail, 0.6, 1, FALL_TIME)
		end
		local core = pieces.core
		if core then
			local head = FighterScene.image("Core", core, 5, falling)
			head.Position = sky
			FighterScene.grow(head, 0.6, 1, FALL_TIME)
			FighterScene.tween(head, FALL_TIME, { Rotation = 200 }, Enum.EasingStyle.Linear)
		end
		FighterScene.tween(
			falling,
			FALL_TIME,
			{ Position = UDim2.fromScale(impact.X.Scale - sky.X.Scale, impact.Y.Scale - sky.Y.Scale) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(FALL_TIME, falling.Destroy, falling)
	end)
	-- Where it will land glows green on the ground as it comes down.
	local glow = pieces.ground
	if glow then
		FighterScene.after(ground, EMERGE_TIME, function()
			local mark = FighterScene.image("Mark", glow, 1, ground)
			mark.Position = impact
			mark.ImageTransparency = 0.6
			FighterScene.grow(mark, 0.3, 1, FALL_TIME)
			FighterScene.tween(
				mark,
				FALL_TIME,
				{ ImageTransparency = 0.1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(FALL_TIME, mark.Destroy, mark)
		end)
	end
	-- Sparks left behind along its path.
	for spark = 1, TRAIL_SPARKS do
		local share = spark / (TRAIL_SPARKS + 1)
		local at = EMERGE_TIME + FALL_TIME * math.sqrt(share)
		local spot = FighterScene.lerp(sky, impact, share)
			+ UDim2.fromScale(random:NextNumber(-0.015, 0.015), random:NextNumber(-0.03, 0.03))
		FighterScene.pop(
			holder,
			"Spark",
			if spark % 2 == 0 then pieces.star else pieces.sparkle,
			spot,
			at,
			{ from = 0.8, to = 0.2, time = 0.35, zIndex = 3 }
		)
	end

	-- It lands.
	FighterScene.after(holder, landed, function()
		scene.impact(impact - UDim2.fromScale(0, height * 0.6))
		local eruption = pieces.eruption
		if eruption then
			local pillar = FighterScene.image("Eruption", eruption, 3, holder)
			pillar.AnchorPoint = Vector2.new(0.5, 1)
			pillar.Position = impact + UDim2.fromScale(0, height * 0.15)
			FighterScene.grow(pillar, 0.3, 1.1, 0.25, Enum.EasingStyle.Back)
			FighterScene.fade(pillar, 0.5, 0.35)
		end
		local wave = pieces.wave
		if wave then
			local swell = FighterScene.image("Wave", wave, 2, ground)
			swell.AnchorPoint = Vector2.new(0.5, 1)
			swell.Position = impact + UDim2.fromScale(0, height * 0.1)
			FighterScene.grow(swell, 0.3, 1.2, 0.35)
			FighterScene.fade(swell, 0.4, 0.4)
		end
		FighterScene.pop(ground, "Ground", pieces.ground, impact, 0, { from = 0.2, to = 1.4, time = 0.6, zIndex = 1 })
		local circle = pieces.circle
		if circle then
			local shock = FighterScene.image("Shockwave", circle, 2, holder)
			shock.Position = impact - UDim2.fromScale(0, height * 0.4)
			FighterScene.grow(shock, 0.1, 1.2, 0.45, Enum.EasingStyle.Quad)
			FighterScene.fade(shock, 0.3, 0.15)
		end
		FighterScene.pop(
			holder,
			"Flash",
			pieces.sparkle,
			impact - UDim2.fromScale(0, height * 0.3),
			0,
			{ from = 1, to = 3, time = 0.3, zIndex = 5 }
		)
		for chunk = 1, CHUNKS do
			local side = if chunk % 2 == 0 then 1 else -1
			local away = UDim2.fromScale(side * random:NextNumber(0.05, 0.2), random:NextNumber(-0.01, 0.02))
			FighterScene.arc(
				holder,
				"Chunk",
				if chunk % 3 == 0 then pieces.chunk2 else pieces.chunk,
				impact - UDim2.fromScale(0, 0.02),
				impact + away,
				random:NextNumber(0.1, 0.22),
				random:NextNumber(0.45, 0.65),
				chunk * 0.015,
				random:NextNumber(-360, 360)
			)
		end
	end)

	-- The blast reaches each enemy.
	for index, spot in scene.targets do
		local at = landed + math.abs(spot.feet.X.Scale - impact.X.Scale) / BLAST_SPEED
		FighterScene.pop(
			holder,
			"Splash",
			pieces.splash,
			spot.feet,
			at,
			{ from = 0.4, to = 1.2, time = 0.45, anchor = Vector2.new(0.5, 1), zIndex = 5 }
		)
		FighterScene.pop(holder, "Star", pieces.star, spot.center, at, { from = 0.5, to = 1.4, time = 0.3, zIndex = 5 })
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
end

return EmeraldHex
