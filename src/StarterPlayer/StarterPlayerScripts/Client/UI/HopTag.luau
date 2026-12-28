--!strict
-- A small red tag that draws the eye to a button, in the look of RECRUIT's LIMITED BANNER! tag: NEW SKINS! on the
-- battle screen's SHOP tile and on the shop's SKINS tab, and the time left on its LIMITED tab (owner, 2026-12-28).
-- It breathes, and every few seconds it hops, shakes and a light runs over it. Add it once, then `step` it each
-- frame. It's only a picture: a tap on it is a tap on the button.

local Rainbow = require(script.Parent.Rainbow)
local SuperheroTheme = require(script.Parent.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local scale = UDim2.fromScale

-- Breathing: how far and how fast.
local SWING, SPEED = 0.04, 5.2
-- Seconds between two hops, how long one takes, how much bigger the tag gets in it, and how far it shakes
-- (degrees) and how often.
local HOP_EVERY, HOP_TIME, HOP_GROW = 2.8, 0.7, 0.16
local SHAKE, SHAKES = 7, 3
-- The letters are about half as tall as their boxes, so the boxes are taller than the tag and two lines' lap over
-- each other. Both as shares of the tag: the boxes' height together, and from one line to the next.
local BOXES, LINE_STEP = 1.24, 0.45

export type Look = {
	name: string,
	-- Its middle and its size, as shares of the button.
	place: UDim2,
	size: UDim2,
	tilt: number,
	-- One or two lines, the top one first.
	lines: { { text: string, color: Color3 } },
	-- What's limited has a rainbow rim; the others' is ink.
	rainbow: boolean?,
	-- Seconds its hops come after another's, so that two beside each other take turns.
	after: number?,
}

export type Tag = {
	root: Frame,
	zoom: UIScale,
	-- The light that runs over it.
	glint: UIGradient,
	lines: { TextLabel },
	-- The rainbow rim's, for the caller to color (`Rainbow.flow`).
	rainbow: UIGradient?,
	tilt: number,
	after: number,
}

local HopTag = {}

function HopTag.add(button: GuiObject, look: Look): Tag
	local root = Instance.new("Frame")
	root.Name = look.name
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = look.place
	root.Size = look.size
	root.Rotation = look.tilt
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.ZIndex = 12
	root.Parent = button
	SuperheroTheme.corner(root, 3)
	SuperheroTheme.triGradient(root, COLORS.CrimsonLight, COLORS.Crimson, COLORS.CrimsonDeep)
	local rim = SuperheroTheme.stroke(root, if look.rainbow then COLORS.White else COLORS.Ink, 2)
	local zoom = Instance.new("UIScale")
	zoom.Parent = root

	-- A gradient moves and not a bar, because a tilted frame doesn't clip what's in it.
	local light = Instance.new("Frame")
	light.Name = "Glint"
	light.BackgroundColor3 = COLORS.White
	light.BorderSizePixel = 0
	light.Size = scale(1, 1)
	light.ZIndex = 1
	light.Parent = root
	SuperheroTheme.corner(light, 3)
	local glint = Instance.new("UIGradient")
	glint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	glint.Rotation = 20
	glint.Offset = Vector2.new(-1, 0)
	glint.Parent = light

	local lines = {}
	local height = BOXES / #look.lines
	for index, line in look.lines do
		local middle = 0.5 + (index - (#look.lines + 1) / 2) * LINE_STEP
		local label = SuperheroTheme.text(
			`Line{index}`,
			line.text,
			line.color,
			scale(0.04, middle - height / 2),
			scale(0.92, height),
			root,
			{ strokeThickness = 1.8, zIndex = 2 }
		)
		table.insert(lines, label)
	end
	return {
		root = root,
		zoom = zoom,
		glint = glint,
		lines = lines,
		rainbow = if look.rainbow then Rainbow.paint(rim) else nil,
		tilt = look.tilt,
		after = look.after or 0,
	}
end

function HopTag.step(tag: Tag, now: number)
	local at = now - tag.after
	-- 0 to 1 through a hop, and 1 until the next one.
	local hop = math.min(at % HOP_EVERY / HOP_TIME, 1)
	local rest = 1 - hop
	tag.zoom.Scale = 1 + SWING * math.sin(at * SPEED) + HOP_GROW * math.sin(hop * math.pi) * rest
	tag.root.Rotation = tag.tilt + SHAKE * math.sin(hop * SHAKES * 2 * math.pi) * rest
	tag.glint.Offset = Vector2.new(hop * 2 - 1, 0)
end

return HopTag
