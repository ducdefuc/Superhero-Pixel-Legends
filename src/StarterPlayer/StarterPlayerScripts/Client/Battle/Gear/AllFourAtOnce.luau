--!strict
-- Fourfold Sigil: All Four at Once (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The sigil turns over the wearer and its four gems leave it one by one: a boulder lands on
-- the line (the hit), fire runs over it (the Burn), ice closes on every enemy (the Slow), and a clear dome
-- opens over each hero (the Shield). Pieces: the sigil's own picture; the ascended Mole Guy's boulder and
-- rocks; ascended Absorbing Guy's flames; Bokpai's crystals and flash; ascended Wonder Skroll's dome.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- When each of the four gets there.
local ROCK_AT = 0.36
local FIRE_AT = 0.52
local ICE_AT = 0.72
local DOME_AT = 0.92
local STRIKE, BURN, SLOW, SHIELD = 1, 2, 3, 4
-- The gems' colors, in the order they leave.
local GEMS = {
	Color3.fromRGB(255, 160, 60),
	Color3.fromRGB(255, 110, 30),
	Color3.fromRGB(130, 200, 255),
	Color3.fromRGB(150, 250, 240),
}

local AllFourAtOnce = {
	borrow = {
		gem = { hero = "BokpaiHero", piece = "flash", scale = 0.45 },
		boulder = { hero = "MoleGuyGagintoHero_A", piece = "boulder", scale = 1.6 },
		rocks = { hero = "MoleGuyGagintoHero_A", piece = "rocks", scale = 1.3 },
		flames = { hero = "AbsorbingGuyHero_A", piece = "flames", scale = 0.85 },
		ice = { hero = "BokpaiHero", piece = "cluster" },
		dome = { hero = "WonderSkrollHero_A", piece = "dome" },
	},
	word = "FOUR IN ONE!",
	color = Color3.fromRGB(255, 208, 96),
}

function AllFourAtOnce.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "AllFourAtOnce", 2.6)
	local contacts = GearScene.contacts(scene, STRIKE)
	local heroes = GearScene.contacts(scene, SHIELD)
	local function sigil(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.5))
	end
	local function foot(): UDim2
		return GearScene.footOf(scene, contacts)
	end

	-- It turns over, once for all four.
	scene.attackPose(0.35)
	local label = GearScene.prop(holder, scene, 0.85, 8)
	if label then
		FighterScene.grow(label, 0.3, 1, 0.15, Enum.EasingStyle.Back)
		PetScene.every(label, DOME_AT + 0.25, function(t: number)
			label.Position = sigil()
			label.Rotation = 360 * PetScene.smooth(t / DOME_AT)
		end)
		FighterScene.tweenLater(DOME_AT, label, 0.25, { ImageTransparency = 1 })
		FighterScene.after(holder, DOME_AT + 0.25, function()
			label:Destroy()
		end)
	end
	-- Each gem's light flies off just ahead of what it brings.
	for index, at in { ROCK_AT, FIRE_AT, ICE_AT, DOME_AT } do
		local gem = pieces.gem
		if gem then
			FighterScene.after(holder, at - 0.2, function()
				local light = FighterScene.image("Gem", gem, 9, holder)
				light.ImageColor3 = GEMS[index]
				local from = sigil()
				PetScene.every(light, 0.2, function(t: number)
					local to = if index == 4 then GearScene.teamGround() - UDim2.fromScale(0, 0.12) else foot()
					local high = UDim2.fromScale(0, 0.12 * math.sin(t / 0.2 * math.pi))
					light.Position = FighterScene.lerp(from, to, t / 0.2) - high
				end)
				FighterScene.after(holder, 0.2, function()
					light:Destroy()
				end)
			end)
		end
	end

	-- Rock.
	local boulder = pieces.boulder
	if boulder then
		FighterScene.after(holder, ROCK_AT - 0.18, function()
			local rock = FighterScene.image("Boulder", boulder, 7, holder)
			rock.AnchorPoint = Vector2.new(0.5, 1)
			PetScene.every(rock, 0.18, function(t: number)
				local at = foot()
				rock.Position = UDim2.fromScale(at.X.Scale, (at.Y.Scale + 0.015) * (t / 0.18) ^ 2)
			end)
			FighterScene.after(holder, 0.18, function()
				FighterScene.tween(rock, 0.25, { ImageTransparency = 1 })
			end)
			FighterScene.after(holder, 0.45, function()
				rock:Destroy()
			end)
		end)
	end
	PetScene.popOn(holder, "Rocks", pieces.rocks, function()
		return foot() - UDim2.fromScale(0, 0.1)
	end, ROCK_AT, { from = 0.3, to = 1.2, time = 0.4, zIndex = 8 })
	for _, contact in contacts do
		FighterScene.after(holder, ROCK_AT, contact.land)
	end

	-- Fire from the front, then ice from the back.
	local behind = UDim2.fromScale(2, 0)
	for index, at in PetScene.byDistance(contacts, scene.hero.feet, FIRE_AT, FIRE_AT + 0.1) do
		local contact = contacts[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Flames", pieces.flames, function()
			return spot.feet + UDim2.fromScale(0, 0.013)
		end, at, { from = 0.3, to = 1, time = 0.4, zIndex = 7, anchor = Vector2.new(0.5, 1) })
		FighterScene.after(holder, at, function()
			GearScene.landOn(scene, BURN, contact.id)
		end)
	end
	local ice = pieces.ice
	for index, at in PetScene.byDistance(contacts, behind, ICE_AT, ICE_AT + 0.1) do
		local contact = contacts[index]
		local spot = contact.spot
		if ice then
			PetScene.popOn(holder, "Ice", PetScene.scaled(ice, spot.width * 1.2 / ice.size.X.Scale), function()
				return spot.feet + UDim2.fromScale(0, 0.013)
			end, at, { from = 0.3, to = 1, time = 0.65, zIndex = 8, anchor = Vector2.new(0.5, 1) })
		end
		FighterScene.after(holder, at, function()
			GearScene.landOn(scene, SLOW, contact.id)
		end)
	end

	-- And a dome over each hero.
	local dome = pieces.dome
	for index, contact in heroes do
		local spot = contact.spot
		local at = DOME_AT + 0.05 * (index - 1)
		if dome then
			PetScene.popOn(holder, "Dome", PetScene.scaled(dome, spot.width * 1.5 / dome.size.X.Scale), function()
				return spot.feet + UDim2.fromScale(0, 0.013)
			end, at, { from = 0.2, to = 1, time = 0.6, zIndex = 7, anchor = Vector2.new(0.5, 1) })
		end
		FighterScene.after(holder, at + 0.05, contact.land)
	end
	FighterScene.after(holder, ICE_AT, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.24))
	end)
end

return AllFourAtOnce
