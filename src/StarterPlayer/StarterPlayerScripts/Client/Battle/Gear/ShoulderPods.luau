--!strict
-- Mallard Plate: Shoulder Pods (GEAR_PLAN.md, "The Mythic abilities"; Dunphy the Duck's gear, built by Claude
-- 2026-12-30). The plate shows over the wearer and its light goes to every hero (Guard). Its two pods send four
-- rockets up out of the screen, and they come down one after the other, each on its enemy. Pieces: the plate's
-- own picture; Dunphy's rocket, impact and smoke; Invisible Hero's dome.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

local GUARD = 1
-- The effects that are rockets, and where on the wearer each leaves from (its widths and heights).
local ROCKETS = { 2, 3, 4, 5 }
local PODS = { Vector2.new(-0.32, 0.98), Vector2.new(0.32, 0.98), Vector2.new(-0.22, 1.02), Vector2.new(0.42, 1.02) }
-- They leave from LAUNCH, a GAP apart, and come down from DOWN, a BEAT apart, each falling for FALL.
local LAUNCH, GAP, CLIMB = 0.22, 0.09, 0.34
local DOWN, BEAT, FALL = 0.8, 0.15, 0.24

local ShoulderPods = {
	borrow = {
		rocket = { enemy = "DunphyBoss", piece = "rocket", scale = 0.7 },
		impact = { enemy = "DunphyBoss", piece = "impact", scale = 0.8 },
		smoke = { enemy = "DunphyBoss", piece = "smoke", scale = 0.32 },
		dome = { hero = "InvisibleHero", piece = "dome", scale = 0.21 },
	},
	word = "KABLAM!",
	color = Color3.fromRGB(255, 196, 60),
}

function ShoulderPods.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ShoulderPods", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "ShoulderPodsGround", 2.4)

	scene.attackPose(0.4)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(scene.hero, 0, 0.12)
	end, 0.95, 0, 0.75, { from = 1.5, zIndex = 7 })
	for index, contact in GearScene.contacts(scene, GUARD) do
		local spot = contact.spot
		local delay = 0.1 + 0.05 * index
		GearScene.hold(holder, "Dome", pieces.dome, function()
			return spot.feet + UDim2.fromScale(0, 0.015)
		end, delay, 0.6, { from = 0.3, to = 1, fade = 0.3, zIndex = 6, anchor = Vector2.new(0.5, 1) })
		FighterScene.after(holder, delay, contact.land)
	end

	local worded = false
	for index, effect in ROCKETS do
		local contact = GearScene.contacts(scene, effect)[1]
		if contact == nil then
			continue
		end
		local spot = contact.spot
		FighterScene.after(holder, LAUNCH + GAP * (index - 1), function()
			local from = FighterScene.on(scene.hero, PODS[index])
			FighterScene.pop(holder, "Smoke", pieces.smoke, from, 0, { from = 0.4, to = 1.3, time = 0.5, zIndex = 5 })
			local piece = pieces.rocket
			if piece == nil then
				return
			end
			local rocket = FighterScene.image("Up", piece, 8, holder)
			rocket.Position = from
			rocket.Rotation = -84
			FighterScene.tween(
				rocket,
				CLIMB,
				{ Position = UDim2.fromScale(from.X.Scale + 0.035, -0.2) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FighterScene.after(holder, CLIMB, function()
				rocket:Destroy()
			end)
		end)
		FighterScene.after(holder, DOWN + BEAT * (index - 1), function()
			local function goal(): UDim2
				return FighterScene.on(spot, Vector2.new(0, 0.5))
			end
			local from = UDim2.fromScale(goal().X.Scale - 0.1, -0.2)
			local piece = pieces.rocket
			if piece then
				local rocket = FighterScene.image("Down", piece, 8, holder)
				PetScene.every(rocket, FALL, function(t: number)
					rocket.Position = FighterScene.lerp(from, goal(), t / FALL)
					rocket.Rotation = FighterScene.angle(holder, from, goal())
				end)
				FighterScene.after(holder, FALL, function()
					rocket:Destroy()
				end)
			end
			FighterScene.after(holder, FALL, function()
				contact.land()
				if not worded then
					worded = true
					scene.word(goal() - UDim2.fromScale(0, 0.3))
				end
				PetScene.popOn(holder, "Impact", pieces.impact, goal, 0, {
					from = 0.3,
					to = 1.05,
					time = 0.36,
					rotation = 40 * index,
					zIndex = 9,
				})
				FighterScene.pop(ground, "Puff", pieces.smoke, spot.feet, 0.05, { from = 0.5, to = 2, time = 0.7 })
			end)
		end)
	end
end

return ShoulderPods
