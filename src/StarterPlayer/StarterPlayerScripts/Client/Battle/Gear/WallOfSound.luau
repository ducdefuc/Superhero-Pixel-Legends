--!strict
-- Shoutbreaker: Wall of Sound (GEAR_PLAN.md, "The Mythic abilities"; the Silent King's Bag, built by Claude
-- 2026-12-30). The hammer swings down until its horn points at the enemies, and three walls of sound roll out of it,
-- one behind the other, taller as they go. The first one hits and stuns each enemy as it passes and shoves it back.
-- Pieces: the hammer's own picture; Dark Bolt's great arc and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The horn points ahead after SWING. A wall crosses in CROSS, the next one starts GAP later.
local SWING = 0.2
local CROSS, GAP, WALLS = 0.36, 0.11, 3
local STRIKE, STUN = 1, 2
local HAMMER = 1.35
-- A wall's size as it leaves the horn and at the end, in its picture's.
local SMALL, TALL = 0.3, 0.85
local SHOVE = 0.3

local WallOfSound = {
	borrow = {
		wall = { hero = "DarkBolt", piece = "arc" },
		star = { hero = "DarkBolt", piece = "star", scale = 0.75 },
	},
	word = "BWAAAM!",
	color = Color3.fromRGB(120, 226, 255),
}

function WallOfSound.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WallOfSound", 2)
	local ground = FighterScene.holder(scene.groundLayer, "WallOfSoundGround", 2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local function horn(): UDim2
		return GearScene.around(scene.hero, 0.75, 0.05)
	end

	scene.attackPose(0.7)
	GearScene.wash(ground, Color3.fromRGB(8, 24, 52), 0.55, 0.08, 1)
	local hammer = GearScene.prop(holder, scene, HAMMER, 9)
	if hammer then
		local away = SWING + (WALLS - 1) * GAP + 0.22
		PetScene.every(hammer, away, function(t: number)
			local share = math.min(1, t / SWING)
			hammer.Position = horn() + UDim2.fromScale(0, -0.05 * (1 - share * share))
			-- (Its picture points up and to the right.) It kicks back at every shout.
			local since = (t - SWING) % GAP
			local kick = if t > SWING and since < 0.06 then -9 else 0
			hammer.Rotation = -55 + 100 * share * share + kick
		end)
		FighterScene.tweenLater(away - 0.12, hammer, 0.12, { ImageTransparency = 1 })
		FighterScene.after(holder, away, function()
			hammer:Destroy()
		end)
	end

	FighterScene.after(holder, SWING, function()
		local from = horn()
		local to = GearScene.pastLine(scene, contacts, 0.5, 0.16)
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.3))
		local wall = pieces.wall
		for number = 1, WALLS do
			FighterScene.after(holder, (number - 1) * GAP, function()
				if wall == nil then
					return
				end
				local label = FighterScene.image("Wall", wall, 8 - number, holder)
				local whole = label.Size
				PetScene.every(label, CROSS, function(t: number)
					local share = t / CROSS
					local size = SMALL + (TALL - SMALL) * share
					label.Position = FighterScene.lerp(from, to, share)
					label.Size = UDim2.fromScale(whole.X.Scale * size, whole.Y.Scale * size)
					label.ImageTransparency = 0.18 * (number - 1) + math.max(0, share - 0.7) * 2.6
				end)
				FighterScene.after(holder, CROSS, function()
					label:Destroy()
				end)
			end)
		end
		local passes = GearScene.passTimes(contacts, from, to, 0, CROSS)
		for index, contact in contacts do
			local spot = contact.spot
			FighterScene.after(holder, passes[index], function()
				GearScene.landWith(scene, contact, { STUN })
				FighterScene.carry(holder, spot, SHOVE, function(t: number)
					local back = math.sin(math.pi * math.min(1, t))
					return UDim2.fromScale(0.02 * back, -0.012 * back), 9 * back
				end)
			end)
			PetScene.popOn(holder, "Star", pieces.star, function()
				return FighterScene.on(spot, Vector2.new(-0.1, 0.55))
			end, passes[index], { from = 0.3, to = 1, time = 0.28, rotation = 24 * index, zIndex = 10 })
		end
	end)
end

return WallOfSound
