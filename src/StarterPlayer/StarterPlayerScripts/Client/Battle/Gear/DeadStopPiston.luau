--!strict
-- Cold Soldier's Bionic Arm: Dead-Stop Piston (GEAR_PLAN.md, "The Mythic abilities"; built by
-- Claude, G2 2026-12-13). The arm shows at the wearer's front and silver plates close around the
-- wearer with a glint as they lock (the brace: its Shield). Then the piston fires: a white punch
-- shoots at the enemy in front, a flash bursts on it and red rings ripple out (CHNK-BAM!: the hit,
-- and the Armor break). Pieces: the arm's own picture; Cold Soldier's plates, latch glint, punch and
-- flash; Insect Man's red rings.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The plates close until LOCK_AT; the punch leaves at PUNCH_AT and lands at HIT_AT.
local LOCK_AT = 0.36
local PUNCH_AT = 0.48
local HIT_AT = 0.62
local BRACE = 1
local PUNCH = 2
local BREAK = 3
-- The arm, in the wearer's widths across and heights up.
local ARM = Vector2.new(0.42, 0.52)

local DeadStopPiston = {
	borrow = {
		rear = { hero = "ColdSoldier", piece = "rearBand", scale = 0.85 },
		front = { hero = "ColdSoldier", piece = "middleBand", scale = 0.85 },
		latch = { hero = "ColdSoldier", piece = "latch", scale = 0.8 },
		punch = { hero = "ColdSoldier", piece = "punchShape", scale = 0.45 },
		flash = { hero = "ColdSoldier", piece = "punchFlash", scale = 0.55 },
		rings = { hero = "InsectMan", piece = "rings", scale = 0.75 },
	},
	word = "CHNK-BAM!",
	color = Color3.fromRGB(236, 64, 64),
}

function DeadStopPiston.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "DeadStopPiston", 2)
	local hero = scene.hero
	local function arm(): UDim2
		return FighterScene.on(hero, ARM)
	end

	-- The arm, and the plates closing in around the wearer as it braces.
	GearScene.popIcon(holder, scene, arm, 0.5, 0, HIT_AT + 0.15, { from = 0.5, rotation = 10 })
	PetScene.popOn(holder, "Rear", pieces.rear, function()
		return FighterScene.on(hero, Vector2.new(-0.38, 0.5))
	end, 0.06, { from = 1.5, to = 1, time = 0.55, zIndex = 5 })
	PetScene.popOn(holder, "Front", pieces.front, function()
		return FighterScene.on(hero, Vector2.new(0.36, 0.5))
	end, 0.1, { from = 1.5, to = 1, time = 0.55, zIndex = 5 })
	PetScene.popOn(holder, "Latch", pieces.latch, arm, LOCK_AT, { from = 0.4, to = 1.2, time = 0.3, zIndex = 8 })
	FighterScene.after(holder, LOCK_AT, function()
		GearScene.landStep(scene, BRACE)
	end)

	-- The piston punch at the enemy in front.
	local contact = GearScene.contacts(scene, PUNCH)[1]
	if contact == nil then
		return
	end
	local spot = contact.spot
	local function chest(): UDim2
		return FighterScene.on(spot, Vector2.new(-0.1, 0.55))
	end
	task.delay(PUNCH_AT, scene.attackPose, 0.3)
	GearScene.fly(holder, "Punch", pieces.punch, arm, chest, PUNCH_AT, HIT_AT - PUNCH_AT, 7)
	PetScene.popOn(holder, "Flash", pieces.flash, chest, HIT_AT, { from = 0.4, to = 1.1, time = 0.4, zIndex = 8 })
	PetScene.popOn(holder, "Rings", pieces.rings, chest, HIT_AT, { from = 0.3, to = 1.6, time = 0.5, zIndex = 6 })
	FighterScene.after(holder, HIT_AT, function()
		contact.land()
		GearScene.landOn(scene, BREAK, contact.id)
		scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
	end)
end

return DeadStopPiston
