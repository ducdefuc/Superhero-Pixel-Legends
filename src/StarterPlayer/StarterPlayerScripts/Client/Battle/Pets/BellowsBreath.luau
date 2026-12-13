--!strict
-- Locked's Bellows Breath (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P2 2026-12-13): the
-- little dragon inhales, then flaps up and forward with its mouth open. A narrow orange streak
-- coughs out across the enemies in reach for the first breath, an orange oval under each one it
-- scores; it recoils, then a broad flame leaves its jaws for the heavier second breath, bursting on
-- each enemy as they catch fire (Burn, the game's marker shows it). It glides home with a violet
-- crescent off its wings. Pieces: streak, flame, oval, crescent, burst, spark.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step
type Piece = FighterScene.Piece

local INHALE_TIME = 0.32
-- It flaps FORWARD canvas widths ahead, HOVER hero heights up, and back from HOME_FROM.
local FORWARD = 0.035
local HOVER = 0.22
local HOME_FROM = 1.22
local HOME_AT = 1.55
-- The breaths: when each leaves its mouth and how long it takes to cross the enemies.
local FIRST_AT = 0.45
local FIRST_CROSS = 0.3
local RECOIL_AT = 0.8
local SECOND_AT = 0.88
local SECOND_CROSS = 0.3
-- Its mouth, its widths across and heights up.
local MOUTH = Vector2.new(0.42, 0.62)

local BellowsBreath = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

-- A breath: `piece` stretched from its mouth out to the farthest enemy and back to nothing.
local function breathe(scene: Scene, holder: Instance, piece: Piece?, step: Step?, at: number, cross: number)
	if piece == nil or step == nil or #step.contacts == 0 then
		return
	end
	FighterScene.after(holder, at, function()
		local label = FighterScene.image("Breath", piece, 5, holder)
		label.AnchorPoint = Vector2.new(0, 0.5)
		local height = piece.size.Y.Scale
		PetScene.every(label, cross + 0.25, function(t: number)
			local mouth = scene.onPet(MOUTH)
			local far = mouth.X.Scale + piece.size.X.Scale * 0.5
			for _, contact in step.contacts do
				far = math.max(far, contact.spot.feet.X.Scale + contact.spot.width * 0.4)
			end
			local share = PetScene.smooth(t / cross)
			label.Position = mouth
			label.Size = UDim2.fromScale((far - mouth.X.Scale) * math.max(share, 0.05), height * (0.7 + 0.3 * share))
			label.ImageTransparency = math.clamp((t - cross) / 0.25, 0, 1)
		end)
		task.delay(cross + 0.25, label.Destroy, label)
	end)
end

-- What a breath scores, as it crosses the enemies: an oval under each, a spark (or for the heavy
-- breath a flame burst) on it, and its hit.
local function score(
	scene: Scene,
	holder: Instance,
	ground: Instance,
	step: Step?,
	at: number,
	cross: number,
	heavy: boolean
)
	if step == nil then
		return
	end
	local pieces = scene.pieces
	local times = PetScene.byDistance(step.contacts, scene.home, at + cross * 0.4, at + cross)
	for index, contact in step.contacts do
		local spot = contact.spot
		PetScene.popOn(ground, "Oval", pieces.oval, function()
			return spot.feet
		end, times[index], { from = 0.4, to = 1.1, time = 0.45, zIndex = 1 })
		PetScene.popOn(
			holder,
			if heavy then "Burst" else "Spark",
			if heavy then pieces.burst else pieces.spark,
			function()
				return FighterScene.on(spot, Vector2.new(0, if heavy then 0.35 else 0.55))
			end,
			times[index],
			{
				from = 0.3,
				to = 1,
				time = if heavy then 0.5 else 0.3,
				anchor = if heavy then Vector2.new(0.5, 0.75) else nil,
				zIndex = 6,
			}
		)
		task.delay(times[index], function()
			contact.land()
			if heavy and index == 1 then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
			end
		end)
	end
end

function BellowsBreath.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BellowsBreath", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "BellowsBreathGround", 2.4)

	-- The inhale, the flap forward, the recoil and the glide home.
	scene.idlePose(1, INHALE_TIME)
	task.delay(INHALE_TIME, function()
		scene.act(HOME_FROM - INHALE_TIME)
		scene.moveTo(scene.home.X.Scale + FORWARD, 0.3)
		scene.hop(HOVER, HOME_FROM - INHALE_TIME)
	end)
	task.delay(RECOIL_AT, function()
		scene.idlePose(2, SECOND_AT - RECOIL_AT)
	end)
	task.delay(SECOND_AT, function()
		scene.act(HOME_FROM - SECOND_AT)
	end)
	task.delay(HOME_FROM, function()
		scene.idlePose(2, HOME_AT - HOME_FROM)
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
	end)
	PetScene.popOn(holder, "Crescent", pieces.crescent, function()
		return scene.onPet(Vector2.new(-0.15, 0.75))
	end, HOME_FROM + 0.05, { from = 0.5, to = 1, time = 0.4, zIndex = 4 })

	-- The two breaths, and what they score.
	local first = stepAt(scene, 1)
	local second = stepAt(scene, 2)
	breathe(scene, holder, pieces.streak, first, FIRST_AT, FIRST_CROSS)
	breathe(scene, holder, pieces.flame, second, SECOND_AT, SECOND_CROSS)
	score(scene, holder, ground, first, FIRST_AT, FIRST_CROSS, false)
	score(scene, holder, ground, second, SECOND_AT, SECOND_CROSS, true)
end

return BellowsBreath
