--!strict
-- The pieces the menus are built from (the Heroes menu, the Summon menu and its reveal): their
-- colors, panels, labels, buttons and hero pictures, so every menu looks the same.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)

export type HeroBadge = {
	root: Frame,
	stroke: UIStroke,
	icon: ImageLabel,
}

local MenuKit = {
	PANEL_COLOR = Color3.fromRGB(28, 18, 50),
	BOX_COLOR = Color3.fromRGB(40, 28, 70),
	TILE_COLOR = Color3.fromRGB(56, 38, 96),
	LOCKED_COLOR = Color3.fromRGB(32, 28, 42),
	TRACK_COLOR = Color3.fromRGB(16, 10, 28),
	GOLD = Color3.fromRGB(240, 196, 70),
	MUTED = Color3.fromRGB(150, 140, 170),
	DARK_TEXT = Color3.fromRGB(52, 30, 90),
	GEM_COLOR = Color3.fromRGB(90, 220, 255),
	GEM_EDGE_COLOR = Color3.fromRGB(20, 70, 120),
	WHITE = Color3.new(1, 1, 1),
	BLACK = Color3.new(0, 0, 0),

	RARITY_COLORS = {
		Rare = Color3.fromRGB(80, 160, 255),
		Epic = Color3.fromRGB(190, 100, 255),
		Legendary = Color3.fromRGB(255, 170, 40),
		Mythic = Color3.fromRGB(255, 70, 110),
		Secret = Color3.fromRGB(168, 48, 255),
		Divine = Color3.fromRGB(76, 218, 255),
		-- Not a rarity: a hero only an event gives, as strong as a Secret (HeroDefinitions' `look`).
		Limited = Color3.fromRGB(92, 242, 178),
	} :: { [string]: Color3 },
	RARITY_RANK = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5, Limited = 5, Divine = 6 } :: { [string]: number },
	-- A pet's or a piece of gear's grade letter, D to S (the HUD's pet tile, the Pets menu, the hatch
	-- reveal, the gear picker).
	GRADE_COLORS = {
		S = Color3.fromRGB(250, 198, 52),
		A = Color3.fromRGB(255, 68, 132),
		B = Color3.fromRGB(190, 96, 255),
		C = Color3.fromRGB(68, 178, 255),
		D = Color3.fromRGB(168, 192, 228),
	} :: { [string]: Color3 },
	-- A pet's role (PetDefinitions).
	PET_ROLE_COLORS = {
		Attack = Color3.fromRGB(255, 118, 124),
		Defense = Color3.fromRGB(116, 158, 255),
		Support = Color3.fromRGB(132, 255, 174),
	} :: { [string]: Color3 },
	-- What a rarity is stamped as when it shows (the summon and hatch reveals).
	RARITY_STAMPS = {
		Rare = "RARE",
		Epic = "EPIC!",
		Legendary = "LEGENDARY!!",
		Mythic = "MYTHIC!!!",
		Secret = "SECRET!!!",
		Divine = "DIVINE!!!!",
		Limited = "LIMITED!!!",
	} :: { [string]: string },
}

-- Shows a piece of gear's picture (SpriteSheets.gear) on `label`: its square of its act's atlas,
-- fitted to the label. Nothing shows for a piece without art.
function MenuKit.showGear(label: ImageLabel, gearId: string)
	local icon = SpriteSheets.gear[gearId]
	label.Image = if icon then icon.image else ""
	label.ImageRectOffset = if icon then icon.offset else Vector2.zero
	label.ImageRectSize = if icon then icon.size else Vector2.zero
	label.ScaleType = Enum.ScaleType.Fit
	-- The art is shrunk from the sheet's size, so it's smoothed rather than pixelated.
	label.ResampleMode = Enum.ResamplerMode.Default
end

-- Shows an emblem's picture (SpriteSheets.emblems) on `label`, fitted to it, or nothing for nil or
-- an emblem without art.
function MenuKit.showEmblem(label: ImageLabel, emblemId: string?)
	local icon = if emblemId then SpriteSheets.emblems[emblemId] else nil
	label.Image = if icon then icon.image else ""
	label.ImageRectOffset = if icon then icon.offset else Vector2.zero
	label.ImageRectSize = if icon then icon.size else Vector2.zero
	label.ScaleType = Enum.ScaleType.Fit
	label.ResampleMode = Enum.ResamplerMode.Default
end

-- The star emblem a rarity is drawn with: Secret uses its neon-purple star, Divine uses a
-- single wide Challenger gold/blue spiral galaxy emblem.
local DIVINE_GALAXY_ASPECT = 36 / 16

function MenuKit.starImage(rarity: string): string
	if rarity == "Divine" then
		return UiIcons.DivineStar
	elseif rarity == "Secret" then
		return UiIcons.SecretStar
	end
	return UiIcons.Star
end

-- How wide each star in a row of `count` may be, as a share of the row: `widest`, unless that
-- many stars wouldn't fit (Secret's 7).
function MenuKit.starWidth(count: number, widest: number): number
	return math.min(widest, 0.9 / math.max(count, 1))
end

-- Configures one star/emblem ImageLabel for `rarity` (handles Divine's wide single galaxy aspect).
function MenuKit.configureStar(star: ImageLabel, rarity: string, widest: number)
	local count = HeroStats.STARS[rarity] or 3
	star.Image = MenuKit.starImage(rarity)
	local aspect = star:FindFirstChildOfClass("UIAspectRatioConstraint")
	if rarity == "Divine" then
		if aspect then
			aspect.AspectRatio = DIVINE_GALAXY_ASPECT
		end
		star.Size = UDim2.fromScale(0.86, 1.24)
	else
		if aspect then
			aspect.AspectRatio = 1
		end
		star.Size = UDim2.fromScale(MenuKit.starWidth(count, widest), 0.95)
	end
end

-- Shows a rarity's stars on a row built with HeroStats.MAX_STARS star images: how many show, which
-- star, and a width/aspect that fits them (`widest`: the width the row was built with).
function MenuKit.showStars(stars: { ImageLabel }, rarity: string, widest: number)
	local count = HeroStats.STARS[rarity] or 3
	for index, star in stars do
		star.Visible = index <= count
		if index <= count then
			MenuKit.configureStar(star, rarity, widest)
		end
	end
end

function MenuKit.frame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

function MenuKit.label(
	name: string,
	text: string,
	color: Color3,
	position: UDim2,
	size: UDim2,
	parent: Instance
): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Font = Enum.Font.Arcade
	made.Text = text
	made.TextScaled = true
	made.TextColor3 = color
	made.TextStrokeColor3 = MenuKit.BLACK
	made.TextStrokeTransparency = 0
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

function MenuKit.stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local made = Instance.new("UIStroke")
	made.Color = color
	made.Thickness = thickness
	made.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	made.Parent = parent
	return made
end

function MenuKit.corner(parent: Instance, radius: number)
	local made = Instance.new("UICorner")
	made.CornerRadius = UDim.new(radius, 0)
	made.Parent = parent
end

function MenuKit.blankButton(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): TextButton
	local made = Instance.new("TextButton")
	made.Name = name
	made.Text = ""
	made.AutoButtonColor = false
	made.BackgroundColor3 = color
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

function MenuKit.textButton(name: string, text: string, position: UDim2, size: UDim2, parent: Instance): TextButton
	local made = MenuKit.blankButton(name, MenuKit.BOX_COLOR, position, size, parent)
	made.AutoButtonColor = true
	made.Font = Enum.Font.Arcade
	made.Text = text
	made.TextScaled = true
	made.TextColor3 = MenuKit.GOLD
	MenuKit.corner(made, 0.15)
	MenuKit.stroke(made, MenuKit.GOLD, 3)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.2, 0)
	padding.PaddingBottom = UDim.new(0.2, 0)
	padding.PaddingLeft = UDim.new(0.08, 0)
	padding.PaddingRight = UDim.new(0.08, 0)
	padding.Parent = made
	return made
end

-- A picture of a hero (its head icon, or its card picture), fitted inside its box; square if asked.
function MenuKit.portrait(name: string, position: UDim2, size: UDim2, parent: Instance, square: boolean): ImageLabel
	local made = Instance.new("ImageLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.ResampleMode = Enum.ResamplerMode.Pixelated
	made.ScaleType = Enum.ScaleType.Fit
	made.Position = position
	made.Size = size
	made.Parent = parent
	if square then
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = made
	end
	return made
end

-- Shows the hero's art in `image`, in `skin` if it wears one: in color if the player owns the hero, a
-- dark silhouette if not.
function MenuKit.showArt(image: ImageLabel, heroId: string?, owned: boolean, card: boolean, skin: string?)
	if heroId == nil then
		image.Image = ""
		image.BackgroundTransparency = 1
		return
	end
	local art = HeroArt.of(heroId, nil, skin)
	local source = if art == nil then "" elseif card then art.card.image else art.icon.image
	image.Image = source
	-- A hero without art yet shows as a block of its color.
	image.BackgroundTransparency = if source == "" then 0 else 1
	image.BackgroundColor3 = if owned then Skins.color(heroId, skin) else MenuKit.LOCKED_COLOR
	image.ImageColor3 = if owned then MenuKit.WHITE else MenuKit.BLACK
end

-- A small square portrait badge showing which hero wears a piece of gear.
function MenuKit.heroBadge(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	zIndex: number,
	borderColor: Color3?
): HeroBadge
	local root = Instance.new("Frame")
	root.Name = "EquippedHero"
	root.AnchorPoint = Vector2.new(1, 0)
	root.Position = position
	root.Size = size
	root.SizeConstraint = Enum.SizeConstraint.RelativeXX
	root.BackgroundColor3 = Color3.fromRGB(11, 16, 32)
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Visible = false
	root.ZIndex = zIndex
	root.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = root

	local stroke = MenuKit.stroke(root, borderColor or Color3.fromRGB(44, 200, 255), 1.6)

	local icon = MenuKit.portrait("HeroIcon", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.9), root, false)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = zIndex + 1

	return {
		root = root,
		stroke = stroke,
		icon = icon,
	}
end

-- Updates a HeroBadge for the equipping hero, or hides it when nil/empty.
function MenuKit.showHeroBadge(
	badge: HeroBadge,
	heroId: string?,
	ascended: boolean?,
	borderColor: Color3?,
	skin: string?
)
	if heroId == nil or heroId == "" then
		badge.root.Visible = false
		badge.icon.Image = ""
		return
	end
	badge.root.Visible = true
	if borderColor then
		badge.stroke.Color = borderColor
	end
	local art = HeroArt.of(heroId, ascended, skin)
	local source = if art then art.icon.image else ""
	badge.icon.Image = source
	badge.icon.ImageColor3 = MenuKit.WHITE
	if source == "" then
		local definition = HeroDefinitions[heroId]
		badge.icon.BackgroundTransparency = 0
		badge.icon.BackgroundColor3 = if definition then definition.color else MenuKit.TILE_COLOR
	else
		badge.icon.BackgroundTransparency = 1
	end
end

-- The padlock a locked piece of gear or pet wears in every list and on its details (hidden until shown):
-- `position` is its top right corner. Set Visible from its `locked`.
function MenuKit.lockBadge(parent: Instance, position: UDim2, size: UDim2, zIndex: number): Frame
	local root = Instance.new("Frame")
	root.Name = "Locked"
	root.AnchorPoint = Vector2.new(1, 0)
	root.Position = position
	root.Size = size
	root.SizeConstraint = Enum.SizeConstraint.RelativeXX
	root.BackgroundColor3 = Color3.fromRGB(11, 16, 32)
	root.BorderSizePixel = 0
	root.Visible = false
	root.ZIndex = zIndex
	root.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = root

	MenuKit.stroke(root, MenuKit.GOLD, 1.6)

	local icon = MenuKit.portrait("Padlock", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.86), root, false)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Image = UiIcons.Lock
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = zIndex + 1
	return root
end

-- The gem mark: a small diamond, as on the gems counter.
function MenuKit.gem(position: UDim2, size: UDim2, parent: Instance): Frame
	local made = MenuKit.frame("Gem", MenuKit.GEM_COLOR, position, size, parent)
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Rotation = 45
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	MenuKit.stroke(made, MenuKit.GEM_EDGE_COLOR, 2)
	return made
end

function MenuKit.withCommas(value: number): string
	local text = tostring(math.floor(value))
	local result = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (result:gsub("^,", ""))
end

-- A chance (0 to 1) as a percentage, with as many decimals as it needs to not read as 0.
function MenuKit.percent(chance: number): string
	local value = chance * 100
	if value == 0 then
		return "0%"
	end
	local decimals = if value >= 10
		then 1
		elseif value >= 1 then 2
		elseif value >= 0.1 then 3
		elseif value >= 0.001 then 4
		elseif value >= 0.0001 then 5
		else 6
	local text = string.format(`%.{decimals}f`, value)
	-- 25.00 reads better as 25.
	text = text:gsub("%.?0+$", "")
	return `{text}%`
end

function MenuKit.stars(heroId: string): string
	return string.rep("★", HeroStats.STARS[HeroDefinitions[heroId].rarity] or 0)
end

-- Gives `labels` (one kind of label, one per card, all the same box) one text size: the largest at
-- which every one fits its box in at most `lines` lines. Every hero's card counts, not just the
-- shown ones, so filtering doesn't change it. `wholeWords` also keeps a long word from being broken
-- over two lines, which counts as fitting otherwise.
function MenuKit.fitShared(labels: { TextLabel }, plateW: number, plateH: number, lines: number, wholeWords: boolean?)
	local first = labels[1]
	if first == nil then
		return
	end
	-- Leave a little room for the text's outline.
	local boxW = plateW * first.Size.X.Scale - 4
	local boxH = plateH * first.Size.Y.Scale
	if boxW <= 0 or boxH <= 0 then
		return
	end
	local size = math.max(math.floor(boxH / lines), 6)
	while size > 6 do
		local fits = true
		for _, label in labels do
			local bounds = TextService:GetTextSize(label.Text, size, label.Font, Vector2.new(boxW, math.huge))
			if bounds.X > boxW or bounds.Y > boxH then
				fits = false
				break
			end
			if wholeWords then
				for word in string.gmatch(label.Text, "%S+") do
					if TextService:GetTextSize(word, size, label.Font, Vector2.new(1e6, 1e6)).X > boxW then
						fits = false
						break
					end
				end
			end
		end
		if fits then
			break
		end
		size -= 1
	end
	for _, label in labels do
		label.TextSize = size
	end
end

-- Every hero id, best rarity first, then by name.
function MenuKit.heroOrder(): { string }
	local ids = {}
	for heroId in HeroDefinitions do
		table.insert(ids, heroId)
	end
	table.sort(ids, function(a: string, b: string): boolean
		local rankA = MenuKit.RARITY_RANK[HeroDefinitions[a].rarity] or 0
		local rankB = MenuKit.RARITY_RANK[HeroDefinitions[b].rarity] or 0
		if rankA ~= rankB then
			return rankA > rankB
		end
		return HeroDefinitions[a].name < HeroDefinitions[b].name
	end)
	return ids
end

-- Show small boss drop rates down to 0.001% and round repeating shares for display only.
function MenuKit.dropPercent(chance: number): string
	local precision = if chance >= 0.01 then 10 else 1000
	return `{string.format("%g", math.round(chance * 100 * precision) / precision)}%`
end

return MenuKit
