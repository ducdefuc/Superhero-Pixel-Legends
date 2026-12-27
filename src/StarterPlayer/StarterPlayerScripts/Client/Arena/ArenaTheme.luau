--!strict
-- The arena's look (docs/ARENA.md, "The look"): a colosseum at dusk. Sandstone, bronze and crimson cloth in place of
-- the other menus' blue steel. The window's border, torches and title, its cards, the player's standard, stalls,
-- wreaths and petals; the pictures are UiIcons.Arena (tools/ui/make_arena_art.py).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local ART = UiIcons.Arena
local INK = SuperheroTheme.COLORS.Ink
local WHITE = SuperheroTheme.COLORS.White
local at = UDim2.fromScale

local ArenaTheme = {}

ArenaTheme.COLORS = {
	-- Headlines, everyday words and the ones that matter less, all on dark stone.
	Gold = Color3.fromRGB(255, 218, 112),
	Sand = Color3.fromRGB(255, 232, 190),
	Dust = Color3.fromRGB(206, 182, 164),
	-- A card's stone, top and bottom, and the darker stone of a plate inside one.
	StoneTop = Color3.fromRGB(74, 52, 52),
	StoneBottom = Color3.fromRGB(38, 25, 32),
	Pit = Color3.fromRGB(30, 19, 26),
	Bronze = Color3.fromRGB(206, 146, 52),
	Crimson = Color3.fromRGB(190, 34, 50),
}

local C = ArenaTheme.COLORS

-- The top three of the ladder.
ArenaTheme.MEDALS = { Color3.fromRGB(255, 206, 74), Color3.fromRGB(214, 224, 240), Color3.fromRGB(232, 146, 84) }

-- The torch's strip: four frames of 60 by 120.
local TORCH_FRAME = Vector2.new(60, 120)
local TORCH_FRAMES = 4
local TORCH_TIME = 0.11
-- The window's border: its thickness as a share of the window's height, in pixels at least and at most, and how much
-- of it hangs outside. A tile of it is six times as long as thick.
local EDGE, EDGE_LEAST, EDGE_MOST = 0.036, 10, 26
local EDGE_OUT = 0.62
local EDGE_LONG = 6
-- Seconds between two embers, and the petals of a win.
local EMBER_EVERY = 0.5
local PETALS = 46

function ArenaTheme.picture(
	name: string,
	image: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	z: number,
	scaleType: Enum.ScaleType?
): ImageLabel
	local made = Instance.new("ImageLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Image = image
	made.ScaleType = scaleType or Enum.ScaleType.Fit
	made.Position = position
	made.Size = size
	made.ZIndex = z
	made.Parent = parent
	return made
end

-- A box of dark stone.
function ArenaTheme.plate(name: string, position: UDim2, size: UDim2, parent: Instance, z: number): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = WHITE
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = z
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	SuperheroTheme.gradient(made, C.StoneTop, C.StoneBottom, 90)
	return made
end

-- A card: a plate in a sandstone frame with bronze bosses (ArenaTheme.trim restyles it).
function ArenaTheme.card(name: string, position: UDim2, size: UDim2, parent: Instance, z: number, scale: number?): Frame
	local made = ArenaTheme.plate(name, position, size, parent, z)
	SuperheroTheme.cardBevel(made, ART.FrameStone, z + 1, scale or 0.34)
	return made
end

-- A card's frame: gold where it's picked or yours, marble in `tint`, or the plain sandstone.
function ArenaTheme.trim(card: GuiObject, gold: boolean, tint: Color3?)
	local frame = card:FindFirstChild("Bevel")
	if frame and frame:IsA("ImageLabel") then
		frame.Image = if gold then ART.FrameGold elseif tint then ART.FramePale else ART.FrameStone
		frame.ImageColor3 = if gold then WHITE else tint or WHITE
	end
end

-- Every torch burning, and what it hangs on: it stands still while that's hidden.
local torches: { [ImageLabel]: GuiObject } = {}
local burning = false
local function burn()
	if burning then
		return
	end
	burning = true
	task.spawn(function()
		local frame = 0
		while next(torches) do
			frame += 1
			local order = 0
			for torch, root in torches do
				order += 1
				if torch.Parent == nil then
					torches[torch] = nil
				elseif root.Visible then
					torch.ImageRectOffset = Vector2.new((frame + order * 2) % TORCH_FRAMES * TORCH_FRAME.X, 0)
				end
			end
			task.wait(TORCH_TIME)
		end
		burning = false
	end)
end

-- A torch standing on (x, y), `height` of its parent's height.
function ArenaTheme.torch(parent: Instance, x: number, y: number, height: number, z: number, root: GuiObject)
	local torch = ArenaTheme.picture("Torch", ART.Torch, at(x, y), at(height / 2, height), parent, z)
	torch.AnchorPoint = Vector2.new(0.5, 1)
	torch.SizeConstraint = Enum.SizeConstraint.RelativeYY
	torch.ResampleMode = Enum.ResamplerMode.Pixelated
	torch.ImageRectSize = TORCH_FRAME
	torches[torch] = root
	burn()
end

-- A wreath around (x, y), `height` of its parent's height.
function ArenaTheme.laurel(parent: Instance, x: number, y: number, height: number, color: Color3, z: number): ImageLabel
	local made = ArenaTheme.picture("Laurel", ART.Laurel, at(x, y), at(height, height), parent, z)
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.ImageColor3 = color
	return made
end

-- The striped cloth over a stall, across the top of its parent.
function ArenaTheme.awning(parent: GuiObject, image: string, height: number, z: number): ImageLabel
	local made = ArenaTheme.picture("Awning", image, at(-0.012, -0.02), at(1.024, height), parent, z)
	made.ScaleType = Enum.ScaleType.Tile
	made.ResampleMode = Enum.ResamplerMode.Pixelated
	-- Whole pairs of stripes, about as wide as the cloth is drawn (28 by 22).
	local function lay()
		local size = made.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			made.TileSize = at(1 / math.max(1, math.round(size.X / (size.Y * 28 / 22))), 1)
		end
	end
	made:GetPropertyChangedSignal("AbsoluteSize"):Connect(lay)
	lay()
	return made
end

-- The player's standard: cloth in any color with gold trim, hanging from its rod. What's on it goes in the frame.
function ArenaTheme.standard(position: UDim2, size: UDim2, parent: Instance, z: number): (Frame, (color: Color3) -> ())
	local root = Instance.new("Frame")
	root.Name = "Standard"
	root.BackgroundTransparency = 1
	root.Position = position
	root.Size = size
	root.ZIndex = z
	root.Parent = parent
	local cloth = ArenaTheme.picture("Cloth", ART.BannerCloth, at(0, 0), at(1, 1), root, z, Enum.ScaleType.Stretch)
	cloth.ResampleMode = Enum.ResamplerMode.Pixelated
	local trim = ArenaTheme.picture("Trim", ART.BannerTrim, at(0, 0), at(1, 1), root, z + 1, Enum.ScaleType.Stretch)
	trim.ResampleMode = Enum.ResamplerMode.Pixelated
	return root, function(color: Color3)
		cloth.ImageColor3 = color:Lerp(INK, 0.12)
	end
end

-- Embers that rise through `body` while `root` shows.
local function embers(body: Frame, root: GuiObject)
	local layer = Instance.new("Frame")
	layer.Name = "Embers"
	layer.BackgroundTransparency = 1
	layer.Size = at(1, 1)
	layer.ZIndex = 4
	layer.Parent = body
	task.spawn(function()
		while layer.Parent do
			if root.Visible then
				local ember = Instance.new("Frame")
				ember.BorderSizePixel = 0
				ember.BackgroundColor3 = Color3.fromRGB(255, math.random(120, 214), 60)
				ember.BackgroundTransparency = 0.15
				ember.Size = UDim2.fromOffset(math.random(2, 3), math.random(2, 3))
				local x, y = math.random(), 0.45 + math.random() * 0.55
				ember.Position = at(x, y)
				ember.ZIndex = 4
				ember.Parent = layer
				local life = 2.4 + math.random() * 2
				TweenService:Create(ember, TweenInfo.new(life, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
					Position = at(x + (math.random() - 0.5) * 0.06, y - 0.24 - math.random() * 0.2),
					BackgroundTransparency = 1,
				}):Play()
				task.delay(life, ember.Destroy, ember)
			end
			task.wait(EMBER_EVERY)
		end
	end)
end

-- Turns one of SuperheroTheme's windows into the arena's: a sandstone border with bronze corners, the colosseum behind
-- everything and a bronze title with wreaths. `grand` adds the torches on top.
function ArenaTheme.dress(modal: SuperheroTheme.Modal, grand: boolean?)
	local panel = modal.panel
	local root, body = panel.root, panel.body
	panel.rimGradient.Color = ColorSequence.new(C.Bronze, C.Bronze:Lerp(INK, 0.5))
	local fill = body:FindFirstChildOfClass("UIGradient")
	if fill then
		fill.Color = ColorSequence.new(Color3.fromRGB(66, 40, 52), Color3.fromRGB(26, 16, 24))
	end
	local dots = body:FindFirstChild("Halftone")
	if dots then
		dots:Destroy()
	end
	for _, rivet in panel.rivets do
		rivet.Visible = false
	end
	local view = ArenaTheme.picture(
		"Colosseum",
		SpriteSheets.backgrounds.ArenaColosseum.image,
		at(0, 0),
		at(1, 1),
		body,
		3,
		Enum.ScaleType.Crop
	)
	view.ImageTransparency = 0.5
	view.ImageColor3 = Color3.fromRGB(196, 150, 160)
	embers(body, modal.shade)

	local sides: { ImageLabel } = {}
	for index, turned in { 0, 0, -90, 90 } do
		local side = ArenaTheme.picture(`Edge{index}`, ART.Edge, UDim2.new(), UDim2.new(), root, 9, Enum.ScaleType.Tile)
		side.AnchorPoint = Vector2.new(0.5, 0.5)
		side.ResampleMode = Enum.ResamplerMode.Pixelated
		side.Rotation = turned
		sides[index] = side
	end
	local corners: { ImageLabel } = {}
	for index = 1, 4 do
		local corner = ArenaTheme.picture(`Corner{index}`, ART.Corner, UDim2.new(), UDim2.new(), root, 10)
		corner.AnchorPoint = Vector2.new(0.5, 0.5)
		corner.ResampleMode = Enum.ResamplerMode.Pixelated
		corners[index] = corner
	end
	local lion = ArenaTheme.picture("Lion", ART.Lion, UDim2.new(), UDim2.new(), root, 11)
	lion.AnchorPoint = Vector2.new(0.5, 0.5)
	local function lay()
		local room = root.AbsoluteSize / math.max(modal.panelScale.Scale, 0.01)
		if room.X < 1 or room.Y < 1 then
			return
		end
		local thick = math.round(math.clamp(room.Y * EDGE, EDGE_LEAST, EDGE_MOST))
		-- How far the border's middle lies outside the window.
		local out = thick * (EDGE_OUT - 0.5)
		local tile = UDim2.fromOffset(thick * EDGE_LONG, thick)
		sides[1].Position, sides[2].Position = UDim2.new(0.5, 0, 0, -out), UDim2.new(0.5, 0, 1, out)
		sides[3].Position, sides[4].Position = UDim2.new(0, -out, 0.5, 0), UDim2.new(1, out, 0.5, 0)
		for index, side in sides do
			side.TileSize = tile
			side.Size = UDim2.fromOffset(if index <= 2 then room.X else room.Y, thick)
		end
		for index, corner in corners do
			local right, low = index % 2 == 0, index > 2
			corner.Position = UDim2.new(
				if right then 1 else 0,
				if right then out else -out,
				if low then 1 else 0,
				if low then out else -out
			)
			corner.Size = UDim2.fromOffset(thick * 1.9, thick * 1.9)
		end
		lion.Position = UDim2.new(0.5, 0, 1, out)
		lion.Size = UDim2.fromOffset(thick * 2.5, thick * 2.2)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(lay)
	lay()

	local plaque = modal.titleLabel.Parent
	if plaque and plaque:IsA("ImageLabel") then
		plaque.Image = ART.Title
		plaque.SliceCenter = Rect.new(42, 24, 102, 48)
		plaque.SliceScale = 0.6
		for _, x in { -0.03, 1.03 } do
			ArenaTheme.laurel(plaque, x, 0.42, 1.45, C.Gold, 9)
		end
	end
	modal.titleLabel.TextColor3 = C.Sand
	modal.titleLabel.Position = at(0.13, 0.17)
	modal.titleLabel.Size = at(0.74, 0.62)
	if grand then
		for _, x in { 0.235, 0.765 } do
			ArenaTheme.torch(root, x, 0.004, 0.125, 8, modal.shade)
		end
	end
end

-- Rose petals and gold leaves over a win.
function ArenaTheme.petals(parent: GuiObject, z: number)
	local colors = { C.Crimson, Color3.fromRGB(255, 92, 104), C.Gold, C.Bronze }
	for index = 1, PETALS do
		task.delay(index * 0.045, function()
			if parent.Parent == nil then
				return
			end
			local petal = Instance.new("Frame")
			petal.Name = "Petal"
			petal.BorderSizePixel = 0
			petal.BackgroundColor3 = colors[math.random(#colors)]
			petal.Size = UDim2.fromOffset(math.random(5, 8), math.random(3, 5))
			petal.Rotation = math.random(0, 180)
			local x = math.random()
			petal.Position = at(x, -0.04)
			petal.ZIndex = z
			petal.Parent = parent
			local life = 2.2 + math.random() * 1.6
			TweenService:Create(petal, TweenInfo.new(life, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
				Position = at(x + (math.random() - 0.5) * 0.2, 1.04),
				Rotation = petal.Rotation + math.random(-360, 360),
			}):Play()
			task.delay(life, petal.Destroy, petal)
		end)
	end
end

return ArenaTheme
