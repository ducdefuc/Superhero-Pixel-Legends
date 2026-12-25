--!strict
-- Dr Demise's Doom's Judgement (a Big Divine set piece, 2026-12-13; the kind keeps Emerald Hex's
-- name): he raises his hands (his ultimate pose), green fire and small sigils burning on them, and
-- the screen sinks into a dark green veil while embers stream up from his hands. A huge rune circle
-- opens in the sky over the battlefield, an inner ring turning against it, emerald lightning
-- crackling round its rim. A giant green meteor bursts out of its middle and comes down on the
-- enemies, sparks streaming behind. It hits the ground in a crown of emerald fire: the veil flashes,
-- a ring of runes sweeps out across the whole ground, chunks of rock fly, and as the blast reaches
-- each enemy on the screen a pillar of green fire erupts under it (its hit). Then the circle in the
-- sky spins shut into a point of light, embers drift down and the veil lifts. He stays in his
-- place. Emperor God throws it the other way, at the heroes (Boss). Pieces: from his old sheet meteor, core, flame, ground, splash, star, sparkle, chunk,
-- chunk2; from his redrawn sheet skyRune, innerRune, crown, pillarA to pillarC, quake, fireRing,
-- boltA, boltB, nova, burst, handSigil, ember. In his Emperor God skin every piece comes from its
-- sheet, in gold, and so do the veil and the flash (LOOKS).

local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FX.Scene
type Piece = FX.Piece

local ASPECT = BattleLayout.ASPECT
local LIFETIME = 2.95
local POSE_TIME = 2.5
-- His raised hands in his ultimate pose, in his heights from his feet.
local HANDS = { Vector2.new(-0.44, 0.76), Vector2.new(0.3, 0.78) }
-- The veil and the flash when the meteor lands: their colors, his own and in each skin, and how dark
-- the veil and how bright the flash get.
type Look = { veil: Color3, flash: Color3 }
local LOOK: Look = { veil = Color3.fromRGB(4, 34, 14), flash = Color3.fromRGB(150, 255, 170) }
local SKIN_LOOKS: { [string]: Look } = {
	EmperorGod = { veil = Color3.fromRGB(30, 20, 6), flash = Color3.fromRGB(255, 232, 150) },
}
local VEIL_TRANSPARENCY = 0.42
local FLASH_TRANSPARENCY = 0.68
-- The rune circle in the sky: centered over the enemies' middle, a little behind the line, its
-- middle this high on the canvas (no lower).
local RUNE_OPEN = 0.12
local RUNE_GROW = 0.35
local RUNE_Y = 0.27
local RUNE_BACK = 0.04
-- Lightning round its rim while it's open.
local BOLTS = 6
local BOLT_FROM = 0.3
local BOLT_TO = 1.0
-- The meteor leaves the circle's middle at EMERGE and lands at LANDED.
local EMERGE = 0.55
local LANDED = 1.1
-- The blast reaches an enemy this long after it lands, per canvas width away, and no later than
-- LAST_HIT (so every hit is in long before BattleView's timeout).
local BLAST_SPEED = 1.6
local LAST_HIT = 1.75
local CHUNKS = 10
-- The aftermath.
local CLOSE_AT = 2.0
local CLOSE_TIME = 0.35
local LIFT_AT = 2.25
local EMBERS = 14

-- When the meteor leaves the circle, and when it lands, for what a boss's scene adds.
local EmeraldHex = { EMERGE = EMERGE, LANDED = LANDED }

-- A boss casts it from the right (EmperorScenes): what burns on his hands is mirrored, the circle opens
-- at `circle` instead of over his targets, and each pillar rises under its hero wherever a dash took it.
export type Boss = { circle: UDim2 }

function EmeraldHex.play(scene: Scene, boss: Boss?)
	local pieces = scene.pieces
	local sky = FX.holder(scene.groundLayer, "EmeraldHexSky", LIFETIME)
	local front = FX.holder(scene.effectLayer, "EmeraldHex", LIFETIME)
	local height = scene.hero.height
	local random = Random.new()
	scene.holdPose(POSE_TIME)

	local impact = FX.middleFeet(scene)
	local runeAt = if boss then boss.circle else UDim2.fromScale(impact.X.Scale + RUNE_BACK, RUNE_Y)

	-- The veil, and the flash when it lands.
	local look = (if scene.skin then SKIN_LOOKS[scene.skin] else nil) or LOOK
	local veil = FX.shade(sky, look.veil)
	FX.tween(veil, 0.35, { BackgroundTransparency = VEIL_TRANSPARENCY })
	FX.tweenLater(LIFT_AT, veil, 0.5, { BackgroundTransparency = 1 })
	local flash = FX.shade(sky, look.flash)
	FX.tweenLater(LANDED, flash, 0.05, { BackgroundTransparency = FLASH_TRANSPARENCY })
	FX.tweenLater(LANDED + 0.08, flash, 0.35, { BackgroundTransparency = 1 })

	-- Green fire and sigils on his hands, embers streaming up from them into the sky.
	for side, at in HANDS do
		local hand = FX.fromFeet(scene.hero.feet, height, if boss then Vector2.new(-at.X, at.Y) else at)
		local flame = pieces.flame
		if flame then
			local fire = FX.image("Flame", flame, 4, front)
			fire.AnchorPoint = Vector2.new(0.5, 1)
			fire.Position = hand + UDim2.fromScale(0, height * 0.05)
			FX.grow(fire, 0.3, 1, 0.2, Enum.EasingStyle.Back)
			FX.fade(fire, 0.25, LANDED)
		end
		local sigil = pieces.handSigil
		if sigil then
			local mark = FX.image("HandSigil", sigil, 5, front)
			mark.Position = hand
			FX.grow(mark, 0.2, 1, 0.2, Enum.EasingStyle.Back)
			FX.tween(mark, LANDED, { Rotation = if side == 1 then -270 else 270 }, Enum.EasingStyle.Linear)
			FX.fade(mark, 0.2, LANDED - 0.1)
		end
		local ember = pieces.ember
		if ember then
			for k = 1, 4 do
				local delay = 0.05 + 0.1 * k + side * 0.04
				FX.after(front, delay, function()
					local spark = FX.image("Rising", ember, 4, front)
					spark.Position = hand
					local to = FX.lerp(hand, runeAt, 0.55)
						+ UDim2.fromScale(random:NextNumber(-0.04, 0.04), random:NextNumber(-0.05, 0.05))
					FX.tween(spark, 0.5, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					FX.fade(spark, 0.2, 0.3)
				end)
			end
		end
	end

	-- The rune circle opens in the sky, the inner ring turning against it, and closes at the end.
	for _, ring in { { piece = pieces.skyRune, turn = -140, z = 2 }, { piece = pieces.innerRune, turn = 220, z = 3 } } do
		local piece: Piece? = ring.piece
		if piece then
			FX.after(sky, RUNE_OPEN, function()
				local circle = FX.image("SkyRune", piece, ring.z, sky)
				circle.Position = runeAt
				circle.ImageTransparency = 0.05
				local scale = FX.grow(circle, 0.1, 1, RUNE_GROW, Enum.EasingStyle.Back)
				FX.tween(circle, CLOSE_AT - RUNE_OPEN, { Rotation = ring.turn }, Enum.EasingStyle.Linear)
				FX.tweenLater(CLOSE_AT - RUNE_OPEN, circle, CLOSE_TIME, { Rotation = ring.turn * 3 })
				FX.tweenLater(
					CLOSE_AT - RUNE_OPEN,
					scale,
					CLOSE_TIME,
					{ Scale = 0 },
					Enum.EasingStyle.Back,
					Enum.EasingDirection.In
				)
			end)
		end
	end
	FX.pop(sky, "Opening", pieces.nova, runeAt, RUNE_OPEN + 0.05, { from = 0.3, to = 1.2, time = 0.45, zIndex = 4 })
	FX.pop(
		sky,
		"Shut",
		pieces.burst,
		runeAt,
		CLOSE_AT + CLOSE_TIME - 0.05,
		{ from = 0.4, to = 1.3, time = 0.4, zIndex = 4 }
	)
	-- Lightning crackles round its rim.
	local skyRune = pieces.skyRune
	local rim = if skyRune then skyRune.size.Y.Scale * 0.42 else height * 1.5
	for k = 1, BOLTS do
		local bolt = if k % 2 == 0 then pieces.boltA else pieces.boltB
		local angle = random:NextNumber(0, 2 * math.pi)
		local at = runeAt + UDim2.fromScale(math.cos(angle) * rim / ASPECT, math.sin(angle) * rim * 0.8)
		local delay = BOLT_FROM + (BOLT_TO - BOLT_FROM) * (k - 1) / (BOLTS - 1)
		FX.pop(sky, "Crackle", bolt, at, delay, {
			from = 0.8,
			to = 1.1,
			time = 0.22,
			zIndex = 4,
			rotation = math.deg(angle) + random:NextNumber(-30, 30),
		})
	end

	-- The meteor: the core at its head and the tail streaming back, falling from the circle's middle.
	local dx = (impact.X.Scale - runeAt.X.Scale) * ASPECT
	local dy = impact.Y.Scale - runeAt.Y.Scale
	local distance = math.max(math.sqrt(dx * dx + dy * dy), 0.001)
	local angle = FX.angle(front, runeAt, impact)
	local fall = LANDED - EMERGE
	FX.after(front, EMERGE, function()
		local falling = Instance.new("Frame")
		falling.Name = "Meteor"
		falling.BackgroundTransparency = 1
		falling.Size = UDim2.fromScale(1, 1)
		falling.ZIndex = 4
		falling.Parent = front
		local meteor = pieces.meteor
		if meteor then
			local back = meteor.size.X.Scale * ASPECT * 0.3
			local tail = FX.image("Tail", meteor, 4, falling)
			tail.Position = runeAt - UDim2.fromScale(dx / distance * back / ASPECT, dy / distance * back)
			tail.Rotation = angle
			FX.grow(tail, 0.4, 1, fall)
		end
		local core = pieces.core
		if core then
			local head = FX.image("Core", core, 5, falling)
			head.Position = runeAt
			FX.grow(head, 0.3, 1, fall)
			FX.tween(head, fall, { Rotation = 240 }, Enum.EasingStyle.Linear)
		end
		FX.tween(
			falling,
			fall,
			{ Position = UDim2.fromScale(impact.X.Scale - runeAt.X.Scale, impact.Y.Scale - runeAt.Y.Scale) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		SceneClock.delay(fall, falling.Destroy, falling)
	end)
	FX.pop(front, "Burst", pieces.burst, runeAt, EMERGE, { from = 0.5, to = 1.5, time = 0.35, zIndex = 5 })
	-- The mark on the ground where it will land, glowing brighter as it comes down.
	local glow = pieces.ground
	if glow then
		FX.after(sky, EMERGE, function()
			local mark = FX.image("Mark", glow, 5, sky)
			mark.Position = impact
			mark.ImageTransparency = 0.6
			FX.grow(mark, 0.3, 1.2, fall)
			FX.tween(mark, fall, { ImageTransparency = 0.1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			SceneClock.delay(fall, mark.Destroy, mark)
		end)
	end
	-- Sparks left along its path.
	for spark = 1, 8 do
		local share = spark / 9
		local spot = FX.lerp(runeAt, impact, share)
			+ UDim2.fromScale(random:NextNumber(-0.015, 0.015), random:NextNumber(-0.03, 0.03))
		FX.pop(
			front,
			"Trail",
			if spark % 2 == 0 then pieces.star else pieces.sparkle,
			spot,
			EMERGE + fall * math.sqrt(share),
			{
				from = 0.8,
				to = 0.2,
				time = 0.35,
				zIndex = 3,
			}
		)
	end

	-- It lands: the crown of fire, the ring of runes sweeping out over the ground, rock flying.
	FX.after(front, LANDED, function()
		scene.impact(impact - UDim2.fromScale(0, height * 0.7))
		for chunk = 1, CHUNKS do
			local side = if chunk % 2 == 0 then 1 else -1
			local away = UDim2.fromScale(side * random:NextNumber(0.06, 0.26), random:NextNumber(-0.01, 0.03))
			FX.arc(
				front,
				"Chunk",
				if chunk % 3 == 0 then pieces.chunk2 else pieces.chunk,
				impact - UDim2.fromScale(0, 0.02),
				impact + away,
				random:NextNumber(0.12, 0.26),
				random:NextNumber(0.45, 0.7),
				chunk * 0.015,
				random:NextNumber(-360, 360)
			)
		end
	end)
	FX.rise(front, "Crown", pieces.crown, impact + UDim2.fromScale(0, height * 0.12), LANDED, {
		rise = 0.2,
		hold = 0.35,
		sink = 0.3,
	}, 3)
	FX.pop(front, "Nova", pieces.nova, impact - UDim2.fromScale(0, height * 0.6), LANDED, {
		from = 0.5,
		to = 1.3,
		time = 0.4,
		zIndex = 5,
	})
	local quake = pieces.quake
	if quake then
		FX.after(sky, LANDED, function()
			local ring = FX.image("Quake", quake, 6, sky)
			ring.Position = impact
			FX.grow(ring, 0.15, 1.35, 0.55, Enum.EasingStyle.Quad)
			FX.fade(ring, 0.35, 0.3)
		end)
	end
	FX.pop(sky, "FireRing", pieces.fireRing, impact - UDim2.fromScale(0, height * 0.2), LANDED + 0.03, {
		from = 0.3,
		to = 1.1,
		time = 0.7,
		zIndex = 6,
	})

	-- The blast reaches each enemy: a pillar of green fire erupts under it.
	local pillars = { pieces.pillarA, pieces.pillarB, pieces.pillarC }
	for index, spot in scene.targets do
		local at = math.min(LANDED + math.abs(spot.feet.X.Scale - impact.X.Scale) / BLAST_SPEED, LAST_HIT)
		local function erupt(feet: UDim2, center: UDim2, delay: number)
			FX.rise(
				front,
				"Pillar",
				pillars[(index - 1) % #pillars + 1],
				feet + UDim2.fromScale(0, spot.height * 0.08),
				delay,
				{
					rise = 0.12,
					hold = 0.25,
					sink = 0.25,
				},
				4
			)
			FX.pop(front, "Splash", pieces.splash, feet, delay, {
				from = 0.4,
				to = 1.3,
				time = 0.45,
				anchor = Vector2.new(0.5, 1),
				zIndex = 5,
			})
			FX.pop(front, "Star", pieces.star, center, delay + 0.03, { from = 0.5, to = 1.4, time = 0.3, zIndex = 5 })
		end
		local root = spot.root
		if boss and root then
			FX.after(front, at, function()
				local feet = if root.Parent then root.Position else spot.feet
				erupt(feet, feet - UDim2.fromScale(0, spot.height / 2), 0)
			end)
		else
			erupt(spot.feet, spot.center, at)
		end
		FX.after(front, at, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end

	-- Embers drift down over the battlefield as the circle closes.
	local ember = pieces.ember
	if ember then
		for _ = 1, EMBERS do
			local x = random:NextNumber(0.1, 1)
			local delay = LANDED + 0.3 + random:NextNumber(0, 0.9)
			FX.after(front, delay, function()
				local mote = FX.image("Ember", ember, 3, front)
				mote.Position = UDim2.fromScale(x, random:NextNumber(0.15, 0.4))
				FX.tween(mote, 0.9, {
					Position = UDim2.fromScale(x + random:NextNumber(-0.03, 0.03), random:NextNumber(0.6, 0.85)),
					Rotation = random:NextNumber(-180, 180),
				}, Enum.EasingStyle.Sine)
				FX.fade(mote, 0.4, 0.5)
			end)
		end
	end
	FX.after(front, LAST_HIT + 0.05, function()
		FX.landAll(scene)
	end)
end

return EmeraldHex
