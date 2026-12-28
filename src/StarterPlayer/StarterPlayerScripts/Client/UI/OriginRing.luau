--!strict
-- The origins ring: a window showing the six origins round a circle, each with an arrow to the one
-- it beats (see Origins). It opens on one origin (tapping a hero's origin icon in the Heroes menu or
-- the hero's details), which is lit up: its arrow out (the origin it beats) shows in green and its
-- arrow in (the one that beats it) in red, and the middle says so in words. Tapping another origin
-- on the ring shows that one instead. Under the ring, what winning means and where origins count.
-- The arena's TEAMS tab has the ring by itself (OriginRing.chart).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type Origin = Origins.Origin

local COLORS = SuperheroTheme.COLORS

-- On the ring's square: how far the origins sit from its middle, how big their icons are, how far
-- out the top and bottom names sit, the gap between a side icon and its name, and how wide a name
-- is. The ring starts at the top and goes clockwise.
local RING_RADIUS = 0.33
local ICON_SIZE = 0.15
local NAME_RADIUS = 0.465
local NAME_GAP = 0.02
local NAME_WIDTH = 0.24
-- Arrows stop this far short of the icons' middles, and their heads are this long.
local ARROW_GAP = 0.085
local ARROW_HEAD = 0.035
local ARROW_THICKNESS = 3
local ARROW_IDLE_COLOR = COLORS.Steel
local ARROW_WIN_COLOR = COLORS.Emerald
local ARROW_LOSE_COLOR = COLORS.Crimson

type Arrow = {
	lines: { Frame },
}

type Node = {
	plate: Frame,
	plateStroke: UIStroke,
	icon: ImageLabel,
	name: TextLabel,
}

-- The ring itself, on whatever it was put.
export type Chart = {
	nodes: { [Origin]: Node },
	-- arrows[origin] goes from that origin to the one it beats.
	arrows: { [Origin]: Arrow },
	titleLabel: TextLabel,
	beatsLabel: TextLabel,
	weakLabel: TextLabel,
	-- What a winning hit is worth, in words (OriginRing.rule).
	ruleLabel: TextLabel,
	shown: Origin,
}

export type OriginRing = {
	modal: SuperheroTheme.Modal,
	chart: Chart,
}

local OriginRing = {}

local function hex(color: Color3): string
	return `#{color:ToHex()}`
end

local function colored(origin: Origin): string
	return `<font color="{hex(Origins.COLORS[origin])}">{string.upper(origin)}</font>`
end

-- What `origin` does to the one it beats, in words.
local function rule(origin: Origin): string
	local taken = if Origins.WEAK_DAMAGE == 0.5 then "HALF" else `{Origins.WEAK_DAMAGE}X`
	return `{colored(origin)} DEALS {Origins.STRONG_DAMAGE}X DAMAGE TO {colored(Origins.beats(origin))} `
		.. `AND TAKES {taken} THE DMG`
end

-- A point on the ring's square at `radius` from its middle, `angle` degrees clockwise from the top.
local function onRing(angle: number, radius: number): Vector2
	local radians = math.rad(angle - 90)
	return Vector2.new(0.5 + math.cos(radians) * radius, 0.5 + math.sin(radians) * radius)
end

-- A straight line on the ring's square from a to b (both in its scale).
local function line(a: Vector2, b: Vector2, parent: Instance): Frame
	local offset = b - a
	local made = Instance.new("Frame")
	made.Name = "Line"
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Position = UDim2.fromScale((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	made.Size = UDim2.new(offset.Magnitude, ARROW_THICKNESS, 0, ARROW_THICKNESS)
	made.Rotation = math.deg(math.atan2(offset.Y, offset.X))
	made.BackgroundColor3 = ARROW_IDLE_COLOR
	made.BorderSizePixel = 0
	made.ZIndex = 7
	made.Parent = parent
	return made
end

local function buildArrow(from: Vector2, to: Vector2, parent: Instance): Arrow
	local direction = (to - from).Unit
	local tail = from + direction * ARROW_GAP
	local tip = to - direction * ARROW_GAP
	local lines = { line(tail, tip, parent) }
	-- The head: two short strokes back from the tip.
	local back = math.atan2(-direction.Y, -direction.X)
	for _, spread in { math.rad(35), -math.rad(35) } do
		local angle = back + spread
		table.insert(lines, line(tip, tip + Vector2.new(math.cos(angle), math.sin(angle)) * ARROW_HEAD, parent))
	end
	return { lines = lines }
end

local function setArrowColor(arrow: Arrow, color: Color3)
	for _, piece in arrow.lines do
		piece.BackgroundColor3 = color
	end
end

local function show(ring: Chart, origin: Origin)
	ring.shown = origin
	local beats = Origins.beats(origin)
	local beatenBy = Origins.beatenBy(origin)
	for other, node in ring.nodes do
		local lit = other == origin
		node.plate.BackgroundColor3 = if lit then COLORS.Gold else COLORS.Inset
		node.plateStroke.Color = if lit then COLORS.GoldLight else Origins.COLORS[other]
		node.plateStroke.Thickness = if lit then 2.5 else 1.5
		node.icon.ImageTransparency = if lit or other == beats or other == beatenBy then 0 else 0.35
		node.name.TextTransparency = if lit or other == beats or other == beatenBy then 0 else 0.35
	end
	for from, arrow in ring.arrows do
		setArrowColor(
			arrow,
			if from == origin then ARROW_WIN_COLOR elseif from == beatenBy then ARROW_LOSE_COLOR else ARROW_IDLE_COLOR
		)
	end
	ring.titleLabel.Text = string.upper(origin)
	ring.titleLabel.TextColor3 = Origins.COLORS[origin]
	ring.beatsLabel.Text = `BEATS {colored(beats)}`
	ring.weakLabel.Text = `WEAK TO {colored(beatenBy)}`
	ring.ruleLabel.Text = rule(origin)
end

local function richText(name: string, position: UDim2, size: UDim2, color: Color3, parent: Instance): TextLabel
	local made = SuperheroTheme.text(name, "", color, position, size, parent, { strokeThickness = 1.5, zIndex = 8 })
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.RichText = true
	return made
end

-- The ring in the largest square that fits `size`, its top middle at `position`. The names at the sides reach a
-- little past the square. The caller places the chart's `ruleLabel`, which starts out just under the square.
function OriginRing.chart(parent: Instance, position: UDim2, size: UDim2, zIndex: number): Chart
	local area = Instance.new("Frame")
	area.Name = "Ring"
	area.BackgroundTransparency = 1
	area.AnchorPoint = Vector2.new(0.5, 0)
	area.Position = position
	area.Size = size
	area.ZIndex = zIndex
	area.Parent = parent
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = area

	local ring: Chart
	local nodes: { [Origin]: Node } = {}
	local places: { [Origin]: Vector2 } = {}
	for index, origin in Origins.RING do
		local angle = (index - 1) * 360 / #Origins.RING
		local place = onRing(angle, RING_RADIUS)
		places[origin] = place

		local plate = Instance.new("TextButton")
		plate.Name = origin
		plate.Text = ""
		plate.AutoButtonColor = false
		plate.AnchorPoint = Vector2.new(0.5, 0.5)
		plate.Position = UDim2.fromScale(place.X, place.Y)
		plate.Size = UDim2.fromScale(ICON_SIZE, ICON_SIZE)
		plate.BackgroundColor3 = COLORS.Inset
		plate.BorderSizePixel = 0
		plate.ZIndex = 8
		plate.Parent = area
		SuperheroTheme.corner(plate, 3)
		local plateStroke = SuperheroTheme.stroke(plate, Origins.COLORS[origin], 1.5)

		local icon = SuperheroTheme.icon(
			"Icon",
			UiIcons.Origins[origin],
			UDim2.fromScale(0.5, 0.5),
			UDim2.fromScale(0.84, 0.84),
			plate,
			true
		)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.ZIndex = 9

		-- The top and bottom names sit above and below their icons; the side ones sit beside theirs,
		-- on the outside, so they don't run into the icon.
		local side = math.round(math.sin(math.rad(angle)) * 10) / 10
		local namePlace = if side == 0
			then onRing(angle, NAME_RADIUS)
			else Vector2.new(place.X + math.sign(side) * (ICON_SIZE / 2 + NAME_GAP), place.Y)
		local name = SuperheroTheme.text(
			"Name",
			string.upper(origin),
			Origins.COLORS[origin],
			UDim2.fromScale(namePlace.X, namePlace.Y),
			UDim2.fromScale(NAME_WIDTH, 0.06),
			area,
			{
				strokeThickness = 1.5,
				zIndex = 8,
				align = if side > 0
					then Enum.TextXAlignment.Left
					elseif side < 0 then Enum.TextXAlignment.Right
					else Enum.TextXAlignment.Center,
			}
		)
		name.AnchorPoint = Vector2.new(if side > 0 then 0 elseif side < 0 then 1 else 0.5, 0.5)

		nodes[origin] = { plate = plate, plateStroke = plateStroke, icon = icon, name = name }
		plate.Activated:Connect(function()
			SoundPlayer.play("ui_filter")
			show(ring, origin)
		end)
	end

	local arrows: { [Origin]: Arrow } = {}
	for _, origin in Origins.RING do
		arrows[origin] = buildArrow(places[origin], places[Origins.beats(origin)], area)
	end

	local titleLabel = richText("Origin", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.36, 0.09), COLORS.White, area)
	local beatsLabel = richText("Beats", UDim2.fromScale(0.5, 0.53), UDim2.fromScale(0.36, 0.06), COLORS.OffWhite, area)
	local weakLabel = richText("Weak", UDim2.fromScale(0.5, 0.61), UDim2.fromScale(0.36, 0.06), COLORS.OffWhite, area)
	local ruleLabel = richText("Rule", UDim2.fromScale(0.5, 1.05), UDim2.fromScale(1.4, 0.07), COLORS.GoldLight, area)

	ring = {
		nodes = nodes,
		arrows = arrows,
		titleLabel = titleLabel,
		beatsLabel = beatsLabel,
		weakLabel = weakLabel,
		ruleLabel = ruleLabel,
		shown = Origins.RING[1],
	}
	show(ring, ring.shown)
	return ring
end

-- Lights up `origin` on the ring.
OriginRing.show = show

-- Builds the window (hidden) on `parent`. zIndex puts it over what's already there.
function OriginRing.create(parent: Frame, zIndex: number): OriginRing
	local modal = SuperheroTheme.modal({
		name = "OriginRing",
		title = "ORIGINS",
		parent = parent,
		size = UDim2.fromScale(0.5, 0.8),
	})
	modal.shade.ZIndex = zIndex
	local content = modal.content
	local chart = OriginRing.chart(content, UDim2.fromScale(0.5, 0.02), UDim2.fromScale(1, 0.78), 6)

	chart.ruleLabel.Position = UDim2.fromScale(0.5, 0.855)
	chart.ruleLabel.Size = UDim2.fromScale(0.94, 0.07)
	chart.ruleLabel.Parent = content
	SuperheroTheme.text(
		"Where",
		"ORIGINS DON'T COUNT IN INFINITE",
		COLORS.Muted,
		UDim2.fromScale(0.1, 0.9),
		UDim2.fromScale(0.8, 0.06),
		content,
		{ strokeThickness = 1.3, zIndex = 8 }
	)

	local ring: OriginRing = { modal = modal, chart = chart }
	modal.closeButton.root.Activated:Connect(function()
		OriginRing.close(ring)
	end)
	modal.shade.Activated:Connect(function()
		OriginRing.close(ring)
	end)
	return ring
end

-- Opens the window on `origin`.
function OriginRing.open(ring: OriginRing, origin: Origin)
	show(ring.chart, origin)
	ring.modal.shade.Visible = true
	ring.modal.panelScale.Scale = 0.92
	TweenService:Create(ring.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function OriginRing.close(ring: OriginRing)
	if ring.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	ring.modal.shade.Visible = false
end

function OriginRing.isOpen(ring: OriginRing): boolean
	return ring.modal.shade.Visible
end

return OriginRing
