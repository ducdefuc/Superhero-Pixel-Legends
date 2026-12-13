--!strict
-- Behemoth's Spiked Plating (Claude's look, the plan's "New" look, docs/PET_PLAN.md; built P3
-- 2026-12-13): the armored beast bunches its shell, then lunges, and plates peel off its back and fly
-- to the heroes. Each plate snaps shut in front of its hero with a click, a blue hex shell over it and
-- a ring underfoot (Guard, the game's marker shows it), and a gold chevron hangs over Behemoth while
-- they hold. Two seconds later (the skill's second step, shown on its own) the plates flip open into
-- spikes with a spray of shards (Reflect, the game's marker shows it). Pieces: plate, hex, oval,
-- glint, chevron, spikes, shards.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Piece = FighterScene.Piece
type Spot = FighterScene.Spot

local BUNCH_TIME = 0.3
-- It lunges FORWARD canvas widths ahead, and drifts home from HOME_FROM to HOME_AT.
local FORWARD = 0.03
local HOME_FROM = 1.0
local HOME_AT = 1.4
-- The plates leave its back at PEEL_AT and seat on the heroes from SEAT_FIRST to SEAT_LAST.
local PEEL_AT = 0.32
local SEAT_FIRST = 0.65
local SEAT_LAST = 0.95
-- How long a seated plate and its shell show (the Guard's 2 s, less the flight).
local SEAT_TIME = 1.35
-- The spikes flip open from FLIP_FIRST to FLIP_LAST, nearest hero first, and show for SPIKE_TIME.
local FLIP_FIRST = 0.05
local FLIP_LAST = 0.25
local SPIKE_TIME = 0.75
-- Where a plate seats on a hero: in front of its body, its widths across and heights up.
local SEAT = Vector2.new(0.35, 0.45)

local SpikedPlating = {}

-- A piece that turns from `from` degrees to its place and grows in, then fades, on `spot`.
local function flipIn(
	holder: Instance,
	name: string,
	piece: Piece?,
	spot: Spot,
	delay: number,
	from: number,
	time: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image(name, piece, 6, holder)
		label.Rotation = from
		FighterScene.grow(label, 0.5, 1, 0.15, Enum.EasingStyle.Back)
		FighterScene.tween(label, 0.15, { Rotation = 0 }, Enum.EasingStyle.Back)
		FighterScene.fade(label, 0.25, time - 0.25)
		PetScene.every(label, time, function()
			label.Position = FighterScene.on(spot, SEAT)
		end)
		task.delay(time, label.Destroy, label)
	end)
end

function SpikedPlating.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SpikedPlating", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "SpikedPlatingGround", 2.6)
	local hero = PetScene.HERO_HEIGHT

	-- It bunches its shell, lunges, and drifts home.
	scene.idlePose(2, BUNCH_TIME)
	task.delay(BUNCH_TIME, function()
		scene.act(HOME_FROM - BUNCH_TIME)
		scene.moveTo(scene.home.X.Scale + FORWARD, 0.25)
	end)
	task.delay(HOME_FROM, function()
		scene.idlePose(1, HOME_AT - HOME_FROM)
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
	end)
	-- The reserve chevron over it, until the plates open.
	PetScene.popOn(holder, "Chevron", pieces.chevron, function()
		return scene.onPet(Vector2.new(0.1, 1.1))
	end, SEAT_FIRST, { from = 0.4, to = 1, time = 2 - SEAT_FIRST + 0.2, zIndex = 5 })

	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	local times = PetScene.byDistance(step.contacts, scene.home, SEAT_FIRST, SEAT_LAST)
	for index, contact in step.contacts do
		local spot = contact.spot
		local at = times[index]
		-- The plate peels off its back and flies to the hero.
		PetScene.arc(holder, "Plate", pieces.plate, scene.onPet(Vector2.new(-0.1, 0.75)), function()
			return FighterScene.on(spot, SEAT)
		end, 0.35 * hero, at - PEEL_AT, PEEL_AT, -200)
		-- It snaps shut in front of the hero, under a hex shell.
		flipIn(holder, "Seated", pieces.plate, spot, at, -40, SEAT_TIME)
		local hex = pieces.hex
		if hex then
			FighterScene.after(holder, at, function()
				local label = FighterScene.image("Hex", hex, 4, holder)
				label.ImageTransparency = 0.45
				FighterScene.grow(label, 0.5, 1, 0.15, Enum.EasingStyle.Back)
				FighterScene.fade(label, 0.3, SEAT_TIME - 0.3)
				PetScene.every(label, SEAT_TIME, function()
					label.Position = FighterScene.on(spot, Vector2.new(0.05, 0.5))
				end)
				task.delay(SEAT_TIME, label.Destroy, label)
			end)
		end
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, at, { from = 0.4, to = 1.1, time = 0.5, zIndex = 1 })
		PetScene.popOn(holder, "Glint", pieces.glint, function()
			return FighterScene.on(spot, Vector2.new(0.4, 0.75))
		end, at + 0.02, { from = 0.3, to = 1.2, time = 0.3, zIndex = 7 })
		task.delay(at, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
			end
		end)
	end
end

-- The second step, two seconds later: the plates flip open into spikes.
function SpikedPlating.step(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SpikedPlatingSpikes", 1.5)
	local ground = FighterScene.holder(scene.groundLayer, "SpikedPlatingSpikesGround", 1.5)
	scene.act(0.45)
	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	local times = PetScene.byDistance(step.contacts, scene.home, FLIP_FIRST, FLIP_LAST)
	for index, contact in step.contacts do
		local spot = contact.spot
		local at = times[index]
		flipIn(holder, "Spikes", pieces.spikes, spot, at, 90, SPIKE_TIME)
		PetScene.popOn(holder, "Shards", pieces.shards, function()
			return FighterScene.on(spot, Vector2.new(0.6, 0.6))
		end, at + 0.04, { from = 0.4, to = 1.2, time = 0.35, zIndex = 7 })
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, at, { from = 0.4, to = 1, time = 0.4, zIndex = 1 })
		task.delay(at, contact.land)
	end
end

return SpikedPlating
