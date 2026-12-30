--!strict
-- Poleshift Blade: Crush the Field (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The blade stands in the ground in the middle of the line and its orb opens in violet rings.
-- Girders slam in from both sides and close on the enemies (the hit and the Stun, early, since the Stun
-- starts the moment the ability fires), and burst apart. Pieces: the blade's own picture; Professor
-- Magnet's girder, bent bar, field ring, flare and shatter.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The blade is in the ground at STAND_AT; the walls leave at LEAVE and meet at LAND_AT.
local STAND_AT = 0.1
local LEAVE = 0.12
local LAND_AT = 0.36
local GONE_AT = 0.85
local STRIKE = 1
local STUN = 2
local BLADE_HEIGHT = 1.5
local POINT_DOWN = 135
-- The girders of one wall: how far up each is (canvas heights), and its turn.
local WALL = { { up = 0.03, turn = 12 }, { up = 0.11, turn = -16 }, { up = 0.19, turn = 8 } }
-- How far out the walls start past the ends of the line, and how far apart they stop (canvas widths).
local OUT = 0.28

local CrushTheField = {
	borrow = {
		girder = { hero = "ProfessorMagnetSecret", piece = "girder", scale = 0.85 },
		ring = { hero = "ProfessorMagnetSecret", piece = "fieldRing", scale = 0.55 },
		flare = { hero = "ProfessorMagnetSecret", piece = "flare", scale = 0.95 },
		shatter = { hero = "ProfessorMagnetSecret", piece = "shatter", scale = 0.9 },
		scrap = { hero = "ProfessorMagnetSecret", piece = "scrapD", scale = 0.6 },
		spark = { hero = "ProfessorMagnetSecret", piece = "spark", scale = 2.4 },
	},
	word = "KRUNNNCH!",
	color = Color3.fromRGB(208, 112, 255),
}

function CrushTheField.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "CrushTheField", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "CrushTheFieldGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local foot = GearScene.footOf(scene, contacts)
	local orb = foot - UDim2.fromScale(0, 0.2)
	local half = GearScene.lineWidth(contacts) / 2

	scene.attackPose(0.35)
	GearScene.wash(ground, Color3.fromRGB(30, 8, 52), 0.5, 0, GONE_AT + 0.2)
	local blade = GearScene.prop(holder, scene, BLADE_HEIGHT, 6)
	if blade then
		blade.Rotation = POINT_DOWN
		PetScene.every(blade, GONE_AT, function(t: number)
			local fall = math.clamp(t / STAND_AT, 0, 1)
			blade.Position = foot - UDim2.fromScale(0, 0.11 + 0.5 * (1 - fall * fall))
		end)
		FighterScene.tweenLater(GONE_AT - 0.25, blade, 0.25, { ImageTransparency = 1 })
		FighterScene.after(holder, GONE_AT, function()
			blade:Destroy()
		end)
	end
	for index = 0, 1 do
		-- The rings close in on the orb: it pulls.
		FighterScene.pop(holder, "Pull", pieces.ring, orb, STAND_AT + 0.09 * index, {
			from = 1.5,
			to = 0.35,
			time = 0.3,
			rotation = 45 * index,
			zIndex = 4,
		})
	end

	local girder = pieces.girder
	if girder then
		for side = -1, 1, 2 do
			for index, bar in WALL do
				FighterScene.after(holder, LEAVE, function()
					local label = FighterScene.image("Girder", girder, 7, holder)
					local y = foot.Y.Scale - bar.up
					local far = foot.X.Scale + side * (half + OUT)
					local near = foot.X.Scale + side * (0.03 + 0.012 * (index % 2))
					local time = LAND_AT - LEAVE
					PetScene.every(label, time, function(t: number)
						local share = (t / time) ^ 2
						label.Position = UDim2.fromScale(far + (near - far) * share, y)
						label.Rotation = bar.turn * side + 160 * side * (1 - share)
					end)
					FighterScene.after(holder, time + 0.12, function()
						-- They drop where they met.
						FighterScene.tween(label, 0.3, {
							Position = UDim2.fromScale(near + side * 0.03, foot.Y.Scale),
							Rotation = 70 * side,
							ImageTransparency = 1,
						}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					end)
					FighterScene.after(holder, time + 0.45, function()
						label:Destroy()
					end)
				end)
			end
		end
	end

	FighterScene.after(holder, LAND_AT, function()
		scene.word(foot - UDim2.fromScale(0, 0.38))
		for _, contact in contacts do
			GearScene.landWith(scene, contact, { STUN })
		end
	end)
	FighterScene.pop(holder, "Flare", pieces.flare, orb, LAND_AT, { from = 0.3, to = 1.1, time = 0.36, zIndex = 9 })
	FighterScene.pop(holder, "Shatter", pieces.shatter, foot + UDim2.fromScale(0, 0.015), LAND_AT + 0.04, {
		from = 0.4,
		to = 1.1,
		time = 0.5,
		zIndex = 5,
		anchor = Vector2.new(0.5, 1),
	})
	for index, contact in contacts do
		local spot = contact.spot
		PetScene.popOn(holder, "Spark", pieces.spark, function()
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end, LAND_AT, { from = 0.4, to = 1.2, time = 0.28, rotation = 40 * index, zIndex = 9 })
	end
	for index = -3, 3 do
		if index ~= 0 then
			local to = foot + UDim2.fromScale(0.05 * index, 0.01)
			FighterScene.arc(holder, "Scrap", pieces.scrap, orb, to, 0.12, 0.5, LAND_AT + 0.05, 200 * index)
		end
	end
end

return CrushTheField
