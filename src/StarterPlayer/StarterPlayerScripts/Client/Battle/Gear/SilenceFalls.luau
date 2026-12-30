--!strict
-- Vow of Silence: Silence Falls (GEAR_PLAN.md, "The Mythic abilities"; the Silent King's Bag, built by Claude
-- 2026-12-30). The light goes out of the field and the armor stands over its wearer. A ring of sound closes on each
-- enemy, one after the other, until nothing's left of it: that one is Sealed and Weakened, and only a hush stays over
-- its head. Pieces: the armor's own picture; Dark Bolt's ring, hush and mote.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The first ring starts at FIRST and is closed CLOSE later; the next enemy's starts NEXT later.
local FIRST, CLOSE, NEXT = 0.08, 0.32, 0.06
local SEAL, WEAKEN = 1, 2
local ARMOR = 1.05
-- A ring's size as it shows and as it goes out, in its picture's.
local WIDE, SHUT = 1.25, 0.12

local SilenceFalls = {
	borrow = {
		ring = { hero = "DarkBolt", piece = "ring" },
		hush = { hero = "DarkBolt", piece = "hush", scale = 0.5 },
		mote = { hero = "DarkBolt", piece = "mote", scale = 1.3 },
	},
	word = "SHHH...",
	color = Color3.fromRGB(190, 214, 255),
}

function SilenceFalls.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SilenceFalls", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "SilenceFallsGround", 2.2)
	local contacts = GearScene.contacts(scene, SEAL)

	scene.attackPose(0.5)
	GearScene.wash(ground, Color3.fromRGB(3, 5, 16), 0.28, 0, 1.5)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(scene.hero, 0, 1.15)
	end, ARMOR, 0, 1.05, { from = 0.4, zIndex = 9 })

	local ring = pieces.ring
	for index, contact in contacts do
		local spot = contact.spot
		local start = FIRST + (index - 1) * NEXT
		FighterScene.after(holder, start, function()
			if ring == nil then
				return
			end
			local label = FighterScene.image("Ring", ring, 8, holder)
			local whole = label.Size
			PetScene.every(label, CLOSE, function(t: number)
				-- Slow at first, then all at once.
				local share = (t / CLOSE) ^ 2
				local size = WIDE + (SHUT - WIDE) * share
				label.Position = spot.center
				label.Size = UDim2.fromScale(whole.X.Scale * size, whole.Y.Scale * size)
				label.ImageTransparency = 0.55 * (1 - share)
				label.Rotation = 40 * share
			end)
			FighterScene.after(holder, CLOSE, function()
				label:Destroy()
			end)
		end)
		FighterScene.after(holder, start + CLOSE, function()
			GearScene.landWith(scene, contact, { WEAKEN })
		end)
		PetScene.popOn(holder, "Out", pieces.mote, function()
			return spot.center
		end, start + CLOSE, { from = 1.6, to = 0.5, time = 0.2, zIndex = 9 })
		GearScene.hold(holder, "Hush", pieces.hush, function()
			return FighterScene.on(spot, Vector2.new(0, 0.72))
		end, start + CLOSE + 0.05, 0.85, { from = 0.2, to = 1, fade = 0.4, zIndex = 9 })
	end
	FighterScene.after(holder, FIRST + CLOSE, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.32))
	end)
end

return SilenceFalls
