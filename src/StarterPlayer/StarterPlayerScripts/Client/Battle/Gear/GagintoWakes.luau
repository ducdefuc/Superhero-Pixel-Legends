--!strict
-- Scepter of the Underground: Gaginto Wakes (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The scepter strikes the ground, dust falls and the floor bulges in green cracks. Then jaws
-- of rock and crystal, one row out of the floor and one out of the dark above it, close on the whole line
-- and snap (the hit and the Stun; early, since the Stun starts the moment the ability fires), and sink away
-- again. Pieces: the scepter's own picture; the ascended Mole Guy & Gaginto's crown of rock, their crack,
-- dust, rocks, glow and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The floor cracks at CRACK_AT; the jaws close from CLOSE_AT and snap at SNAP_AT, then hold and go.
local CRACK_AT = 0.06
local CLOSE_AT = 0.2
local SNAP_AT = 0.4
local HOLD = 0.24
local GO = 0.22
local STRIKE = 1
local STUN = 2
-- How wide a tooth is (canvas widths, at most), and how far out the jaws start (canvas heights).
local TOOTH = 0.13
local OPEN = 0.3

local GagintoWakes = {
	borrow = {
		tooth = { hero = "MoleGuyGagintoHero_A", piece = "crown", scale = 0.8 },
		crack = { hero = "MoleGuyGagintoHero", piece = "crack", scale = 1.3 },
		dust = { hero = "MoleGuyGagintoHero", piece = "dust", scale = 1 },
		rocks = { hero = "MoleGuyGagintoHero", piece = "rocks", scale = 0.9 },
		star = { hero = "MoleGuyGagintoHero", piece = "star", scale = 0.8 },
		glow = { hero = "MoleGuyGagintoHero", piece = "glow", scale = 0.6 },
	},
	word = "CHOMMMP!",
	color = Color3.fromRGB(140, 236, 110),
}

function GagintoWakes.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GagintoWakes", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "GagintoWakesGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local foot = GearScene.footOf(scene, contacts)
	local width = math.max(GearScene.lineWidth(contacts) + 0.04, 0.2)
	local bite = foot - UDim2.fromScale(0, 0.09)

	-- The scepter strikes the ground at the wearer's feet.
	scene.attackPose(0.3)
	GearScene.popIcon(holder, scene, function()
		return FighterScene.on(scene.hero, Vector2.new(0.55, 0.6))
	end, 1, 0, 0.7, { from = 0.7, rotation = -45, zIndex = 8 })
	PetScene.popOn(holder, "Glow", pieces.glow, function()
		return FighterScene.on(scene.hero, Vector2.new(0.55, 1.1))
	end, 0.02, { from = 0.2, to = 1.2, time = 0.35, zIndex = 9 })
	GearScene.wash(ground, Color3.fromRGB(16, 26, 10), 0.4, 0, SNAP_AT + HOLD + GO)

	-- The floor bulges.
	for index = -1, 1 do
		local at = foot + UDim2.fromScale(width * 0.3 * index, 0.012)
		FighterScene.pop(ground, "Crack", pieces.crack, at, CRACK_AT + 0.04 * math.abs(index), {
			from = 0.3,
			to = 0.9,
			time = 1,
			zIndex = 2,
		})
		FighterScene.pop(holder, "Dust", pieces.dust, at, CRACK_AT + 0.05 * (index + 1), {
			from = 0.4,
			to = 1,
			time = 0.4,
			zIndex = 4,
			anchor = Vector2.new(0.5, 1),
		})
	end

	-- The jaws: the same teeth below and, upside down, above.
	local tooth = pieces.tooth
	if tooth then
		local count = math.max(2, math.ceil(width / TOOTH))
		local each = width / count * 1.25
		local size = UDim2.fromScale(each, each * tooth.size.Y.Scale / tooth.size.X.Scale)
		for row = -1, 1, 2 do
			for index = 1, count do
				-- The upper row bites between the lower one's teeth.
				local shift = (index - (count + 1) / 2) * width / count + (if row < 0 then width / count / 2 else 0)
				if row < 0 and index == count then
					continue
				end
				FighterScene.after(holder, CLOSE_AT, function()
					local label = FighterScene.image("Tooth", tooth, if row > 0 then 8 else 7, holder)
					label.Size = size
					label.Rotation = if row > 0 then 0 else 180
					label.ImageTransparency = 1
					FighterScene.tween(label, 0.08, { ImageTransparency = 0 })
					-- Its own middle from the bite's, closed (the points a little past each other) and open.
					local closed = size.Y.Scale * 0.42
					PetScene.every(label, SNAP_AT - CLOSE_AT + HOLD + GO, function(t: number)
						local shut = math.clamp(t / (SNAP_AT - CLOSE_AT), 0, 1) ^ 3
						local gone = PetScene.smooth((t - (SNAP_AT - CLOSE_AT) - HOLD) / GO)
						local away = closed + OPEN * math.max(1 - shut, gone)
						label.Position = bite + UDim2.fromScale(shift, row * away)
					end)
					FighterScene.tweenLater(SNAP_AT - CLOSE_AT + HOLD, label, GO, { ImageTransparency = 1 })
				end)
			end
		end
	end

	FighterScene.after(holder, SNAP_AT, function()
		scene.word(bite - UDim2.fromScale(0, 0.3))
		for _, contact in contacts do
			GearScene.landWith(scene, contact, { STUN })
		end
	end)
	for index = -1, 1, 2 do
		FighterScene.pop(holder, "Rocks", pieces.rocks, bite + UDim2.fromScale(width * 0.4 * index, -0.02), SNAP_AT, {
			from = 0.3,
			to = 1.1,
			time = 0.4,
			zIndex = 9,
		})
	end
	for index, contact in contacts do
		local spot = contact.spot
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, SNAP_AT, { from = 0.3, to = 1, time = 0.24, rotation = 35 * index, zIndex = 9 })
	end
end

return GagintoWakes
