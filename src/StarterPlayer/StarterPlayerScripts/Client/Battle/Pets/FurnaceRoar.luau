--!strict
-- Hell Dino's Furnace Roar (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P3 2026-12-13): the
-- dino ducks its snout and braces, then rears into its roaring pose over a hot glow. Nested orange
-- crescents burst out of its jaws, and their front edge rolls on across the whole screen. Each enemy
-- it passes gets a gold star, a kick of rubble and an orange ring cracking under it (the hit, and the
-- Armor break the game's marker shows). The front thins out past the last enemy as the jaws shut.
-- Pieces: roar, front, fan, star, rubble, ring.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local DUCK_TIME = 0.33
local CLOSE_AT = 1.45
-- The roar bursts from its jaws at ROAR_AT; its front rolls from FRONT_FROM to FRONT_AT, past the
-- farthest enemy by OVERSHOOT canvas widths.
local ROAR_AT = 0.4
local FRONT_FROM = 0.5
local FRONT_AT = 1.15
local OVERSHOOT = 0.04
-- Its jaws, in its widths across and heights up.
local JAWS = Vector2.new(0.42, 0.7)

local FurnaceRoar = {}

function FurnaceRoar.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "FurnaceRoar", 2)
	local ground = FighterScene.holder(scene.groundLayer, "FurnaceRoarGround", 2)

	-- The duck, the roar and the jaws shutting.
	scene.idlePose(2, DUCK_TIME)
	task.delay(DUCK_TIME, function()
		scene.act(CLOSE_AT - DUCK_TIME)
	end)
	FighterScene.pop(
		ground,
		"Fan",
		pieces.fan,
		scene.home + UDim2.fromScale(scene.pet.width * 0.25, 0),
		DUCK_TIME,
		{ from = 0.4, to = 1, time = 0.9, anchor = Vector2.new(0.5, 0.75), zIndex = 1 }
	)
	local roar = pieces.roar
	if roar then
		FighterScene.after(holder, ROAR_AT, function()
			local label = FighterScene.image("Roar", roar, 5, holder)
			label.AnchorPoint = Vector2.new(0, 0.5)
			label.Position = scene.onPet(JAWS)
			FighterScene.grow(label, 0.3, 1, 0.2, Enum.EasingStyle.Back)
			FighterScene.fade(label, 0.3, 0.35)
			task.delay(0.65, label.Destroy, label)
		end)
	end

	local step = PetScene.firstStep(scene)
	if step == nil or #step.contacts == 0 then
		return
	end
	-- Where the front starts and stops, read as the roar starts.
	local jaws = scene.onPet(JAWS)
	local far = jaws.X.Scale
	for _, contact in step.contacts do
		far = math.max(far, contact.spot.feet.X.Scale)
	end
	far += OVERSHOOT
	local travel = FRONT_AT - FRONT_FROM

	-- The front edge rolling across the screen.
	local front = pieces.front
	if front then
		FighterScene.after(holder, FRONT_FROM, function()
			local label = FighterScene.image("Front", front, 6, holder)
			label.Position = jaws
			PetScene.every(label, travel, function(t: number)
				local share = t / travel
				label.Position = UDim2.fromScale(jaws.X.Scale + (far - jaws.X.Scale) * share, jaws.Y.Scale)
				-- It swells as it goes, and thins to a line at the end.
				label.Size = UDim2.fromScale(
					front.size.X.Scale * (0.8 + 0.4 * share) * (1 - 0.7 * math.max(share - 0.8, 0) / 0.2),
					front.size.Y.Scale * (0.8 + 0.3 * share)
				)
				label.ImageTransparency = math.clamp((share - 0.85) / 0.15, 0, 1)
			end)
			task.delay(travel, label.Destroy, label)
		end)
	end

	-- What it does to each enemy as it passes.
	for index, contact in step.contacts do
		local spot = contact.spot
		local passing = spot.feet.X.Scale - spot.width * 0.3
		local at = FRONT_FROM + travel * math.clamp((passing - jaws.X.Scale) / (far - jaws.X.Scale), 0.05, 1)
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 0.6))
		end, at, { from = 0.3, to = 1.15, time = 0.35, zIndex = 7 })
		PetScene.popOn(ground, "Rubble", pieces.rubble, function()
			return spot.feet + UDim2.fromScale(spot.width * 0.2, 0)
		end, at, { from = 0.5, to = 1.05, time = 0.5, anchor = Vector2.new(0.5, 1), zIndex = 3 })
		PetScene.popOn(ground, "Ring", pieces.ring, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.6, zIndex = 1 })
		task.delay(at, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
			end
		end)
	end
end

return FurnaceRoar
