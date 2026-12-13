--!strict
-- Jeffy's Snack Attack (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P2 2026-12-13): Jeffy
-- crouches, then leaps at the enemy with the least HP in its open-jaw pose: the first bite bursts in
-- a big blue splash with a blue oval underfoot. A short second hop takes it to the next snack (the
-- same enemy if it's still the weakest) for a smaller splash. It belly-slides home while crumbs of
-- green light fall on every hero as they heal. Pieces: splash, splashSmall, oval, plus, sparkle,
-- ring.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step
type Contact = PetScene.Contact

local CROUCH_TIME = 0.28
local FIRST_BITE = 0.65
local SECOND_BITE = 1.02
local SLIDE_FROM = 1.08
local HOME_AT = 1.55
-- The heroes' crumbs fall from CRUMB_DROP hero heights over their heads, from CRUMBS_AT.
local CRUMBS_AT = 1.12
local CRUMB_DROP = 0.5
local CRUMB_TIME = 0.35
-- It stops this share of its width short of an enemy's middle to bite.
local STOP_SHORT = 0.5

local SnackAttack = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

function SnackAttack.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SnackAttack", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "SnackAttackGround", 2.4)
	local hero = PetScene.HERO_HEIGHT
	scene.idlePose(2, CROUCH_TIME)

	-- Where it lands to bite `spot`.
	local function biteX(spot: FighterScene.Spot): number
		return math.max(spot.feet.X.Scale - spot.width * 0.3 - scene.pet.width * STOP_SHORT, scene.home.X.Scale)
	end

	-- A bite: the leap there (from `from` seconds), the splash, the oval and the hit.
	local function bite(
		contact: Contact?,
		from: number,
		at: number,
		height: number,
		splash: FighterScene.Piece?,
		worded: boolean
	)
		if contact == nil then
			return
		end
		local spot = contact.spot
		task.delay(from, function()
			scene.act(at - from + 0.05)
			scene.moveTo(biteX(spot), at - from)
			scene.hop(height, at - from)
		end)
		PetScene.popOn(holder, "Splash", splash, function()
			return FighterScene.on(spot, Vector2.new(-0.2, 0.5))
		end, at, { from = 0.3, to = 1, time = 0.4, zIndex = 6 })
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.45, zIndex = 1 })
		task.delay(at, function()
			contact.land()
			if worded then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
			end
		end)
	end

	local first = stepAt(scene, 1)
	local second = stepAt(scene, 2)
	bite(if first then first.contacts[1] else nil, CROUCH_TIME, FIRST_BITE, 0.45, pieces.splash, true)
	bite(if second then second.contacts[1] else nil, FIRST_BITE + 0.08, SECOND_BITE, 0.22, pieces.splashSmall, false)

	-- The belly slide home.
	task.delay(SLIDE_FROM, function()
		scene.pose("bellySlide", HOME_AT - SLIDE_FROM + 0.1)
		scene.moveTo(scene.home.X.Scale, HOME_AT - SLIDE_FROM, Enum.EasingStyle.Quad)
	end)

	-- Green crumbs fall on every hero as they heal.
	local heal = stepAt(scene, 3)
	if heal then
		local times = PetScene.byDistance(heal.contacts, scene.home, CRUMBS_AT, CRUMBS_AT + 0.2)
		for index, contact in heal.contacts do
			local spot = contact.spot
			local start = times[index]
			for crumb, piece in { pieces.plus, pieces.sparkle, pieces.plus } do
				local across = (crumb - 2) * 0.25
				PetScene.arc(
					holder,
					"Crumb",
					piece,
					FighterScene.on(spot, Vector2.new(across, 1)) - UDim2.fromScale(0, CRUMB_DROP * hero),
					function()
						return FighterScene.on(spot, Vector2.new(across * 0.6, 0.55))
					end,
					0,
					CRUMB_TIME,
					start + (crumb - 1) * 0.05,
					0
				)
			end
			PetScene.popOn(ground, "Ring", pieces.ring, function()
				return spot.feet
			end, start + CRUMB_TIME, { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
			task.delay(start + CRUMB_TIME, contact.land)
		end
	end
end

return SnackAttack
