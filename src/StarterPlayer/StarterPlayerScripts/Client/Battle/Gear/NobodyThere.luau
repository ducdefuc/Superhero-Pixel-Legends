--!strict
-- Unseen Mantle: Nobody There (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3 2026-12-29).
-- A ring of light runs up the wearer from its feet, and what it has passed can't be seen any more: only a
-- faint outline stays for as long as it hides. Then a clear dome closes over every hero, nearest first (the
-- Shield), and rings as it does. Pieces: the mantle's own picture; Invisible Hero's ring, dome, shimmer
-- and seed.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The ring runs up from RISE_AT over RISE; the domes close from DOME_FIRST to DOME_LAST and hold until
-- DOME_END.
local RISE_AT = 0.12
local RISE = 0.36
local DOME_FIRST = 0.56
local DOME_LAST = 0.86
local DOME_END = 1.75
local HIDE, HEAL, SHIELD = 1, 2, 3
-- How long it hides (battle seconds, GearDefinitions), and how see-through it is meanwhile.
local HIDES = 3
local CLEAR = 0.6

local NobodyThere = {
	borrow = {
		ring = { hero = "InvisibleHero", piece = "shellFloor", scale = 0.95 },
		dome = { hero = "InvisibleHero", piece = "shell", scale = 0.72 },
		floor = { hero = "InvisibleHero", piece = "shellFloor", scale = 1.15 },
		shimmer = { hero = "InvisibleHero", piece = "shimmer", scale = 0.29 },
		seed = { hero = "InvisibleHero", piece = "seed", scale = 1 },
	},
	word = "NOW YOU DON'T!",
	color = Color3.fromRGB(110, 232, 255),
}

function NobodyThere.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "NobodyThere", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "NobodyThereGround", 2.4)
	local hero = scene.hero
	local shields = GearScene.contacts(scene, SHIELD)

	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 1.05)
	end, 0.75, 0, RISE_AT + RISE + 0.1, { from = 0.5, zIndex = 8 })

	-- The ring runs up it, and it's gone.
	local ring = pieces.ring
	if ring then
		FighterScene.after(holder, RISE_AT, function()
			for echo = 0, 2 do
				local label = FighterScene.image("Rise", ring, 7 - echo, holder)
				label.ImageTransparency = 0.3 * echo
				PetScene.every(label, RISE, function(t: number)
					local share = PetScene.smooth((t - 0.04 * echo) / (RISE - 0.08))
					label.Position = FighterScene.on(hero, Vector2.new(0, 1.1 * share))
				end)
				task.delay(RISE, label.Destroy, label)
			end
		end)
	end
	FighterScene.after(holder, RISE_AT + 0.05, function()
		scene.fade(CLEAR, HIDES)
	end)
	PetScene.popOn(holder, "Seed", pieces.seed, function()
		return FighterScene.on(hero, Vector2.new(0, 1.1))
	end, RISE_AT + RISE, { from = 0.4, to = 1.5, time = 0.3, zIndex = 8 })
	FighterScene.after(holder, RISE_AT + RISE, function()
		GearScene.landStep(scene, HIDE)
		GearScene.landStep(scene, HEAL)
		scene.word(GearScene.around(hero, 0, 1.3))
	end)

	-- A dome over every hero.
	for index, at in PetScene.byDistance(shields, hero.feet, DOME_FIRST, DOME_LAST) do
		local contact = shields[index]
		local spot = contact.spot
		local function floor(): UDim2
			return spot.feet + UDim2.fromScale(0, 0.012)
		end
		GearScene.hold(ground, "Floor", pieces.floor, floor, at, DOME_END - at, {
			from = 0.2,
			fade = 0.4,
			zIndex = 4,
		})
		GearScene.hold(holder, "Dome", pieces.dome, floor, at, DOME_END - at, {
			from = 1.5,
			fade = 0.4,
			anchor = Vector2.new(0.5, 0.96),
			zIndex = 5,
		})
		GearScene.hold(holder, "Shimmer", pieces.shimmer, floor, at + 0.14, 0.34, {
			from = 0.9,
			fade = 0.24,
			anchor = Vector2.new(0.5, 0.96),
			zIndex = 6,
		})
		PetScene.popOn(holder, "Seed", pieces.seed, function()
			return FighterScene.on(spot, Vector2.new(0, 1.2))
		end, at + 0.1, { from = 0.2, to = 0.9, time = 0.28, zIndex = 7 })
		FighterScene.after(holder, at + 0.1, contact.land)
	end
end

return NobodyThere
