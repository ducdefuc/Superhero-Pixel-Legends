--!strict
-- Fenris's Two-Wolf Hunt (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P3 2026-12-13): the
-- black wolf crouches and a green spirit wolf rises out of its shoulders. It leaps at the front
-- enemy while the spirit's head takes the high road to the back one: the wolf lands on a green ring
-- with a slash and a burst (the hit), and the spirit's jaws close on the back enemy in a second burst
-- (one enemy alone takes both). The Wither and the Slow show with the game's markers. The wolf hops
-- home in a puff of dust. Pieces: spirit, head, oval, burst, slash, dust.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step
type Contact = PetScene.Contact
type Spot = FighterScene.Spot

local CROUCH_TIME = 0.3
-- The wolf leaps at the front enemy, landing at BITE_AT; the spirit's head bites the back one at
-- SPIRIT_AT, flying from SPIRIT_FROM.
local LEAP_HEIGHT = 0.4
local BITE_AT = 0.7
local SPIRIT_FROM = 0.36
local SPIRIT_AT = 0.93
-- It stops this share of its width short of the enemy's middle.
local STOP_SHORT = 0.5
-- It hops home from HOME_FROM, landing at HOME_AT.
local HOME_FROM = 1.05
local HOME_AT = 1.45

local TwoWolfHunt = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

-- Lands a step's share on its first fighter (its hit, or its Slow).
local function landFirst(step: Step?)
	local contact = if step then step.contacts[1] else nil
	if contact then
		contact.land()
	end
end

function TwoWolfHunt.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TwoWolfHunt", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "TwoWolfHuntGround", 2.2)
	local hero = PetScene.HERO_HEIGHT
	local frontHit, backHit = stepAt(scene, 1), stepAt(scene, 2)
	local frontSlow, backSlow = stepAt(scene, 3), stepAt(scene, 4)
	local front: Contact? = if frontHit then frontHit.contacts[1] else nil
	local back: Contact? = if backHit then backHit.contacts[1] else nil

	-- The crouch, and the spirit rising out of its shoulders.
	scene.idlePose(2, CROUCH_TIME)
	local spirit = pieces.spirit
	if spirit then
		FighterScene.after(holder, 0.04, function()
			local label = FighterScene.image("Spirit", spirit, 3, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.ImageTransparency = 0.25
			FighterScene.grow(label, 0.5, 1, 0.25, Enum.EasingStyle.Back)
			PetScene.every(label, SPIRIT_FROM, function(t: number)
				label.Position = scene.onPet(Vector2.new(-0.05, 0.35))
					- UDim2.fromScale(0, 0.25 * hero * t / SPIRIT_FROM)
			end)
			FighterScene.tweenLater(SPIRIT_FROM - 0.1, label, 0.12, { ImageTransparency = 1 })
			task.delay(SPIRIT_FROM + 0.05, label.Destroy, label)
		end)
	end

	-- A bite landing on `spot`: the burst, the slash, and the ring underfoot.
	local function bite(spot: Spot, at: number, slash: boolean)
		PetScene.popOn(holder, "Burst", pieces.burst, function()
			return FighterScene.on(spot, Vector2.new(-0.1, 0.25))
		end, at, { from = 0.3, to = 1.1, time = 0.45, anchor = Vector2.new(0.5, 0.8), zIndex = 6 })
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
		if slash then
			PetScene.popOn(holder, "Slash", pieces.slash, function()
				return FighterScene.on(spot, Vector2.new(-0.15, 0.6))
			end, at - 0.03, { from = 0.5, to = 1.1, time = 0.3, rotation = 15, zIndex = 7 })
		end
	end

	-- The black wolf's leap at the front enemy.
	if front then
		local spot = front.spot
		task.delay(CROUCH_TIME, function()
			local stop = spot.feet.X.Scale - spot.width * 0.3 - scene.pet.width * STOP_SHORT
			scene.act(HOME_FROM - CROUCH_TIME)
			scene.moveTo(math.max(stop, scene.home.X.Scale), BITE_AT - CROUCH_TIME)
			scene.hop(LEAP_HEIGHT, BITE_AT - CROUCH_TIME)
		end)
		bite(spot, BITE_AT, true)
		task.delay(BITE_AT, function()
			landFirst(frontHit)
			landFirst(frontSlow)
		end)
	end

	-- The spirit's head takes the high road to the back enemy.
	if back then
		local spot = back.spot
		PetScene.arc(holder, "Head", pieces.head, scene.onPet(Vector2.new(0, 0.85)), function()
			return FighterScene.on(spot, Vector2.new(-0.25, 0.6))
		end, 0.45 * hero, SPIRIT_AT - SPIRIT_FROM, SPIRIT_FROM, 0)
		bite(spot, SPIRIT_AT, false)
		task.delay(SPIRIT_AT, function()
			landFirst(backHit)
			landFirst(backSlow)
			scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
		end)
	elseif front then
		task.delay(BITE_AT, function()
			scene.word(FighterScene.on(front.spot, Vector2.new(0, 1.4)))
		end)
	end

	-- It hops home in a puff of dust.
	task.delay(HOME_FROM, function()
		scene.idlePose(1, HOME_AT - HOME_FROM)
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
		scene.hop(0.3, HOME_AT - HOME_FROM)
	end)
	FighterScene.pop(
		ground,
		"Dust",
		pieces.dust,
		scene.home - UDim2.fromScale(scene.pet.width * 0.2, 0),
		HOME_AT - 0.04,
		{ from = 0.5, to = 1, time = 0.4, anchor = Vector2.new(0.5, 1), zIndex = 2 }
	)
end

return TwoWolfHunt
