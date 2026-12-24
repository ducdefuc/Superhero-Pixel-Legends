--!strict
-- Spear of the Eternal Dawn: Daybreak (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 2
-- 2026-12-24). The sun rises behind the heroes in a gold half-disc and the field warms. The spear
-- turns level in the wearer's hands and crosses the enemy line as the first ray, a beam of light
-- drawn out behind it; gold swirls off each enemy it passes (FWAAASH!, the hits). Then the light
-- reaches the team, nearest first: a halo closes on each hero and sparkles rise (the heal). Pieces:
-- the spear's own picture; Death Monger's sun, drawn for this (tools/gear/draw_pieces.py), and his
-- gold burst; Senti-Robot's beam; Star Hero's ascended halo; Empathy Alien's sparkle.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The sun is up at RISEN_AT; the spear flies from THROW_AT to PAST_AT; the light reaches the heroes
-- from WARM_FIRST to WARM_LAST; the sun sets from SET_AT.
local RISEN_AT = 0.42
local THROW_AT = 0.4
local PAST_AT = 0.72
local WARM_FIRST = 0.82
local WARM_LAST = 1.06
local SET_AT = 1.3
local SET_TIME = 0.35
local RAY = 1
local HEAL = 2
-- The spear in the wearer's hands, in its widths across and heights up; its picture points up right.
local HANDS = Vector2.new(0.35, 0.62)
local SPEAR_HEIGHT = 0.75
local SPEAR_TURN = 45
local OVERSHOOT = 0.12
-- The horizon the sun stands on, this far above the ground's far edge (canvas heights).
local HORIZON = 0.02
-- How far the sparkles rise, in the hero's heights.
local SPARKLE_RISE = 0.5

local Daybreak = {
	borrow = {
		sun = { enemy = "DeathMongerBoss", piece = "dawn", scale = 1.7 },
		burst = { enemy = "DeathMongerBoss", piece = "burst", scale = 0.62 },
		beam = { hero = "SentiRobot", piece = "beam" },
		halo = { hero = "StarHero_A", piece = "halo", scale = 0.62 },
		sparkle = { hero = "EmpathyAlien", piece = "sparkle", scale = 0.5 },
	},
	word = "FWAAASH!",
	color = Color3.fromRGB(255, 208, 84),
}

function Daybreak.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Daybreak", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "DaybreakGround", 2.2)
	local hero = scene.hero
	local function hands(): UDim2
		return FighterScene.on(hero, HANDS)
	end

	-- The sun rises behind the team, out of the horizon, and the field warms.
	local warm = FighterScene.shade(ground, Color3.fromRGB(255, 186, 88))
	FighterScene.tween(warm, RISEN_AT, { BackgroundTransparency = 0.66 })
	FighterScene.tweenLater(SET_AT, warm, SET_TIME, { BackgroundTransparency = 1 })
	local sun = pieces.sun
	if sun then
		-- A box that ends at the horizon: the sun slides up into it from below.
		local sky = Instance.new("Frame")
		sky.Name = "Sky"
		sky.AnchorPoint = Vector2.new(0.5, 1)
		sky.BackgroundTransparency = 1
		sky.ClipsDescendants = true
		sky.Position = GearScene.teamGround() - UDim2.fromScale(0, HORIZON)
		sky.Size = sun.size
		sky.ZIndex = 2
		sky.Parent = ground
		local disc = FighterScene.image("Sun", sun, 1, sky)
		disc.Size = UDim2.fromScale(1, 1)
		disc.Position = UDim2.fromScale(0.5, 1.5)
		FighterScene.tween(disc, RISEN_AT, { Position = UDim2.fromScale(0.5, 0.5) })
		FighterScene.tweenLater(
			SET_AT,
			disc,
			SET_TIME,
			{ Position = UDim2.fromScale(0.5, 1.5) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end

	-- The spear turns level, then crosses the line with a ray of light behind it.
	local contacts = GearScene.contacts(scene, RAY)
	local from = hands()
	local to = GearScene.pastLine(scene, contacts, 0.55, OVERSHOOT)
	GearScene.popIcon(holder, scene, hands, SPEAR_HEIGHT, 0.08, THROW_AT - 0.08, {
		from = 0.4,
		rotation = SPEAR_TURN,
		zIndex = 7,
	})
	local flight = PAST_AT - THROW_AT
	FighterScene.after(holder, THROW_AT, function()
		scene.attackPose(0.3)
		local icon = GearScene.iconOf(scene.gearId, SPEAR_HEIGHT * GearScene.HERO_HEIGHT)
		local spear = if icon then GearScene.iconLabel("Spear", icon, 8, holder) else nil
		local beam = pieces.beam
		local ray = if beam then FighterScene.image("Ray", beam, 6, holder) else nil
		local angle = FighterScene.angle(holder, from, to)
		if spear then
			spear.Rotation = SPEAR_TURN + angle
			FighterScene.tweenLater(flight, spear, 0.1, { ImageTransparency = 1 })
			task.delay(flight + 0.1, spear.Destroy, spear)
		end
		if ray and beam then
			ray.Rotation = angle
			FighterScene.tweenLater(flight * 0.9, ray, 0.28, {
				ImageTransparency = 1,
				Size = UDim2.fromScale(FighterScene.length(holder, from, to), beam.size.Y.Scale * 0.2),
			})
			task.delay(flight * 0.9 + 0.28, ray.Destroy, ray)
		end
		PetScene.every(holder, flight, function(t: number)
			local tip = FighterScene.lerp(from, to, t / flight)
			if spear and spear.Parent then
				spear.Position = tip
			end
			if ray and beam and ray.Parent and t < flight * 0.9 then
				ray.Position = FighterScene.lerp(from, tip, 0.5)
				ray.Size = UDim2.fromScale(FighterScene.length(holder, from, tip), beam.size.Y.Scale * 1.15)
			end
		end)
	end)
	for index, at in GearScene.passTimes(contacts, from, to, THROW_AT, flight) do
		local contact = contacts[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Burst", pieces.burst, function()
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end, at, { from = 0.4, to = 1.1, time = 0.4, rotation = index * 40, zIndex = 9 })
		task.delay(at, contact.land)
	end
	FighterScene.after(holder, THROW_AT + flight * 0.7, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.2))
	end)

	-- The light washes over the team.
	local heals = GearScene.contacts(scene, HEAL)
	for index, at in PetScene.byDistance(heals, hero.feet, WARM_FIRST, WARM_LAST) do
		local contact = heals[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Halo", pieces.halo, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, at, { from = 1.5, to = 1, time = 0.5, zIndex = 6 })
		for side = -1, 1, 2 do
			local born = os.clock() + at
			PetScene.popOn(holder, "Sparkle", pieces.sparkle, function()
				local risen = math.clamp((os.clock() - born) / 0.6, 0, 1) * SPARKLE_RISE
				return FighterScene.on(spot, Vector2.new(side * 0.32, 0.35 + risen + side * 0.08))
			end, at, { from = 0.4, to = 1, time = 0.6, zIndex = 7 })
		end
		task.delay(at, contact.land)
	end
end

return Daybreak
