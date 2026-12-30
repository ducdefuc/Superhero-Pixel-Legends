--!strict
-- The small plate over the RECRUIT portal while AUTO RECRUIT runs hidden (HIDE AUTO on the results screen,
-- SummonReveal): the best pull of the run, how many heroes it has recruited, and STOP. A tap on it lists
-- them all (AutoResults). Once the run ends it says why, and stays until OK so a player who was away still
-- sees what they got.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local AutoTally = require(ReplicatedStorage.Features.Summon.AutoTally)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local BattleLayout = require(script.Parent.Parent.Battle.BattleLayout)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

-- Its size as shares of the screen's height, and the least it gets on a phone, in pixels: small, as it
-- lies over the enemies' end of the floor.
local WIDTH, HEIGHT = 0.4, 0.072
local MIN_WIDTH, MIN_HEIGHT = 144, 30
-- Its bottom, just over the RECRUIT portal and its LIMITED BANNER! tag (BattleHud's summonCard).
local BOTTOM = 0.782
-- Narrower than this, in pixels, its lines get shorter words.
local NARROW = 200

export type Chip = {
	root: Frame,
	well: Frame,
	wellStroke: UIStroke,
	portrait: ImageLabel,
	orb: ImageLabel,
	title: TextLabel,
	best: TextLabel,
	button: SuperheroTheme.ArcadeButton,
	spin: Tween,
	pop: UIScale,
	-- AUTO RECRUIT is running hidden: the button is STOP, else OK.
	running: boolean,
	-- Why it ended.
	why: string,
	tally: AutoTally.Tally,
}

local AutoChip = {}

local function refresh(chip: Chip)
	local narrow = chip.root.Size.X.Offset < NARROW
	local total = `x{SuperheroTheme.withCommas(chip.tally.total)}`
	if chip.running then
		chip.title.Text = if narrow then `AUTO {total}` else `AUTO RECRUIT {total}`
	else
		chip.title.Text = if narrow then chip.why else `{chip.why} {total}`
	end
	chip.title.TextColor3 = if chip.running then COLORS.EmeraldLight else COLORS.GoldLight

	local best = AutoTally.best(chip.tally)
	local hero = if best then HeroDefinitions[best.heroId] else nil
	local color = if hero then COLORS.Rarity[hero.rarity] or COLORS.White else COLORS.White
	chip.orb.Visible = best == nil
	MenuKit.showArt(chip.portrait, if best then best.heroId else nil, true, false)
	SuperheroTheme.rarityStroke(
		chip.wellStroke,
		if hero then hero.rarity else nil,
		if best then color else COLORS.Emerald
	)
	chip.best.Text = if hero == nil
		then "RECRUITING..."
		elseif narrow then string.upper(hero.name)
		else `BEST: {string.upper(hero.name)}`
	-- Lighter than the rarity itself, which is dark on the plate for Secret.
	chip.best.TextColor3 = color:Lerp(COLORS.White, 0.35)
end

-- `onStop`: STOP was tapped. `onOpen`: the rest of the plate was.
function AutoChip.create(hudLayer: Frame, onStop: () -> (), onOpen: () -> ()): Chip
	local panel = SuperheroTheme.panel({
		name = "AutoRecruitChip",
		position = UDim2.new(),
		size = UDim2.new(),
		anchor = Vector2.new(1, 1),
		parent = hudLayer,
		rimLight = COLORS.EmeraldLight,
		rimMid = COLORS.Emerald,
		rimDeep = COLORS.EmeraldDeep,
		rimPixels = 3,
		zIndex = 6,
	})
	local root, body = panel.root, panel.body
	root.Visible = false
	local pop = Instance.new("UIScale")
	pop.Parent = root

	local well = Instance.new("Frame")
	well.Name = "Best"
	well.AnchorPoint = Vector2.new(0, 0.5)
	well.Position = UDim2.fromScale(0.012, 0.5)
	well.Size = UDim2.fromScale(0.88, 0.88)
	well.SizeConstraint = Enum.SizeConstraint.RelativeYY
	well.BackgroundColor3 = COLORS.Inset
	well.BorderSizePixel = 0
	well.ClipsDescendants = true
	well.ZIndex = 5
	well.Parent = body
	SuperheroTheme.corner(well, 2)
	local wellStroke = SuperheroTheme.stroke(well, COLORS.Emerald, 1.5)
	local orb =
		SuperheroTheme.icon("Orb", UiIcons.Summon, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.9), well, true)
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.ZIndex = 6
	local portrait = MenuKit.portrait("Hero", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 0.96), well, true)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 7

	local function line(name: string, y: number, color: Color3): TextLabel
		return SuperheroTheme.text(name, "", color, UDim2.fromScale(0.2, y), UDim2.fromScale(0.555, 0.44), body, {
			align = Enum.TextXAlignment.Left,
			strokeThickness = 1.6,
			zIndex = 5,
		})
	end
	local title = line("Title", 0.05, COLORS.EmeraldLight)
	local best = line("BestName", 0.5, COLORS.White)

	-- The whole plate opens the list, under its button.
	local open = Instance.new("TextButton")
	open.Name = "Open"
	open.Text = ""
	open.AutoButtonColor = false
	open.BackgroundColor3 = COLORS.White
	open.BackgroundTransparency = 1
	open.BorderSizePixel = 0
	open.Size = UDim2.fromScale(1, 1)
	open.ZIndex = 8
	open.Parent = body
	open.MouseEnter:Connect(function()
		open.BackgroundTransparency = 0.88
		SoundPlayer.play("ui_hover")
	end)
	open.MouseLeave:Connect(function()
		open.BackgroundTransparency = 1
	end)

	local button = SuperheroTheme.arcadeButton({
		name = "Stop",
		text = "STOP",
		position = UDim2.fromScale(0.77, 0.06),
		size = UDim2.fromScale(0.222, 0.86),
		parent = body,
		palette = PALETTES.Leave,
		zIndex = 9,
	})

	local chip: Chip = {
		root = root,
		well = well,
		wellStroke = wellStroke,
		portrait = portrait,
		orb = orb,
		title = title,
		best = best,
		button = button,
		spin = TweenService:Create(
			orb,
			TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		),
		pop = pop,
		running = false,
		why = "",
		tally = AutoTally.new(),
	}
	open.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onOpen()
	end)
	button.root.Activated:Connect(function()
		if chip.running then
			SoundPlayer.play("ui_toggle_off")
			onStop()
		else
			SoundPlayer.play("ui_click")
			AutoChip.hide(chip)
		end
	end)

	PixelCanvas.onHudMetricsChanged(hudLayer, function(viewW, viewH, topbarRightPx, topbarBottomPx)
		local layout = BattleLayout.adaptiveHudLayout(viewW, viewH, topbarRightPx, topbarBottomPx)
		root.Position = UDim2.new(0, layout.cornerRightX, BOTTOM, 0)
		root.Size = UDim2.fromOffset(
			math.max(MIN_WIDTH, math.round(layout.viewH * WIDTH)),
			math.max(MIN_HEIGHT, math.round(layout.viewH * HEIGHT))
		)
		refresh(chip)
	end)
	return chip
end

-- AUTO RECRUIT goes on hidden, with what it has given so far. Nothing happens while the plate already
-- shows it running.
function AutoChip.start(chip: Chip, tally: AutoTally.Tally)
	if chip.running then
		return
	end
	chip.running = true
	chip.tally = tally
	chip.button.setText("STOP")
	chip.button.setPalette(PALETTES.Leave)
	refresh(chip)
	chip.root.Visible = true
	chip.spin:Play()
end

-- More came in.
function AutoChip.update(chip: Chip)
	refresh(chip)
	chip.pop.Scale = 1.05
	TweenService:Create(chip.pop, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
end

-- It ended: says `why`, until OK.
function AutoChip.finish(chip: Chip, why: string)
	if not chip.running then
		return
	end
	chip.running = false
	chip.why = why
	chip.spin:Pause()
	chip.button.setText("OK")
	chip.button.setPalette(SuperheroTheme.BUTTONS.Green)
	refresh(chip)
end

function AutoChip.hide(chip: Chip)
	chip.running = false
	chip.spin:Pause()
	chip.root.Visible = false
end

return AutoChip
