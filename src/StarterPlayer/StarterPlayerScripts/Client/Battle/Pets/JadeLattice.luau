--!strict
-- Fon Fong Fan's Jade Lattice (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P4 2026-12-13):
-- the dragon gathers a green orb at its jaws and lifts into its flying pose. A big green shot strikes
-- the enemy with the most HP, and a jade lattice cracks over it with a spark (the hit, and the armor
-- break the game's marker shows). From there green crescents split both ways through the line, a
-- burst and a pale oval on each enemy they reach (the second hit, and the Slow). It folds its wings
-- and settles. Pieces: orb, shot, lattice, spark, crescent, burst, oval.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step
type Piece = FighterScene.Piece
type Spot = FighterScene.Spot

local GATHER_TIME = 0.32
local SETTLE_AT = 1.6
-- The shot leaves its jaws at SHOT_FROM and strikes at STRIKE_AT.
local SHOT_FROM = 0.42
local STRIKE_AT = 0.75
-- The crescents split from the focus: they reach the enemies from SPLIT_FIRST to SPLIT_LAST, each
-- taking CRESCENT_TIME to get there.
local SPLIT_FIRST = 0.95
local SPLIT_LAST = 1.25
local CRESCENT_TIME = 0.15
-- Its jaws, in its widths across and heights up.
local JAWS = Vector2.new(0.42, 0.72)

local JadeLattice = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

-- Flies `piece` from where `from` says to where `to` says, from `delay` for `duration`, turned to
-- face the way it goes (the pieces point right).
local function fly(
	holder: Instance,
	name: string,
	piece: Piece?,
	from: () -> UDim2,
	to: () -> UDim2,
	delay: number,
	duration: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local start = from()
		local label = FighterScene.image(name, piece, 6, holder)
		label.Position = start
		label.Rotation = if to().X.Scale < start.X.Scale then 180 else 0
		PetScene.every(label, duration, function(t: number)
			label.Position = FighterScene.lerp(start, to(), PetScene.smooth(t / duration))
		end)
		FighterScene.tweenLater(duration * 0.7, label, duration * 0.3, { ImageTransparency = 1 })
		task.delay(duration, label.Destroy, label)
	end)
end

function JadeLattice.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "JadeLattice", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "JadeLatticeGround", 2.2)

	-- It gathers the orb, lifts into its flying pose, and settles.
	scene.idlePose(2, GATHER_TIME)
	PetScene.popOn(holder, "Orb", pieces.orb, function()
		return scene.onPet(JAWS)
	end, 0.04, { from = 0.3, to = 1.1, time = SHOT_FROM, zIndex = 6 })
	task.delay(GATHER_TIME, function()
		scene.act(SETTLE_AT - GATHER_TIME)
		scene.hop(0.22, SETTLE_AT - GATHER_TIME)
	end)

	-- The shot at the focus.
	local first = stepAt(scene, 1)
	local focus = if first then first.contacts[1] else nil
	local focusSpot: Spot? = if focus then focus.spot else nil
	if focus and focusSpot then
		local spot = focusSpot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(-0.1, 0.55))
		end
		fly(holder, "Shot", pieces.shot, function()
			return scene.onPet(JAWS)
		end, chest, SHOT_FROM, STRIKE_AT - SHOT_FROM)
		PetScene.popOn(holder, "Lattice", pieces.lattice, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, STRIKE_AT, { from = 0.3, to = 1, time = 0.6, zIndex = 5 })
		PetScene.popOn(
			holder,
			"Spark",
			pieces.spark,
			chest,
			STRIKE_AT,
			{ from = 0.3, to = 1.3, time = 0.3, zIndex = 7 }
		)
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, STRIKE_AT, { from = 0.4, to = 1.15, time = 0.5, zIndex = 1 })
		task.delay(STRIKE_AT, function()
			focus.land()
			scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
		end)
	end

	-- The crescents split from the focus through the line.
	local second = stepAt(scene, 2)
	if second == nil then
		return
	end
	local origin = if focusSpot then focusSpot.feet else scene.home
	local times = PetScene.byDistance(second.contacts, origin, SPLIT_FIRST, SPLIT_LAST)
	for index, contact in second.contacts do
		local spot = contact.spot
		local at = times[index]
		-- Each step has its own spots, so the focus is told apart by where it stands.
		if focusSpot and math.abs(spot.feet.X.Scale - focusSpot.feet.X.Scale) > 1e-3 then
			local from = focusSpot
			fly(holder, "Crescent", pieces.crescent, function()
				return FighterScene.on(from, Vector2.new(0, 0.5))
			end, function()
				return FighterScene.on(spot, Vector2.new(0, 0.5))
			end, at - CRESCENT_TIME, CRESCENT_TIME)
		end
		PetScene.popOn(ground, "Burst", pieces.burst, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.05, time = 0.45, anchor = Vector2.new(0.5, 0.85), zIndex = 2 })
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.45, zIndex = 1 })
		task.delay(at, contact.land)
	end
end

return JadeLattice
