--!strict
-- Electric's Chain Lightning (designed by Claude, R3, 2026-12-13): he throws his arms out (his
-- ultimate pose) and the charge builds: a ring of lightning crackles around him and sparks stream
-- into his chest. Then a bolt leaps from his hand into the first enemy (it's stunned: a ring of
-- lightning closes on it), and from there the bolt jumps from enemy to enemy along the line and back,
-- each jump flickering between bolt shapes, each enemy it reaches lighting up in a burst (its hit).
-- The last jump comes down as a bolt from the sky onto its enemy, with a blast at its feet.
-- Pieces: ring, spark, core, bolt, arc, burst, strike, ground.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- On his ultimate pose (his widths across, heights up from his feet): his front hand and the glowing
-- core in his chest.
local HAND = Vector2.new(0.59, 0.7)
local CORE = Vector2.new(0.08, 0.58)
-- The charge: CHARGE_TIME long, SPARKS sparks streaming into his chest.
local CHARGE_TIME = 0.42
local SPARKS = 7
-- The jumps: the first leaves his hand at the end of the charge, the next ones JUMP apart. Each bolt
-- holds BOLT_TIME (flickering every FLICKER) and fades over BOLT_FADE.
local JUMP = 0.11
local BOLT_TIME = 0.2
local BOLT_FADE = 0.12
local FLICKER = 0.04
-- A jump that stays on the same enemy comes down from above it, this far (hero heights).
local ABOVE = 0.9
-- The bolt from the sky on the last enemy: it starts this high above its feet (hero heights).
local SKY = 1.6

local ChainLightning = {}

-- A bolt from `from` to `to`, flickering between the two bolt pieces (and flipping) until it fades.
local function bolt(holder: Frame, pieces: { [string]: Piece }, from: UDim2, to: UDim2, thickness: number)
	local shapes: { Piece } = {}
	for _, name in { "bolt", "arc" } do
		local piece = pieces[name]
		if piece then
			table.insert(shapes, piece)
		end
	end
	if #shapes == 0 then
		return
	end
	local label = FighterScene.stretch(holder, "Bolt", shapes[1], from, to, thickness, 5)
	local angle = label.Rotation
	local flips = math.floor(BOLT_TIME / FLICKER)
	for step = 1, flips do
		SceneClock.delay(step * FLICKER, function()
			if label.Parent then
				local shape = shapes[step % #shapes + 1]
				label.Image = shape.image
				label.Rotation = angle + (if step % 2 == 1 then 180 else 0)
			end
		end)
	end
	FighterScene.fade(label, BOLT_FADE, BOLT_TIME)
	SceneClock.delay(BOLT_TIME + BOLT_FADE, label.Destroy, label)
end

function ChainLightning.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local hits = scene.hits
	local count = #hits
	local hand = scene.onHero(HAND)
	local core = scene.onHero(CORE)
	local fire = CHARGE_TIME
	local lastAt = fire + math.max(0, count - 1) * JUMP
	local holder = FighterScene.holder(scene.effectLayer, "ChainLightning", lastAt + 1)
	local ground = FighterScene.holder(scene.groundLayer, "ChainLightningFloor", lastAt + 1)
	scene.holdPose(lastAt + 0.3)

	-- The charge: a crackling ring around him, sparks streaming into his chest, the core swelling.
	local ring = pieces.ring
	if ring then
		local label = FighterScene.image("Ring", ring, 3, holder)
		label.Position = core
		FighterScene.grow(label, 0.4, 1.1, CHARGE_TIME, Enum.EasingStyle.Quad)
		for step = 1, math.floor(CHARGE_TIME / 0.05) do
			SceneClock.delay(step * 0.05, function()
				if label.Parent then
					label.Rotation = (step * 67) % 360
				end
			end)
		end
		FighterScene.fade(label, 0.12, CHARGE_TIME)
		SceneClock.delay(CHARGE_TIME + 0.12, label.Destroy, label)
	end
	for spark = 1, SPARKS do
		local angle = spark / SPARKS * math.pi * 2
		local from = core + UDim2.fromScale(math.cos(angle) * 0.75 * height / ASPECT, math.sin(angle) * 0.75 * height)
		FighterScene.throw(
			holder,
			"Spark",
			pieces.spark,
			from,
			core,
			0.16,
			(spark - 1) * (CHARGE_TIME - 0.16) / SPARKS,
			function() end
		)
	end
	local glow = pieces.core
	if glow then
		local label = FighterScene.image("Core", glow, 6, holder)
		label.Position = core
		FighterScene.grow(label, 0.3, 1.3, CHARGE_TIME, Enum.EasingStyle.Quad)
		FighterScene.tweenLater(CHARGE_TIME, label, 0.1, { Position = hand })
		FighterScene.fade(label, 0.12, CHARGE_TIME + 0.05)
		SceneClock.delay(CHARGE_TIME + 0.2, label.Destroy, label)
	end

	-- The jumps, in the order the battle dealt the hits.
	local previous = hand
	for index, hit in hits do
		local target = hit.spot.center
		local from = previous
		if index > 1 and from == target then
			from = target - UDim2.fromScale(0, ABOVE * height)
		end
		previous = target
		local at = fire + (index - 1) * JUMP
		local isLast = index == count
		FighterScene.after(holder, at, function()
			if isLast and count > 1 then
				-- The last jump comes down from the sky.
				-- The strike is drawn standing up: stand it on the enemy's feet, SKY tall.
				local strike = pieces.strike
				if strike then
					local grow = SKY * height / strike.size.Y.Scale
					local label = FighterScene.image("Strike", strike, 6, holder)
					label.AnchorPoint = Vector2.new(0.5, 1)
					label.Position = hit.spot.feet
					label.Size = UDim2.fromScale(strike.size.X.Scale * grow, SKY * height)
					FighterScene.fade(label, 0.18, 0.12)
					SceneClock.delay(0.3, label.Destroy, label)
				end
				bolt(holder, pieces, from, target, 1.2)
			else
				bolt(holder, pieces, from, target, if index == 1 then 1.1 else 1.4)
			end
			hit.land()
			if isLast then
				scene.impact(target)
			end
		end)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			target,
			at,
			{ from = 0.4, to = if isLast then 1.4 else 1, time = 0.26, zIndex = 6 }
		)
		-- The first enemy is stunned: a ring of lightning closes on it.
		if index == 1 and ring then
			FighterScene.after(holder, at, function()
				local label = FighterScene.image("StunRing", ring, 6, holder)
				label.Position = target
				label.Size = UDim2.fromScale(ring.size.X.Scale * 0.7, ring.size.Y.Scale * 0.7)
				FighterScene.grow(label, 1.4, 0.8, 0.25, Enum.EasingStyle.Quad)
				FighterScene.fade(label, 0.2, 0.3)
				SceneClock.delay(0.5, label.Destroy, label)
			end)
		end
		if isLast then
			FighterScene.pop(
				ground,
				"Ground",
				pieces.ground,
				hit.spot.feet,
				at,
				{ from = 0.4, to = 1.2, time = 0.4, zIndex = 2, anchor = Vector2.new(0.5, 1) }
			)
		end
	end

	FighterScene.after(holder, lastAt + 0.05, function()
		FighterScene.landAll(scene)
	end)
end

return ChainLightning
