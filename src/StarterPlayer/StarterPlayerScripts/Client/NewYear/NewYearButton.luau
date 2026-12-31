--!strict
-- The NEW YEAR button on the right of the battle (docs/NEW_YEAR_EVENT.md), there while the event runs: its picture with
-- little fireworks going off around it, and how long is left. A tag says that the first fireworks are free until they're
-- taken, and the red dot that as many wait as there can be. It stands under LIMITED EVENT! and ROUTINES, in their size;
-- FREE HERO, whose place it takes, goes left of LIMITED EVENT! meanwhile (owner, 2026-12-31).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local NewYearConfig = require(ReplicatedStorage.Features.Events.NewYearConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.Parent.Battle.BattleLayout)
local FireworkSky = require(script.Parent.FireworkSky)
local HopTag = require(script.Parent.Parent.UI.HopTag)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)
local HEIGHT = 0.186 * BattleLayout.SIDE_SCALE
-- Its middle, under ROUTINES (RoutinesButton): without a LIMITED EVENT! button over that, and with one.
local PLACE, LOW_PLACE = at(0.99, 0.513), at(0.99, 0.688)
-- The little fireworks: seconds between two, and how long one takes. A burst's picture has 4 x 4 frames.
local BURST_EVERY, BURST_TIME = 0.7, 1.05
local CELL, GRID = 200, 4
local KINDS = { "peony", "crown", "ring", "star" }

export type Button = {
	setData: (view: PlayerDataTypes.PlayerView) -> (),
	-- ROUTINES is under a LIMITED EVENT! button, while there is one.
	setLowered: (low: boolean) -> (),
}

local NewYearButton = {}

local rng = Random.new()

-- `onShown`: it's there now, or no longer.
function NewYearButton.create(hud: Frame, onOpen: () -> (), onShown: (shown: boolean) -> ()): Button
	local button = Instance.new("TextButton")
	button.Name = "NewYear"
	button.BackgroundTransparency = 1
	button.Text = ""
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = at(BattleLayout.SIDE_WIDTH, HEIGHT)
	button.Position = PLACE
	button.ZIndex = 6
	button.Visible = false
	button.Parent = hud

	local tall = BattleLayout.SIDE_TITLE / HEIGHT
	local across = BattleLayout.SIDE_PICTURE / HEIGHT
	local art = MoreKit.frame("Art", at(0.5, across / 2), at(across, across), button, 1)
	art.AnchorPoint = CENTER
	art.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local function picture(name: string, image: string, x: number, y: number, size: number, z: number): ImageLabel
		local made = Theme.icon(name, image, at(x, y), at(size, size), art, false)
		made.AnchorPoint = CENTER
		made.ZIndex = z
		return made
	end
	local glow = picture("Glow", "rbxasset://textures/glow.png", 0.5, 0.5, 2.9, 2)
	glow.ResampleMode = Enum.ResamplerMode.Default
	glow.ImageColor3 = C.Purple
	local icon = picture("Icon", Icons.NewYear.Button, 0.5, 0.47, 1.5, 6)
	local dot = picture("NotifyDot", Icons.NotifyBadge, 0.98, 0.04, 0.36, 11)
	dot.Visible = false
	type Spark = { color: ImageLabel, hot: ImageLabel, age: number }
	local bursts: { Spark } = {}
	for index = 1, 3 do
		local color = picture("Burst", "", 0.5, 0.5, 1, 3)
		local hot = picture("Hot", "", 0.5, 0.5, 1, 4)
		for _, label in { color, hot } do
			label.ImageRectSize = Vector2.new(CELL, CELL)
			label.Visible = false
		end
		bursts[index] = { color = color, hot = hot, age = BURST_TIME }
	end

	local caption = Theme.text("Caption", "NEW YEAR", C.GoldLight, at(0, across - 0.055), at(1, tall), button, {
		strokeThickness = 2.2,
		zIndex = 10,
	})
	caption.Rotation = -4
	local plate = MoreKit.frame("Clock", at(0.06, 0.8), at(0.88, 0.2), button, 9)
	plate.BackgroundTransparency = 0
	plate.BackgroundColor3 = C.Ink
	Theme.corner(plate, 4)
	Theme.stroke(plate, C.Gold, 1.8)
	local clock = Theme.text("Left", "", C.White, at(0.04, 0.04), at(0.92, 0.92), plate, {
		strokeThickness = 1.2,
		zIndex = 10,
	})
	local tag = HopTag.add(button, {
		name = "Free",
		place = at(-0.36, 0.36),
		size = at(0.86, 0.4),
		tilt = -5,
		lines = {
			{ text = `{NewYearConfig.START} FREE`, color = C.GoldLight },
			{ text = "FIREWORKS!", color = C.White },
		},
	})
	tag.root.Visible = false
	local tagTap = Instance.new("TextButton")
	tagTap.Name = "Tap"
	tagTap.Text = ""
	tagTap.BackgroundTransparency = 1
	tagTap.Size = at(1, 1)
	tagTap.ZIndex = 5
	tagTap.Parent = tag.root

	local info = TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local bob = TweenService:Create(icon, info, { Position = at(0.5, 0.38), Rotation = -6 })
	local elapsed, nextAt, turn = 0, 0, 0
	local moving: RBXScriptConnection? = nil
	local function step(dt: number)
		elapsed += dt
		if elapsed >= nextAt then
			nextAt = elapsed + BURST_EVERY
			turn = turn % #bursts + 1
			local burst = bursts[turn]
			local kind = KINDS[rng:NextInteger(1, #KINDS)]
			local place = at(rng:NextNumber(0, 1), rng:NextNumber(-0.05, 0.6))
			local size = rng:NextNumber(0.9, 1.3)
			burst.age = 0
			burst.color.Image, burst.hot.Image = Icons.NewYear.Bursts[kind], Icons.NewYear.Sparks[kind]
			burst.color.ImageColor3 = FireworkSky.COLORS[rng:NextInteger(1, #FireworkSky.COLORS)]
			for _, label in { burst.color, burst.hot } do
				label.Position = place
				label.Size = at(size, size)
			end
		end
		for _, burst in bursts do
			burst.age += dt
			local frame = math.floor(burst.age / BURST_TIME * GRID * GRID)
			local shown = frame < GRID * GRID
			burst.color.Visible, burst.hot.Visible = shown, shown
			if shown then
				local corner = Vector2.new(frame % GRID * CELL, frame // GRID * CELL)
				burst.color.ImageRectOffset, burst.hot.ImageRectOffset = corner, corner
			end
		end
		glow.ImageTransparency = 0.25 + 0.15 * math.sin(elapsed * 3)
		if tag.root.Visible then
			HopTag.step(tag, os.clock())
		end
	end

	local save: PlayerDataTypes.NewYearView? = nil
	local function paint()
		local own = save
		local shown = own ~= nil and NewYearConfig.on()
		if own and shown then
			local free = own.free
			if own.entered then
				free = NewYearConfig.refill(own.free, own.at, workspace:GetServerTimeNow())
			end
			dot.Visible = own.entered and free >= NewYearConfig.FULL
			tag.root.Visible = not own.entered
			clock.Text = EventClock.short(EventClock.left(NewYearConfig.EVENT))
		end
		if shown == button.Visible then
			return
		end
		button.Visible = shown
		onShown(shown)
		if shown then
			bob:Play()
			moving = RunService.RenderStepped:Connect(step)
		else
			bob:Pause()
			if moving then
				moving:Disconnect()
				moving = nil
			end
		end
	end
	local function open()
		SoundPlayer.play("ui_click")
		onOpen()
	end
	button.Activated:Connect(open)
	tagTap.Activated:Connect(open)
	task.spawn(function()
		while button.Parent do
			paint()
			task.wait(0.5)
		end
	end)

	return {
		setData = function(view: PlayerDataTypes.PlayerView)
			-- A new player has their first heroes and their first mission to do.
			save = if view.freeRecruits or view.firstMission then nil else view.newYear
			paint()
		end,
		setLowered = function(low: boolean)
			button.Position = if low then LOW_PLACE else PLACE
		end,
	}
end

return NewYearButton
