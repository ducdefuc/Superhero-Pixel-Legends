--!strict
-- Gamma King's Gauntlet: Ground Zero (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The gauntlet drops out of the sky like a meteor onto the strongest enemy (the first hit). A
-- green dome swells out from it over the whole line, striking each enemy as its edge gets there (the second
-- hit and the Poison), and leaves the floor glowing in its cracks. Pieces: the gauntlet's own picture;
-- Abom's falling light, crater, eruption, slab and star; ascended Wonder Skroll's dome, tinted green.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The gauntlet shows at the top of the screen, strikes at LAND_AT, and the dome is full after SWELL.
local LAND_AT = 0.38
local SWELL = 0.3
local FADE = 0.3
local BLOW, SHOCK, POISON = 1, 2, 3
local GAUNTLET_HEIGHT = 1.3
-- Where it falls from: this far left of the target (canvas widths), above the screen. Its knuckles point
-- up and to the right in the picture, so it's turned to lead with them.
local FROM_LEFT = 0.3
local TURN = 100
-- How far past the ends of the line the dome reaches (canvas widths).
local MARGIN = 0.06

local GroundZero = {
	borrow = {
		trail = { hero = "AbomHero", piece = "fall", scale = 1.7 },
		crater = { hero = "AbomHero", piece = "crater", scale = 1.2 },
		eruption = { hero = "AbomHero", piece = "eruption", scale = 0.95 },
		slab = { hero = "AbomHero_A", piece = "slab", scale = 1.3 },
		star = { hero = "AbomHero", piece = "star", scale = 0.8 },
		dome = { hero = "WonderSkrollHero_A", piece = "dome" },
	},
	word = "KA-FWOOOM!",
	color = Color3.fromRGB(150, 244, 80),
}

function GroundZero.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GroundZero", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "GroundZeroGround", 2.6)
	local target = GearScene.contacts(scene, BLOW)[1]
	local line = GearScene.contacts(scene, SHOCK)
	local function feet(): UDim2
		return if target then target.spot.feet else GearScene.footOf(scene, line)
	end

	scene.attackPose(0.3)
	GearScene.wash(ground, Color3.fromRGB(10, 34, 10), 0.5, 0.1, 1.2)
	local gauntlet = GearScene.prop(holder, scene, GAUNTLET_HEIGHT, 8)
	if gauntlet then
		gauntlet.Rotation = TURN
		local trail = if pieces.trail then FighterScene.image("Trail", pieces.trail, 7, holder) else nil
		PetScene.every(gauntlet, LAND_AT, function(t: number)
			local share = (t / LAND_AT) ^ 1.6
			local to = feet() - UDim2.fromScale(0, 0.07)
			local from = UDim2.fromScale(to.X.Scale - FROM_LEFT, -0.2)
			local at = FighterScene.lerp(from, to, share)
			gauntlet.Position = at
			if trail then
				-- Behind it, on the line it came along.
				trail.Position = FighterScene.lerp(from, to, share - 0.12)
				trail.Rotation = FighterScene.angle(holder, from, to) - 90
			end
		end)
		FighterScene.after(holder, LAND_AT, function()
			if trail then
				trail:Destroy()
			end
			FighterScene.tween(gauntlet, 0.45, { ImageTransparency = 1 }, Enum.EasingStyle.Linear)
		end)
		FighterScene.after(holder, LAND_AT + 0.45, function()
			gauntlet:Destroy()
		end)
	end

	FighterScene.after(holder, LAND_AT, function()
		local at = feet()
		scene.word(at - UDim2.fromScale(0, 0.42))
		if target then
			target.land()
		end
		FighterScene.pop(ground, "Crater", pieces.crater, at + UDim2.fromScale(0, 0.012), 0, {
			from = 0.4,
			to = 1,
			time = 1.4,
			zIndex = 3,
		})
		FighterScene.pop(ground, "Glow", pieces.slab, GearScene.footOf(scene, line) + UDim2.fromScale(0, 0.012), 0.12, {
			from = 0.6,
			to = 1,
			time = 1.3,
			zIndex = 2,
		})
		FighterScene.pop(holder, "Eruption", pieces.eruption, at + UDim2.fromScale(0, 0.015), 0, {
			from = 0.3,
			to = 1.1,
			time = 0.45,
			zIndex = 7,
			anchor = Vector2.new(0.5, 1),
		})

		-- The dome swells out until it's past both ends of the line.
		local reach = 0.1
		for _, contact in line do
			reach = math.max(reach, math.abs(contact.spot.feet.X.Scale - at.X.Scale) + MARGIN)
		end
		local dome = pieces.dome
		if dome then
			local label = FighterScene.image("Dome", dome, 5, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			label.Position = at + UDim2.fromScale(0, 0.02)
			label.ImageColor3 = Color3.fromRGB(150, 255, 60)
			label.ImageTransparency = 0.15
			local tall = dome.size.Y.Scale / dome.size.X.Scale
			PetScene.every(label, SWELL, function(t: number)
				local width = 2 * reach * (0.12 + 0.88 * t / SWELL)
				label.Size = UDim2.fromScale(width, width * tall * 0.8)
			end)
			FighterScene.after(holder, SWELL, function()
				FighterScene.tween(label, FADE, { ImageTransparency = 1 })
			end)
			FighterScene.after(holder, SWELL + FADE, function()
				label:Destroy()
			end)
		end
		for index, contact in line do
			local spot = contact.spot
			local passed = SWELL * math.clamp(math.abs(spot.feet.X.Scale - at.X.Scale) / reach, 0.15, 1)
			PetScene.popOn(holder, "Star", pieces.star, function()
				return FighterScene.on(spot, Vector2.new(0, 0.55))
			end, passed, { from = 0.3, to = 1, time = 0.28, rotation = 35 * index, zIndex = 9 })
			FighterScene.after(holder, passed, function()
				GearScene.landWith(scene, contact, { POISON })
			end)
		end
	end)
end

return GroundZero
