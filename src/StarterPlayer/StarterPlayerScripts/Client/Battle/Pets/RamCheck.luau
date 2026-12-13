--!strict
-- Toothlasher's Ram Check (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P1 2026-12-13): the
-- white ram scrapes a hoof in a kick of dust, then leaps in a low arc at the front enemy, horns
-- lowered (its action pose). Horn meets chest: a blue-white starburst snaps between them, a ring
-- flashes on the ground and a silver crescent skids off the contact (the hit, and the armor break
-- the game's marker shows). The ram kicks off and hops home. Pieces: scrape, burst, crescent, ring,
-- puff.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local SCRAPE_TIME = 0.3
local HIT_AT = 0.72
local LEAP_HEIGHT = 0.4
-- It stops this share of its width short of the enemy's middle.
local STOP_SHORT = 0.55
-- It kicks off at KICK_AT and lands home at HOME_AT.
local KICK_AT = 0.85
local HOME_AT = 1.3

local RamCheck = {}

function RamCheck.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RamCheck", 2)
	local ground = FighterScene.holder(scene.groundLayer, "RamCheckGround", 2)

	-- The scrape.
	scene.idlePose(1, SCRAPE_TIME)
	FighterScene.pop(
		ground,
		"Scrape",
		pieces.scrape,
		scene.home - UDim2.fromScale(scene.pet.width * 0.15, 0),
		0.05,
		{ from = 0.5, to = 1, time = 0.45, anchor = Vector2.new(0.8, 1), zIndex = 2 }
	)

	local step = PetScene.firstStep(scene)
	local target = if step then step.contacts[1] else nil
	if target == nil then
		return
	end
	local spot = target.spot
	-- The leap: it reads where the enemy is when it sets off.
	task.delay(SCRAPE_TIME, function()
		local stop = spot.feet.X.Scale - spot.width * 0.3 - scene.pet.width * STOP_SHORT
		scene.act(KICK_AT - SCRAPE_TIME + 0.05)
		scene.moveTo(math.max(stop, scene.home.X.Scale), HIT_AT - SCRAPE_TIME)
		scene.hop(LEAP_HEIGHT, HIT_AT - SCRAPE_TIME)
	end)

	-- Horn meets chest.
	local function contactPoint(): UDim2
		return FighterScene.on(spot, Vector2.new(-0.35, 0.55))
	end
	PetScene.popOn(
		holder,
		"Burst",
		pieces.burst,
		contactPoint,
		HIT_AT,
		{ from = 0.3, to = 1.1, time = 0.35, zIndex = 6 }
	)
	PetScene.popOn(ground, "Ring", pieces.ring, function()
		return spot.feet
	end, HIT_AT, { from = 0.3, to = 1.1, time = 0.45, zIndex = 1 })
	local crescent = pieces.crescent
	if crescent then
		FighterScene.after(holder, HIT_AT + 0.03, function()
			local at = contactPoint()
			local label = FighterScene.image("Crescent", crescent, 5, holder)
			label.Position = at
			FighterScene.tween(label, 0.25, { Position = at + UDim2.fromScale(0.035, 0.02) }, Enum.EasingStyle.Quad)
			FighterScene.fade(label, 0.15, 0.1)
			task.delay(0.25, label.Destroy, label)
		end)
	end
	task.delay(HIT_AT, function()
		target.land()
		scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
	end)

	-- It kicks off and hops home.
	task.delay(KICK_AT, function()
		scene.idlePose(1, HOME_AT - KICK_AT)
		scene.moveTo(scene.home.X.Scale, HOME_AT - KICK_AT)
		scene.hop(0.3, HOME_AT - KICK_AT)
	end)
	FighterScene.pop(
		ground,
		"Puff",
		pieces.puff,
		scene.home,
		HOME_AT - 0.04,
		{ from = 0.5, to = 1, time = 0.4, anchor = Vector2.new(0.5, 1), zIndex = 2 }
	)
end

return RamCheck
