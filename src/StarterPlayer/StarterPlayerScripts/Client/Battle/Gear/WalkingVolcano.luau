--!strict
-- Living Magma Armor: Walking Volcano (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The ground cracks open under the wearer and it glows red hot (the Taunt and the Guard).
-- Then it goes off like a volcano: a column of fire behind it, and burning rocks that arc out of the top
-- and come down on the enemies, one each, where fire stays (the Burn). Pieces: the armor's own picture;
-- the ascended Absorbing Guy's crack, ring, column, flames and rock; Red Angry Hero's star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It heats up until BLOW_AT; the rocks leave from there, GAP apart, and fly for FLIGHT.
local BLOW_AT = 0.42
local GAP = 0.08
local FLIGHT = 0.42
local TAUNT, GUARD, BURN = 1, 2, 3
local HOT = Color3.fromRGB(255, 142, 92)

local WalkingVolcano = {
	borrow = {
		crack = { hero = "AbsorbingGuyHero_A", piece = "crack", scale = 0.95 },
		ring = { hero = "AbsorbingGuyHero_A", piece = "ring", scale = 0.85 },
		column = { hero = "AbsorbingGuyHero_A", piece = "geyser", scale = 1.15 },
		flames = { hero = "AbsorbingGuyHero_A", piece = "flames", scale = 0.62 },
		lump = { hero = "AbsorbingGuyHero_A", piece = "ball", scale = 0.26 },
		rock = { hero = "AbsorbingGuyHero_A", piece = "rock", scale = 0.8 },
		star = { hero = "RedAngryHeroHero", piece = "star", scale = 0.5 },
	},
	word = "KRAKA-TOOOM!",
	color = Color3.fromRGB(255, 140, 48),
}

function WalkingVolcano.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WalkingVolcano", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "WalkingVolcanoGround", 2.6)
	local hero = scene.hero
	local contacts = GearScene.contacts(scene, BURN)
	local function feet(): UDim2
		return hero.feet
	end
	local function top(): UDim2
		return GearScene.around(hero, 0, 0.75)
	end

	-- The ground opens, and it glows.
	GearScene.wash(ground, Color3.fromRGB(70, 18, 6), 0.55, 0, 1.5)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 1.05)
	end, 0.7, 0, BLOW_AT, { from = 0.5, zIndex = 8 })
	scene.tint(HOT, 1.6)
	GearScene.hold(ground, "Crack", pieces.crack, feet, 0.04, 1.7, { from = 0.2, fade = 0.5, zIndex = 3 })
	GearScene.hold(ground, "Ring", pieces.ring, feet, 0.16, 0.7, { from = 0.2, to = 1, fade = 0.4, zIndex = 4 })
	FighterScene.after(holder, 0.16, function()
		GearScene.landStep(scene, TAUNT)
		GearScene.landStep(scene, GUARD)
	end)

	-- It blows: the column stands behind the wearer.
	FighterScene.after(holder, BLOW_AT, function()
		scene.attackPose(0.5)
		scene.word(GearScene.around(hero, 0, 1.75))
	end)
	GearScene.hold(ground, "Column", pieces.column, function()
		return hero.feet + UDim2.fromScale(0, 0.012)
	end, BLOW_AT, 0.95, { from = 0.25, fade = 0.35, anchor = Vector2.new(0.5, 1), zIndex = 5 })
	PetScene.popOn(holder, "Star", pieces.star, top, BLOW_AT, { from = 0.4, to = 1.4, time = 0.35, zIndex = 6 })
	for index = 1, 6 do
		local side = if index % 2 == 0 then 1 else -1
		FighterScene.after(holder, BLOW_AT + 0.05 * index, function()
			FighterScene.arc(
				holder,
				"Ember",
				pieces.rock,
				top(),
				hero.feet + UDim2.fromScale(side * (0.03 + 0.012 * index), 0.01),
				0.1 + 0.015 * index,
				0.6,
				0,
				side * 260
			)
		end)
	end

	-- A burning rock for every enemy, nearest first.
	for index, contact in contacts do
		local spot = contact.spot
		local leaves = BLOW_AT + GAP * (index - 1)
		PetScene.arc(holder, "Lump", pieces.lump, top(), function()
			return FighterScene.on(spot, Vector2.new(0, 0.4))
		end, 0.2, FLIGHT, leaves, 300)
		PetScene.popOn(holder, "Hit", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 0.35))
		end, leaves + FLIGHT, { from = 0.3, to = 1, time = 0.3, zIndex = 7 })
		GearScene.hold(holder, "Flames", pieces.flames, function()
			return spot.feet + UDim2.fromScale(0, 0.014)
		end, leaves + FLIGHT, 0.75, { from = 0.2, fade = 0.35, anchor = Vector2.new(0.5, 1), zIndex = 6 })
		FighterScene.after(holder, leaves + FLIGHT, contact.land)
	end
end

return WalkingVolcano
