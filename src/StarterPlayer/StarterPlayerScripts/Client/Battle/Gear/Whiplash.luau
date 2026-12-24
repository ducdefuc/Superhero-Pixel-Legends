--!strict
-- Thunderlash Gauntlets: Whiplash (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 2
-- 2026-12-24). The gauntlets show crackling at the wearer's fists and two live whips crack out, one
-- at the front enemy and one at the back one, and wrap round them (KRA-KZZT!, the hits and the
-- Stuns; early, since the Stuns are short). The whips hold taut and shiver, a jolt runs down both
-- into the enemies, and they snap back. With one enemy left, both take it. Pieces: the gauntlets'
-- own picture; Whip Hero's whip and coil, drawn for this (tools/gear/draw_pieces.py), and his burst;
-- Shield Hero's ascended ring; Metal Hero's core (the jolt).

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene
type Contact = GearScene.Contact

-- When each whip leaves (the front enemy's, the back one's); it takes OUT to get there, holds for
-- HOLD and is back after BACK. The jolt leaves JOLT_AT after it wraps and takes JOLT to run down it.
local LASH_AT = { 0.12, 0.2 }
local OUT = 0.13
local HOLD = 0.46
local BACK = 0.12
local JOLT_AT = 0.12
local JOLT = 0.14
-- Effect numbers: each whip's Strike, and the Stun that goes with it.
local STRIKES = { 1, 3 }
local STUNS = { 2, 4 }
-- The fists the whips leave from, in the wearer's widths across and heights up.
local FISTS = { Vector2.new(0.42, 0.48), Vector2.new(0.42, 0.72) }
local GAUNTLETS = Vector2.new(0.36, 0.6)
local GAUNTLETS_HEIGHT = 0.45

local Whiplash = {
	borrow = {
		whip = { enemy = "WhipHero", piece = "whip" },
		coil = { enemy = "WhipHero", piece = "coil" },
		burst = { enemy = "WhipHero", piece = "gearBurst", scale = 0.85 },
		ring = { hero = "ShieldHero_A", piece = "ring", scale = 0.55 },
		jolt = { hero = "MetalHero", piece = "core", scale = 0.9 },
	},
	word = "KRA-KZZT!",
	color = Color3.fromRGB(104, 206, 255),
}

function Whiplash.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Whiplash", 2)
	local hero = scene.hero
	local function gauntlets(): UDim2
		return FighterScene.on(hero, GAUNTLETS)
	end
	local gone = LASH_AT[2] + OUT + HOLD + BACK

	scene.attackPose(gone)
	GearScene.popIcon(holder, scene, gauntlets, GAUNTLETS_HEIGHT, 0, gone + 0.1, { from = 0.4, zIndex = 8 })
	PetScene.popOn(holder, "Ring", pieces.ring, gauntlets, 0.04, { from = 0.5, to = 1.1, time = 0.3, zIndex = 7 })

	local whip = pieces.whip
	local coil = pieces.coil
	for index, at in LASH_AT do
		local contact: Contact? = GearScene.contacts(scene, STRIKES[index])[1]
		if contact == nil then
			continue
		end
		local target = contact
		local spot = target.spot
		local function fist(): UDim2
			return FighterScene.on(hero, FISTS[index])
		end
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end

		-- The whip: out, taut, back.
		if whip then
			FighterScene.after(holder, at, function()
				local label = FighterScene.image("Whip", whip, 6, holder)
				PetScene.every(label, OUT + HOLD + BACK, function(t: number)
					local reach = 1
					if t < OUT then
						reach = t / OUT
					elseif t > OUT + HOLD then
						reach = 1 - (t - OUT - HOLD) / BACK
					end
					local from = fist()
					local tip = FighterScene.lerp(from, chest(), reach)
					-- Loose on the way out, then pulled tight and shivering.
					local wave = if t < OUT then 1.6 else 0.75 + 0.35 * math.abs(math.sin(t * 45))
					label.Position = FighterScene.lerp(from, tip, 0.5)
					label.Size = UDim2.fromScale(
						math.max(FighterScene.length(holder, from, tip), 0.001),
						whip.size.Y.Scale * wave
					)
					label.Rotation = FighterScene.angle(holder, from, tip)
				end)
				task.delay(OUT + HOLD + BACK, label.Destroy, label)
			end)
		end

		-- It wraps round the enemy.
		local wrapped = at + OUT
		if coil then
			PetScene.popOn(
				holder,
				"Coil",
				PetScene.scaled(coil, spot.width * 1.2 / coil.size.X.Scale),
				chest,
				wrapped,
				{ from = 1.7, to = 1, time = HOLD + 0.1, zIndex = 7 }
			)
		end
		PetScene.popOn(holder, "Crack", pieces.jolt, chest, wrapped, { from = 0.5, to = 1.5, time = 0.2, zIndex = 9 })
		task.delay(wrapped, function()
			target.land()
			GearScene.landOn(scene, STUNS[index], target.id)
		end)

		-- The jolt runs down it.
		GearScene.fly(holder, "Jolt", pieces.jolt, fist, chest, wrapped + JOLT_AT, JOLT, 9)
		PetScene.popOn(
			holder,
			"Burst",
			pieces.burst,
			chest,
			wrapped + JOLT_AT + JOLT,
			{ from = 0.4, to = 1.05, time = 0.32, zIndex = 8 }
		)
	end
	FighterScene.after(holder, LASH_AT[1] + OUT, function()
		local both = table.clone(GearScene.contacts(scene, STRIKES[1]))
		for _, contact in GearScene.contacts(scene, STRIKES[2]) do
			table.insert(both, contact)
		end
		scene.word(GearScene.middleOf(scene, both) - UDim2.fromScale(0, 0.2))
	end)
end

return Whiplash
