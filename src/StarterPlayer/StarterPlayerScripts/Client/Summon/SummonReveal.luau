--!strict
-- The summon reveal, over the whole screen: light rays turning behind one card at a time, which
-- flips over to show the hero (NEW!, its new grade, or sold for gems). A Legendary or Mythic card
-- shakes and glows in its color first, and lands with a flash and its rarity in big letters. Tap
-- for the next card; SKIP (or the menu's skip setting) goes straight to the results: every card at
-- once, with OK to close. The server has already given the heroes; this only shows them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)

type SummonResult = SummonTypes.SummonResult

local GOLD = MenuKit.GOLD
local WHITE = MenuKit.WHITE
local BLACK = MenuKit.BLACK
local GRADE_COLOR = Color3.fromRGB(90, 230, 170)
local BIG_RARITIES: { [string]: boolean } = { Legendary = true, Mythic = true }

-- The big card, in canvas heights, and where its middle is (canvas fractions).
local CARD_SIZE = Vector2.new(0.42, 0.6)
local CARD_CENTER = Vector2.new(0.5, 0.47)
-- A results card, in canvas heights, and the gap between them (canvas widths).
local SMALL_CARD_SIZE = Vector2.new(0.21, 0.3)
local SMALL_CARD_GAP = 0.014
local RESULT_COLUMNS = 5

local RAY_COUNT = 10
-- Degrees a second.
local RAY_SPEED = 12
local RAY_SPEED_BIG = 40

local POP_TIME = 0.22
local FLIP_HALF_TIME = 0.12
local WAIT_BEFORE_FLIP = 0.3
local BIG_SHAKE_TIME = 0.7

export type Options = {
	-- Straight to the results, without the card-by-card flips.
	skip: boolean,
	title: string,
	-- Heroes to mark TEAM on the results (the free recruits' team).
	team: { string }?,
}

local SummonReveal = {}

-- The face of a card, filling `card`: picture, name, stars and what the summon did.
local function buildFace(card: GuiObject, result: SummonResult, small: boolean)
	local definition = HeroDefinitions[result.heroId]
	local rarityColor = MenuKit.RARITY_COLORS[definition.rarity] or WHITE
	local face = MenuKit.frame("Face", MenuKit.PANEL_COLOR, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), card)
	MenuKit.corner(face, 0.06)
	MenuKit.stroke(face, rarityColor, if small then 3 else 5)
	local glow = MenuKit.frame("Glow", rarityColor, UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.9, 0.6), face)
	glow.BackgroundTransparency = 0.75
	MenuKit.corner(glow, 0.06)
	local picture = MenuKit.portrait("Picture", UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.9, 0.6), face, false)
	MenuKit.showArt(picture, result.heroId, true, true)
	local name = MenuKit.label(
		"HeroName",
		string.upper(definition.name),
		WHITE,
		UDim2.fromScale(0.05, 0.66),
		UDim2.fromScale(0.9, 0.1),
		face
	)
	name.TextXAlignment = Enum.TextXAlignment.Center
	local stars = MenuKit.label(
		"Stars",
		MenuKit.stars(result.heroId),
		rarityColor,
		UDim2.fromScale(0.05, 0.77),
		UDim2.fromScale(0.9, 0.08),
		face
	)
	stars.Font = Enum.Font.GothamBlack
	stars.TextXAlignment = Enum.TextXAlignment.Center
	local text, color
	if result.outcome == "New" then
		text, color = "NEW!", GOLD
	elseif result.outcome == "Grade" then
		text, color = `GRADE +{result.grade}`, GRADE_COLOR
	else
		text, color = `+{SummonConfig.SOLD_GEMS} GEMS`, MenuKit.GEM_COLOR
	end
	local outcome = MenuKit.label("Outcome", text, color, UDim2.fromScale(0.05, 0.865), UDim2.fromScale(0.9, 0.1), face)
	outcome.TextXAlignment = Enum.TextXAlignment.Center
	if result.pity then
		local pity = MenuKit.label(
			"Pity",
			"GUARANTEED",
			MenuKit.DARK_TEXT,
			UDim2.fromScale(0.5, 0.02),
			UDim2.fromScale(0.7, 0.08),
			face
		)
		pity.AnchorPoint = Vector2.new(0.5, 0)
		pity.BackgroundTransparency = 0
		pity.BackgroundColor3 = GOLD
		pity.TextStrokeTransparency = 1
		pity.TextXAlignment = Enum.TextXAlignment.Center
		pity.ZIndex = 2
	end
end

local function buildBack(card: GuiObject): (Frame, UIStroke)
	local back = MenuKit.frame("Back", MenuKit.BOX_COLOR, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), card)
	MenuKit.corner(back, 0.06)
	local edge = MenuKit.stroke(back, GOLD, 5)
	local mark = MenuKit.label("Mark", "?", GOLD, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.6, 0.4), back)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.TextXAlignment = Enum.TextXAlignment.Center
	return back, edge
end

local function popIn(object: GuiObject, delay: number)
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = object
	TweenService
		:Create(scale, TweenInfo.new(POP_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay), {
			Scale = 1,
		})
		:Play()
end

-- Shows the results of one summon (x1, x10 or the free recruits) and calls onDone once the player
-- closes it.
function SummonReveal.play(layer: Frame, results: { SummonResult }, options: Options, onDone: () -> ())
	local root = MenuKit.blankButton("Reveal", BLACK, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), layer)
	root.BackgroundTransparency = 0.12

	-- Light rays: long bars through the middle, turning slowly.
	local rays =
		MenuKit.frame("Rays", WHITE, UDim2.fromScale(CARD_CENTER.X, CARD_CENTER.Y), UDim2.fromScale(1, 1), root)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.BackgroundTransparency = 1
	rays.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local rayBars: { Frame } = {}
	for index = 1, RAY_COUNT do
		local bar = MenuKit.frame(`Ray{index}`, WHITE, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(2.6, 0.07), rays)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.BackgroundTransparency = 0
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = bar
		table.insert(rayBars, bar)
	end
	local rayAngle = 0
	local raySpeed = RAY_SPEED
	local turning = RunService.RenderStepped:Connect(function(deltaTime)
		rayAngle += deltaTime * raySpeed
		for index, bar in rayBars do
			bar.Rotation = rayAngle + (index - 1) * (180 / RAY_COUNT)
		end
	end)
	local function setRayColor(color: Color3)
		for _, bar in rayBars do
			bar.BackgroundColor3 = color
		end
	end

	local title =
		MenuKit.label("Title", options.title, GOLD, UDim2.fromScale(0.5, 0.03), UDim2.fromScale(0.6, 0.07), root)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.TextXAlignment = Enum.TextXAlignment.Center
	local hint = MenuKit.label("Hint", "", MenuKit.MUTED, UDim2.fromScale(0.5, 0.92), UDim2.fromScale(0.4, 0.045), root)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	local tapped = Instance.new("BindableEvent")
	local skipped = options.skip or #results == 0
	local skipButton =
		MenuKit.textButton("Skip", "SKIP", UDim2.fromScale(0.975, 0.03), UDim2.fromScale(0.09, 0.07), root)
	skipButton.AnchorPoint = Vector2.new(1, 0)
	skipButton.Visible = not skipped and #results > 1
	skipButton.Activated:Connect(function()
		skipped = true
		tapped:Fire()
	end)
	root.Activated:Connect(function()
		tapped:Fire()
	end)

	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		turning:Disconnect()
		tapped:Destroy()
		root:Destroy()
		onDone()
	end

	local function showResults()
		skipButton.Visible = false
		hint.Text = ""
		setRayColor(WHITE)
		raySpeed = RAY_SPEED
		local count = #results
		local columns = math.min(count, RESULT_COLUMNS)
		local rows = math.ceil(count / RESULT_COLUMNS)
		-- The cards' size in canvas fractions (they're sized in canvas heights).
		local width = SMALL_CARD_SIZE.X * 9 / 16
		local rowGap = 0.04
		local top = 0.5 - (rows * SMALL_CARD_SIZE.Y + (rows - 1) * rowGap) / 2
		local marked: { [string]: boolean } = {}
		for index, result in results do
			local column = (index - 1) % RESULT_COLUMNS
			local row = (index - 1) // RESULT_COLUMNS
			local inRow = math.min(columns, count - row * RESULT_COLUMNS)
			local rowWidth = inRow * width + (inRow - 1) * SMALL_CARD_GAP
			local x = 0.5 - rowWidth / 2 + column * (width + SMALL_CARD_GAP) + width / 2
			local y = top + row * (SMALL_CARD_SIZE.Y + rowGap) + SMALL_CARD_SIZE.Y / 2
			local card = MenuKit.frame(
				`Result{index}`,
				BLACK,
				UDim2.fromScale(x, y),
				UDim2.fromScale(SMALL_CARD_SIZE.X, SMALL_CARD_SIZE.Y),
				root
			)
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.BackgroundTransparency = 1
			card.SizeConstraint = Enum.SizeConstraint.RelativeYY
			buildFace(card, result, true)
			local team = options.team
			if team and table.find(team, result.heroId) and not marked[result.heroId] then
				marked[result.heroId] = true
				local badge = MenuKit.label(
					"Team",
					"TEAM",
					MenuKit.DARK_TEXT,
					UDim2.fromScale(0.5, -0.04),
					UDim2.fromScale(0.5, 0.09),
					card
				)
				badge.AnchorPoint = Vector2.new(0.5, 0)
				badge.BackgroundTransparency = 0
				badge.BackgroundColor3 = GOLD
				badge.TextStrokeTransparency = 1
				badge.TextXAlignment = Enum.TextXAlignment.Center
				badge.ZIndex = 3
			end
			popIn(card, (index - 1) * 0.06)
		end
		local ok = MenuKit.textButton("Ok", "OK", UDim2.fromScale(0.5, 0.9), UDim2.fromScale(0.14, 0.08), root)
		ok.AnchorPoint = Vector2.new(0.5, 0)
		ok.BackgroundColor3 = GOLD
		ok.TextColor3 = MenuKit.DARK_TEXT
		ok.Activated:Connect(finish)
	end

	-- One card at a time, then the results.
	task.spawn(function()
		for index, result in results do
			if skipped then
				break
			end
			local rarity = HeroDefinitions[result.heroId].rarity
			local big = BIG_RARITIES[rarity] == true
			local rarityColor = MenuKit.RARITY_COLORS[rarity] or WHITE
			setRayColor(WHITE)
			raySpeed = RAY_SPEED
			hint.Text = if #results > 1 then `{index} / {#results}` else ""

			local card = MenuKit.frame(
				"Card",
				BLACK,
				UDim2.fromScale(CARD_CENTER.X, CARD_CENTER.Y),
				UDim2.fromScale(CARD_SIZE.X, CARD_SIZE.Y),
				root
			)
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.BackgroundTransparency = 1
			card.SizeConstraint = Enum.SizeConstraint.RelativeYY
			local back, backEdge = buildBack(card)
			popIn(card, 0)
			task.wait(POP_TIME + WAIT_BEFORE_FLIP)

			if big and not skipped then
				-- It's something special: the card shakes and glows in its color.
				backEdge.Color = rarityColor
				setRayColor(rarityColor)
				raySpeed = RAY_SPEED_BIG
				local started = os.clock()
				while os.clock() - started < BIG_SHAKE_TIME and not skipped do
					card.Rotation = math.random(-4, 4)
					task.wait(0.03)
				end
				card.Rotation = 0
			end
			if skipped then
				card:Destroy()
				break
			end

			-- The flip: the card narrows to nothing, turns over and widens again.
			local narrow = TweenService:Create(
				card,
				TweenInfo.new(FLIP_HALF_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Size = UDim2.fromScale(0, CARD_SIZE.Y) }
			)
			narrow:Play()
			narrow.Completed:Wait()
			back:Destroy()
			buildFace(card, result, false)
			TweenService:Create(
				card,
				TweenInfo.new(FLIP_HALF_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.fromScale(CARD_SIZE.X, CARD_SIZE.Y) }
			):Play()

			local word: TextLabel? = nil
			if big then
				local flash = MenuKit.frame("Flash", rarityColor, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), root)
				flash.BackgroundTransparency = 0.2
				TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
				task.delay(0.5, flash.Destroy, flash)
				local shout = MenuKit.label(
					"Rarity",
					`{string.upper(rarity)}!`,
					rarityColor,
					UDim2.fromScale(0.5, CARD_CENTER.Y + CARD_SIZE.Y / 2 + 0.015),
					UDim2.fromScale(0.5, 0.09),
					root
				)
				shout.AnchorPoint = Vector2.new(0.5, 0)
				shout.TextXAlignment = Enum.TextXAlignment.Center
				shout.ZIndex = 3
				popIn(shout, 0.05)
				word = shout
			end
			task.wait(FLIP_HALF_TIME)
			if skipped then
				card:Destroy()
				if word then
					word:Destroy()
				end
				break
			end
			hint.Text = if #results == 1 then "TAP TO CLOSE" else `{index} / {#results}   TAP FOR THE NEXT ONE`
			tapped.Event:Wait()
			card:Destroy()
			if word then
				word:Destroy()
			end
			if #results == 1 and not skipped then
				finish()
				return
			end
		end
		if not finished then
			showResults()
		end
	end)
end

return SummonReveal
