--!strict
-- Lila's Heart Sync (designed by Codex, docs/PET_CONCEPTS.md): she lifts her tech arm into her
-- lit-palms pose and a cyan disk blinks twice at her wrist, like a heartbeat; three small hearts
-- hop from her palm to each living hero, and each arrival opens a cyan oval under the hero as its
-- heal and energy show. The last beat snaps the wrist disk shut. Pieces: wristDisk, heartPacket,
-- syncOval.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local POSE_TIME = 1.3
-- Her wrist on her action pose (widths across from her middle, heights up from her feet).
local WRIST = Vector2.new(0.32, 0.62)
-- The double blink: the disk's two beats (seconds from the start), then it stays lit until it snaps
-- shut, done by SHUT_AT.
local BEATS = { 0.04, 0.2 }
local BEAT_TIME = 0.1
local SHUT_AT = 1.25
local SHUT_TIME = 0.14
-- The hearts leave her palm and arrive, nearest hero first.
local HEARTS_AT = 0.33
local FIRST_ARRIVAL = 0.58
local LAST_ARRIVAL = 0.92
local HEART_ARC = 0.3
-- Where on a hero the hearts arrive.
local CHEST = Vector2.new(0, 0.6)

local HeartSync = {}

function HeartSync.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "HeartSync", 2)
	local ground = FighterScene.holder(scene.groundLayer, "HeartSyncGround", 2)
	local hero = PetScene.HERO_HEIGHT
	scene.act(POSE_TIME)
	local wrist = scene.onPet(WRIST)

	-- The wrist disk: two quick beats, lit while the hearts fly, then shut.
	local disk = pieces.wristDisk
	if disk then
		FighterScene.after(holder, BEATS[1], function()
			local label = FighterScene.image("WristDisk", disk, 4, holder)
			label.Position = wrist
			local scale = FighterScene.grow(label, 0.5, 1, BEAT_TIME / 2, Enum.EasingStyle.Back)
			for index, beat in BEATS do
				local at = beat - BEATS[1]
				-- Each beat swells it and brightens it, then lets it settle.
				FighterScene.tweenLater(at, scale, BEAT_TIME / 2, { Scale = 1.2 })
				FighterScene.tweenLater(
					at + BEAT_TIME / 2,
					scale,
					BEAT_TIME / 2,
					{ Scale = if index == 1 then 0.85 else 1 }
				)
			end
			local shut = SHUT_AT - SHUT_TIME - BEATS[1]
			FighterScene.tweenLater(
				shut,
				scale,
				SHUT_TIME,
				{ Scale = 0 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			task.delay(shut + SHUT_TIME, label.Destroy, label)
		end)
	end

	-- The hearts, one packet of three to each living hero.
	local step = PetScene.firstStep(scene)
	if step == nil then
		return
	end
	local arrivals = PetScene.byDistance(step.contacts, scene.pet.feet, FIRST_ARRIVAL, LAST_ARRIVAL)
	for index, contact in step.contacts do
		local arriveAt = arrivals[index]
		local function chest(): UDim2
			return FighterScene.on(contact.spot, CHEST)
		end
		PetScene.arc(
			holder,
			"Hearts",
			pieces.heartPacket,
			wrist,
			chest,
			HEART_ARC * hero,
			arriveAt - HEARTS_AT,
			HEARTS_AT,
			0
		)
		task.delay(arriveAt, function()
			contact.land()
			if index == 1 then
				scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.3)))
			end
		end)
		PetScene.popOn(ground, "SyncOval", pieces.syncOval, function(): UDim2
			return contact.spot.feet
		end, arriveAt, { from = 0.3, to = 1.1, time = 0.6 })
		-- The hearts burst on the hero as they arrive.
		PetScene.popOn(
			holder,
			"HeartsLand",
			pieces.heartPacket,
			chest,
			arriveAt,
			{ from = 1, to = 1.5, time = 0.3, zIndex = 4 }
		)
	end
end

return HeartSync
