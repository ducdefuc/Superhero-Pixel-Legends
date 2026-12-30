--!strict
-- Eternity's Edge: The Final Hour (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). A great clock face opens behind the enemies and twelve blades of light stand on its numbers,
-- points inward. They strike one after another round the dial, faster and faster, and with the twelfth
-- everything lands: each enemy is hit as its hour comes (the hit), the dial bursts, and its light goes to
-- the heroes (the energy). Pieces: the sword's own picture; the ascended Conqueror's dial, core, burst and
-- hit; the Conqueror's glint.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The dial opens at OPEN_AT; the blades show, one a STAND; the first strikes at FIRST, the last at LAST.
local OPEN_AT = 0.04
local STAND = 0.02
local FIRST = 0.48
local LAST = 1.15
local HOURS = 12
local STRIKE = 1
local ENERGY = 2
-- How far from the dial's middle the blades stand (canvas heights), and how tall one is (hero heights).
local RADIUS = 0.3
local BLADE = 0.62
local FLIGHT = 0.12
local ASPECT = 16 / 9
-- The picture's sword points up and to the right.
local PICTURE_TURN = 45

local TheFinalHour = {
	borrow = {
		dial = { hero = "Conqueror_A", piece = "dial", scale = 1.75 },
		core = { hero = "Conqueror_A", piece = "core", scale = 0.9 },
		burst = { hero = "Conqueror_A", piece = "burst", scale = 1.6 },
		flash = { hero = "Conqueror", piece = "flash", scale = 0.85 },
		glint = { hero = "Conqueror", piece = "glint", scale = 1.6 },
	},
	word = "DONNNNG!",
	color = Color3.fromRGB(150, 236, 255),
}

function TheFinalHour.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TheFinalHour", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "TheFinalHourGround", 2.8)
	local contacts = GearScene.contacts(scene, STRIKE)
	local middle = GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.06)
	-- When hour `index` strikes: the gaps shrink on the way round.
	local function strikes(index: number): number
		local share = (index - 1) / (HOURS - 1)
		return FIRST + (LAST - FIRST) * (1 - (1 - share) ^ 1.5)
	end

	scene.attackPose(0.35)
	GearScene.wash(ground, Color3.fromRGB(14, 8, 44), 0.35, 0, LAST + 0.4)
	local dial = pieces.dial
	if dial then
		FighterScene.after(ground, OPEN_AT, function()
			local label = FighterScene.image("Dial", dial, 4, ground)
			label.Position = middle
			FighterScene.grow(label, 0.2, 1, 0.2, Enum.EasingStyle.Back)
			PetScene.every(label, LAST - OPEN_AT, function(t: number)
				label.Rotation = 30 * PetScene.smooth(t / (LAST - OPEN_AT))
			end)
			FighterScene.after(ground, LAST - OPEN_AT, function()
				FighterScene.tween(label, 0.3, { ImageTransparency = 1 })
			end)
		end)
	end

	for index = 1, HOURS do
		-- One o'clock first, twelve last.
		local angle = math.rad(30 * index)
		local out = UDim2.fromScale(math.sin(angle) * RADIUS / ASPECT, -math.cos(angle) * RADIUS)
		local shows = OPEN_AT + 0.1 + STAND * index
		local at = strikes(index)
		FighterScene.after(holder, shows, function()
			local blade = GearScene.prop(holder, scene, BLADE, 6)
			if blade == nil then
				return
			end
			blade.Rotation = 30 * index + 180 - PICTURE_TURN
			blade.Position = middle + out
			FighterScene.grow(blade, 0.3, 1, 0.12, Enum.EasingStyle.Back)
			local flies = math.max(at - shows - FLIGHT, 0)
			-- It draws back a little, then goes in.
			local back = middle + UDim2.fromScale(out.X.Scale * 1.12, out.Y.Scale * 1.12)
			FighterScene.tweenLater(math.max(flies - 0.08, 0), blade, 0.08, { Position = back })
			FighterScene.tweenLater(
				flies,
				blade,
				FLIGHT,
				{ Position = middle + UDim2.fromScale(out.X.Scale * 0.12, out.Y.Scale * 0.12) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FighterScene.after(holder, flies + FLIGHT, function()
				FighterScene.tween(blade, 0.12, { ImageTransparency = 1 })
			end)
			FighterScene.after(holder, flies + FLIGHT + 0.13, function()
				blade:Destroy()
			end)
		end)
		FighterScene.pop(holder, "Strike", pieces.core, middle, at, {
			from = 0.4,
			to = 0.7 + 0.03 * index,
			time = 0.16,
			rotation = 30 * index,
			zIndex = 7,
		})
	end

	-- Each enemy's hour, spread round the dial; the last enemy's is the twelfth.
	for index, contact in contacts do
		local spot = contact.spot
		local at = strikes(math.max(1, math.round(HOURS * index / #contacts)))
		PetScene.popOn(holder, "Flash", pieces.flash, function()
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end, at, { from = 0.3, to = 1, time = 0.3, rotation = 30 * index, zIndex = 9 })
		FighterScene.after(holder, at, contact.land)
	end
	FighterScene.after(holder, LAST, function()
		scene.word(middle - UDim2.fromScale(0, 0.33))
	end)
	FighterScene.pop(holder, "Burst", pieces.burst, middle, LAST, { from = 0.3, to = 1.1, time = 0.45, zIndex = 8 })

	-- The light goes to the heroes.
	for index, contact in GearScene.contacts(scene, ENERGY) do
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.6))
		end
		local leaves = LAST + 0.08 + 0.05 * (index - 1)
		PetScene.arc(holder, "Light", pieces.glint, middle, chest, 0.14, 0.34, leaves, 180)
		PetScene.popOn(
			holder,
			"Glint",
			pieces.glint,
			chest,
			leaves + 0.3,
			{ from = 0.4, to = 1.6, time = 0.35, zIndex = 8 }
		)
		FighterScene.after(holder, leaves + 0.32, contact.land)
	end
end

return TheFinalHour
