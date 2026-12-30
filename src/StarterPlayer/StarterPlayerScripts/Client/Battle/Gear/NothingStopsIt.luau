--!strict
-- Titan's Ruby Heart: Nothing Stops It (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The heart thumps twice and the ground answers in rings. Then a fist of orange force barrels
-- straight through the line and out the other side, kicking up dust, and every enemy it passes is knocked
-- in a burst (the hit and the Stun). Pieces: the heart's own picture; Jugg Titan's push, ring, burst, dust
-- and rock.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The two thumps, when the force leaves, and how long it takes to cross.
local THUMPS = { 0, 0.13 }
local LEAVE = 0.2
local CROSS = 0.34
local STRIKE = 1
local STUN = 2
local OVERSHOOT = 0.16
local PUFFS = 6

local NothingStopsIt = {
	borrow = {
		push = { hero = "JuggTitan", piece = "push", scale = 1.7 },
		lines = { hero = "JuggTitan", piece = "lines", scale = 1.2 },
		ring = { hero = "JuggTitan", piece = "ring", scale = 0.7 },
		burst = { hero = "JuggTitan", piece = "burst2", scale = 1.2 },
		boom = { hero = "JuggTitan", piece = "boom", scale = 0.8 },
		puff = { hero = "JuggTitan", piece = "puff", scale = 0.8 },
		rock = { hero = "JuggTitan", piece = "rock", scale = 0.7 },
	},
	word = "COMING THROUGH!",
	color = Color3.fromRGB(255, 166, 66),
}

function NothingStopsIt.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "NothingStopsIt", 2)
	local ground = FighterScene.holder(scene.groundLayer, "NothingStopsItGround", 2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local function heart(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.4))
	end

	-- Ba-dum.
	local label = GearScene.prop(holder, scene, 0.8, 8)
	if label then
		local scale = FighterScene.grow(label, 0.5, 1, 0.08)
		for index, at in THUMPS do
			FighterScene.after(holder, at + 0.06, function()
				scale.Scale = 1.2 + 0.12 * index
				FighterScene.tween(scale, 0.12, { Scale = 1 })
			end)
		end
		PetScene.every(label, 0.7, function()
			label.Position = heart()
		end)
		FighterScene.tweenLater(0.5, label, 0.2, { ImageTransparency = 1 })
		FighterScene.after(holder, 0.7, function()
			label:Destroy()
		end)
	end
	for index, at in THUMPS do
		PetScene.popOn(ground, "Ring", pieces.ring, function()
			return scene.hero.feet
		end, at + 0.04, { from = 0.3, to = 0.8 + 0.35 * index, time = 0.35, zIndex = 3 })
	end

	-- Straight through.
	FighterScene.after(holder, LEAVE, function()
		scene.attackPose(CROSS + 0.1)
		local from = FighterScene.on(scene.hero, Vector2.new(0.4, 0.55))
		local to = UDim2.fromScale(GearScene.pastLine(scene, contacts, 0.55, OVERSHOOT).X.Scale, from.Y.Scale)
		if pieces.push then
			local push = FighterScene.image("Push", pieces.push, 7, holder)
			FighterScene.grow(push, 0.5, 1.15, CROSS)
			PetScene.every(push, CROSS, function(t: number)
				push.Position = FighterScene.lerp(from, to, t / CROSS) + UDim2.fromScale(0, 0.006 * math.sin(t * 90))
			end)
			FighterScene.fade(push, 0.1, CROSS - 0.04)
			FighterScene.after(holder, CROSS + 0.08, function()
				push:Destroy()
			end)
		end
		GearScene.fly(holder, "Lines", pieces.lines, function()
			return from - UDim2.fromScale(0.05, 0)
		end, function()
			return to - UDim2.fromScale(0.08, 0)
		end, 0.03, CROSS + 0.06, 5)
		-- The dust it leaves behind.
		local floor = scene.hero.feet.Y.Scale
		for index = 1, PUFFS do
			local share = index / PUFFS
			local at = UDim2.fromScale(from.X.Scale + (to.X.Scale - from.X.Scale) * share, floor + 0.01)
			FighterScene.pop(holder, "Puff", pieces.puff, at, CROSS * share, {
				from = 0.4,
				to = 0.9 + 0.1 * (index % 2),
				time = 0.5,
				zIndex = 4,
				anchor = Vector2.new(0.5, 1),
			})
			FighterScene.arc(
				holder,
				"Rock",
				pieces.rock,
				at,
				at + UDim2.fromScale(0.03, 0),
				0.1 + 0.03 * (index % 3),
				0.4,
				CROSS * share,
				240
			)
		end
		for index, passed in GearScene.passTimes(contacts, from, to, 0, CROSS) do
			local contact = contacts[index]
			local spot = contact.spot
			PetScene.popOn(holder, "Burst", pieces.burst, function()
				return FighterScene.on(spot, Vector2.new(0, 0.55))
			end, passed, { from = 0.4, to = 1.2, time = 0.32, rotation = 40 * index, zIndex = 8 })
			FighterScene.after(holder, passed, function()
				GearScene.landWith(scene, contact, { STUN })
			end)
		end
		FighterScene.pop(holder, "Boom", pieces.boom, to, CROSS, { from = 0.4, to = 1.1, time = 0.3, zIndex = 6 })
		FighterScene.after(holder, CROSS * 0.6, function()
			scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.23))
		end)
	end)
end

return NothingStopsIt
