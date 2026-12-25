--!strict
-- The raised look of a near-black button (SuperheroTheme.BUTTONS.Black): the same rows of pixels the other arcade
-- buttons have in their picture (tools/ui/make_ui_sprites.py, make_arcade_button), a light top edge over the face
-- and a lip under it, with the lip in the rainbow. A chosen one has its ink outline in the rainbow too, so it's
-- never bigger than the buttons beside it. `face` is the button's picture; what's on it stays above.

local Rainbow = require(script.Parent.Rainbow)

local RainbowEdge = {}

export type RainbowEdge = {
	-- Off while the button has another color.
	root: Frame,
	-- The rainbow outline, on while the button is the chosen one.
	rim: UIStroke,
	-- The caller's to color (`Rainbow.flow`).
	gradients: { UIGradient },
}

-- One pixel of a button's picture on the screen: 3 image pixels at the buttons' slice scale (0.65).
local PIXEL = 2

-- The rows, in pixels from the top (`y`) or from the foot (`foot`). Without a `height` it's the rest of the button.
type Row = { y: number?, foot: number?, height: number?, inset: number, color: Color3, rainbow: boolean? }
local ROWS: { Row } = {
	{ y = 1, height = 1, inset = 2, color = Color3.fromRGB(132, 138, 172) },
	{ y = 2, height = 3, inset = 1, color = Color3.fromRGB(50, 52, 74) },
	-- The sides stay the picture's own: lighter on the left, darker on the right.
	{ y = 5, foot = 5, inset = 2, color = Color3.fromRGB(24, 25, 38) },
	{ foot = 5, height = 1, inset = 1, color = Color3.fromRGB(12, 12, 20) },
	-- Greys under the rainbow: how dark the lip is.
	{ foot = 4, height = 2, inset = 1, color = Color3.fromRGB(196, 196, 196), rainbow = true },
	{ foot = 2, height = 1, inset = 2, color = Color3.fromRGB(134, 134, 134), rainbow = true },
}

function RainbowEdge.create(face: ImageLabel): RainbowEdge
	local gradients: { UIGradient } = {}
	local root = Instance.new("Frame")
	root.Name = "RainbowEdge"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = face.ZIndex
	root.Parent = face

	for _, row in ROWS do
		local strip = Instance.new("Frame")
		strip.Name = if row.rainbow then "Lip" else "Row"
		strip.BorderSizePixel = 0
		strip.BackgroundColor3 = row.color
		strip.ZIndex = face.ZIndex
		local inset = row.inset * PIXEL
		if row.height then
			strip.Position =
				UDim2.new(0, inset, if row.foot then 1 else 0, (if row.foot then -row.foot else row.y or 0) * PIXEL)
			strip.Size = UDim2.new(1, -2 * inset, 0, row.height * PIXEL)
		else
			local top, foot = (row.y or 0) * PIXEL, (row.foot or 0) * PIXEL
			strip.Position = UDim2.fromOffset(inset, top)
			strip.Size = UDim2.new(1, -2 * inset, 1, -top - foot)
		end
		strip.Parent = root
		if row.rainbow then
			table.insert(gradients, Rainbow.paint(strip))
		end
	end

	-- Drawn over the picture's outline, its corners cut like the picture's.
	local outline = Instance.new("Frame")
	outline.Name = "Outline"
	outline.BackgroundTransparency = 1
	outline.Position = UDim2.fromOffset(PIXEL, PIXEL)
	outline.Size = UDim2.new(1, -2 * PIXEL, 1, -2 * PIXEL)
	outline.ZIndex = face.ZIndex + 1
	outline.Parent = root
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.new(1, 1, 1)
	rim.Thickness = PIXEL
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.LineJoinMode = Enum.LineJoinMode.Bevel
	rim.Parent = outline
	table.insert(gradients, Rainbow.paint(rim))

	return { root = root, rim = rim, gradients = gradients }
end

return RainbowEdge
