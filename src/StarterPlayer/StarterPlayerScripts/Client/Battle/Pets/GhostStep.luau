--!strict
-- Batty's Ghost Step (Codex's look, docs/PET_CONCEPTS.md, turned on the enemies as the plan's skill
-- is; built by Claude, P1 2026-12-13): Batty raises a paw, then swims off through the enemy line in
-- its stretched pose with a ghostly trail, laying pale mist at each enemy's feet; as it passes, a
-- little ghost peeks out in each one's face and Blinds it (the game's marker shows it). It turns out
-- of the last puff and floats home. Pieces: mist, puff, ghost, wisp, trail, twinkle.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local PAW_TIME = 0.28
-- It swims from SWIM_AT to TURN_AT, PAST canvas widths beyond the farthest enemy, a little raised.
local SWIM_AT = 0.3
local TURN_AT = 0.95
local PAST = 0.04
local FLOAT = 0.22
local HOME_AT = 1.4
-- Where the ghost peeks out on an enemy (beside its face).
local PEEK = Vector2.new(-0.2, 0.85)

local GhostStep = {}

function GhostStep.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GhostStep", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "GhostStepGround", 2.2)
	scene.idlePose(2, PAW_TIME)
	FighterScene.pop(
		holder,
		"Twinkle",
		pieces.twinkle,
		scene.onPet(Vector2.new(0.35, 0.55)),
		0.05,
		{ from = 0.4, to = 1.2, time = 0.3, zIndex = 4 }
	)

	local step = PetScene.firstStep(scene)
	local contacts = if step then step.contacts else {}
	-- How far it swims: past the farthest enemy, or a short way if none came.
	local farX = scene.home.X.Scale + 0.15
	for _, contact in contacts do
		farX = math.max(farX, contact.spot.feet.X.Scale + PAST)
	end
	local swim = TURN_AT - SWIM_AT
	task.delay(SWIM_AT, function()
		scene.act(HOME_AT - SWIM_AT)
		scene.moveTo(farX, swim, Enum.EasingStyle.Sine)
		scene.hop(FLOAT, swim)
	end)
	task.delay(TURN_AT + 0.05, function()
		scene.moveTo(scene.home.X.Scale, HOME_AT - TURN_AT - 0.05, Enum.EasingStyle.Sine)
	end)
	-- Its ghostly trail streams behind it while it swims.
	local trail = pieces.trail
	if trail then
		FighterScene.after(holder, SWIM_AT, function()
			local label = FighterScene.image("Trail", trail, 2, holder)
			label.AnchorPoint = Vector2.new(1, 0.5)
			label.ImageTransparency = 0.3
			PetScene.every(label, swim, function(t: number)
				local at = scene.feetNow()
				label.Position =
					UDim2.fromScale(at.X.Scale - scene.pet.width * 0.3, at.Y.Scale - scene.pet.height * 0.45)
				label.ImageTransparency = 0.3 + 0.7 * math.max(0, t / swim - 0.7) / 0.3
			end)
			task.delay(swim, label.Destroy, label)
		end)
	end
	local startX = scene.home.X.Scale
	for index, contact in contacts do
		-- It reaches each enemy when its swim gets there (sine-eased, so solve for the time).
		local share = math.clamp((contact.spot.feet.X.Scale - startX) / math.max(farX - startX, 0.001), 0, 1)
		local at = SWIM_AT + swim * math.acos(1 - 2 * share) / math.pi
		PetScene.popOn(ground, "Mist", if index % 2 == 1 then pieces.mist else pieces.puff, function()
			return contact.spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.9, anchor = Vector2.new(0.5, 0.85), zIndex = 1 })
		PetScene.popOn(holder, "Ghost", pieces.ghost, function()
			return FighterScene.on(contact.spot, PEEK)
		end, at + 0.04, { from = 0.2, to = 1, time = 0.55, zIndex = 5 })
		task.delay(at + 0.06, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.35)))
			end
		end)
	end
	-- It turns out of the last puff.
	PetScene.popOn(holder, "Wisp", pieces.wisp, function()
		return scene.onPet(Vector2.new(0, 0.5))
	end, TURN_AT, { from = 0.5, to = 1, time = 0.45, zIndex = 4 })
end

return GhostStep
