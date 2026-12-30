--!strict
-- Overseer Warplate: Hunter Protocol (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). Three plates of purple light fly in from the left, the right and above, and lock round the
-- wearer one after another (the Taunt with the first, the Guard with the last). The core on its chest
-- flares as they close (the energy), and the plates hum there a while. Pieces: the warplate's own picture;
-- the ascended Exudos's side and top plates, seal and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When each plate leaves and how long it flies; they hold until OPEN_AT.
local PLATES = {
	{ piece = "left", x = -0.62, y = 0.02, fromX = -2.4, fromY = 0.1, at = 0.14 },
	{ piece = "right", x = 0.62, y = 0.02, fromX = 2.4, fromY = 0.1, at = 0.28 },
	{ piece = "top", x = 0, y = 0.74, fromX = 0, fromY = 2.4, at = 0.42 },
}
local FLIGHT = 0.16
local LOCK_AT = 0.58
local OPEN_AT = 1.65
local TAUNT, GUARD, ENERGY = 1, 2, 3

local HunterProtocol = {
	borrow = {
		left = { hero = "ExudosHero_A", piece = "left", scale = 0.82 },
		right = { hero = "ExudosHero_A", piece = "right", scale = 0.82 },
		top = { hero = "ExudosHero_A", piece = "top", scale = 0.62 },
		seal = { hero = "ExudosHero_A", piece = "seal", scale = 0.62 },
		star = { hero = "ExudosHero_A", piece = "star", scale = 0.7 },
	},
	word = "TRIPLE LOCK!",
	color = Color3.fromRGB(232, 120, 255),
}

function HunterProtocol.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "HunterProtocol", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "HunterProtocolGround", 2.4)
	local hero = scene.hero
	local function chest(): UDim2
		return GearScene.around(hero, 0, 0.06)
	end

	GearScene.wash(ground, Color3.fromRGB(44, 10, 66), 0.62, 0, 1.1)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 0.1)
	end, 0.85, 0, LOCK_AT + 0.1, { from = 0.5, zIndex = 5 })

	for index, plate in PLATES do
		local piece = pieces[plate.piece]
		if piece then
			FighterScene.after(holder, plate.at, function()
				local label = FighterScene.image("Plate", piece, 7, holder)
				local lasts = OPEN_AT - plate.at
				PetScene.every(label, lasts, function(t: number)
					-- In fast, with a small bounce as it locks; then it breathes with the others.
					local share = math.min(1, t / FLIGHT)
					local way = 1 - (1 - share) ^ 2
					local breath = if t > FLIGHT then 0.03 * math.sin((plate.at + t) * 9) else 0
					local out = 1 + breath
					label.Position = GearScene.around(
						hero,
						(plate.fromX + (plate.x - plate.fromX) * way) * out,
						(plate.fromY + (plate.y - plate.fromY) * way) * out
					)
				end)
				FighterScene.fade(label, 0.3, lasts - 0.3)
				task.delay(lasts, label.Destroy, label)
			end)
		end
		-- A spark where it locks.
		PetScene.popOn(holder, "Spark", pieces.star, function()
			return GearScene.around(hero, plate.x, plate.y)
		end, plate.at + FLIGHT, { from = 0.2, to = 0.75, time = 0.26, rotation = 45 * index, zIndex = 8 })
	end
	FighterScene.after(holder, PLATES[1].at + FLIGHT, function()
		GearScene.landStep(scene, TAUNT)
	end)

	-- Locked: the core flares.
	FighterScene.after(holder, LOCK_AT, function()
		scene.attackPose(0.35)
		GearScene.landStep(scene, GUARD)
		GearScene.landStep(scene, ENERGY)
		scene.word(GearScene.around(hero, 0, 1.25))
	end)
	PetScene.popOn(holder, "Flare", pieces.star, chest, LOCK_AT, { from = 0.4, to = 1.7, time = 0.4, zIndex = 6 })
	GearScene.hold(holder, "Core", pieces.seal, chest, LOCK_AT, OPEN_AT - LOCK_AT, {
		from = 1.8,
		to = 0.8,
		fade = 0.5,
		spin = 90,
		zIndex = 6,
	})
end

return HunterProtocol
