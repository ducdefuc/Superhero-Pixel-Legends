--!strict
-- Crown of Evolution: The Next Step (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The crown goes up over the team and its helix unwinds into the air above it. Then a strand
-- of violet and blue light runs up through each hero, from the back of the team to the front (the Might,
-- the Haste and the energy). Pieces: the crown's own picture; the Genetic Priest's helix; Morphique's ring
-- of shards and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When the crown's helix opens, when the first hero's strand rises, and the wait between two.
local OPEN_AT = 0.16
local RISE_AT = 0.42
local GAP = 0.09
local MIGHT, HASTE, ENERGY = 1, 2, 3
-- The crown, in canvas heights over the middle of the team's ground.
local CROWN_UP = 0.42
local BLUE = Color3.fromRGB(150, 190, 255)
local VIOLET = Color3.fromRGB(214, 150, 255)

local TheNextStep = {
	borrow = {
		helix = { enemy = "GeneticPriest", piece = "effect", scale = 2.5 },
		ring = { hero = "MorphiqueHero_A", piece = "ring", scale = 1.1 },
		star = { hero = "MorphiqueHero_A", piece = "star", scale = 0.6 },
	},
	word = "NEXT LEVEL!",
	color = Color3.fromRGB(196, 158, 255),
}

function TheNextStep.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TheNextStep", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "TheNextStepGround", 2.4)
	local crown = GearScene.teamGround() - UDim2.fromScale(0, CROWN_UP)
	local heroes = GearScene.contacts(scene, MIGHT)

	GearScene.wash(ground, Color3.fromRGB(38, 20, 84), 0.6, 0, 1.3)
	GearScene.popIcon(holder, scene, function()
		return crown
	end, 0.85, 0, 1.2, { from = 0.3, zIndex = 8 })
	-- The helix unwinds out of it: tall and thin, then turning on the spot (its width goes and comes).
	local helix = pieces.helix
	if helix then
		FighterScene.after(holder, OPEN_AT, function()
			local label = FighterScene.image("Helix", helix, 7, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = crown - UDim2.fromScale(0, 0.03)
			PetScene.every(label, 0.9, function(t: number)
				local open = PetScene.smooth(t / 0.25)
				local turn = 0.3 + 0.7 * math.abs(math.cos(t * 7))
				label.Size = UDim2.fromScale(helix.size.X.Scale * turn, helix.size.Y.Scale * open)
				label.ImageColor3 = BLUE:Lerp(VIOLET, 0.5 + 0.5 * math.sin(t * 7))
			end)
			FighterScene.fade(label, 0.25, 0.65)
		end)
	end
	FighterScene.pop(holder, "Glow", pieces.star, crown, OPEN_AT, { from = 0.3, to = 1.5, time = 0.45, zIndex = 6 })

	-- From the back of the team to the front.
	local order = table.clone(heroes)
	table.sort(order, function(a, b)
		return a.spot.feet.X.Scale < b.spot.feet.X.Scale
	end)
	for index, contact in order do
		local spot = contact.spot
		local at = RISE_AT + GAP * (index - 1)
		if helix then
			FighterScene.after(holder, at, function()
				local label = FighterScene.image("Strand", helix, 7, holder)
				label.AnchorPoint = Vector2.new(0.5, 1)
				label.ImageColor3 = if index % 2 == 0 then VIOLET else BLUE
				PetScene.every(label, 0.6, function(t: number)
					local grown = PetScene.smooth(t / 0.22)
					local turn = 0.35 + 0.65 * math.abs(math.cos(t * 9))
					label.Size = UDim2.fromScale(helix.size.X.Scale * turn, helix.size.Y.Scale * 0.95 * grown)
					label.Position = spot.feet - UDim2.fromScale(0, 0.05 * PetScene.smooth((t - 0.25) / 0.35))
				end)
				FighterScene.fade(label, 0.25, 0.35)
			end)
		end
		PetScene.popOn(holder, "Ring", pieces.ring, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, at + 0.12, { from = 0.4, to = 1.15, time = 0.45, rotation = 40 * index, zIndex = 6 })
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 1))
		end, at + 0.2, { from = 0.2, to = 0.7, time = 0.3, zIndex = 8 })
		FighterScene.after(holder, at + 0.2, function()
			GearScene.landWith(scene, contact, { HASTE, ENERGY })
		end)
	end
	FighterScene.after(holder, RISE_AT + 0.2, function()
		scene.word(crown - UDim2.fromScale(0, 0.13))
	end)
	-- Anyone only the later effects reach.
	FighterScene.after(holder, RISE_AT + GAP * #order + 0.3, function()
		GearScene.landStep(scene, HASTE)
		GearScene.landStep(scene, ENERGY)
	end)
end

return TheNextStep
