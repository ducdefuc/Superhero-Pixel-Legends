--!strict
-- Cross Skeleton's Power Gauntlets: Bunker Buster (GEAR_PLAN.md, "The Mythic abilities"; built by
-- Claude, G2 2026-12-13). The gauntlets show at the wearer's fists, shaking as they charge, and
-- punch the ground: it cracks, and a red shockwave runs along the ground through the enemies in
-- place, the ground cracking under each (the first hit and the Stun). Then the gauntlets fly at the
-- enemy with the most HP and land a second blow in a fiery blast (KRAK-KOOM!). Pieces: the
-- gauntlets' own picture; Insect Man's ground crack and shockwave; Jugg Titan's crack, burst and
-- boom.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It charges until PUNCH_AT; the shockwave reaches the enemies from WAVE_FIRST to WAVE_LAST; the
-- gauntlets fly at BLOW_AT and the blow lands BLOW_FLIGHT later.
local PUNCH_AT = 0.3
local WAVE_FIRST = 0.4
local WAVE_LAST = 0.7
local BLOW_AT = 0.82
local BLOW_FLIGHT = 0.2
local QUAKE = 1
local STUN = 2
local BLOW = 3
-- The wearer's fists, and where the punch hits the ground, in its widths across and heights up.
local FISTS = Vector2.new(0.42, 0.5)
local PUNCH = Vector2.new(0.7, 0.05)
local GAUNTLETS_HEIGHT = 0.55

local BunkerBuster = {
	borrow = {
		crack = { hero = "InsectMan", piece = "crack", scale = 0.7 },
		wave = { hero = "InsectMan", piece = "wave", scale = 0.7 },
		cracks = { hero = "JuggTitan", piece = "crack", scale = 0.45 },
		burst = { hero = "JuggTitan", piece = "burst2", scale = 0.55 },
		boom = { hero = "JuggTitan", piece = "boom", scale = 0.55 },
	},
	word = "KRAK-KOOM!",
	color = Color3.fromRGB(255, 98, 44),
}

function BunkerBuster.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BunkerBuster", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "BunkerBusterGround", 2.2)
	local hero = scene.hero
	local function fists(): UDim2
		return FighterScene.on(hero, FISTS)
	end
	local function punch(): UDim2
		return FighterScene.on(hero, PUNCH)
	end

	-- The gauntlets charge, shaking, then punch the ground.
	GearScene.popIcon(holder, scene, function()
		local shake = math.sin(os.clock() * 60) * 0.003
		return fists() + UDim2.fromScale(shake, 0)
	end, GAUNTLETS_HEIGHT, 0, PUNCH_AT, { from = 0.5 })
	task.delay(PUNCH_AT - 0.08, scene.attackPose, 0.3)
	GearScene.throwIcon(holder, scene, GAUNTLETS_HEIGHT, fists, punch, PUNCH_AT - 0.08, 0.1, 0, 0)
	PetScene.popOn(ground, "Crack", pieces.crack, punch, PUNCH_AT, { from = 0.5, to = 1.1, time = 0.7, zIndex = 1 })
	PetScene.popOn(holder, "Burst", pieces.burst, punch, PUNCH_AT, { from = 0.4, to = 1, time = 0.35, zIndex = 6 })

	-- The shockwave through the enemies in place.
	local quake = GearScene.contacts(scene, QUAKE)
	local start = punch()
	local times = PetScene.byDistance(quake, start, WAVE_FIRST, WAVE_LAST)
	-- The wave runs out to the enemy it reaches last.
	local farIndex: number? = nil
	for index in quake do
		if farIndex == nil or times[index] > times[farIndex] then
			farIndex = index
		end
	end
	if farIndex then
		local farSpot = quake[farIndex].spot
		GearScene.fly(ground, "Wave", pieces.wave, punch, function()
			return farSpot.feet
		end, PUNCH_AT, WAVE_LAST - PUNCH_AT + 0.08, 2)
	end
	for index, contact in quake do
		local spot = contact.spot
		local at = times[index]
		PetScene.popOn(ground, "Cracks", pieces.cracks, function()
			return spot.feet
		end, at, { from = 0.5, to = 1, time = 0.6, zIndex = 1 })
		FighterScene.after(holder, at, function()
			contact.land()
			GearScene.landOn(scene, STUN, contact.id)
		end)
	end

	-- The second blow, on the enemy with the most HP.
	local blow = GearScene.contacts(scene, BLOW)[1]
	if blow == nil then
		return
	end
	local spot = blow.spot
	local function chest(): UDim2
		return FighterScene.on(spot, Vector2.new(-0.1, 0.5))
	end
	task.delay(BLOW_AT, scene.attackPose, 0.3)
	GearScene.throwIcon(holder, scene, GAUNTLETS_HEIGHT, fists, chest, BLOW_AT, BLOW_FLIGHT, 0, 0.05, function()
		blow.land()
		scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
	end)
	PetScene.popOn(
		holder,
		"Boom",
		pieces.boom,
		chest,
		BLOW_AT + BLOW_FLIGHT,
		{ from = 0.4, to = 1.05, time = 0.5, zIndex = 7 }
	)
end

return BunkerBuster
