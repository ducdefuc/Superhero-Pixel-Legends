--!strict
-- Crown of Polarity: Iron Storm (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3 2026-12-29).
-- The crown rises and violet field rings spread from it over the screen. Every scrap of metal in the room
-- answers: beams, plates and bent bars come in from the edges, turning, and slam into the enemies one after
-- another (the eight hits). As the last one lands, the field flares over the whole line (the Armor Break).
-- Pieces: the crown's own picture; Professor Magnet's scraps, field ring, spark and flare.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The first scrap arrives at FIRST, the others GAP apart; each flies for FLIGHT.
local FIRST = 0.5
local GAP = 0.085
local FLIGHT = 0.34
local STRIKES = 8
local BREAK = 9
local SCRAPS = { "scrapA", "scrapF", "scrapC", "girder", "scrapE", "scrapB", "scrapH", "scrapG" }
-- Where they come in from, round the edges of the screen (canvas).
local EDGES = {
	UDim2.fromScale(0.35, -0.15),
	UDim2.fromScale(1.12, 0.3),
	UDim2.fromScale(0.62, -0.15),
	UDim2.fromScale(-0.12, 0.2),
	UDim2.fromScale(1.1, 0.02),
	UDim2.fromScale(0.85, -0.15),
	UDim2.fromScale(0.1, -0.12),
	UDim2.fromScale(1.12, 0.5),
}

local IronStorm = {
	borrow = {
		scrapA = { hero = "ProfessorMagnetSecret", piece = "scrapA" },
		scrapB = { hero = "ProfessorMagnetSecret", piece = "scrapB" },
		scrapC = { hero = "ProfessorMagnetSecret", piece = "scrapC" },
		scrapE = { hero = "ProfessorMagnetSecret", piece = "scrapE" },
		scrapF = { hero = "ProfessorMagnetSecret", piece = "scrapF" },
		scrapG = { hero = "ProfessorMagnetSecret", piece = "scrapG" },
		scrapH = { hero = "ProfessorMagnetSecret", piece = "scrapH" },
		girder = { hero = "ProfessorMagnetSecret", piece = "girder", scale = 0.75 },
		ring = { hero = "ProfessorMagnetSecret", piece = "fieldRing", scale = 0.6 },
		spark = { hero = "ProfessorMagnetSecret", piece = "spark", scale = 2.6 },
		flare = { hero = "ProfessorMagnetSecret", piece = "flare", scale = 0.5 },
	},
	word = "KLANG-A-LANG!",
	color = Color3.fromRGB(196, 116, 255),
}

function IronStorm.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "IronStorm", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "IronStormGround", 2.6)
	local last = FIRST + GAP * (STRIKES - 1)
	local function crown(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.5))
	end

	scene.attackPose(0.4)
	GearScene.wash(ground, Color3.fromRGB(34, 10, 58), 0.55, 0, last + 0.4)
	GearScene.popIcon(holder, scene, crown, 0.8, 0, last + 0.2, { from = 0.4, zIndex = 8 })
	for index = 0, 2 do
		PetScene.popOn(holder, "Field", pieces.ring, crown, 0.08 + 0.16 * index, {
			from = 0.15,
			to = 1 + 0.5 * index,
			time = 0.6,
			rotation = 30 * index,
			zIndex = 3,
		})
	end

	local middle: { GearScene.Contact } = GearScene.contacts(scene, BREAK)
	for index = 1, STRIKES do
		local contact = GearScene.contacts(scene, index)[1]
		local arrives = FIRST + GAP * (index - 1)
		local scrap = pieces[SCRAPS[index]]
		local from = EDGES[index]
		local function to(): UDim2
			return if contact
				then FighterScene.on(contact.spot, Vector2.new(0, 0.5))
				else GearScene.middleOf(scene, middle)
		end
		if scrap then
			FighterScene.after(holder, arrives - FLIGHT, function()
				local label = FighterScene.image("Scrap", scrap, 7, holder)
				PetScene.every(label, FLIGHT, function(t: number)
					-- Drawn in along the field: slow at first, then pulled, and bowed upward.
					local share = (t / FLIGHT) ^ 2
					label.Position = FighterScene.lerp(from, to(), share)
						- UDim2.fromScale(0, 0.1 * math.sin(share * math.pi))
					label.Rotation = 400 * share
				end)
				FighterScene.after(holder, FLIGHT, function()
					label.Rotation = 30 * index
					FighterScene.tween(
						label,
						0.3,
						{ ImageTransparency = 1, Position = to() + UDim2.fromScale(0, 0.05) }
					)
				end)
				FighterScene.after(holder, FLIGHT + 0.3, function()
					label:Destroy()
				end)
			end)
		end
		PetScene.popOn(holder, "Spark", pieces.spark, to, arrives, {
			from = 0.3,
			to = 1.1,
			time = 0.24,
			rotation = 45 * index,
			zIndex = 9,
		})
		if contact then
			FighterScene.after(holder, arrives, contact.land)
		end
	end
	FighterScene.after(holder, FIRST + GAP * 2, function()
		scene.word(GearScene.middleOf(scene, middle) - UDim2.fromScale(0, 0.24))
	end)
	for _, contact in middle do
		local spot = contact.spot
		PetScene.popOn(holder, "Flare", pieces.flare, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, last + 0.08, { from = 0.3, to = 1, time = 0.45, zIndex = 6 })
		FighterScene.after(holder, last + 0.1, contact.land)
	end
end

return IronStorm
