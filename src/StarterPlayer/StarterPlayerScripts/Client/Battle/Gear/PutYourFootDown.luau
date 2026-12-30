--!strict
-- Webbed War Boots: Put Your Foot Down (GEAR_PLAN.md, "The Mythic abilities"; Dunphy the Duck's gear, built by
-- Claude 2026-12-30). The boots drop out of the sky, ten times their size, and slap down on the whole line (the
-- hit and the Stun, early, since the Stun starts the moment the ability fires). The floor breaks and every
-- enemy hops. Pieces: the boots' own picture; Angry Hero's crater, Mole Guy's dust, Dunphy's star.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- They're down at LAND_AT, stay a moment, and lift off again at LIFT.
local LAND_AT = 0.32
local LIFT = 0.85
local GONE_AT = 1.15
local STRIKE, STUN = 1, 2
local BOOTS = 2.7
local HOP = 0.36

local PutYourFootDown = {
	borrow = {
		crater = { hero = "AngryHero", piece = "crater", scale = 1.4 },
		dust = { hero = "MoleGuyGagintoHero", piece = "dust", scale = 0.9 },
		star = { enemy = "DunphyBoss", piece = "impact", scale = 0.6 },
	},
	word = "SLAP!",
	color = Color3.fromRGB(255, 176, 50),
}

function PutYourFootDown.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PutYourFootDown", 2)
	local ground = FighterScene.holder(scene.groundLayer, "PutYourFootDownGround", 2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local foot = GearScene.footOf(scene, contacts)

	scene.attackPose(0.35)
	-- Their shadow grows on the floor first.
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.85
	shadow.BorderSizePixel = 0
	shadow.Position = foot
	shadow.Size = UDim2.fromScale(0.05, 0.012)
	shadow.Parent = ground
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = shadow
	FighterScene.tween(
		shadow,
		LAND_AT,
		{ Size = UDim2.fromScale(0.26, 0.05), BackgroundTransparency = 0.55 },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	FighterScene.tweenLater(LIFT, shadow, 0.25, { BackgroundTransparency = 1 })

	local boots = GearScene.prop(holder, scene, BOOTS, 9)
	if boots then
		boots.AnchorPoint = Vector2.new(0.5, 1)
		local whole = boots.Size
		PetScene.every(boots, GONE_AT, function(t: number)
			local up = if t < LAND_AT
				then 1.05 * (1 - (t / LAND_AT) ^ 2)
				elseif t > LIFT then 1.05 * ((t - LIFT) / (GONE_AT - LIFT)) ^ 2
				else 0
			-- They give as they land.
			local give = if t >= LAND_AT then math.max(0, 1 - (t - LAND_AT) / 0.16) else 0
			boots.Position = foot + UDim2.fromScale(0, 0.03 - up)
			boots.Size = UDim2.fromScale(whole.X.Scale * (1 + 0.16 * give), whole.Y.Scale * (1 - 0.26 * give))
		end)
		FighterScene.after(holder, GONE_AT, function()
			boots:Destroy()
		end)
	end

	FighterScene.after(holder, LAND_AT, function()
		scene.word(foot - UDim2.fromScale(0, 0.46))
		FighterScene.pop(ground, "Crater", pieces.crater, foot + UDim2.fromScale(0, 0.012), 0, {
			from = 0.5,
			to = 1,
			time = 1.3,
			zIndex = 3,
		})
		for side = -1, 1, 2 do
			FighterScene.pop(holder, "Dust", pieces.dust, foot + UDim2.fromScale(0.13 * side, 0.02), 0, {
				from = 0.3,
				to = 1.1,
				time = 0.55,
				zIndex = 10,
				anchor = Vector2.new(0.5, 1),
			})
		end
		for index, contact in contacts do
			local spot = contact.spot
			GearScene.landWith(scene, contact, { STUN })
			PetScene.popOn(holder, "Star", pieces.star, function()
				return FighterScene.on(spot, Vector2.new(0, 0.6))
			end, 0, { from = 0.3, to = 1, time = 0.26, rotation = 30 * index, zIndex = 11 })
			FighterScene.carry(holder, spot, HOP, function(t: number)
				return UDim2.fromScale(0, -0.09 * 4 * t * (1 - t)), 0
			end)
		end
	end)
end

return PutYourFootDown
