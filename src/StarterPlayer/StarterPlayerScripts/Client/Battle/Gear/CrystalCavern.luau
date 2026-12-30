--!strict
-- Crystal Golem Armor: Crystal Cavern (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The wearer strikes the ground, and a green crack runs out of it both ways. Along it the
-- crystals come up in two rows: great spikes under the enemies, one after another (the hits), and at the
-- same time a low wall of them in front of every hero (the Shield). They ring, all together, and sink back.
-- Pieces: the armor's own picture; Mole Guy & Gaginto's crack, crystals, jewel, glow and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It strikes at STRIKE_AT; both rows come up from there, over ROW, and ring at RING_AT.
local STRIKE_AT = 0.26
local ROW = 0.42
local RING_AT = 1.02
local STANDS = 0.95
local HIT, SHIELD = 1, 2
-- How far in front of a hero its crystals stand, in hero heights.
local AHEAD = 0.5

local CrystalCavern = {
	borrow = {
		crack = { hero = "MoleGuyGagintoHero", piece = "crack", scale = 0.8 },
		tall = { hero = "MoleGuyGagintoHero", piece = "tall", scale = 0.92 },
		wide = { hero = "MoleGuyGagintoHero", piece = "wide", scale = 0.45 },
		jewel = { hero = "MoleGuyGagintoHero", piece = "jewel", scale = 0.7 },
		glow = { hero = "MoleGuyGagintoHero", piece = "glow", scale = 0.55 },
		star = { hero = "MoleGuyGagintoHero", piece = "star", scale = 0.55 },
	},
	word = "KA-SHINNNG!",
	color = Color3.fromRGB(110, 232, 120),
}

function CrystalCavern.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "CrystalCavern", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "CrystalCavernGround", 2.4)
	local hero = scene.hero
	local enemies = GearScene.contacts(scene, HIT)
	local team = GearScene.contacts(scene, SHIELD)

	GearScene.wash(ground, Color3.fromRGB(8, 36, 20), 0.52, 0, 1.6)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 1.05)
	end, 0.75, 0, STRIKE_AT + 0.3, { from = 0.5, zIndex = 8 })
	FighterScene.after(holder, STRIKE_AT - 0.1, function()
		scene.attackPose(0.45)
	end)
	PetScene.popOn(holder, "Glow", pieces.glow, function()
		return hero.feet
	end, STRIKE_AT, { from = 0.2, to = 1.4, time = 0.4, zIndex = 7 })

	-- The row under the enemies.
	for index, at in PetScene.byDistance(enemies, hero.feet, STRIKE_AT + 0.08, STRIKE_AT + ROW) do
		local contact = enemies[index]
		local spot = contact.spot
		GearScene.hold(ground, "Crack", pieces.crack, function()
			return spot.feet
		end, at - 0.1, 1.2, { from = 0.2, fade = 0.4, zIndex = 3 })
		FighterScene.after(holder, at, function()
			FighterScene.rise(holder, "Crystal", pieces.tall, spot.feet + UDim2.fromScale(0, 0.03), 0, {
				rise = 0.1,
				hold = STANDS - 0.32,
				sink = 0.22,
			}, 5 + index % 2, 0.92 + 0.08 * (index % 2))
			contact.land()
			if index == 1 then
				scene.word(GearScene.middleOf(scene, enemies) - UDim2.fromScale(0, 0.28))
			end
		end)
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, at + 0.04, { from = 0.3, to = 1, time = 0.28, rotation = 30 * index, zIndex = 8 })
		-- It rings.
		PetScene.popOn(holder, "Ring", pieces.jewel, function()
			return FighterScene.on(spot, Vector2.new(0, 1.05))
		end, RING_AT + 0.04 * index, { from = 0.4, to = 1.1, time = 0.3, zIndex = 8 })
	end
	if #enemies == 0 then
		FighterScene.after(holder, STRIKE_AT + 0.1, function()
			scene.word(GearScene.around(hero, 0, 1.4))
		end)
	end

	-- The row in front of the heroes.
	for index, at in PetScene.byDistance(team, hero.feet, STRIKE_AT + 0.08, STRIKE_AT + ROW) do
		local contact = team[index]
		local spot = contact.spot
		FighterScene.after(holder, at, function()
			local foot = GearScene.around(spot, AHEAD, 0).X.Scale
			FighterScene.rise(
				holder,
				"Wall",
				pieces.wide,
				UDim2.fromScale(foot, spot.feet.Y.Scale + 0.03),
				0,
				{ rise = 0.12, hold = STANDS - 0.32, sink = 0.22 },
				7,
				1
			)
			contact.land()
		end)
		PetScene.popOn(holder, "Glow", pieces.glow, function()
			return GearScene.around(spot, AHEAD, -0.1)
		end, RING_AT + 0.04 * index, { from = 0.3, to = 0.8, time = 0.3, rotation = 45, zIndex = 8 })
	end
end

return CrystalCavern
