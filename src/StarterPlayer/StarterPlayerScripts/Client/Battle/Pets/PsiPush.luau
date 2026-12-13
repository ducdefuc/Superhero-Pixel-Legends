--!strict
-- Cosmoze's Psi-Push (Claude's look, the plan's "New" look, docs/PET_PLAN.md; built P2 2026-12-13):
-- the space dog rises a little in its glowing-eye pose, a violet orb pulsing in front of its helmet.
-- A violet beam shoots up under the back enemy in reach on a violet disk, pebbles drifting up around
-- it while telekinesis holds it (2 s, the game's stun marker shows it). Then a psychic ring ripples
-- out from Cosmoze across the whole screen, and a violet wave and sparkle flash on each enemy as it
-- passes (Weaken, the game's marker shows it). Pieces: orb, lift, beam, ripple, wave, sparkle,
-- pebble.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step

local POSE_TIME = 1.35
local LIFT_AT = 0.35
-- How long the beam holds (the stun's 2 s).
local LIFT_TIME = 2
local PEBBLES = 4
-- The ring ripples out from RIPPLE_AT for RIPPLE_TIME, RIPPLE_GROWTH times its size at the end; it
-- reaches the enemies from WAVE_FIRST to WAVE_LAST.
local RIPPLE_AT = 0.6
local RIPPLE_TIME = 0.55
local RIPPLE_GROWTH = 6
local WAVE_FIRST = 0.72
local WAVE_LAST = 1.05

local PsiPush = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

function PsiPush.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PsiPush", LIFT_AT + LIFT_TIME + 0.4)
	local ground = FighterScene.holder(scene.groundLayer, "PsiPushGround", LIFT_AT + LIFT_TIME + 0.4)
	local hero = PetScene.HERO_HEIGHT
	scene.act(POSE_TIME)
	scene.hop(0.12, POSE_TIME)
	PetScene.popOn(holder, "Orb", pieces.orb, function()
		return scene.onPet(Vector2.new(0.55, 0.78))
	end, 0.05, { from = 0.3, to = 1.2, time = RIPPLE_AT + 0.1, zIndex = 5 })

	-- The lift.
	local lift = stepAt(scene, 1)
	local target = if lift then lift.contacts[1] else nil
	if target then
		local spot = target.spot
		PetScene.popOn(ground, "Lift", pieces.lift, function()
			return spot.feet
		end, LIFT_AT, { from = 0.3, to = 1, time = LIFT_TIME, zIndex = 1 })
		local beam = pieces.beam
		if beam then
			FighterScene.after(holder, LIFT_AT, function()
				local label = FighterScene.image("Beam", beam, 1, holder)
				label.AnchorPoint = Vector2.new(0.5, 1)
				label.ImageTransparency = 0.25
				local scale = FighterScene.grow(label, 0.2, 1, 0.15, Enum.EasingStyle.Back)
				PetScene.every(label, LIFT_TIME, function(t: number)
					label.Position = spot.feet
					-- A slow throb while it holds.
					scale.Scale = if t > 0.15 then 1 + 0.05 * math.sin(t * 10) else scale.Scale
				end)
				FighterScene.tweenLater(LIFT_TIME - 0.3, label, 0.3, { ImageTransparency = 1 })
			end)
		end
		-- Pebbles drift up around it while it's held.
		for pebble = 1, PEBBLES do
			local across = (pebble - (PEBBLES + 1) / 2) * 0.35
			local start = LIFT_AT + 0.1 + (pebble - 1) * 0.35
			PetScene.arc(holder, "Pebble", pieces.pebble, FighterScene.on(spot, Vector2.new(across, 0.05)), function()
				return FighterScene.on(spot, Vector2.new(across * 0.8, 0.9))
			end, 0.05 * hero, 0.8, start, 120)
		end
		task.delay(LIFT_AT + 0.05, function()
			target.land()
			scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
		end)
	end

	-- The psychic ring.
	local ripple = pieces.ripple
	if ripple then
		FighterScene.after(ground, RIPPLE_AT, function()
			local label = FighterScene.image("Ripple", ripple, 2, ground)
			label.Position = scene.home
			FighterScene.grow(label, 0.3, RIPPLE_GROWTH, RIPPLE_TIME, Enum.EasingStyle.Quad)
			FighterScene.fade(label, RIPPLE_TIME * 0.6, RIPPLE_TIME * 0.4)
			task.delay(RIPPLE_TIME, label.Destroy, label)
		end)
	end
	local weaken = stepAt(scene, 2)
	if weaken then
		local times = PetScene.byDistance(weaken.contacts, scene.home, WAVE_FIRST, WAVE_LAST)
		for index, contact in weaken.contacts do
			local spot = contact.spot
			PetScene.popOn(ground, "Wave", pieces.wave, function()
				return spot.feet
			end, times[index], { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
			PetScene.popOn(holder, "Sparkle", pieces.sparkle, function()
				return FighterScene.on(spot, Vector2.new(0.2, 0.85))
			end, times[index], { from = 0.3, to = 1.2, time = 0.35, zIndex = 5 })
			task.delay(times[index], contact.land)
		end
	end
end

return PsiPush
