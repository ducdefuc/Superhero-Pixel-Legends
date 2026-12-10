--!strict
-- Ground's Feedback Bark (designed by Codex, docs/PET_CONCEPTS.md): Ground splays its spider legs
-- and lowers its ears into its action pose while a blue waveform jitters at its muzzle; then a
-- cyan sound front leaves it, grows, clears the heroes overhead and dips through the enemies, front
-- to back. Each enemy it passes takes its hit and stun, with a cyan oval flattening under it; a
-- small waveform floats over the enemy while the stun lasts (stunMarker). Its ears spring back up
-- as it ends. Pieces: muzzleWave, soundFront, stunWave, impactOval.

local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local ASPECT = BattleLayout.ASPECT
local POSE_TIME = 1.35
-- The muzzle waveform jitters this long, moving up to JITTER hero heights each way.
local MUZZLE_TIME = 0.4
local JITTER = 0.025
local JITTER_STEP = 0.04
-- The sound front: it leaves the muzzle, tops out over the heroes' heads (OVERHEAD hero heights
-- over the back row's feet) at CREST_AT, reaches the nearest enemy at FIRST_CONTACT and the farthest
-- at LAST_CONTACT, and fades out by FADE_AT.
local FRONT_AT = 0.33
local CREST_AT = 0.46
local FIRST_CONTACT = 0.6
local LAST_CONTACT = 1.05
local FADE_AT = 1.2
local OVERHEAD = 1.25
-- Where on an enemy the front passes through (its middle), and how fast it carries on past the
-- last one (hero heights a second).
local THROUGH = Vector2.new(0, 0.5)
local DRIFT = 2

local FeedbackBark = {}

FeedbackBark.stunMarker = "stunWave"

function FeedbackBark.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "FeedbackBark", 2)
	local ground = FighterScene.holder(scene.groundLayer, "FeedbackBarkGround", 2)
	local hero = PetScene.HERO_HEIGHT
	scene.act(POSE_TIME)
	local muzzle = scene.front

	-- The waveform jitters at its muzzle.
	local wave = pieces.muzzleWave
	if wave then
		local label = FighterScene.image("MuzzleWave", wave, 4, holder)
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = muzzle
		local nextJitter = 0
		PetScene.every(holder, MUZZLE_TIME, function(t: number)
			if t >= MUZZLE_TIME then
				label:Destroy()
				return
			end
			if t >= nextJitter then
				nextJitter = t + JITTER_STEP
				label.Position = muzzle + UDim2.fromScale(0, (math.random() * 2 - 1) * JITTER * hero)
				label.Size = UDim2.fromScale(wave.size.X.Scale, wave.size.Y.Scale * (0.7 + math.random() * 0.6))
			end
		end)
	end

	local step = PetScene.firstStep(scene)
	if step == nil or #step.contacts == 0 then
		return
	end
	local contacts = step.contacts
	local times = PetScene.byDistance(contacts, scene.pet.feet, FIRST_CONTACT, LAST_CONTACT)
	-- The nearest and farthest enemies set the front's path.
	local near, far = contacts[1].spot, contacts[1].spot
	local nearTime, farTime = math.huge, -math.huge
	for index, contact in contacts do
		if times[index] < nearTime then
			nearTime = times[index]
			near = contact.spot
		end
		if times[index] > farTime then
			farTime = times[index]
			far = contact.spot
		end
	end

	-- Where the front is at time t, and how big (1 is its full size). It goes by where the enemies
	-- are at that moment, since they may walk while it travels.
	local function frontAt(t: number): (UDim2, number)
		local crest =
			UDim2.fromScale((muzzle.X.Scale + near.feet.X.Scale) / 2, BattleLayout.ROW_FEET_Y[2] - OVERHEAD * hero)
		local nearAt = FighterScene.on(near, THROUGH)
		local farAt = FighterScene.on(far, THROUGH)
		if t < CREST_AT then
			local share = (t - FRONT_AT) / (CREST_AT - FRONT_AT)
			return FighterScene.lerp(muzzle, crest, PetScene.smooth(share)), 0.3 + 0.5 * share
		elseif t < FIRST_CONTACT then
			local share = (t - CREST_AT) / (FIRST_CONTACT - CREST_AT)
			return FighterScene.lerp(crest, nearAt, PetScene.smooth(share)), 0.8 + 0.2 * share
		end
		local share = math.clamp((t - FIRST_CONTACT) / (LAST_CONTACT - FIRST_CONTACT), 0, 1)
		-- Past the last enemy it carries on a little as it fades.
		local past = math.max(t - LAST_CONTACT, 0) * DRIFT * hero / ASPECT
		return FighterScene.lerp(nearAt, farAt, share) + UDim2.fromScale(past, 0), 1
	end
	local front = pieces.soundFront
	if front then
		FighterScene.after(holder, FRONT_AT, function()
			local label = FighterScene.image("SoundFront", front, 5, holder)
			local size = front.size
			PetScene.every(holder, FADE_AT - FRONT_AT, function(elapsed: number)
				local t = elapsed + FRONT_AT
				local at, scale = frontAt(t)
				label.Position = at
				label.Size = UDim2.fromScale(size.X.Scale * scale, size.Y.Scale * scale)
				label.ImageTransparency = PetScene.smooth((t - LAST_CONTACT) / (FADE_AT - LAST_CONTACT))
				if t >= FADE_AT then
					label:Destroy()
				end
			end)
		end)
	end

	for index, contact in contacts do
		local at = times[index]
		task.delay(at, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.35)))
			end
		end)
		-- The oval flattens under it: wide and squashed, then gone.
		local oval = pieces.impactOval
		if oval then
			FighterScene.after(ground, at, function()
				local label = FighterScene.image("ImpactOval", oval, 1, ground)
				label.Position = contact.spot.feet
				label.Size = UDim2.fromScale(oval.size.X.Scale * 0.5, oval.size.Y.Scale * 0.8)
				FighterScene.tween(
					label,
					0.18,
					{ Size = UDim2.fromScale(oval.size.X.Scale * 1.1, oval.size.Y.Scale * 0.55) }
				)
				FighterScene.fade(label, 0.25, 0.2)
				task.delay(0.45, label.Destroy, label)
			end)
		end
	end
end

return FeedbackBark
