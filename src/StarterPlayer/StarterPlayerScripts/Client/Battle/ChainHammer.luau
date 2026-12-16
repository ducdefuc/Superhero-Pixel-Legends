--!strict
-- Cull Obsi's Chain Hammer (T2, 2026-12-12): he raises his hammer (his ultimate pose) and swings it
-- out on its chain. It spins along the line over the enemies to the back one, a grey slash and a
-- spark on each it passes (their armor cracks: Armor break), then whips up and crashes down on the
-- front enemy: a burst of fire where it buries itself, a ring of fire and rocks erupting from the
-- ground, a crack and dust (the impact; the front one is the one stunned). He stays in his place.
-- Pieces: hammer, drop, slam, slash, spark, ring, erupt, crack, dust, rock.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local RAISE_TIME = 0.35
-- How fast the hammer flies out along the line (canvas widths a second), and the least time it takes.
local SWING_SPEED = 0.8
local MIN_SWING = 0.5
-- How many turns it spins on the way out.
local TURNS = 1.5
-- It flies at this height on the enemies (their heights).
local SWING_LEVEL = 0.55
-- From the back enemy it whips back up and down onto the front one.
local DROP_TIME = 0.35
local DROP_LIFT = 0.35
-- Where the hammer leaves his hand (ultimate pose: raised over his head), his heights from his feet.
local HAND = Vector2.new(0.15, 1.05)
-- The rocks: how far they fly (canvas widths), how high (canvas heights) and how long.
local ROCK_THROWS = { { -0.06, 0.14, 0.5 }, { 0.05, 0.18, 0.55 }, { 0.09, 0.11, 0.45 } }

local ChainHammer = {}

function ChainHammer.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ChainHammer", 3.2)
	local ground = FighterScene.holder(scene.groundLayer, "ChainHammerGround", 3.2)
	local home = scene.home()
	local height = scene.hero.height
	if #scene.targets == 0 then
		return
	end

	-- Front to back. The front one takes the crash (the first hit, the stun).
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local frontIndex = order[1]
	local front: Spot = scene.targets[frontIndex]
	local back: Spot = scene.targets[order[#order]]
	local hand = FighterScene.fromFeet(home, height, HAND)
	local far = UDim2.fromScale(back.feet.X.Scale + back.width * 0.3, back.feet.Y.Scale - back.height * SWING_LEVEL)
	local distance = math.max(far.X.Scale - hand.X.Scale, 0.01)
	local swing = math.max(MIN_SWING, distance / SWING_SPEED)

	scene.holdPose(RAISE_TIME + swing + DROP_TIME + 0.2)

	-- The hammer spins out along the line.
	local hammer = pieces.hammer
	if hammer then
		FighterScene.after(holder, RAISE_TIME, function()
			local label = FighterScene.image("Hammer", hammer, 5, holder)
			label.Position = hand
			FighterScene.tween(label, swing, { Position = far }, Enum.EasingStyle.Linear)
			FighterScene.tween(label, swing, { Rotation = 360 * TURNS }, Enum.EasingStyle.Linear)
			SceneClock.delay(swing, label.Destroy, label)
		end)
	end

	-- A slash and a spark on each enemy it passes; the ones behind the front are hit then.
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local share = math.clamp((spot.center.X.Scale - hand.X.Scale) / distance, 0, 1)
		local at = RAISE_TIME + swing * share
		FighterScene.pop(holder, "Slash", pieces.slash, spot.center, at, { from = 0.5, to = 1, time = 0.3, zIndex = 6 })
		FighterScene.pop(holder, "Spark", pieces.spark, spot.center, at + 0.02, {
			from = 0.3,
			to = 1,
			time = 0.3,
			zIndex = 7,
		})
		if number > 1 then
			FighterScene.after(holder, at, function()
				for _, hit in FighterScene.hitsOn(scene, index) do
					hit.land()
				end
			end)
		end
	end

	-- It whips up from the back and crashes down on the front one.
	local fly = RAISE_TIME + swing
	local crash = fly + DROP_TIME
	FighterScene.arc(
		holder,
		"Drop",
		pieces.drop,
		far,
		front.feet - UDim2.fromScale(0, front.height * 0.4),
		DROP_LIFT,
		DROP_TIME,
		fly,
		-160
	)
	FighterScene.pop(holder, "Slam", pieces.slam, front.feet, crash, {
		anchor = Vector2.new(0.5, 1),
		from = 0.5,
		to = 1.05,
		time = 0.7,
		zIndex = 6,
	})
	FighterScene.after(holder, crash, function()
		for _, hit in FighterScene.hitsOn(scene, frontIndex) do
			hit.land()
		end
		scene.impact(front.center)
	end)
	FighterScene.pop(ground, "Crack", pieces.crack, front.feet, crash, { from = 0.6, to = 1, time = 0.9 })
	FighterScene.pop(ground, "Ring", pieces.ring, front.feet, crash + 0.03, { from = 0.3, to = 1.1, time = 0.55 })
	FighterScene.pop(holder, "Erupt", pieces.erupt, front.feet, crash + 0.06, {
		anchor = Vector2.new(0.5, 1),
		from = 0.4,
		to = 1,
		time = 0.6,
		zIndex = 4,
	})
	for _, throw in ROCK_THROWS do
		local from = front.feet - UDim2.fromScale(0, height * 0.2)
		local to = UDim2.fromScale(front.feet.X.Scale + throw[1], front.feet.Y.Scale)
		FighterScene.arc(holder, "Rock", pieces.rock, from, to, throw[2], throw[3], crash + 0.03, 240)
	end
	FighterScene.pop(ground, "Dust", pieces.dust, front.feet, crash + 0.1, {
		anchor = Vector2.new(0.5, 1),
		from = 0.6,
		to = 1.1,
		time = 0.8,
	})
end

return ChainHammer
