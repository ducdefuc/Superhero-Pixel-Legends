--!strict
-- Redline Core: Red Alert (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3 2026-12-29). A
-- warning light turns over the field. Five round charges bounce into the line, land by their enemies and
-- blink faster and faster, then go off one after another in orange blasts (the five hits). The last one
-- leaves the whole line burning (the Burn). Pieces: the core's own picture; Red Centuri's disc; Red Angry
-- Hero's boom, ring, flare and rocks.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The charges are thrown from THROW_AT, GAP apart, fly for FLIGHT, and go off from BLOW_AT, BLOW_GAP apart.
local THROW_AT = 0.08
local GAP = 0.06
local FLIGHT = 0.4
local BLOW_AT = 0.95
local BLOW_GAP = 0.11
local CHARGES = 5
local BURN = 6
-- The warning light: how often it comes round.
local ALARM_BEAT = 0.3

local RedAlert = {
	borrow = {
		charge = { hero = "RedCenturiHero_A", piece = "disc", scale = 0.32 },
		boom = { hero = "RedAngryHeroHero", piece = "boom", scale = 1.1 },
		ring = { hero = "RedAngryHeroHero", piece = "ring", scale = 0.7 },
		flare = { hero = "RedAngryHeroHero", piece = "flare", scale = 0.7 },
		rocks = { hero = "RedAngryHeroHero", piece = "rocks", scale = 0.7 },
	},
	word = "BEEP BEEP BOOM!",
	color = Color3.fromRGB(255, 160, 50),
}

function RedAlert.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RedAlert", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "RedAlertGround", 2.8)
	local line = GearScene.contacts(scene, BURN)
	local over = BLOW_AT + BLOW_GAP * (CHARGES - 1)
	local function core(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.45))
	end

	scene.attackPose(0.4)
	GearScene.popIcon(holder, scene, core, 0.75, 0, over, { from = 0.4, zIndex = 8 })
	for index = 0, math.floor(over / ALARM_BEAT) do
		GearScene.wash(ground, Color3.fromRGB(150, 52, 0), 0.66, ALARM_BEAT * index, ALARM_BEAT * 0.9)
		PetScene.popOn(holder, "Alarm", pieces.ring, core, ALARM_BEAT * index, {
			from = 0.3,
			to = 1.1,
			time = ALARM_BEAT,
			zIndex = 6,
		})
	end

	for index = 1, CHARGES do
		local contact = GearScene.contacts(scene, index)[1]
		local thrown = THROW_AT + GAP * (index - 1)
		local blows = BLOW_AT + BLOW_GAP * (index - 1)
		-- By its enemy's feet; two on the same one don't lie on top of each other.
		local side = 0.35 * (((index * 2) % 5) / 2 - 1)
		local function rest(): UDim2
			return if contact
				then FighterScene.on(contact.spot, Vector2.new(side, 0.1))
				else GearScene.footOf(scene, line)
		end
		local charge = pieces.charge
		if charge then
			FighterScene.after(holder, thrown, function()
				local from = FighterScene.on(scene.hero, Vector2.new(0.4, 0.8))
				local label = FighterScene.image("Charge", charge, 8, holder)
				local waits = blows - thrown
				PetScene.every(label, waits, function(t: number)
					local share = math.clamp(t / FLIGHT, 0, 1)
					-- One high bounce, one low one.
					local hop = if share < 0.7
						then 0.22 * math.sin(share / 0.7 * math.pi)
						else 0.05 * math.sin((share - 0.7) / 0.3 * math.pi)
					label.Position = FighterScene.lerp(from, rest(), share) - UDim2.fromScale(0, hop)
					label.Rotation = 540 * share
					-- It blinks faster and faster, and swells just before it goes.
					local left = waits - t
					local beat = math.max(left * 0.22, 0.03)
					local lit = share < 1 or math.floor(left / beat) % 2 == 0
					label.ImageColor3 = if lit then Color3.new(1, 1, 1) else Color3.fromRGB(120, 60, 40)
					local swell = 1 + 0.35 * math.clamp(1 - left / 0.12, 0, 1)
					label.Size = UDim2.fromScale(charge.size.X.Scale * swell, charge.size.Y.Scale * swell)
				end)
				FighterScene.after(holder, waits, function()
					label:Destroy()
				end)
			end)
		end
		PetScene.popOn(holder, "Boom", pieces.boom, function()
			return rest() - UDim2.fromScale(0, 0.04)
		end, blows, { from = 0.3, to = 1 + 0.08 * index, time = 0.36, rotation = 20 * index, zIndex = 9 })
		PetScene.popOn(holder, "Rocks", pieces.rocks, function()
			return rest() - UDim2.fromScale(0, 0.07)
		end, blows + 0.03, { from = 0.4, to = 1.2, time = 0.32, zIndex = 7 })
		if contact then
			FighterScene.after(holder, blows, contact.land)
		end
	end
	FighterScene.after(holder, BLOW_AT, function()
		scene.word(GearScene.middleOf(scene, line) - UDim2.fromScale(0, 0.24))
	end)
	for index, contact in line do
		local spot = contact.spot
		PetScene.popOn(holder, "Fire", pieces.flare, function()
			return spot.feet + UDim2.fromScale(0, 0.012)
		end, over + 0.02 * index, { from = 0.3, to = 1, time = 0.5, zIndex = 7, anchor = Vector2.new(0.5, 1) })
		FighterScene.after(holder, over + 0.02 * index, contact.land)
	end
end

return RedAlert
