--!strict
-- Apex Warchief's Roar of the Jabari (AT1, ascended Mpaku; docs/ASCENSION.md): his club swings
-- down (a golden swing) and a rock ridge bursts up under each enemy at the front, the slam's burst at
-- its feet as its hit lands. Then the great ape spirit rises out of the ground behind him, as tall as
-- two of him, and roars: a golden ring rolls from its mouth over the whole enemy line (their Weaken
-- and Seal show as status icons). He stays in his place. Pieces: ridge, slam, spirit, ring, swing,
-- rock.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local SWING = 0.05
local SLAM = 0.22
local SPIRIT = 0.45
local ROAR = 0.85
local ROAR_TIME = 0.45
-- The spirit rises this far behind him (his widths), its mouth this high (his heights).
local SPIRIT_BACK = 0.45
local MOUTH = 1.35

local RoarOfTheJabari = {}

function RoarOfTheJabari.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RoarOfTheJabari", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "RoarOfTheJabariGround", 2.8)
	local home = scene.home()
	local height = scene.hero.height
	scene.holdPose(ROAR + ROAR_TIME)

	-- The club comes down.
	FighterScene.pop(
		holder,
		"Swing",
		pieces.swing,
		scene.onHero(Vector2.new(0.45, 0.55)),
		SWING,
		{ from = 0.5, to = 1, time = 0.3, zIndex = 5 }
	)

	-- A rock ridge bursts up under each enemy at the front, the slam's burst at its feet.
	for index, spot in scene.targets do
		local at = SLAM + (index - 1) * 0.03
		FighterScene.rise(holder, "Ridge", pieces.ridge, spot.feet, at, { rise = 0.1, hold = 0.55, sink = 0.25 }, 3)
		FighterScene.pop(holder, "Slam", pieces.slam, spot.feet, at, {
			anchor = Vector2.new(0.5, 1),
			from = 0.4,
			to = 1,
			time = 0.45,
			zIndex = 4,
		})
		for side = -1, 1, 2 do
			local from = FighterScene.fromFeet(spot.feet, height, Vector2.new(0, 0.25))
			local to = UDim2.fromScale(spot.feet.X.Scale + side * 0.05, spot.feet.Y.Scale)
			FighterScene.arc(holder, "Rock", pieces.rock, from, to, height * 0.4, 0.45, at, 200 * side)
		end
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if index == 1 then
				scene.impact(spot.center)
			end
		end)
	end

	-- The great ape spirit rises behind him (under the fighters, so behind him) and roars.
	local spiritFeet = UDim2.fromScale(home.X.Scale - scene.hero.width * SPIRIT_BACK, home.Y.Scale)
	FighterScene.rise(ground, "Spirit", pieces.spirit, spiritFeet, SPIRIT, { rise = 0.35, hold = 0.65, sink = 0.25 }, 1)
	local ring = pieces.ring
	if ring then
		local mouth = FighterScene.fromFeet(spiritFeet, height, Vector2.new(0.2, MOUTH))
		local line = scene.enemyFront
		local level = mouth.Y.Scale
		for _, spot in scene.targets do
			line = math.max(line, spot.feet.X.Scale)
			level = spot.center.Y.Scale
		end
		for _, spot in scene.screenEnemies or {} do
			line = math.max(line, spot.feet.X.Scale)
		end
		local over = UDim2.fromScale((scene.enemyFront + line) / 2, level)
		FighterScene.after(holder, ROAR, function()
			local wave = FighterScene.image("Roar", ring, 3, holder)
			wave.Position = mouth
			local size = ring.size
			wave.Size = UDim2.fromScale(size.X.Scale * 0.3, size.Y.Scale * 0.3)
			FighterScene.tween(wave, ROAR_TIME, {
				Position = over,
				Size = UDim2.fromScale(size.X.Scale * 1.6, size.Y.Scale * 1.6),
			}, Enum.EasingStyle.Quad)
			FighterScene.fade(wave, ROAR_TIME * 0.5, ROAR_TIME * 0.5)
			SceneClock.delay(ROAR_TIME + 0.05, wave.Destroy, wave)
		end)
	end
end

return RoarOfTheJabari
