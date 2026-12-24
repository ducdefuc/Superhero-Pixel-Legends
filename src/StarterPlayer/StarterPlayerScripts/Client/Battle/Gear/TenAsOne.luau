--!strict
-- Sovereign's Ten Rings: Ten as One (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 2
-- 2026-12-24). The ten rings spin up over the wearer's hand, fly off in a line and whirl round the
-- enemies as one, a ring of blue light and a storm of gold turning with them, and strike each enemy
-- as they come round (VRINNNG!, the hits). Then they break off to the team, and close round each
-- hero as one bright ring (the Shield). Pieces: the rings' own picture; Ring Hero's ascended ring and
-- vortex; Canto's burst; Shield Hero's ascended ring; Wung's ring.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The rings leave the hand from LEAVE_AT, RING_BEAT apart, and take OUT to join the whirl. It strikes
-- from HIT_FIRST to HIT_LAST and breaks up at BREAK_AT; the rings take HOME to reach the heroes.
local LEAVE_AT = 0.26
local RING_BEAT = 0.018
local OUT = 0.26
local HIT_FIRST = 0.62
local HIT_LAST = 0.86
local BREAK_AT = 1.02
local HOME = 0.28
local SWEEP = 1
local SHIELD = 2
local RINGS = 10
-- Turns a second the whirl makes, and how tall it is (canvas heights).
local SPIN = 2.1
local WHIRL_HEIGHT = 0.11
-- How far the whirl reaches past the outer enemies (canvas widths).
local MARGIN = 0.02
-- Over the wearer's hand, in its widths across and heights up, and the circle they spin in there.
local HAND = Vector2.new(0.25, 1.12)
local HAND_HEIGHT = 0.6
-- Each ring's stone.
local STONES = {
	Color3.fromRGB(74, 196, 255),
	Color3.fromRGB(196, 92, 255),
	Color3.fromRGB(64, 200, 110),
	Color3.fromRGB(240, 74, 74),
	Color3.fromRGB(255, 246, 214),
}

local TenAsOne = {
	borrow = {
		ring = { hero = "RingHero_A", piece = "ring", scale = 0.42 },
		vortex = { hero = "RingHero_A", piece = "vortex" },
		light = { hero = "ShieldHero_A", piece = "ring" },
		burst = { enemy = "Canto", piece = "burst", scale = 0.7 },
		close = { hero = "Wung", piece = "ring", scale = 0.62 },
	},
	word = "VRINNNG!",
	color = Color3.fromRGB(255, 206, 78),
}

function TenAsOne.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TenAsOne", 2.4)
	local hero = scene.hero
	local contacts = GearScene.contacts(scene, SWEEP)
	local shields = GearScene.contacts(scene, SHIELD)
	local function hand(): UDim2
		return FighterScene.on(hero, HAND)
	end
	local function middle(): UDim2
		return GearScene.middleOf(scene, contacts)
	end
	local across = math.max(GearScene.lineWidth(contacts) + 2 * MARGIN, 0.12)

	-- They spin up over the hand.
	local icon = GearScene.iconOf(scene.gearId, HAND_HEIGHT * GearScene.HERO_HEIGHT)
	if icon then
		local circle = GearScene.iconLabel("Rings", icon, 7, holder)
		FighterScene.grow(circle, 0.3, 1, 0.16, Enum.EasingStyle.Back)
		PetScene.every(circle, LEAVE_AT + RING_BEAT * RINGS, function(t: number)
			circle.Position = hand()
			circle.Rotation = 900 * t * t
			circle.ImageTransparency = math.clamp((t - LEAVE_AT) / (RING_BEAT * RINGS), 0, 1)
		end)
		task.delay(LEAVE_AT + RING_BEAT * RINGS, circle.Destroy, circle)
	end
	FighterScene.after(holder, LEAVE_AT, function()
		scene.attackPose(0.35)
	end)

	-- Where ring `index` is in the whirl at `t`, and how near the front of it (-1 the back, 1 the front).
	local function whirl(index: number, t: number): (UDim2, number)
		local angle = (t * SPIN + index / RINGS) * math.pi * 2
		local center = middle()
		return UDim2.fromScale(
			center.X.Scale + math.cos(angle) * across / 2,
			center.Y.Scale + math.sin(angle) * WHIRL_HEIGHT
		),
			math.sin(angle)
	end

	local ring = pieces.ring
	if ring then
		for index = 1, RINGS do
			local leaves = LEAVE_AT + (index - 1) * RING_BEAT
			local joins = leaves + OUT
			local breaks = BREAK_AT + (index - 1) * RING_BEAT * 0.5
			-- Rings share out over the heroes they'll close round.
			local shield = if #shields > 0 then shields[(index - 1) % #shields + 1] else nil
			local home = if shield then shield.spot else hero
			FighterScene.after(holder, leaves, function()
				local label = FighterScene.image("Ring", ring, 7, holder)
				local stone = Instance.new("Frame")
				stone.Name = "Stone"
				stone.AnchorPoint = Vector2.new(0.5, 0.5)
				stone.BackgroundColor3 = STONES[(index - 1) % #STONES + 1]
				stone.BorderSizePixel = 0
				stone.Position = UDim2.fromScale(0.62, 0.08)
				stone.Size = UDim2.fromScale(0.26, 0.26)
				stone.Parent = label
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0.3, 0)
				round.Parent = stone
				local ends = breaks + HOME
				PetScene.every(label, ends - leaves, function(elapsed: number)
					local t = leaves + elapsed
					local point, front = whirl(index, t)
					if t < joins then
						local share = PetScene.smooth((t - leaves) / OUT)
						point = FighterScene.lerp(hand(), point, share)
					elseif t > breaks then
						local share = PetScene.smooth((t - breaks) / HOME)
						local last = whirl(index, breaks)
						point = FighterScene.lerp(last, FighterScene.on(home, Vector2.new(0, 0.5)), share)
						point -= UDim2.fromScale(0, 0.1 * 4 * share * (1 - share))
					end
					label.Position = point
					-- Behind the enemies' far side it dims, so the whirl reads as going round them.
					local far = t >= joins and t <= breaks and front < -0.2
					label.ImageTransparency = if far then 0.45 else 0
					stone.BackgroundTransparency = label.ImageTransparency
				end)
				task.delay(ends - leaves, label.Destroy, label)
			end)
		end
	end

	-- The light that turns with them: a ring of blue and a storm of gold.
	local whirling = BREAK_AT - LEAVE_AT - OUT * 0.6
	local begins = LEAVE_AT + OUT * 0.6
	local vortex = pieces.vortex
	if vortex then
		FighterScene.after(holder, begins, function()
			local label = FighterScene.image("Vortex", vortex, 4, holder)
			label.Size = UDim2.fromScale(across * 1.15, WHIRL_HEIGHT * 3.1)
			label.ImageTransparency = 1
			PetScene.every(label, whirling + 0.15, function(t: number)
				label.Position = middle()
				-- Its size stays the line's, so it turns by flickering through quarter turns' lean.
				label.Rotation = math.sin(t * 22) * 7
				local shown = math.min(t / 0.12, (whirling + 0.15 - t) / 0.15, 1)
				label.ImageTransparency = 1 - 0.75 * math.clamp(shown, 0, 1)
			end)
			task.delay(whirling + 0.15, label.Destroy, label)
		end)
	end
	local light = pieces.light
	if light then
		for beat = 0, 2 do
			PetScene.popOn(
				holder,
				"Light",
				PetScene.scaled(light, across * 1.1 / light.size.X.Scale),
				middle,
				begins + beat * whirling / 3,
				{ from = 0.6, to = 1, time = whirling / 3 + 0.12, rotation = beat * 8 - 8, zIndex = 5 }
			)
		end
	end

	-- It strikes each enemy as it comes round.
	for index, at in PetScene.byDistance(contacts, hero.feet, HIT_FIRST, HIT_LAST) do
		local contact = contacts[index]
		local spot = contact.spot
		PetScene.popOn(holder, "Burst", pieces.burst, function()
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end, at, { from = 0.3, to = 1.1, time = 0.36, rotation = index * 30, zIndex = 8 })
		task.delay(at, contact.land)
	end
	FighterScene.after(holder, HIT_FIRST, function()
		scene.word(middle() - UDim2.fromScale(0, 0.22))
	end)

	-- A bright ring closes round each hero.
	local closeAt = BREAK_AT + HOME
	for index, contact in shields do
		local spot = contact.spot
		local at = closeAt + (index - 1) * 0.04
		for level = 0, 1 do
			PetScene.popOn(holder, "Close", pieces.close, function()
				return FighterScene.on(spot, Vector2.new(0, 0.3 + level * 0.35))
			end, at + level * 0.07, { from = 1.7, to = 1, time = 0.5, zIndex = 6 })
		end
		task.delay(at, contact.land)
	end
end

return TenAsOne
