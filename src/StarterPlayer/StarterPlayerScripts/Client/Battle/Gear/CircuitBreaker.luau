--!strict
-- Electric's Lightning Core: Circuit Breaker (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- G3 2026-12-13). The core shows at the wearer's chest, crackling inside a ring of lightning. Then
-- it discharges: one thick yellow bolt slams the enemy with the most HP, a bolt strikes down on it
-- with a blast (ZIKKA-ZAK!, the hit) and a seal stamps over it (the Seal: no specials). Sparks jump
-- back from it to every other hero (the energy). Pieces: the core's own picture; Electric's ring,
-- arc, bolt, strike, burst and spark; Sorcerer Hero's sigil.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It charges until FIRE_AT; the bolt shows for BOLT_TIME; the sparks leave at SPARKS_AT and take
-- SPARK_FLIGHT to reach the heroes.
local FIRE_AT = 0.4
local BOLT_TIME = 0.22
local SPARKS_AT = 0.62
local SPARK_FLIGHT = 0.32
local STRIKE = 1
local SEAL = 2
local ENERGY = 3
-- The wearer's chest, in its widths across and heights up.
local CHEST = Vector2.new(0.3, 0.55)
local CORE_HEIGHT = 0.42

local CircuitBreaker = {
	borrow = {
		ring = { hero = "ElectricHero", piece = "ring", scale = 0.45 },
		arc = { hero = "ElectricHero", piece = "arc", scale = 0.45 },
		bolt = { hero = "ElectricHero", piece = "bolt", scale = 1 },
		strike = { hero = "ElectricHero", piece = "strike", scale = 0.8 },
		burst = { hero = "ElectricHero", piece = "burst", scale = 0.85 },
		spark = { hero = "ElectricHero", piece = "spark", scale = 2.4 },
		seal = { hero = "SorcererHero", piece = "sigil", scale = 0.9 },
	},
	word = "ZIKKA-ZAK!",
	color = Color3.fromRGB(255, 222, 64),
}

function CircuitBreaker.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "CircuitBreaker", 2)
	local hero = scene.hero
	local function chest(): UDim2
		return FighterScene.on(hero, CHEST)
	end

	-- The core charges, crackling.
	GearScene.popIcon(holder, scene, chest, CORE_HEIGHT, 0, FIRE_AT + 0.15, { from = 0.4, zIndex = 7 })
	PetScene.popOn(holder, "Ring", pieces.ring, chest, 0.05, { from = 0.4, to = 1.1, time = FIRE_AT, zIndex = 6 })
	for index = 1, 3 do
		PetScene.popOn(holder, "Arc", pieces.arc, chest, 0.06 + index * 0.09, {
			from = 0.6,
			to = 1,
			time = 0.14,
			rotation = index * 65,
			zIndex = 8,
		})
	end

	local target = GearScene.contacts(scene, STRIKE)[1]
	if target == nil then
		return
	end
	local spot = target.spot
	local function body(): UDim2
		return FighterScene.on(spot, Vector2.new(0, 0.5))
	end

	-- The discharge: a thick bolt from the core to it, a strike down on it, and the seal.
	FighterScene.after(holder, FIRE_AT, function()
		scene.attackPose(0.3)
		local bolt = pieces.bolt
		if bolt then
			local beam = FighterScene.stretch(holder, "Bolt", bolt, chest(), body(), 1.6, 7)
			PetScene.every(beam, BOLT_TIME, function(t: number)
				-- It flickers, and follows them both.
				local from, to = chest(), body()
				beam.Position = FighterScene.lerp(from, to, 0.5)
				beam.Size = UDim2.fromScale(FighterScene.length(holder, from, to), beam.Size.Y.Scale)
				beam.Rotation = FighterScene.angle(holder, from, to) + (if math.floor(t * 30) % 2 == 0 then 180 else 0)
			end)
			FighterScene.tweenLater(BOLT_TIME * 0.6, beam, BOLT_TIME * 0.4, { ImageTransparency = 1 })
			task.delay(BOLT_TIME, beam.Destroy, beam)
		end
		target.land()
		GearScene.landOn(scene, SEAL, target.id)
		scene.word(FighterScene.on(spot, Vector2.new(0, 1.45)))
	end)
	PetScene.popOn(holder, "Strike", pieces.strike, function()
		return spot.feet
	end, FIRE_AT, { from = 0.8, to = 1, time = 0.3, anchor = Vector2.new(0.5, 1), zIndex = 7 })
	PetScene.popOn(
		holder,
		"Burst",
		pieces.burst,
		body,
		FIRE_AT + 0.03,
		{ from = 0.4, to = 1.1, time = 0.35, zIndex = 8 }
	)
	PetScene.popOn(holder, "Seal", pieces.seal, function()
		return FighterScene.on(spot, Vector2.new(0, 0.6))
	end, FIRE_AT + 0.12, { from = 1.6, to = 1, time = 0.55, zIndex = 6 })

	-- Sparks jump back to every other hero.
	for index, contact in GearScene.contacts(scene, ENERGY) do
		local ally = contact.spot
		PetScene.arc(holder, "Spark", pieces.spark, body(), function()
			return FighterScene.on(ally, Vector2.new(0, 0.6))
		end, 0.06, SPARK_FLIGHT, SPARKS_AT + index * 0.04, 360)
		-- It flashes on the hero it reaches.
		PetScene.popOn(holder, "Charge", pieces.spark, function()
			return FighterScene.on(ally, Vector2.new(0, 0.6))
		end, SPARKS_AT + index * 0.04 + SPARK_FLIGHT, { from = 0.6, to = 1.8, time = 0.3, zIndex = 8 })
		task.delay(SPARKS_AT + index * 0.04 + SPARK_FLIGHT, contact.land)
	end
end

return CircuitBreaker
