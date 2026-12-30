--!strict
-- Chronosphere: Stop the Clock (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3 2026-12-29).
-- The sphere's rings turn faster and faster and stop dead. The enemies' side of the field goes gray and a
-- great clock hangs over it with its hands standing still (the Time Stop, at once, since it starts the
-- moment the ability fires). Then the second hand ticks, once, twice, three times, and on the fourth the
-- clock bursts and time runs on. Pieces: the sphere's own picture; the ascended Conqueror's dial, small
-- clock, ring and burst.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- Time stops at STOP_AT; the hand ticks at TICKS, and it runs on at GO_AT.
local STOP_AT = 0.16
local TICKS = { 0.55, 0.8, 1.05 }
local GO_AT = 1.3
local STOP = 1
local INK = Color3.fromRGB(226, 252, 255)

local StopTheClock = {
	borrow = {
		dial = { hero = "Conqueror_A", piece = "dial", scale = 1.45 },
		clock = { hero = "Conqueror_A", piece = "clock", scale = 0.42 },
		ring = { hero = "Conqueror_A", piece = "ring", scale = 1.1 },
		burst = { hero = "Conqueror_A", piece = "burst", scale = 1.35 },
	},
	word = "STOP!",
	color = Color3.fromRGB(120, 236, 255),
}

-- A hand of the clock: a box as big as the dial with the hand in its upper half, so turning the box
-- turns the hand about the dial's middle.
local function hand(dial: ImageLabel, length: number, thick: number): Frame
	local box = Instance.new("Frame")
	box.Name = "Hand"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(1, 1)
	box.ZIndex = 3
	box.Parent = dial
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.BackgroundColor3 = INK
	bar.BorderSizePixel = 0
	bar.Position = UDim2.fromScale(0.5, 0.53)
	bar.Size = UDim2.fromScale(thick, length)
	bar.Parent = box
	return box
end

function StopTheClock.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "StopTheClock", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "StopTheClockGround", 2.4)
	local contacts = GearScene.contacts(scene, STOP)
	local middle = GearScene.middleOf(scene, contacts)
	local function sphere(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.5))
	end

	-- The sphere: its rings spin up, and stop dead.
	scene.attackPose(0.3)
	GearScene.popIcon(holder, scene, sphere, 0.85, 0, GO_AT + 0.2, { from = 0.4, zIndex = 8 })
	local ring = pieces.ring
	if ring then
		local label = FighterScene.image("Spin", ring, 7, holder)
		PetScene.every(label, GO_AT, function(t: number)
			label.Position = sphere()
			label.Rotation = 900 * math.min(t, STOP_AT) ^ 1.5 / STOP_AT ^ 0.5
		end)
		FighterScene.after(holder, GO_AT, function()
			FighterScene.tween(label, 0.3, { Rotation = label.Rotation + 360, ImageTransparency = 1 })
		end)
	end

	-- The enemies' side goes gray, up to a hard edge between the two teams.
	local gray = Instance.new("Frame")
	gray.Name = "Gray"
	gray.BackgroundColor3 = Color3.fromRGB(104, 108, 118)
	gray.BackgroundTransparency = 1
	gray.BorderSizePixel = 0
	local edge = middle.X.Scale - math.max(GearScene.lineWidth(contacts) / 2, 0.08) - 0.06
	gray.Position = UDim2.fromScale(edge, -0.5)
	gray.Size = UDim2.fromScale(2, 2)
	gray.Parent = ground
	-- The edge itself: a line of light where time stops.
	local line = Instance.new("Frame")
	line.Name = "Edge"
	line.BackgroundColor3 = StopTheClock.color
	line.BorderSizePixel = 0
	line.Position = UDim2.fromScale(edge, 0)
	line.Size = UDim2.fromScale(0.004, 0)
	line.ZIndex = 2
	line.Parent = ground
	FighterScene.tweenLater(STOP_AT - 0.04, line, 0.08, { Size = UDim2.fromScale(0.004, 1) })
	FighterScene.tweenLater(GO_AT, line, 0.2, { BackgroundTransparency = 1 })
	FighterScene.tweenLater(STOP_AT, gray, 0.04, { BackgroundTransparency = 0.32 })
	FighterScene.after(holder, GO_AT, function()
		FighterScene.tween(gray, 0.2, { BackgroundTransparency = 1 })
	end)

	FighterScene.after(holder, STOP_AT, function()
		scene.word(middle - UDim2.fromScale(0, 0.42))
		for _, contact in contacts do
			contact.land()
		end
	end)
	-- The clock behind them.
	local dial = pieces.dial
	if dial then
		FighterScene.after(ground, STOP_AT - 0.06, function()
			local label = FighterScene.image("Dial", dial, 4, ground)
			label.Position = middle - UDim2.fromScale(0, 0.12)
			label.ImageTransparency = 0.1
			FighterScene.grow(label, 0.3, 1, 0.14, Enum.EasingStyle.Back)
			hand(label, 0.2, 0.034).Rotation = -60
			hand(label, 0.29, 0.026).Rotation = 60
			local second = hand(label, 0.34, 0.012)
			for index, at in TICKS do
				FighterScene.after(ground, at - STOP_AT + 0.06, function()
					FighterScene.tween(second, 0.07, { Rotation = 6 * index }, Enum.EasingStyle.Back)
				end)
			end
			FighterScene.after(ground, GO_AT - STOP_AT + 0.06, function()
				label:Destroy()
			end)
		end)
	end
	FighterScene.pop(holder, "Burst", pieces.burst, middle - UDim2.fromScale(0, 0.12), GO_AT, {
		from = 0.6,
		to = 1.2,
		time = 0.4,
		zIndex = 6,
	})
	for _, contact in contacts do
		local spot = contact.spot
		PetScene.popOn(holder, "Clock", pieces.clock, function()
			return FighterScene.on(spot, Vector2.new(0, 1.3))
		end, STOP_AT + 0.06, { from = 0.3, to = 1, time = GO_AT - STOP_AT, zIndex = 8 })
	end
end

return StopTheClock
