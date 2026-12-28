--!strict
-- Cowseye's Adamantium Sai: Snap Decision (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- G2 2026-12-13). The sai shows in the wearer's hand, then the wearer throws it three times, one
-- after another, each spinning to its enemy and leaving a red slash: the enemy at the front, the one
-- with the least HP, then the one at the back, with a red cross on the last (SHIK-SHIK-SHANK!). Each
-- throw lands its hit and the Wither on that enemy. Pieces: the sai's own picture, and Deathpool's
-- two slashes and cross.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The throws: their Strike's number in the ability (its Wither is the next), when each leaves the
-- wearer's hand, and the slash it leaves.
local THROWS = {
	{ strike = 1, at = 0.16, slash = "slash" },
	{ strike = 3, at = 0.46, slash = "slash2" },
	{ strike = 5, at = 0.76, slash = "cross" },
}
local FLIGHT = 0.22
-- The wearer's throwing hand, in its widths across and heights up.
local HAND = Vector2.new(0.35, 0.6)

local SnapDecision = {
	borrow = {
		slash = { hero = "Deathpool", piece = "slash", scale = 0.5 },
		slash2 = { hero = "Deathpool", piece = "slash2", scale = 0.65 },
		cross = { hero = "Deathpool", piece = "x", scale = 0.6 },
	},
	word = "SHIK-SHIK-SHANK!",
	color = Color3.fromRGB(235, 56, 64),
}

function SnapDecision.play(scene: Scene)
	local holder = FighterScene.holder(scene.effectLayer, "SnapDecision", 2)
	local hero = scene.hero
	local function hand(): UDim2
		return FighterScene.on(hero, HAND)
	end
	GearScene.popIcon(holder, scene, hand, 0.45, 0, THROWS[1].at + 0.05, { from = 0.4, rotation = -35 })

	-- The word goes on the last throw that has an enemy.
	local last = 0
	for number, throw in THROWS do
		if GearScene.contacts(scene, throw.strike)[1] then
			last = number
		end
	end
	for number, throw in THROWS do
		local contact = GearScene.contacts(scene, throw.strike)[1]
		if contact == nil then
			continue
		end
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end
		task.delay(throw.at, scene.attackPose, 0.2)
		GearScene.throwIcon(holder, scene, 0.4, hand, chest, throw.at, FLIGHT, 900, 0.035, function()
			contact.land()
			GearScene.landOn(scene, throw.strike + 1, contact.id)
			if number == last then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
			end
		end)
		PetScene.popOn(
			holder,
			"Slash",
			scene.pieces[throw.slash],
			chest,
			throw.at + FLIGHT,
			{ from = 0.5, to = if number == 3 then 1.2 else 1.05, time = 0.42, zIndex = 8 }
		)
	end
end

return SnapDecision
