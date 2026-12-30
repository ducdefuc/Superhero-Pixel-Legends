--!strict
-- The ROUTINES button on the right of the battle (docs/ROUTINES.md), under the LIMITED EVENT! button and over FREE HERO,
-- in their look: its picture, its name and the step the player is on. It glows while the day's routine isn't done, and has
-- the red dot while its gems wait. A tag jumps out beside it as a reminder: soon after joining and every
-- RoutinesConfig.REMIND_EVERY, and when a step is done, with what's next. It waits until nothing covers the battle. A tap
-- on either opens the window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RoutinesConfig = require(ReplicatedStorage.Features.Routines.RoutinesConfig)
local RoutinesRules = require(ReplicatedStorage.Features.Routines.RoutinesRules)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local ClearScreen = require(script.Parent.Parent.UI.ClearScreen)
local HopTag = require(script.Parent.Parent.UI.HopTag)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)
-- As a share of the screen's height; and its middle, where the LIMITED EVENT! button is when there's none and under it.
local HEIGHT = 0.186 * BattleLayout.SIDE_SCALE
local PLACE, LOW_PLACE = at(0.99, 0.335), at(0.99, 0.51)
local STEPS = #RoutinesConfig.STEPS
-- The reminder: how many seconds the screen has to be clear before one, and before the visit's first, where it stands and
-- how long it takes there from behind the button.
local CLEAR_FOR, FIRST = 1, 8
local TAG_HEIGHT, TAG_FROM, TAG_TIME = 0.4, at(0.1, 0.4), 0.35
-- It's as wide as its longer line needs, by the letter.
local TAG_HIGH, TAG_LETTER = 0.43, 0.12
local TAG: HopTag.Look = {
	name = "Reminder",
	place = TAG_FROM,
	size = at(1.44, TAG_HIGH),
	tilt = -3,
	lines = { { text = "", color = C.White }, { text = "", color = C.GoldLight } },
}

export type Button = {
	setData: (view: PlayerDataTypes.PlayerView) -> (),
	-- Under the LIMITED EVENT! button, while there is one.
	setLowered: (low: boolean) -> (),
}

local RoutinesButton = {}

local function pulse(target: Instance, seconds: number, goal: { [string]: any }): Tween
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	return TweenService:Create(target, info, goal)
end

local function picture(parent: Instance, name: string, image: string, x: number, y: number, size: number, z: number)
	local made = Theme.icon(name, image, at(x, y), at(size, size), parent, false)
	made.AnchorPoint = CENTER
	made.ZIndex = z
	return made
end

-- `layers`: the ones whose windows the reminder waits for.
function RoutinesButton.create(hud: Frame, layers: { Frame }, onOpen: () -> ()): Button
	local button = Instance.new("TextButton")
	button.Name = "Routines"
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
	local glow = picture(art, "Glow", "rbxasset://textures/glow.png", 0.5, 0.5, 2.9, 2)
	glow.ResampleMode = Enum.ResamplerMode.Default
	glow.ImageColor3 = C.Cyan
	local rays = picture(art, "Rays", Icons.Pets.Sunburst, 0.5, 0.5, 2.2, 3)
	rays.ImageColor3 = C.CyanLight
	rays.ImageTransparency = 0.4
	local icon = picture(art, "Icon", Icons.Routines.Icon, 0.5, 0.52, 1.06, 6)
	local spark = picture(art, "Spark", Icons.Spark, 1.03, 0.12, 0.26, 7)
	local dot = picture(art, "NotifyDot", Icons.NotifyBadge, 0.98, 0.04, 0.36, 11)
	dot.Visible = false
	local caption = Theme.text("Caption", "ROUTINES", C.CyanLight, at(0, across - 0.03), at(1, tall), button, {
		strokeThickness = 2.2,
		zIndex = 10,
	})
	caption.Rotation = -4
	local plate = MoreKit.frame("Step", at(0.06, 0.8), at(0.88, 0.2), button, 9)
	plate.BackgroundTransparency = 0
	plate.BackgroundColor3 = C.Ink
	Theme.corner(plate, 4)
	local rim = Theme.stroke(plate, C.CyanLight, 1.8)
	local step = Theme.text("Text", "", C.White, at(0.04, 0.04), at(0.92, 0.92), plate, {
		strokeThickness = 1.2,
		zIndex = 10,
	})
	local spin = TweenService:Create(
		rays,
		TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	local loops = {
		spin,
		pulse(glow, 0.85, { ImageTransparency = 0.45 }),
		pulse(icon, 0.85, { Position = at(0.5, 0.43), Rotation = -6 }),
		pulse(spark, 0.66, { ImageTransparency = 0.85 }),
	}

	local tag = HopTag.add(button, TAG)
	tag.root.Visible = false
	tag.root.ZIndex = 5
	local tagTap = Instance.new("TextButton")
	tagTap.Name = "Tap"
	tagTap.Text = ""
	tagTap.BackgroundTransparency = 1
	tagTap.Size = at(1, 1)
	tagTap.ZIndex = 5
	tagTap.Visible = false
	tagTap.Parent = tag.root

	local save = RoutinesRules.newSave()
	local glowing = false
	-- os.clock() of the next reminder, and when the one that shows goes; and its frames.
	local nextAt, goneAt = math.huge, 0
	local tagPlace = TAG_FROM
	local moving: RBXScriptConnection? = nil
	-- Goes up with each one that's told to come, so that only the last of them does.
	local asked = 0

	local function hideTag()
		if moving then
			moving:Disconnect()
			moving = nil
			tag.root.Visible = false
		end
	end
	local function say(top: string, under: string)
		local now = os.clock()
		nextAt, goneAt = now + RoutinesConfig.REMIND_EVERY, now + RoutinesConfig.REMIND_TIME
		tag.lines[1].Text, tag.lines[2].Text = top, under
		local wide = math.max(#top, #under) * TAG_LETTER
		tagPlace = at(-0.02 - wide / 2, TAG_HEIGHT)
		tag.root.Size = at(wide, TAG_HIGH)
		tag.root.Position = TAG_FROM
		tag.root.Visible = true
		tagTap.Visible = false
		TweenService:Create(tag.root, TweenInfo.new(TAG_TIME, Enum.EasingStyle.Back), { Position = tagPlace }):Play()
		if moving then
			return
		end
		moving = RunService.RenderStepped:Connect(function()
			local clock = os.clock()
			HopTag.step(tag, clock)
			local left = goneAt - clock
			-- Only while it stands: on its way over the button it would swallow a tap on that.
			tagTap.Visible = left > TAG_TIME and left < RoutinesConfig.REMIND_TIME - TAG_TIME
			if left <= 0 then
				hideTag()
			elseif left < TAG_TIME then
				tag.root.Position = TAG_FROM:Lerp(tagPlace, left / TAG_TIME)
			end
		end)
	end
	-- The reminder once the screen has been clear for `clear` seconds, with `news` over what's next. Nothing if there's
	-- nothing left to do.
	local function remind(clear: number, news: string?)
		asked += 1
		local this = asked
		nextAt = os.clock() + RoutinesConfig.REMIND_EVERY
		task.spawn(function()
			ClearScreen.wait(layers, clear)
			local current = RoutinesRules.current(save)
			if this ~= asked or not button.Visible then
				return
			elseif save.waiting > 0 then
				say(news or "ROUTINE DONE!", "CLAIM YOUR GEMS!")
			elseif current then
				say(news or "DO YOUR ROUTINE!", `{if save.done == 0 then "START" else "NEXT"}: {current.name}`)
			else
				return
			end
			if news then
				SoundPlayer.play("reveal_star_pop")
			end
		end)
	end

	local function today(from: PlayerDataTypes.RoutineSave): PlayerDataTypes.RoutineSave
		return RoutinesRules.on(from, RewardsConfig.dayOf(workspace:GetServerTimeNow()))
	end
	local function paint()
		local waiting, done = save.waiting > 0, RoutinesRules.isDone(save)
		dot.Visible = waiting
		step.Text = if waiting then "CLAIM!" elseif done then "DONE" else `STEP {save.done + 1}/{STEPS}`
		step.TextColor3 = if waiting then C.GoldLight elseif done then C.EmeraldLight else C.White
		rim.Color = if waiting then C.Gold elseif done then C.EmeraldLight else C.CyanLight
		-- Once the day's gems are taken it rests.
		local shine = button.Visible and (waiting or not done)
		glow.Visible, rays.Visible, spark.Visible = shine, shine, shine
		if shine ~= glowing then
			glowing = shine
			for _, tween in loops do
				if shine then
					tween:Play()
				else
					tween:Pause()
				end
			end
		end
	end

	local function open()
		SoundPlayer.play("ui_click")
		asked += 1
		hideTag()
		onOpen()
	end
	button.Activated:Connect(open)
	tagTap.Activated:Connect(open)
	task.spawn(function()
		while button.Parent do
			task.wait(1)
			if button.Visible then
				local fresh = today(save)
				if fresh ~= save then
					save = fresh
					paint()
					remind(CLEAR_FOR)
				elseif os.clock() >= nextAt then
					remind(CLEAR_FOR)
				end
			end
		end
	end)

	return {
		setData = function(new: PlayerDataTypes.PlayerView)
			local shown, before = button.Visible, save
			save = today(new.routine)
			-- A new player has their first heroes and their first mission to do.
			button.Visible = not (new.freeRecruits or new.firstMission)
			paint()
			if not button.Visible then
				return
			elseif not shown then
				remind(FIRST)
			elseif save.day == before.day and save.done > before.done then
				remind(CLEAR_FOR, if RoutinesRules.isDone(save) then "ROUTINE DONE!" else `STEP {save.done} DONE!`)
			elseif save.waiting > before.waiting then
				remind(CLEAR_FOR, "EXTRA STEP DONE!")
			elseif save.waiting < before.waiting then
				hideTag()
			end
		end,
		setLowered = function(low: boolean)
			button.Position = if low then LOW_PLACE else PLACE
		end,
	}
end

return RoutinesButton
