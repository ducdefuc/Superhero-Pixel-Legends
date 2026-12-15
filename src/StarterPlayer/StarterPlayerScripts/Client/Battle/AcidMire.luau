--!strict
-- Drakescale's Acid Mire (AT1, ascended Reptile; docs/ASCENSION.md): his claws rake the ground (the
-- green slashes) and acid floods out under the whole enemy line, a pool of green fire that stays
-- while it lasts (Ultimate.pool), big acid flames flaring up in its middle. An acid burst bubbles up
-- under each enemy as its hit lands, and again on each of the pool's ticks (`tick`, from the
-- server's PoolTick), the enemies that walked in too. His Regen shows after it (its status icon).
-- Pieces: rake, fire, pool, pool2, burst.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local RAKE = 0.05
local FLOOD = 0.25
-- The pool's pieces appear one after another from the front, this far apart.
local FLOOD_GAP = 0.04
local BURST = 0.35
-- How long the pool stays (the ultimate's 4 s), and its fade.
local POOL_TIME = 4
local DRY_TIME = 0.4
local POOL_SEE = 0.15

local AcidMire = {}

-- One of the pool's ticks: an acid burst under each enemy it burns.
function AcidMire.tick(layer: Frame, pieces: { [string]: Piece }, spots: { Spot })
	local holder = FighterScene.holder(layer, "AcidMireTick", 1)
	for index, spot in spots do
		FighterScene.pop(holder, "Burst", pieces.burst, spot.feet, (index - 1) * 0.03, {
			anchor = Vector2.new(0.5, 1),
			from = 0.4,
			to = 0.85,
			time = 0.5,
			zIndex = 4,
		})
	end
end

function AcidMire.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "AcidMire", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "AcidMireGround", FLOOD + POOL_TIME + DRY_TIME + 0.2)
	scene.holdPose(1)

	FighterScene.pop(
		holder,
		"Rake",
		pieces.rake,
		scene.onHero(Vector2.new(0.55, 0.45)),
		RAKE,
		{ from = 0.5, to = 1.1, time = 0.4, zIndex = 5 }
	)

	-- The pool, under the whole line: its pieces side by side from the front enemy's place.
	local left = scene.enemyFront - 0.02
	local right = left
	local level = scene.hero.feet.Y.Scale
	for _, spot in scene.targets do
		right = math.max(right, spot.feet.X.Scale + spot.width * 0.6)
		level = spot.feet.Y.Scale
	end
	for _, spot in scene.screenEnemies or {} do
		right = math.max(right, spot.feet.X.Scale + spot.width * 0.6)
	end
	right = math.min(math.max(right, left + 0.2), 1)
	local strips = { pieces.pool, pieces.pool2 }
	local first = pieces.pool or pieces.pool2
	if first then
		local width = first.size.X.Scale * 0.85
		local count = math.max(1, math.ceil((right - left) / width))
		for step = 1, count do
			local piece = strips[(step - 1) % #strips + 1] or first
			local at = FLOOD + (step - 1) * FLOOD_GAP
			FighterScene.after(ground, at, function()
				local strip = FighterScene.image("Pool", piece, 1, ground)
				strip.AnchorPoint = Vector2.new(0.5, 0.75)
				strip.Position = UDim2.fromScale(left + width * (step - 0.5), level)
				strip.ImageTransparency = POOL_SEE
				FighterScene.grow(strip, 0.2, 1, 0.15)
				local last = FLOOD + POOL_TIME - at
				FighterScene.tweenLater(last, strip, DRY_TIME, { ImageTransparency = 1 })
			end)
		end
	end
	FighterScene.pop(holder, "Fire", pieces.fire, UDim2.fromScale((left + right) / 2, level), FLOOD + 0.05, {
		anchor = Vector2.new(0.5, 1),
		from = 0.3,
		to = 1,
		time = 0.9,
		zIndex = 3,
	})

	-- The cast's hits: an acid burst under each enemy.
	for index, spot in scene.targets do
		local at = BURST + (index - 1) * 0.05
		FighterScene.pop(holder, "Burst", pieces.burst, spot.feet, at, {
			anchor = Vector2.new(0.5, 1),
			from = 0.4,
			to = 1,
			time = 0.5,
			zIndex = 4,
		})
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if index == 1 then
				scene.impact(spot.center)
			end
		end)
	end
end

return AcidMire
