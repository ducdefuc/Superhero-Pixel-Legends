--!strict
-- Allyoth's Stormmouth (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P4 2026-12-13): the
-- storm cloud bunches up and opens its mouth. A low storm bank rolls out of its jaws across every
-- enemy on the screen, lightning cracking on each one as it passes over a violet ring (the hits, and
-- the Despair the game's marker shows). Then Allyoth itself surges onto the survivor with the least
-- HP left and gulps it in a violet swirl and a white-purple star, and drifts home. Pieces: storm,
-- bolt, ellipse, gulp, star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step

local BUNCH_TIME = 0.32
-- The storm bank leaves its jaws at ROLL_FROM and is over the farthest enemy at ROLL_AT, past it by
-- OVERSHOOT canvas widths.
local ROLL_FROM = 0.45
local ROLL_AT = 1.02
local OVERSHOOT = 0.03
-- The gulp: it surges from SURGE_FROM, bites at GULP_AT, and drifts home by HOME_AT.
local SURGE_FROM = 1.0
local GULP_AT = 1.13
local HOME_FROM = 1.3
local HOME_AT = 1.7
-- It stops this share of its width short of the enemy's middle.
local STOP_SHORT = 0.45
-- Its jaws, in its widths across and heights up.
local JAWS = Vector2.new(0.4, 0.5)

local Stormmouth = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

function Stormmouth.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Stormmouth", 2.3)
	local ground = FighterScene.holder(scene.groundLayer, "StormmouthGround", 2.3)
	scene.idlePose(2, BUNCH_TIME)
	task.delay(BUNCH_TIME, function()
		scene.act(HOME_FROM - BUNCH_TIME)
	end)

	-- The storm bank. Without a survivor to gulp, the word goes on the first enemy it reaches.
	local gulp = stepAt(scene, 2)
	local target = if gulp then gulp.contacts[1] else nil
	local sweep = stepAt(scene, 1)
	if sweep and #sweep.contacts > 0 then
		local jaws = scene.onPet(JAWS)
		local far = jaws.X.Scale
		for _, contact in sweep.contacts do
			far = math.max(far, contact.spot.feet.X.Scale)
		end
		far += OVERSHOOT
		local roll = ROLL_AT - ROLL_FROM
		local storm = pieces.storm
		if storm then
			FighterScene.after(holder, ROLL_FROM, function()
				local label = FighterScene.image("Storm", storm, 5, holder)
				label.AnchorPoint = Vector2.new(0, 0.5)
				label.ImageTransparency = 0.1
				local height = storm.size.Y.Scale
				PetScene.every(label, roll + 0.3, function(t: number)
					local share = PetScene.smooth(math.min(t / roll, 1))
					local from = scene.onPet(JAWS)
					label.Position = from
					label.Size = UDim2.fromScale((far - from.X.Scale) * math.max(share, 0.05), height)
					label.ImageTransparency = 0.1 + 0.9 * math.clamp((t - roll) / 0.3, 0, 1)
				end)
				task.delay(roll + 0.3, label.Destroy, label)
			end)
		end
		for index, contact in sweep.contacts do
			local spot = contact.spot
			local at = ROLL_FROM
				+ roll
					* math.clamp((spot.feet.X.Scale - spot.width * 0.3 - jaws.X.Scale) / (far - jaws.X.Scale), 0.05, 1)
			PetScene.popOn(holder, "Bolt", pieces.bolt, function()
				return FighterScene.on(spot, Vector2.new(0, 0.6))
			end, at, { from = 0.5, to = 1.1, time = 0.3, zIndex = 6 })
			PetScene.popOn(ground, "Ellipse", pieces.ellipse, function()
				return spot.feet
			end, at, { from = 0.4, to = 1.1, time = 0.55, zIndex = 1 })
			task.delay(at, function()
				contact.land()
				if index == 1 and target == nil then
					scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
				end
			end)
		end
	end

	-- The gulp on the weakest survivor.
	if target then
		local spot = target.spot
		task.delay(SURGE_FROM, function()
			local stop = spot.feet.X.Scale - spot.width * 0.3 - scene.pet.width * STOP_SHORT
			scene.moveTo(math.max(stop, scene.home.X.Scale), GULP_AT - SURGE_FROM)
		end)
		PetScene.popOn(holder, "Gulp", pieces.gulp, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, GULP_AT, { from = 0.3, to = 1.15, time = 0.45, zIndex = 6 })
		PetScene.popOn(holder, "Star", pieces.star, function()
			return FighterScene.on(spot, Vector2.new(-0.2, 0.6))
		end, GULP_AT + 0.02, { from = 0.3, to = 1.2, time = 0.35, zIndex = 7 })
		task.delay(GULP_AT, function()
			target.land()
			scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
		end)
	end

	-- It drifts home.
	task.delay(HOME_FROM, function()
		scene.idlePose(1, HOME_AT - HOME_FROM)
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
	end)
end

return Stormmouth
