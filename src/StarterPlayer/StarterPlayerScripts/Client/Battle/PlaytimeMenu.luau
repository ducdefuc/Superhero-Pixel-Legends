--!strict
-- PLAYTIME STREAK (docs/PLAYTIME.md): the window behind the playtime bar. Its seven days are steps that climb with
-- what they pay: the claimed ones have a check, today's is in the rainbow. Under them is today's bar, or CLAIM when
-- gems wait, and the three rules. Over the steps the 2x Playtime Streak pass is sold; with it they show what it
-- makes of them. The bar (PlaytimeBar) counts the time, tells the window what to show and claims.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local GemFlight = require(script.Parent.Parent.UI.GemFlight)
local HopTag = require(script.Parent.Parent.UI.HopTag)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local GOAL = RewardsConfig.PLAYTIME_GOAL
local GEMS = RewardsConfig.PLAYTIME_GEMS
local DAYS = #GEMS
local scale = UDim2.fromScale

-- The steps, as shares of the window: the floor they stand on, the first and last one's height, the gap between
-- two, and how much wider the last is.
local FLOOR = 0.655
local LOWEST, HIGHEST = 0.34, 0.63
local GAP, LAST_WIDER = 0.01, 1.3
-- Each step's gems, in rows from the top.
local PILES = { { 1 }, { 2 }, { 1, 2 }, { 2, 3 }, { 1, 2, 3 }, { 2, 3, 4 }, { 1, 2, 3, 4 } }
-- A gem in the pile's square, and the way to the next one beside it and above it.
local GEM_SIZE, GEM_X, GEM_Y = 0.37, 0.21, 0.19
-- Rainbows a second, and how dark the bar's is, so the white words read on it (the playtime bar's own).
local FLOW = 0.3
local FILL_SHADE = Color3.fromRGB(176, 176, 176)
local RAYS_SPEED = 14
-- How see-through the rainbow behind today's gems is, and how wide the edge around its step.
local LIT, EDGE = 0.72, 4
-- The 2x Playtime Streak pass's button, over the steps of days 3 and 4.
local DOUBLE_PLACE, DOUBLE_SIZE = scale(0.32, 0), scale(0.22, 0.118)

export type Numbers = {
	-- Seconds played today, whether that filled the bar, today's day of the streak, and the gems to claim.
	played: number,
	reached: boolean,
	streak: number,
	waiting: number,
	-- Seconds until the next day.
	left: number,
	-- Whether the player has the 2x Playtime Streak pass (`waiting` counts it already), whether a sealed one waits in the
	-- BAG, and what it costs.
	doubled: boolean,
	sealed: boolean,
	price: number,
}

type Step = {
	card: Frame,
	pay: TextLabel,
	gems: { ImageLabel },
	check: ImageLabel,
	checkPop: UIScale,
	-- Today's look: the rainbow on its trim, its edge and behind its gems, and the tag.
	lit: Frame,
	edge: UIStroke,
	rainbows: { UIGradient },
	today: HopTag.Tag,
	-- What it shows now; nil before the first time.
	done: boolean?,
}

export type PlaytimeMenu = {
	open: () -> (),
	close: () -> (),
	-- What the window shows from now on.
	show: (numbers: Numbers) -> (),
	-- The claim was paid: its gems fly to the counter.
	paid: () -> (),
}

local PlaytimeMenu = {}

local current: PlaytimeMenu? = nil

local function center(image: ImageLabel, zIndex: number): ImageLabel
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.ZIndex = zIndex
	return image
end

local function buildStep(parent: Frame, day: number, x: number, width: number): Step
	local height = LOWEST + (HIGHEST - LOWEST) * (day - 1) / (DAYS - 1)
	local last = day == DAYS
	local card, edge = MoreKit.card(`Day{day}`, scale(x, FLOOR - height), scale(width, height), parent, 6)
	edge.Color = COLORS.White
	local lit = MoreKit.frame("Lit", scale(0, 0), scale(1, 1), card, 1)
	lit.BackgroundColor3 = COLORS.White
	lit.BackgroundTransparency = LIT
	SuperheroTheme.corner(lit, 3)

	if last then
		local back = MoreKit.frame("Back", scale(0, 0), scale(1, 1), card, 1)
		back.ClipsDescendants = true
		local rays = center(SuperheroTheme.icon("Rays", UiIcons.Pets.Sunburst, scale(0.5, 0.58), scale(2, 2), back), 1)
		rays.ImageColor3 = COLORS.Gold
		rays.ImageTransparency = 0.55
	end

	-- The words are as tall on every step, whatever the step's height.
	SuperheroTheme.text(
		"Day",
		`DAY {day}`,
		if last then COLORS.GoldLight else COLORS.White,
		scale(0.08, 0.03 / height),
		scale(0.84, 0.05 / height),
		card,
		{ strokeThickness = 1.8, zIndex = 5 }
	)
	local pay = SuperheroTheme.text(
		"Gems",
		"",
		COLORS.GoldLight,
		scale(0.05, 1 - 0.073 / height),
		scale(0.9, 0.055 / height),
		card,
		{ strokeThickness = 1.8, zIndex = 5 }
	)

	local pile = MoreKit.frame("Pile", scale(0.5, 1 - 0.08 / height), scale(0.86, 0.86), card, 3)
	pile.AnchorPoint = Vector2.new(0.5, 1)
	pile.SizeConstraint = Enum.SizeConstraint.RelativeXX
	local gems = {}
	local rows = PILES[day]
	for row, count in rows do
		local y = 1 - GEM_SIZE / 2 - (#rows - row) * GEM_Y
		for index = 1, count do
			local at = scale(0.5 + (index - (count + 1) / 2) * GEM_X, y)
			local gem = SuperheroTheme.icon("Gem", UiIcons.Gem, at, scale(GEM_SIZE, GEM_SIZE), pile)
			table.insert(gems, center(gem, row))
		end
	end

	local check = center(
		SuperheroTheme.icon("Check", UiIcons.Check, scale(0.5, 1 - 0.19 / height), scale(0.8, 0.22 / height), card),
		6
	)
	local checkPop = Instance.new("UIScale")
	checkPop.Parent = check

	local trim = card:FindFirstChild("Bevel") :: ImageLabel
	return {
		card = card,
		pay = pay,
		gems = gems,
		check = check,
		checkPop = checkPop,
		lit = lit,
		edge = edge,
		rainbows = { Rainbow.paint(trim), Rainbow.paint(edge), Rainbow.paint(lit) },
		today = HopTag.add(card, {
			name = "Today",
			place = scale(0.5, -0.012 / height),
			size = scale(0.86, 0.066 / height),
			tilt = -3,
			lines = { { text = "TODAY", color = COLORS.White } },
		}),
		done = nil,
	}
end

-- One of the rules along the bottom: its picture (or a short word in its place) and two lines.
local function buildRule(parent: Frame, index: number, icon: string?, word: string?, lines: { string })
	local width = (1 - 2 * GAP) / 3
	local plate =
		MoreKit.plate(`Rule{index}`, scale((index - 1) * (width + GAP), 0.835), scale(width, 0.155), parent, 6)
	if icon then
		center(SuperheroTheme.icon("Icon", icon, scale(0.13, 0.5), scale(0.2, 0.74), plate), 2)
	elseif word then
		SuperheroTheme.text("Word", word, COLORS.CrimsonLight, scale(0.03, 0.14), scale(0.2, 0.72), plate, {
			strokeThickness = 2.2,
			zIndex = 2,
		})
	end
	for line, text in lines do
		SuperheroTheme.text(
			`Line{line}`,
			text,
			if line == 1 then COLORS.White else COLORS.GoldLight,
			scale(0.26, 0.12 + (line - 1) * 0.38),
			scale(0.71, 0.38),
			plate,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 2 }
		)
	end
end

-- `layer` is the menus' layer, `counter` the gems counter's icon the claimed gems fly to. `onClaim` claims, `onBuy`
-- opens the purchase of the 2x Playtime Streak pass.
function PlaytimeMenu.create(layer: Frame, counter: GuiObject, onClaim: () -> (), onBuy: () -> ()): PlaytimeMenu
	local modal = SuperheroTheme.modal({
		name = "PlaytimeMenu",
		title = "PLAYTIME STREAK",
		parent = layer,
		size = scale(0.86, 0.84),
	})
	local body = modal.content

	-- Over the low steps on the left.
	local dayLabel = SuperheroTheme.text("Day", "", COLORS.GoldLight, scale(0.005, 0), scale(0.36, 0.105), body, {
		align = Enum.TextXAlignment.Left,
		strokeThickness = 2.4,
		zIndex = 6,
	})
	local leftLabel = SuperheroTheme.text("Left", "", COLORS.OffWhite, scale(0.005, 0.11), scale(0.3, 0.055), body, {
		align = Enum.TextXAlignment.Left,
		strokeThickness = 1.6,
		zIndex = 6,
	})

	-- The pass, right of the day: its price, or that it's on.
	local buy = MoreKit.button("Double", "", DOUBLE_PLACE, DOUBLE_SIZE, body, "Green", 8)
	-- Two lines, as big as they fit.
	buy.label.Position = scale(0.03, -0.02)
	buy.label.Size = scale(0.94, 0.94)
	local doubledLabel =
		SuperheroTheme.text("Doubled", "2X GEMS ON!", COLORS.EmeraldLight, DOUBLE_PLACE, DOUBLE_SIZE, body, {
			strokeThickness = 2.2,
			zIndex = 6,
		})

	local steps: { Step } = {}
	local width = (1 - GAP * (DAYS - 1)) / (DAYS - 1 + LAST_WIDER)
	for day = 1, DAYS do
		local stepWidth = if day == DAYS then width * LAST_WIDER else width
		steps[day] = buildStep(body, day, (day - 1) * (width + GAP), stepWidth)
	end
	local rays = steps[DAYS].card:FindFirstChild("Rays", true) :: ImageLabel

	local meter = SuperheroTheme.meter({
		name = "Time",
		position = scale(0.002, 0.69),
		size = scale(0.996, 0.11),
		parent = body,
		fillLight = COLORS.Emerald,
		fillMain = COLORS.EmeraldDeep,
		text = "",
		zIndex = 6,
	})
	local meterRim = meter.track:FindFirstChildOfClass("UIStroke")
	if meterRim then
		meterRim.Color = COLORS.Steel
	end
	local claim = MoreKit.button("Claim", "", scale(0.5, 0.745), scale(0.6, 0.145), body, "Green", 8)
	claim.root.AnchorPoint = Vector2.new(0.5, 0.5)
	claim.root.Visible = false
	local claimScale = Instance.new("UIScale")
	claimScale.Parent = claim.root

	local hours = GOAL // 3600
	buildRule(body, 1, UiIcons.Boards.Playtime, nil, { `PLAY {hours} HOURS`, "IN ONE DAY" })
	buildRule(body, 2, UiIcons.Gem, nil, { "COME BACK DAILY", "EACH DAY PAYS MORE" })
	buildRule(body, 3, nil, "-1", { "MISSED A DAY?", "YOU GO BACK 1 DAY" })

	local latest: Numbers? = nil
	local filling = true

	local function draw(numbers: Numbers)
		dayLabel.Text = `DAY {numbers.streak} OF {DAYS}`
		leftLabel.Text = `NEW DAY IN {MoreKit.duration(numbers.left)}`
		local claimed = numbers.reached and numbers.waiting <= 0
		local times = if numbers.doubled then ShopConfig.PLAYTIME_TIMES else 1
		buy.root.Visible = not numbers.doubled
		buy.setText(
			`2X GEMS\n{if numbers.sealed then "USE IN BAG" else `R$ {SuperheroTheme.withCommas(numbers.price)}`}`
		)
		buy.setPalette(if numbers.sealed then MoreKit.PALETTES.Gold else MoreKit.PALETTES.Green)
		doubledLabel.Visible = numbers.doubled
		for day, step in steps do
			step.pay.Text = SuperheroTheme.withCommas(GEMS[day] * times)
			local today = day == numbers.streak
			local done = day < numbers.streak or (today and claimed)
			local lit = today and not claimed
			step.lit.Visible = lit
			step.edge.Thickness = if lit then EDGE else 0
			step.today.root.Visible = lit
			for _, rainbow in step.rainbows do
				rainbow.Enabled = lit
			end
			if done ~= step.done then
				-- Claimed just now, with the window open: the check lands on it.
				if done and step.done == false and modal.shade.Visible then
					step.checkPop.Scale = 2.4
					TweenService:Create(step.checkPop, TweenInfo.new(0.35, Enum.EasingStyle.Bounce), { Scale = 1 })
						:Play()
					SoundPlayer.play("reveal_star_pop")
				end
				step.done = done
				step.check.Visible = done
				for _, gem in step.gems do
					gem.ImageTransparency = if done then 0.6 else 0
				end
				MoreKit.trim(step.card, day == DAYS and not done, if done then COLORS.EmeraldLight else nil)
			end
		end

		local ready = numbers.waiting > 0
		filling = not ready and not claimed
		claim.root.Visible = ready
		meter.track.Visible = not ready
		meter.fill.BackgroundColor3 = if claimed then COLORS.White else FILL_SHADE
		meter.fillGradient.Rotation = if claimed then 90 else 0
		if ready then
			claim.setText(`CLAIM {SuperheroTheme.withCommas(numbers.waiting)} GEMS`)
			return
		end
		meter.setValue(if claimed then 1 else numbers.played / GOAL)
		if claimed then
			meter.setFillColor(COLORS.Emerald, COLORS.EmeraldDeep)
		end
		if meter.label then
			meter.label.Text = if claimed
				then `COME BACK TOMORROW FOR {SuperheroTheme.withCommas(GEMS[numbers.streak % DAYS + 1] * times)} GEMS!`
				else `{MoreKit.duration(numbers.played)} / {hours}H PLAYED TODAY`
		end
	end

	local phase = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not modal.shade.Visible or latest == nil then
			return
		end
		local now = os.clock()
		phase = (phase + dt * FLOW) % 1
		local flow = Rainbow.flow(phase)
		rays.Rotation = now * RAYS_SPEED % 360
		claimScale.Scale = 1 + 0.03 * math.sin(now * 5.2)
		if filling then
			meter.fillGradient.Color = flow
		end
		for _, step in steps do
			if step.lit.Visible then
				for _, rainbow in step.rainbows do
					rainbow.Color = flow
				end
				HopTag.step(step.today, now)
			end
		end
	end)

	local function close()
		if modal.shade.Visible then
			modal.shade.Visible = false
			SoundPlayer.play("ui_modal_close")
		end
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	claim.root.Activated:Connect(onClaim)
	buy.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onBuy()
	end)

	local menu: PlaytimeMenu = {
		open = function()
			if modal.shade.Visible then
				return
			end
			modal.shade.Visible = true
			modal.panelScale.Scale = 0.92
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			SoundPlayer.play("ui_modal_open")
		end,
		close = close,
		show = function(numbers: Numbers)
			latest = numbers
			draw(numbers)
		end,
		paid = function()
			if modal.shade.Visible then
				GemFlight.play(layer, claim.root.AbsolutePosition + claim.root.AbsoluteSize / 2, counter, 60)
			end
		end,
	}
	current = menu
	return menu
end

-- Closes the window if it's open (every other menu calls this as it opens).
function PlaytimeMenu.close()
	if current then
		current.close()
	end
end

return PlaytimeMenu
