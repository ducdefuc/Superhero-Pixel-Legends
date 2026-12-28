--!strict
-- The CELESTIAL RUSH screen's 16-bit Astral Sanctuary theme (owner, 2026-12-13): built on the same
-- Comic-Tech Arcade foundation as SuperheroTheme and ForgeTheme — hand-pixelled 9-slice cosmic-steel
-- plates with gold corner studs (UiIcons.Slices.Panels.Celestial), clean golden title plaque, subtle
-- boss_rush_map sanctuary silhouette, breathing violet aura, drifting pixel star-motes, spinning
-- per-boss galaxies, and smooth curved Bézier stardust paths.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type ButtonPalette = SuperheroTheme.ButtonPalette

local SLICES = UiIcons.Slices
local BASE_COLORS = SuperheroTheme.COLORS

export type RarityCard = {
	plate: Frame,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
}

export type BossStyle = {
	accent: Color3,
	accent2: Color3,
	rimTop: Color3,
	rimMid: Color3,
	rimDeep: Color3,
	bgTop: Color3,
	bgBottom: Color3,
	role: string,
	traitStatus: string,
	specialStatus: string,
	galaxyScale: number,
}

local CelestialTheme = {}

CelestialTheme.COLORS = {
	Void = Color3.fromRGB(10, 9, 24),
	VoidMid = Color3.fromRGB(18, 15, 42),
	VoidLight = Color3.fromRGB(28, 22, 60),
	SlabTop = Color3.fromRGB(26, 22, 58),
	SlabBottom = Color3.fromRGB(13, 11, 32),
	Cell = Color3.fromRGB(14, 12, 34),

	AstralBright = Color3.fromRGB(214, 154, 255),
	Astral = Color3.fromRGB(154, 84, 242),
	AstralDeep = Color3.fromRGB(68, 28, 134),
	AstralBorder = Color3.fromRGB(76, 56, 132),

	GoldLight = BASE_COLORS.GoldLight,
	Gold = BASE_COLORS.Gold,
	GoldDeep = BASE_COLORS.GoldDeep,

	CyanLight = BASE_COLORS.CyanLight,
	Cyan = BASE_COLORS.Cyan,
	EmeraldLight = BASE_COLORS.EmeraldLight,
	Emerald = BASE_COLORS.Emerald,
	CrimsonLight = BASE_COLORS.CrimsonLight,
	Crimson = BASE_COLORS.Crimson,
	AmberLight = BASE_COLORS.AmberLight,
	Amber = BASE_COLORS.Amber,
	White = BASE_COLORS.White,
	OffWhite = BASE_COLORS.OffWhite,
	Muted = BASE_COLORS.Muted,
	Ink = BASE_COLORS.Ink,
}
local COLORS = CelestialTheme.COLORS

CelestialTheme.START_PALETTE = {
	top = Color3.fromRGB(196, 140, 255),
	mid = Color3.fromRGB(132, 66, 224),
	deep = COLORS.AstralDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Purple,
} :: ButtonPalette

CelestialTheme.INTEL_PALETTE = {
	top = BASE_COLORS.CobaltLight,
	mid = BASE_COLORS.Cobalt,
	deep = BASE_COLORS.CobaltDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Cobalt,
} :: ButtonPalette

CelestialTheme.MUTED_PALETTE = {
	top = BASE_COLORS.SlateLight,
	mid = BASE_COLORS.Slate,
	deep = BASE_COLORS.SlateDeep,
	text = COLORS.OffWhite,
	slice = SLICES.Buttons.Slate,
} :: ButtonPalette

CelestialTheme.LOCKED_PALETTE = {
	top = Color3.fromRGB(76, 84, 112),
	mid = Color3.fromRGB(46, 52, 74),
	deep = Color3.fromRGB(24, 28, 44),
	text = Color3.fromRGB(196, 206, 232),
	slice = SLICES.Buttons.Iron,
} :: ButtonPalette

CelestialTheme.LEAVE_PALETTE = {
	top = Color3.fromRGB(86, 198, 255),
	mid = Color3.fromRGB(36, 136, 224),
	deep = Color3.fromRGB(18, 76, 152),
	text = COLORS.White,
	slice = SLICES.Buttons.Cyan,
} :: ButtonPalette

-- Each Celestial's metallic comic-tech card rim (matching PlayMenu's tri-gradient mode cards),
-- deep stage backdrop, combat role, status badges, and organic galaxy scale.
CelestialTheme.BOSS_STYLE = {
	Teflan = {
		accent = Color3.fromRGB(244, 72, 186),
		accent2 = Color3.fromRGB(132, 224, 255),
		rimTop = Color3.fromRGB(224, 88, 178),
		rimMid = Color3.fromRGB(138, 34, 112),
		rimDeep = Color3.fromRGB(58, 14, 56),
		bgTop = Color3.fromRGB(50, 18, 56),
		bgBottom = Color3.fromRGB(14, 9, 28),
		role = "RANGED",
		traitStatus = "ArmorBreak",
		specialStatus = "Weaken",
		galaxyScale = 1.08,
	},
	Hargender = {
		accent = Color3.fromRGB(246, 192, 56),
		accent2 = Color3.fromRGB(98, 214, 78),
		rimTop = Color3.fromRGB(214, 174, 54),
		rimMid = Color3.fromRGB(82, 126, 46),
		rimDeep = Color3.fromRGB(26, 46, 24),
		bgTop = Color3.fromRGB(24, 46, 26),
		bgBottom = Color3.fromRGB(10, 16, 18),
		role = "MELEE",
		traitStatus = "Slow",
		specialStatus = "Seal",
		galaxyScale = 0.98,
	},
	Gameon = {
		accent = Color3.fromRGB(255, 198, 52),
		accent2 = Color3.fromRGB(255, 82, 116),
		rimTop = Color3.fromRGB(246, 186, 56),
		rimMid = Color3.fromRGB(168, 92, 24),
		rimDeep = Color3.fromRGB(64, 30, 14),
		bgTop = Color3.fromRGB(52, 32, 16),
		bgBottom = Color3.fromRGB(16, 10, 18),
		role = "RANGED",
		traitStatus = "Poison",
		specialStatus = "Moonless",
		galaxyScale = 1.04,
	},
	Ezzon = {
		accent = Color3.fromRGB(136, 236, 56),
		accent2 = Color3.fromRGB(224, 54, 76),
		rimTop = Color3.fromRGB(136, 206, 62),
		rimMid = Color3.fromRGB(116, 38, 58),
		rimDeep = Color3.fromRGB(48, 16, 28),
		bgTop = Color3.fromRGB(42, 18, 30),
		bgBottom = Color3.fromRGB(14, 10, 22),
		role = "RANGED",
		traitStatus = "Blind",
		specialStatus = "Despair",
		galaxyScale = 0.95,
	},
	Nezzran = {
		accent = Color3.fromRGB(64, 152, 255),
		accent2 = Color3.fromRGB(132, 224, 255),
		rimTop = Color3.fromRGB(86, 156, 248),
		rimMid = Color3.fromRGB(36, 78, 178),
		rimDeep = Color3.fromRGB(16, 32, 82),
		bgTop = Color3.fromRGB(16, 32, 72),
		bgBottom = Color3.fromRGB(8, 11, 28),
		role = "RANGED",
		traitStatus = "Wither",
		specialStatus = "Haste",
		galaxyScale = 1.18,
	},
	Onege = {
		accent = Color3.fromRGB(214, 126, 255),
		accent2 = Color3.fromRGB(255, 132, 162),
		rimTop = Color3.fromRGB(194, 112, 238),
		rimMid = Color3.fromRGB(108, 48, 156),
		rimDeep = Color3.fromRGB(46, 20, 74),
		bgTop = Color3.fromRGB(40, 18, 56),
		bgBottom = Color3.fromRGB(14, 9, 28),
		role = "MELEE",
		traitStatus = "Burn",
		specialStatus = "ArmorBreak",
		galaxyScale = 0.96,
	},
	Zyraan = {
		accent = Color3.fromRGB(238, 56, 158),
		accent2 = Color3.fromRGB(108, 96, 255),
		rimTop = Color3.fromRGB(218, 62, 154),
		rimMid = Color3.fromRGB(104, 38, 148),
		rimDeep = Color3.fromRGB(40, 16, 68),
		bgTop = Color3.fromRGB(36, 16, 58),
		bgBottom = Color3.fromRGB(12, 9, 28),
		role = "MELEE",
		traitStatus = "Stun",
		specialStatus = "Guard",
		galaxyScale = 1.05,
	},
	Tiamout = {
		accent = Color3.fromRGB(42, 224, 204),
		accent2 = Color3.fromRGB(255, 206, 68),
		rimTop = Color3.fromRGB(62, 212, 198),
		rimMid = Color3.fromRGB(26, 114, 126),
		rimDeep = Color3.fromRGB(14, 48, 58),
		bgTop = Color3.fromRGB(14, 46, 54),
		bgBottom = Color3.fromRGB(8, 16, 28),
		role = "RANGED",
		traitStatus = "Seal",
		specialStatus = "Despair",
		galaxyScale = 0.98,
	},
	Scataan = {
		accent = Color3.fromRGB(104, 240, 76),
		accent2 = Color3.fromRGB(42, 186, 102),
		rimTop = Color3.fromRGB(112, 218, 76),
		rimMid = Color3.fromRGB(34, 118, 62),
		rimDeep = Color3.fromRGB(14, 48, 28),
		bgTop = Color3.fromRGB(14, 46, 28),
		bgBottom = Color3.fromRGB(8, 18, 18),
		role = "RANGED",
		traitStatus = "Weaken",
		specialStatus = "Regen",
		galaxyScale = 1.02,
	},
	Arish = {
		accent = Color3.fromRGB(255, 56, 72),
		accent2 = Color3.fromRGB(255, 168, 68),
		rimTop = Color3.fromRGB(238, 62, 74),
		rimMid = Color3.fromRGB(142, 22, 36),
		rimDeep = Color3.fromRGB(58, 10, 18),
		bgTop = Color3.fromRGB(58, 14, 22),
		bgBottom = Color3.fromRGB(18, 7, 16),
		role = "MELEE",
		traitStatus = "ArmorBreak",
		specialStatus = "Flattened",
		galaxyScale = 1.24,
	},
} :: { [string]: BossStyle }

local DEFAULT_STYLE: BossStyle = {
	accent = COLORS.Astral,
	accent2 = COLORS.GoldLight,
	rimTop = COLORS.AstralBright,
	rimMid = COLORS.Astral,
	rimDeep = COLORS.AstralDeep,
	bgTop = COLORS.SlabTop,
	bgBottom = COLORS.SlabBottom,
	role = "BOSS",
	traitStatus = "ArmorBreak",
	specialStatus = "Weaken",
	galaxyScale = 1,
}

function CelestialTheme.styleFor(bossId: string): BossStyle
	return CelestialTheme.BOSS_STYLE[bossId] or DEFAULT_STYLE
end

-- Returns the Celestial's bespoke uploaded galaxy icon (falls back to SummonGalaxy).
function CelestialTheme.galaxyIcon(bossId: string): string
	return UiIcons.CelestialGalaxies[bossId] or UiIcons.SummonGalaxy
end

-- The owner's pixel-art Celestial Seed icon (UiIcons.CelestialSeed).
function CelestialTheme.seedCrystal(position: UDim2, size: UDim2, parent: Instance, zIndex: number): ImageLabel
	local icon = SuperheroTheme.icon("CelestialSeed", UiIcons.CelestialSeed, position, size, parent, true)
	icon.ZIndex = zIndex
	return icon
end

-- Hand-pixelled 16-bit 9-slice Celestial panel (sister to ForgeTheme.plate: 32x32 @ 3x = 96x96).
local PLATE_CENTER = Rect.new(30, 30, 66, 66)
local PLATE_SCALE = 0.5
local PLATE_INSET = 9

function CelestialTheme.plate(
	name: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	zIndex: number
): (ImageLabel, Frame)
	local frame = Instance.new("ImageLabel")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Image = SLICES.Panels.Celestial
	frame.ResampleMode = Enum.ResamplerMode.Pixelated
	frame.ScaleType = Enum.ScaleType.Slice
	frame.SliceCenter = PLATE_CENTER
	frame.SliceScale = PLATE_SCALE
	frame.Position = position
	frame.Size = size
	frame.ZIndex = zIndex
	frame.Parent = parent

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(PLATE_INSET, PLATE_INSET)
	body.Size = UDim2.new(1, -PLATE_INSET * 2, 1, -PLATE_INSET * 2)
	body.ClipsDescendants = true
	body.ZIndex = zIndex + 1
	body.Parent = frame
	return frame, body
end

-- A dark inset box, the cell the Celestial Rush screens are built from.
function CelestialTheme.box(
	name: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	zIndex: number,
	color: Color3?
): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color or COLORS.Cell
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = zIndex
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	return made
end

-- Wraps a label's text, up to `maxSize`.
function CelestialTheme.wrapped(label: TextLabel, maxSize: number): TextLabel
	label.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

-- Turns `holder` into a gear card (rim, plate, glow and picture); showOnCard puts a piece on it.
function CelestialTheme.rarityCard(
	holder: GuiObject,
	zIndex: number,
	iconInset: number,
	bottomReserve: number?
): RarityCard
	holder.BackgroundColor3 = COLORS.White
	holder.BackgroundTransparency = 0
	local rimGradient = SuperheroTheme.gradient(holder, COLORS.White, COLORS.White, 90)
	SuperheroTheme.stroke(holder, COLORS.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 1
	plate.Parent = holder
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, BASE_COLORS.PlateTop, BASE_COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = zIndex + 1
	glow.Parent = plate

	local reserve = bottomReserve or 0
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(iconInset, iconInset)
	icon.Size = UDim2.fromScale(1 - iconInset * 2, 1 - iconInset * 2 - reserve)
	icon.ZIndex = zIndex + 2
	icon.Parent = plate

	return { plate = plate, rimGradient = rimGradient, plateGradient = plateGradient, glow = glow, icon = icon }
end

function CelestialTheme.showOnCard(card: RarityCard, gearId: string)
	MenuKit.showGear(card.icon, gearId)
	local definition = GearDefinitions[gearId]
	local rarity = if definition then definition.rarity else "Rare"
	SuperheroTheme.styleRarityRim(card.rimGradient, rarity)
	SuperheroTheme.styleRarityPlate(card.plateGradient, rarity)
	SuperheroTheme.styleRarityGlow(card.glow, rarity, true)
end

-- Single shared RenderStepped loop to gently rotate cosmic galaxies/halos and twinkle card stars.
local spinners: { [GuiObject]: { base: number, speed: number } } = {}
local twinklers: { [Frame]: { minAlpha: number, maxAlpha: number, speed: number, phase: number } } = {}
local spinConn: RBXScriptConnection? = nil

local function ensureSpinLoop()
	if spinConn ~= nil then
		return
	end
	spinConn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local anyLeft = false
		for target, spec in spinners do
			if target.Parent == nil then
				spinners[target] = nil
			else
				anyLeft = true
				target.Rotation = (spec.base + now * spec.speed) % 360
			end
		end
		for star, spec in twinklers do
			if star.Parent == nil then
				twinklers[star] = nil
			else
				anyLeft = true
				local wave = 0.5 + 0.5 * math.sin(now * spec.speed + spec.phase)
				star.BackgroundTransparency = spec.minAlpha + (spec.maxAlpha - spec.minAlpha) * wave
			end
		end
		if not anyLeft and spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
	end)
end

function CelestialTheme.spin(target: GuiObject, speed: number, base: number?)
	spinners[target] = { base = base or 0, speed = speed }
	ensureSpinLoop()
end

function CelestialTheme.twinkle(star: Frame, speed: number, phase: number, minAlpha: number?, maxAlpha: number?)
	twinklers[star] = {
		minAlpha = minAlpha or 0.08,
		maxAlpha = maxAlpha or 0.78,
		speed = speed,
		phase = phase,
	}
	ensureSpinLoop()
end

-- Adds a twinkling cosmic starfield (pixel dots + 4-point pixel cross-twinkles) to a Boss Pillar's
-- upper backdrop, seeded per boss so every card has its own organic sky pattern.
local STAR_SPOTS: { { x: number, y: number, cross: boolean } } = {
	{ x = 0.12, y = 0.13, cross = true },
	{ x = 0.86, y = 0.16, cross = false },
	{ x = 0.16, y = 0.27, cross = false },
	{ x = 0.84, y = 0.30, cross = true },
	{ x = 0.09, y = 0.41, cross = false },
	{ x = 0.90, y = 0.44, cross = false },
	{ x = 0.18, y = 0.54, cross = true },
	{ x = 0.82, y = 0.56, cross = false },
	{ x = 0.30, y = 0.15, cross = false },
	{ x = 0.70, y = 0.12, cross = false },
}

function CelestialTheme.addCardStars(parent: Instance, accent: Color3, accent2: Color3, seed: number, zIndex: number)
	local rng = Random.new(seed * 97 + 13)
	for index, spot in STAR_SPOTS do
		local jx = math.clamp(spot.x + rng:NextNumber(-0.04, 0.04), 0.05, 0.95)
		local jy = math.clamp(spot.y + rng:NextNumber(-0.03, 0.03), 0.09, 0.61)
		local pick = index % 3
		local color = if pick == 0 then COLORS.GoldLight elseif pick == 1 then accent2 else COLORS.White
		local speed = rng:NextNumber(1.6, 3.4)
		local phase = rng:NextNumber(0, math.pi * 2)

		if spot.cross then
			local arm = if index == 1 then 9 else 7
			local hBar = Instance.new("Frame")
			hBar.Name = `TwinkleH{index}`
			hBar.AnchorPoint = Vector2.new(0.5, 0.5)
			hBar.Position = UDim2.fromScale(jx, jy)
			hBar.Size = UDim2.fromOffset(arm, 2)
			hBar.BackgroundColor3 = color
			hBar.BorderSizePixel = 0
			hBar.ZIndex = zIndex
			hBar.Parent = parent
			CelestialTheme.twinkle(hBar, speed, phase, 0.12, 0.82)

			local vBar = Instance.new("Frame")
			vBar.Name = `TwinkleV{index}`
			vBar.AnchorPoint = Vector2.new(0.5, 0.5)
			vBar.Position = UDim2.fromScale(jx, jy)
			vBar.Size = UDim2.fromOffset(2, arm)
			vBar.BackgroundColor3 = color
			vBar.BorderSizePixel = 0
			vBar.ZIndex = zIndex
			vBar.Parent = parent
			CelestialTheme.twinkle(vBar, speed, phase, 0.12, 0.82)

			local core = Instance.new("Frame")
			core.Name = `TwinkleCore{index}`
			core.AnchorPoint = Vector2.new(0.5, 0.5)
			core.Position = UDim2.fromScale(jx, jy)
			core.Size = UDim2.fromOffset(3, 3)
			core.BackgroundColor3 = COLORS.White
			core.BorderSizePixel = 0
			core.ZIndex = zIndex + 1
			core.Parent = parent
			CelestialTheme.twinkle(core, speed, phase, 0.04, 0.62)
		else
			local sz = if index % 2 == 0 then 3 else 2
			local dot = Instance.new("Frame")
			dot.Name = `Star{index}`
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(jx, jy)
			dot.Size = UDim2.fromOffset(sz, sz)
			dot.BackgroundColor3 = if index % 4 == 0 then accent else color
			dot.BorderSizePixel = 0
			dot.ZIndex = zIndex
			dot.Parent = parent
			CelestialTheme.twinkle(dot, speed, phase, 0.18, 0.86)
		end
	end
end

-- Plots a smooth quadratic Bézier stardust trail (tiny glowing pixel beads) between `p0` and `p1`
-- curving naturally around `control`. Returns the dots so callers can recolor them by progress.
function CelestialTheme.curvedTrail(
	name: string,
	p0: Vector2,
	p1: Vector2,
	control: Vector2,
	count: number,
	parent: Instance,
	zIndex: number
): { Frame }
	local dots: { Frame } = {}
	for i = 1, count do
		-- Keep clear of the galaxy centers at t=0 and t=1.
		local t = 0.22 + (i - 1) / math.max(1, count - 1) * 0.56
		local omt = 1 - t
		local x = omt * omt * p0.X + 2 * omt * t * control.X + t * t * p1.X
		local y = omt * omt * p0.Y + 2 * omt * t * control.Y + t * t * p1.Y
		local midWeight = 1 - math.abs(t - 0.5) * 1.4
		local sz = if midWeight > 0.6 then 4 else 3

		local dot = Instance.new("Frame")
		dot.Name = `{name}_{i}`
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(x, y)
		dot.Size = UDim2.fromOffset(sz, sz)
		dot.BackgroundColor3 = COLORS.AstralBorder
		dot.BorderSizePixel = 0
		dot.ZIndex = zIndex
		dot.Parent = parent
		SuperheroTheme.stroke(dot, COLORS.Ink, 1)
		table.insert(dots, dot)
	end
	return dots
end

local function spawnStarMote(holder: Frame)
	local size = math.random(2, 3)
	local mote = Instance.new("Frame")
	mote.Name = "StarMote"
	mote.BorderSizePixel = 0
	mote.BackgroundColor3 = if math.random() < 0.45 then COLORS.GoldLight else COLORS.AstralBright
	mote.BackgroundTransparency = 0.3
	mote.AnchorPoint = Vector2.new(0.5, 0.5)
	local x = 0.04 + math.random() * 0.92
	local y = 0.25 + math.random() * 0.72
	mote.Position = UDim2.fromScale(x, y)
	mote.Size = UDim2.fromOffset(size, size)
	mote.ZIndex = holder.ZIndex
	mote.Parent = holder
	local duration = 2.6 + math.random() * 2.0
	TweenService:Create(mote, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.05, y - (0.14 + math.random() * 0.14)),
		BackgroundTransparency = 1,
	}):Play()
	task.delay(duration, mote.Destroy, mote)
end

-- Dresses a SuperheroTheme.modal into the Astral Sanctuary while staying 100% consistent with the
-- game's Comic-Tech Arcade system: clean golden 9-slice TitlePlaque (no inner box border), deep
-- indigo sanctuary backdrop, soft breathing cosmic glow, and gentle drifting pixel star-motes.
function CelestialTheme.dressModal(modal: SuperheroTheme.Modal)
	local panel = modal.panel
	panel.rimGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLORS.GoldLight),
		ColorSequenceKeypoint.new(0.42, COLORS.Gold),
		ColorSequenceKeypoint.new(1, COLORS.GoldDeep),
	})

	local body = panel.body
	local bodyGradient = body:FindFirstChildOfClass("UIGradient")
	if bodyGradient then
		bodyGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 20, 58)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(15, 12, 38)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 8, 24)),
		})
	end

	local halftone = body:FindFirstChild("Halftone")
	if halftone and halftone:IsA("GuiObject") then
		halftone.Visible = false
	end

	for _, rivet in panel.rivets do
		rivet.BackgroundColor3 = COLORS.GoldLight
		rivet.Size = UDim2.fromOffset(4, 4)
	end

	-- Subtle cosmic sanctuary backdrop layered softly inside the modal body.
	local sanctuaryBg = SpriteSheets.backgrounds.BossRush
	if sanctuaryBg then
		local backdrop = Instance.new("ImageLabel")
		backdrop.Name = "SanctuaryBackdrop"
		backdrop.BackgroundTransparency = 1
		backdrop.Image = sanctuaryBg.image
		backdrop.ImageTransparency = 0.84
		backdrop.ScaleType = Enum.ScaleType.Crop
		backdrop.Size = UDim2.fromScale(1, 1)
		backdrop.ZIndex = 3
		backdrop.Parent = body
	end

	-- Soft breathing cosmic violet aura along the bottom of the sanctuary.
	local aura = Instance.new("Frame")
	aura.Name = "CosmicAura"
	aura.BackgroundColor3 = COLORS.Astral
	aura.BorderSizePixel = 0
	aura.AnchorPoint = Vector2.new(0, 1)
	aura.Position = UDim2.fromScale(0, 1)
	aura.Size = UDim2.fromScale(1, 0.34)
	aura.ZIndex = 4
	aura.Parent = body
	local auraFade = Instance.new("UIGradient")
	auraFade.Rotation = 90
	auraFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.74),
	})
	auraFade.Parent = aura
	TweenService:Create(
		aura,
		TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundColor3 = COLORS.AstralDeep }
	):Play()

	-- Gentle drifting pixel star-motes while the modal is open.
	local motes = Instance.new("Frame")
	motes.Name = "StarMotes"
	motes.BackgroundTransparency = 1
	motes.Size = UDim2.fromScale(1, 1)
	motes.ZIndex = 4
	motes.Parent = body
	task.spawn(function()
		while motes.Parent do
			if modal.shade.Visible then
				spawnStarMote(motes)
			end
			task.wait(0.42)
		end
	end)
end

return CelestialTheme
