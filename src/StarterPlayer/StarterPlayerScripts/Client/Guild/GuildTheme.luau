--!strict
-- The guilds' look (docs/GUILDS.md, "The look"): a night city where every guild is a tower, and the inside of your own.
-- Dark plates with a light strip in the guild's own color, banners, towers and the hero signal; the pictures are
-- UiIcons.Guild (tools/ui/make_guild_art.py).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GuildBanners = require(ReplicatedStorage.Features.Guild.GuildBanners)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type Banner = GuildBanners.Banner

local ART = UiIcons.Guild
local WHITE = SuperheroTheme.COLORS.White
local at = UDim2.fromScale

local GuildTheme = {}

GuildTheme.COLORS = {
	Gold = Color3.fromRGB(255, 218, 112),
	-- Everyday words, and the ones that matter less.
	Words = Color3.fromRGB(232, 238, 255),
	Soft = Color3.fromRGB(168, 182, 222),
	-- A card's plate, top and bottom, and the darker one of a hole in it.
	PlateTop = Color3.fromRGB(44, 51, 86),
	PlateBottom = Color3.fromRGB(23, 27, 50),
	Pit = Color3.fromRGB(13, 16, 32),
}

local LOOK = GuildTheme.COLORS

-- A tower's parts in the art's own pixels: how wide, its roof, a storey block and its foot; and how much of the block
-- shows on the lowest and the highest level's tower.
local TOWER_WIDE, TOWER_ROOF, TOWER_BLOCK, TOWER_FOOT = 72, 56, 32, 30
local TOWER_LEAST, TOWER_MOST = 54, 128
-- The storeys go on this far behind the foot, whose picture is empty at its top.
local TOWER_BEHIND = 6
-- A banner's width by its height.
local BANNER_SHAPE = 0.64
-- Where the sign's and the window border's pictures are cut.
local SIGN_CENTER = Rect.new(15, 12, 81, 30)
local PANEL_CENTER = Rect.new(33, 33, 87, 87)

function GuildTheme.picture(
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
	made.ResampleMode = Enum.ResamplerMode.Pixelated
	made.Position = position
	made.Size = size
	made.ZIndex = z
	made.Parent = parent
	return made
end

-- Frames cut in nine keep their corners in pixels, so on a phone they'd be twice as thick for the screen as on a PC.
-- Every one of them follows the screen's height instead: its scale at USUAL_SCREEN times this.
local USUAL_SCREEN = 700
local frames: { { picture: ImageLabel, scale: number } } = {}

local function screenScale(): number
	local camera = Workspace.CurrentCamera
	return if camera then math.clamp(camera.ViewportSize.Y / USUAL_SCREEN, 0.55, 1.6) else 1
end

local function sliced(picture: ImageLabel, center: Rect?, scale: number)
	if center then
		picture.SliceCenter = center
	end
	picture.SliceScale = scale * screenScale()
	table.insert(frames, { picture = picture, scale = scale })
end

if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		local now = screenScale()
		for index = #frames, 1, -1 do
			local frame = frames[index]
			if frame.picture.Parent == nil then
				table.remove(frames, index)
			else
				frame.picture.SliceScale = frame.scale * now
			end
		end
	end)
end

-- A dark plate.
function GuildTheme.plate(name: string, position: UDim2, size: UDim2, parent: Instance, z: number): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = WHITE
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = z
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	SuperheroTheme.gradient(made, LOOK.PlateTop, LOOK.PlateBottom, 90)
	return made
end

-- A hole in a plate, for what lies in it.
function GuildTheme.pit(name: string, position: UDim2, size: UDim2, parent: Instance, z: number): Frame
	local made = GuildTheme.plate(name, position, size, parent, z)
	local fill = made:FindFirstChildOfClass("UIGradient")
	if fill then
		fill.Color = ColorSequence.new(LOOK.Pit, LOOK.PlateBottom)
	end
	return made
end

-- A card: a plate in a metal frame (GuildTheme.trim restyles it).
function GuildTheme.card(name: string, position: UDim2, size: UDim2, parent: Instance, z: number, scale: number?): Frame
	local made = GuildTheme.plate(name, position, size, parent, z)
	SuperheroTheme.cardBevel(made, ART.Frame, z + 1, scale or 0.34)
	local frame = made:FindFirstChild("Bevel")
	if frame and frame:IsA("ImageLabel") then
		sliced(frame, nil, scale or 0.34)
	end
	GuildTheme.trim(made, false)
	return made
end

local PLAIN_TRIM = Color3.fromRGB(122, 138, 184)

-- A card's frame: gold where something is ready or picked, or in `tint`. With a `rarity`, Secret's and Divine's move
-- as everywhere else.
function GuildTheme.trim(card: GuiObject, gold: boolean, tint: Color3?, rarity: string?)
	local frame = card:FindFirstChild("Bevel")
	if frame and frame:IsA("ImageLabel") then
		local moving = SuperheroTheme.movingBorder(frame, if gold then nil else rarity)
		frame.ImageColor3 = if moving then Color3.new(1, 1, 1) elseif gold then LOOK.Gold else tint or PLAIN_TRIM
	end
end

-- The guild's color ------------------------------------------------------------------------------------------------

-- Every light strip and sign in the guild's color.
local lights: { ImageLabel } = {}
local accent = GuildBanners.color(GuildBanners.DEFAULT.cloth)

-- A banner's color bright enough for a light or words on a dark plate.
function GuildTheme.bright(id: string): Color3
	local color = GuildBanners.color(id)
	local hue, saturation, value = color:ToHSV()
	return Color3.fromHSV(hue, saturation * 0.82, math.max(value, 0.94))
end

local function lit(picture: ImageLabel)
	table.insert(lights, picture)
	picture.ImageColor3 = accent
end

function GuildTheme.setAccent(cloth: string)
	accent = GuildTheme.bright(cloth)
	for index = #lights, 1, -1 do
		if lights[index].Parent == nil then
			table.remove(lights, index)
		else
			lights[index].ImageColor3 = accent
		end
	end
end

-- A name plate; it takes the guild's color unless `color` says otherwise.
function GuildTheme.sign(position: UDim2, size: UDim2, parent: Instance, z: number, color: Color3?): ImageLabel
	local made = GuildTheme.picture("Sign", ART.Sign, position, size, parent, z, Enum.ScaleType.Slice)
	sliced(made, SIGN_CENTER, 0.8)
	if color then
		made.ImageColor3 = color
	else
		lit(made)
	end
	return made
end

-- A window's border over `root`: dark plates and the light strip.
function GuildTheme.border(root: GuiObject, z: number)
	local border = GuildTheme.picture("Border", ART.Panel, at(0, 0), at(1, 1), root, z, Enum.ScaleType.Slice)
	sliced(border, PANEL_CENTER, 0.6)
	local strip = GuildTheme.picture("Light", ART.PanelLight, at(0, 0), at(1, 1), root, z, Enum.ScaleType.Slice)
	sliced(strip, PANEL_CENTER, 0.6)
	lit(strip)
end

-- Turns one of SuperheroTheme's windows into the guilds'.
function GuildTheme.dress(modal: SuperheroTheme.Modal)
	local panel = modal.panel
	panel.shadow.Visible = false
	panel.rim.BackgroundTransparency = 1
	panel.rimStroke.Enabled = false
	panel.body.BackgroundTransparency = 1
	for _, child in panel.body:GetChildren() do
		if child:IsA("UIStroke") then
			child.Enabled = false
		elseif child:IsA("Frame") and child ~= modal.content then
			child.Visible = false
		end
	end
	GuildTheme.border(panel.rim, 2)
	local plaque = modal.titleLabel.Parent
	if plaque and plaque:IsA("ImageLabel") then
		plaque.Image = ART.Sign
		sliced(plaque, SIGN_CENTER, 0.9)
		lit(plaque)
	end
	modal.titleLabel.Position = at(0.08, 0.2)
	modal.titleLabel.Size = at(0.84, 0.58)
end

-- Banners ----------------------------------------------------------------------------------------------------------

-- An emblem alone, a square around (x, y), `height` of its parent's height.
function GuildTheme.emblem(
	parent: Instance,
	x: number,
	y: number,
	height: number,
	z: number
): (ImageLabel, (banner: Banner) -> ())
	local made = GuildTheme.picture("Emblem", ART.Emblems, at(x, y), at(height, height), parent, z)
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.ImageRectSize = Vector2.new(GuildBanners.CELL, GuildBanners.CELL)
	return made,
		function(banner: Banner)
			made.ImageRectOffset = GuildBanners.offset(banner.emblem)
			made.ImageColor3 = GuildBanners.color(banner.ink)
		end
end

-- A guild's banner in `size` (as tall as that allows), hanging from its rod.
function GuildTheme.banner(position: UDim2, size: UDim2, parent: Instance, z: number): (Frame, (banner: Banner) -> ())
	local root = Instance.new("Frame")
	root.Name = "Banner"
	root.BackgroundTransparency = 1
	root.Position = position
	root.Size = size
	root.ZIndex = z
	root.Parent = parent
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = BANNER_SHAPE
	shape.Parent = root
	local cloth = GuildTheme.picture("Cloth", ART.BannerCloth, at(0, 0), at(1, 1), root, z, Enum.ScaleType.Stretch)
	local emblem, showEmblem = GuildTheme.emblem(root, 0.5, 0.45, 0.42, z + 1)
	GuildTheme.picture("Trim", ART.BannerTrim, at(0, 0), at(1, 1), root, z + 2, Enum.ScaleType.Stretch)
	emblem.Name = "BannerEmblem"
	return root,
		function(banner: Banner)
			cloth.ImageColor3 = GuildBanners.color(banner.cloth)
			showEmblem(banner)
		end
end

-- Towers -----------------------------------------------------------------------------------------------------------

export type Tower = {
	root: Frame,
	-- Shows a guild's tower: its design by the guild's id, as tall as its level.
	show: (id: string, level: number, banner: Banner) -> (),
}

local function designOf(id: string): number
	local sum = 0
	for index = 1, #id do
		sum += string.byte(id, index) * index
	end
	return sum % #ART.Towers + 1
end

-- A tower standing on (x, ground), `width` of its parent's width.
function GuildTheme.tower(parent: Instance, x: number, ground: number, width: number, z: number): Tower
	local root = Instance.new("Frame")
	root.Name = "Tower"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.SizeConstraint = Enum.SizeConstraint.RelativeXX
	root.Position = at(x, ground)
	root.ZIndex = z
	root.Parent = parent
	local function part(name: string, layer: number, scaleType: Enum.ScaleType): ImageLabel
		return GuildTheme.picture(name, "", at(0, 0), at(1, 1), root, z + layer, scaleType)
	end
	local body = part("Body", 0, Enum.ScaleType.Tile)
	local bodyTrim = part("BodyTrim", 1, Enum.ScaleType.Tile)
	local roof, roofTrim = part("Roof", 1, Enum.ScaleType.Stretch), part("RoofTrim", 2, Enum.ScaleType.Stretch)
	local foot, footTrim = part("Foot", 1, Enum.ScaleType.Stretch), part("FootTrim", 2, Enum.ScaleType.Stretch)
	local banner, showBanner = GuildTheme.banner(at(0.5, 0), at(1, 1), root, z + 3)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	return {
		root = root,
		show = function(id: string, level: number, look: Banner)
			local art = ART.Towers[designOf(id)]
			local rise = math.clamp((level - 1) / (GuildConfig.LEVEL_MOST - 1), 0, 1)
			local storeys = TOWER_LEAST + (TOWER_MOST - TOWER_LEAST) * rise
			local tall = TOWER_ROOF + storeys + TOWER_FOOT
			root.Size = at(width, width * tall / TOWER_WIDE)
			roof.Image, roofTrim.Image = art.roof, art.roofTrim
			body.Image, bodyTrim.Image = art.body, art.bodyTrim
			foot.Image, footTrim.Image = art.base, art.baseTrim
			for _, top in { roof, roofTrim } do
				top.Size = at(1, TOWER_ROOF / tall)
			end
			for _, middle in { body, bodyTrim } do
				middle.Position = at(0, TOWER_ROOF / tall)
				middle.Size = at(1, (storeys + TOWER_BEHIND) / tall)
				middle.TileSize = at(1, TOWER_BLOCK / (storeys + TOWER_BEHIND))
			end
			for _, low in { foot, footTrim } do
				low.Position = at(0, 1 - TOWER_FOOT / tall)
				low.Size = at(1, TOWER_FOOT / tall)
			end
			local color = GuildTheme.bright(look.cloth)
			for _, trim in { roofTrim, bodyTrim, footTrim } do
				trim.ImageColor3 = color
			end
			banner.Position = at(0.5, (TOWER_ROOF + 1) / tall)
			banner.Size = at(1, 48 / tall)
			showBanner(look)
		end,
	}
end

return GuildTheme
