--!strict
-- Decoy Duck: It's a Trap (GEAR_PLAN.md, "The Mythic abilities"; Dunphy the Duck's gear, built by Claude
-- 2026-12-30). The wearer goes see-through (nobody can target it) and the wind-up duck waddles from its feet into
-- the middle of the line, its red light blinking faster and faster, until it goes off (the hit). Pieces: the
-- duck's own picture; Dunphy's boom, impact and smoke; the crosshair's red as its light.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It's there at ARRIVE, sits still for a beat, and goes off at BOOM_AT.
local ARRIVE = 0.72
local BOOM_AT = 1.05
local HIDE, STRIKE = 1, 2
local HIDDEN = 2
local DUCK = 0.85
-- Where its light is on the picture (a share of it, from its middle).
local LAMP = Vector2.new(-0.31, -0.32)
local RED = Color3.fromRGB(255, 60, 48)

local ItsATrap = {
	borrow = {
		boom = { enemy = "DunphyBoss", piece = "boom", scale = 0.62 },
		impact = { enemy = "DunphyBoss", piece = "impact", scale = 0.7 },
		smoke = { enemy = "DunphyBoss", piece = "smoke", scale = 0.7 },
		feather = { hero = "ArkangelHero", piece = "feather", scale = 1.3 },
	},
	word = "QUACK-BOOM!",
	color = Color3.fromRGB(255, 170, 50),
}

function ItsATrap.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ItsATrap", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "ItsATrapGround", 2.6)
	local contacts = GearScene.contacts(scene, STRIKE)
	local foot = GearScene.footOf(scene, contacts)
	local start = scene.hero.feet + UDim2.fromScale(0.02, 0)

	scene.fade(0.7, HIDDEN)
	GearScene.landStep(scene, HIDE)
	local duck = GearScene.prop(holder, scene, DUCK, 8)
	if duck then
		duck.AnchorPoint = Vector2.new(0.5, 1)
		local lamp = Instance.new("Frame")
		lamp.Name = "Lamp"
		lamp.AnchorPoint = Vector2.new(0.5, 0.5)
		lamp.Position = UDim2.fromScale(0.5 + LAMP.X, 0.5 + LAMP.Y)
		lamp.Size = UDim2.fromScale(0.34, 0.34)
		lamp.BackgroundColor3 = RED
		lamp.BackgroundTransparency = 1
		lamp.BorderSizePixel = 0
		lamp.ZIndex = 9
		lamp.Parent = duck
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = lamp
		local blinks = 0
		PetScene.every(duck, BOOM_AT, function(t: number)
			local share = math.min(1, t / ARRIVE)
			-- It waddles: from one foot to the other, with a little hop on each.
			local step = share * 5 * math.pi
			local hop = if t < ARRIVE then math.abs(math.sin(step)) * 0.02 else 0
			duck.Position = FighterScene.lerp(start, foot, share) - UDim2.fromScale(0, hop)
			duck.Rotation = if t < ARRIVE then 9 * math.sin(step) else 0
			-- Faster and faster.
			blinks = 14 * (t / BOOM_AT) ^ 2.2
			lamp.BackgroundTransparency = if blinks % 1 < 0.5 then 0.35 else 1
		end)
		FighterScene.after(holder, BOOM_AT - 0.14, function()
			FighterScene.grow(duck, 1, 1.35, 0.14, Enum.EasingStyle.Quad)
		end)
		FighterScene.after(holder, BOOM_AT, function()
			duck:Destroy()
		end)
	end

	FighterScene.after(holder, BOOM_AT, function()
		scene.word(foot - UDim2.fromScale(0, 0.44))
		FighterScene.pop(holder, "Boom", pieces.boom, foot + UDim2.fromScale(0, 0.03), 0, {
			from = 0.25,
			to = 1.1,
			time = 0.6,
			zIndex = 9,
			anchor = Vector2.new(0.5, 1),
		})
		FighterScene.pop(ground, "Smoke", pieces.smoke, foot, 0.12, { from = 0.5, to = 1.5, time = 0.9, zIndex = 3 })
		-- All that's left of it.
		for index = 1, 7 do
			local out = (index - 4) * 0.045
			FighterScene.arc(
				holder,
				"Feather",
				pieces.feather,
				foot - UDim2.fromScale(0, 0.1),
				foot + UDim2.fromScale(out, 0.01),
				0.2 + 0.05 * (index % 3),
				0.95,
				0.02 * index,
				110 * (index - 4)
			)
		end
		for index, contact in contacts do
			local spot = contact.spot
			contact.land()
			PetScene.popOn(holder, "Hit", pieces.impact, function()
				return FighterScene.on(spot, Vector2.new(0, 0.55))
			end, 0.03 * index, { from = 0.3, to = 1, time = 0.3, rotation = 35 * index, zIndex = 10 })
		end
	end)
end

return ItsATrap
