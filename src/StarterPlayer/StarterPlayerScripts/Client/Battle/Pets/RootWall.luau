--!strict
-- Baby Trunk's Root Wall (Claude's look, the plan's "New" look, docs/PET_PLAN.md; built P2
-- 2026-12-13): the little tree lifts a foot and stamps it down in a fan of roots and a puff of dirt.
-- The roots run under the field: they burst up under each enemy in reach, nearest first, and an
-- arched root wraps its legs while the hold lasts (1 s). Then it swings its branch arms and green
-- leaves float back to every hero, glowing as they settle and a green ring opening under each
-- (Regen, the game's marker shows it). Pieces: roots, rootFan, wrap, leaves, leaf, glow, ring,
-- dirt.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step

local LIFT_TIME = 0.3
-- The roots burst up from ROOTS_FIRST to ROOTS_LAST and hold HOLD seconds (the stun) before
-- sinking.
local ROOTS_FIRST = 0.45
local ROOTS_LAST = 0.72
local HOLD = 0.9
-- The leaves leave its arms at LEAVES_AT and reach the heroes from LEAF_FIRST to LEAF_LAST.
local LEAVES_AT = 0.75
local LEAF_FIRST = 1.05
local LEAF_LAST = 1.3

local RootWall = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

function RootWall.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RootWall", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "RootWallGround", 2.6)

	-- The stamp.
	scene.idlePose(2, LIFT_TIME)
	scene.hop(0.08, LIFT_TIME)
	task.delay(LIFT_TIME, function()
		scene.act(LEAVES_AT + 0.6 - LIFT_TIME)
	end)
	FighterScene.pop(
		ground,
		"RootFan",
		pieces.rootFan,
		scene.home + UDim2.fromScale(scene.pet.width * 0.15, 0),
		LIFT_TIME,
		{ from = 0.4, to = 1.1, time = 0.8, anchor = Vector2.new(0.5, 0.8), zIndex = 1 }
	)
	FighterScene.pop(
		ground,
		"Dirt",
		pieces.dirt,
		scene.home + UDim2.fromScale(scene.pet.width * 0.2, 0),
		LIFT_TIME,
		{ from = 0.5, to = 1, time = 0.45, anchor = Vector2.new(0.5, 1), zIndex = 2 }
	)

	-- The roots under each enemy in reach.
	local hold = stepAt(scene, 1)
	if hold then
		local times = PetScene.byDistance(hold.contacts, scene.home, ROOTS_FIRST, ROOTS_LAST)
		for index, contact in hold.contacts do
			local spot = contact.spot
			local at = times[index]
			-- In front of the enemy (the effect layer), a little to its left, so it shows over its legs.
			FighterScene.after(holder, at, function()
				FighterScene.rise(holder, "Roots", pieces.roots, spot.feet - UDim2.fromScale(spot.width * 0.2, 0), 0, {
					rise = 0.12,
					hold = HOLD,
					sink = 0.2,
				}, 3)
			end)
			PetScene.popOn(ground, "Dirt", pieces.dirt, function()
				return spot.feet
			end, at, { from = 0.4, to = 0.9, time = 0.4, anchor = Vector2.new(0.5, 1), zIndex = 2 })
			PetScene.popOn(holder, "Wrap", pieces.wrap, function()
				return FighterScene.on(spot, Vector2.new(0, 0.05))
			end, at + 0.08, { from = 0.3, to = 1, time = HOLD + 0.1, anchor = Vector2.new(0.5, 1), zIndex = 6 })
			task.delay(at + 0.08, function()
				contact.land()
				if index == 1 then
					scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
				end
			end)
		end
	end

	-- Leaves float back to every hero.
	local regen = stepAt(scene, 2)
	if regen then
		local times = PetScene.byDistance(regen.contacts, scene.home, LEAF_FIRST, LEAF_LAST)
		for index, contact in regen.contacts do
			local spot = contact.spot
			local at = times[index]
			local fly = at - LEAVES_AT
			FighterScene.after(holder, LEAVES_AT, function()
				PetScene.arc(holder, "Leaves", pieces.leaves, scene.onPet(Vector2.new(0.3, 0.55)), function()
					return FighterScene.on(spot, Vector2.new(0, 0.65))
				end, 0.15, fly, 0, -40)
				PetScene.arc(holder, "Leaf", pieces.leaf, scene.onPet(Vector2.new(0.2, 0.7)), function()
					return FighterScene.on(spot, Vector2.new(0.2, 0.85))
				end, 0.22, fly + 0.05, 0.04, 200)
			end)
			PetScene.popOn(holder, "Glow", pieces.glow, function()
				return FighterScene.on(spot, Vector2.new(0, 0.6))
			end, at, { from = 0.3, to = 1.2, time = 0.45, zIndex = 5 })
			PetScene.popOn(ground, "Ring", pieces.ring, function()
				return spot.feet
			end, at, { from = 0.4, to = 1.1, time = 0.6, zIndex = 1 })
			task.delay(at, contact.land)
		end
	end
end

return RootWall
