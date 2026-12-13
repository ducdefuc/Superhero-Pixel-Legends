--!strict
-- Grand Protector's Breakwater (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P4 2026-12-13):
-- the water dragon coils up and a blue spiral gathers at its muzzle. It blows the tide out over the
-- team: a cresting wave rises under each hero, nearest first, and folds into a see-through water dome
-- over it (the strong Guard, the game's marker shows it). Three seconds later (the skill's second
-- step, shown on its own) the domes sink into ripples and splashes as the Guard steps down to the
-- weaker one. Pieces: spiral, waves, dome, ripple, splash, drop.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local POSE_TIME = 1.5
-- The tide reaches the heroes from WAVE_FIRST to WAVE_LAST; each wave folds into its dome FOLD
-- seconds after it rises.
local WAVE_FIRST = 0.38
local WAVE_LAST = 0.6
local FOLD = 0.3
-- The domes hold until the second step comes, DOMES_END seconds after the skill.
local DOMES_END = 3
-- The dome is drawn at this share of its cut size, about a hero across.
local DOME_SCALE = 0.68
-- The step-down: the domes sink from SINK_FIRST to SINK_LAST, nearest hero first.
local SINK_FIRST = 0.05
local SINK_LAST = 0.25

local Breakwater = {}

function Breakwater.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Breakwater", DOMES_END + 0.4)
	local ground = FighterScene.holder(scene.groundLayer, "BreakwaterGround", DOMES_END + 0.4)

	-- It coils, and the spiral gathers at its muzzle.
	scene.act(POSE_TIME)
	PetScene.popOn(holder, "Spiral", pieces.spiral, function()
		return scene.onPet(Vector2.new(0.48, 0.65))
	end, 0.05, { from = 0.3, to = 1.1, time = WAVE_FIRST + 0.05, zIndex = 6 })

	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	local dome = PetScene.scaled(pieces.dome, DOME_SCALE)
	local times = PetScene.byDistance(step.contacts, scene.home, WAVE_FIRST, WAVE_LAST)
	for index, contact in step.contacts do
		local spot = contact.spot
		local at = times[index]
		local fold = at + FOLD
		-- The wave rises under the hero.
		PetScene.popOn(ground, "Waves", pieces.waves, function()
			return spot.feet
		end, at, { from = 0.3, to = 1, time = FOLD + 0.15, anchor = Vector2.new(0.5, 0.85), zIndex = 3 })
		-- It folds into the dome, which holds until the Guard steps down.
		if dome then
			FighterScene.after(holder, fold, function()
				local label = FighterScene.image("Dome", dome, 4, holder)
				label.AnchorPoint = Vector2.new(0.5, 0.92)
				label.ImageTransparency = 0.4
				FighterScene.grow(label, 0.4, 1, 0.2, Enum.EasingStyle.Back)
				local time = DOMES_END - fold
				FighterScene.tweenLater(time - 0.3, label, 0.3, { ImageTransparency = 1 })
				PetScene.every(label, time, function()
					label.Position = spot.feet
				end)
				task.delay(time, label.Destroy, label)
			end)
		end
		PetScene.popOn(ground, "Ripple", pieces.ripple, function()
			return spot.feet
		end, fold, { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
		task.delay(fold, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
			end
		end)
	end
end

-- The second step, three seconds later: the domes sink into ripples as the Guard steps down.
function Breakwater.step(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BreakwaterStep", 1.2)
	local ground = FighterScene.holder(scene.groundLayer, "BreakwaterStepGround", 1.2)
	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	local times = PetScene.byDistance(step.contacts, scene.home, SINK_FIRST, SINK_LAST)
	for index, contact in step.contacts do
		local spot = contact.spot
		local at = times[index]
		PetScene.popOn(ground, "Ripple", pieces.ripple, function()
			return spot.feet
		end, at, { from = 0.6, to = 1.3, time = 0.7, zIndex = 1 })
		PetScene.popOn(holder, "Splash", pieces.splash, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.45, anchor = Vector2.new(0.5, 0.9), zIndex = 4 })
		PetScene.popOn(holder, "Drop", pieces.drop, function()
			return FighterScene.on(spot, Vector2.new(0.25, 0.8))
		end, at + 0.05, { from = 0.4, to = 1, time = 0.4, zIndex = 5 })
		task.delay(at, contact.land)
	end
end

return Breakwater
