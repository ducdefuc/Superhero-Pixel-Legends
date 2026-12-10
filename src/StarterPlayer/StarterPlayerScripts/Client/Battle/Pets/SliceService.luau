--!strict
-- Pizza Dog's Slice Service (designed by Codex, docs/PET_CONCEPTS.md): the dog sits with its slice,
-- then jumps in its action pose; a whole pizza flips from its muzzle and fans into slices that arc
-- to each living hero. Each catch pops a gold sparkle over the hero as its heal and energy show,
-- and a paw print stamps the ground under the dog as it lands. Pieces: wholePizza, sliceA, sliceB,
-- catchSpark, pawStamp.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

-- The tell: it sits with its slice (its second idle pose) this long, then jumps.
local SIT_TIME = 0.28
local JUMP_HEIGHT = 0.22
local LAND_AT = 1.25
-- The pizza flips out of its muzzle, and the slices leave it.
local PIZZA_AT = 0.3
local PIZZA_FLIP_TIME = 0.28
local SLICES_AT = 0.42
-- The catches, nearest hero first.
local FIRST_CATCH = 0.65
local LAST_CATCH = 0.95
-- How high the slices arc (in hero heights) and how far they turn.
local SLICE_ARC = 0.45
local SLICE_SPIN = 300
-- Where a hero catches its slice and where the sparkle pops, on the hero.
local CATCH = Vector2.new(0.1, 0.62)
local SPARKLE = Vector2.new(0.15, 0.95)

local SliceService = {}

function SliceService.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SliceService", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "SliceServiceGround", 2.2)
	local hero = PetScene.HERO_HEIGHT

	-- The tell, then the jump.
	scene.idlePose(2, SIT_TIME)
	FighterScene.after(holder, SIT_TIME, function()
		scene.act(LAND_AT - SIT_TIME + 0.05)
		scene.hop(JUMP_HEIGHT, LAND_AT - SIT_TIME)
	end)

	-- The whole pizza flips out of its muzzle and breaks into slices.
	local muzzle = scene.front
	local pizzaAt = muzzle - UDim2.fromScale(0, 0.12 * hero)
	local wholePizza = pieces.wholePizza
	if wholePizza then
		FighterScene.after(holder, PIZZA_AT, function()
			local label = FighterScene.image("WholePizza", wholePizza, 3, holder)
			label.Position = muzzle
			FighterScene.grow(label, 0.3, 1, PIZZA_FLIP_TIME, Enum.EasingStyle.Back)
			FighterScene.tween(label, PIZZA_FLIP_TIME, { Position = pizzaAt, Rotation = 360 })
			FighterScene.fade(label, 0.1, PIZZA_FLIP_TIME)
		end)
	end

	-- A slice to each living hero; each catch shows its heal and energy.
	local step = PetScene.firstStep(scene)
	if step then
		local catches = PetScene.byDistance(step.contacts, scene.pet.feet, FIRST_CATCH, LAST_CATCH)
		local slices = { pieces.sliceA, pieces.sliceB }
		for index, contact in step.contacts do
			local catchAt = catches[index]
			PetScene.arc(holder, "Slice", slices[(index - 1) % #slices + 1], pizzaAt, function(): UDim2
				return FighterScene.on(contact.spot, CATCH)
			end, SLICE_ARC * hero, catchAt - SLICES_AT, SLICES_AT, SLICE_SPIN)
			task.delay(catchAt, function()
				contact.land()
				if index == 1 then
					scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.3)))
				end
			end)
			PetScene.popOn(holder, "CatchSpark", pieces.catchSpark, function(): UDim2
				return FighterScene.on(contact.spot, SPARKLE)
			end, catchAt, { from = 0.3, to = 1.1, time = 0.5, zIndex = 4 })
		end
	end

	-- It lands on its paw print.
	FighterScene.pop(
		ground,
		"PawStamp",
		pieces.pawStamp,
		scene.pet.feet,
		LAND_AT,
		{ from = 1.5, to = 1, time = 0.7, anchor = Vector2.new(0.5, 0.75) }
	)
end

return SliceService
