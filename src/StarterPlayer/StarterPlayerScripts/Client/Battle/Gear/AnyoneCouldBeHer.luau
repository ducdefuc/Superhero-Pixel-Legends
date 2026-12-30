--!strict
-- Metamorph Blades: Anyone Could Be Her (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The wearer ripples violet and blue, and running doubles break away from it, one after
-- another, one through each enemy: a blue slash as it passes (the hit) and it's gone in a burst. Pieces of
-- the disguise keep turning over the enemy's head (the Confuse). Pieces: the blades' own picture;
-- Morphique's runner, slash, burst and shards.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When the first double leaves, the wait between two, and how long one runs; it passes its enemy at PASS.
local LEAVE = 0.18
local GAP = 0.09
local RUN = 0.4
local PASS = 0.74
local STRIKE = 1
local CONFUSE = 2

local AnyoneCouldBeHer = {
	borrow = {
		runner = { hero = "MorphiqueHero", piece = "runner", scale = 1.05 },
		slash = { hero = "MorphiqueHero", piece = "hook" },
		burst = { hero = "MorphiqueHero", piece = "burst", scale = 0.7 },
		ripple = { hero = "MorphiqueHero_A", piece = "ring", scale = 1 },
		bits = { hero = "MorphiqueHero_A", piece = "bits", scale = 0.8 },
	},
	word = "WHICH ONE?!",
	color = Color3.fromRGB(122, 156, 255),
}

function AnyoneCouldBeHer.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "AnyoneCouldBeHer", 2.4)
	local contacts = GearScene.contacts(scene, STRIKE)
	local function chest(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 0.5))
	end

	-- It ripples, and the blades cross over its head.
	scene.attackPose(LEAVE + 0.2)
	GearScene.popIcon(holder, scene, function()
		return FighterScene.on(scene.hero, Vector2.new(0, 1.45))
	end, 0.65, 0, 0.75)
	for index = 0, 2 do
		PetScene.popOn(holder, "Ripple", pieces.ripple, chest, 0.08 * index, {
			from = 0.35,
			to = 0.95 + 0.18 * index,
			time = 0.36,
			rotation = 50 * index,
			zIndex = 3,
		})
	end

	for index, contact in contacts do
		local spot = contact.spot
		local leave = LEAVE + GAP * (index - 1)
		local passes = leave + RUN * PASS
		local function on(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		GearScene.fly(holder, "Double", pieces.runner, chest, function()
			return FighterScene.on(spot, Vector2.new(1, 0.5))
		end, leave, RUN, 7)
		PetScene.popOn(holder, "Slash", pieces.slash, on, passes, { from = 0.5, to = 1.15, time = 0.32, zIndex = 8 })
		PetScene.popOn(holder, "Burst", pieces.burst, function()
			return FighterScene.on(spot, Vector2.new(0.75, 0.55))
		end, passes + 0.08, { from = 0.3, to = 1, time = 0.3, zIndex = 6 })
		GearScene.turnOver(holder, pieces.bits, function()
			return FighterScene.on(spot, Vector2.new(0, 1.12))
		end, 0.9, passes + 0.1, 0.8, 300)
		FighterScene.after(holder, passes, function()
			GearScene.landWith(scene, contact, { CONFUSE })
		end)
	end
	FighterScene.after(holder, LEAVE + RUN * PASS, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.22))
	end)
end

return AnyoneCouldBeHer
