--!strict
-- The tip a tap on a status effect's name opens (docs/PLAN.md, "Status colors"). Ability text names
-- its effects in their colors (StatusEffects.richText); tapping one shows a small panel next to the
-- name with what the effect does (StatusEffects.<effect>.tip). A tap anywhere closes it, and a tap
-- on another name opens that one instead.
--
-- A label can't make one word a button, so StatusTip.attach listens for taps on the whole label and
-- works out which word a tap landed on from the label's own layout: TextService measures the text
-- the way the label wraps it, first which line each name is on, then where it starts and ends on
-- that line. A press that moves (a scroll) opens nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS

-- How far a press can move (pixels) and how long it can last (seconds) and still be a tap.
local TAP_SLOP = 10
local TAP_SECONDS = 0.6
-- How far around a name a tap still counts (pixels): fingers are wider than letters.
local REACH = 4
-- The tip's sizes on a 16:9 screen 720 pixels high; they grow and shrink with the screen.
local DESIGN_HEIGHT = 720
local WIDTH = 320
local PAD = 10
local ICON = 22
local NAME_TEXT = 20
local CHIP_TEXT = 12
local BODY_TEXT = 17
-- Between the name in the text and the tip, and between the tip and the screen's edge.
local GAP = 6
local MARGIN = 8
-- Above everything else in the label's ScreenGui.
local TOP_Z = 1000
-- How often an open tip checks that its label is still on screen (seconds).
local WATCH_EVERY = 0.25

type Run = { first: number, last: number }

type Layout = {
	content: string,
	font: Enum.Font,
	size: number,
	-- The width the text wraps at (math.huge when the label doesn't wrap).
	wrap: number,
	-- One line's height, and how far apart lines are drawn (LineHeight).
	lineHeight: number,
	pitch: number,
	-- The text box (the label less its UIPadding), in the ScreenGui's pixels.
	origin: Vector2,
	box: Vector2,
	alignX: Enum.TextXAlignment,
	alignY: Enum.TextYAlignment,
	-- Each run of characters between spaces, in order, and the line each one ends on (once measured).
	tokens: { Run },
	lineOf: { [number]: number },
}

type Rect = { min: Vector2, max: Vector2 }

type Tip = {
	root: Frame,
	panel: Frame,
	scale: UIScale,
	accent: Frame,
	icon: ImageLabel,
	name: TextLabel,
	chip: TextLabel,
	body: TextLabel,
}

local StatusTip = {}

-- Every label with tips (weak, so a label that's gone is dropped).
local attached: { [TextLabel]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- The tip in each ScreenGui it has opened in.
local tips: { [ScreenGui]: Tip } = setmetatable({}, { __mode = "k" }) :: any
-- The tip that's open, the label it's for and what watches that label.
local openTip: Tip? = nil
local openLabel: TextLabel? = nil
local openWatch: { RBXScriptConnection } = {}
local openSerial = 0

-- Measuring -------------------------------------------------------------------------------------

local function measure(layout: Layout, text: string, wrap: number): Vector2
	return TextService:GetTextSize(text, layout.size, layout.font, Vector2.new(wrap, math.huge))
end

-- The label's text box: the label less its UIPadding.
local function textBox(label: TextLabel): (Vector2, Vector2)
	local origin, box = label.AbsolutePosition, label.AbsoluteSize
	local padding = label:FindFirstChildOfClass("UIPadding")
	if padding then
		local left = padding.PaddingLeft.Scale * box.X + padding.PaddingLeft.Offset
		local right = padding.PaddingRight.Scale * box.X + padding.PaddingRight.Offset
		local top = padding.PaddingTop.Scale * box.Y + padding.PaddingTop.Offset
		local bottom = padding.PaddingBottom.Scale * box.Y + padding.PaddingBottom.Offset
		origin += Vector2.new(left, top)
		box -= Vector2.new(left + right, top + bottom)
	end
	return origin, box
end

-- The size the label draws its text at. A TextScaled label picks its own: the largest whose layout
-- is no taller than what it drew (TextBounds).
local function drawnSize(label: TextLabel, content: string, wrap: number): number
	if not label.TextScaled then
		return label.TextSize
	end
	local goal = label.TextBounds.Y + 0.5
	local low, high = 1, 100
	while low < high do
		local middle = math.ceil((low + high) / 2)
		if TextService:GetTextSize(content, middle, label.Font, Vector2.new(wrap, math.huge)).Y <= goal then
			low = middle
		else
			high = middle - 1
		end
	end
	return low
end

local function layoutOf(label: TextLabel, content: string): Layout
	local origin, box = textBox(label)
	local wrap = if label.TextWrapped then math.max(box.X, 1) else math.huge
	local size = drawnSize(label, content, wrap)
	local tokens: { Run } = {}
	for first, after in string.gmatch(content, "()%S+()") do
		table.insert(tokens, { first = first :: any, last = (after :: any) - 1 })
	end
	local lineHeight = math.max(TextService:GetTextSize("A", size, label.Font, Vector2.new(1e6, 1e6)).Y, 1)
	return {
		content = content,
		font = label.Font,
		size = size,
		wrap = wrap,
		lineHeight = lineHeight,
		pitch = lineHeight * label.LineHeight,
		origin = origin,
		box = box,
		alignX = label.TextXAlignment,
		alignY = label.TextYAlignment,
		tokens = tokens,
		lineOf = {},
	}
end

-- The line (from 1) token `index` sits on. The label wraps word by word, so the text up to the end
-- of a token wraps the same way the whole text does up to there.
local function lineOfToken(layout: Layout, index: number): number
	local known = layout.lineOf[index]
	if known then
		return known
	end
	local height = measure(layout, string.sub(layout.content, 1, layout.tokens[index].last), layout.wrap).Y
	local line = math.max(1, math.floor(height / layout.lineHeight + 0.5))
	layout.lineOf[index] = line
	return line
end

-- The first token on line `line` or a later one (nil past the last line).
local function firstTokenFrom(layout: Layout, line: number): number?
	local count = #layout.tokens
	if count == 0 or lineOfToken(layout, count) < line then
		return nil
	end
	local low, high = 1, count
	while low < high do
		local middle = (low + high) // 2
		if lineOfToken(layout, middle) >= line then
			high = middle
		else
			low = middle + 1
		end
	end
	return low
end

-- The token holding character `at`.
local function tokenAt(layout: Layout, at: number): number?
	for index, token in layout.tokens do
		if token.first <= at and at <= token.last then
			return index
		end
	end
	return nil
end

-- Where characters `first` to `last` (one word, so on one line) are drawn, in the ScreenGui's pixels.
local function rectOf(layout: Layout, first: number, last: number): Rect?
	local index = tokenAt(layout, last)
	if index == nil then
		return nil
	end
	local line = lineOfToken(layout, index)
	local startToken = firstTokenFrom(layout, line)
	if startToken == nil then
		return nil
	end
	local content = layout.content
	local lineStart = layout.tokens[startToken].first
	local before = if first > lineStart
		then measure(layout, string.sub(content, lineStart, first - 1), math.huge).X
		else 0
	local through = measure(layout, string.sub(content, lineStart, last), math.huge).X

	-- Across: a centered or right-aligned line starts in from the box's left edge.
	local x = 0
	if layout.alignX ~= Enum.TextXAlignment.Left then
		local nextToken = firstTokenFrom(layout, line + 1)
		local lineEnd = if nextToken then layout.tokens[nextToken].first - 1 else #content
		local lineText = string.match(string.sub(content, lineStart, lineEnd), "^(.-)%s*$") or ""
		local spare = layout.box.X - measure(layout, lineText, math.huge).X
		x = if layout.alignX == Enum.TextXAlignment.Right then spare else spare / 2
	end
	-- Down: a centered or bottom-aligned block starts lower.
	local y = 0
	if layout.alignY ~= Enum.TextYAlignment.Top then
		local spare = layout.box.Y - lineOfToken(layout, #layout.tokens) * layout.pitch
		y = if layout.alignY == Enum.TextYAlignment.Bottom then spare else spare / 2
	end

	local top = layout.origin + Vector2.new(x, y + (line - 1) * layout.pitch)
	return {
		min = top + Vector2.new(before, 0),
		max = top + Vector2.new(through, layout.pitch),
	}
end

-- Inside every frame that clips the label (a scroll box shows only part of it).
local function inView(label: TextLabel, point: Vector2): boolean
	local node: Instance? = label
	while node and not node:IsA("ScreenGui") do
		if node:IsA("GuiObject") and (node == label or node.ClipsDescendants) then
			local min = node.AbsolutePosition
			local max = min + node.AbsoluteSize
			if point.X < min.X or point.X > max.X or point.Y < min.Y or point.Y > max.Y then
				return false
			end
		end
		node = node.Parent
	end
	return true
end

-- The effect whose name is under `point` in the label, and where that name is drawn.
local function hit(label: TextLabel, point: Vector2): (StatusEffects.Effect?, Rect?)
	local content = label.ContentText
	local found = StatusEffects.find(content)
	if #found == 0 or not inView(label, point) then
		return nil, nil
	end
	local layout = layoutOf(label, content)
	for _, name in found do
		-- A name of two words ("Armor break") can wrap between them: each word has its own place.
		for first, after in string.gmatch(string.sub(content, name.first, name.last), "()%S+()") do
			local rect = rectOf(layout, name.first + (first :: any) - 1, name.first + (after :: any) - 2)
			if
				rect
				and point.X >= rect.min.X - REACH
				and point.X <= rect.max.X + REACH
				and point.Y >= rect.min.Y - REACH
				and point.Y <= rect.max.Y + REACH
			then
				return name.effect, rect
			end
		end
	end
	return nil, nil
end

-- Where an input is, in the same pixels as the label's AbsolutePosition. Both count from below the
-- top bar, even in a ScreenGui that draws under it (its own AbsolutePosition is then above 0), so
-- the input's position needs no inset added (tested in Studio, 2026-12-18).
local function pointOf(position: Vector3 | Vector2): Vector2
	return Vector2.new(position.X, position.Y)
end

-- On screen: in a ScreenGui that's on, and it and every frame above it visible.
local function shown(label: TextLabel): boolean
	local node: Instance? = label
	while node do
		if node:IsA("ScreenGui") then
			return node.Enabled
		elseif node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return false
end

-- The tip ------------------------------------------------------------------------------------------

local function close()
	openSerial += 1
	for _, connection in openWatch do
		connection:Disconnect()
	end
	table.clear(openWatch)
	if openTip then
		openTip.root.Visible = false
	end
	openTip = nil
	openLabel = nil
end

local openAt: (label: TextLabel, point: Vector2) -> boolean

-- A tap on the dark of the screen: closes the tip, and opens another if it landed on a name.
local function tapBehind(position: Vector3)
	close()
	for label in attached do
		if label.Parent and shown(label) then
			local point = pointOf(position)
			local min, max = label.AbsolutePosition, label.AbsolutePosition + label.AbsoluteSize
			if point.X >= min.X and point.X <= max.X and point.Y >= min.Y and point.Y <= max.Y then
				if openAt(label, point) then
					return
				end
			end
		end
	end
end

local function makeText(name: string, parent: Instance, color: Color3, z: number): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Font = Enum.Font.Arcade
	made.TextColor3 = color
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.TextYAlignment = Enum.TextYAlignment.Center
	made.ZIndex = z
	made.Parent = parent
	return made
end

-- The tip's frames in a ScreenGui, made the first time a tip opens there. They sit on top of the
-- ScreenGui's other frames, so their pixels are the label's own.
local function tipIn(gui: ScreenGui): Tip
	local existing = tips[gui]
	if existing and existing.root.Parent == gui then
		return existing
	end

	local root = Instance.new("Frame")
	root.Name = "StatusTip"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = TOP_Z
	root.Visible = false

	-- Covers the screen under the panel, so a tap anywhere closes the tip.
	local catcher = Instance.new("TextButton")
	catcher.Name = "Catcher"
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.AutoButtonColor = false
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = TOP_Z + 1
	catcher.Parent = root
	catcher.Activated:Connect(function(input: InputObject)
		tapBehind(input.Position)
	end)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	-- White under the gradient, so the gradient's own navy shows.
	panel.BackgroundColor3 = COLORS.White
	panel.BorderSizePixel = 0
	panel.ZIndex = TOP_Z + 2
	-- Not Active: a tap on the tip itself reaches the catcher and closes it.
	panel.Active = false
	panel.Parent = root
	SuperheroTheme.gradient(panel, COLORS.PlateTop, COLORS.PlateBottom)
	SuperheroTheme.stroke(panel, COLORS.Ink, 2)
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BorderSizePixel = 0
	accent.Size = UDim2.new(1, 0, 0, 3)
	accent.ZIndex = TOP_Z + 3
	accent.Parent = panel

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = TOP_Z + 3
	icon.Parent = panel

	local name = makeText("Name", panel, COLORS.White, TOP_Z + 3)
	SuperheroTheme.stroke(name, COLORS.Ink, 1.5, Enum.ApplyStrokeMode.Contextual)

	local chip = makeText("Kind", panel, COLORS.White, TOP_Z + 4)
	chip.BackgroundTransparency = 0
	chip.BorderSizePixel = 0
	chip.TextXAlignment = Enum.TextXAlignment.Center
	SuperheroTheme.stroke(chip, COLORS.Ink, 1.5)

	local body = makeText("Body", panel, COLORS.OffWhite, TOP_Z + 3)
	body.TextWrapped = true
	body.TextYAlignment = Enum.TextYAlignment.Top

	root.Parent = gui
	local made: Tip = {
		root = root,
		panel = panel,
		scale = scale,
		accent = accent,
		icon = icon,
		name = name,
		chip = chip,
		body = body,
	}
	tips[gui] = made
	return made
end

-- Fills the tip in with the effect and puts it above the name (below when there's no room).
local function place(tip: Tip, effect: StatusEffects.Effect, near: Rect)
	local definition = StatusEffects.DEFINITIONS[effect]
	local screen = tip.root.AbsoluteSize
	local origin = tip.root.AbsolutePosition
	-- The game draws on a 16:9 canvas in the middle of the screen; the tip sizes to that.
	local unit = math.min(screen.Y, screen.X * 9 / 16) / DESIGN_HEIGHT
	local function px(design: number): number
		return math.max(1, math.floor(design * unit + 0.5))
	end
	local width, pad, iconSize = px(WIDTH), px(PAD), px(ICON)
	local nameText, chipText, bodyText = px(NAME_TEXT), px(CHIP_TEXT), px(BODY_TEXT)

	local image = UiIcons.Status[effect]
	tip.icon.Visible = image ~= nil
	tip.icon.Image = image or ""
	tip.icon.Position = UDim2.fromOffset(pad, pad)
	tip.icon.Size = UDim2.fromOffset(iconSize, iconSize)

	local kind = if definition.buff then "BUFF" else "DEBUFF"
	local chipWidth = TextService:GetTextSize(kind, chipText, Enum.Font.Arcade, Vector2.new(1e6, 1e6)).X + px(10)
	local chipHeight = chipText + px(6)
	tip.chip.Text = kind
	tip.chip.TextSize = chipText
	tip.chip.BackgroundColor3 = if definition.buff then COLORS.EmeraldDeep else COLORS.CrimsonDeep
	tip.chip.Size = UDim2.fromOffset(chipWidth, chipHeight)
	tip.chip.Position = UDim2.fromOffset(width - pad - chipWidth, pad + (iconSize - chipHeight) // 2)

	local nameLeft = if image then pad + iconSize + px(6) else pad
	tip.name.Text = string.upper(definition.name)
	tip.name.TextSize = nameText
	tip.name.TextColor3 = definition.color
	tip.name.Position = UDim2.fromOffset(nameLeft, pad)
	tip.name.Size = UDim2.fromOffset(width - nameLeft - pad - chipWidth - px(6), iconSize)

	local bodyWidth = width - pad * 2
	local bodyHeight =
		TextService:GetTextSize(definition.tip, bodyText, Enum.Font.Arcade, Vector2.new(bodyWidth, 1e6)).Y
	local bodyTop = pad + iconSize + px(8)
	tip.body.Text = definition.tip
	tip.body.TextSize = bodyText
	tip.body.Position = UDim2.fromOffset(pad, bodyTop)
	tip.body.Size = UDim2.fromOffset(bodyWidth, bodyHeight)

	tip.accent.BackgroundColor3 = definition.color
	local height = bodyTop + bodyHeight + pad

	-- Above the name, centered on it and kept on screen; below it when the top is too close.
	local gap, margin = px(GAP), px(MARGIN)
	local nearMin, nearMax = near.min - origin, near.max - origin
	local x = math.clamp((nearMin.X + nearMax.X) / 2 - width / 2, margin, math.max(margin, screen.X - width - margin))
	local y = nearMin.Y - gap - height
	local below = y < margin
	if below then
		y = math.min(nearMax.Y + gap, screen.Y - height - margin)
	end
	tip.panel.AnchorPoint = Vector2.new(0.5, if below then 0 else 1)
	tip.panel.Position = UDim2.fromOffset(x + width / 2, if below then y else y + height)
	tip.panel.Size = UDim2.fromOffset(width, height)
end

openAt = function(label: TextLabel, point: Vector2): boolean
	local effect, near = hit(label, point)
	local gui = label:FindFirstAncestorOfClass("ScreenGui")
	if effect == nil or near == nil or gui == nil then
		return false
	end
	close()
	local tip = tipIn(gui)
	place(tip, effect, near)
	tip.root.Visible = true
	tip.scale.Scale = 0.85
	TweenService:Create(tip.scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	openTip, openLabel = tip, label

	-- The tip goes when its label changes, moves (a scroll), leaves or is hidden (its menu closed).
	table.insert(openWatch, label:GetPropertyChangedSignal("Text"):Connect(close))
	table.insert(openWatch, label:GetPropertyChangedSignal("AbsolutePosition"):Connect(close))
	table.insert(openWatch, label.AncestryChanged:Connect(close))
	openSerial += 1
	local serial = openSerial
	task.spawn(function()
		while serial == openSerial do
			task.wait(WATCH_EVERY)
			if serial == openSerial and not (openLabel and openLabel.Parent and shown(openLabel)) then
				close()
			end
		end
	end)
	return true
end

-- Taps -------------------------------------------------------------------------------------------

-- Makes the effect names in `label` tappable. Safe to call again on the same label (only the first
-- call does anything), so a menu can call it wherever it fills the label in.
function StatusTip.attach(label: TextLabel)
	if attached[label] then
		return
	end
	attached[label] = true
	label.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		local start = Vector2.new(input.Position.X, input.Position.Y)
		local began = os.clock()
		local ended: RBXScriptConnection
		ended = UserInputService.InputEnded:Connect(function(done: InputObject)
			if done.UserInputType ~= kind or (kind == Enum.UserInputType.Touch and done ~= input) then
				return
			end
			ended:Disconnect()
			local moved = (Vector2.new(done.Position.X, done.Position.Y) - start).Magnitude
			if moved <= TAP_SLOP and os.clock() - began <= TAP_SECONDS then
				openAt(label, pointOf(start))
			end
		end)
	end)
end

-- Closes the tip, if one is open.
function StatusTip.close()
	close()
end

return StatusTip
