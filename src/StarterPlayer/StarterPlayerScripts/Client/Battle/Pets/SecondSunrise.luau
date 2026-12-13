--!strict
-- Phoenix's Second Sunrise (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P4 2026-12-13): the
-- firebird dives in its gliding pose, and a gold star falls from its breast to a gold oval opening on
-- the ground. On a revive the oval opens under the fallen hero: a pillar of fire rises there, the gold
-- wing emblem spreads over it, and the hero gets back up. Otherwise it opens under Phoenix, the emblem
-- spreading over the bird. From the emblem small stars fly to every standing hero, a gold ring under
-- each as they heal and charge (the Regen's marker stays). Phoenix rises and folds its wings, a
-- feather drifting off. Pieces: star, oval, pillar, emblem, spark, ring, feather.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Contact = PetScene.Contact
type Spot = FighterScene.Spot

local POSE_TIME = 1.55
-- It dives FORWARD canvas widths ahead and rises home from RISE_FROM.
local FORWARD = 0.02
local RISE_FROM = 1.2
-- The star falls from STAR_FROM and the oval opens at OPEN_AT, the emblem with it.
local STAR_FROM = 0.3
local OPEN_AT = 0.8
-- The sparks reach the standing heroes from SPARK_FIRST to SPARK_LAST, each taking SPARK_TIME.
local SPARK_FIRST = 0.95
local SPARK_LAST = 1.2
local SPARK_TIME = 0.25

local SecondSunrise = {}

function SecondSunrise.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SecondSunrise", 2.3)
	local ground = FighterScene.holder(scene.groundLayer, "SecondSunriseGround", 2.3)
	local hero = PetScene.HERO_HEIGHT

	-- The dive, and the rise home.
	scene.act(POSE_TIME)
	scene.moveTo(scene.home.X.Scale + FORWARD, 0.3)
	task.delay(RISE_FROM, function()
		scene.idlePose(2, 0.4)
		scene.moveTo(scene.home.X.Scale, 0.35)
		scene.hop(0.15, 0.35)
	end)
	PetScene.arc(holder, "Feather", pieces.feather, scene.onPet(Vector2.new(-0.1, 0.5)), function()
		return scene.home - UDim2.fromScale(scene.pet.width * 0.4, 0)
	end, 0.05 * hero, 0.6, RISE_FROM, 90)

	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	-- Where the oval opens: under the hero who gets back up, or under Phoenix.
	local fallen: Contact? = nil
	for _, contact in step.contacts do
		if contact.revived then
			fallen = contact
		end
	end
	local spot: Spot? = if fallen then fallen.spot else nil
	local function base(): UDim2
		return if spot then spot.feet else scene.feetNow()
	end

	-- The star falls to it, and it opens.
	PetScene.arc(
		holder,
		"Star",
		pieces.star,
		scene.onPet(Vector2.new(0.25, 0.55)),
		base,
		0.25 * hero,
		OPEN_AT - STAR_FROM,
		STAR_FROM,
		180
	)
	PetScene.popOn(ground, "Oval", pieces.oval, base, OPEN_AT, { from = 0.3, to = 1, time = 0.8, zIndex = 1 })
	if spot then
		PetScene.popOn(holder, "Pillar", pieces.pillar, base, OPEN_AT, {
			from = 0.4,
			to = 1,
			time = 0.6,
			anchor = Vector2.new(0.5, 0.92),
			zIndex = 3,
		})
	end
	PetScene.popOn(holder, "Emblem", pieces.emblem, function()
		return base() - UDim2.fromScale(0, 0.55 * hero)
	end, OPEN_AT + 0.05, { from = 0.3, to = 1.05, time = 0.75, zIndex = 4 })
	if fallen then
		task.delay(OPEN_AT + 0.1, function()
			fallen.land()
		end)
	end
	task.delay(OPEN_AT + 0.1, function()
		scene.word(base() - UDim2.fromScale(0, 1.2 * hero))
	end)

	-- Sparks to every standing hero.
	local standing: { Contact } = {}
	for _, contact in step.contacts do
		if not contact.revived then
			table.insert(standing, contact)
		end
	end
	local origin = base()
	local times = PetScene.byDistance(standing, origin, SPARK_FIRST, SPARK_LAST)
	for index, contact in standing do
		local target = contact.spot
		local at = times[index]
		PetScene.arc(holder, "Spark", pieces.spark, origin - UDim2.fromScale(0, 0.55 * hero), function()
			return FighterScene.on(target, Vector2.new(0, 0.7))
		end, 0.2 * hero, SPARK_TIME, at - SPARK_TIME, 180)
		PetScene.popOn(ground, "Ring", pieces.ring, function()
			return target.feet
		end, at, { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
		task.delay(at, contact.land)
	end
end

return SecondSunrise
