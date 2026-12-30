--!strict
-- Abominable Heart: Gamma Quake (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3 2026-12-29).
-- The heart beats green and shadows grow on the floor. Two slabs of rock with green light in their cracks
-- drop on the line, one after the other, and with the second the floor breaks open under every enemy: rock
-- spikes and green light (the hits and the Poison). Pieces: the heart's own picture; Abom's stone,
-- eruption, spikes, floor slab, ring and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The two stones strike at STONES; the floor breaks from the second one outward, over SPREAD.
local STONES = { 0.34, 0.52 }
local FALL = 0.2
local SPREAD = 0.12
local STRIKE = 1
local POISON = 2

local GammaQuake = {
	borrow = {
		stone = { hero = "AbomHero_A", piece = "stone", scale = 1.9 },
		eruption = { hero = "AbomHero_A", piece = "eruption", scale = 0.95 },
		spikes = { hero = "AbomHero_A", piece = "spikes", scale = 0.55 },
		slab = { hero = "AbomHero_A", piece = "slab", scale = 1.2 },
		ring = { hero = "AbomHero", piece = "ring", scale = 1 },
		star = { hero = "AbomHero", piece = "star", scale = 0.75 },
	},
	word = "BA-DOOOM!",
	color = Color3.fromRGB(140, 240, 70),
}

function GammaQuake.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GammaQuake", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "GammaQuakeGround", 2.4)
	local contacts = GearScene.contacts(scene, STRIKE)
	local foot = GearScene.footOf(scene, contacts)
	local apart = math.max(GearScene.lineWidth(contacts) * 0.22, 0.05)

	-- It beats: once for each stone.
	scene.attackPose(0.3)
	local heart = GearScene.prop(holder, scene, 0.75, 8)
	if heart then
		local scale = FighterScene.grow(heart, 0.5, 1, 0.08)
		for _, at in STONES do
			FighterScene.after(holder, at - FALL - 0.04, function()
				scale.Scale = 1.35
				FighterScene.tween(scale, 0.16, { Scale = 1 })
			end)
		end
		PetScene.every(heart, 0.8, function()
			heart.Position = FighterScene.on(scene.hero, Vector2.new(0, 1.4))
		end)
		FighterScene.tweenLater(0.6, heart, 0.2, { ImageTransparency = 1 })
		FighterScene.after(holder, 0.8, function()
			heart:Destroy()
		end)
	end

	for index, lands in STONES do
		local side = if index == 1 then -1 else 1
		local at = foot + UDim2.fromScale(side * apart, 0.012)
		PetScene.popOn(ground, "Beat", pieces.ring, function()
			return scene.hero.feet
		end, lands - FALL - 0.04, { from = 0.2, to = 0.8, time = 0.3, zIndex = 2 })
		if pieces.stone then
			FighterScene.after(holder, lands - FALL, function()
				local label = FighterScene.image("Stone", pieces.stone, 7, holder)
				label.AnchorPoint = Vector2.new(0.5, 1)
				PetScene.every(label, FALL, function(t: number)
					label.Position = UDim2.fromScale(at.X.Scale, at.Y.Scale * (t / FALL) ^ 2)
				end)
				FighterScene.after(holder, FALL + 0.3, function()
					FighterScene.tween(label, 0.25, { ImageTransparency = 1 })
				end)
				FighterScene.after(holder, FALL + 0.55, function()
					label:Destroy()
				end)
			end)
		end
		FighterScene.pop(ground, "Ring", pieces.ring, at, lands, { from = 0.3, to = 1.1, time = 0.4, zIndex = 3 })
		FighterScene.pop(holder, "Eruption", pieces.eruption, at + UDim2.fromScale(0, 0.01), lands, {
			from = 0.3,
			to = 0.75 + 0.2 * index,
			time = 0.45,
			zIndex = 6,
			anchor = Vector2.new(0.5, 1),
		})
	end
	local second = STONES[2]
	FighterScene.pop(ground, "Slab", pieces.slab, foot + UDim2.fromScale(0, 0.012), second, {
		from = 0.5,
		to = 1,
		time = 1.1,
		zIndex = 2,
	})
	FighterScene.after(holder, second, function()
		scene.word(foot - UDim2.fromScale(0, 0.36))
	end)
	for index, at in PetScene.byDistance(contacts, foot, second, second + SPREAD) do
		local contact = contacts[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Spikes", pieces.spikes, function()
			return spot.feet + UDim2.fromScale(0, 0.015)
		end, at, { from = 0.2, to = 1, time = 0.6, zIndex = 7, anchor = Vector2.new(0.5, 1) })
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end, at, { from = 0.3, to = 1, time = 0.26, rotation = 35 * index, zIndex = 9 })
		FighterScene.after(holder, at, function()
			GearScene.landWith(scene, contact, { POISON })
		end)
	end
end

return GammaQuake
