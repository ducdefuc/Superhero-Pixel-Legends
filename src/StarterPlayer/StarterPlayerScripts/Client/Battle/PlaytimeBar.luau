--!strict
-- The playtime bar (docs/PLAYTIME.md): under the level box while Infinite runs, how long the player has
-- been in the game today out of RewardsConfig.PLAYTIME_GOAL, and the gems this day of the streak pays. A tap
-- opens the streak's window (PlaytimeMenu), as its PRESS ME! tag says. Full, it turns into a CLAIM button that
-- claims in the window; claimed, it says when the next day starts. It has the LIMITED rainbow, a breathing light,
-- a shine and a hopping gem so it stands out (owner, 2026-12-28: "it has to stick out more"); once claimed it's
-- plain and still. In the other modes the LEAVE row has this place (BattleHud.setModeBar), so the bar hides.
-- The server counts the time and pays (Server/Rewards/RewardsProgress); between its messages the bar runs
-- on by itself. With the 2x Playtime Streak pass every number here is doubled (Passes.playtimeGems).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local PlaytimeMenu = require(script.Parent.PlaytimeMenu)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local HopTag = require(script.Parent.Parent.UI.HopTag)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local GOAL = RewardsConfig.PLAYTIME_GOAL
local GOAL_HOURS = GOAL // 3600
local GEMS = RewardsConfig.PLAYTIME_GEMS

-- How often the time is written again.
local TICK = 0.5
-- Seconds between two asks for fresh numbers (the bar filled, or the day turned).
local ASK_GAP = 5
-- The CLAIM button's pulse.
local PULSE = 1.05
local PULSE_TIME = 0.55
-- Rainbows a second (LIMITED EVENT!'s), and how dark the fill's is, so the white time reads on it.
local FLOW = 0.3
local FILL_SHADE = Color3.fromRGB(176, 176, 176)
-- The shine crosses the bar in SHINE_TIME every SHINE_EVERY seconds, and the gem hops as it arrives.
local SHINE_EVERY, SHINE_TIME = 3, 0.7
local SHINE_WIDTH = 0.22
-- The light around the bar: its layers, how far each reaches past the last (a share of the bar's height),
-- how strong it is on average, how far that moves, and how fast.
local GLOW_LAYERS, GLOW_REACH = 4, 0.14
local GLOW_LIGHT, GLOW_SWING, GLOW_SPEED = 0.2, 0.12, 2.6
-- The tag is right of the bar, over the gem's edge, where there's room for a row PRESS_ROOM times the bar's width
-- before PAUSE. Elsewhere (phones) it hangs from the bar's lower corner, beside the line there, and is tall enough
-- for its words to take two lines.
local PRESS_BESIDE, PRESS_UNDER = UDim2.fromScale(1.15, 0.62), UDim2.fromScale(0.84, 1.28)
local PRESS_SIZE, PRESS_UNDER_SIZE = UDim2.fromScale(0.36, 0.62), UDim2.fromScale(0.38, 1.05)
local PRESS_ROOM = 1.36
local PRESS_TAG: HopTag.Look = {
	name = "PressMe",
	place = PRESS_BESIDE,
	size = PRESS_SIZE,
	tilt = -4,
	lines = { { text = "PRESS ME!", color = COLORS.White } },
}

type State = "Filling" | "Ready" | "Done"

-- Opens Roblox's purchase of a pass, and what it costs.
export type PassShop = {
	buy: (passId: string) -> (),
	price: (passId: string) -> number,
}

export type PlaytimeBar = {
	-- The player's latest numbers.
	setData: (view: PlayerDataTypes.PlayerView) -> (),
	place: (layout: BattleLayout.HudLayout) -> (),
}

local PlaytimeBar = {}

-- 150000 as "150K", 1000000 as "1M".
local function shortGems(gems: number): string
	return if gems >= 1000000 then `{gems / 1000000}M` else `{gems // 1000}K`
end

-- `modeBar` is the LEAVE row, `menuLayer` where the streak's window opens, `counter` the gems counter's icon the
-- claimed gems fly to. The window sells the 2x Playtime Streak pass through `shop`.
function PlaytimeBar.create(
	layer: Frame,
	modeBar: GuiObject,
	menuLayer: Frame,
	counter: GuiObject,
	shop: PassShop
): PlaytimeBar
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Rewards") :: RemoteEvent

	local root = Instance.new("Frame")
	root.Name = "PlaytimeBar"
	root.BackgroundTransparency = 1
	root.Visible = false
	-- Under the level box, so the light doesn't fall on it.
	root.ZIndex = 2
	root.Parent = layer

	local glow: { Frame } = {}
	for index = 1, GLOW_LAYERS do
		local light = Instance.new("Frame")
		light.Name = `Glow{index}`
		light.AnchorPoint = Vector2.new(0.5, 0.5)
		light.Position = UDim2.fromScale(0.5, 0.5)
		light.BorderSizePixel = 0
		light.ZIndex = 1
		light.Parent = root
		SuperheroTheme.corner(light, 3 + index * 2)
		table.insert(glow, light)
	end

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = root,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		zIndex = 3,
	})
	local goldRim = panel.rimGradient.Color
	local meter = SuperheroTheme.meter({
		name = "Time",
		position = UDim2.fromScale(0.03, 0.14),
		size = UDim2.fromScale(0.8, 0.72),
		parent = panel.body,
		fillLight = COLORS.Amber,
		fillMain = COLORS.AmberDeep,
		text = "",
		zIndex = 4,
	})
	if meter.label then
		meter.label.Position = UDim2.fromScale(0.03, 0.05)
		meter.label.Size = UDim2.fromScale(0.94, 0.9)
	end
	-- Slanted by its gradient: a turned frame wouldn't be clipped by the meter.
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = COLORS.White
	shine.BorderSizePixel = 0
	shine.Size = UDim2.fromScale(SHINE_WIDTH, 1)
	shine.Visible = false
	shine.ZIndex = 4
	shine.Parent = meter.track
	local shineFade = Instance.new("UIGradient")
	shineFade.Rotation = 20
	shineFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	shineFade.Parent = shine
	-- The prize, at the bar's end, bigger than the bar.
	local prize =
		SuperheroTheme.icon("Prize", UiIcons.Gem, UDim2.fromScale(0.925, 0.5), UDim2.fromScale(1.25, 1.25), root, true)
	prize.AnchorPoint = Vector2.new(0.5, 0.5)
	prize.SizeConstraint = Enum.SizeConstraint.RelativeYY
	prize.ZIndex = 5
	local prizeHop = Instance.new("UIScale")
	prizeHop.Parent = prize
	local hopUp = TweenService:Create(prizeHop, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1.3 })
	local hopDown = TweenService:Create(
		prizeHop,
		TweenInfo.new(0.55, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	hopUp.Completed:Connect(function(playback: Enum.PlaybackState)
		if playback == Enum.PlaybackState.Completed then
			hopDown:Play()
		end
	end)
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 6
	tap.Parent = root

	local claim = SuperheroTheme.arcadeButton({
		name = "Claim",
		text = "",
		position = UDim2.fromScale(0.5, 0.5),
		size = UDim2.fromScale(1, 1),
		anchor = Vector2.new(0.5, 0.5),
		parent = root,
		palette = SuperheroTheme.BUTTONS.Green,
		icon = UiIcons.Gem,
		zIndex = 6,
	})
	claim.root.Visible = false
	local claimScale = Instance.new("UIScale")
	claimScale.Parent = claim.root
	local pulse = TweenService:Create(
		claimScale,
		TweenInfo.new(PULSE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = PULSE }
	)

	local line = SuperheroTheme.text(
		"Line",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0, 1),
		UDim2.fromScale(1, 0),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 5 }
	)
	line.TextYAlignment = Enum.TextYAlignment.Top
	local lineRainbow = Rainbow.paint(line)
	local pressTag = HopTag.add(root, PRESS_TAG)

	local latest: PlayerDataTypes.RewardsView? = nil
	local passes: Passes.Owner? = nil
	-- os.clock() when `latest` came: the seconds since then are played too.
	local latestAt = 0
	-- Not before a new player has their team and their first mission done.
	local early = true
	local narrow = false
	-- The tag is beside the bar, not under it.
	local beside = true
	local state: State? = nil
	local nextAsk = 0
	-- A claim was asked for and not answered yet.
	local claiming = false
	local function askClaim()
		if not claiming then
			claiming = true
			SoundPlayer.play("ui_click")
			remote:FireServer("ClaimPlaytime")
		end
	end
	local menu = PlaytimeMenu.create(menuLayer, counter, askClaim, function()
		shop.buy("DoublePlaytime")
	end)

	local function setState(new: State)
		if new == state then
			return
		end
		state = new
		claim.root.Visible = new == "Ready"
		panel.root.Visible = new ~= "Ready"
		tap.Visible = new ~= "Ready"
		pressTag.root.Visible = new == "Filling"
		if new == "Ready" then
			pulse:Play()
		else
			pulse:Cancel()
			claimScale.Scale = 1
		end
		-- Claimed: gold and green, and nothing moves. Until then the colors are `animate`'s.
		local done = new == "Done"
		for _, light in glow do
			light.Visible = not done
		end
		shine.Visible = false
		prize.Visible = not narrow and new == "Filling"
		lineRainbow.Enabled = not done
		line.TextColor3 = if done then COLORS.GoldLight else COLORS.White
		meter.fill.BackgroundColor3 = if done then COLORS.White else FILL_SHADE
		meter.fillGradient.Rotation = if done then 90 else 0
		panel.rimGradient.Rotation = if done then 90 else 0
		if done then
			meter.setFillColor(COLORS.Emerald, COLORS.EmeraldDeep)
			panel.rimGradient.Color = goldRim
		end
	end

	-- The rainbow flows, the light breathes and the shine crosses, until the reward is claimed.
	local phase = 0
	local lastShine = 0
	local function animate(dt: number)
		if not root.Visible or state == nil or state == "Done" then
			return
		end
		phase = (phase + dt * FLOW) % 1
		local clock = os.clock()
		local flow = Rainbow.flow(phase)
		lineRainbow.Color = flow
		local tint = Rainbow.color(phase)
		local strength = GLOW_LIGHT + GLOW_SWING * math.sin(clock * GLOW_SPEED)
		for index, light in glow do
			light.BackgroundColor3 = tint
			light.BackgroundTransparency = 1 - strength * (1 - (index - 1) / GLOW_LAYERS)
		end
		if state ~= "Filling" then
			return
		end
		HopTag.step(pressTag, clock)
		meter.fillGradient.Color = flow
		panel.rimGradient.Color = flow
		local along = (clock % SHINE_EVERY) / SHINE_TIME
		shine.Visible = along < 1
		if along < 1 then
			shine.Position = UDim2.fromScale(-SHINE_WIDTH + along * (1 + SHINE_WIDTH), 0)
		elseif clock - lastShine > SHINE_EVERY * 0.9 then
			lastShine = clock
			hopUp:Play()
		end
	end

	local function draw()
		local view = latest
		root.Visible = view ~= nil and not early and not modeBar.Visible
		if view == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		local clock = os.clock()
		local played = math.min(view.playSeconds + math.max(clock - latestAt, 0), GOAL)
		-- The server has the say on a full bar and on a new day: ask it.
		local filled = played >= GOAL and not view.playReached
		if (filled or RewardsConfig.dayOf(now) > view.day) and clock >= nextAsk then
			nextAsk = clock + ASK_GAP
			remote:FireServer("Refresh")
		end

		local left = RewardsConfig.secondsToNextDay(now)
		local streak = view.playStreak
		local waiting = Passes.playtimeGems(passes, view.playGems)
		menu.show({
			played = played,
			reached = view.playReached,
			streak = streak,
			waiting = waiting,
			left = left,
			doubled = Passes.has(passes, "DoublePlaytime"),
			sealed = Passes.sealed(passes, "DoublePlaytime") > 0,
			price = shop.price("DoublePlaytime"),
		})
		if not root.Visible then
			return
		end
		local text = ""
		if waiting > 0 then
			setState("Ready")
			claim.setText(`CLAIM {if narrow then shortGems(waiting) else SuperheroTheme.withCommas(waiting)}`)
			line.Text = `{GOAL_HOURS} HOURS PLAYED!`
		elseif view.playReached then
			setState("Done")
			meter.setValue(1)
			text = "CLAIMED TODAY!"
			line.Text = `DAY {streak % #GEMS + 1} IN {MoreKit.duration(left)}`
		else
			setState("Filling")
			meter.setValue(played / GOAL)
			text = `{MoreKit.duration(played)} / {GOAL_HOURS}H`
			local gems = Passes.playtimeGems(passes, GEMS[streak])
			line.Text = `DAY {streak}: {if beside then `{SuperheroTheme.withCommas(gems)} GEMS` else shortGems(gems)}`
		end
		if meter.label then
			meter.label.Text = text
		end
	end

	tap.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		menu.open()
	end)
	claim.root.Activated:Connect(function()
		menu.open()
		askClaim()
	end)
	remote.OnClientEvent:Connect(function(kind: string, _: any, action: any)
		if action ~= "ClaimPlaytime" then
			return
		end
		claiming = false
		if kind == "Claimed" then
			SoundPlayer.play("reveal_collect")
			menu.paid()
		end
	end)
	modeBar:GetPropertyChangedSignal("Visible"):Connect(draw)
	RunService.RenderStepped:Connect(animate)

	task.spawn(function()
		while root.Parent do
			draw()
			task.wait(TICK)
		end
	end)

	return {
		setData = function(view: PlayerDataTypes.PlayerView)
			latest = view.rewards
			passes = view
			latestAt = os.clock()
			early = view.freeRecruits or view.firstMission ~= nil
			draw()
		end,
		place = function(layout: BattleLayout.HudLayout)
			local row = BattleLayout.underLevel(layout, layout.levelW)
			BattleLayout.put(root, row)
			local gap = math.max(3, math.round(layout.viewH * 0.008))
			line.Position = UDim2.fromOffset(0, row.h + gap)
			line.Size = UDim2.fromOffset(row.w, math.round(layout.viewH * 0.028))
			narrow = row.w < layout.levelW
			beside = BattleLayout.underLevel(layout, layout.levelW * PRESS_ROOM).w >= row.w * PRESS_ROOM - 1
			pressTag.root.Position = if beside then PRESS_BESIDE else PRESS_UNDER
			pressTag.root.Size = if beside then PRESS_SIZE else PRESS_UNDER_SIZE
			-- A tap on the tag or on the line counts too.
			tap.Size = UDim2.fromScale(if beside then PRESS_ROOM else 1, if beside then 1.5 else 1.8)
			for index, light in glow do
				local reach = math.round(row.h * GLOW_REACH * index) * 2
				light.Size = UDim2.new(1, reach, 1, reach)
			end
			-- On a phone the time needs all of the panel; the line under it names the gems.
			prize.Visible = not narrow and state == "Filling"
			meter.track.Position = if narrow then UDim2.fromScale(0.03, 0.05) else UDim2.fromScale(0.03, 0.14)
			meter.track.Size = if narrow then UDim2.fromScale(0.94, 0.9) else UDim2.fromScale(0.8, 0.72)
			draw()
		end,
	}
end

return PlaytimeBar
