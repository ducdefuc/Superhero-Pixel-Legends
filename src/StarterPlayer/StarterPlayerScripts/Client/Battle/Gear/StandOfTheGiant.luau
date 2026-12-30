--!strict
-- Celestial Colossus Armor: Stand of the Giant (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- Act 3 2026-12-29). Blue light gathers under the wearer and it shoots up to almost twice its size, higher
-- than anyone on the field (the Taunt and the heal). It lifts a foot and stamps: the ground breaks open in
-- blue light round it and a ring runs out both ways (the Guard). Then it's its own size again. Pieces: the
-- armor's own picture; the ascended B-Bomb's ring, crown, broken ground, ridge and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It grows at GROW_AT, stamps at STAMP_AT, and is small again at SMALL_AT.
local GROW_AT = 0.2
local STAMP_AT = 0.74
local SMALL_AT = 1.7
local SIZE = 1.8
local TAUNT, GUARD, HEAL = 1, 2, 3
local LIT = Color3.fromRGB(176, 226, 255)

local StandOfTheGiant = {
	borrow = {
		halo = { hero = "BBombHero_A", piece = "halo", scale = 1 },
		crown = { hero = "BBombHero_A", piece = "crown", scale = 0.8 },
		ring = { hero = "BBombHero_A", piece = "ring", scale = 1.25 },
		heap = { hero = "BBombHero_A", piece = "heap", scale = 0.52 },
		ridge = { hero = "BBombHero_A", piece = "ridge", scale = 0.95 },
		spire = { hero = "BBombHero_A", piece = "spire", scale = 0.7 },
		star = { hero = "BBombHero_A", piece = "star", scale = 0.62 },
		rock = { hero = "BBombHero_A", piece = "rock", scale = 0.7 },
	},
	word = "WHUMMMP!",
	color = Color3.fromRGB(92, 206, 255),
}

function StandOfTheGiant.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "StandOfTheGiant", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "StandOfTheGiantGround", 2.6)
	local hero = scene.hero
	local function floor(): UDim2
		return hero.feet + UDim2.fromScale(0, 0.012)
	end

	GearScene.wash(ground, Color3.fromRGB(8, 30, 66), 0.6, 0, 1.6)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 0.1)
	end, 0.8, 0, GROW_AT + 0.14, { from = 0.4, zIndex = 8 })

	-- Rings of light close under it, and up it goes.
	for index = 0, 1 do
		GearScene.hold(ground, "Halo", pieces.halo, floor, 0.09 * index, 0.3, {
			from = 1.9,
			to = 0.5,
			fade = 0.12,
			zIndex = 3,
		})
	end
	FighterScene.after(holder, GROW_AT, function()
		scene.tint(LIT, SMALL_AT - GROW_AT)
		scene.shrink(SIZE, SMALL_AT - GROW_AT)
		GearScene.landStep(scene, TAUNT)
		GearScene.landStep(scene, HEAL)
	end)
	GearScene.hold(ground, "Crown", pieces.crown, floor, GROW_AT, 0.55, { from = 0.3, fade = 0.3, zIndex = 4 })
	-- Light streams up past it as it grows.
	for _, x in { -0.95, -0.5, 0.5, 0.95 } do
		local far = math.abs(x) > 0.7
		GearScene.hold(
			ground,
			"Spire",
			pieces.spire,
			function()
				return UDim2.fromScale(GearScene.around(hero, x, 0).X.Scale, floor().Y.Scale)
			end,
			GROW_AT + (if far then 0.12 else 0.04),
			0.5,
			{
				from = 0.3,
				to = if far then 0.75 else 1.15,
				fade = 0.28,
				anchor = Vector2.new(0.5, 1),
				zIndex = 5,
			}
		)
	end

	-- The stamp.
	FighterScene.after(holder, STAMP_AT - 0.12, function()
		scene.attackPose(0.5)
	end)
	FighterScene.after(holder, STAMP_AT, function()
		GearScene.landStep(scene, GUARD)
		scene.word(GearScene.around(hero, 0.2, 1.75))
	end)
	for index = 0, 1 do
		GearScene.hold(ground, "Ring", pieces.ring, floor, STAMP_AT + 0.09 * index, 0.55, {
			from = 0.25,
			to = 1 + 0.45 * index,
			fade = 0.38,
			zIndex = 3,
		})
	end
	GearScene.hold(holder, "Ridge", pieces.ridge, function()
		return hero.feet + UDim2.fromScale(0, 0.035)
	end, STAMP_AT, SMALL_AT - STAMP_AT, { from = 0.3, fade = 0.35, anchor = Vector2.new(0.5, 1), zIndex = 6 })
	for _, side in { -1, 1 } do
		GearScene.hold(
			holder,
			"Heap",
			pieces.heap,
			function()
				return hero.feet + UDim2.fromScale(side * 0.085, 0.03)
			end,
			STAMP_AT + 0.04,
			SMALL_AT - STAMP_AT,
			{
				from = 0.2,
				fade = 0.35,
				anchor = Vector2.new(0.5, 1),
				zIndex = 7,
			}
		)
		for index = 1, 3 do
			FighterScene.after(holder, STAMP_AT + 0.02 * index, function()
				FighterScene.arc(
					holder,
					"Rock",
					pieces.rock,
					hero.feet,
					hero.feet + UDim2.fromScale(side * (0.05 + 0.035 * index), 0.015),
					0.07 + 0.045 * index,
					0.55,
					0,
					side * 320
				)
			end)
		end
	end
	PetScene.popOn(holder, "Star", pieces.star, function()
		return hero.feet
	end, STAMP_AT, { from = 0.3, to = 1.3, time = 0.32, zIndex = 8 })
	-- Its own size again.
	PetScene.popOn(holder, "Back", pieces.star, function()
		return GearScene.around(hero, 0, 0.1)
	end, SMALL_AT, { from = 0.2, to = 0.9, time = 0.3, zIndex = 7 })
end

return StandOfTheGiant
