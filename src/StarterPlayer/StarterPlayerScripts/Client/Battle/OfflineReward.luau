--!strict
-- "WELCOME BACK!": the gems the team earned while the player was away (PlayerDataConfig.offlineGems),
-- in a window over the battle: a pile of gems that grows with the time away, the team that earned
-- them, how full the 48 hours got, the rate and any boost. The server has already paid the gems by the
-- time this opens, so COLLECT (or closing it any other way) only sends them flying to the counter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale

-- The pile's rows by hours away: one gem, then a pyramid of 3, 6 and 10.
local PILE_ROWS =
	{ { hours = 24, rows = 4 }, { hours = 8, rows = 3 }, { hours = 1, rows = 2 }, { hours = 0, rows = 1 } }
-- A gem's size in the pile's square by how many rows there are, so every pile fills the card.
local GEM_SIZE = { 0.62, 0.44, 0.35, 0.29 }
local COUNT_TIME = 1.1
local COUNT_CLINKS = 7
local FLYING_GEMS = 9
-- Over the menus' own windows, as the result screens are.
local Z_INDEX = 80

local OfflineReward = {}

local function awayText(seconds: number): string
	local hours = seconds // 3600
	local minutes = (seconds % 3600) // 60
	return if hours > 0 then `{hours}H {minutes}M` else `{minutes}M`
end

local function centered(image: ImageLabel, zIndex: number): ImageLabel
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.ZIndex = zIndex
	return image
end

-- The left card: the gem pile on its sunburst, over the team that earned it. Returns the pile's
-- square, each gem's scale (top gem last) and the tweens that keep the card moving.
local function buildCard(body: Frame, view: PlayerDataTypes.PlayerView, hours: number): (Frame, { UIScale }, { Tween })
	local loops: { Tween } = {}
	local card = Kit.frame("Haul", C.White, at(0.005, 0.035), at(0.39, 0.735), body)
	card.ZIndex = 6
	card.ClipsDescendants = true
	Theme.gradient(card, C.CobaltDeep, C.Inset, 90)
	Theme.stroke(card, C.Gold, 2)

	local stage = Kit.frame("Pile", C.White, at(0.5, 0.36), at(0.66, 0.66), card)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stage.BackgroundTransparency = 1
	stage.ZIndex = 7

	local rays = centered(Theme.icon("Rays", Icons.Pets.Sunburst, at(0.5, 0.5), at(1.45, 1.45), stage), 1)
	rays.ImageColor3 = C.Cyan
	rays.ImageTransparency = 0.55
	table.insert(
		loops,
		TweenService:Create(
			rays,
			TweenInfo.new(26, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		)
	)

	local rows = 1
	for _, step in PILE_ROWS do
		if hours >= step.hours then
			rows = step.rows
			break
		end
	end
	local size = GEM_SIZE[rows]
	local across, down = size * 0.84, size * 0.62
	local scales: { UIScale } = {}
	-- Bottom row first, so the pile builds upwards; lower rows stand in front.
	for row = rows, 1, -1 do
		for column = 1, row do
			local x = 0.5 + (column - (row + 1) / 2) * across
			local y = 0.5 + (row - (rows + 1) / 2) * down
			local gem = centered(Theme.icon("Gem", Icons.Gem, at(x, y), at(size, size), stage), 2 + row)
			local scale = Instance.new("UIScale")
			scale.Parent = gem
			table.insert(scales, scale)
		end
	end

	for index, spot in
		{ Vector2.new(0.04, 0.24), Vector2.new(0.95, 0.14), Vector2.new(1.02, 0.72), Vector2.new(-0.03, 0.8) }
	do
		local width = if index % 2 == 0 then 0.13 else 0.09
		local spark = centered(Theme.icon("Spark", Icons.Spark, at(spot.X, spot.Y), at(width, width), stage), 8)
		local blink = TweenInfo.new(0.6 + index * 0.13, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		table.insert(loops, TweenService:Create(spark, blink, { ImageTransparency = 0.85 }))
	end

	-- The team's faces along the bottom, centered whatever its size.
	local plate = Kit.frame("Team", C.Ink, at(0, 0.745), at(1, 0.255), card)
	plate.BackgroundTransparency = 0.35
	plate.ZIndex = 8
	local members = TeamSlots.members(view.team)
	for index, heroId in members do
		local hero = view.heroes[heroId]
		local badge = Kit.heroBadge(
			plate,
			at(0.5 + (index - (#members + 1) / 2) * 0.225 + 0.0975, 0.12),
			at(0.195, 0.195),
			9,
			C.Gold
		)
		Kit.showHeroBadge(badge, heroId, hero ~= nil and hero.ascended == true)
	end
	return stage, scales, loops
end

-- Gems burst out of the pile and fly to the gems counter, clinking as they land.
local function flyGems(layer: Frame, from: Vector2, target: GuiObject)
	local origin, size = layer.AbsolutePosition, layer.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local goal = target.AbsolutePosition + target.AbsoluteSize / 2
	local function place(point: Vector2): UDim2
		return at((point.X - origin.X) / size.X, (point.Y - origin.Y) / size.Y)
	end
	for index = 1, FLYING_GEMS do
		local gem = centered(Theme.icon("FlyingGem", Icons.Gem, place(from), at(0.05, 0.07), layer), Z_INDEX + 1)
		local angle = index / FLYING_GEMS * math.pi * 2
		local spread = Vector2.new(math.cos(angle), math.sin(angle)) * size.Y * 0.11
		TweenService:Create(gem, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Position = place(from + spread) }):Play()
		task.delay(0.22 + index * 0.045, function()
			local flight = TweenService:Create(
				gem,
				TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = place(goal), Size = at(0.022, 0.032) }
			)
			flight.Completed:Once(function()
				gem:Destroy()
				if index % 3 == 1 then
					Sound.play("prog_gems_clink", { volume = 0.6, pitch = 1 + index * 0.04 })
				end
			end)
			flight:Play()
		end)
	end
end

-- Waits for the loading screen to lift, so the count-up isn't played behind it.
local function untilLoaded()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	while playerGui:FindFirstChild("LoadingCover") or playerGui:FindFirstChild("LoadingSky") do
		task.wait()
	end
end

-- Opens the window for `gems` earned over `seconds` away (both from the server). The gems fly to
-- `counter`, the gems counter's icon, when it closes.
function OfflineReward.show(
	layer: Frame,
	counter: GuiObject?,
	view: PlayerDataTypes.PlayerView,
	gems: number,
	seconds: number
)
	local most = PlayerDataConfig.OFFLINE_MAX_HOURS
	local hours = seconds / 3600
	local full = hours >= most

	local modal =
		Theme.modal({ name = "OfflineReward", title = "WELCOME BACK!", parent = layer, size = at(0.76, 0.73) })
	modal.shade.ZIndex = Z_INDEX
	Theme.cardBevel(modal.panel.root, Icons.Slices.Raid.Gold, 8, 0.7)
	local body = modal.content
	local stage, scales, loops = buildCard(body, view, hours)

	local left = { align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	local right = { align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 6 }
	Theme.text("Lead", "YOUR TEAM KEPT FIGHTING!", C.OffWhite, at(0.425, 0.035), at(0.565, 0.075), body, left)

	local plate = Kit.frame("Amount", C.White, at(0.425, 0.14), at(0.57, 0.235), body)
	plate.ZIndex = 6
	Theme.gradient(plate, C.Inset:Lerp(C.Cyan, 0.3), C.Track, 90)
	Theme.stroke(plate, C.Cyan, 2)
	local plateGem = centered(Theme.icon("Gem", Icons.Gem, at(0.13, 0.5), at(0.72, 0.72), plate), 7)
	plateGem.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local amount = Theme.text(
		"Count",
		`+{Theme.withCommas(gems)}`,
		C.GoldLight,
		at(0.25, 0.14),
		at(0.71, 0.72),
		plate,
		{ strokeThickness = 2.6, zIndex = 7 }
	)

	Theme.text("Away", `AWAY {awayText(seconds)}`, C.CyanLight, at(0.425, 0.415), at(0.33, 0.065), body, left)
	Theme.text(
		"Most",
		if full then "FULL!" else `MAX {most}H`,
		if full then C.AmberLight else C.Muted,
		at(0.765, 0.415),
		at(0.23, 0.065),
		body,
		right
	)
	local meter = Theme.meter({
		name = "Time",
		parent = body,
		position = at(0.425, 0.495),
		size = at(0.57, 0.06),
		fillLight = if full then C.AmberLight else C.CyanLight,
		fillMain = if full then C.Amber else C.Cyan,
		zIndex = 6,
	})

	local perHour = Theme.withCommas(math.round(gems / math.max(hours, 1 / 60)))
	ResultKit.tile(body, "Rate", at(0.425, 0.6), at(0.277, 0.17), Icons.Gem, "PER HOUR", perHour, C.CyanLight)
	local times = Passes.gemTimes(view)
	if times > 1 then
		local boost = `x{math.floor(times * 100 + 0.5) / 100}`
		ResultKit.tile(body, "Boost", at(0.718, 0.6), at(0.277, 0.17), Icons.Spark, "GEM BOOST", boost, C.GoldLight)
	else
		local best = tostring(view.bestWave)
		ResultKit.tile(body, "Best", at(0.718, 0.6), at(0.277, 0.17), Icons.Star, "BEST WAVE", best, C.GoldLight)
	end

	Theme.text(
		"Hint",
		if full
			then `{most} HOURS IS THE MOST.\nCOME BACK SOONER NEXT TIME!`
			else "A HIGHER BEST WAVE EARNS\nMORE GEMS WHILE YOU'RE AWAY",
		C.SteelLight,
		at(0.005, 0.825),
		at(0.39, 0.125),
		body,
		{ strokeThickness = 1.2, zIndex = 6 }
	)
	local collect = ResultKit.button(body, "Collect", "COLLECT", 0.425, 0.8, 0.57, 0.18, Theme.PALETTES.AutoOn)

	local open = true
	local function close()
		if not open then
			return
		end
		open = false
		local from = stage.AbsolutePosition + stage.AbsoluteSize / 2
		for _, loop in loops do
			loop:Cancel()
		end
		modal.shade:Destroy()
		Sound.play("reveal_collect")
		if counter then
			flyGems(layer, from, counter)
		end
	end
	collect.root.Activated:Connect(close)
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	-- Shown whole at once: the loading screen waits for the pictures it can see (UI/FirstScreen).
	modal.shade.Visible = true

	task.spawn(function()
		untilLoaded()
		if not open then
			return
		end
		Sound.play("ui_modal_open")
		for _, loop in loops do
			loop:Play()
		end
		modal.panelScale.Scale = 0.88
		TweenService:Create(modal.panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		for index, scale in scales do
			scale.Scale = 0
			local pop =
				TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12 + index * 0.05)
			TweenService:Create(scale, pop, { Scale = 1 }):Play()
		end
		meter.setValue(0)
		meter.setValue(hours / most, COUNT_TIME)

		local started = os.clock()
		local clinks = 0
		while open do
			local t = math.min((os.clock() - started) / COUNT_TIME, 1)
			amount.Text = `+{Theme.withCommas(math.floor(gems * (1 - (1 - t) ^ 3)))}`
			if t * COUNT_CLINKS > clinks then
				clinks += 1
				Sound.play("prog_gems_clink", { volume = 0.5, pitch = 0.9 + clinks * 0.05 })
			end
			if t >= 1 then
				Sound.play("battle_drop_special", { volume = 0.8 })
				break
			end
			task.wait()
		end
	end)
end

return OfflineReward
