--!strict
-- Worldroot Guardian's Worldroot Cocoon (AT1, ascended Trunk; docs/ASCENSION.md): he plants his
-- hands (the ultimate pose) and the glowing worldroot tree rises out of the ground behind the team.
-- Its branches curl round every hero, a cocoon of bark on each (their Shields go up), while a root
-- cage closes on the front enemy (held for the ultimate's seconds) and thorn vines lash each enemy as
-- its hit lands, sprouts bursting up at their feet. Pieces: tree, wrap, cage, vine, vine2, sprout.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local TREE = 0.05
local WRAP = 0.4
local WRAP_GAP = 0.06
local CAGE = 0.3
-- The cage holds the front enemy this long (the ultimate's 1.5 s hold), then fades.
local CAGE_HOLD = 1.5
local LASH = 0.35
local LASH_GAP = 0.05
-- The tree stands this far behind the team (up the screen, in their heights) and this big, so the
-- heroes stay in front of it and can be seen.
local TREE_BACK = 0.18
local TREE_SCALE = 0.8

local WorldrootCocoon = {}

function WorldrootCocoon.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WorldrootCocoon", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "WorldrootCocoonGround", 2.8)
	local home = scene.home()
	scene.holdPose(1.4)

	-- The tree rises behind the team (under the fighters, so behind them).
	local team: { Spot } = { scene.hero }
	for _, spot in scene.allies do
		table.insert(team, spot)
	end
	local middle = FighterScene.middle(team)
	FighterScene.rise(
		ground,
		"Tree",
		pieces.tree,
		UDim2.fromScale(middle.X.Scale, home.Y.Scale - scene.hero.height * TREE_BACK),
		TREE,
		{ rise = 0.4, hold = 0.9, sink = 0.3 },
		1,
		TREE_SCALE
	)

	-- Its branches wrap each hero.
	for index, spot in team do
		FighterScene.pop(holder, "Wrap", pieces.wrap, spot.feet, WRAP + (index - 1) * WRAP_GAP, {
			anchor = Vector2.new(0.5, 1),
			from = 0.3,
			to = 1,
			time = 0.75,
			zIndex = 5,
		})
	end
	FighterScene.after(holder, WRAP + 0.05, scene.heal)

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)

	-- The root cage on the front enemy, for its hold.
	local cage = pieces.cage
	local front = if #order > 0 then scene.targets[order[1]] else nil
	if cage and front then
		FighterScene.after(holder, CAGE, function()
			local art = FighterScene.image("Cage", cage, 6, holder)
			art.AnchorPoint = Vector2.new(0.5, 1)
			art.Position = front.feet
			FighterScene.grow(art, 0.3, 1, 0.15, Enum.EasingStyle.Back)
			FighterScene.fade(art, 0.3, CAGE_HOLD)
			SceneClock.delay(CAGE_HOLD + 0.35, art.Destroy, art)
		end)
	end

	-- Thorn vines lash each enemy, sprouts at their feet.
	for number, index in order do
		local spot = scene.targets[index]
		local at = LASH + (number - 1) * LASH_GAP
		FighterScene.pop(
			holder,
			"Vine",
			if number % 2 == 0 then pieces.vine2 else pieces.vine,
			spot.center,
			at,
			{ from = 0.4, to = 1, time = 0.4, zIndex = 4, rotation = if number % 2 == 0 then -20 else 15 }
		)
		FighterScene.pop(holder, "Sprout", pieces.sprout, spot.feet, at, {
			anchor = Vector2.new(0.5, 1),
			from = 0.2,
			to = 1,
			time = 0.6,
			zIndex = 3,
		})
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if number == 1 then
				scene.impact(spot.center)
			end
		end)
	end
end

return WorldrootCocoon
