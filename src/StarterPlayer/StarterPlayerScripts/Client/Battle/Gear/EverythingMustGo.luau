--!strict
-- Iron Monger Warplate: Everything Must Go (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- Act 2 2026-12-24). The warplate shows over the wearer and its racks open: six rockets corkscrew up
-- off its shoulders one after another, trailing smoke, tip over and drop on the enemies, each with
-- its own blast (a hit each). Then the core in its chest charges and the cannon fires one thick beam
-- through the enemy with the most HP (SOLD OUT!, the big hit). Pieces: the warplate's own picture;
-- Battle Machine's ascended rocket, his fireball and puff; Metal Hero's core and ascended beam;
-- the blasts of Metal Monger's first sheet.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene
type Contact = GearScene.Contact

-- The rockets leave from ROCKETS_AT, ROCKET_BEAT apart, and take FLIGHT; the chest charges from
-- CHARGE_AT and fires at FIRE_AT for BEAM_TIME.
local ROCKETS_AT = 0.12
local ROCKET_BEAT = 0.08
local FLIGHT = 0.52
local CHARGE_AT = 0.85
local FIRE_AT = 1.16
local BEAM_TIME = 0.34
-- Effect numbers: the rockets are 1 to 6, the cannon 7.
local ROCKETS = 6
local CANNON = 7
-- The shoulders and the chest, in the wearer's widths across and heights up.
local SHOULDERS = { Vector2.new(-0.28, 0.86), Vector2.new(0.28, 0.86) }
local CHEST = Vector2.new(0.12, 0.56)
local PLATE_HEIGHT = 0.8
-- How high the rockets climb (canvas Y), and how wide they corkscrew (canvas heights).
local CEILING = 0.1
local CORKSCREW = 0.028
local PUFF_EVERY = 0.055
-- How far past its target the beam goes (canvas widths), and how far before it the word stands, so
-- it isn't pushed against the side of the screen when the target is the last enemy.
local THROUGH = 0.12
local WORD_BEFORE = 0.08

local EverythingMustGo = {
	borrow = {
		rocket = { hero = "BattleMachine_A", piece = "rocket", scale = 0.55 },
		puff = { hero = "BattleMachine", piece = "puff", scale = 0.7 },
		fireball = { hero = "BattleMachine", piece = "fireball", scale = 0.5 },
		blast = { enemy = "MetalMonger", piece = "gearBlast", scale = 0.7 },
		core = { hero = "MetalHero", piece = "core" },
		beam = { hero = "MetalHero_A", piece = "beam" },
		burst = { enemy = "MetalMonger", piece = "gearBurst", scale = 1.15 },
	},
	word = "SOLD OUT!",
	color = Color3.fromRGB(110, 218, 255),
}

function EverythingMustGo.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "EverythingMustGo", 2.4)
	local hero = scene.hero
	local function chest(): UDim2
		return FighterScene.on(hero, CHEST)
	end

	scene.attackPose(0.6)
	GearScene.popIcon(holder, scene, function()
		return FighterScene.on(hero, Vector2.new(0, 0.56))
	end, PLATE_HEIGHT, 0, 0.7, { from = 0.5, zIndex = 5 })

	-- The rockets.
	local rocket = pieces.rocket
	for index = 1, ROCKETS do
		local contact: Contact? = GearScene.contacts(scene, index)[1]
		if contact == nil then
			continue
		end
		local target = contact
		local spot = target.spot
		local at = ROCKETS_AT + (index - 1) * ROCKET_BEAT
		local function aim(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end
		if rocket then
			FighterScene.after(holder, at, function()
				local from = FighterScene.on(hero, SHOULDERS[(index - 1) % #SHOULDERS + 1])
				local label = FighterScene.image("Rocket", rocket, 8, holder)
				local previous = from
				local nextPuff = 0
				PetScene.every(label, FLIGHT, function(t: number)
					-- Up almost straight, over the top, and down on the enemy, faster at the end.
					local share = (t / FLIGHT) ^ 1.25
					local to = aim()
					local up = UDim2.fromScale(from.X.Scale + 0.03, CEILING)
					local over = UDim2.fromScale(to.X.Scale - 0.05, CEILING - 0.02)
					local a, b, c =
						FighterScene.lerp(from, up, share),
						FighterScene.lerp(up, over, share),
						FighterScene.lerp(over, to, share)
					local point =
						FighterScene.lerp(FighterScene.lerp(a, b, share), FighterScene.lerp(b, c, share), share)
					-- The corkscrew: a swing across its way that dies out as it dives.
					local swing = math.sin(share * 24 + index) * CORKSCREW * (1 - share)
					point += UDim2.fromScale(swing * 9 / 16, swing * 0.4)
					if FighterScene.length(holder, previous, point) > 0.0004 then
						label.Rotation = FighterScene.angle(holder, previous, point)
					end
					label.Position = point
					if t >= nextPuff and t < FLIGHT * 0.9 then
						nextPuff = t + PUFF_EVERY
						FighterScene.pop(holder, "Puff", pieces.puff, previous, 0, {
							from = 0.5,
							to = 1,
							time = 0.3,
							zIndex = 4,
						})
					end
					previous = point
				end)
				task.delay(FLIGHT, label.Destroy, label)
			end)
		end
		local lands = at + FLIGHT
		PetScene.popOn(holder, "Fireball", pieces.fireball, aim, lands, { from = 0.3, to = 1, time = 0.3, zIndex = 6 })
		PetScene.popOn(holder, "Blast", pieces.blast, aim, lands, {
			from = 0.4,
			to = 1,
			time = 0.22,
			rotation = index * 50,
			zIndex = 7,
		})
		task.delay(lands, target.land)
	end

	-- The chest cannon.
	local final: Contact? = GearScene.contacts(scene, CANNON)[1]
	if final == nil then
		return
	end
	local strongest = final
	local function heart(): UDim2
		return FighterScene.on(strongest.spot, Vector2.new(0, 0.5))
	end
	for beat = 0, 2 do
		PetScene.popOn(holder, "Charge", pieces.core, chest, CHARGE_AT + beat * 0.09, {
			from = 1.6,
			to = 0.5 + beat * 0.35,
			time = 0.2,
			rotation = beat * 30,
			zIndex = 9,
		})
	end
	FighterScene.after(holder, FIRE_AT, function()
		scene.attackPose(BEAM_TIME + 0.1)
		local beam = pieces.beam
		if beam then
			local label = FighterScene.image("Beam", beam, 8, holder)
			PetScene.every(label, BEAM_TIME, function(t: number)
				local from, through = chest(), heart()
				-- On through it, and out the other side.
				local ahead = FighterScene.length(holder, from, through)
				local to = FighterScene.lerp(from, through, 1 + THROUGH / math.max(ahead, 0.05))
				local pulse = 1 + 0.15 * math.sin(t * 70)
				local thick = if t > BEAM_TIME * 0.7 then (BEAM_TIME - t) / (BEAM_TIME * 0.3) else pulse
				label.Position = FighterScene.lerp(from, to, 0.5)
				label.Size = UDim2.fromScale(FighterScene.length(holder, from, to), beam.size.Y.Scale * 1.5 * thick)
				label.Rotation = FighterScene.angle(holder, from, to)
			end)
			task.delay(BEAM_TIME, label.Destroy, label)
		end
		strongest.land()
		scene.word(FighterScene.on(strongest.spot, Vector2.new(0, 1.4)) - UDim2.fromScale(WORD_BEFORE, 0))
	end)
	PetScene.popOn(holder, "Muzzle", pieces.core, chest, FIRE_AT, { from = 1, to = 1.7, time = 0.3, zIndex = 9 })
	PetScene.popOn(holder, "Burst", pieces.burst, heart, FIRE_AT + 0.03, {
		from = 0.4,
		to = 1.1,
		time = 0.45,
		zIndex = 9,
	})
end

return EverythingMustGo
