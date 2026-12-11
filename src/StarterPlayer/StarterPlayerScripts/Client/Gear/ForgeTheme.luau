--!strict
-- The GEAR screen's blacksmith look (owner, 2026-12-11: "change the ui a bit, so its not just our
-- classic boring ui. maybe have a blacksmith theme"). Claude's design: soot-black forged iron with
-- brass rivets (UiIcons.Slices.Panels.Forge), glowing hot-metal EMBER buttons for what can be done,
-- IRON for what can't and BRASS for the rest, a forge glow breathing along the bottom with embers
-- drifting up from it, and a hammer blow with sparks when a piece is powered up, reforged or crafted.
-- The art is made by tools/ui/make_ui_sprites.py (the slices) and make_icons.py (hammer, flame).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type ButtonPalette = SuperheroTheme.ButtonPalette

local SLICES = UiIcons.Slices

local ForgeTheme = {}

ForgeTheme.COLORS = {
	Soot = Color3.fromRGB(26, 20, 18),
	SootLight = Color3.fromRGB(48, 38, 34),
	Iron = Color3.fromRGB(104, 96, 92),
	IronLight = Color3.fromRGB(160, 150, 142),
	IronDeep = Color3.fromRGB(52, 46, 46),
	Ember = Color3.fromRGB(240, 110, 30),
	EmberLight = Color3.fromRGB(255, 176, 72),
	EmberGlow = Color3.fromRGB(255, 222, 136),
	EmberDeep = Color3.fromRGB(136, 40, 12),
	Brass = Color3.fromRGB(214, 160, 70),
	BrassLight = Color3.fromRGB(255, 232, 160),
	BrassDeep = Color3.fromRGB(120, 78, 26),
	-- Warm white text on soot, and dim text for what can't be used.
	Ash = Color3.fromRGB(246, 232, 214),
	Cinder = Color3.fromRGB(170, 154, 142),
}
local COLORS = ForgeTheme.COLORS

-- Hot metal: what the screen's main buttons and the chosen tab are.
ForgeTheme.EMBER = {
	top = COLORS.EmberGlow,
	mid = COLORS.Ember,
	deep = COLORS.EmberDeep,
	text = Color3.fromRGB(255, 255, 255),
	slice = SLICES.Buttons.Ember,
} :: ButtonPalette
-- Cold iron: the other tabs, and buttons that can't be used now.
ForgeTheme.IRON = {
	top = COLORS.IronLight,
	mid = COLORS.Iron,
	deep = COLORS.IronDeep,
	text = COLORS.Cinder,
	slice = SLICES.Buttons.Iron,
} :: ButtonPalette
-- Brass: AUTO, KEEP OLD, the act tabs.
ForgeTheme.BRASS = {
	top = COLORS.BrassLight,
	mid = COLORS.Brass,
	deep = COLORS.BrassDeep,
	text = Color3.fromRGB(255, 255, 255),
	slice = SLICES.Buttons.Brass,
} :: ButtonPalette

-- The iron plate's 9-slice centre (a 32 by 32 drawing at 3x, with a 10 pixel border) and how big
-- its border shows.
local PLATE_CENTER = Rect.new(30, 30, 66, 66)
local PLATE_SCALE = 0.5
local PLATE_INSET = 9

-- A riveted iron plate. Returns it and the soot inside it, where its contents go.
function ForgeTheme.plate(
	name: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	zIndex: number
): (ImageLabel, Frame)
	local plate = Instance.new("ImageLabel")
	plate.Name = name
	plate.BackgroundTransparency = 1
	plate.Image = SLICES.Panels.Forge
	plate.ResampleMode = Enum.ResamplerMode.Pixelated
	plate.ScaleType = Enum.ScaleType.Slice
	plate.SliceCenter = PLATE_CENTER
	plate.SliceScale = PLATE_SCALE
	plate.Position = position
	plate.Size = size
	plate.ZIndex = zIndex
	plate.Parent = parent
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(PLATE_INSET, PLATE_INSET)
	body.Size = UDim2.new(1, -PLATE_INSET * 2, 1, -PLATE_INSET * 2)
	body.ClipsDescendants = true
	body.ZIndex = zIndex + 1
	body.Parent = plate
	return plate, body
end

-- One ember rising from the bottom of `holder` and fading out.
local function ember(holder: Frame)
	local size = math.random(2, 4)
	local spark = Instance.new("Frame")
	spark.Name = "Ember"
	spark.BorderSizePixel = 0
	spark.BackgroundColor3 = if math.random() < 0.3 then COLORS.EmberGlow else COLORS.EmberLight
	spark.BackgroundTransparency = 0.15
	spark.AnchorPoint = Vector2.new(0.5, 0.5)
	local x = math.random()
	spark.Position = UDim2.fromScale(x, 1.02)
	spark.Size = UDim2.fromOffset(size, size)
	spark.ZIndex = holder.ZIndex
	spark.Parent = holder
	local time = 2.2 + math.random() * 1.6
	TweenService:Create(spark, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.08, 0.6 + math.random() * 0.2),
		BackgroundTransparency = 1,
	}):Play()
	task.delay(time, spark.Destroy, spark)
end

-- Turns a theme window (SuperheroTheme.modal) into the forge: an iron frame with brass rivets and a
-- brass title plaque, soot inside, and the forge's glow and embers along the bottom while it shows.
function ForgeTheme.dressModal(modal: SuperheroTheme.Modal)
	local panel = modal.panel
	panel.rimGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLORS.IronLight),
		ColorSequenceKeypoint.new(0.42, COLORS.Iron),
		ColorSequenceKeypoint.new(1, COLORS.IronDeep),
	})
	local body = panel.body
	local bodyGradient = body:FindFirstChildOfClass("UIGradient")
	if bodyGradient then
		bodyGradient.Color = ColorSequence.new(COLORS.SootLight, COLORS.Soot)
	end
	local halftone = body:FindFirstChild("Halftone")
	if halftone and halftone:IsA("GuiObject") then
		halftone.Visible = false
	end
	for _, rivet in panel.rivets do
		rivet.BackgroundColor3 = COLORS.BrassLight
		rivet.Size = UDim2.fromOffset(4, 4)
	end
	local plaque = modal.titleLabel.Parent
	if plaque and plaque:IsA("ImageLabel") then
		plaque.Image = SLICES.Buttons.Brass
	end

	-- The forge's glow along the bottom, breathing.
	local glow = Instance.new("Frame")
	glow.Name = "ForgeGlow"
	glow.BackgroundColor3 = COLORS.Ember
	glow.BorderSizePixel = 0
	glow.AnchorPoint = Vector2.new(0, 1)
	glow.Position = UDim2.fromScale(0, 1)
	glow.Size = UDim2.fromScale(1, 0.42)
	glow.ZIndex = 4
	glow.Parent = body
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.62),
	})
	fade.Parent = glow
	TweenService:Create(
		glow,
		TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundColor3 = COLORS.EmberDeep }
	):Play()

	-- Embers drift up over the bottom of the window while it shows: few and tiny, so they never hide
	-- the text.
	local embers = Instance.new("Frame")
	embers.Name = "Embers"
	embers.BackgroundTransparency = 1
	embers.Size = UDim2.fromScale(1, 1)
	embers.ZIndex = 20
	embers.Parent = body
	task.spawn(function()
		while embers.Parent do
			if modal.shade.Visible then
				ember(embers)
			end
			task.wait(0.3)
		end
	end)
end

-- A burst of sparks from `at` in `parent` (scale), mostly upward, like hot metal under a hammer.
function ForgeTheme.sparks(parent: GuiObject, at: Vector2, count: number, zIndex: number)
	for _ = 1, count do
		local spark = Instance.new("Frame")
		spark.Name = "Spark"
		spark.BorderSizePixel = 0
		spark.BackgroundColor3 = if math.random() < 0.4 then COLORS.EmberGlow else COLORS.EmberLight
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(at.X, at.Y)
		local size = math.random(3, 6)
		spark.Size = UDim2.fromOffset(size, size)
		spark.ZIndex = zIndex
		spark.Parent = parent
		-- Upward half of the circle, a little past level on each side.
		local angle = -math.pi * (-0.1 + math.random() * 1.2)
		local reach = 0.18 + math.random() * 0.32
		local time = 0.35 + math.random() * 0.3
		TweenService:Create(spark, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(at.X + math.cos(angle) * reach, at.Y + math.sin(angle) * reach),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(1, 1),
		}):Play()
		task.delay(time, spark.Destroy, spark)
	end
end

-- A hammer blow on `stage` (where the piece's picture is): the hammer swings down onto it, the
-- stage jolts and sparks fly.
function ForgeTheme.strike(stage: GuiObject, zIndex: number)
	local hammer = SuperheroTheme.icon(
		"Hammer",
		UiIcons.Hammer,
		UDim2.fromScale(0.8, 0.12),
		UDim2.fromScale(0.3, 0.62),
		stage,
		true
	)
	hammer.AnchorPoint = Vector2.new(0.5, 0.5)
	hammer.Rotation = 55
	hammer.ZIndex = zIndex
	local swing = TweenService:Create(hammer, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.fromScale(0.64, 0.4),
		Rotation = -25,
	})
	swing.Completed:Connect(function()
		ForgeTheme.sparks(stage, Vector2.new(0.52, 0.55), 14, zIndex)
		local home = stage:GetAttribute("Home")
		if typeof(home) ~= "UDim2" then
			home = stage.Position
			stage:SetAttribute("Home", home)
		end
		local rest = home :: UDim2
		stage.Position = rest + UDim2.fromOffset(0, 4)
		TweenService:Create(stage, TweenInfo.new(0.22, Enum.EasingStyle.Bounce), { Position = rest }):Play()
		TweenService:Create(hammer, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
			ImageTransparency = 1,
			Rotation = 5,
			Position = UDim2.fromScale(0.72, 0.24),
		}):Play()
		task.delay(0.3, hammer.Destroy, hammer)
	end)
	swing:Play()
end

return ForgeTheme
