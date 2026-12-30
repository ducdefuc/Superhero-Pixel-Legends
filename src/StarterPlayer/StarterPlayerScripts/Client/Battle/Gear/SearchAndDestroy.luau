--!strict
-- Adaptive Core: Search and Destroy (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The core opens over the wearer and gold reticles close on every enemy, one after another.
-- When all of them are locked, a bolt drops on each out of the sky (the hit, and the Armor Break). Pieces:
-- the core's own picture; Senti Robot's ascended reticle, core, beam and flash.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The reticles close from LOCK_AT, the bolts drop from FIRE_AT, each LOCK_GAP or FIRE_GAP after the last.
local LOCK_AT = 0.16
local LOCK_GAP = 0.06
local LOCK_TIME = 0.16
local FIRE_AFTER = 0.2
local FIRE_GAP = 0.07
local STRIKE = 1
local BREAK = 2
-- Where the bolts come from (canvas heights, above the screen), and how thick they are.
local SKY = -0.15
local BOLT = 0.75

local SearchAndDestroy = {
	borrow = {
		reticle = { hero = "SentiRobot_A", piece = "hex", scale = 0.95 },
		charge = { hero = "SentiRobot_A", piece = "core", scale = 0.7 },
		beam = { hero = "SentiRobot_A", piece = "beam" },
		flash = { hero = "SentiRobot_A", piece = "flash", scale = 1.25 },
		burst = { hero = "SentiRobot_A", piece = "burst", scale = 0.7 },
	},
	word = "ALL LOCKED!",
	color = Color3.fromRGB(255, 206, 74),
}

function SearchAndDestroy.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SearchAndDestroy", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "SearchAndDestroyGround", 2.6)
	local contacts = GearScene.contacts(scene, STRIKE)
	local fire = LOCK_AT + LOCK_GAP * #contacts + LOCK_TIME + FIRE_AFTER
	local function core(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0.1, 1.45))
	end

	scene.attackPose(0.3)
	GearScene.wash(ground, Color3.fromRGB(46, 30, 8), 0.55, 0, fire + 0.4)
	PetScene.popOn(holder, "Charge", pieces.charge, core, 0.06, { from = 0.3, to = 1.5, time = fire, zIndex = 6 })
	GearScene.popIcon(holder, scene, core, 0.75, 0, fire + 0.3, { from = 0.4, zIndex = 7 })

	for index, contact in contacts do
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		local lock = LOCK_AT + LOCK_GAP * (index - 1)
		local drop = fire + FIRE_GAP * (index - 1)
		-- The reticle closes on it, turning, and stays on it until its bolt is there.
		local reticle = pieces.reticle
		if reticle then
			FighterScene.after(holder, lock, function()
				local label = FighterScene.image("Reticle", reticle, 8, holder)
				FighterScene.grow(label, 2.4, 1, LOCK_TIME, Enum.EasingStyle.Quad)
				label.ImageTransparency = 0.6
				FighterScene.tween(label, LOCK_TIME, { ImageTransparency = 0 })
				PetScene.every(label, drop - lock + 0.05, function(t: number)
					label.Position = chest()
					label.Rotation = 120 * (1 - PetScene.smooth(t / LOCK_TIME))
				end)
				FighterScene.after(holder, drop - lock + 0.05, function()
					label:Destroy()
				end)
			end)
		end
		FighterScene.after(holder, drop, function()
			local to = chest()
			if pieces.beam then
				local from = UDim2.fromScale(to.X.Scale, SKY)
				local bolt = FighterScene.stretch(holder, "Bolt", pieces.beam, from, to, BOLT, 7)
				local thick = bolt.Size
				FighterScene.tweenLater(0.07, bolt, 0.16, { Size = UDim2.new(thick.X, UDim.new(0, 0)) })
				FighterScene.after(holder, 0.24, function()
					bolt:Destroy()
				end)
			end
			GearScene.landWith(scene, contact, { BREAK })
		end)
		PetScene.popOn(holder, "Burst", pieces.burst, chest, drop, { from = 0.4, to = 1, time = 0.34, zIndex = 6 })
		PetScene.popOn(holder, "Flash", pieces.flash, chest, drop, {
			from = 0.3,
			to = 0.9,
			time = 0.24,
			rotation = 30 * index,
			zIndex = 9,
		})
	end
	FighterScene.after(holder, fire - FIRE_AFTER, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.25))
	end)
end

return SearchAndDestroy
