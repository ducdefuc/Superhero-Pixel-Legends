--!strict
-- Conqueror's Chronal Armor: Paradox (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). A clock opens behind the team and runs backward, faster and faster, its hands spinning the
-- wrong way; the enemies' side goes gray for a blink. Then it snaps forward: the light runs out through
-- every hero from the front of the team to the back, each with a small clock of its own racing ahead (the
-- Haste). Pieces: the armor's own picture; the ascended Conqueror's dial, small clock, ring, burst and shot.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It runs back until SNAP_AT; the heroes get theirs from there, GAP apart.
local OPEN_AT = 0.06
local SNAP_AT = 0.66
local GAP = 0.08
local CLOSE_AT = 1.55
local HASTE = 1
local INK = Color3.fromRGB(226, 252, 255)

local Paradox = {
	borrow = {
		dial = { hero = "Conqueror_A", piece = "dial", scale = 1.3 },
		clock = { hero = "Conqueror_A", piece = "clock", scale = 0.4 },
		ring = { hero = "Conqueror_A", piece = "ring", scale = 0.95 },
		burst = { hero = "Conqueror_A", piece = "burst", scale = 0.5 },
		shot = { hero = "Conqueror_A", piece = "shot", scale = 0.5 },
	},
	word = "TOCK-TICK!",
	color = Color3.fromRGB(150, 226, 255),
}

-- A hand of the clock: a box as big as the dial with the hand in its upper half, so turning the box turns
-- the hand about the dial's middle.
local function hand(dial: ImageLabel, length: number, thick: number): Frame
	local box = Instance.new("Frame")
	box.Name = "Hand"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = dial
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.BackgroundColor3 = INK
	bar.BorderSizePixel = 0
	bar.Position = UDim2.fromScale(0.5, 0.52)
	bar.Size = UDim2.fromScale(thick, length)
	bar.Parent = box
	return box
end

-- How far round the clock is at `t` seconds: back, faster and faster, until SNAP_AT, then forward, fast at
-- first and slowing down.
local function turned(t: number): number
	local back = -300 * (math.min(t, SNAP_AT) / SNAP_AT) ^ 2.2
	if t <= SNAP_AT then
		return back
	end
	local share = math.clamp((t - SNAP_AT) / (CLOSE_AT - SNAP_AT), 0, 1)
	return back + 420 * (1 - (1 - share) ^ 3)
end

function Paradox.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Paradox", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "ParadoxGround", 2.4)
	local hero = scene.hero
	local team = GearScene.contacts(scene, HASTE)
	local middle = GearScene.teamGround() - UDim2.fromScale(0, 0.1)

	scene.attackPose(0.4)
	GearScene.popIcon(holder, scene, function()
		return GearScene.around(hero, 0, 1.05)
	end, 0.75, 0, SNAP_AT, { from = 0.5, zIndex = 8 })

	-- The clock behind the team.
	local dial = pieces.dial
	if dial then
		FighterScene.after(ground, OPEN_AT, function()
			local label = FighterScene.image("Dial", dial, 4, ground)
			label.Position = middle
			label.ImageTransparency = 0.12
			FighterScene.grow(label, 0.2, 1, 0.2, Enum.EasingStyle.Back)
			local hour, minute = hand(label, 0.2, 0.034), hand(label, 0.3, 0.024)
			PetScene.every(label, CLOSE_AT - OPEN_AT, function(elapsed: number)
				local angle = turned(OPEN_AT + elapsed)
				label.Rotation = angle * 0.35
				hour.Rotation = angle * 0.4 - 40
				minute.Rotation = angle * 2.4 + 50
			end)
			FighterScene.fade(label, 0.25, CLOSE_AT - OPEN_AT - 0.25)
			for _, one in { hour, minute } do
				local bar = one:FindFirstChildOfClass("Frame")
				if bar then
					FighterScene.tweenLater(CLOSE_AT - OPEN_AT - 0.25, bar, 0.25, { BackgroundTransparency = 1 })
				end
			end
			task.delay(CLOSE_AT - OPEN_AT, label.Destroy, label)
		end)
	end

	-- The other side of the field goes gray for a blink, up to a hard edge ahead of the team.
	local gray = Instance.new("Frame")
	gray.Name = "Gray"
	gray.BackgroundColor3 = Color3.fromRGB(104, 108, 118)
	gray.BackgroundTransparency = 1
	gray.BorderSizePixel = 0
	gray.Position = UDim2.fromScale(0.5, -0.5)
	gray.Size = UDim2.fromScale(2, 2)
	gray.Parent = ground
	FighterScene.tweenLater(SNAP_AT - 0.24, gray, 0.05, { BackgroundTransparency = 0.35 })
	FighterScene.tweenLater(SNAP_AT + 0.08, gray, 0.18, { BackgroundTransparency = 1 })

	-- It snaps forward, through every hero from the front one back.
	FighterScene.after(holder, SNAP_AT, function()
		scene.word(middle - UDim2.fromScale(0, 0.36))
	end)
	FighterScene.pop(holder, "Snap", pieces.burst, middle, SNAP_AT, { from = 0.6, to = 1.9, time = 0.3, zIndex = 5 })
	local order = table.clone(team)
	table.sort(order, function(a, b)
		return a.spot.feet.X.Scale > b.spot.feet.X.Scale
	end)
	for index, contact in order do
		local spot = contact.spot
		local at = SNAP_AT + GAP * (index - 1)
		GearScene.hold(holder, "Ring", pieces.ring, function()
			return GearScene.around(spot, 0, 0.04)
		end, at, 0.36, { from = 1.5, to = 0.85, fade = 0.24, spin = 300, zIndex = 6 })
		GearScene.hold(holder, "Clock", pieces.clock, function()
			return FighterScene.on(spot, Vector2.new(0, 1.2))
		end, at + 0.06, 0.75, { from = 0.2, fade = 0.3, spin = 540, zIndex = 7 })
		-- Streaks of light run ahead of it.
		for streak = 1, 2 do
			GearScene.fly(holder, "Streak", pieces.shot, function()
				return GearScene.around(spot, -0.7, 0.42 - 0.36 * streak)
			end, function()
				return GearScene.around(spot, 1, 0.42 - 0.36 * streak)
			end, at + 0.05 * streak, 0.3, 5)
		end
		FighterScene.after(holder, at + 0.06, contact.land)
	end
end

return Paradox
