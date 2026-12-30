--!strict
-- The Last Word: And That's Final (GEAR_PLAN.md, "The Mythic abilities"; the Silent King's Bag, built by Claude
-- 2026-12-30). The field goes black. The sword crosses the whole screen in one stroke, and then nothing at all
-- happens for a moment. Then everybody feels it at once: every enemy is hit and Sealed together, the cut opens, and
-- the sword stands in the ground behind them like a full stop. Pieces: the sword's own picture; Dark Bolt's beam,
-- burst and mote.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The stroke starts at DRAW and takes CUT; then nothing until HIT_AT.
local DRAW, CUT = 0.2, 0.12
local HIT_AT = 0.62
local GONE_AT = 1.35
local STRIKE, SEAL = 1, 2
local SWORD = 1.7
-- The cut in the air: how thick it is while it waits, and as it opens (canvas heights).
local THIN, OPEN = 0.004, 0.05
-- How deep the sword stands.
local DEPTH = 0.62

local AndThatsFinal = {
	borrow = {
		beam = { hero = "DarkBolt", piece = "beam", scale = 0.8 },
		burst = { hero = "DarkBolt", piece = "burst", scale = 0.7 },
		mote = { hero = "DarkBolt", piece = "mote", scale = 1 },
	},
	word = "FULL STOP!",
	color = Color3.fromRGB(196, 240, 255),
}

function AndThatsFinal.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "AndThatsFinal", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "AndThatsFinalGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local from = GearScene.around(scene.hero, 0.5, 0.1)
	local past = GearScene.pastLine(scene, contacts, 0.45, 0.09)
	-- (Straight ahead, along the cut it leaves, and on the screen, whoever stands at its edge.)
	local to = UDim2.fromScale(math.min(past.X.Scale, 0.94), from.Y.Scale)

	scene.attackPose(0.45)
	GearScene.wash(ground, Color3.fromRGB(2, 3, 10), 0.14, 0, 1.4)

	local sword = GearScene.prop(holder, scene, SWORD, 9)
	if sword then
		local floor = GearScene.footOf(scene, contacts).Y.Scale
		PetScene.every(sword, GONE_AT, function(t: number)
			if t < DRAW then
				-- Drawn back. (Its picture points up and to the right.)
				local share = PetScene.smooth(t / DRAW)
				sword.Position = GearScene.around(scene.hero, 0.5 - 0.5 * share, 0.1 + 0.15 * share)
				sword.Rotation = -30 + 75 * share
			elseif t < DRAW + CUT then
				sword.Position = FighterScene.lerp(from, to, (t - DRAW) / CUT)
				sword.Rotation = 45
			else
				-- It turns over and comes down behind them, and stands as they fall.
				local share = math.clamp((t - DRAW - CUT) / (HIT_AT - DRAW - CUT), 0, 1)
				local stand = floor - GearScene.HERO_HEIGHT * SWORD * 0.5 * DEPTH
				local up = to.Y.Scale + (stand - to.Y.Scale) * share ^ 3 - 0.1 * math.sin(math.pi * share)
				sword.Position = UDim2.fromScale(to.X.Scale, up)
				sword.Rotation = 45 + 90 * PetScene.smooth(share)
			end
		end)
		FighterScene.tweenLater(GONE_AT - 0.3, sword, 0.3, { ImageTransparency = 1 })
		FighterScene.after(holder, GONE_AT, function()
			sword:Destroy()
		end)
	end

	-- The cut it leaves: a hair of light, that opens when they feel it.
	FighterScene.after(holder, DRAW, function()
		local cut = Instance.new("Frame")
		cut.Name = "Cut"
		cut.AnchorPoint = Vector2.new(0, 0.5)
		cut.BackgroundColor3 = Color3.fromRGB(226, 250, 255)
		cut.BorderSizePixel = 0
		cut.Position = from
		cut.Size = UDim2.fromScale(0, THIN)
		cut.ZIndex = 8
		cut.Parent = holder
		-- It comes out of nothing at the wearer's end.
		local ends = Instance.new("UIGradient")
		ends.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
		ends.Parent = cut
		FighterScene.tween(
			cut,
			CUT,
			{ Size = UDim2.fromScale(to.X.Scale - from.X.Scale, THIN) },
			Enum.EasingStyle.Linear
		)
		local wait = HIT_AT - DRAW
		FighterScene.tweenLater(wait, cut, 0.07, { Size = UDim2.fromScale(to.X.Scale - from.X.Scale, OPEN) })
		FighterScene.tweenLater(wait + 0.07, cut, 0.25, {
			Size = UDim2.fromScale(to.X.Scale - from.X.Scale, 0),
			BackgroundTransparency = 0.4,
		})
		FighterScene.after(holder, wait + 0.33, function()
			cut:Destroy()
		end)
	end)

	FighterScene.after(holder, HIT_AT, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.32))
	end)
	for index, contact in contacts do
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		FighterScene.after(holder, HIT_AT, function()
			GearScene.landWith(scene, contact, { SEAL })
			FighterScene.carry(holder, spot, 0.34, function(t: number)
				local back = math.sin(math.pi * math.min(1, t))
				return UDim2.fromScale(0.014 * back, 0), 12 * back
			end)
		end)
		PetScene.popOn(holder, "Beam", pieces.beam, chest, HIT_AT, {
			from = 0.3,
			to = 1,
			time = 0.24,
			rotation = if index % 2 == 0 then -38 else 38,
			zIndex = 9,
		})
		PetScene.popOn(holder, "Burst", pieces.burst, chest, HIT_AT + 0.04, {
			from = 0.3,
			to = 1,
			time = 0.36,
			rotation = 25 * index,
			zIndex = 10,
		})
		GearScene.hold(holder, "Mute", pieces.mote, function()
			return FighterScene.on(spot, Vector2.new(0, 1.05))
		end, HIT_AT + 0.2, 0.7, { from = 0.2, to = 1.4, fade = 0.3, zIndex = 9 })
	end
end

return AndThatsFinal
