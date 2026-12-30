--!strict
-- Supergamma Armor: Boiling Over (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The armor's seams give: steam shoots out of both sides of the wearer in jets, once, twice,
-- three times, and each time it glows hotter. With the third it boils over: fire blows up behind it, a
-- burning ring runs out along the ground, and flames burn on at both its sides (the Might and the Haste).
-- Pieces: the armor's own picture; Red Angry Hero's blast, jets, ring and star; Invincible Dog's puff, for
-- the steam.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When the steam goes, and how hot the wearer is by then; the last one is when it boils over.
local JETS = {
	{ at = 0.14, color = Color3.fromRGB(255, 214, 190) },
	{ at = 0.36, color = Color3.fromRGB(255, 176, 132) },
	{ at = 0.58, color = Color3.fromRGB(255, 138, 84) },
}
local GLOW = 1.2
local MIGHT, HASTE = 1, 2
-- The steam's puffs: how many a jet, how far they get (hero heights) and how long they last.
local PUFFS = 5
local REACH = 1.05
local PUFF_TIME = 0.5

local BoilingOver = {
	borrow = {
		puff = { pet = "InvincibleDog", piece = "puff", scale = 0.95 },
		blast = { hero = "RedAngryHeroHero", piece = "eruption", scale = 0.95 },
		jets = { hero = "RedAngryHeroHero", piece = "jets", scale = 0.62 },
		ring = { hero = "RedAngryHeroHero", piece = "ring", scale = 0.95 },
		star = { hero = "RedAngryHeroHero", piece = "star", scale = 0.7 },
	},
	word = "TSSSS-FWOOM!",
	color = Color3.fromRGB(255, 132, 44),
}

function BoilingOver.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BoilingOver", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "BoilingOverGround", 2.4)
	local hero = scene.hero
	local boil = JETS[#JETS].at

	GearScene.popIcon(holder, scene, function()
		-- It rattles like the lid of a pot.
		local shake = 0.02 * math.sin(os.clock() * 70)
		return GearScene.around(hero, shake, 1.08)
	end, 0.75, 0, boil + 0.1, { from = 0.5, zIndex = 8 })

	for turn, jet in JETS do
		FighterScene.after(holder, jet.at, function()
			scene.tint(jet.color, GLOW)
		end)
		-- A line of puffs out of each shoulder, up and away, thinning as they go.
		for _, side in { -1, 1 } do
			for index = 1, PUFFS do
				local piece = pieces.puff
				if piece == nil then
					continue
				end
				FighterScene.after(holder, jet.at + 0.025 * index, function()
					local label = FighterScene.image("Steam", piece, 6, holder)
					local start = GearScene.around(hero, side * 0.22, 0.24)
					local reach = REACH * (0.55 + 0.45 * index / PUFFS) * (0.7 + 0.15 * turn)
					FighterScene.grow(label, 0.35, 0.8 + 0.12 * index, PUFF_TIME)
					FighterScene.fade(label, PUFF_TIME * 0.6, PUFF_TIME * 0.4)
					PetScene.every(label, PUFF_TIME, function(t: number)
						local share = 1 - (1 - t / PUFF_TIME) ^ 2
						label.Position = start
							+ UDim2.fromScale(
								side * reach * share * GearScene.HERO_HEIGHT * 9 / 16,
								-(0.35 * share + 0.25 * share * share) * reach * GearScene.HERO_HEIGHT
							)
						label.Rotation = side * 25 * share
					end)
					task.delay(PUFF_TIME, label.Destroy, label)
				end)
			end
		end
	end

	-- It boils over.
	FighterScene.after(holder, boil, function()
		scene.attackPose(0.4)
		scene.word(GearScene.around(hero, 0, 1.4))
		GearScene.landStep(scene, MIGHT)
		GearScene.landStep(scene, HASTE)
	end)
	PetScene.popOn(holder, "Star", pieces.star, function()
		return GearScene.around(hero, 0, 0.05)
	end, boil, { from = 0.4, to = 1.5, time = 0.34, zIndex = 7 })
	GearScene.hold(ground, "Ring", pieces.ring, function()
		return hero.feet
	end, boil, 0.7, { from = 0.2, to = 1.25, fade = 0.45, zIndex = 4 })
	GearScene.hold(ground, "Blast", pieces.blast, function()
		return hero.feet + UDim2.fromScale(0, 0.014)
	end, boil, 0.75, { from = 0.25, to = 1.1, fade = 0.4, anchor = Vector2.new(0.5, 1), zIndex = 5 })
	for _, side in { -1, 1 } do
		GearScene.hold(holder, "Jets", pieces.jets, function()
			-- They lick up and down.
			local foot = GearScene.around(hero, side * 0.42, 0).X.Scale
			return UDim2.fromScale(foot, hero.feet.Y.Scale + 0.014 + 0.004 * math.sin(os.clock() * 22 + side))
		end, boil + 0.05, 1.05, { from = 0.3, to = 0.62, fade = 0.4, anchor = Vector2.new(0.5, 1), zIndex = 7 })
	end
end

return BoilingOver
