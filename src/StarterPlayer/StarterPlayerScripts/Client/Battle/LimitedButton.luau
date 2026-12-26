--!strict
-- The LIMITED EVENT! button on the right of the battle, there only while a limited event with a boss runs
-- (RaidsRules.eventBoss): the event's icon over turning rainbow rays, and how long is left. A tap opens the
-- event's screen, and a red dot says a quest there can be claimed. FREE HERO, whose place it takes, moves under it meanwhile (`onShown`). Its picture and letters
-- are 20% smaller than RECRUIT's (BattleLayout.SIDE_SCALE).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local RaidsRules = require(ReplicatedStorage.Features.Raids.RaidsRules)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)

-- The piece of gear each event's boss is known by.
local ICONS: { [string]: string } = { EmperorGodBoss = "MaskOfTheEmperorGod" }
-- Rainbows a second, and seconds between two hops.
local FLOW, HOP_EVERY = 0.3, 2.6
-- The button's height, as a share of the screen's.
local HEIGHT = 0.212 * BattleLayout.SIDE_SCALE

local LimitedButton = {}

-- The red dot on the one button there is, and whether it's lit (it may be told before it's made).
local dot: ImageLabel? = nil
local lit = false

-- Something in the event's screen can be claimed.
function LimitedButton.setNotify(waiting: boolean)
	lit = waiting
	if dot then
		dot.Visible = waiting
	end
end

local function picture(parent: Instance, name: string, image: string, x: number, y: number, size: number, z: number)
	local made = Theme.icon(name, image, at(x, y), at(size, size), parent, false)
	made.AnchorPoint = CENTER
	made.ZIndex = z
	return made
end

local function pulse(target: Instance, seconds: number, goal: { [string]: any }): Tween
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	return TweenService:Create(target, info, goal)
end

-- `onOpen` gets the event boss's id. `onShown` hears whether the button is there, once at the start and then
-- whenever that changes.
function LimitedButton.create(hud: Frame, onOpen: (bossId: string) -> (), onShown: (shown: boolean) -> ())
	-- Between the top right corner's rows (ADMIN is the lowest) and FREE HERO.
	local button = Instance.new("TextButton")
	button.Name = "LimitedEvent"
	button.BackgroundTransparency = 1
	button.Text = ""
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = at(BattleLayout.SIDE_WIDTH, HEIGHT)
	button.Position = at(0.99, 0.337)
	button.ZIndex = 6
	button.Visible = false
	button.Parent = hud

	local art = MoreKit.frame("Art", at(0.5, 0.5), at(1, 1), button, 1)
	art.AnchorPoint = CENTER
	local hop = Instance.new("UIScale")
	hop.Parent = art

	local scene = MoreKit.frame("Picture", at(0.5, 0.26), at(1, 1), art, 1)
	scene.AnchorPoint = CENTER
	scene.SizeConstraint = Enum.SizeConstraint.RelativeYY
	scene.Size = at(BattleLayout.SIDE_PICTURE / HEIGHT, BattleLayout.SIDE_PICTURE / HEIGHT)
	local glow = picture(scene, "Glow", "rbxasset://textures/glow.png", 0.5, 0.5, 3, 2)
	glow.ResampleMode = Enum.ResamplerMode.Default
	glow.ImageTransparency = 0
	local rays = picture(scene, "Rays", Icons.Pets.Sunburst, 0.5, 0.5, 2.3, 3)
	local halo = picture(scene, "Highlight", "rbxasset://textures/particles/sparkles_main.dds", 0.5, 0.5, 2.6, 4)
	halo.ResampleMode = Enum.ResamplerMode.Default
	-- The gear's picture fills its box, so it's a little smaller than the orb's.
	local icon = picture(scene, "Icon", "", 0.5, 0.5, 0.94, 6)
	local sparks = {
		picture(scene, "Spark", Icons.Spark, -0.03, 0.3, 0.28, 7),
		picture(scene, "Spark", Icons.Spark, 1.03, 0.13, 0.23, 7),
		picture(scene, "Spark", Icons.Spark, 1.07, 0.75, 0.18, 7),
	}

	local badge = picture(scene, "NotifyDot", Icons.NotifyBadge, 0.98, 0.02, 0.36, 11)
	badge.Visible = lit
	dot = badge

	local tall = BattleLayout.SIDE_TITLE / HEIGHT
	local limited = Theme.text("Limited", "LIMITED", C.White, at(0, 0.49), at(1, tall), art, {
		strokeThickness = 2.4,
		zIndex = 10,
	})
	limited.Rotation = -4
	local event = Theme.text("Event", "EVENT!", C.White, at(0, 0.65), at(1, tall), art, {
		strokeThickness = 2.2,
		zIndex = 10,
	})
	event.Rotation = -4
	-- A little bigger next to the rest, so it can be read on a phone.
	local plate = MoreKit.frame("Clock", at(0.06, 0.85), at(0.88, 0.165), art, 9)
	plate.BackgroundTransparency = 0
	plate.BackgroundColor3 = C.Ink
	Theme.corner(plate, 4)
	local rim = Theme.stroke(plate, C.White, 1.8)
	local clock = Theme.text("Left", "", C.White, at(0.03, 0.02), at(0.94, 0.96), plate, {
		strokeThickness = 1.2,
		zIndex = 10,
	})

	local rainbows = {
		Rainbow.paint(rays, 35),
		Rainbow.paint(limited),
		Rainbow.paint(event),
		Rainbow.paint(rim),
	}
	local loops = {
		pulse(icon, 0.85, { Position = at(0.5, 0.41), Rotation = -6 }),
		pulse(halo, 0.7, { Size = at(3.6, 3.6) }),
		pulse(sparks[1], 0.66, { ImageTransparency = 0.85 }),
		pulse(sparks[2], 0.9, { Size = at(0.4, 0.4) }),
		pulse(sparks[3], 0.78, { ImageTransparency = 0.8 }),
	}
	local up = TweenService:Create(hop, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1.14 })
	local down =
		TweenService:Create(hop, TweenInfo.new(0.55, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 })
	up.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			down:Play()
		end
	end)

	local phase, waited = 0, 0
	local moving: RBXScriptConnection? = nil
	local function step(dt: number)
		phase = (phase + dt * FLOW) % 1
		local flow = Rainbow.flow(phase)
		for _, gradient in rainbows do
			gradient.Color = flow
		end
		glow.ImageColor3 = Rainbow.color(phase)
		halo.ImageColor3 = Rainbow.color(phase + 0.5, 0.35)
		rays.Rotation = (rays.Rotation + dt * 26) % 360
		waited += dt
		if waited >= HOP_EVERY then
			waited = 0
			up:Play()
		end
	end

	local bossId: string? = nil
	local function show(id: string?)
		bossId = id
		local shown = id ~= nil
		button.Visible = shown
		if id then
			MenuKit.showGear(icon, ICONS[id] or "")
		end
		for _, tween in loops do
			if shown then
				tween:Play()
			else
				tween:Pause()
			end
		end
		if shown and not moving then
			moving = RunService.RenderStepped:Connect(step)
		elseif not shown and moving then
			moving:Disconnect()
			moving = nil
		end
		onShown(shown)
	end

	button.Activated:Connect(function()
		if bossId then
			SoundPlayer.play("ui_click")
			onOpen(bossId)
		end
	end)
	show(nil)
	task.spawn(function()
		while button.Parent do
			local boss = RaidsRules.eventBoss()
			local id = if boss then boss.id else nil
			if id ~= bossId then
				show(id)
			end
			if boss and boss.event then
				-- Its two biggest parts ("13D 06H"): all three were too small to read on a phone.
				local text = EventClock.text(EventClock.left(boss.event))
				clock.Text = text:match("^%S+ %S+") or text
			end
			task.wait(0.5)
		end
	end)
end

return LimitedButton
