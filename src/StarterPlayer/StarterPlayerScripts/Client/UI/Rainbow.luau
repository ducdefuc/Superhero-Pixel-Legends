--!strict
-- The LIMITED look: a rainbow that keeps flowing through a text, a stroke or a steel trim, without the seam a
-- moving UIGradient has. Paint what should have it, then set every gradient to the same `flow` each frame.

local Rainbow = {}

local STOPS = 8
-- How much of the color wheel shows at once, and how strong the colors are (light enough to read as text).
local SPAN, STRENGTH = 0.8, 0.64

-- The rainbow at `phase`, which starts over at every whole number.
function Rainbow.flow(phase: number): ColorSequence
	local keys = table.create(STOPS + 1)
	for stop = 0, STOPS do
		local along = stop / STOPS
		local color = Color3.fromHSV((along * SPAN - phase) % 1, STRENGTH, 1)
		keys[stop + 1] = ColorSequenceKeypoint.new(along, color)
	end
	return ColorSequence.new(keys)
end

-- One color of it, for pictures that take a single tint.
function Rainbow.color(phase: number, strength: number?): Color3
	return Color3.fromHSV(-phase % 1, strength or STRENGTH, 1)
end

-- Makes `object` (white, or a steel trim) show the rainbow. The gradient is the caller's to move.
function Rainbow.paint(object: Instance, rotation: number?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Rainbow"
	gradient.Color = Rainbow.flow(0)
	gradient.Rotation = rotation or 0
	gradient.Parent = object
	return gradient
end

return Rainbow
