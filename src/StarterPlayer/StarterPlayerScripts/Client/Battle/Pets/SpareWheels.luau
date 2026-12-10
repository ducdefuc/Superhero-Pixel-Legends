--!strict
-- Toofs's Spare Wheels (designed by Codex, docs/PET_CONCEPTS.md): Toofs leans into his lit-wheel
-- pose and a cyan hub flashes inside his wheel; spare wheels roll off his axle along the ground to
-- each living hero's feet, tip up and lock into a segmented blue disk as the hero's shield goes up.
-- A small disk stays at the hero's front hip while the shield holds (shieldMarker). Toofs brakes on
-- a puff of dust. Pieces: hubFlash, wheelA, wheelB, wheelC, shieldDisk, brakeDust.

local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local POSE_TIME = 1.35
-- His wheel on his action pose (widths across from his middle, heights up from his feet).
local WHEEL = Vector2.new(-0.24, 0.2)
local HUB_AT = 0.08
-- The wheels set off, and reach the heroes nearest first.
local ROLL_AT = 0.35
local FIRST_LOCK = 0.6
local LAST_LOCK = 0.85
-- How long a wheel takes to tip up into the disk, and how long the disk shows on the hero.
local TIP_TIME = 0.12
local DISK_TIME = 0.55
-- Where the disk locks on a hero (its middle).
local DISK = Vector2.new(0.05, 0.5)
local BRAKE_AT = 1.3

local SpareWheels = {}

SpareWheels.shieldMarker = { piece = "shieldDisk", height = 0.22 }

function SpareWheels.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SpareWheels", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "SpareWheelsGround", 2.2)
	scene.act(POSE_TIME)

	-- The hub lights up inside his wheel.
	FighterScene.pop(
		holder,
		"HubFlash",
		pieces.hubFlash,
		scene.onPet(WHEEL),
		HUB_AT,
		{ from = 0.4, to = 1.2, time = 0.4, zIndex = 4 }
	)

	local step = PetScene.firstStep(scene)
	if step then
		local locks = PetScene.byDistance(step.contacts, scene.pet.feet, FIRST_LOCK, LAST_LOCK)
		local wheels = { pieces.wheelA, pieces.wheelB, pieces.wheelC }
		local start = UDim2.fromScale(scene.onPet(WHEEL).X.Scale, scene.pet.feet.Y.Scale)
		for index, contact in step.contacts do
			local lockAt = locks[index]
			local wheel = wheels[(index - 1) % #wheels + 1]
			if wheel then
				FighterScene.after(ground, ROLL_AT, function()
					-- It rolls on its rim from his axle to the hero's feet (wherever they are by
					-- then), turning as far as it has gone, and slows as it gets there.
					local label = FighterScene.image("Wheel", wheel, 2, ground)
					label.AnchorPoint = Vector2.new(0.5, 1)
					label.Position = start
					local rollTime = lockAt - ROLL_AT - TIP_TIME
					local circumference = wheel.size.Y.Scale * math.pi / BattleLayout.ASPECT
					PetScene.every(label, rollTime, function(t: number)
						local share = 1 - (1 - t / rollTime) ^ 2
						local at = FighterScene.lerp(start, contact.spot.feet, share)
						label.Position = at
						label.Rotation = (at.X.Scale - start.X.Scale) / circumference * 360
					end)
					-- Then it tips up and folds into the disk.
					FighterScene.tweenLater(rollTime, label, TIP_TIME, {
						Size = UDim2.fromScale(wheel.size.X.Scale * 0.2, wheel.size.Y.Scale * 1.1),
						ImageTransparency = 0.6,
					})
					task.delay(rollTime + TIP_TIME, label.Destroy, label)
				end)
			end
			-- The disk locks on the hero: its segments snap from wide and turned into place.
			local disk = pieces.shieldDisk
			if disk then
				FighterScene.after(holder, lockAt, function()
					local label = FighterScene.image("ShieldDisk", disk, 4, holder)
					label.Position = FighterScene.on(contact.spot, DISK)
					label.Rotation = 45
					FighterScene.grow(label, 1.5, 1, TIP_TIME, Enum.EasingStyle.Back)
					FighterScene.tween(label, TIP_TIME, { Rotation = 0 }, Enum.EasingStyle.Back)
					FighterScene.fade(label, DISK_TIME * 0.5, DISK_TIME * 0.5)
					PetScene.every(label, DISK_TIME, function()
						label.Position = FighterScene.on(contact.spot, DISK)
					end)
					task.delay(DISK_TIME, label.Destroy, label)
				end)
			end
			task.delay(lockAt, function()
				contact.land()
				if index == 1 then
					scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.3)))
				end
			end)
		end
	end

	-- He brakes.
	FighterScene.pop(
		ground,
		"BrakeDust",
		pieces.brakeDust,
		scene.pet.feet,
		BRAKE_AT,
		{ from = 0.5, to = 1.1, time = 0.5, anchor = Vector2.new(0.3, 1) }
	)
end

return SpareWheels
