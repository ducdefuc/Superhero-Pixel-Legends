--!strict
-- Heart of the Deep: Wake the Deep (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The amulet's emerald opens like an eye. Then three waves of rock roll through the line from
-- the front, each higher than the last and with more green crystal in it, and strike every enemy as they
-- pass (a hit each; the Slow with the last). Pieces: the amulet's own picture; Mole Guy & Gaginto's glow,
-- burst, wide and tall crystals, crack and rocks.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When each wave leaves, how long it takes to cross, and what it's made of.
local WAVES = {
	{ at = 0.26, piece = "low", up = 0.8 },
	{ at = 0.56, piece = "middle", up = 0.95 },
	{ at = 0.88, piece = "high", up = 1.1 },
}
local CROSS = 0.36
-- How many times a wave comes up on its way, and how long each stands.
local CRESTS = 7
local STANDS = 0.34
local SLOW = 4

local WakeTheDeep = {
	borrow = {
		glow = { hero = "MoleGuyGagintoHero", piece = "glow", scale = 0.8 },
		low = { hero = "MoleGuyGagintoHero", piece = "burst", scale = 0.75 },
		middle = { hero = "MoleGuyGagintoHero", piece = "wide", scale = 0.75 },
		high = { hero = "MoleGuyGagintoHero", piece = "tall", scale = 1 },
		crack = { hero = "MoleGuyGagintoHero", piece = "crack", scale = 1 },
		rocks = { hero = "MoleGuyGagintoHero", piece = "rocks", scale = 0.6 },
	},
	word = "RUMMMBLE!",
	color = Color3.fromRGB(110, 232, 120),
}

function WakeTheDeep.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WakeTheDeep", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "WakeTheDeepGround", 2.8)
	local first = GearScene.contacts(scene, 1)
	local function amulet(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.5))
	end
	local last = WAVES[#WAVES].at + CROSS

	scene.attackPose(0.35)
	GearScene.wash(ground, Color3.fromRGB(8, 32, 18), 0.5, 0, last + 0.2)
	GearScene.popIcon(holder, scene, amulet, 0.85, 0, last, { from = 0.4, zIndex = 7 })
	-- The eye opens, and looks up again with every wave.
	for _, wave in WAVES do
		PetScene.popOn(holder, "Eye", pieces.glow, amulet, wave.at - 0.14, {
			from = 0.15,
			to = 1.2,
			time = 0.32,
			zIndex = 8,
		})
	end

	for number, wave in WAVES do
		FighterScene.after(holder, wave.at, function()
			local floor = GearScene.footOf(scene, first).Y.Scale + 0.018
			local from = UDim2.fromScale(FighterScene.on(scene.hero, Vector2.new(1, 0)).X.Scale, floor)
			local to = UDim2.fromScale(GearScene.pastLine(scene, first, 0, 0.05).X.Scale, floor)
			for index = 1, CRESTS do
				local share = (index - 0.5) / CRESTS
				local at = FighterScene.lerp(from, to, share)
				-- It swells as it goes, and rolls: each crest comes up as the one before it sinks.
				FighterScene.rise(
					holder,
					"Crest",
					pieces[wave.piece],
					at,
					CROSS * share,
					{ rise = 0.09, hold = 0.06, sink = STANDS - 0.15 },
					4 + number,
					wave.up * (0.6 + 0.4 * share)
				)
				if index % 2 == number % 2 then
					FighterScene.arc(
						holder,
						"Rocks",
						pieces.rocks,
						at - UDim2.fromScale(0, 0.05),
						at + UDim2.fromScale(0.04, 0),
						0.07 + 0.03 * number,
						0.4,
						CROSS * share,
						90
					)
				end
			end
			if number == 1 then
				for index = 1, 3 do
					FighterScene.pop(
						ground,
						"Crack",
						pieces.crack,
						FighterScene.lerp(from, to, (index - 0.5) / 3),
						CROSS * (index - 0.5) / 3,
						{ from = 0.4, to = 1, time = 1.5, zIndex = 2 }
					)
				end
			end
			local contacts = GearScene.contacts(scene, number)
			for index, passed in GearScene.passTimes(contacts, from, to, 0, CROSS) do
				local contact = contacts[index]
				FighterScene.after(holder, passed, function()
					contact.land()
					if number == #WAVES then
						GearScene.landOn(scene, SLOW, contact.id)
					end
				end)
			end
		end)
	end
	FighterScene.after(holder, WAVES[#WAVES].at + CROSS * 0.6, function()
		scene.word(GearScene.middleOf(scene, first) - UDim2.fromScale(0, 0.26))
	end)
end

return WakeTheDeep
