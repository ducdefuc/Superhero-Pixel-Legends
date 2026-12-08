--!strict
-- The game's screen: a 16:9 canvas as big as fits on the screen, with black bars around it.
-- Everything inside is placed with Scale sizes, so it looks the same on a phone and a monitor.

local Players = game:GetService("Players")

local ASPECT_RATIO = 16 / 9

local PixelCanvas = {}

-- Makes a ScreenGui with a canvas in it and returns both. Higher displayOrder draws on top.
function PixelCanvas.create(name: string, displayOrder: number): (ScreenGui, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = displayOrder
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BorderSizePixel = 0
	backdrop.Parent = gui

	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	canvas.ClipsDescendants = true
	canvas.Parent = backdrop

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = ASPECT_RATIO
	aspect.Parent = canvas

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, canvas
end

-- A see-through frame covering the whole canvas, for keeping things in drawing order.
function PixelCanvas.layer(canvas: Frame, name: string, zIndex: number): Frame
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.ZIndex = zIndex
	layer.Parent = canvas
	return layer
end

return PixelCanvas
