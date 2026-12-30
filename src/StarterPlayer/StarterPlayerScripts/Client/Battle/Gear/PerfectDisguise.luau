--!strict
-- Shapeshifter's Hide: Perfect Disguise (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The wearer ripples and melts away in blue, and in its place stands a dark copy of the enemy
-- with the most HP (the Taunt, the Guard and the Reflect). The copy runs at the real one and hits it with
-- its own strength, comes back, and breaks up into the wearer again. The copy is that enemy's own picture,
-- facing the other way. Pieces: the hide's own picture; Morphique's ring of shards, star, bits and burst.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene
type Spot = FighterScene.Spot

-- It melts from MELT_AT, the copy stands at STAND_AT, runs from LEAVE_AT, hits at HIT_AT, is back at
-- BACK_AT, and the wearer stands there again at SELF_AT.
local MELT_AT = 0.12
local STAND_AT = 0.26
local LEAVE_AT = 0.56
local HIT_AT = 0.76
local BACK_AT = 0.98
local SELF_AT = 1.16
local STRIKE = 1
local WARD = { 2, 3, 4 }
local MELTING = Color3.fromRGB(104, 132, 255)
local DARK = Color3.fromRGB(112, 116, 196)
-- Small enough to be gone from its place.
local GONE = 0.02
-- A boss's copy is no taller than this, in hero heights.
local TALLEST = 1.45

local PerfectDisguise = {
	borrow = {
		ring = { hero = "MorphiqueHero_A", piece = "ring", scale = 1.05 },
		star = { hero = "MorphiqueHero_A", piece = "star", scale = 0.62 },
		bits = { hero = "MorphiqueHero_A", piece = "bits", scale = 0.9 },
		burst = { hero = "MorphiqueHero", piece = "burst", scale = 0.85 },
	},
	word = "COPYCAT!",
	color = Color3.fromRGB(122, 156, 255),
}

-- The enemy's picture as it stands now, the other way round and dark, anchored at its feet (nil if it has
-- none on the screen).
local function copyOf(spot: Spot, holder: Instance): (ImageLabel?, UDim2)
	local body = spot.body
	local sprite = if body then body:FindFirstChild("Sprite") else nil
	if sprite == nil or not sprite:IsA("ImageLabel") then
		return nil, UDim2.new()
	end
	local factor = math.min(1, TALLEST * GearScene.HERO_HEIGHT / spot.height)
	local size = UDim2.fromScale(sprite.Size.X.Scale * spot.width * factor, sprite.Size.Y.Scale * spot.height * factor)
	local label = FighterScene.image("Copy", { image = sprite.Image, size = size }, 6, holder)
	label.AnchorPoint = Vector2.new(0.5, 1)
	local offset, rect = sprite.ImageRectOffset, sprite.ImageRectSize
	label.ImageRectOffset = offset + Vector2.new(rect.X, 0)
	label.ImageRectSize = Vector2.new(-rect.X, rect.Y)
	label.ImageColor3 = DARK
	return label, size
end

function PerfectDisguise.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PerfectDisguise", 2.2)
	local hero = scene.hero
	local contact = GearScene.contacts(scene, STRIKE)[1]
	local function chest(): UDim2
		return FighterScene.on(hero, Vector2.new(0, 0.5))
	end

	-- It ripples blue and melts.
	GearScene.popIcon(holder, scene, function()
		return FighterScene.on(hero, Vector2.new(0, 1.45))
	end, 0.7, 0, 0.75, { zIndex = 8 })
	for index = 0, 1 do
		GearScene.hold(holder, "Ring", pieces.ring, chest, 0.1 * index, 0.42, {
			from = 1.3,
			to = 0.7,
			rotation = 60 * index,
			spin = 140,
			zIndex = 7,
		})
	end
	local stands = contact ~= nil and contact.spot.body ~= nil
	if stands then
		scene.tint(MELTING, SELF_AT)
		FighterScene.after(holder, MELT_AT, function()
			scene.shrink(GONE, SELF_AT - MELT_AT)
		end)
	end
	FighterScene.after(holder, STAND_AT, function()
		for _, index in WARD do
			GearScene.landStep(scene, index)
		end
	end)

	if contact and stands then
		local spot = contact.spot
		-- Where the copy's feet are: at home, then beside the real one, then home again.
		local function there(): UDim2
			return UDim2.fromScale(FighterScene.on(spot, Vector2.new(-0.75, 0)).X.Scale, spot.feet.Y.Scale)
		end
		FighterScene.after(holder, STAND_AT, function()
			local copy, size = copyOf(spot, holder)
			if copy == nil then
				return
			end
			PetScene.every(copy, SELF_AT - STAND_AT, function(elapsed: number)
				local t = STAND_AT + elapsed
				local up = PetScene.smooth(elapsed / 0.16)
				copy.Size = UDim2.fromScale(size.X.Scale * (0.6 + 0.4 * up), size.Y.Scale * up)
				if t < LEAVE_AT then
					copy.Position = hero.feet
				elseif t < HIT_AT then
					copy.Position = FighterScene.lerp(hero.feet, there(), ((t - LEAVE_AT) / (HIT_AT - LEAVE_AT)) ^ 2)
				else
					local home = PetScene.smooth((t - HIT_AT - 0.06) / (BACK_AT - HIT_AT - 0.06))
					copy.Position = FighterScene.lerp(there(), hero.feet, home)
				end
				-- It leans into the run.
				copy.Rotation = if t >= LEAVE_AT and t < HIT_AT then 10 else 0
			end)
			task.delay(SELF_AT - STAND_AT, copy.Destroy, copy)
		end)
		local function middle(): UDim2
			return FighterScene.on(spot, Vector2.new(-0.1, 0.55))
		end
		PetScene.popOn(holder, "Star", pieces.star, middle, HIT_AT, { from = 0.3, to = 1.2, time = 0.36, zIndex = 8 })
		FighterScene.after(holder, HIT_AT, function()
			contact.land()
			scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
		end)
		-- And it's the wearer again.
		PetScene.popOn(
			holder,
			"Burst",
			pieces.burst,
			chest,
			SELF_AT - 0.04,
			{ from = 0.4, to = 1.1, time = 0.36, zIndex = 8 }
		)
		GearScene.turnOver(holder, pieces.bits, chest, 1.3, SELF_AT, 0.5, 120)
	else
		FighterScene.after(holder, STAND_AT, function()
			GearScene.landStep(scene, STRIKE)
			scene.word(FighterScene.on(hero, Vector2.new(0, 1.6)))
		end)
	end
end

return PerfectDisguise
