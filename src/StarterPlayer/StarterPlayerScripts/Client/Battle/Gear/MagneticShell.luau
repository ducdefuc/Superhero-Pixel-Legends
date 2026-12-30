--!strict
-- Magnetic Sovereign Armor: Magnetic Shell (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). Field lines arch out of the wearer to every hero, nearest first, and close round each one in
-- a ring. Plates of metal ride along them and hang on the field, turning slowly (the Guard and the
-- Shield), until it lets them go and they drop. Pieces: the armor's own picture; Professor Magnet's field
-- ring, plates and flare.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene
type Spot = FighterScene.Spot

-- The first line leaves at PULL_AT, the last hero's by PULL_LAST; a line takes REACH to get there, and the
-- plates hang until DROP_AT.
local PULL_AT = 0.22
local PULL_LAST = 0.5
local REACH = 0.2
local DROP_AT = 1.65
local GUARD, SHIELD = 1, 2
-- A field line: its dots, how high it arches (canvas heights) and how big a dot is.
local DOTS = 16
local LIFT = 0.17
local DOT = 0.014
local FIELD = { Color3.fromRGB(196, 96, 255), Color3.fromRGB(238, 200, 255) }
-- Where the plates hang round a hero (hero heights from its middle), and which.
local PLATES = {
	{ piece = "plateA", x = -0.52, y = 0.12 },
	{ piece = "plateB", x = 0.52, y = 0.18 },
	{ piece = "plateC", x = 0.02, y = 0.66 },
	{ piece = "plateD", x = 0.3, y = -0.34 },
}

local MagneticShell = {
	borrow = {
		ring = { hero = "ProfessorMagnet", piece = "fieldRing", scale = 0.31 },
		plateA = { hero = "ProfessorMagnet", piece = "scrapE", scale = 0.55 },
		plateB = { hero = "ProfessorMagnet", piece = "scrapD", scale = 0.6 },
		plateC = { hero = "ProfessorMagnet", piece = "scrapF", scale = 0.6 },
		plateD = { hero = "ProfessorMagnet", piece = "scrapC", scale = 0.55 },
		flare = { hero = "ProfessorMagnet", piece = "flare", scale = 0.4 },
	},
	word = "VWOMMMM!",
	color = Color3.fromRGB(206, 122, 255),
}

-- A line of light from the wearer over to `spot`, dot by dot.
local function fieldLine(holder: Frame, from: Spot, spot: Spot, at: number)
	for index = 1, DOTS do
		local share = index / DOTS
		FighterScene.after(holder, at + REACH * share, function()
			local dot = Instance.new("Frame")
			dot.Name = "Field"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.BackgroundColor3 = FIELD[index % #FIELD + 1]
			dot.BorderSizePixel = 0
			dot.Size = UDim2.fromScale(DOT * 9 / 16, DOT)
			dot.ZIndex = 5
			dot.Parent = holder
			PetScene.every(dot, 0.7, function(t: number)
				local point = FighterScene.lerp(GearScene.around(from, 0, 0.3), GearScene.around(spot, 0, 0.3), share)
				-- It hums: the arch swells and sinks a little.
				local lift = LIFT * (1 + 0.08 * math.sin(t * 24))
				dot.Position = point - UDim2.fromScale(0, lift * 4 * share * (1 - share))
			end)
			FighterScene.tweenLater(0.35, dot, 0.35, { BackgroundTransparency = 1 })
			task.delay(0.7, dot.Destroy, dot)
		end)
	end
end

function MagneticShell.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "MagneticShell", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "MagneticShellGround", 2.6)
	local hero = scene.hero
	local contacts = GearScene.contacts(scene, GUARD)
	local function over(): UDim2
		return GearScene.around(hero, 0, 1.05)
	end

	scene.attackPose(0.45)
	GearScene.wash(ground, Color3.fromRGB(38, 12, 66), 0.62, 0, 1.4)
	GearScene.popIcon(holder, scene, over, 0.75, 0, 0.8, { from = 0.4, zIndex = 8 })
	PetScene.popOn(holder, "Flare", pieces.flare, over, 0.12, { from = 0.3, to = 1.3, time = 0.35, zIndex = 7 })
	FighterScene.after(holder, PULL_AT + REACH, function()
		scene.word(GearScene.teamGround() - UDim2.fromScale(0, 0.5))
	end)

	for index, at in PetScene.byDistance(contacts, hero.feet, PULL_AT, PULL_LAST) do
		local contact = contacts[index]
		local spot = contact.spot
		local closes = at + REACH
		local far = math.abs(spot.feet.X.Scale - hero.feet.X.Scale) > 0.01
			or math.abs(spot.feet.Y.Scale - hero.feet.Y.Scale) > 0.01
		if far then
			fieldLine(holder, hero, spot, at)
		end
		GearScene.hold(holder, "Ring", pieces.ring, function()
			return GearScene.around(spot, 0, 0.06)
		end, closes - 0.04, DROP_AT - closes, { from = 1.7, fade = 0.35, spin = 120, zIndex = 5 })
		for number, plate in PLATES do
			local piece = pieces[plate.piece]
			if piece == nil then
				continue
			end
			FighterScene.after(holder, at + 0.03 * number, function()
				local label = FighterScene.image("Plate", piece, 7, holder)
				local hangs = DROP_AT - at - 0.03 * number
				local lasts = hangs + 0.25
				PetScene.every(label, lasts, function(t: number)
					local share = PetScene.smooth(t / REACH)
					local place = GearScene.around(spot, plate.x, plate.y + 0.035 * math.sin(t * 5 + number * 1.7))
					local point = FighterScene.lerp(over(), place, share)
					if far then
						point -= UDim2.fromScale(0, LIFT * 2 * share * (1 - share))
					end
					-- Let go, it falls.
					local falls = math.max(0, t - hangs)
					label.Position = point + UDim2.fromScale(0, 1.6 * falls * falls)
					label.Rotation = 200 * (1 - share) + 7 * math.sin(t * 4 + number) + 240 * falls
				end)
				FighterScene.fade(label, 0.25, hangs)
				task.delay(lasts, label.Destroy, label)
			end)
		end
		FighterScene.after(holder, closes, function()
			GearScene.landWith(scene, contact, { SHIELD })
		end)
	end
	-- Anyone only the shield reaches.
	FighterScene.after(holder, PULL_LAST + REACH + 0.05, function()
		GearScene.landStep(scene, SHIELD)
	end)
end

return MagneticShell
