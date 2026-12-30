--!strict
-- The comic-panel banner across the screen when a hero fires an ultimate, and when a boss arrives:
-- a tilted band in the fighter's color with halftone dots and speed lines, the fighter's card
-- picture sliding in from one side and big text from the other. The battle behind it dims.

local TweenService = game:GetService("TweenService")

local ClientSettings = require(script.Parent.Parent.More.ClientSettings)
local SceneClock = require(script.Parent.SceneClock)

local ASPECT = 16 / 9
-- The band, in canvas fractions. It's wider than the canvas so its tilted ends stay off screen.
local BAND_Y = 0.4
local BAND_WIDTH = 1.4
local BAND_HEIGHT = 0.32
local BAND_TILT = -6
-- The card picture's height, as a share of the band's: it sticks out above and below, comic style.
local PICTURE_HEIGHT = 1.4
local TITLE_COLOR = Color3.fromRGB(255, 232, 60)
local SPEED_LINES = 9
local DOT_ROWS = 4
local DOT_COLUMNS = 28

export type Options = {
	title: string,
	subtitle: string,
	color: Color3,
	-- Seconds from the band opening to it being gone.
	duration: number,
	-- The card picture (full resolution) and its size in pixels, for its shape. Left out: text only.
	picture: string?,
	pictureSize: Vector2?,
	-- The picture comes in from the right and the text from the left (for bosses, who face left).
	fromRight: boolean?,
	-- Flip the picture (a hero's card for a hero fighting as a boss, so it faces left too).
	mirrored: boolean?,
	-- The picture's tint, for an enemy that's shown as a dark shape (EnemyDefinitions' shade).
	shade: Color3?,
}

local CutIn = {}

local current: Frame? = nil

local function darker(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	delay: number?
)
	local info =
		SceneClock.tweenInfo(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0)
	TweenService:Create(object, info, goal):Play()
end

local function text(name: string, value: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Arcade
	label.Text = value
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.ZIndex = 4
	return label
end

-- Plays a cut-in on layer (a full-canvas frame above everything else). A new one replaces the one
-- showing. Nothing shows with SETTINGS' ULTIMATE BANNERS off.
function CutIn.play(layer: Frame, options: Options)
	if not ClientSettings.on("banners") then
		return
	end
	local old = current
	if old then
		old:Destroy()
	end
	local duration = options.duration
	local fromRight = options.fromRight == true

	local root = Instance.new("Frame")
	root.Name = "CutIn"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = layer
	current = root

	local dim = Instance.new("Frame")
	dim.Name = "Dim"
	dim.AnchorPoint = Vector2.new(0.5, 0.5)
	dim.Position = UDim2.fromScale(0.5, 0.5)
	dim.Size = UDim2.fromScale(3, 3)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.ZIndex = 0
	dim.Parent = root
	tween(dim, duration * 0.12, { BackgroundTransparency = 0.45 })

	local band = Instance.new("Frame")
	band.Name = "Band"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, BAND_Y)
	band.Size = UDim2.fromScale(BAND_WIDTH, 0)
	band.Rotation = BAND_TILT
	band.BackgroundColor3 = Color3.new(1, 1, 1)
	band.BorderSizePixel = 0
	band.ZIndex = 1
	band.Parent = root
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, darker(options.color, 0.55)),
		ColorSequenceKeypoint.new(0.5, options.color),
		ColorSequenceKeypoint.new(1, darker(options.color, 0.55)),
	})
	shade.Rotation = 90
	shade.Parent = band
	local border = Instance.new("UIStroke")
	border.Color = Color3.new(0, 0, 0)
	border.Thickness = 6
	border.Parent = band
	tween(band, duration * 0.12, { Size = UDim2.fromScale(BAND_WIDTH, BAND_HEIGHT) }, Enum.EasingStyle.Back)

	-- Halftone: rows of dots that get smaller toward the middle of the band.
	for row = 0, DOT_ROWS - 1 do
		local share = 1 - row / DOT_ROWS
		for column = 0, DOT_COLUMNS - 1 do
			for _, top in { true, false } do
				local dot = Instance.new("Frame")
				dot.Name = "Dot"
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				local y = (row + 0.5) / (DOT_ROWS * 2.5)
				dot.Position = UDim2.fromScale((column + 0.5 + row % 2 * 0.5) / DOT_COLUMNS, if top then y else 1 - y)
				local size = 0.012 * share
				dot.Size = UDim2.fromScale(size, size * BAND_WIDTH * ASPECT / BAND_HEIGHT)
				dot.BackgroundColor3 = Color3.new(0, 0, 0)
				dot.BackgroundTransparency = 0.6
				dot.BorderSizePixel = 0
				dot.ZIndex = 2
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0.5, 0)
				round.Parent = dot
				dot.Parent = band
			end
		end
	end

	-- Speed lines streaking across, the way the picture moves.
	local direction = if fromRight then -1 else 1
	for index = 1, SPEED_LINES do
		local line = Instance.new("Frame")
		line.Name = "SpeedLine"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		local y = (index - 0.5) / SPEED_LINES
		local startX = 0.5 - direction * (0.6 + math.random() * 0.4)
		line.Position = UDim2.fromScale(startX, y)
		line.Size = UDim2.fromScale(0.15 + math.random() * 0.25, 0.025)
		line.BackgroundColor3 = Color3.new(1, 1, 1)
		line.BackgroundTransparency = 0.35
		line.BorderSizePixel = 0
		line.ZIndex = 3
		line.Parent = band
		tween(line, duration * (0.5 + math.random() * 0.4), {
			Position = UDim2.fromScale(0.5 + direction * (0.7 + math.random() * 0.3), y),
		}, Enum.EasingStyle.Linear)
	end

	-- Where the picture and the text sit along the band (as a share of its width), and where they
	-- come in from.
	local pictureX = if fromRight then 0.72 else 0.28
	local textX = if fromRight then 0.2 else 0.42
	local picture, pictureSize = options.picture, options.pictureSize
	local pictureLabel: ImageLabel? = nil
	if picture and picture ~= "" and pictureSize then
		local label = Instance.new("ImageLabel")
		label.Name = "Picture"
		label.BackgroundTransparency = 1
		label.Image = picture
		label.ImageColor3 = options.shade or Color3.new(1, 1, 1)
		if options.mirrored then
			label.ImageRectOffset = Vector2.new(pictureSize.X, 0)
			label.ImageRectSize = Vector2.new(-pictureSize.X, pictureSize.Y)
		end
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		-- Its height in band shares, and its width to match the picture's shape on screen.
		local heightOnCanvas = BAND_HEIGHT * PICTURE_HEIGHT
		local widthOnCanvas = heightOnCanvas * pictureSize.X / pictureSize.Y / ASPECT
		label.Size = UDim2.fromScale(widthOnCanvas / BAND_WIDTH, PICTURE_HEIGHT)
		label.Position = UDim2.fromScale(pictureX - direction * 0.5, 0.5)
		label.ZIndex = 4
		label.Parent = band
		tween(
			label,
			duration * 0.25,
			{ Position = UDim2.fromScale(pictureX, 0.5) },
			Enum.EasingStyle.Back,
			duration * 0.04
		)
		pictureLabel = label
	end

	local title = text("Title", string.upper(options.title), TITLE_COLOR)
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.fromScale(textX + direction * 0.6, 0.42)
	title.Size = UDim2.fromScale(0.36, 0.42)
	title.TextXAlignment = if fromRight then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	title.Parent = band
	-- The text eases in without overshooting, so it never runs into the picture.
	tween(title, duration * 0.25, { Position = UDim2.fromScale(textX, 0.42) }, Enum.EasingStyle.Quart, duration * 0.08)

	local subtitle = text("Subtitle", string.upper(options.subtitle), Color3.new(1, 1, 1))
	subtitle.AnchorPoint = Vector2.new(0, 0.5)
	subtitle.Position = UDim2.fromScale(textX + direction * 0.6, 0.76)
	subtitle.Size = UDim2.fromScale(0.36, 0.18)
	subtitle.TextXAlignment = title.TextXAlignment
	subtitle.Parent = band
	tween(
		subtitle,
		duration * 0.25,
		{ Position = UDim2.fromScale(textX, 0.76) },
		Enum.EasingStyle.Quart,
		duration * 0.12
	)

	-- Close: the band folds shut and everything fades.
	SceneClock.delay(duration * 0.82, function()
		if current ~= root then
			return
		end
		local closing = duration * 0.18
		tween(dim, closing, { BackgroundTransparency = 1 })
		tween(band, closing, { Size = UDim2.fromScale(BAND_WIDTH, 0) }, Enum.EasingStyle.Quad)
		tween(title, closing, { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween(subtitle, closing, { TextTransparency = 1, TextStrokeTransparency = 1 })
		if pictureLabel then
			tween(pictureLabel, closing, { ImageTransparency = 1 })
		end
	end)
	SceneClock.delay(duration, function()
		if current == root then
			current = nil
		end
		root:Destroy()
	end)
end

return CutIn
