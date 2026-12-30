--!strict
-- Symbiote's Living Armor: Black Graft (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, G3
-- 2026-12-13). The armor shows at the wearer's chest and black drops spatter off it as it hunches.
-- Then black tendrils lash out across the enemies in place, nearest first: a blob of symbiote flies
-- to each and tendrils whip up around it from the ground with a burst (its hit). They pull back
-- (SHLORP!): tendrils rise around the wearer and wrap it (the Shield), and a soft green-white
-- sparkle shows the heal. Pieces: the armor's own picture; Symbiote Vigilante's splatter, tendrils,
-- tall tendril and burst; Empathy Alien's sparkle.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It hunches until LASH_AT; the tendrils reach the enemies from HIT_FIRST to HIT_LAST; they pull
-- back and wrap the wearer at WRAP_AT.
local LASH_AT = 0.25
local HIT_FIRST = 0.45
local HIT_LAST = 0.75
local WRAP_AT = 0.95
local LASH = 1
local HEAL = 2
local SHIELD = 3
-- The wearer's chest, in its widths across and heights up.
local CHEST = Vector2.new(0.1, 0.55)
local ARMOR_HEIGHT = 0.55

local BlackGraft = {
	borrow = {
		splatter = { hero = "SymbioteVigilante", piece = "splatter", scale = 0.45 },
		tendrils = { hero = "SymbioteVigilante", piece = "tendrils", scale = 0.75 },
		tall = { hero = "SymbioteVigilante", piece = "tall", scale = 0.75 },
		burst = { hero = "SymbioteVigilante", piece = "burst", scale = 0.5 },
		sparkle = { hero = "EmpathyAlien", piece = "sparkle", scale = 0.7 },
	},
	word = "SHLORP!",
	color = Color3.fromRGB(235, 235, 245),
}

function BlackGraft.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BlackGraft", 2)
	local hero = scene.hero
	local function chest(): UDim2
		return FighterScene.on(hero, CHEST)
	end

	-- The armor shows and spatters as the wearer hunches.
	GearScene.popIcon(holder, scene, chest, ARMOR_HEIGHT, 0, LASH_AT + 0.2, { from = 0.5 })
	PetScene.popOn(holder, "Splatter", pieces.splatter, chest, 0.08, { from = 0.4, to = 1, time = 0.35, zIndex = 7 })

	-- The lash: a blob to each enemy in place, nearest first, and tendrils whipping up under it.
	local lashes = GearScene.contacts(scene, LASH)
	task.delay(LASH_AT, scene.attackPose, 0.3)
	for index, at in PetScene.byDistance(lashes, chest(), HIT_FIRST, HIT_LAST) do
		local contact = lashes[index]
		local spot = contact.spot
		local function body(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		PetScene.arc(holder, "Blob", pieces.splatter, chest(), body, 0.05, at - LASH_AT, LASH_AT, 200)
		-- In front of the enemy, not on the ground layer: its sprite would hide them.
		PetScene.popOn(holder, "Lash", pieces.tendrils, function()
			return spot.feet + UDim2.fromScale(0, 0.01)
		end, at - 0.04, { from = 0.3, to = 1, time = 0.45, anchor = Vector2.new(0.5, 1), zIndex = 5 })
		PetScene.popOn(holder, "Burst", pieces.burst, body, at, { from = 0.4, to = 1, time = 0.3, zIndex = 8 })
		task.delay(at, contact.land)
	end

	-- They pull back and wrap the wearer: the heal and the shield.
	FighterScene.after(holder, WRAP_AT, function()
		scene.word(FighterScene.on(hero, Vector2.new(0, 1.45)))
		GearScene.landStep(scene, HEAL)
		GearScene.landStep(scene, SHIELD)
	end)
	for _, side in { -1, 1 } do
		PetScene.popOn(
			holder,
			"Wrap",
			pieces.tall,
			function()
				return FighterScene.on(hero, Vector2.new(side * 0.5, 0))
			end,
			WRAP_AT - 0.08,
			{
				from = 0.3,
				to = 1,
				time = 0.5,
				anchor = Vector2.new(0.5, 1),
				rotation = side * 18,
				zIndex = 6,
			}
		)
	end
	PetScene.popOn(holder, "Heal", pieces.sparkle, function()
		return FighterScene.on(hero, Vector2.new(0, 0.95))
	end, WRAP_AT + 0.05, { from = 0.4, to = 1.2, time = 0.45, zIndex = 8 })
end

return BlackGraft
