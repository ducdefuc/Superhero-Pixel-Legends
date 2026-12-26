--!strict
-- The Last Decree's original pixel inserts. Each block is in whole sprite pixels.
local Set = {}
local rgb = Color3.fromRGB
local ink, void = rgb(6, 5, 14), rgb(21, 17, 34)
local slate, cream = rgb(45, 40, 65), rgb(255, 244, 218)
local rust, brass, gold = rgb(122, 62, 20), rgb(222, 132, 27), rgb(255, 220, 69)

local function block(parent: Frame, color: Color3, x: number, y: number, w: number, h: number, layer: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Pixels"
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = layer
	f.Parent = parent
	return f
end

-- Near gate moving faster than the palace behind it. The two halves pass the lens.
function Set.gate(parent: Frame, side: number)
	local function tile(x: number, y: number, w: number, h: number, c: Color3)
		block(parent, c, side * x, y, w, h, 1)
	end
	tile(0, 0, 42, 158, ink)
	tile(-19, 0, 3, 155, slate)
	tile(-20, 0, 1, 155, rust)
	tile(-13, 0, 5, 155, void)
	tile(9, 0, 13, 155, void)
	for _, s in { -1, 1 } do
		tile(0, s * 36, 49, 6, ink)
		tile(-2, s * 36, 45, 1, brass)
		tile(-8, s * 32, 28, 2, slate)
		tile(-2, s * 28, 1, 14, rust)
		tile(-6, s * 17, 1, 13, slate)
		tile(2, s * 17, 1, 13, slate)
	end
	for i = 0, 6 do
		tile(-2, 0, 2 * i + 1, 26 - i * 4, brass)
	end
	for i = 0, 5 do
		tile(-2, 0, 2 * i + 1, 22 - i * 4, ink)
	end
	tile(-2, 0, 3, 10, gold)
	tile(-2, 0, 5, 6, brass)
	tile(-2, 0, 1, 6, cream)
end

return Set
