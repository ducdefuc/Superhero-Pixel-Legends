--!strict
-- The game's screen: a centered 16:9 safe canvas inside a full-screen viewport backdrop.
-- Gameplay, fighters, and HUD stay in crisp 16:9 Scale coordinates so nothing stretches, while
-- backgrounds and full-screen overlays extend edge-to-edge with zero black bars on phones or PC.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local ASPECT_RATIO = 16 / 9
local BACKDROP_COLOR = Color3.fromRGB(10, 13, 24)

local PixelCanvas = {}

-- Makes a ScreenGui with a centered 16:9 canvas inside an edge-to-edge full-screen backdrop.
-- Higher displayOrder draws on top.
function PixelCanvas.create(name: string, displayOrder: number): (ScreenGui, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = displayOrder
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = BACKDROP_COLOR
	backdrop.BorderSizePixel = 0
	backdrop.ClipsDescendants = true
	backdrop.Parent = gui

	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	canvas.ClipsDescendants = false
	canvas.Parent = backdrop

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = ASPECT_RATIO
	aspect.Parent = canvas

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, canvas
end

-- Makes a transparent full-width HUD ScreenGui sized to the device's safe area (edge-to-edge on
-- PC, inset past camera notches/home bar on phones), so HUD edges pin cleanly on every device.
function PixelCanvas.createSafeHud(name: string, displayOrder: number): (ScreenGui, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = displayOrder
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root = Instance.new("Frame")
	root.Name = "HudRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, root
end

-- Makes a transparent full-screen overlay ScreenGui with a centered 16:9 canvas (for CutIn, Menu,
-- and Reveal drawn above the adaptive HUD).
function PixelCanvas.createOverlay(name: string, displayOrder: number): (ScreenGui, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = displayOrder
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local holder = Instance.new("Frame")
	holder.Name = "Backdrop"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Parent = gui

	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	canvas.ClipsDescendants = false
	canvas.Parent = holder

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = ASPECT_RATIO
	aspect.Parent = canvas

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, canvas
end

-- Returns (viewW, viewH, topbarRightPx, topbarBottomPx) in pixels inside a DeviceSafeInsets HUD frame.
function PixelCanvas.hudMetrics(hudRoot: Frame): (number, number, number, number)
	local size = hudRoot.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return 1920, 1080, 0, 0
	end
	local inset = GuiService.TopbarInset
	if inset.Height <= 0 then
		return size.X, size.Y, 0, 0
	end
	local guiInset = GuiService:GetGuiInset()
	local origin = hudRoot.AbsolutePosition + guiInset
	local topbarRightPx = math.clamp(inset.Min.X - origin.X, 0, size.X * 0.48)
	local topbarBottomPx = math.clamp(inset.Max.Y - origin.Y, 0, size.Y * 0.25)
	return size.X, size.Y, topbarRightPx, topbarBottomPx
end

-- Calls `onUpdate(viewW, viewH, topbarRightPx, topbarBottomPx)` now and on every resize/topbar change.
function PixelCanvas.onHudMetricsChanged(hudRoot: Frame, onUpdate: (number, number, number, number) -> ())
	local function update()
		onUpdate(PixelCanvas.hudMetrics(hudRoot))
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	hudRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	hudRoot:GetPropertyChangedSignal("AbsolutePosition"):Connect(update)
	update()
end

-- Returns how many 16:9 canvas widths and heights the full viewport spans (>= 1 on each axis).
function PixelCanvas.viewportScale(canvas: Frame): (number, number)
	local backdrop = canvas.Parent
	if backdrop == nil or not backdrop:IsA("GuiObject") then
		return 1, 1
	end
	local canvasSize = canvas.AbsoluteSize
	local viewSize = backdrop.AbsoluteSize
	if canvasSize.X <= 0 or canvasSize.Y <= 0 or viewSize.X <= 0 or viewSize.Y <= 0 then
		return 1, 1
	end
	return math.max(1, viewSize.X / canvasSize.X), math.max(1, viewSize.Y / canvasSize.Y)
end

-- Calls `onUpdate(scaleX, scaleY)` now and whenever the viewport or canvas resizes.
function PixelCanvas.onViewportScaleChanged(canvas: Frame, onUpdate: (number, number) -> ())
	local function update()
		onUpdate(PixelCanvas.viewportScale(canvas))
	end
	local backdrop = canvas.Parent
	if backdrop and backdrop:IsA("GuiObject") then
		backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	end
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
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

-- Returns (safeLeftX, safeBottomY) in canvas Scale (0..1) cleared of Roblox's top-left CoreGui
-- controls (menu/chat/voice pill), so HUD elements can stay completely unobstructed on phones.
function PixelCanvas.topbarSafeBounds(frame: Frame): (number, number)
	local size = frame.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return 0, 0
	end
	local inset = GuiService.TopbarInset
	if inset.Height <= 0 then
		return 0, 0
	end
	-- With ScreenInsets.None, ScreenGui.AbsolutePosition.Y is the physical screen top while
	-- TopbarInset.Min.X aligns with the DeviceSafeArea X origin (frame.AbsolutePosition.X + guiInset.X).
	local guiInset = GuiService:GetGuiInset()
	local screenGui = frame:FindFirstAncestorOfClass("ScreenGui")
	local screenTopY = if screenGui then screenGui.AbsolutePosition.Y else -guiInset.Y
	local safeLeftX = math.clamp((inset.Min.X - (frame.AbsolutePosition.X + guiInset.X)) / size.X, 0, 0.45)
	local safeBottomY = math.clamp((inset.Max.Y - (frame.AbsolutePosition.Y - screenTopY)) / size.Y, 0, 0.25)
	return safeLeftX, safeBottomY
end

-- Calls `onUpdate(safeLeftX, safeBottomY)` now and whenever the screen or Roblox topbar changes.
function PixelCanvas.onTopbarChanged(frame: Frame, onUpdate: (number, number) -> ())
	local function update()
		onUpdate(PixelCanvas.topbarSafeBounds(frame))
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(update)
	update()
end

return PixelCanvas
