--!strict
-- Hand-pixelled 16-bit Comic-Tech Arcade border & chrome builders for the Raids UI.
-- Replaces flat thin wireframe UIStroke boxes across Hub, Boss War Room, Popups, Hero Picker,
-- Raid Result, and Co-op Party Lobby with crisp 9-slice armor frames, riveted steel plates,
-- recessed tactical wells, embossed metallic plaques, and beveled rarity cards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Theme = require(Client.UI.SuperheroTheme)

local C = Theme.COLORS
local SLICES = Icons.Slices
local RAID_SLICES = SLICES.Raid
local scale = UDim2.fromScale

local FRAME_SLICE_CENTER = Rect.new(36, 36, 72, 72)
local PLATE_SLICE_CENTER = Rect.new(30, 30, 66, 66)
local TRAY_SLICE_CENTER = Rect.new(21, 21, 51, 51)
local PLAQUE_SLICE_CENTER = Rect.new(18, 18, 42, 42)
local BTN_SLICE_CENTER = Rect.new(21, 18, 51, 51)
local PANEL84_SLICE_CENTER = Rect.new(27, 27, 57, 57)

local BOSS_FRAMES: { [string]: string } = {
	RaidDeceptiveGod = RAID_SLICES.Deceptive,
	RaidMadRobot = RAID_SLICES.Robot,
	RaidGauntletTitan = RAID_SLICES.Titan,
	RaidDrDemise = RAID_SLICES.Demise,
}

export type ArmorFrame = {
	root: GuiObject,
	stage: Frame,
	overlay: ImageLabel,
	setFrame: (sliceId: string) -> (),
}

export type RarityTile = {
	root: Frame,
	rim: Frame,
	rimGradient: UIGradient,
	plate: Frame,
	plateGradient: UIGradient,
	glow: Frame,
	setRarity: (rarity: string?, highlighted: boolean?) -> (),
}

export type PopupFrame = {
	root: TextButton,
	body: Frame,
	scale: UIScale,
	setRarity: (rarity: string) -> (),
	setTriRim: (light: Color3, mid: Color3, deep: Color3) -> (),
}

local RaidChrome = {}

function RaidChrome.bossFrameId(bossId: string): string
	return BOSS_FRAMES[bossId] or RAID_SLICES.Gold
end

-- Transparent-center hand-pixelled 9-slice armored showcase frame (Hub posters, War Room Arena,
-- Result portrait, Party header). Artwork clips cleanly inside `stage` while corner clasps frame it.
function RaidChrome.armorFrame(options: {
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	anchor: Vector2?,
	sliceId: string,
	clickable: boolean?,
	sliceScale: number?,
	insetPixels: number?,
	zIndex: number?,
	overlayZ: number?,
	shadow: boolean?,
}): ArmorFrame
	local z = options.zIndex or 5
	local sliceScale = options.sliceScale or 0.85
	local inset = options.insetPixels or math.max(5, math.floor(11 * sliceScale + 0.5))

	local root: GuiObject
	if options.clickable then
		local btn = Instance.new("TextButton")
		btn.Text = ""
		btn.AutoButtonColor = false
		root = btn
	else
		root = Instance.new("Frame")
	end
	root.Name = options.name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AnchorPoint = options.anchor or Vector2.zero
	root.Position = options.position
	root.Size = options.size
	root.ZIndex = z
	root.Parent = options.parent

	if options.shadow ~= false then
		local shadow = Instance.new("Frame")
		shadow.Name = "Shadow"
		shadow.BackgroundColor3 = C.Ink
		shadow.BackgroundTransparency = 0.42
		shadow.BorderSizePixel = 0
		shadow.Position = UDim2.fromOffset(3, 4)
		shadow.Size = UDim2.new(1, -2, 1, -2)
		shadow.ZIndex = z
		shadow.Parent = root
	end

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = C.Track
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromOffset(inset, inset)
	stage.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	stage.ClipsDescendants = true
	stage.ZIndex = z + 1
	stage.Parent = root

	local overlay = Instance.new("ImageLabel")
	overlay.Name = "ArmorFrame"
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Image = options.sliceId
	overlay.ResampleMode = Enum.ResamplerMode.Pixelated
	overlay.ScaleType = Enum.ScaleType.Slice
	overlay.SliceCenter = FRAME_SLICE_CENTER
	overlay.SliceScale = sliceScale
	overlay.Size = scale(1, 1)
	overlay.ZIndex = options.overlayZ or (z + 8)
	overlay.Parent = root

	return {
		root = root,
		stage = stage,
		overlay = overlay,
		setFrame = function(sliceId: string)
			overlay.Image = sliceId
		end,
	}
end

-- Riveted 16-bit tactical steel console plate (opaque dark navy interior + chunky metallic rim).
-- Returns `body` (inset safely inside the 9-slice rim) and `outer` (the ImageLabel itself).
function RaidChrome.plate(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	zIndex: number?,
	opts: {
		sliceId: string?,
		sliceCenter: Rect?,
		sliceScale: number?,
		insetX: number?,
		insetY: number?,
	}?
): (Frame, ImageLabel)
	local z = zIndex or 5
	local cfg = opts or {}
	local sScale = cfg.sliceScale or 0.72
	local insetX = cfg.insetX or 9
	local insetY = cfg.insetY or 8

	local outer = Instance.new("ImageLabel")
	outer.Name = name
	outer.BackgroundTransparency = 1
	outer.BorderSizePixel = 0
	outer.Image = cfg.sliceId or RAID_SLICES.Plate
	outer.ResampleMode = Enum.ResamplerMode.Pixelated
	outer.ScaleType = Enum.ScaleType.Slice
	outer.SliceCenter = cfg.sliceCenter or PLATE_SLICE_CENTER
	outer.SliceScale = sScale
	outer.Position = scale(x, y)
	outer.Size = scale(w, h)
	outer.ZIndex = z
	outer.Parent = parent

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(insetX, insetY)
	body.Size = UDim2.new(1, -insetX * 2, 1, -insetY * 2)
	body.ZIndex = z + 1
	body.Parent = outer

	return body, outer
end

-- Crimson or Gold 84x84 hand-pixelled 9-slice panel (for Warning / Victory / Defeat banners).
function RaidChrome.alertPlate(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	sliceId: string,
	zIndex: number?
): (Frame, ImageLabel)
	return RaidChrome.plate(parent, name, x, y, w, h, zIndex, {
		sliceId = sliceId,
		sliceCenter = PANEL84_SLICE_CENTER,
		sliceScale = 0.72,
		insetX = 9,
		insetY = 7,
	})
end

-- Recessed sunken 16-bit display well (replaces thin wireframe chips, telemetry pills, stat bars,
-- and list rows). Optional `accentLeft` adds a crisp chunky vertical accent pillar on the left.
function RaidChrome.tray(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	zIndex: number?,
	accentLeft: Color3?
): (ImageLabel, Frame?)
	local z = zIndex or 6
	local well = Instance.new("ImageLabel")
	well.Name = name
	well.BackgroundTransparency = 1
	well.BorderSizePixel = 0
	well.Image = RAID_SLICES.Tray
	well.ResampleMode = Enum.ResamplerMode.Pixelated
	well.ScaleType = Enum.ScaleType.Slice
	well.SliceCenter = TRAY_SLICE_CENTER
	well.SliceScale = 0.82
	well.Position = scale(x, y)
	well.Size = scale(w, h)
	well.ZIndex = z
	well.Parent = parent

	local bar: Frame? = nil
	if accentLeft then
		local strip = Instance.new("Frame")
		strip.Name = "AccentBar"
		strip.BackgroundColor3 = accentLeft
		strip.BorderSizePixel = 0
		strip.Position = UDim2.fromOffset(4, 4)
		strip.Size = UDim2.new(0, 4, 1, -8)
		strip.ZIndex = z + 2
		strip.Parent = well
		Theme.stroke(strip, C.Ink, 1.2)
		bar = strip
	end

	return well, bar
end

-- Auto-sizing recessed 16-bit card for scrolling descriptions (Passive, Ability, Boss Intel cards)
-- with a bold solid left accent pillar and crisp pixel ink outline.
function RaidChrome.autoTray(
	parent: Instance,
	name: string,
	order: number,
	zIndex: number,
	accentLeft: Color3
): (Frame, Frame)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = scale(1, 0)
	holder.LayoutOrder = order
	holder.ZIndex = zIndex
	holder.Parent = parent

	local bg = Instance.new("ImageLabel")
	bg.Name = "TrayBg"
	bg.BackgroundTransparency = 1
	bg.BorderSizePixel = 0
	bg.Image = RAID_SLICES.Tray
	bg.ResampleMode = Enum.ResamplerMode.Pixelated
	bg.ScaleType = Enum.ScaleType.Slice
	bg.SliceCenter = TRAY_SLICE_CENTER
	bg.SliceScale = 0.82
	bg.Size = scale(1, 1)
	bg.ZIndex = zIndex
	bg.Parent = holder

	local pillar = Instance.new("Frame")
	pillar.Name = "Pillar"
	pillar.BackgroundColor3 = accentLeft
	pillar.BorderSizePixel = 0
	pillar.Position = UDim2.fromOffset(5, 5)
	pillar.Size = UDim2.new(0, 5, 1, -10)
	pillar.ZIndex = zIndex + 1
	pillar.Parent = holder
	Theme.stroke(pillar, C.Ink, 1.4)

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Size = scale(1, 0)
	content.ZIndex = zIndex + 1
	content.Parent = holder

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 17)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = content

	return holder, content
end

-- Embossed metallic 16-bit nameplate/plaque (RAID I..IV, LV 95, RAID IV, OPEN, CLEAR RAID I).
function RaidChrome.plaque(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	zIndex: number?,
	accentLeft: Color3?
): (ImageLabel, Frame?)
	local z = zIndex or 9
	local tag = Instance.new("ImageLabel")
	tag.Name = name
	tag.BackgroundTransparency = 1
	tag.BorderSizePixel = 0
	tag.Image = RAID_SLICES.Plaque
	tag.ResampleMode = Enum.ResamplerMode.Pixelated
	tag.ScaleType = Enum.ScaleType.Slice
	tag.SliceCenter = PLAQUE_SLICE_CENTER
	tag.SliceScale = 0.72
	tag.Position = scale(x, y)
	tag.Size = scale(w, h)
	tag.ZIndex = z
	tag.Parent = parent

	local bar: Frame? = nil
	if accentLeft then
		local strip = Instance.new("Frame")
		strip.Name = "Jewel"
		strip.BackgroundColor3 = accentLeft
		strip.BorderSizePixel = 0
		strip.Position = UDim2.fromOffset(6, 5)
		strip.Size = UDim2.new(0, 4, 1, -10)
		strip.ZIndex = z + 1
		strip.Parent = tag
		bar = strip
	end

	return tag, bar
end

-- Hand-pixelled 9-slice 3D micro-badge (N/H/NM mastery pips, FL/FR/BL/BR slot tags, GRADE S).
function RaidChrome.slicePill(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	zIndex: number,
	sliceId: string,
	tint: Color3?
): ImageLabel
	local pill = Instance.new("ImageLabel")
	pill.Name = name
	pill.BackgroundTransparency = 1
	pill.BorderSizePixel = 0
	pill.Image = sliceId
	pill.ImageColor3 = tint or C.White
	pill.ResampleMode = Enum.ResamplerMode.Pixelated
	pill.ScaleType = Enum.ScaleType.Slice
	pill.SliceCenter = BTN_SLICE_CENTER
	pill.SliceScale = 0.50
	pill.Position = scale(x, y)
	pill.Size = scale(w, h)
	pill.ZIndex = zIndex
	pill.Parent = parent
	return pill
end

-- Chunky pixel-beveled rarity tile (for Boss Drops, Raid Squad slots, Hero Picker, Party Lobby).
-- Multi-layer comic ink outer border + 3px beveled/holographic rarity rim + inner ink bezel +
-- corner pixel rivets + dual-tone Secret/Divine support. Zero thin wireframe lines!
function RaidChrome.rarityTile(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	zIndex: number,
	rarity: string?,
	highlighted: boolean?
): RarityTile
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Position = scale(x, y)
	root.Size = scale(w, h)
	root.ZIndex = zIndex
	root.Parent = parent

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = C.Ink
	shadow.BackgroundTransparency = 0.48
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(2, 3)
	shadow.Size = scale(1, 1)
	shadow.ZIndex = zIndex
	shadow.Parent = root

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundColor3 = C.White
	rim.BorderSizePixel = 0
	rim.Size = scale(1, 1)
	rim.ZIndex = zIndex + 1
	rim.Parent = root
	Theme.stroke(rim, C.Ink, 2.2)
	local rimGrad = Theme.gradient(rim, C.SteelLight, C.SteelDeep, 90)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = C.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(4, 4)
	plate.Size = UDim2.new(1, -8, 1, -8)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 2
	plate.Parent = rim
	Theme.stroke(plate, C.Ink, 1.6)
	local plateGrad = Theme.gradient(plate, C.PlateTop, C.Inset, 90)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = scale(1, 1)
	glow.ZIndex = zIndex + 2
	glow.Parent = plate

	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BackgroundColor3 = C.White
	gleam.BackgroundTransparency = 0.78
	gleam.BorderSizePixel = 0
	gleam.Size = UDim2.new(1, 0, 0, 2)
	gleam.ZIndex = zIndex + 3
	gleam.Parent = plate

	-- 4 chunky 3x3 pixel corner studs embedded inside the metallic rim corners
	local studPositions = {
		{ pos = UDim2.fromOffset(1, 1), anchor = Vector2.new(0, 0) },
		{ pos = UDim2.new(1, -1, 0, 1), anchor = Vector2.new(1, 0) },
		{ pos = UDim2.new(0, 1, 1, -1), anchor = Vector2.new(0, 1) },
		{ pos = UDim2.new(1, -1, 1, -1), anchor = Vector2.new(1, 1) },
	}
	for idx, sp in studPositions do
		local stud = Instance.new("Frame")
		stud.Name = `Stud{idx}`
		stud.AnchorPoint = sp.anchor
		stud.Position = sp.pos
		stud.Size = UDim2.fromOffset(3, 3)
		stud.BackgroundColor3 = C.White
		stud.BackgroundTransparency = 0.30
		stud.BorderSizePixel = 0
		stud.ZIndex = zIndex + 2
		stud.Parent = rim
	end

	local function setRarity(nextRarity: string?, nextHighlighted: boolean?)
		if nextHighlighted then
			Theme.stopRarityShimmer(rimGrad)
			rimGrad.Rotation = 90
			rimGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.GoldLight),
				ColorSequenceKeypoint.new(0.45, C.Gold),
				ColorSequenceKeypoint.new(1, C.GoldDeep),
			})
			if nextRarity then
				Theme.styleRarityPlate(plateGrad, nextRarity)
				Theme.styleRarityGlow(glow, nextRarity, true)
			else
				plateGrad.Rotation = 90
				plateGrad.Color = ColorSequence.new(Color3.fromRGB(28, 56, 94), C.Track)
				glow.BackgroundTransparency = 1
			end
		elseif nextRarity then
			Theme.styleRarityRim(rimGrad, nextRarity)
			Theme.styleRarityPlate(plateGrad, nextRarity)
			Theme.styleRarityGlow(glow, nextRarity, true)
		else
			Theme.stopRarityShimmer(rimGrad)
			rimGrad.Rotation = 90
			rimGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.SteelLight),
				ColorSequenceKeypoint.new(0.45, C.Steel),
				ColorSequenceKeypoint.new(1, C.SteelDeep),
			})
			plateGrad.Rotation = 90
			plateGrad.Color = ColorSequence.new(C.Inset, C.Track)
			glow.BackgroundTransparency = 1
		end
	end

	setRarity(rarity, highlighted)

	return {
		root = root,
		rim = rim,
		rimGradient = rimGrad,
		plate = plate,
		plateGradient = plateGrad,
		glow = glow,
		setRarity = setRarity,
	}
end

-- Heavy Comic-Tech Arcade metallic bevel modal card for Item Inspect & Boss Intel popups.
-- Drop shadow + 2.2px Ink outer contour + 5px beveled metallic/rarity rim + inner Ink bezel +
-- 4 inked pixel corner rivets + top inner gleam.
function RaidChrome.popupPanel(parent: Instance, name: string, size: UDim2, zIndex: number): PopupFrame
	local root = Instance.new("TextButton")
	root.Name = name
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = scale(0.5, 0.5)
	root.Size = size
	root.ZIndex = zIndex
	root.Parent = parent

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = root

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = C.Ink
	shadow.BackgroundTransparency = 0.32
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(5, 6)
	shadow.Size = scale(1, 1)
	shadow.ZIndex = zIndex
	shadow.Parent = root

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundColor3 = C.White
	rim.BorderSizePixel = 0
	rim.Size = scale(1, 1)
	rim.ZIndex = zIndex + 1
	rim.Parent = root
	Theme.stroke(rim, C.Ink, 2.6)
	local rimGrad = Theme.triGradient(rim, C.GoldLight, C.Gold, C.GoldDeep)

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundColor3 = C.White
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(6, 6)
	body.Size = UDim2.new(1, -12, 1, -12)
	body.ClipsDescendants = true
	body.ZIndex = zIndex + 2
	body.Parent = rim
	Theme.gradient(body, C.NavyTop, C.NavyBottom, 90)
	Theme.stroke(body, C.Ink, 2.0)

	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BackgroundColor3 = C.White
	gleam.BackgroundTransparency = 0.82
	gleam.BorderSizePixel = 0
	gleam.Size = UDim2.new(1, 0, 0, 2)
	gleam.ZIndex = zIndex + 3
	gleam.Parent = body

	local rivets: { Frame } = {}
	local corners = {
		{ pos = UDim2.fromOffset(6, 6), anchor = Vector2.new(0, 0) },
		{ pos = UDim2.new(1, -6, 0, 6), anchor = Vector2.new(1, 0) },
		{ pos = UDim2.new(0, 6, 1, -6), anchor = Vector2.new(0, 1) },
		{ pos = UDim2.new(1, -6, 1, -6), anchor = Vector2.new(1, 1) },
	}
	for idx, corner in corners do
		local r = Instance.new("Frame")
		r.Name = `Rivet{idx}`
		r.AnchorPoint = corner.anchor
		r.Position = corner.pos
		r.Size = UDim2.fromOffset(5, 5)
		r.BackgroundColor3 = C.GoldLight
		r.BorderSizePixel = 0
		r.ZIndex = zIndex + 6
		r.Parent = body
		Theme.stroke(r, C.Ink, 1.4)
		table.insert(rivets, r)
	end

	local function paintRivets(col: Color3)
		for _, r in rivets do
			r.BackgroundColor3 = col
		end
	end

	return {
		root = root,
		body = body,
		scale = panelScale,
		setRarity = function(rarity: string)
			Theme.styleRarityRim(rimGrad, rarity)
			local rCol = C.Rarity[rarity] or C.Gold
			paintRivets(rCol:Lerp(C.White, 0.42))
		end,
		setTriRim = function(light: Color3, mid: Color3, deep: Color3)
			Theme.stopRarityShimmer(rimGrad)
			rimGrad.Rotation = 90
			rimGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, light),
				ColorSequenceKeypoint.new(0.45, mid),
				ColorSequenceKeypoint.new(1, deep),
			})
			paintRivets(light)
		end,
	}
end

return RaidChrome
