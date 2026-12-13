--!strict
-- Throggy's Thunder Croak (the plan's look, docs/PET_PLAN.md, on Codex's hammer charge from
-- docs/PET_CONCEPTS.md; built by Claude, P3 2026-12-13): the frog crouches, then jumps hammer-high
-- and the hammer crackles with charge. It croaks the charge up into the sky in a white-blue flash,
-- and lightning comes down on every enemy on the screen, nearest first, each bolt bursting at its
-- feet (the hits). Then the charge runs back to the team: a cyan ring under each hero, a star over
-- its head and a speed streak behind it (Haste, the game's marker shows it). Pieces: hammer, flash,
-- bolt, strike, oval, star, streak.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step

local CROUCH_TIME = 0.28
-- The jump: up from CROUCH_TIME, landing at LAND_AT.
local JUMP_HEIGHT = 0.35
local LAND_AT = 1.3
-- The hammer charges from CHARGE_AT; the croak sends the flash up at CROAK_AT.
local CHARGE_AT = 0.3
local CROAK_AT = 0.52
-- The bolts land from BOLT_FIRST (the nearest enemy) to BOLT_LAST.
local BOLT_FIRST = 0.62
local BOLT_LAST = 0.95
-- The team's Haste, nearest hero first.
local HASTE_FIRST = 1.05
local HASTE_LAST = 1.25
-- The raised hammer's head, in its widths across and heights up.
local HAMMER = Vector2.new(0.35, 0.95)

local ThunderCroak = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

function ThunderCroak.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ThunderCroak", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "ThunderCroakGround", 2.2)
	local hero = PetScene.HERO_HEIGHT

	-- The crouch, the jump and the landing.
	scene.idlePose(1, CROUCH_TIME)
	task.delay(CROUCH_TIME, function()
		scene.act(LAND_AT - CROUCH_TIME)
		scene.hop(JUMP_HEIGHT, LAND_AT - CROUCH_TIME)
	end)

	-- The hammer charges, and the croak sends the charge up.
	PetScene.popOn(holder, "Hammer", pieces.hammer, function()
		return scene.onPet(HAMMER)
	end, CHARGE_AT, { from = 0.4, to = 1.15, time = CROAK_AT - CHARGE_AT + 0.25, zIndex = 6 })
	local flash = pieces.flash
	if flash then
		FighterScene.after(holder, CROAK_AT, function()
			local from = scene.onPet(HAMMER)
			local label = FighterScene.image("Flash", flash, 6, holder)
			label.Position = from
			FighterScene.grow(label, 0.4, 1.2, 0.15, Enum.EasingStyle.Back)
			FighterScene.tween(label, 0.3, { Position = from - UDim2.fromScale(0, 0.6 * hero) }, Enum.EasingStyle.Quad)
			FighterScene.fade(label, 0.15, 0.15)
			task.delay(0.3, label.Destroy, label)
		end)
	end

	-- The lightning, on each enemy in turn.
	local strike = stepAt(scene, 1)
	if strike then
		local times = PetScene.byDistance(strike.contacts, scene.home, BOLT_FIRST, BOLT_LAST)
		for index, contact in strike.contacts do
			local spot = contact.spot
			local at = times[index]
			PetScene.popOn(holder, "Bolt", pieces.bolt, function()
				return spot.feet
			end, at - 0.04, { from = 0.7, to = 1, time = 0.3, anchor = Vector2.new(0.5, 1), zIndex = 6 })
			PetScene.popOn(ground, "Strike", pieces.strike, function()
				return spot.feet
			end, at, { from = 0.4, to = 1.1, time = 0.4, anchor = Vector2.new(0.5, 0.9), zIndex = 2 })
			task.delay(at, function()
				contact.land()
				if index == 1 then
					scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
				end
			end)
		end
	end

	-- The charge runs back to the team: Haste.
	local haste = stepAt(scene, 2)
	if haste then
		local times = PetScene.byDistance(haste.contacts, scene.home, HASTE_FIRST, HASTE_LAST)
		for index, contact in haste.contacts do
			local spot = contact.spot
			local at = times[index]
			PetScene.popOn(ground, "Oval", pieces.oval, function()
				return spot.feet
			end, at, { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
			PetScene.popOn(holder, "Star", pieces.star, function()
				return FighterScene.on(spot, Vector2.new(0.1, 1.05))
			end, at, { from = 0.3, to = 1.2, time = 0.35, zIndex = 5 })
			PetScene.popOn(holder, "Streak", pieces.streak, function()
				return FighterScene.on(spot, Vector2.new(-0.55, 0.45))
			end, at + 0.04, { from = 0.5, to = 1, time = 0.35, zIndex = 4 })
			task.delay(at, contact.land)
		end
	end
end

return ThunderCroak
