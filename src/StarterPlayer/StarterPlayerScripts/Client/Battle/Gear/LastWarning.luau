--!strict
-- Axe of the Red General: Last Warning (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The axe hangs in the air over the line and comes down three times, counted out loud, and
-- bigger each time: a ring of dust (ONE!), a ring of sparks and rock (TWO!), and a wall of orange fire
-- (THREE!), a hit each. Pieces: the axe's own picture; Red Angry Hero's ring, star and rocks, and his
-- ascended dust, mountain and triple blast.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When the axe strikes each time, how tall it is then (hero heights), and how long a fall takes.
local FALLS = {
	{ at = 0.3, height = 1.1, count = "ONE!" },
	{ at = 0.68, height = 1.45, count = "TWO!" },
	{ at = 1.12, height = 1.95, count = "" },
}
local FALL = 0.12
-- How far over the line it hangs (canvas heights), and how it's turned up there and as it strikes.
local HANGS = 0.4
local RAISED, DOWN = 10, 125

local LastWarning = {
	borrow = {
		dust = { hero = "RedAngryHeroHero_A", piece = "dust", scale = 1 },
		mountain = { hero = "RedAngryHeroHero_A", piece = "mountain", scale = 1.1 },
		triple = { hero = "RedAngryHeroHero_A", piece = "triple", scale = 1.05 },
		ring = { hero = "RedAngryHeroHero", piece = "ring", scale = 1.3 },
		star = { hero = "RedAngryHeroHero", piece = "star", scale = 1 },
		rocks = { hero = "RedAngryHeroHero", piece = "rocks", scale = 1 },
		lava = { hero = "RedAngryHeroHero", piece = "lava", scale = 1.2 },
	},
	word = "THREE!",
	color = Color3.fromRGB(255, 176, 60),
}

function LastWarning.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "LastWarning", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "LastWarningGround", 2.8)
	local first = GearScene.contacts(scene, 1)
	local function foot(): UDim2
		return GearScene.footOf(scene, first)
	end

	scene.attackPose(0.35)
	local icon = GearScene.iconOf(scene.gearId, GearScene.HERO_HEIGHT)
	local axe = GearScene.prop(holder, scene, 1, 8)
	local last = FALLS[#FALLS]
	if axe and icon then
		local ends = last.at + 0.4
		PetScene.every(axe, ends, function(t: number)
			-- The fall it's on, or getting ready for.
			local now, before = last, 0
			for _, fall in FALLS do
				if t <= fall.at + 0.12 then
					now = fall
					break
				end
				before = fall.at + 0.12
			end
			local ready = math.clamp((t - before) / 0.14, 0, 1)
			local down = math.clamp((t - now.at + FALL) / FALL, 0, 1)
			down *= down
			local raised = PetScene.smooth(ready)
			axe.Position = foot() - UDim2.fromScale(0.01, 0.1 + 0.06 * now.height + HANGS * raised * (1 - down))
			axe.Rotation = DOWN + (RAISED - DOWN) * raised * (1 - down)
			local size = now.height * (0.8 + 0.2 * raised)
			axe.Size = UDim2.fromScale(icon.size.X.Scale * size, icon.size.Y.Scale * size)
		end)
		FighterScene.tweenLater(ends - 0.25, axe, 0.25, { ImageTransparency = 1 })
		FighterScene.after(holder, ends, function()
			axe:Destroy()
		end)
	end

	for index, fall in FALLS do
		FighterScene.after(holder, fall.at, function()
			local at = foot()
			if index < #FALLS then
				FighterScene.say(
					holder,
					fall.count,
					at - UDim2.fromScale(0, 0.36),
					0.055 + 0.012 * index,
					LastWarning.color,
					0,
					0.45
				)
			else
				scene.word(at - UDim2.fromScale(0, 0.44))
			end
			FighterScene.pop(holder, "Dust", pieces.dust, at + UDim2.fromScale(0, 0.02), 0, {
				from = 0.4,
				to = 0.8 + 0.25 * index,
				time = 0.4,
				zIndex = 4,
				anchor = Vector2.new(0.5, 1),
			})
			FighterScene.pop(holder, "Star", pieces.star, at - UDim2.fromScale(0, 0.04), 0, {
				from = 0.3,
				to = 0.6 + 0.4 * index,
				time = 0.22,
				zIndex = 9,
			})
			if index >= 2 then
				FighterScene.pop(ground, "Ring", pieces.ring, at + UDim2.fromScale(0, 0.012), 0, {
					from = 0.3,
					to = 0.5 + 0.35 * index,
					time = 0.4,
					zIndex = 3,
				})
				FighterScene.pop(holder, "Rocks", pieces.rocks, at - UDim2.fromScale(0, 0.12), 0.02, {
					from = 0.4,
					to = 0.6 + 0.3 * index,
					time = 0.4,
					zIndex = 6,
				})
			end
			if index == #FALLS then
				-- The wall of fire, the length of the line.
				local width = math.max(GearScene.lineWidth(first) * 0.3, 0.04)
				FighterScene.pop(ground, "Lava", pieces.lava, at + UDim2.fromScale(0, 0.012), 0, {
					from = 0.5,
					to = 1.3,
					time = 1,
					zIndex = 2,
				})
				for side = -1, 1 do
					FighterScene.pop(
						holder,
						"Wall",
						if side == 0 then pieces.triple else pieces.mountain,
						at + UDim2.fromScale(width * side, 0.018),
						0.03 * math.abs(side),
						{
							from = 0.2,
							to = 1.05,
							time = 0.75,
							zIndex = 7 - math.abs(side),
							anchor = Vector2.new(0.5, 1),
						}
					)
				end
			end
		end)
		local contacts = GearScene.contacts(scene, index)
		for number, at in PetScene.byDistance(contacts, foot(), fall.at, fall.at + 0.07) do
			FighterScene.after(holder, at, contacts[number].land)
		end
	end
end

return LastWarning
