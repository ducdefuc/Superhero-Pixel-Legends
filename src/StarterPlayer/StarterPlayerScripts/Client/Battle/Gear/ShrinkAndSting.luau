--!strict
-- Quantum Hornet Stinger: Shrink and Sting (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- Act 2 2026-12-24). Rings of light close in on the wearer and it shrinks out of sight (the Hide:
-- enemies can't target it). It flies off on the stinger, a gold spark with a trail of gold specks,
-- loops through the enemies and stings five times (a hit each, BZZZ-TING! with the last), then it's
-- back and the wearer grows to full size in a gold burst. The one scene that changes
-- its wearer's body, since shrinking is what it does. Pieces: the stinger's own picture;
-- Yellowcoat's dart, sting and burst; Insect Man's rings.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene
type Contact = GearScene.Contact

-- It leaves at GO_AT, takes HOP from sting to sting and HOME to get back.
local GO_AT = 0.2
local HOP = 0.17
local HOME = 0.2
-- Effect numbers: the Hide is 1, and the stings 2 to 6.
local FIRST_STING = 2
local LAST_STING = 6
-- Small enough to be gone from its place while the stinger is out.
local TINY = 0.02
local STINGER_HEIGHT = 0.36
-- The stinger's picture points down right.
local STINGER_TURN = -45
-- Where the shrunken wearer takes off from, in its full widths across and heights up.
local TINY_HAND = Vector2.new(0.05, 0.16)
-- How far each hop swings out, over and under by turns (canvas heights).
local SWING = 0.15
-- A speck of the trail: how often one drops, its size (canvas heights) and how long it lasts.
local SPECK_EVERY = 0.018
local SPECK = 0.009
local SPECK_TIME = 0.28
local SPECK_COLORS = { Color3.fromRGB(255, 226, 92), Color3.fromRGB(255, 250, 214), Color3.fromRGB(246, 168, 40) }

local ShrinkAndSting = {
	borrow = {
		rings = { hero = "InsectMan", piece = "rings", scale = 1.1 },
		dart = { enemy = "Yellowcoat", piece = "card", scale = 0.75 },
		sting = { enemy = "Yellowcoat", piece = "hitEffect", scale = 0.8 },
		burst = { enemy = "Yellowcoat", piece = "burst", scale = 0.8 },
	},
	word = "BZZZ-TING!",
	color = Color3.fromRGB(255, 214, 62),
}

function ShrinkAndSting.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ShrinkAndSting", 2.4)
	local hero = scene.hero
	local function chest(): UDim2
		return FighterScene.on(hero, Vector2.new(0, 0.5))
	end
	local function hand(): UDim2
		return FighterScene.on(hero, TINY_HAND)
	end

	local stings: { Contact } = {}
	for index = FIRST_STING, LAST_STING do
		local contact: Contact? = GearScene.contacts(scene, index)[1]
		if contact then
			table.insert(stings, contact)
		end
	end
	local lastSting = GO_AT + HOP * #stings
	local homeAt = lastSting + HOME

	-- Down it goes.
	PetScene.popOn(holder, "Rings", pieces.rings, chest, 0, { from = 1.6, to = 0.35, time = 0.3, zIndex = 7 })
	FighterScene.after(holder, 0.06, function()
		scene.shrink(TINY, homeAt - 0.06)
	end)

	-- The spark's way: from sting to sting, swinging over and under by turns, then home. Two stings in
	-- a row on one enemy loop round it.
	local function point(leg: number): UDim2
		local contact = stings[leg]
		return if contact then FighterScene.on(contact.spot, Vector2.new(0, 0.55)) else hand()
	end
	local function where(t: number): UDim2
		local leg = math.clamp(math.floor((t - GO_AT) / HOP) + 1, 1, #stings + 1)
		local since = t - GO_AT - (leg - 1) * HOP
		local share = math.clamp(since / (if leg > #stings then HOME else HOP), 0, 1)
		local from, to = point(leg - 1), point(leg)
		local side = if leg % 2 == 0 then 1 else -1
		local bend = FighterScene.lerp(from, to, 0.5) + UDim2.fromScale(0.03, side * SWING)
		return FighterScene.lerp(FighterScene.lerp(from, bend, share), FighterScene.lerp(bend, to, share), share)
	end

	local dart = pieces.dart
	FighterScene.after(holder, GO_AT, function()
		scene.attackPose(homeAt - GO_AT)
		local icon = GearScene.iconOf(scene.gearId, STINGER_HEIGHT * GearScene.HERO_HEIGHT)
		local stinger = if icon then GearScene.iconLabel("Stinger", icon, 9, holder) else nil
		local spark = if dart then FighterScene.image("Dart", dart, 8, holder) else nil
		if spark then
			-- Its point is where the spark is.
			spark.AnchorPoint = Vector2.new(0.85, 0.5)
		end
		local previous = where(GO_AT)
		local nextSpeck = 0
		local specks = 0
		PetScene.every(holder, homeAt - GO_AT, function(elapsed: number)
			local t = GO_AT + elapsed
			local now = where(t)
			if FighterScene.length(holder, previous, now) > 0.0004 then
				local angle = FighterScene.angle(holder, previous, now)
				if spark then
					spark.Rotation = angle
				end
				if stinger then
					stinger.Rotation = angle + STINGER_TURN
				end
			end
			if spark then
				spark.Position = now
			end
			if stinger then
				stinger.Position = now
			end
			if elapsed >= nextSpeck then
				nextSpeck = elapsed + SPECK_EVERY
				specks += 1
				local speck = Instance.new("Frame")
				speck.Name = "Speck"
				speck.AnchorPoint = Vector2.new(0.5, 0.5)
				speck.BackgroundColor3 = SPECK_COLORS[specks % #SPECK_COLORS + 1]
				speck.BorderSizePixel = 0
				speck.Position = now + UDim2.fromScale(0, 0.008 * (specks % 3 - 1))
				speck.Size = UDim2.fromScale(SPECK * 9 / 16, SPECK)
				speck.ZIndex = 6
				speck.Parent = holder
				FighterScene.tween(speck, SPECK_TIME, { BackgroundTransparency = 1 }, Enum.EasingStyle.Linear)
				task.delay(SPECK_TIME, speck.Destroy, speck)
			end
			previous = now
		end)
		task.delay(homeAt - GO_AT, function()
			if spark then
				spark:Destroy()
			end
			if stinger then
				stinger:Destroy()
			end
		end)
	end)

	-- The stings.
	for index, contact in stings do
		local at = GO_AT + HOP * index
		local spot = contact.spot
		PetScene.popOn(holder, "Sting", pieces.sting, function()
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end, at, { from = 0.4, to = 1.1, time = 0.3, rotation = index * 70, zIndex = 7 })
		task.delay(at, contact.land)
		if index == #stings then
			FighterScene.after(holder, at, function()
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.4)))
			end)
		end
	end

	-- Full size again (scene.shrink brings it back).
	PetScene.popOn(holder, "Burst", pieces.burst, chest, homeAt, { from = 0.3, to = 1, time = 0.35, zIndex = 7 })
end

return ShrinkAndSting
