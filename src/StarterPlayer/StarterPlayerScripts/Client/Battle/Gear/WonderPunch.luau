--!strict
-- Wonder Fist: Wonder Punch (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3 2026-12-29). A
-- rock fist swells over the wearer until it's as big as a house, catches fire, and drives through the whole
-- line (the hit and the Burn as it passes each enemy). It shrinks away on the other side in a burst of rock
-- and ice. Pieces: the fist's own picture; Wonder Skroll's fist, meteor and star; his ascended burst;
-- Bokpai's shards; ascended Absorbing Guy's flames.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The fist swells until LEAVE, and crosses the line over CROSS.
local LEAVE = 0.42
local CROSS = 0.3
local STRIKE = 1
local BURN = 2
local OVERSHOOT = 0.13

local WonderPunch = {
	borrow = {
		fist = { hero = "WonderSkrollHero", piece = "fist", scale = 2.5 },
		meteor = { hero = "WonderSkrollHero", piece = "meteor", scale = 1.9 },
		star = { hero = "WonderSkrollHero", piece = "star", scale = 0.9 },
		boom = { hero = "WonderSkrollHero_A", piece = "boom", scale = 1.1 },
		shards = { hero = "BokpaiHero", piece = "shards", scale = 1.5 },
		flames = { hero = "AbsorbingGuyHero_A", piece = "flames", scale = 0.75 },
	},
	word = "WHAMMMO!",
	color = Color3.fromRGB(255, 170, 60),
}

function WonderPunch.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WonderPunch", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "WonderPunchGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local function over(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0.1, 1.25))
	end

	-- The glove, and the fist that swells out of it in three jerks.
	GearScene.popIcon(holder, scene, over, 0.75, 0, 0.3, { from = 0.4, zIndex = 8 })
	GearScene.wash(ground, Color3.fromRGB(70, 28, 4), 0.6, 0.1, LEAVE + CROSS + 0.2)
	local fist = pieces.fist
	if fist then
		FighterScene.after(holder, 0.08, function()
			local label = FighterScene.image("Fist", fist, 7, holder)
			local scale = FighterScene.grow(label, 0.2, 0.45, 0.09, Enum.EasingStyle.Back)
			FighterScene.after(holder, 0.11, function()
				FighterScene.tween(scale, 0.09, { Scale = 0.7 }, Enum.EasingStyle.Back)
			end)
			FighterScene.after(holder, 0.22, function()
				FighterScene.tween(scale, 0.1, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
			PetScene.every(label, LEAVE - 0.08, function(t: number)
				-- It pulls back before it goes.
				local back = PetScene.smooth((t - 0.2) / 0.14)
				label.Position = over() - UDim2.fromScale(0.03 * back, 0)
			end)
			FighterScene.after(holder, LEAVE - 0.08, function()
				label:Destroy()
			end)
		end)
	end

	-- Through the line, on fire.
	FighterScene.after(holder, LEAVE, function()
		scene.attackPose(CROSS + 0.1)
		local height = GearScene.middleOf(scene, contacts).Y.Scale
		local from = over() - UDim2.fromScale(0.03, 0)
		local to = UDim2.fromScale(GearScene.pastLine(scene, contacts, 0.5, OVERSHOOT).X.Scale, height)
		if pieces.meteor then
			local label = FighterScene.image("Punch", pieces.meteor, 8, holder)
			PetScene.every(label, CROSS, function(t: number)
				local share = t / CROSS
				-- Down to the enemies' chests in the first third, then straight on.
				local y = from.Y.Scale + (to.Y.Scale - from.Y.Scale) * PetScene.smooth(share * 3)
				label.Position = UDim2.fromScale(from.X.Scale + (to.X.Scale - from.X.Scale) * share, y)
			end)
			FighterScene.after(holder, CROSS, function()
				FighterScene.grow(label, 1, 0.2, 0.16)
				FighterScene.tween(label, 0.16, { ImageTransparency = 1 })
			end)
			FighterScene.after(holder, CROSS + 0.17, function()
				label:Destroy()
			end)
		end
		for index, passed in GearScene.passTimes(contacts, from, to, 0, CROSS) do
			local contact = contacts[index]
			local spot = contact.spot
			PetScene.popOn(holder, "Star", pieces.star, function()
				return FighterScene.on(spot, Vector2.new(0, 0.55))
			end, passed, { from = 0.4, to = 1.15, time = 0.28, rotation = 40 * index, zIndex = 9 })
			PetScene.popOn(holder, "Flames", pieces.flames, function()
				return spot.feet + UDim2.fromScale(0, 0.013)
			end, passed + 0.05, { from = 0.3, to = 1, time = 0.55, zIndex = 6, anchor = Vector2.new(0.5, 1) })
			FighterScene.after(holder, passed, function()
				GearScene.landWith(scene, contact, { BURN })
			end)
		end
		FighterScene.pop(holder, "Boom", pieces.boom, to, CROSS, { from = 0.3, to = 1, time = 0.4, zIndex = 7 })
		FighterScene.pop(
			holder,
			"Ice",
			pieces.shards,
			to,
			CROSS + 0.05,
			{ from = 0.3, to = 1.2, time = 0.45, zIndex = 9 }
		)
		FighterScene.after(holder, CROSS * 0.6, function()
			scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.26))
		end)
	end)
end

return WonderPunch
