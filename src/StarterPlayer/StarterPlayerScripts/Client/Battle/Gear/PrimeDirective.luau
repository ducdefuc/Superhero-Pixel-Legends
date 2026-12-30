--!strict
-- Final Directive: Prime Directive (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The field goes dark but for one enemy, lit from the floor. The great sword hangs over it,
-- point down, and falls (it lands early, since the Stun starts the moment the ability fires). It stands in
-- the cracked floor for a moment (the hit, the Stun, the Armor Break). Pieces: the sword's own picture;
-- Senti Robot's ascended grid and burst; Jugg Titan's crack and rocks.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The sword shows, falls from FALL_AT, and strikes at LAND_AT; it stands there until GONE_AT.
local FALL_AT = 0.24
local LAND_AT = 0.36
local GONE_AT = 0.95
local STRIKE = 1
local STUN, BREAK = 2, 3
-- How tall the sword is (hero heights), how far over the enemy's middle it hangs (canvas heights).
local SWORD_HEIGHT = 1.75
local HANGS = 0.42
local POINT_DOWN = 135

local PrimeDirective = {
	borrow = {
		light = { hero = "SentiRobot_A", piece = "grid", scale = 1.5 },
		burst = { hero = "SentiRobot_A", piece = "burst", scale = 1.1 },
		flash = { hero = "SentiRobot_A", piece = "flash", scale = 1.4 },
		crack = { hero = "JuggTitan", piece = "crack", scale = 1 },
		rock = { hero = "JuggTitan", piece = "rock", scale = 0.8 },
	},
	word = "TERMINATED!",
	color = Color3.fromRGB(255, 190, 70),
}

function PrimeDirective.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PrimeDirective", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "PrimeDirectiveGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local target = contacts[1]
	local function chest(): UDim2
		return if target
			then FighterScene.on(target.spot, Vector2.new(0, 0.5))
			else FighterScene.on(scene.hero, Vector2.new(2, 0.5))
	end
	local function feet(): UDim2
		return if target then target.spot.feet else FighterScene.on(scene.hero, Vector2.new(2, 0))
	end

	scene.attackPose(LAND_AT)
	GearScene.wash(ground, Color3.fromRGB(10, 6, 16), 0.3, 0, GONE_AT + 0.2)
	-- The light on the floor under the one that's meant: the grid, lying flat.
	local light = pieces.light
	if light then
		local label = FighterScene.image("Light", light, 3, ground)
		label.Size = UDim2.fromScale(light.size.X.Scale, light.size.Y.Scale * 0.32)
		FighterScene.grow(label, 0.3, 1, 0.18, Enum.EasingStyle.Back)
		PetScene.every(label, GONE_AT, function()
			label.Position = feet()
		end)
		FighterScene.fade(label, 0.25, GONE_AT - 0.25)
		FighterScene.after(ground, GONE_AT, function()
			label:Destroy()
		end)
	end

	local sword = GearScene.prop(holder, scene, SWORD_HEIGHT, 8)
	if sword then
		sword.Rotation = POINT_DOWN
		sword.ImageTransparency = 1
		FighterScene.tween(sword, 0.12, { ImageTransparency = 0 })
		PetScene.every(sword, GONE_AT, function(t: number)
			local fall = math.clamp((t - FALL_AT) / (LAND_AT - FALL_AT), 0, 1)
			-- A small lift before it falls, then faster and faster.
			local lift = 0.03 * math.sin(math.clamp(t / FALL_AT, 0, 1) * math.pi / 2)
			sword.Position = chest() - UDim2.fromScale(0, (HANGS + lift) * (1 - fall * fall) + 0.02)
		end)
		FighterScene.tweenLater(GONE_AT - 0.25, sword, 0.25, { ImageTransparency = 1 })
		FighterScene.after(holder, GONE_AT, function()
			sword:Destroy()
		end)
	end

	FighterScene.after(holder, LAND_AT, function()
		local at = feet()
		FighterScene.pop(ground, "Crack", pieces.crack, at + UDim2.fromScale(0, 0.01), 0, {
			from = 0.4,
			to = 1,
			time = 1,
			zIndex = 2,
		})
		for index = -2, 2 do
			if index ~= 0 then
				local to = at + UDim2.fromScale(0.035 * index, 0.01)
				FighterScene.arc(holder, "Rock", pieces.rock, at, to, 0.16, 0.45, 0, 200 * index)
			end
		end
		if target then
			GearScene.landWith(scene, target, { STUN, BREAK })
		end
		scene.word(chest() - UDim2.fromScale(0, 0.2))
	end)
	PetScene.popOn(holder, "Burst", pieces.burst, chest, LAND_AT, { from = 0.3, to = 1.1, time = 0.36, zIndex = 7 })
	PetScene.popOn(holder, "Flash", pieces.flash, chest, LAND_AT, { from = 0.4, to = 1.1, time = 0.2, zIndex = 9 })
end

return PrimeDirective
