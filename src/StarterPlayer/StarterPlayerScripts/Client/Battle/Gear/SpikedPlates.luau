--!strict
-- Rino's Armored Exoskeleton: Spiked Plates (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- G3 2026-12-13). The exoskeleton shows over the wearer and two armor plates slam shut on it from
-- both sides (GRR-CLANK!): a flash, a hex of plating over the wearer (the Guard) and chevrons rising
-- over its head (the Taunt). Then spikes flick up on every hero, nearest first, each with a glint
-- (the Reflect). Pieces: the exoskeleton's own picture; Behemoth's plate, hex, chevron, spikes and
-- glint; Rino's burst.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The plates close from CLOSE_FROM to CLANK_AT; the spikes flick up from SPIKES_FIRST to SPIKES_LAST.
local CLOSE_FROM = 0.12
local CLANK_AT = 0.34
local SPIKES_FIRST = 0.55
local SPIKES_LAST = 0.85
local TAUNT = 1
local GUARD = 2
local REFLECT = 3
-- The wearer's chest, in its widths across and heights up; how far out the plates start.
local CHEST = Vector2.new(0, 0.5)
local PLATE_OUT = 1.1
local ARMOR_HEIGHT = 0.7

local SpikedPlates = {
	borrow = {
		plate = { pet = "Behemoth", piece = "plate", scale = 0.9 },
		hex = { pet = "Behemoth", piece = "hex", scale = 0.9 },
		chevron = { pet = "Behemoth", piece = "chevron", scale = 1 },
		spikes = { pet = "Behemoth", piece = "spikes", scale = 0.95 },
		glint = { pet = "Behemoth", piece = "glint", scale = 1 },
		burst = { hero = "RinoHero", piece = "burst", scale = 0.35 },
	},
	word = "GRR-CLANK!",
	color = Color3.fromRGB(200, 205, 215),
}

function SpikedPlates.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SpikedPlates", 2)
	local hero = scene.hero
	local function chest(): UDim2
		return FighterScene.on(hero, CHEST)
	end

	-- The exoskeleton shows, and its plates slam shut from both sides.
	GearScene.popIcon(holder, scene, chest, ARMOR_HEIGHT, 0, CLANK_AT + 0.25, { from = 0.6, zIndex = 5 })
	for _, side in { -1, 1 } do
		local function out(): UDim2
			return FighterScene.on(hero, CHEST + Vector2.new(side * PLATE_OUT, 0.1))
		end
		GearScene.fly(holder, "Plate", pieces.plate, out, chest, CLOSE_FROM, CLANK_AT - CLOSE_FROM, 7)
	end
	FighterScene.after(holder, CLANK_AT, function()
		scene.attackPose(0.3)
		scene.word(FighterScene.on(hero, Vector2.new(0, 1.45)))
		GearScene.landStep(scene, GUARD)
		GearScene.landStep(scene, TAUNT)
	end)
	PetScene.popOn(holder, "Clank", pieces.burst, chest, CLANK_AT, { from = 0.4, to = 1, time = 0.3, zIndex = 8 })
	PetScene.popOn(holder, "Hex", pieces.hex, chest, CLANK_AT, { from = 1.4, to = 1, time = 0.7, zIndex = 6 })
	for index = 1, 3 do
		PetScene.popOn(holder, "Chevron", pieces.chevron, function()
			return FighterScene.on(hero, Vector2.new(0, 1.05 + index * 0.17))
		end, CLANK_AT + index * 0.07, { from = 0.3, to = 1, time = 0.55, zIndex = 7 })
	end

	-- Spikes flick up on every hero, nearest first.
	local reflects = GearScene.contacts(scene, REFLECT)
	local start = chest()
	for index, at in PetScene.byDistance(reflects, start, SPIKES_FIRST, SPIKES_LAST) do
		local contact = reflects[index]
		local spot = contact.spot
		-- They bristle up off its shoulders, under its HP bar.
		PetScene.popOn(holder, "Spikes", pieces.spikes, function()
			return FighterScene.on(spot, Vector2.new(0, 0.72))
		end, at, { from = 0.2, to = 1, time = 0.6, anchor = Vector2.new(0.5, 1), zIndex = 6 })
		PetScene.popOn(holder, "Glint", pieces.glint, function()
			return FighterScene.on(spot, Vector2.new(0.3, 0.85))
		end, at + 0.08, { from = 0.4, to = 1.4, time = 0.3, zIndex = 7 })
		task.delay(at, contact.land)
	end
end

return SpikedPlates
