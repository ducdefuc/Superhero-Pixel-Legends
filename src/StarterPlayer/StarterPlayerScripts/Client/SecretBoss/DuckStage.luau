--!strict
-- The secret boss standing on his map in a window (SecretBossPrompt, SecretBossResult): his sheet's idle frames, or
-- one pose held.
local Features = game:GetService("ReplicatedStorage").Features
local RunService = game:GetService("RunService")

local SecretBoss = require(Features.SecretBoss.SecretBoss)
local SpriteSheets = require(Features.Sprites.SpriteSheets)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C, scale = Theme.COLORS, UDim2.fromScale
local FRAME_SECONDS = 0.42

local DuckStage = {}

local function layer(name: string, parent: Instance, zIndex: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.BorderSizePixel = 0
	image.Size = scale(1, 1)
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ZIndex = zIndex
	image.Parent = parent
	return image
end

-- `duck` is where he stands (his feet, in shares of the picture) and how tall he is. Returns the picture and how to
-- hold a pose ("death", or nil for the idle frames).
function DuckStage.create(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	duck: { x: number, y: number, height: number },
	zIndex: number
): (Frame, (pose: string?) -> ())
	local art = SpriteSheets.enemies[SecretBoss.ID]
	local root = Instance.new("Frame")
	root.Name = "Stage"
	root.BackgroundColor3 = C.Track
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Position = position
	root.Size = size
	root.ZIndex = zIndex
	root.Parent = parent
	Theme.stroke(root, C.Gold, 2)
	local map = layer("Map", root, zIndex)
	map.Image = SpriteSheets.backgrounds[SecretBoss.BOSS.background].image
	map.ScaleType = Enum.ScaleType.Crop
	map.ImageColor3 = Color3.fromRGB(150, 150, 170)

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundColor3 = C.Ink
	shadow.BackgroundTransparency = 0.45
	shadow.BorderSizePixel = 0
	shadow.Position = scale(duck.x, duck.y - 0.01)
	shadow.Size = scale(0.2, 0.05)
	shadow.ZIndex = zIndex + 1
	shadow.Parent = root
	Theme.corner(shadow, 100)

	-- His body stands on the bottom of the sheet's cell.
	local cell, body = art.cellSize, art.bodySize
	local holder = Instance.new("Frame")
	holder.Name = "Duck"
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.BackgroundTransparency = 1
	holder.Position = scale(duck.x, duck.y)
	holder.Size = scale(1, duck.height * cell.Y / body.Y)
	holder.ZIndex = zIndex + 2
	holder.Parent = root
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = cell.X / cell.Y
	aspect.DominantAxis = Enum.DominantAxis.Height
	aspect.AspectType = Enum.AspectType.ScaleWithParentSize
	aspect.Parent = holder
	local sprite = layer("Sprite", holder, zIndex + 2)
	sprite.ScaleType = Enum.ScaleType.Fit

	local held: number? = nil
	local shown = 0
	local function show(frame: number)
		if frame == shown then
			return
		end
		shown = frame
		local index = (frame - 1) % art.perImage
		sprite.Image = art.images[(frame - 1) // art.perImage + 1]
		sprite.ImageRectSize = cell
		sprite.ImageRectOffset = Vector2.new(index % art.columns * cell.X, index // art.columns * cell.Y)
	end
	show(art.idle[1])
	local since = os.clock()
	local connection = RunService.Heartbeat:Connect(function()
		show(held or art.idle[math.floor((os.clock() - since) / FRAME_SECONDS) % #art.idle + 1])
	end)
	root.Destroying:Once(function()
		connection:Disconnect()
	end)
	return root, function(pose: string?)
		held = if pose then (art :: any)[pose] else nil
	end
end

return DuckStage
