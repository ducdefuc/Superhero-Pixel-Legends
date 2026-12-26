--!strict
-- The first-time tutorial (owner, 2026-12-22, from the owner's prototype video): short, and clicked
-- through. The Summon menu's welcome comes first, then:
--   1. pointAtRecruit: the RECRUIT portal lit up; a tap on it calls the 10 free recruits.
--   2. run, once their first fight has started: six tips, each lighting up one part of the battle
--      screen, with NEXT (or a tap on the lit part) and SKIP TIPS. A tap on the lit AUTO button turns
--      AUTO on too; NEXT leaves it as it is.
--   3. YOU'RE READY!: the reward (TutorialConfig.REWARD_GEMS). START PLAYING asks the server for it
--      and the gems fly to the counter.
-- It's drawn over the battle screen and its menus and blocks taps on them until it's done. The battle
-- goes on behind it. The server says who gets it (PlayerView.tutorial) and pays once per save.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local GemFlight = require(script.Parent.Parent.UI.GemFlight)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)

type Target = "Cards" | "Auto" | "Heroes" | "Play" | "More" | "Recruit"

type Step = {
	target: Target,
	-- Where the text box goes, seen from the lit part.
	side: "Above" | "Below" | "Right",
	title: string,
	body: string,
}

local RECRUIT_STEP: Step = {
	target = "Recruit",
	side = "Above",
	title = "YOUR FIRST HEROES",
	body = `TAP RECRUIT TO CALL YOUR {SummonConfig.FREE_RECRUITS} FREE HEROES!`,
}

local TIPS: { Step } = {
	{
		target = "Cards",
		side = "Above",
		title = "YOUR TEAM",
		body = `YOUR HEROES FIGHT ON THEIR OWN. A BOSS COMES EVERY {BattleConfig.BOSS_EVERY} WAVES!`,
	},
	{
		target = "Cards",
		side = "Above",
		title = "ULTIMATES",
		body = "WHEN A CARD SAYS ULT!, TAP IT TO FIRE THE ULTIMATE.",
	},
	{
		target = "Auto",
		side = "Below",
		title = "AUTO MODE",
		body = "TAP AUTO AND YOUR HEROES USE THEIR ULTIMATES BY THEMSELVES!",
	},
	{
		target = "Heroes",
		side = "Right",
		title = "HEROES",
		body = "LEVEL UP YOUR HEROES AND GIVE THEM GEAR HERE.",
	},
	{
		target = "Play",
		side = "Right",
		title = "MORE TO PLAY",
		body = "STORY, RAIDS AND BOSS FIGHTS. STORY DROPS GEAR!",
	},
	{
		target = "More",
		side = "Right",
		title = "FREE REWARDS",
		body = "FREE GEMS EVERY DAY: LOGIN GIFTS AND QUESTS.",
	},
}

-- Over the battle screen (0), its HUD (1) and its menus (2), under the loading screen (100).
local DISPLAY_ORDER = 3
-- How see-through the dark around the lit part is.
local SHADE = 0.32
-- Sizes as shares of the screen's height, so it looks the same on a phone and a PC.
local BOX_W = 0.9
local BOX_H = 0.36
-- Without the buttons' row (the RECRUIT step).
local SHORT_BOX_H = 0.25
local EDGE = 0.02
local HOLE_PAD = 0.012
-- The ring's thickness in pixels; it's drawn around the lit part.
local RING = 4
local ARROW = 0.075
local ARROW_GAP = 0.012
-- The lit part's box follows the cards and tiles only past this much, so a card's pulse doesn't
-- shake it.
local FOLLOW = 0.012
-- Seconds the first fight shows before the tips start.
local START_DELAY = 0.9
-- Seconds the AUTO button shows green after a tap on it, before the next tip.
local AUTO_SHOWN = 0.7
local COUNT_TIME = 0.8

-- What the tutorial points at on the battle screen.
export type Targets = {
	cards: () -> { GuiObject },
	auto: GuiObject,
	heroes: GuiObject,
	play: GuiObject,
	more: GuiObject,
	recruit: GuiObject,
	-- The gems counter's icon, where the reward flies to.
	gems: GuiObject?,
}

export type Callbacks = {
	-- Whether a menu or a reveal is open over the battle: the tips wait for it to close.
	isCovered: () -> boolean,
	-- A tap on the lit AUTO button: turns AUTO on, or leaves it on.
	turnOnAuto: () -> (),
	-- START PLAYING: asks the server for the reward.
	onFinish: () -> (),
}

export type Controller = {
	pointAtRecruit: (onTap: () -> ()) -> (),
	run: () -> (),
}

type Area = { left: number, top: number, right: number, bottom: number }

type Ui = {
	gui: ScreenGui,
	root: Frame,
	blocker: TextButton,
	shades: { Frame },
	hole: TextButton,
	ring: Frame,
	arrow: Frame,
	box: Frame,
	boxScale: UIScale,
	count: TextLabel,
	title: TextLabel,
	body: TextLabel,
	bodyLimit: UITextSizeConstraint,
	next: Theme.ArcadeButton,
	skip: TextButton,
	-- The endless tweens (the ring's glow, the arrow's bob).
	loops: { Tween },
}

local Tutorial = {}

-- A pixel arrow pointing down on an 11 x 11 grid: a dark copy one grid pixel bigger all round under
-- a gold one. Its frame turns to point left.
local function buildArrow(parent: Instance): (Frame, Frame)
	local holder = Instance.new("Frame")
	holder.Name = "Arrow"
	holder.AnchorPoint = CENTER
	holder.BackgroundTransparency = 1
	holder.ZIndex = 6
	holder.Parent = parent
	local bob = Instance.new("Frame")
	bob.Name = "Bob"
	bob.BackgroundTransparency = 1
	bob.Size = at(1, 1)
	bob.Parent = holder

	local function row(y: number, width: number, tall: number, color: Color3, zIndex: number)
		local made = Instance.new("Frame")
		made.BorderSizePixel = 0
		made.BackgroundColor3 = color
		made.Position = at((11 - width) / 2 / 11, y / 11)
		made.Size = at(width / 11, tall / 11)
		made.ZIndex = zIndex
		made.Parent = bob
	end
	row(0, 5, 6, C.Ink, 1)
	row(1, 3, 4, C.GoldLight, 2)
	for index, width in { 9, 7, 5, 3, 1 } do
		row(3 + index, width + 2, 2, C.Ink, 1)
		row(4 + index, width, 1, if index <= 2 then C.GoldLight else C.Gold, 2)
	end
	return holder, bob
end

Tutorial.buildArrow = buildArrow

local function build(): Ui
	local gui, root = PixelCanvas.createSafeHud("Tutorial", DISPLAY_ORDER)

	-- Past the safe area's edges too, so a phone's notch side is dark and blocked as well.
	local blocker = Instance.new("TextButton")
	blocker.Name = "Blocker"
	blocker.Text = ""
	blocker.AutoButtonColor = false
	blocker.BackgroundTransparency = 1
	blocker.AnchorPoint = CENTER
	blocker.Position = at(0.5, 0.5)
	blocker.Size = at(3, 3)
	blocker.ZIndex = 1
	blocker.Parent = root

	local shades: { Frame } = {}
	for index = 1, 4 do
		local shade = Instance.new("Frame")
		shade.Name = `Shade{index}`
		shade.BackgroundColor3 = C.Ink
		shade.BackgroundTransparency = SHADE
		shade.BorderSizePixel = 0
		shade.ZIndex = 2
		shade.Parent = root
		table.insert(shades, shade)
	end

	local hole = Instance.new("TextButton")
	hole.Name = "Lit"
	hole.Text = ""
	hole.AutoButtonColor = false
	hole.BackgroundTransparency = 1
	hole.ZIndex = 3
	hole.Parent = root

	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.ZIndex = 4
	ring.Parent = root
	local glow = Theme.stroke(ring, C.GoldLight, RING)

	local arrow, bob = buildArrow(root)

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = CENTER
	box.BackgroundTransparency = 1
	box.ZIndex = 5
	box.Parent = root
	local boxScale = Instance.new("UIScale")
	boxScale.Parent = box
	local body = Theme.panel({
		name = "Panel",
		position = at(0, 0),
		size = at(1, 1),
		parent = box,
		rivets = true,
		halftone = true,
	}).body

	local left = { align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 6 }
	local count = Theme.text("Count", "", C.Muted, at(0.045, 0.07), at(0.5, 0.1), body, left)
	local title = Theme.text("Title", "", C.GoldLight, at(0.045, 0.19), at(0.91, 0.16), body, left)
	local text = Theme.text("Text", "", C.OffWhite, at(0.045, 0.39), at(0.91, 0.29), body, left)
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	-- One size for every tip, not each as big as it fits.
	local bodyLimit = Instance.new("UITextSizeConstraint")
	bodyLimit.Parent = text

	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = ""
	skip.AutoButtonColor = false
	skip.BackgroundTransparency = 1
	skip.Position = at(0.02, 0.71)
	skip.Size = at(0.36, 0.26)
	skip.ZIndex = 7
	skip.Parent = body
	Theme.text("Label", "SKIP TIPS", C.Muted, at(0.07, 0.28), at(0.9, 0.44), skip, left)

	local next = Theme.arcadeButton({
		name = "Next",
		text = "NEXT",
		position = at(0.6, 0.7),
		size = at(0.36, 0.26),
		parent = body,
		palette = Theme.PALETTES.AutoOn,
		zIndex = 7,
	})

	local pulse = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	return {
		gui = gui,
		root = root,
		blocker = blocker,
		shades = shades,
		hole = hole,
		ring = ring,
		arrow = arrow,
		box = box,
		boxScale = boxScale,
		count = count,
		title = title,
		body = text,
		bodyLimit = bodyLimit,
		next = next,
		skip = skip,
		loops = {
			TweenService:Create(glow, pulse, { Color = C.Amber, Thickness = 2 }),
			TweenService:Create(bob, pulse, { Position = at(0, 0.16) }),
		},
	}
end

-- The part of the screen `objects` take up on `root`, nil when none of them shows.
local function areaOf(root: Frame, objects: { GuiObject }): Area?
	local area: Area? = nil
	local origin = root.AbsolutePosition
	for _, object in objects do
		local size = object.AbsoluteSize
		if object.Visible and size.X > 0 and size.Y > 0 then
			local from = object.AbsolutePosition - origin
			local to = from + size
			area = if area
				then {
					left = math.min(area.left, from.X),
					top = math.min(area.top, from.Y),
					right = math.max(area.right, to.X),
					bottom = math.max(area.bottom, to.Y),
				}
				else { left = from.X, top = from.Y, right = to.X, bottom = to.Y }
		end
	end
	return area
end

local function put(object: GuiObject, left: number, top: number, right: number, bottom: number)
	object.Position = UDim2.fromOffset(left, top)
	object.Size = UDim2.fromOffset(math.max(right - left, 0), math.max(bottom - top, 0))
end

-- Darkens everything but `lit` (everything, for nil).
local function shadeAround(ui: Ui, lit: Area?)
	local size = ui.root.AbsoluteSize
	local far = math.ceil(math.max(size.X, size.Y))
	local middle = lit or { left = 0, top = 0, right = 0, bottom = 0 }
	put(ui.shades[1], -far, -far, far * 2, middle.top)
	put(ui.shades[2], -far, middle.bottom, far * 2, far * 2)
	put(ui.shades[3], -far, middle.top, middle.left, middle.bottom)
	put(ui.shades[4], middle.right, middle.top, far * 2, middle.bottom)
end

-- Lays the step out around its lit part. Without one (it isn't on the screen) the box is centered.
local function place(ui: Ui, step: Step, area: Area?, short: boolean)
	local viewW, viewH, _, topbar = PixelCanvas.hudMetrics(ui.root)
	local edge = math.round(viewH * EDGE)
	local boxW = math.min(math.round(viewH * BOX_W), math.round(viewW * 0.7))
	local boxH = math.round(viewH * (if short then SHORT_BOX_H else BOX_H))
	-- The arrow is a whole number of screen pixels per grid pixel, so its rows meet.
	local arrow = math.max(math.round(viewH * ARROW / 11), 2) * 11
	local gap = math.round(viewH * ARROW_GAP)
	ui.box.Size = UDim2.fromOffset(boxW, boxH)
	ui.bodyLimit.MaxTextSize = math.max(math.floor(viewH * 0.043), 8)
	ui.arrow.Size = UDim2.fromOffset(arrow, arrow)

	ui.hole.Visible = area ~= nil
	ui.ring.Visible = area ~= nil
	ui.arrow.Visible = area ~= nil
	if area == nil then
		shadeAround(ui, nil)
		ui.box.Position = at(0.5, 0.5)
		return
	end

	local pad = math.round(viewH * HOLE_PAD)
	-- Never so far out that the ring falls off the screen.
	local lit: Area = {
		left = math.max(math.floor(area.left) - pad, RING),
		top = math.max(math.floor(area.top) - pad, RING),
		right = math.min(math.ceil(area.right) + pad, math.floor(viewW) - RING),
		bottom = math.min(math.ceil(area.bottom) + pad, math.floor(viewH) - RING),
	}
	shadeAround(ui, lit)
	put(ui.hole, lit.left, lit.top, lit.right, lit.bottom)
	put(ui.ring, lit.left, lit.top, lit.right, lit.bottom)

	local middleX = math.round((lit.left + lit.right) / 2)
	local middleY = math.round((lit.top + lit.bottom) / 2)
	-- From the lit part to the box: a gap, the arrow, and a gap that leaves room for its bob.
	local reach = gap * 2 + arrow
	local x, y
	if step.side == "Above" then
		ui.arrow.Rotation = 0
		ui.arrow.Position = UDim2.fromOffset(middleX, lit.top - gap * 2 - arrow // 2)
		x = middleX
		y = lit.top - reach - gap - boxH / 2
	elseif step.side == "Below" then
		ui.arrow.Rotation = 180
		ui.arrow.Position = UDim2.fromOffset(middleX, lit.bottom + gap * 2 + arrow // 2)
		x = middleX
		y = lit.bottom + reach + gap + boxH / 2
	else
		ui.arrow.Rotation = 90
		ui.arrow.Position = UDim2.fromOffset(lit.right + gap * 2 + arrow // 2, middleY)
		x = lit.right + reach + gap + boxW / 2
		y = middleY
	end
	-- On the screen, and clear of Roblox's own buttons at the top left.
	local highest = math.max(topbar, 0) + edge + boxH / 2
	ui.box.Position = UDim2.fromOffset(
		math.round(math.clamp(x, edge + boxW / 2, math.max(viewW - edge - boxW / 2, edge + boxW / 2))),
		math.round(math.clamp(y, highest, math.max(viewH - edge - boxH / 2, highest)))
	)
end

local function pop(scale: UIScale)
	scale.Scale = 0.88
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- YOU'RE READY!: the reward counting up, and START PLAYING. `onDone` gets where on the screen the
-- gem was, once the panel is gone.
local function showReward(ui: Ui, onDone: (Vector2) -> ())
	local holder = Instance.new("Frame")
	holder.Name = "Reward"
	holder.AnchorPoint = CENTER
	holder.BackgroundTransparency = 1
	holder.Position = at(0.5, 0.5)
	holder.Size = at(0.9, 0.66)
	holder.ZIndex = 5
	holder.Parent = ui.root
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.5
	aspect.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local body = Theme.panel({
		name = "Panel",
		position = at(0, 0),
		size = at(1, 1),
		parent = holder,
		rivets = true,
		halftone = true,
	}).body

	local rays = Theme.icon("Rays", Icons.Pets.Sunburst, at(0.5, 0.375), at(0.7, 0.7), body)
	rays.AnchorPoint = CENTER
	rays.ImageColor3 = C.Cyan
	rays.ImageTransparency = 0.55
	rays.ZIndex = 5
	local turn = TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
	local spin = TweenService:Create(rays, turn, { Rotation = 360 })
	spin:Play()
	local gem = Theme.icon("Gem", Icons.Gem, at(0.5, 0.375), at(0.3, 0.3), body)
	gem.AnchorPoint = CENTER
	gem.ZIndex = 6

	Theme.text("Title", "YOU'RE READY!", C.GoldLight, at(0.06, 0.055), at(0.88, 0.13), body, {
		strokeThickness = 2.4,
		zIndex = 7,
	})
	local amount = Theme.text("Amount", "+0", C.CyanLight, at(0.1, 0.545), at(0.8, 0.13), body, {
		strokeThickness = 2.4,
		zIndex = 7,
	})
	local recruits = TutorialConfig.REWARD_GEMS // SummonConfig.COST_ONE
	Theme.text(
		"Line",
		`ENOUGH TO RECRUIT {recruits} HEROES. HAVE FUN!`,
		C.OffWhite,
		at(0.06, 0.695),
		at(0.88, 0.065),
		body,
		{
			strokeThickness = 1.4,
			zIndex = 7,
		}
	)
	local start = Theme.arcadeButton({
		name = "Start",
		text = "START PLAYING",
		position = at(0.5, 0.795),
		size = at(0.62, 0.16),
		anchor = Vector2.new(0.5, 0),
		parent = body,
		palette = Theme.PALETTES.Summon,
		zIndex = 7,
	})

	local open = true
	start.root.Activated:Connect(function()
		if not open then
			return
		end
		open = false
		local from = gem.AbsolutePosition + gem.AbsoluteSize / 2
		spin:Cancel()
		holder:Destroy()
		onDone(from)
	end)

	pop(scale)
	Sound.play("battle_drop_special", { volume = 0.8 })
	task.spawn(function()
		local started = os.clock()
		while open do
			local t = math.min((os.clock() - started) / COUNT_TIME, 1)
			amount.Text = `+{Theme.withCommas(math.floor(TutorialConfig.REWARD_GEMS * (1 - (1 - t) ^ 3)))}`
			if t >= 1 then
				return
			end
			task.wait()
		end
	end)
end

-- Nothing is built until the tutorial is needed, so a returning player never pays for it.
function Tutorial.create(targets: Targets, callbacks: Callbacks): Controller
	local ui: Ui? = nil
	-- The step on screen, what a tap on its lit part and on NEXT does, and what its layout was worked
	-- out from.
	local step: Step? = nil
	local onLit: (() -> ())? = nil
	local onNext: (() -> ())? = nil
	local onSkip: (() -> ())? = nil
	local placedArea: Area? = nil
	local placedSize = Vector2.zero
	local follow: RBXScriptConnection? = nil
	local ran = false

	local function objectsOf(target: Target): { GuiObject }
		if target == "Cards" then
			return targets.cards()
		elseif target == "Auto" then
			return { targets.auto }
		elseif target == "Heroes" then
			return { targets.heroes }
		elseif target == "Play" then
			return { targets.play }
		elseif target == "More" then
			return { targets.more }
		end
		return { targets.recruit }
	end

	-- Whether the lit part moved enough, or the screen changed size, since the step was laid out.
	local function moved(area: Area?, size: Vector2): boolean
		local before = placedArea
		if size ~= placedSize or (area == nil) ~= (before == nil) then
			return true
		elseif area == nil or before == nil then
			return false
		end
		local slack = size.Y * FOLLOW
		return math.abs(area.left - before.left) > slack
			or math.abs(area.top - before.top) > slack
			or math.abs(area.right - before.right) > slack
			or math.abs(area.bottom - before.bottom) > slack
	end

	local function layout(force: boolean)
		if ui == nil or step == nil then
			return
		end
		local area = areaOf(ui.root, objectsOf(step.target))
		if force or moved(area, ui.root.AbsoluteSize) then
			placedArea = area
			placedSize = ui.root.AbsoluteSize
			place(ui, step, area, step == RECRUIT_STEP)
		end
	end

	-- Takes the step down, the dark with it unless `keepShade`.
	local function clearStep(keepShade: boolean)
		step = nil
		onLit = nil
		onNext = nil
		onSkip = nil
		if follow then
			follow:Disconnect()
			follow = nil
		end
		if ui then
			for _, loop in ui.loops do
				loop:Pause()
			end
			ui.box.Visible = false
			ui.hole.Visible = false
			ui.ring.Visible = false
			ui.arrow.Visible = false
			if keepShade then
				shadeAround(ui, nil)
			else
				ui.gui.Enabled = false
			end
		end
	end

	local function show(shown: Step, tip: number?, lit: () -> (), nextTip: (() -> ())?, skip: (() -> ())?)
		local made = ui
		if made == nil then
			local built = build()
			built.hole.Activated:Connect(function()
				if onLit then
					onLit()
				end
			end)
			built.next.root.Activated:Connect(function()
				if onNext then
					onNext()
				end
			end)
			built.skip.Activated:Connect(function()
				if onSkip then
					onSkip()
				end
			end)
			ui = built
			made = built
		end
		step = shown
		onLit = lit
		onNext = nextTip
		onSkip = skip
		made.gui.Enabled = true
		made.box.Visible = true
		made.count.Visible = tip ~= nil
		made.count.Text = if tip then `TIP {tip} / {#TIPS}` else ""
		made.next.root.Visible = tip ~= nil
		made.skip.Visible = tip ~= nil
		made.title.Text = shown.title
		made.body.Text = shown.body
		-- The RECRUIT step's shorter box has only the title and the text.
		made.title.Position = if tip then at(0.045, 0.19) else at(0.045, 0.12)
		made.title.Size = if tip then at(0.91, 0.16) else at(0.91, 0.24)
		made.body.Position = if tip then at(0.045, 0.39) else at(0.045, 0.45)
		made.body.Size = if tip then at(0.91, 0.29) else at(0.91, 0.44)
		layout(true)
		pop(made.boxScale)
		for _, loop in made.loops do
			loop:Play()
		end
		if follow == nil then
			follow = RunService.RenderStepped:Connect(function()
				layout(false)
			end)
		end
	end

	local function reward()
		clearStep(true)
		local made = ui
		if made == nil then
			return
		end
		showReward(made, function(from: Vector2)
			callbacks.onFinish()
			Sound.play("reveal_collect")
			made.blocker.Visible = false
			for _, shade in made.shades do
				shade.Visible = false
			end
			if targets.gems then
				GemFlight.play(made.root, from, targets.gems, 8)
			end
			task.delay(GemFlight.DURATION + 0.2, function()
				made.gui:Destroy()
				ui = nil
			end)
		end)
	end

	local function showTip(index: number)
		local tip = TIPS[index]
		if tip == nil then
			reward()
			return
		end
		local function goOn()
			Sound.play("ui_click")
			showTip(index + 1)
		end
		local tapped = false
		local function tapAuto()
			if tapped then
				return
			end
			tapped = true
			Sound.play("ui_toggle_on")
			callbacks.turnOnAuto()
			task.delay(AUTO_SHOWN, function()
				-- Unless NEXT or SKIP TIPS was tapped meanwhile.
				if step == tip then
					showTip(index + 1)
				end
			end)
		end
		show(tip, index, if tip.target == "Auto" then tapAuto else goOn, goOn, function()
			Sound.play("ui_click")
			reward()
		end)
	end

	return {
		pointAtRecruit = function(onTap: () -> ())
			show(RECRUIT_STEP, nil, function()
				clearStep(false)
				onTap()
			end)
			-- Never stuck on a portal that isn't there.
			if placedArea == nil then
				clearStep(false)
				onTap()
			end
		end,

		-- The tips and the reward, once per visit, however often it's asked for.
		run = function()
			if ran then
				return
			end
			ran = true
			task.spawn(function()
				local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
				local clear = 0
				while clear < START_DELAY do
					local waited = task.wait(0.1)
					local loading = playerGui:FindFirstChild("LoadingCover")
						or playerGui:FindFirstChild("LoadingSky")
						or playerGui:FindFirstChild("EmperorIntro")
					clear = if loading or callbacks.isCovered() then 0 else clear + waited
				end
				showTip(1)
			end)
		end,
	}
end

return Tutorial
