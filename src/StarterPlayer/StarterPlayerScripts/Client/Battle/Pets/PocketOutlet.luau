--!strict
-- Locky's Pocket Outlet (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P2 2026-12-13): the
-- bulldog rears into its action pose and its forehead clasp lights, a small blue portal turning in
-- front of it. Little blue floor outlets open from Locky outward, one under each hero, and each
-- sends a blue-white star up into its hero with a spray of light (the energy). Each outlet zips
-- shut behind its star, and the clasp dims after the last. Pieces: portal, oval, star, spark,
-- fountain.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local REAR_TIME = 1.25
-- The outlets open from FIRST to LAST (nearest first); each star takes RISE_TIME to its hero.
local FIRST = 0.4
local LAST = 0.85
local RISE_TIME = 0.22
-- The clasp on its forehead, its widths across and heights up.
local CLASP = Vector2.new(0.2, 1.02)

local PocketOutlet = {}

function PocketOutlet.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PocketOutlet", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "PocketOutletGround", 2.2)
	scene.act(REAR_TIME)
	scene.hop(0.08, 0.3)

	-- The clasp lights and a portal turns in front of it.
	PetScene.popOn(holder, "Spark", pieces.spark, function()
		return scene.onPet(CLASP)
	end, 0.05, { from = 0.3, to = 1.4, time = REAR_TIME - 0.05, zIndex = 6 })
	local portal = pieces.portal
	if portal then
		FighterScene.after(holder, 0.1, function()
			local label = FighterScene.image("Portal", portal, 5, holder)
			label.ImageTransparency = 0.1
			FighterScene.grow(label, 0.2, 1, 0.2, Enum.EasingStyle.Back)
			PetScene.every(label, REAR_TIME - 0.1, function(t: number)
				label.Position = scene.onPet(Vector2.new(0.75, 0.7))
				label.Rotation = -t * 360
			end)
			FighterScene.tweenLater(REAR_TIME - 0.4, label, 0.3, { ImageTransparency = 1 })
		end)
	end

	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	local times = PetScene.byDistance(step.contacts, scene.home, FIRST, LAST)
	for index, contact in step.contacts do
		local spot = contact.spot
		local opens = times[index]
		local oval = pieces.oval
		if oval then
			FighterScene.after(ground, opens, function()
				local label = FighterScene.image("Outlet", oval, 1, ground)
				label.Position = spot.feet
				-- It opens wide, holds while its star goes up, then zips shut.
				local scale = FighterScene.grow(label, 0.1, 1, 0.12, Enum.EasingStyle.Back)
				FighterScene.tweenLater(
					RISE_TIME + 0.15,
					scale,
					0.12,
					{ Scale = 0.05 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				PetScene.every(label, RISE_TIME + 0.27, function()
					label.Position = spot.feet
				end)
				task.delay(RISE_TIME + 0.27, label.Destroy, label)
			end)
		end
		PetScene.arc(holder, "Star", pieces.star, spot.feet, function()
			return FighterScene.on(spot, Vector2.new(0, 0.6))
		end, 0, RISE_TIME, opens + 0.06, 90)
		PetScene.popOn(
			holder,
			"Fountain",
			pieces.fountain,
			function()
				return spot.feet
			end,
			opens + 0.06 + RISE_TIME * 0.5,
			{
				from = 0.4,
				to = 1,
				time = 0.4,
				anchor = Vector2.new(0.5, 1),
				zIndex = 4,
			}
		)
		task.delay(opens + 0.06 + RISE_TIME, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
			end
		end)
	end
end

return PocketOutlet
