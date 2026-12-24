--!strict
-- Crimson Overlord Armor: Crimson Curtain (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- Act 2 2026-12-24). The armor shows over the wearer, and a curtain of its red and gold plates
-- unrolls from the top of the screen in front of the team, row over row, down to the floor
-- (KLAK-A-KLANG!). A gold star flares on it for each hero, front to back, as they get the Guard and
-- the Shield. Then it thins and hums there, a wave of light running down the plates, until the
-- wearer's Guard ends, and rolls back up. Pieces: the armor's own picture; Red Dynamo's plate, drawn
-- for this (tools/gear/draw_pieces.py); Star Hero's ascended star; Empathy Alien's sparkle.

local BattleConfig = require(game:GetService("ReplicatedStorage").Features.Battle.BattleConfig)
local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The rows drop from UNROLL_FROM, ROW_BEAT apart; the stars flare from STARS_FIRST to STARS_LAST.
local UNROLL_FROM = 0.1
local ROW_BEAT = 0.03
local STARS_FIRST = 0.5
local STARS_LAST = 0.8
-- It stands while the Guard lasts: at least until HUM_FROM, and never past LONGEST (the Guard is 4 s
-- of battle time, so less on a faster battle).
local HUM_FROM = 1.1
local LONGEST = 4.6
local GUARD = 1
local SHIELD = 2
-- Its plates: columns from the far side of the ground to the near one, each a step left and down.
local COLUMNS = 3
local COLUMN_STEP = Vector2.new(-0.03, 0.05)
local ROW_STEP = 0.066
-- The far column's middle, this far in front of the first hero's place (so no hero stands behind it),
-- and where its last row hangs over the ground's far edge.
local AHEAD = 0.125
local HEM = 0.035
local TOP = -0.03
-- How see-through the plates are while it hums, and how much the wave of light changes that.
local HUM_SHOW = 0.62
local HUM_WAVE = 0.2
local ARMOR_HEIGHT = 0.75

local CrimsonCurtain = {
	borrow = {
		plate = { enemy = "RedDynamo", piece = "plate", scale = 0.9 },
		star = { hero = "StarHero_A", piece = "star", scale = 0.62 },
		sparkle = { hero = "EmpathyAlien", piece = "sparkle", scale = 0.7 },
	},
	word = "KLAK-A-KLANG!",
	color = Color3.fromRGB(255, 196, 72),
}

function CrimsonCurtain.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "CrimsonCurtain", LONGEST + 1)
	local hero = scene.hero
	local farEdge = GearScene.teamGround().Y.Scale
	local middleX = BattleConfig.HERO_HOME_X[1] / BattleConfig.ARENA_WIDTH + AHEAD

	-- The armor lights up on the wearer.
	scene.attackPose(0.4)
	GearScene.popIcon(holder, scene, function()
		return FighterScene.on(hero, Vector2.new(0, 0.55))
	end, ARMOR_HEIGHT, 0, 0.5, { from = 0.5, zIndex = 6 })

	-- The plates, top row first; each row tucks under the one above, like roof tiles.
	local plate = pieces.plate
	local plates: { { label: ImageLabel, row: number } } = {}
	local rows = 0
	if plate then
		for column = 1, COLUMNS do
			local x = middleX + (column - 1) * COLUMN_STEP.X
			local bottom = farEdge - HEM + (column - 1) * COLUMN_STEP.Y
			local count = math.ceil((bottom - TOP) / ROW_STEP)
			rows = math.max(rows, count)
			for row = 1, count do
				FighterScene.after(holder, UNROLL_FROM + (row - 1) * ROW_BEAT, function()
					local label = FighterScene.image("Plate", plate, column * 20 - row, holder)
					local y = bottom - (count - row) * ROW_STEP
					-- It drops into place out of the row above.
					label.Position = UDim2.fromScale(x, y - ROW_STEP)
					FighterScene.tween(label, ROW_BEAT * 3, { Position = UDim2.fromScale(x, y) }, Enum.EasingStyle.Back)
					table.insert(plates, { label = label, row = row })
				end)
			end
		end
	end
	local down = UNROLL_FROM + rows * ROW_BEAT
	FighterScene.after(holder, down, function()
		scene.word(UDim2.fromScale(middleX, farEdge - 0.32))
	end)

	-- A star on the curtain for each hero, and a glint on the hero as its guard goes up.
	local guards = GearScene.contacts(scene, GUARD)
	for index, at in PetScene.byDistance(guards, UDim2.fromScale(middleX, farEdge), STARS_FIRST, STARS_LAST) do
		local contact = guards[index]
		local spot = contact.spot
		local side = (index - (#guards + 1) / 2) * COLUMN_STEP.X
		PetScene.popOn(holder, "Star", pieces.star, function()
			return UDim2.fromScale(middleX + COLUMN_STEP.X + side, FighterScene.on(spot, Vector2.new(0, 0.7)).Y.Scale)
		end, at, { from = 0.2, to = 1, time = 0.5, rotation = index * 20, zIndex = 90 })
		PetScene.popOn(holder, "Glint", pieces.sparkle, function()
			return FighterScene.on(spot, Vector2.new(0.2, 0.7))
		end, at + 0.06, { from = 0.4, to = 1.2, time = 0.4, zIndex = 91 })
		task.delay(at, function()
			contact.land()
			GearScene.landOn(scene, SHIELD, contact.id)
		end)
	end

	-- It thins and hums until the Guard ends, then rolls up from the bottom.
	local rolled = false
	FighterScene.after(holder, HUM_FROM, function()
		PetScene.every(holder, LONGEST - HUM_FROM, function(t: number)
			if rolled then
				return
			end
			if t >= LONGEST - HUM_FROM or not scene.has("Guard") then
				rolled = true
				for _, each in plates do
					local delay = (rows - each.row) * ROW_BEAT * 0.6
					FighterScene.tweenLater(delay, each.label, 0.12, {
						ImageTransparency = 1,
						Position = each.label.Position - UDim2.fromScale(0, ROW_STEP),
					})
				end
				return
			end
			local eased = math.min(1, t / 0.3)
			for _, each in plates do
				local wave = math.max(0, math.sin(t * 5 - each.row * 0.55)) ^ 4
				each.label.ImageTransparency = eased * (HUM_SHOW - HUM_WAVE * wave)
			end
		end)
	end)
end

return CrimsonCurtain
