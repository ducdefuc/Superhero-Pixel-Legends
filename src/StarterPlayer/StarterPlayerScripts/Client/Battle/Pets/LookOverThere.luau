--!strict
-- Alliloki's Look Over There (Codex's look, docs/PET_CONCEPTS.md, turned to the plan's skill; built
-- by Claude, P2 2026-12-13): the gator crouches, then leaps forward and shakes a see-through green
-- copy of itself out from its horns, which stays out front on a green oval and winks. While the
-- enemies stare at the decoy, green smoke drifts off it and hangs on each one (Despair, the game's
-- marker shows it), and the real Alliloki flicks a gold-green star back to each hero (the energy).
-- Pieces: decoy, oval, star, smoke, spark, dust.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step

local CROUCH_TIME = 0.28
-- It leaps FORWARD canvas widths at LEAP_AT, landing at LAND_AT, and hops back by HOME_AT.
local FORWARD = 0.035
local LEAP_AT = 0.3
local LAND_AT = 0.55
local HOME_FROM = 1.1
local HOME_AT = 1.38
-- The decoy stands DECOY_AHEAD canvas widths ahead of its place from LEAP_AT to DECOY_UNTIL.
local DECOY_AHEAD = 0.11
local DECOY_UNTIL = 1.7
local DECOY_TRANSPARENCY = 0.35
-- The smoke reaches the enemies from SMOKE_FIRST to SMOKE_LAST and hangs SMOKE_TIME.
local SMOKE_FIRST = 0.6
local SMOKE_LAST = 0.95
local SMOKE_TIME = 1.1
-- A green wisp flies from the decoy to each enemy in WISP_TIME before its smoke.
local WISP_TIME = 0.4
-- The stars reach the heroes from STAR_FIRST to STAR_LAST, each flying STAR_TIME.
local STAR_FIRST = 0.7
local STAR_LAST = 0.95
local STAR_TIME = 0.3

local LookOverThere = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

function LookOverThere.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "LookOverThere", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "LookOverThereGround", 2.4)
	local decoyFeet = UDim2.fromScale(scene.home.X.Scale + DECOY_AHEAD, scene.home.Y.Scale)
	scene.idlePose(2, CROUCH_TIME)

	-- The leap, and back.
	task.delay(LEAP_AT, function()
		scene.act(LAND_AT - LEAP_AT + 0.1)
		scene.moveTo(scene.home.X.Scale + FORWARD, LAND_AT - LEAP_AT)
		scene.hop(0.3, LAND_AT - LEAP_AT)
	end)
	task.delay(HOME_FROM, function()
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
		scene.hop(0.15, HOME_AT - HOME_FROM)
	end)
	FighterScene.pop(
		ground,
		"Dust",
		pieces.dust,
		scene.home,
		LEAP_AT,
		{ from = 0.5, to = 1, time = 0.4, anchor = Vector2.new(0.6, 1), zIndex = 2 }
	)

	-- The decoy, on its oval, winking now and then.
	FighterScene.pop(
		ground,
		"Oval",
		pieces.oval,
		decoyFeet,
		LEAP_AT + 0.05,
		{ from = 0.3, to = 1, time = DECOY_UNTIL - LEAP_AT, zIndex = 1 }
	)
	local decoy = pieces.decoy
	if decoy then
		FighterScene.after(holder, LEAP_AT + 0.05, function()
			local label = FighterScene.image("Decoy", decoy, 2, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = decoyFeet
			label.ImageTransparency = 1
			FighterScene.tween(label, 0.2, { ImageTransparency = DECOY_TRANSPARENCY })
			FighterScene.grow(label, 0.5, 1, 0.2, Enum.EasingStyle.Back)
			-- Two winks: it flickers out and back.
			for _, wink in { 0.55, 0.95 } do
				FighterScene.tweenLater(wink, label, 0.06, { ImageTransparency = 0.85 })
				FighterScene.tweenLater(wink + 0.08, label, 0.06, { ImageTransparency = DECOY_TRANSPARENCY })
			end
			local life = DECOY_UNTIL - LEAP_AT - 0.05
			FighterScene.tweenLater(life - 0.25, label, 0.25, { ImageTransparency = 1 })
			task.delay(life, label.Destroy, label)
		end)
	end

	-- Green smoke drifts off the decoy onto each enemy.
	local trick = stepAt(scene, 2)
	if trick then
		local times = PetScene.byDistance(trick.contacts, decoyFeet, SMOKE_FIRST, SMOKE_LAST)
		for index, contact in trick.contacts do
			local spot = contact.spot
			PetScene.arc(
				holder,
				"Wisp",
				pieces.spark,
				decoyFeet - UDim2.fromScale(0, 0.5 * PetScene.HERO_HEIGHT),
				function()
					return FighterScene.on(spot, Vector2.new(0, 0.7))
				end,
				0.06,
				WISP_TIME,
				times[index] - WISP_TIME,
				0
			)
			PetScene.popOn(holder, "Smoke", pieces.smoke, function()
				return FighterScene.on(spot, Vector2.new(0, 0.75))
			end, times[index], { from = 0.4, to = 1, time = SMOKE_TIME, zIndex = 5 })
			task.delay(times[index], function()
				contact.land()
				if index == 1 then
					scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
				end
			end)
		end
	end

	-- A gold-green star flicked back to each hero.
	local energy = stepAt(scene, 1)
	if energy then
		local times = PetScene.byDistance(energy.contacts, scene.home, STAR_FIRST, STAR_LAST)
		for index, contact in energy.contacts do
			local spot = contact.spot
			local from = times[index] - STAR_TIME
			FighterScene.after(holder, from, function()
				PetScene.arc(holder, "Star", pieces.star, scene.onPet(Vector2.new(0.1, 0.9)), function()
					return FighterScene.on(spot, Vector2.new(0, 0.6))
				end, 0.12, STAR_TIME, 0, 180)
			end)
			PetScene.popOn(holder, "Spark", pieces.spark, function()
				return FighterScene.on(spot, Vector2.new(0.15, 0.7))
			end, times[index], { from = 0.4, to = 1.2, time = 0.35, zIndex = 5 })
			task.delay(times[index], contact.land)
		end
	end
end

return LookOverThere
