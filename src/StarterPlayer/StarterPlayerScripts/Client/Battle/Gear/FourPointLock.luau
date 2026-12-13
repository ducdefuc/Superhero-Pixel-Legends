--!strict
-- Dr. Squid's Mechanical Arms: Four-Point Lock (GEAR_PLAN.md, "The Mythic abilities"; built by
-- Claude, G3 2026-12-13). The arms show on the wearer's back, then lash out four times, front and
-- back in turn: a low arm shoots out at the front enemy and clamps it, a high arm swings over and
-- slams down on the back one, then the same again (CLACK-CLACK! on the third). Each lands its hit
-- with a burst; on the last blow at each enemy the claws drag at it (its Slow) and dust kicks up.
-- Pieces: the arms' own picture; Dr Squid's clamp, slam, burst and dust.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The four strikes in order: their effect's number, whether the arm goes high (the back enemy),
-- when it leaves, and the Slow that lands with it (the last strike on each enemy).
local STRIKES = {
	{ effect = 1, high = false, at = 0.3 },
	{ effect = 2, high = true, at = 0.5 },
	{ effect = 3, high = false, at = 0.72, slow = 5 },
	{ effect = 4, high = true, at = 0.92, slow = 6 },
}
local REACH_TIME = 0.16
local WORD_STRIKE = 3
-- The wearer's back, where the arms come from, in its widths across and heights up.
local BACK = Vector2.new(-0.25, 0.6)
local ARMS_HEIGHT = 0.6

local FourPointLock = {
	borrow = {
		clamp = { hero = "DrSquidHero", piece = "clamp", scale = 0.5 },
		slam = { hero = "DrSquidHero", piece = "slam", scale = 0.45 },
		burst = { hero = "DrSquidHero", piece = "burst", scale = 0.4 },
		dust = { hero = "DrSquidHero", piece = "dust", scale = 0.55 },
	},
	word = "CLACK-CLACK!",
	color = Color3.fromRGB(150, 230, 120),
}

function FourPointLock.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "FourPointLock", 2.2)
	local hero = scene.hero
	local function back(): UDim2
		return FighterScene.on(hero, BACK)
	end
	GearScene.popIcon(holder, scene, back, ARMS_HEIGHT, 0, STRIKES[#STRIKES].at + REACH_TIME + 0.2, { from = 0.4 })

	for number, strike in STRIKES do
		local contact = GearScene.contacts(scene, strike.effect)[1]
		if contact == nil then
			continue
		end
		local spot = contact.spot
		local function body(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		local landAt = strike.at + REACH_TIME
		task.delay(strike.at, scene.attackPose, 0.18)
		if strike.high then
			-- It swings over and slams down on the back enemy.
			PetScene.popOn(holder, "Slam", pieces.slam, function()
				return spot.feet + UDim2.fromScale(0, 0.01)
			end, strike.at + 0.04, { from = 0.5, to = 1, time = 0.36, anchor = Vector2.new(0.5, 1), zIndex = 7 })
		else
			-- It shoots out low and clamps the front enemy.
			GearScene.fly(holder, "Clamp", pieces.clamp, back, body, strike.at, REACH_TIME + 0.12, 7)
		end
		PetScene.popOn(holder, "Burst", pieces.burst, body, landAt, { from = 0.4, to = 1, time = 0.3, zIndex = 8 })
		FighterScene.after(holder, landAt, function()
			contact.land()
			if strike.slow then
				GearScene.landOn(scene, strike.slow, contact.id)
			end
			if number == WORD_STRIKE then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
			end
		end)
		if strike.slow then
			PetScene.popOn(holder, "Dust", pieces.dust, function()
				return spot.feet
			end, landAt + 0.05, { from = 0.5, to = 1.1, time = 0.5, anchor = Vector2.new(0.5, 1), zIndex = 4 })
		end
	end
	-- Without a third strike (a lone enemy fell), the word goes on whatever was hit last.
	if GearScene.contacts(scene, STRIKES[WORD_STRIKE].effect)[1] == nil then
		FighterScene.after(holder, STRIKES[1].at + REACH_TIME, function()
			scene.word(FighterScene.on(hero, Vector2.new(1, 1.4)))
		end)
	end
end

return FourPointLock
