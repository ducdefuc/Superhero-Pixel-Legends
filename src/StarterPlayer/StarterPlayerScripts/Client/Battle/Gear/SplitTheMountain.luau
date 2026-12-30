--!strict
-- Cataclysm Axe: Split the Mountain (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The axe comes down huge in front of the line. A glowing crack runs along the floor from it,
-- under one enemy after another, and fire stands up out of the crack beneath each (the hit, the Burn and
-- the Armor Break). Pieces: the axe's own picture; ascended Absorbing Guy's crack, crater, fire and rock.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The axe swings down and strikes at LAND_AT; the crack runs past the line over RUN.
local LAND_AT = 0.26
local RUN = 0.36
local GONE_AT = 0.85
local STRIKE = 1
local BURN, BREAK = 2, 3
local AXE_HEIGHT = 1.7
-- How the axe is turned over its owner, and in the ground.
local RAISED, DOWN = -30, 100
local CRACKS = 4

local SplitTheMountain = {
	borrow = {
		crack = { hero = "AbsorbingGuyHero_A", piece = "crack", scale = 0.95 },
		crater = { hero = "AbsorbingGuyHero_A", piece = "crater", scale = 1.1 },
		flames = { hero = "AbsorbingGuyHero_A", piece = "flames", scale = 1.05 },
		spout = { hero = "AbsorbingGuyHero_A", piece = "spout", scale = 1.6 },
		rock = { hero = "AbsorbingGuyHero_A", piece = "rock", scale = 0.9 },
		star = { hero = "RedAngryHeroHero", piece = "star", scale = 1 },
	},
	word = "KRA-KOOOOM!",
	color = Color3.fromRGB(255, 150, 50),
}

function SplitTheMountain.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SplitTheMountain", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "SplitTheMountainGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local floor = GearScene.footOf(scene, contacts)
	-- In front of the first enemy.
	local first = floor.X.Scale
	for _, contact in contacts do
		first = math.min(first, contact.spot.feet.X.Scale - contact.spot.width * 0.5)
	end
	local strike = UDim2.fromScale(first - 0.035, floor.Y.Scale)

	scene.attackPose(LAND_AT + 0.15)
	local axe = GearScene.prop(holder, scene, AXE_HEIGHT, 8)
	if axe then
		local from = strike - UDim2.fromScale(0.05, 0.42)
		local to = strike - UDim2.fromScale(0.012, 0.1)
		FighterScene.grow(axe, 0.4, 1, 0.12, Enum.EasingStyle.Back)
		PetScene.every(axe, GONE_AT, function(t: number)
			local swing = math.clamp((t - 0.1) / (LAND_AT - 0.1), 0, 1)
			swing *= swing
			axe.Position = FighterScene.lerp(from, to, swing)
			axe.Rotation = RAISED + (DOWN - RAISED) * swing
		end)
		FighterScene.tweenLater(GONE_AT - 0.25, axe, 0.25, { ImageTransparency = 1 })
		FighterScene.after(holder, GONE_AT, function()
			axe:Destroy()
		end)
	end

	FighterScene.pop(ground, "Crater", pieces.crater, strike + UDim2.fromScale(0, 0.012), LAND_AT, {
		from = 0.4,
		to = 1,
		time = 1.2,
		zIndex = 3,
	})
	FighterScene.pop(holder, "Star", pieces.star, strike - UDim2.fromScale(0, 0.03), LAND_AT, {
		from = 0.4,
		to = 1.4,
		time = 0.26,
		zIndex = 9,
	})
	for index = -2, 3 do
		local to = strike + UDim2.fromScale(0.028 * index, 0)
		FighterScene.arc(holder, "Rock", pieces.rock, strike, to, 0.14 + 0.02 * (index % 3), 0.5, LAND_AT, 180 * index)
	end
	FighterScene.after(holder, LAND_AT, function()
		scene.word(strike - UDim2.fromScale(0, 0.33))
	end)

	-- The crack runs on under the line.
	local past = UDim2.fromScale(GearScene.pastLine(scene, contacts, 0, 0.05).X.Scale, floor.Y.Scale + 0.014)
	for index = 1, CRACKS do
		local share = (index - 0.5) / CRACKS
		FighterScene.pop(ground, "Crack", pieces.crack, FighterScene.lerp(strike, past, share), LAND_AT + RUN * share, {
			from = 0.5,
			to = 1,
			time = 1.25 - RUN * share,
			zIndex = 2,
		})
	end
	for index, passed in GearScene.passTimes(contacts, strike, past, LAND_AT, RUN) do
		local contact = contacts[index]
		local spot = contact.spot
		local function feet(): UDim2
			return spot.feet + UDim2.fromScale(0, 0.015)
		end
		PetScene.popOn(holder, "Fire", if index % 2 == 0 then pieces.flames else pieces.spout, feet, passed, {
			from = 0.2,
			to = 1,
			time = 0.65,
			zIndex = 7,
			anchor = Vector2.new(0.5, 1),
		})
		FighterScene.after(holder, passed, function()
			GearScene.landWith(scene, contact, { BURN, BREAK })
		end)
	end
end

return SplitTheMountain
