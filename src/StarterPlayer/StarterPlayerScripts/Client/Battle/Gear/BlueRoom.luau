--!strict
-- Tesseract Fragment: Blue Room (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, G2
-- 2026-12-13). The fragment rises over the wearer with a glint and flies over the enemies, where a
-- blue cube unfolds big enough to hold them all. A lattice of blue light flickers on each enemy
-- inside, then the cube folds shut in a flash (VZZZ-KLAK!) and each enemy bursts in blue (the hit,
-- and the Slow). Pieces: the fragment's own picture; Red Skeleton's glint, cube, lattice, ring and
-- burst, from his old sheet (heroes.json keeps them as his `oldEffects` since his ultimate moved to
-- the redrawn sheet's gun beams, R1 2026-12-13).

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The fragment rises until FLY_AT and reaches the room at OPEN_AT; the cube unfolds until FULL_AT,
-- the lattices flicker from LATTICE_FIRST to LATTICE_LAST, and it shuts at SHUT_AT.
local FLY_AT = 0.3
local OPEN_AT = 0.58
local FULL_AT = 0.78
local LATTICE_FIRST = 0.6
local LATTICE_LAST = 0.82
local SHUT_AT = 1.08
local ROOM = 1
local SLOW = 2
-- Over the wearer's head, in its widths across and heights up.
local OVERHEAD = Vector2.new(0.15, 1.2)
-- How far the cube reaches past the outer enemies, and how see-through it is.
local MARGIN = 0.08
local CUBE_SHOW = 0.45

local BlueRoom = {
	borrow = {
		glint = { hero = "RedSkeleton", piece = "glint" },
		cube = { hero = "RedSkeleton", piece = "cube" },
		lattice = { hero = "RedSkeleton", piece = "lattice", scale = 0.55 },
		ring = { hero = "RedSkeleton", piece = "ring" },
		burst = { hero = "RedSkeleton", piece = "cubeBurst", scale = 0.55 },
	},
	word = "VZZZ-KLAK!",
	color = Color3.fromRGB(86, 176, 255),
}

function BlueRoom.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BlueRoom", 2.2)
	local hero = scene.hero
	local contacts = GearScene.contacts(scene, ROOM)
	local function overhead(): UDim2
		return FighterScene.on(hero, OVERHEAD)
	end
	-- The room's middle: over the enemies, or ahead of the wearer if there are none.
	local function room(): UDim2
		return GearScene.middleOf(scene, contacts)
	end

	-- The fragment rises with a glint, then flies over the enemies.
	scene.attackPose(0.3)
	GearScene.popIcon(holder, scene, overhead, 0.45, 0, FLY_AT + 0.05, { from = 0.3 })
	PetScene.popOn(holder, "Glint", pieces.glint, overhead, 0.12, { from = 0.4, to = 1.4, time = 0.3, zIndex = 8 })
	GearScene.throwIcon(holder, scene, 0.45, overhead, room, FLY_AT, OPEN_AT - FLY_AT, 360, 0.1)

	-- The cube unfolds over them all, flickers, and shuts.
	local cube = pieces.cube
	if cube then
		FighterScene.after(holder, OPEN_AT, function()
			local left, right = math.huge, -math.huge
			for _, contact in contacts do
				left = math.min(left, contact.spot.feet.X.Scale - contact.spot.width / 2)
				right = math.max(right, contact.spot.feet.X.Scale + contact.spot.width / 2)
			end
			local width = if #contacts > 0 then right - left + 2 * MARGIN else 0.2
			local label = FighterScene.image("Cube", cube, 4, holder)
			label.Position = room()
			label.ImageTransparency = CUBE_SHOW
			local size = math.clamp(width / cube.size.X.Scale, 1.5, 9)
			local scale = FighterScene.grow(label, 0.3, size, FULL_AT - OPEN_AT, Enum.EasingStyle.Back)
			PetScene.every(label, SHUT_AT - OPEN_AT + 0.12, function(t: number)
				label.Position = room()
				-- It flickers while it holds them.
				if t > FULL_AT - OPEN_AT and t < SHUT_AT - OPEN_AT then
					label.ImageTransparency = CUBE_SHOW + 0.15 * math.sin(t * 50)
				end
			end)
			FighterScene.tweenLater(
				SHUT_AT - OPEN_AT,
				scale,
				0.12,
				{ Scale = 0.1 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			task.delay(SHUT_AT - OPEN_AT + 0.12, label.Destroy, label)
		end)
	end

	-- A lattice flickers on each enemy inside, then each bursts as the cube shuts.
	local times = PetScene.byDistance(contacts, FighterScene.on(hero, Vector2.zero), LATTICE_FIRST, LATTICE_LAST)
	for index, contact in contacts do
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		PetScene.popOn(
			holder,
			"Lattice",
			pieces.lattice,
			chest,
			times[index],
			{ from = 0.4, to = 1, time = SHUT_AT - times[index] + 0.1, zIndex = 6 }
		)
		PetScene.popOn(holder, "Burst", pieces.burst, chest, SHUT_AT, { from = 0.4, to = 1.1, time = 0.4, zIndex = 7 })
		FighterScene.after(holder, SHUT_AT, function()
			contact.land()
			GearScene.landOn(scene, SLOW, contact.id)
		end)
	end
	PetScene.popOn(holder, "Ring", pieces.ring, room, SHUT_AT, { from = 0.5, to = 2.2, time = 0.45, zIndex = 8 })
	FighterScene.after(holder, SHUT_AT, function()
		scene.word(room() - UDim2.fromScale(0, 0.12))
	end)
end

return BlueRoom
