--!strict
-- Nest Egg: It's Hatching (GEAR_PLAN.md, "The Mythic abilities"; Dunphy the Duck's gear, built by Claude
-- 2026-12-30). The egg settles in the middle of the team and shakes, harder and harder. Its top flies off, and
-- the light in it jumps to every hero (the Shield and Might). Pieces: the egg's own picture, cut in two when it
-- opens; Sentri's rays, ascended Metal Surfer's star, Invisible Hero's dome, Arkangel's feathers. None is tinted:
-- a tint on an orange picture turns it into a green splash.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

local OPEN_AT = 0.85
-- The light takes this long to a hero.
local LEAP = 0.24
local SHIELD, MIGHT = 1, 2
local EGG = 1.35
-- How much of the picture, from the top, is the half that flies off.
local TOP = 0.46

local ItsHatching = {
	borrow = {
		burst = { hero = "Sentri", piece = "rays", scale = 1 },
		light = { hero = "MetalSurfer_A", piece = "star", scale = 1.3 },
		dome = { hero = "InvisibleHero", piece = "dome", scale = 0.21 },
		feather = { hero = "ArkangelHero", piece = "feather", scale = 1.2 },
	},
	word = "PEEP!",
	color = Color3.fromRGB(255, 220, 90),
}

function ItsHatching.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ItsHatching", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "ItsHatchingGround", 2.4)
	local contacts = GearScene.contacts(scene, SHIELD)
	local at = GearScene.teamGround()
	local tall = EGG * GearScene.HERO_HEIGHT
	local middle = at - UDim2.fromScale(0, tall * 0.5)

	GearScene.wash(ground, Color3.fromRGB(8, 40, 56), 0.55, 0, OPEN_AT + 0.35)
	local egg = GearScene.prop(holder, scene, EGG, 8)
	if egg then
		PetScene.every(egg, OPEN_AT, function(t: number)
			local drop = math.max(0, 1 - t / 0.16)
			-- Three shakes, each harder than the one before.
			local beat = (t / OPEN_AT) * 3
			local shake = math.max(0, math.sin(math.pi * (beat % 1))) * (2 + 4 * math.floor(beat))
			egg.Position = middle - UDim2.fromScale(0, 0.35 * drop * drop)
			egg.Rotation = shake * math.sin(t * 58)
		end)
		FighterScene.after(holder, OPEN_AT, function()
			local whole = egg.Size
			local offset, rect = egg.ImageRectOffset, egg.ImageRectSize
			-- The bottom stays in the nest; the top goes up and over.
			local top = egg:Clone()
			top.Name = "Top"
			top.Rotation = 0
			top.ImageRectSize = Vector2.new(rect.X, rect.Y * TOP)
			top.Size = UDim2.fromScale(whole.X.Scale, whole.Y.Scale * TOP)
			top.Parent = holder
			local rise = middle - UDim2.fromScale(0, tall * (1 - TOP) / 2)
			PetScene.every(top, 0.6, function(t: number)
				local share = t / 0.6
				top.Position = rise + UDim2.fromScale(-0.07 * share, -0.3 * 4 * share * (1 - share) + 0.12 * share)
				top.Rotation = -260 * share
				top.ImageTransparency = math.clamp(share * 3 - 2, 0, 1)
			end)
			FighterScene.after(holder, 0.6, function()
				top:Destroy()
			end)
			egg.Rotation = 0
			egg.ImageRectOffset = offset + Vector2.new(0, rect.Y * TOP)
			egg.ImageRectSize = Vector2.new(rect.X, rect.Y * (1 - TOP))
			egg.Size = UDim2.fromScale(whole.X.Scale, whole.Y.Scale * (1 - TOP))
			egg.Position = middle + UDim2.fromScale(0, tall * TOP / 2)
			FighterScene.tweenLater(0.55, egg, 0.3, { ImageTransparency = 1 })
			FighterScene.after(holder, 0.9, function()
				egg:Destroy()
			end)
		end)
	end

	FighterScene.after(holder, OPEN_AT, function()
		scene.word(middle - UDim2.fromScale(0, 0.3))
		GearScene.hold(holder, "Burst", pieces.burst, function()
			return middle
		end, 0, 0.4, { from = 0.3, to = 1.4, fade = 0.25, spin = 40, zIndex = 7 })
		for index = 1, 6 do
			FighterScene.arc(
				holder,
				"Feather",
				pieces.feather,
				middle,
				at + UDim2.fromScale(0.04 * (index - 3.5), 0.02),
				0.14 + 0.05 * (index % 3),
				0.9,
				0.02 * index,
				120 * (index - 3.5)
			)
		end
		for index, contact in contacts do
			local spot = contact.spot
			local delay = 0.05 * (index - 1)
			local function chest(): UDim2
				return FighterScene.on(spot, Vector2.new(0, 0.55))
			end
			local light = pieces.light
			if light then
				FighterScene.after(holder, delay, function()
					local label = FighterScene.image("Light", light, 9, holder)
					PetScene.every(label, LEAP, function(t: number)
						local share = t / LEAP
						label.Position = FighterScene.lerp(middle, chest(), share)
							- UDim2.fromScale(0, 0.1 * 4 * share * (1 - share))
					end)
					FighterScene.after(holder, LEAP, function()
						label:Destroy()
					end)
				end)
			end
			FighterScene.after(holder, delay + LEAP, function()
				GearScene.landWith(scene, contact, { MIGHT })
			end)
			GearScene.hold(
				holder,
				"Dome",
				pieces.dome,
				function()
					return spot.feet + UDim2.fromScale(0, 0.015)
				end,
				delay + LEAP,
				0.55,
				{
					from = 0.3,
					to = 1,
					fade = 0.3,
					zIndex = 6,
					anchor = Vector2.new(0.5, 1),
				}
			)
		end
	end)
end

return ItsHatching
