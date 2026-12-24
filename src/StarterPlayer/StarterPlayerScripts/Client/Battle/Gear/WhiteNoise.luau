--!strict
-- Omega Resonance Cannon: White Noise (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 2
-- 2026-12-24). The cannon levels at the enemy line and its chamber goes white-hot. Then it bursts
-- twice: two walls of white sound rings roll over the line one after the other, growing as they go,
-- and flash on each enemy they pass (a hit each; KSSSHHHH! with the first). Behind the second,
-- static crackles over every enemy as its voice is cut (the Seal: no specials). Pieces: the cannon's
-- own picture; Klav's wall and static, drawn for this (tools/gear/draw_pieces.py); Metal Hero's core
-- and muzzle flash.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When each wall leaves the cannon, and how long it takes to roll past the line.
local WALLS_AT = { 0.3, 0.58 }
local ROLL = 0.42
local STRIKES = { 1, 2 }
local SEAL = 3
-- The cannon, in the wearer's widths across and heights up; its picture points 20 degrees up.
local CANNON = Vector2.new(0.55, 0.55)
local CANNON_HEIGHT = 0.6
local CANNON_TURN = 20
-- How far past the last enemy the walls go (canvas widths), and how big they get.
local OVERSHOOT = 0.09
local WALL_FROM, WALL_TO = 0.4, 1.25
-- How long the static crackles over each enemy, and how often it jumps.
local STATIC_TIME = 0.55
local STATIC_BEAT = 0.05

local WhiteNoise = {
	borrow = {
		wall = { enemy = "Klav", piece = "wall" },
		static = { enemy = "Klav", piece = "static", scale = 0.95 },
		core = { hero = "MetalHero", piece = "core" },
		flash = { hero = "MetalHero", piece = "muzzle", scale = 0.9 },
	},
	word = "KSSSHHHH!",
	color = Color3.fromRGB(150, 222, 255),
}

function WhiteNoise.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "WhiteNoise", 2.4)
	local hero = scene.hero
	local function cannon(): UDim2
		return FighterScene.on(hero, CANNON)
	end
	local icon = GearScene.iconOf(scene.gearId, CANNON_HEIGHT * GearScene.HERO_HEIGHT)
	local function muzzle(): UDim2
		return cannon() + UDim2.fromScale(if icon then icon.size.X.Scale * 0.45 else 0.03, 0)
	end

	-- It levels at them, and the chamber heats.
	GearScene.popIcon(holder, scene, cannon, CANNON_HEIGHT, 0, WALLS_AT[2] + 0.4, {
		from = 0.4,
		rotation = CANNON_TURN,
		zIndex = 7,
	})
	PetScene.popOn(holder, "Heat", pieces.core, muzzle, 0.08, { from = 0.2, to = 1.1, time = 0.34, zIndex = 8 })

	local struck = GearScene.contacts(scene, STRIKES[1])
	local wall = pieces.wall
	for index, at in WALLS_AT do
		local contacts = GearScene.contacts(scene, STRIKES[index])
		local from = muzzle()
		local height = GearScene.middleOf(scene, struck).Y.Scale
		local to = UDim2.fromScale(GearScene.pastLine(scene, struck, 0.5, OVERSHOOT).X.Scale, height)
		FighterScene.after(holder, at, function()
			scene.attackPose(0.25)
			if wall then
				local label = FighterScene.image("Wall", wall, 6, holder)
				label.Position = from
				FighterScene.grow(label, WALL_FROM, WALL_TO, ROLL)
				PetScene.every(label, ROLL, function(t: number)
					label.Position = FighterScene.lerp(from, to, t / ROLL)
				end)
				FighterScene.tweenLater(ROLL * 0.8, label, ROLL * 0.2, { ImageTransparency = 1 })
				task.delay(ROLL, label.Destroy, label)
			end
		end)
		PetScene.popOn(holder, "Muzzle", pieces.flash, muzzle, at, { from = 0.5, to = 1.3, time = 0.22, zIndex = 9 })

		-- Each enemy it passes takes its hit; the second wall leaves static over it.
		for number, passed in GearScene.passTimes(contacts, from, to, at, ROLL) do
			local contact = contacts[number]
			local spot = contact.spot
			PetScene.popOn(holder, "Ring", pieces.flash, function()
				return FighterScene.on(spot, Vector2.new(0, 0.55))
			end, passed, { from = 0.4, to = 1.15, time = 0.25, zIndex = 8 })
			task.delay(passed, contact.land)
			if index == #WALLS_AT then
				task.delay(passed + 0.04, GearScene.landOn, scene, SEAL, contact.id)
				local static = pieces.static
				if static then
					FighterScene.after(holder, passed + 0.04, function()
						local label = FighterScene.image("Static", static, 9, holder)
						local beat = -1
						PetScene.every(label, STATIC_TIME, function(t: number)
							local now = math.floor(t / STATIC_BEAT)
							if now ~= beat then
								-- It jumps, turns over and thins out in beats, like a dead channel.
								beat = now
								label.Rotation = if now % 2 == 0 then 0 else 180
								label.ImageTransparency = if now % 3 == 2 then 0.45 else 0.05 + 0.6 * t / STATIC_TIME
							end
							local jump = if now % 2 == 0 then 0.03 else -0.03
							label.Position = FighterScene.on(spot, Vector2.new(jump, 0.82))
						end)
						task.delay(STATIC_TIME, label.Destroy, label)
					end)
				end
			end
		end
	end
	FighterScene.after(holder, WALLS_AT[1] + ROLL * 0.6, function()
		scene.word(GearScene.middleOf(scene, struck) - UDim2.fromScale(0, 0.2))
	end)
end

return WhiteNoise
