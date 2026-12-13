--!strict
-- Toothhustler's Rainbow Relay (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P1 2026-12-13):
-- the dark ram rears with a rainbow star caught between its horns, then leaps; a rainbow pulls out
-- of its horn tips and arcs back over the team like a relay baton, its bright end touching down on
-- each hero in turn: a blue oval on the ground and a rainbow fan at each handoff, as the Haste goes
-- up (the game's marker shows it). The ram lands in a puff of dust. Pieces: star, rainbow, oval, fan,
-- dust, sparkle.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local REAR_TIME = 0.32
local LEAP_AT = 0.35
local LAND_AT = 1.3
local LEAP_HEIGHT = 0.5
-- The rainbow pulls out from ARC_AT to FULL_AT; the handoffs run from FIRST_HANDOFF to LAST_HANDOFF.
local ARC_AT = 0.4
local FULL_AT = 0.6
local FIRST_HANDOFF = 0.55
local LAST_HANDOFF = 0.95
local FADE_AT = 1.05
-- Its horn tips (its widths across, heights up), rearing and leaping.
local HORNS = Vector2.new(0.2, 0.95)

local RainbowRelay = {}

function RainbowRelay.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RainbowRelay", 2)
	local ground = FighterScene.holder(scene.groundLayer, "RainbowRelayGround", 2)
	scene.idlePose(2, REAR_TIME)
	PetScene.popOn(holder, "Star", pieces.star, function()
		return scene.onPet(HORNS)
	end, 0.04, { from = 0.3, to = 1.1, time = 0.45, zIndex = 5 })
	task.delay(LEAP_AT, function()
		scene.act(LAND_AT - LEAP_AT)
		scene.hop(LEAP_HEIGHT, LAND_AT - LEAP_AT)
	end)
	FighterScene.pop(
		ground,
		"Dust",
		pieces.dust,
		scene.home,
		LAND_AT - 0.04,
		{ from = 0.5, to = 1, time = 0.45, anchor = Vector2.new(0.5, 1), zIndex = 2 }
	)

	local step = PetScene.firstStep(scene)
	local contacts = if step then step.contacts else {}
	-- The rainbow reaches back to the farthest hero.
	local farX = scene.home.X.Scale
	for _, contact in contacts do
		farX = math.min(farX, contact.spot.feet.X.Scale)
	end
	local rainbow = pieces.rainbow
	if rainbow and #contacts > 0 then
		FighterScene.after(holder, ARC_AT, function()
			local label = FighterScene.image("Rainbow", rainbow, 4, holder)
			-- Its high right end stays at the horn tips; its low left end reaches back to the heroes.
			label.AnchorPoint = Vector2.new(1, 0)
			local height = rainbow.size.Y.Scale
			PetScene.every(label, FADE_AT + 0.25 - ARC_AT, function(t: number)
				local horns = scene.onPet(HORNS)
				local reach = math.max(horns.X.Scale - farX, rainbow.size.X.Scale * 0.5)
				local share = PetScene.smooth(t / (FULL_AT - ARC_AT))
				label.Position = horns
				label.Size = UDim2.fromScale(reach * math.max(share, 0.05), height * (0.6 + 0.4 * share))
				label.ImageTransparency = math.clamp((t + ARC_AT - FADE_AT) / 0.25, 0, 1)
			end)
			task.delay(FADE_AT + 0.25 - ARC_AT, label.Destroy, label)
		end)
	end
	local times = PetScene.byDistance(contacts, scene.home, FIRST_HANDOFF, LAST_HANDOFF)
	for index, contact in contacts do
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return contact.spot.feet
		end, times[index], { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
		PetScene.popOn(holder, "Fan", pieces.fan, function()
			return FighterScene.on(contact.spot, Vector2.new(0, 0.35))
		end, times[index], { from = 0.3, to = 1, time = 0.4, anchor = Vector2.new(0.5, 1), zIndex = 5 })
		PetScene.popOn(holder, "Sparkle", pieces.sparkle, function()
			return FighterScene.on(contact.spot, Vector2.new(0.25, 0.9))
		end, times[index] + 0.06, { from = 0.4, to = 1.2, time = 0.3, zIndex = 5 })
		task.delay(times[index], function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.4)))
			end
		end)
	end
end

return RainbowRelay
