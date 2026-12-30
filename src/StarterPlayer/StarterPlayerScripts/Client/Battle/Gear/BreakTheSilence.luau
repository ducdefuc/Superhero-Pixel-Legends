--!strict
-- The Unspoken: Break the Silence (GEAR_PLAN.md, "The Mythic abilities"; the Silent King's Bag, built by Claude
-- 2026-12-30). The pendant hangs over the enemies and draws the sound in, ring after ring. It gives way: the burst
-- rolls out over the whole line (the first hit), and what was left unsaid comes down on the one with the most HP
-- (the second). Pieces: the pendant's own picture; Dark Bolt's ring, burst, cone, star and arcs.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It gives way at BREAK, the burst is over the line ROLL later, and the last word lands at WORD_AT.
local BREAK = 0.42
local ROLL = 0.2
local WORD_AT = 0.84
local LINE, STRONGEST = 1, 2
local PENDANT = 1.05
-- How far over the line's middle it hangs (canvas heights).
local OVER = 0.27

local BreakTheSilence = {
	borrow = {
		ring = { hero = "DarkBolt", piece = "ring" },
		burst = { hero = "DarkBolt", piece = "burst", scale = 1.35 },
		cone = { hero = "DarkBolt", piece = "cone", scale = 0.95 },
		star = { hero = "DarkBolt", piece = "star", scale = 0.7 },
		arcs = { hero = "DarkBolt", piece = "arcs", scale = 1.1 },
	},
	word = "KRA-KOOM!",
	color = Color3.fromRGB(130, 232, 255),
}

function BreakTheSilence.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BreakTheSilence", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "BreakTheSilenceGround", 2.2)
	local contacts = GearScene.contacts(scene, LINE)
	local strongest = GearScene.contacts(scene, STRONGEST)[1]
	local at = GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, OVER)

	-- A ring that goes from one size to another where the pendant hangs.
	local function sound(delay: number, time: number, from: number, to: number, spot: UDim2)
		local ring = pieces.ring
		FighterScene.after(holder, delay, function()
			if ring == nil then
				return
			end
			local label = FighterScene.image("Ring", ring, 7, holder)
			local whole = label.Size
			label.Position = spot
			PetScene.every(label, time, function(t: number)
				local share = t / time
				local size = from + (to - from) * share
				label.Size = UDim2.fromScale(whole.X.Scale * size, whole.Y.Scale * size)
				-- In: clearer as it closes. Out: gone at the end.
				label.ImageTransparency = if to < from then 0.7 * (1 - share) else share ^ 2
			end)
			FighterScene.after(holder, time, function()
				label:Destroy()
			end)
		end)
	end

	scene.attackPose(0.4)
	GearScene.wash(ground, Color3.fromRGB(5, 10, 30), 0.4, 0, 1.3)
	local pendant = GearScene.prop(holder, scene, PENDANT, 9)
	if pendant then
		pendant.Position = at
		FighterScene.grow(pendant, 0.3, 1, 0.14, Enum.EasingStyle.Back)
		PetScene.every(pendant, BREAK, function(t: number)
			-- It trembles more the fuller it gets.
			local much = (t / BREAK) ^ 2
			pendant.Rotation = 9 * much * (if t * 30 % 2 < 1 then 1 else -1)
		end)
		FighterScene.after(holder, BREAK, function()
			pendant:Destroy()
		end)
	end
	for index = 0, 2 do
		sound(0.04 + index * 0.1, 0.18, 1.15, 0.2, at)
	end

	FighterScene.pop(holder, "Burst", pieces.burst, at, BREAK, { from = 0.2, to = 1.15, time = 0.4, zIndex = 8 })
	sound(BREAK, 0.34, 0.3, 2.3, at)
	sound(BREAK + 0.07, 0.36, 0.2, 1.7, at)
	local times = PetScene.byDistance(contacts, at, BREAK + ROLL * 0.35, BREAK + ROLL)
	for index, contact in contacts do
		local spot = contact.spot
		FighterScene.after(holder, times[index], function()
			contact.land()
		end)
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 0.6))
		end, times[index], { from = 0.3, to = 1, time = 0.26, rotation = 27 * index, zIndex = 9 })
	end
	if strongest then
		local spot = strongest.spot
		-- (The cone points right: turned, it comes down.)
		local cone = pieces.cone
		FighterScene.after(holder, WORD_AT - 0.12, function()
			if cone == nil then
				return
			end
			local label = FighterScene.image("Word", cone, 10, holder)
			label.Rotation = 90
			PetScene.every(label, 0.34, function(t: number)
				local down = math.min(1, t / 0.12)
				label.Position = FighterScene.on(spot, Vector2.new(0, 0.55))
					- UDim2.fromScale(0, 0.1 + 0.5 * (1 - down * down))
			end)
			FighterScene.tweenLater(0.18, label, 0.16, { ImageTransparency = 1 })
			FighterScene.after(holder, 0.34, function()
				label:Destroy()
			end)
		end)
		FighterScene.after(holder, WORD_AT, function()
			strongest.land()
			scene.word(FighterScene.on(spot, Vector2.new(0, 1)) - UDim2.fromScale(0, 0.12))
			FighterScene.carry(holder, spot, 0.3, function(t: number)
				return UDim2.fromScale(0, 0.012 * math.sin(math.pi * math.min(1, t))), 0
			end)
		end)
		PetScene.popOn(holder, "Arcs", pieces.arcs, function()
			return FighterScene.on(spot, Vector2.new(0, 0.4))
		end, WORD_AT, { from = 0.3, to = 1.1, time = 0.4, zIndex = 9 })
	else
		FighterScene.after(holder, BREAK, function()
			scene.word(at - UDim2.fromScale(0, 0.1))
		end)
	end
end

return BreakTheSilence
