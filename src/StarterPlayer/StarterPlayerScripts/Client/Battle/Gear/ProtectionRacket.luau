--!strict
-- Bosspin's Energy Cane: Protection Racket (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- G2 2026-12-13). The cane drops in front of the wearer and taps the ground: a gold flash at its tip
-- and a gold ring spreading over the ground. A gold dome closes over each hero, nearest first (the
-- Shield). Then the cane strikes again, a gold blast rolls forward (TAP-THOOM!) and a gold seal
-- stamps over each enemy in place (the Seal: no specials). Pieces: the cane's own picture; Bosspin's
-- star and ground blast; Oracle's dome and ring; Sorcerer Hero's sigil.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The cane drops from DROP_AT and taps the ground at TAP_AT; the domes close from DOME_FIRST to
-- DOME_LAST; it strikes again at THOOM_AT and the seals stamp from SEAL_FIRST to SEAL_LAST.
local DROP_AT = 0.05
local TAP_AT = 0.28
local DOME_FIRST = 0.38
local DOME_LAST = 0.58
local THOOM_AT = 0.72
local SEAL_FIRST = 0.8
local SEAL_LAST = 1.05
local SHIELD = 1
local SEAL = 2
-- Where the cane's tip strikes, in the wearer's widths across and heights up.
local TIP = Vector2.new(0.6, 0.02)
local CANE_HEIGHT = 0.6

local ProtectionRacket = {
	borrow = {
		star = { hero = "BosspinHero", piece = "star", scale = 0.6 },
		blast = { hero = "BosspinHero", piece = "ground", scale = 0.55 },
		ring = { hero = "Oracle", piece = "glyph", scale = 0.8 },
		dome = { hero = "Oracle", piece = "dome", scale = 0.5 },
		seal = { hero = "SorcererHero", piece = "sigil", scale = 0.7 },
	},
	word = "TAP-THOOM!",
	color = Color3.fromRGB(255, 200, 64),
}

function ProtectionRacket.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ProtectionRacket", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "ProtectionRacketGround", 2.2)
	local hero = scene.hero
	local function tip(): UDim2
		return FighterScene.on(hero, TIP)
	end
	-- The cane's middle when its tip is on the ground.
	local function planted(): UDim2
		return FighterScene.on(hero, TIP + Vector2.new(0, CANE_HEIGHT / 2))
	end
	local function above(): UDim2
		return FighterScene.on(hero, TIP + Vector2.new(0, CANE_HEIGHT / 2 + 0.45))
	end

	-- It drops, stands planted for both strikes, and goes.
	scene.attackPose(0.3)
	GearScene.throwIcon(holder, scene, CANE_HEIGHT, above, planted, DROP_AT, TAP_AT - DROP_AT, 0, 0)
	GearScene.popIcon(holder, scene, planted, CANE_HEIGHT, TAP_AT, THOOM_AT + 0.35 - TAP_AT, { from = 0.9 })
	PetScene.popOn(holder, "Star", pieces.star, tip, TAP_AT, { from = 0.3, to = 1, time = 0.35, zIndex = 7 })
	PetScene.popOn(ground, "Ring", pieces.ring, tip, TAP_AT, { from = 0.3, to = 1.6, time = 0.55, zIndex = 1 })

	-- A dome over each hero, nearest first.
	local shields = GearScene.contacts(scene, SHIELD)
	local start = tip()
	for index, at in PetScene.byDistance(shields, start, DOME_FIRST, DOME_LAST) do
		local contact = shields[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Dome", pieces.dome, function()
			return FighterScene.on(spot, Vector2.new(0, 0.42))
		end, at, { from = 0.5, to = 1, time = 0.55, zIndex = 5 })
		task.delay(at, contact.land)
	end

	-- The second strike, and a seal on each enemy in place.
	task.delay(THOOM_AT, scene.attackPose, 0.25)
	PetScene.popOn(
		ground,
		"Blast",
		pieces.blast,
		tip,
		THOOM_AT,
		{ from = 0.4, to = 1.1, time = 0.45, anchor = Vector2.new(0.3, 0.85), zIndex = 2 }
	)
	local seals = GearScene.contacts(scene, SEAL)
	FighterScene.after(holder, THOOM_AT, function()
		scene.word(
			if #seals > 0 then GearScene.middleOf(scene, seals) else FighterScene.on(hero, Vector2.new(0.6, 1.4))
		)
	end)
	for index, at in PetScene.byDistance(seals, start, SEAL_FIRST, SEAL_LAST) do
		local contact = seals[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Seal", pieces.seal, function()
			return FighterScene.on(spot, Vector2.new(0, 0.6))
		end, at, { from = 1.6, to = 1, time = 0.55, zIndex = 6 })
		task.delay(at, contact.land)
	end
end

return ProtectionRacket
