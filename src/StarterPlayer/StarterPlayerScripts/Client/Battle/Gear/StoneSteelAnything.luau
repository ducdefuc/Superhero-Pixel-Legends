--!strict
-- Absorbing Hide: Stone, Steel, Anything (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The wearer stamps and turns gray as the rock it stands on, stones closing on it from all
-- sides (the Guard). Then a bright line runs up over it from its feet, and where it has passed the wearer
-- shines like steel, with a glint and two arcs of light that would send any blow back (the Reflect).
-- Pieces: the hide's own picture; Absorbing Guy's spikes, rocks, ring, arcs and star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The stone closes at STONE_AT; the line runs from LINE_AT to SHINE_AT.
local STONE_AT = 0.3
local LINE_AT = 0.72
local SHINE_AT = 0.98
local GUARD, REFLECT = 1, 2
local STONE = Color3.fromRGB(166, 168, 180)
local STEEL = Color3.fromRGB(196, 222, 255)
-- The stones that close on it: which way each comes from, and how big it is.
local STONES = 8

local StoneSteelAnything = {
	borrow = {
		spikes = { hero = "AbsorbingGuyHero", piece = "spikes", scale = 0.9 },
		rocks = { hero = "AbsorbingGuyHero", piece = "rocks", scale = 0.55 },
		ring = { hero = "AbsorbingGuyHero", piece = "ring", scale = 0.85 },
		arcs = { hero = "AbsorbingGuyHero", piece = "swirl", scale = 0.62 },
		star = { hero = "AbsorbingGuyHero", piece = "star", scale = 0.85 },
	},
	word = "KTANNNG!",
	color = Color3.fromRGB(206, 218, 236),
}

function StoneSteelAnything.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "StoneSteelAnything", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "StoneSteelAnythingGround", 2.4)
	local hero = scene.hero
	local function chest(): UDim2
		return GearScene.around(hero, 0, 0)
	end

	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 1.05)
	end, 0.72, 0, 0.8, { from = 0.5, zIndex = 8 })

	-- Stone: it stamps, and the rock comes to it.
	scene.attackPose(0.35)
	GearScene.hold(ground, "Ring", pieces.ring, function()
		return hero.feet
	end, 0.04, 0.6, { from = 0.25, to = 1.1, fade = 0.35, zIndex = 3 })
	for index = 1, STONES do
		local angle = math.rad(360 * (index - 0.5) / STONES)
		local leaves = 0.02 * index
		FighterScene.after(holder, leaves, function()
			local piece = pieces.rocks
			if piece == nil then
				return
			end
			local label = FighterScene.image("Stone", piece, 7, holder)
			local flight = STONE_AT - leaves
			PetScene.every(label, flight, function(t: number)
				local out = 1.35 * (1 - (t / flight) ^ 2) + 0.18
				label.Position = GearScene.around(hero, math.cos(angle) * out, math.sin(angle) * out)
				label.Rotation = 220 * t / flight + 45 * index
			end)
			task.delay(flight, label.Destroy, label)
		end)
	end
	FighterScene.after(holder, STONE_AT, function()
		scene.tint(STONE, SHINE_AT - STONE_AT + 0.3)
		GearScene.landStep(scene, GUARD)
	end)
	GearScene.hold(ground, "Spikes", pieces.spikes, function()
		return hero.feet + UDim2.fromScale(0, 0.02)
	end, STONE_AT, 0.85, { from = 0.2, fade = 0.3, anchor = Vector2.new(0.5, 1), zIndex = 5 })

	-- Steel: the line runs up over it.
	FighterScene.after(holder, LINE_AT, function()
		local line = Instance.new("Frame")
		line.Name = "Line"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BackgroundColor3 = Color3.new(1, 1, 1)
		line.BorderSizePixel = 0
		line.ZIndex = 8
		line.Parent = holder
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.1),
			NumberSequenceKeypoint.new(0.75, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = line
		local time = SHINE_AT - LINE_AT
		PetScene.every(line, time, function(t: number)
			line.Position = FighterScene.on(hero, Vector2.new(0, 1.05 * t / time))
			line.Size = UDim2.fromScale(GearScene.HERO_HEIGHT * 9 / 16 * 1.1, 0.012)
		end)
		task.delay(time, line.Destroy, line)
	end)
	FighterScene.after(holder, SHINE_AT, function()
		scene.tint(STEEL, 1.1)
		GearScene.landStep(scene, REFLECT)
		scene.word(GearScene.around(hero, 0, 1.2))
	end)
	PetScene.popOn(holder, "Star", pieces.star, function()
		return GearScene.around(hero, 0.16, 0.42)
	end, SHINE_AT, { from = 0.2, to = 1, time = 0.45, zIndex = 8 })
	for _, side in { 1, -1 } do
		GearScene.hold(
			holder,
			"Arcs",
			pieces.arcs,
			function()
				return GearScene.around(hero, side * 0.62, 0.02)
			end,
			SHINE_AT + 0.04,
			0.7,
			{
				from = 0.5,
				fade = 0.4,
				rotation = if side == 1 then 0 else 180,
				zIndex = 7,
			}
		)
	end
	PetScene.popOn(holder, "Glint", pieces.star, chest, SHINE_AT + 0.3, {
		from = 0.1,
		to = 0.4,
		time = 0.35,
		rotation = 40,
		zIndex = 8,
	})
end

return StoneSteelAnything
