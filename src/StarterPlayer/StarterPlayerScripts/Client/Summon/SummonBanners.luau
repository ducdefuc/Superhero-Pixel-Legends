--!strict
-- The two recruit banners (LIMITED and STANDARD) and their interactive hero previews. SummonScenery
-- composes the backdrops. Each fills the recruit page: its title is top left and its timer top right,
-- its heroes stand in the scene above the recruit buttons, and SummonMenu lays the pity box, the
-- buttons and the LUCK and odds panels over it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local Scenery = require(script.Parent.SummonScenery)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type FighterSprite = SpriteSheets.FighterSprite

local COLORS = SuperheroTheme.COLORS

local IDLE_FRAME_SECONDS = 0.42
local STAR_WIDTH = 0.15
-- Where the LIMITED heroes stand across the banner, clear of the boxes in the top right corner.
local RIVAL_X = { 0.31, 0.69 }
-- Where the featured hero stands across the banner.
local FEATURED_X = 0.74 + Scenery.FEATURED_SHIFT

export type AnimatedSprite = {
	holder: Frame,
	scale: UIScale,
	rim: ImageLabel,
	image: ImageLabel,
	heroId: string?,
	flipX: boolean,
	basePos: UDim2,
	bobAmp: number,
	bobSpeed: number,
	bobPhase: number,
	lastFrame: number,
}

type DriftingEmber = {
	frame: Frame,
	baseX: number,
	topY: number,
	bottomY: number,
	speed: number,
	phase: number,
	sway: number,
}

type EventShowcase = {
	root: Frame,
	timerLabel: TextLabel,
	endedOverlay: Frame,
	leftHero: AnimatedSprite,
	rightHero: AnimatedSprite,
	clashCore: Frame,
	clashBadge: Frame,
	lightningFx: { ImageLabel },
	bladeFx: { ImageLabel },
	embers: { DriftingEmber },
	active: boolean,
}

type StandardShowcase = {
	root: Frame,
	scenery: Frame,
	heroSprite: AnimatedSprite,
	flashOverlay: Frame,
	heroName: TextLabel,
	ascends: TextLabel,
	stars: { ImageLabel },
	roleIcon: ImageLabel,
	roleLabel: TextLabel,
	originIcon: ImageLabel,
	originLabel: TextLabel,
	nextPortrait: ImageLabel,
	nextName: TextLabel,
	timerLabel: TextLabel,
	embers: { DriftingEmber },
	shownHeroId: string?,
	shownNextId: string?,
	lastSlot: number,
}

export type BannerDeck = {
	event: EventShowcase,
	standard: StandardShowcase,
	activePool: string,
	-- The tappable heroes and cards: off while a panel covers them (setCovered).
	hits: { TextButton },
	onRotationChanged: (() -> ())?,
	onInspectHero: ((heroId: string) -> ())?,
}

local SummonBanners = {}

-- Formats a remaining duration for countdown pills: "13D 06H 24M" for multi-day events,
-- "05H 12M 08S" for under a day, or "19:39" for short rotation timers.
function SummonBanners.formatTimer(seconds: number, shortMinutes: boolean?): string
	local s = math.max(0, math.floor(seconds))
	if shortMinutes then
		local mins = s // 60
		local secs = s % 60
		return string.format("%02d:%02d", mins, secs)
	end
	local days = s // 86400
	local hours = (s % 86400) // 3600
	local mins = (s % 3600) // 60
	local secs = s % 60
	if days > 0 then
		return string.format("%dD %02dH %02dM", days, hours, mins)
	elseif hours > 0 then
		return string.format("%02dH %02dM %02dS", hours, mins, secs)
	end
	return string.format("%02dM %02dS", mins, secs)
end

-- Computes sprite-sheet image & rect offset for 1-indexed frame `frame` (matching FighterView).
local function frameRect(art: FighterSprite, frame: number): (string, Vector2)
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	return art.images[(frame - 1) // art.perImage + 1],
		Vector2.new((index % art.columns) * cell.X, (index // art.columns) * cell.Y)
end

local function applySpriteFrame(sprite: AnimatedSprite, idleIndex: number)
	local heroId = sprite.heroId
	if heroId == nil then
		sprite.image.Image = ""
		sprite.rim.Image = ""
		return
	end
	local art = SpriteSheets.heroes[heroId]
	if art == nil or #art.idle == 0 then
		if sprite.lastFrame ~= -1 then
			sprite.lastFrame = -1
			sprite.image.ImageRectOffset = Vector2.zero
			sprite.image.ImageRectSize = Vector2.zero
			sprite.rim.ImageRectOffset = Vector2.zero
			sprite.rim.ImageRectSize = Vector2.zero
			MenuKit.showArt(sprite.image, heroId, true, true)
			MenuKit.showArt(sprite.rim, heroId, true, true)
		end
		return
	end
	local frame = art.idle[((idleIndex - 1) % #art.idle) + 1]
	if sprite.lastFrame == frame then
		return
	end
	sprite.lastFrame = frame
	local img, offset = frameRect(art, frame)
	local cell = art.cellSize
	local rectOff = if sprite.flipX then Vector2.new(offset.X + cell.X, offset.Y) else offset
	local rectSize = if sprite.flipX then Vector2.new(-cell.X, cell.Y) else cell

	sprite.image.Image = img
	sprite.image.ImageColor3 = COLORS.White
	sprite.image.ImageRectOffset = rectOff
	sprite.image.ImageRectSize = rectSize

	sprite.rim.Image = img
	sprite.rim.ImageRectOffset = rectOff
	sprite.rim.ImageRectSize = rectSize
end

local function setSpriteHero(sprite: AnimatedSprite, heroId: string?, rimColor: Color3?)
	if rimColor then
		sprite.rim.ImageColor3 = rimColor
	end
	if sprite.heroId == heroId then
		return
	end
	sprite.heroId = heroId
	sprite.lastFrame = 0
	applySpriteFrame(sprite, 1)
end

local function makeAnimatedSprite(
	name: string,
	parent: Instance,
	pos: UDim2,
	size: UDim2,
	zIndex: number,
	flipX: boolean,
	bobAmp: number,
	bobSpeed: number,
	bobPhase: number,
	rimColor: Color3
): AnimatedSprite
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = pos
	holder.Size = size
	holder.BackgroundTransparency = 1
	holder.ZIndex = zIndex
	holder.Parent = parent

	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local rim = Instance.new("ImageLabel")
	rim.Name = "RimGlow"
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.fromScale(1.07, 1.07)
	rim.BackgroundTransparency = 1
	rim.ImageColor3 = rimColor
	rim.ImageTransparency = 0.44
	rim.ResampleMode = Enum.ResamplerMode.Pixelated
	rim.ScaleType = Enum.ScaleType.Fit
	rim.ZIndex = zIndex
	rim.Parent = holder

	local image = Instance.new("ImageLabel")
	image.Name = "Sprite"
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = zIndex + 1
	image.Parent = holder

	return {
		holder = holder,
		scale = scale,
		rim = rim,
		image = image,
		heroId = nil,
		flipX = flipX,
		basePos = pos,
		bobAmp = bobAmp,
		bobSpeed = bobSpeed,
		bobPhase = bobPhase,
		lastFrame = 0,
	}
end

local function tickSprite(sprite: AnimatedSprite, elapsed: number)
	if sprite.heroId == nil then
		return
	end
	local idleIdx = math.floor((elapsed + sprite.bobPhase) / IDLE_FRAME_SECONDS) + 1
	applySpriteFrame(sprite, idleIdx)
	local dy = math.sin(elapsed * sprite.bobSpeed + sprite.bobPhase) * sprite.bobAmp
	sprite.holder.Position =
		UDim2.new(sprite.basePos.X.Scale, sprite.basePos.X.Offset, sprite.basePos.Y.Scale + dy, sprite.basePos.Y.Offset)
end

local function spawnEmbers(
	parent: Instance,
	count: number,
	minX: number,
	maxX: number,
	topY: number,
	bottomY: number,
	palette: { Color3 },
	zIndex: number
): { DriftingEmber }
	local list: { DriftingEmber } = {}
	for idx = 1, count do
		local frac = (idx - 0.5) / count
		local baseX = minX + (maxX - minX) * frac
		local sz = if idx % 3 == 0 then 5 elseif idx % 2 == 0 then 4 else 3
		local frame = Instance.new("Frame")
		frame.Name = `Ember{idx}`
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Size = UDim2.fromOffset(sz, sz)
		frame.BackgroundColor3 = palette[((idx - 1) % #palette) + 1]
		frame.BorderSizePixel = 0
		frame.ZIndex = zIndex
		frame.Parent = parent
		table.insert(list, {
			frame = frame,
			baseX = baseX,
			topY = topY,
			bottomY = bottomY,
			speed = 0.24 + (idx % 4) * 0.06,
			phase = (idx * 0.29) % 1,
			sway = 0.010 + (idx % 3) * 0.004,
		})
	end
	return list
end

local function tickEmbers(embers: { DriftingEmber }, elapsed: number)
	for idx, ember in embers do
		local p = (elapsed * ember.speed + ember.phase) % 1
		local x = ember.baseX + math.sin(elapsed * 2.6 + idx * 1.3) * ember.sway
		local y = ember.bottomY - p * (ember.bottomY - ember.topY)
		ember.frame.Position = UDim2.fromScale(x, y)
		ember.frame.BackgroundTransparency = if p < 0.16
			then 1 - (p / 0.16)
			elseif p > 0.72 then (p - 0.72) / 0.28
			else 0.16
	end
end

local function tweenScale(uiScale: UIScale, target: number)
	TweenService:Create(uiScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Scale = target,
	}):Play()
end

local function part(parent: Frame, x: number, y: number, w: number, h: number, color: Color3)
	local piece = Instance.new("Frame")
	piece.Name = "Trim"
	piece.Position = UDim2.fromScale(x, y)
	piece.Size = UDim2.fromScale(w, h)
	piece.BackgroundColor3 = color
	piece.BorderSizePixel = 0
	piece.ZIndex = parent.ZIndex + 1
	piece.Parent = parent
end

-- A small captioned box in the page's top right corner, `y` down the page: the banner's timer, and
-- SummonMenu's pity box under it.
function SummonBanners.infoBox(parent: Instance, name: string, caption: string, y: number, accent: Color3): Frame
	local box = Instance.new("Frame")
	box.Name = name
	box.AnchorPoint = Vector2.new(1, 0)
	box.Position = UDim2.fromScale(0.985, y)
	box.Size = UDim2.fromScale(0.205, 0.120)
	box.BackgroundColor3 = COLORS.White
	box.BorderSizePixel = 0
	box.ZIndex = 11
	box.Parent = parent
	SuperheroTheme.gradient(box, COLORS.SlateDeep, COLORS.Ink, 90)
	SuperheroTheme.stroke(box, accent, 2)
	SuperheroTheme.text(
		"Caption",
		caption,
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.10),
		UDim2.fromScale(0.90, 0.34),
		box,
		{ strokeThickness = 1.4, zIndex = 12 }
	)
	return box
end

-- A banner's timer: the caption over a pixel hourglass and the time left.
local function timerBox(parent: Frame, caption: string): TextLabel
	local box = SummonBanners.infoBox(parent, "Timer", caption, 0.030, COLORS.Gold)

	-- A seven-column pixel hourglass, sized from the box's height.
	local glass = Instance.new("Frame")
	glass.Name = "Hourglass"
	glass.AnchorPoint = Vector2.new(0.5, 0.5)
	glass.Position = UDim2.fromScale(0.11, 0.68)
	glass.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glass.Size = UDim2.fromScale(0.34, 0.44)
	glass.BackgroundTransparency = 1
	glass.ZIndex = 12
	glass.Parent = box
	for row, width in { 7, 5, 5, 3, 1, 3, 5, 5, 7 } do
		local cap = row == 1 or row == 9
		part(glass, (7 - width) / 14, (row - 1) / 9, width / 7, 1 / 9, if cap then COLORS.Gold else COLORS.GoldLight)
	end
	part(glass, 2 / 7, 1 / 9, 3 / 7, 1 / 9, COLORS.Ink)
	part(glass, 2 / 7, 6 / 9, 3 / 7, 1 / 9, COLORS.Ink)

	return SuperheroTheme.text(
		"Clock",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.21, 0.46),
		UDim2.fromScale(0.72, 0.44),
		box,
		{ strokeThickness = 1.6, zIndex = 12 }
	)
end

-- A banner's title and the line under it, top left.
local function heading(parent: Frame, title: string, line: string, lineColor: Color3)
	SuperheroTheme.text(
		"Title",
		title,
		COLORS.GoldLight,
		UDim2.fromScale(0.022, 0.030),
		UDim2.fromScale(0.46, 0.092),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.8, zIndex = 11 }
	)
	SuperheroTheme.text(
		"Line",
		line,
		lineColor,
		UDim2.fromScale(0.022, 0.126),
		UDim2.fromScale(0.46, 0.046),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 11 }
	)
end

-- The box the heroes and their effects are placed in: the banner's scene (SummonScenery).
local function sceneFrame(body: Frame): Frame
	local scene = Instance.new("Frame")
	scene.Name = "Scene"
	scene.BackgroundTransparency = 1
	scene.Size = UDim2.fromScale(1, Scenery.SCENE)
	scene.ZIndex = 4
	scene.Parent = body
	return scene
end

-- An invisible button over a hero.
local function hitBox(name: string, parent: Frame, position: UDim2, size: UDim2, hits: { TextButton }): TextButton
	local hit = Instance.new("TextButton")
	hit.Name = name
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.Position = position
	hit.Size = size
	hit.ZIndex = 12
	hit.Parent = parent
	table.insert(hits, hit)
	return hit
end

-- ============================================================================
-- 1. EVENT BANNER ("ASGARDIAN RIVALS" — Painted Dual-World Comic Versus Cover)
-- ============================================================================
local function buildEventShowcase(parent: Frame, hits: { TextButton }, onInspect: (heroId: string) -> ()): EventShowcase
	local panel = SuperheroTheme.panel({
		name = "EventShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.CrimsonLight,
		rimMid = COLORS.Crimson,
		rimDeep = COLORS.CrimsonDeep,
		bodyTop = Color3.fromRGB(10, 12, 26),
		bodyBottom = Color3.fromRGB(6, 8, 18),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	Scenery.limited(body)
	local scene = sceneFrame(body)

	-- Seamless center shadow veil dissolving the vertical world join right behind the angled lightning slash
	local centerVeil = Instance.new("Frame")
	centerVeil.Name = "CenterVeil"
	centerVeil.AnchorPoint = Vector2.new(0.5, 0)
	centerVeil.Position = UDim2.fromScale(0.50, 0)
	centerVeil.Size = UDim2.fromScale(0.26, 1)
	centerVeil.BackgroundColor3 = COLORS.Ink
	centerVeil.BorderSizePixel = 0
	centerVeil.ZIndex = 3
	centerVeil.Parent = scene
	local veilGrad = Instance.new("UIGradient")
	veilGrad.Rotation = 0
	veilGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 0.35),
		NumberSequenceKeypoint.new(0.50, 0.04),
		NumberSequenceKeypoint.new(0.62, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	veilGrad.Parent = centerVeil

	-- Hero signature ultimate VFX framing (lightning bolts + shadow blades)
	local lightningFx: { ImageLabel } = {}
	local thunderArt = SpriteSheets.heroes.ThunderHero
	if thunderArt and thunderArt.ultimateEffects then
		local boltImg = (thunderArt.ultimateEffects.skyBolt or thunderArt.ultimateEffects.bolt)
		local boltImg2 = (thunderArt.ultimateEffects.bolt2 or thunderArt.ultimateEffects.bolt)
		local specs = {
			{ img = boltImg, pos = UDim2.fromScale(0.135, 0.42), size = UDim2.fromScale(0.18, 0.72), rot = -10 },
			{ img = boltImg2, pos = UDim2.fromScale(0.44, 0.38), size = UDim2.fromScale(0.14, 0.60), rot = 12 },
		}
		for idx, spec in specs do
			if spec.img then
				local fx = Instance.new("ImageLabel")
				fx.Name = `StormBolt{idx}`
				fx.AnchorPoint = Vector2.new(0.5, 0.5)
				fx.Position = spec.pos
				fx.Size = spec.size
				fx.Rotation = spec.rot
				fx.BackgroundTransparency = 1
				fx.Image = spec.img.image
				fx.ImageTransparency = 0.16
				fx.ResampleMode = Enum.ResamplerMode.Pixelated
				fx.ScaleType = Enum.ScaleType.Fit
				fx.ZIndex = 4
				fx.Parent = scene
				table.insert(lightningFx, fx)
			end
		end
	end

	local bladeFx: { ImageLabel } = {}
	local helleneArt = SpriteSheets.heroes.Hellene
	if helleneArt and helleneArt.ultimateEffects then
		local fanImg = helleneArt.ultimateEffects.fan
		local glintImg = helleneArt.ultimateEffects.glint
		if fanImg then
			local fan = Instance.new("ImageLabel")
			fan.Name = "BladeFan"
			fan.AnchorPoint = Vector2.new(0.5, 0.5)
			fan.Position = UDim2.fromScale(0.835, 0.43)
			fan.Size = UDim2.fromScale(0.26, 0.72)
			fan.Rotation = 10
			fan.BackgroundTransparency = 1
			fan.Image = fanImg.image
			fan.ImageTransparency = 0.18
			fan.ResampleMode = Enum.ResamplerMode.Pixelated
			fan.ScaleType = Enum.ScaleType.Fit
			fan.ZIndex = 4
			fan.Parent = scene
			table.insert(bladeFx, fan)
		end
		if glintImg then
			local glint = Instance.new("ImageLabel")
			glint.Name = "BladeGlint"
			glint.AnchorPoint = Vector2.new(0.5, 0.5)
			glint.Position = UDim2.fromScale(0.555, 0.30)
			glint.Size = UDim2.fromScale(0.09, 0.26)
			glint.BackgroundTransparency = 1
			glint.Image = glintImg.image
			glint.ImageTransparency = 0.16
			glint.ResampleMode = Enum.ResamplerMode.Pixelated
			glint.ScaleType = Enum.ScaleType.Fit
			glint.ZIndex = 4
			glint.Parent = scene
			table.insert(bladeFx, glint)
		end
	end

	-- Bold hand-inked comic diagonal slash completely uniting the two painted worlds
	local clashInk = Instance.new("Frame")
	clashInk.Name = "ClashInk"
	clashInk.AnchorPoint = Vector2.new(0.5, 0.5)
	clashInk.Position = UDim2.fromScale(0.50, 0.50)
	clashInk.Size = UDim2.new(0, 20, 1.32, 0)
	clashInk.Rotation = 11
	clashInk.BackgroundColor3 = COLORS.Ink
	clashInk.BorderSizePixel = 0
	clashInk.ZIndex = 5
	clashInk.Parent = scene

	local leftSlashGlow = Instance.new("Frame")
	leftSlashGlow.Name = "LeftRim"
	leftSlashGlow.Position = UDim2.new(0, 0, 0, 0)
	leftSlashGlow.Size = UDim2.new(0, 3, 1, 0)
	leftSlashGlow.BackgroundColor3 = Color3.fromRGB(96, 214, 255)
	leftSlashGlow.BorderSizePixel = 0
	leftSlashGlow.ZIndex = 6
	leftSlashGlow.Parent = clashInk

	local rightSlashGlow = Instance.new("Frame")
	rightSlashGlow.Name = "RightRim"
	rightSlashGlow.Position = UDim2.new(1, -3, 0, 0)
	rightSlashGlow.Size = UDim2.new(0, 3, 1, 0)
	rightSlashGlow.BackgroundColor3 = Color3.fromRGB(82, 248, 156)
	rightSlashGlow.BorderSizePixel = 0
	rightSlashGlow.ZIndex = 6
	rightSlashGlow.Parent = clashInk

	local clashCore = Instance.new("Frame")
	clashCore.Name = "ClashCore"
	clashCore.AnchorPoint = Vector2.new(0.5, 0.5)
	clashCore.Position = UDim2.fromScale(0.5, 0.5)
	clashCore.Size = UDim2.new(0, 4, 1, 0)
	clashCore.BackgroundColor3 = COLORS.GoldLight
	clashCore.BorderSizePixel = 0
	clashCore.ZIndex = 6
	clashCore.Parent = clashInk

	-- Dual-realm rising pixel embers
	local embers = spawnEmbers(scene, 7, 0.04, 0.45, 0.08, 0.86, {
		Color3.fromRGB(118, 224, 255),
		COLORS.GoldLight,
		COLORS.White,
	}, 6)
	for _, e in
		spawnEmbers(scene, 7, 0.55, 0.96, 0.08, 0.86, {
			Color3.fromRGB(92, 255, 160),
			Color3.fromRGB(186, 112, 255),
			COLORS.White,
		}, 6)
	do
		table.insert(embers, e)
	end

	-- Towering animated rival sprites with pixel rim-glow silhouettes
	local leftHero = makeAnimatedSprite(
		"LeftHero",
		scene,
		UDim2.fromScale(RIVAL_X[1], 0.45),
		UDim2.fromScale(0.40, 0.75),
		7,
		false,
		0.008,
		2.4,
		0,
		Color3.fromRGB(92, 214, 255)
	)
	local rightHero = makeAnimatedSprite(
		"RightHero",
		scene,
		UDim2.fromScale(RIVAL_X[2], 0.455),
		UDim2.fromScale(0.40, 0.74),
		7,
		true,
		0.008,
		2.4,
		math.pi * 0.85,
		Color3.fromRGB(82, 248, 156)
	)

	local eventHeroes = SummonConfig.EVENT_BANNER.heroes
	setSpriteHero(leftHero, eventHeroes[1], Color3.fromRGB(92, 214, 255))
	setSpriteHero(rightHero, eventHeroes[2], Color3.fromRGB(82, 248, 156))

	-- Cinematic top & bottom gradient scrims so typography pops with ZERO hollow boxes
	local bottomScrim = Instance.new("Frame")
	bottomScrim.Name = "BottomScrim"
	bottomScrim.Position = UDim2.fromScale(0, 0.46)
	bottomScrim.Size = UDim2.fromScale(1, 0.54)
	bottomScrim.BackgroundColor3 = COLORS.Ink
	bottomScrim.BorderSizePixel = 0
	bottomScrim.ZIndex = 9
	bottomScrim.Parent = body
	local bGrad = Instance.new("UIGradient")
	bGrad.Rotation = 90
	bGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.28, 0.45),
		NumberSequenceKeypoint.new(0.62, 0.12),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	bGrad.Parent = bottomScrim

	local topScrim = Instance.new("Frame")
	topScrim.Name = "TopScrim"
	topScrim.Position = UDim2.fromScale(0, 0)
	topScrim.Size = UDim2.fromScale(1, 0.24)
	topScrim.BackgroundColor3 = COLORS.Ink
	topScrim.BorderSizePixel = 0
	topScrim.ZIndex = 9
	topScrim.Parent = body
	local tGrad = Instance.new("UIGradient")
	tGrad.Rotation = 90
	tGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(1, 1),
	})
	tGrad.Parent = topScrim

	-- Center angled "50 / 50" crest over the diagonal lightning slash
	local clashBadge = Instance.new("Frame")
	clashBadge.Name = "ClashBadge"
	clashBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	clashBadge.Position = UDim2.fromScale(0.50, 0.33)
	clashBadge.Size = UDim2.fromScale(0.105, 0.135)
	clashBadge.Rotation = -4
	clashBadge.BackgroundColor3 = COLORS.White
	clashBadge.BorderSizePixel = 0
	clashBadge.ZIndex = 10
	clashBadge.Parent = body
	SuperheroTheme.corner(clashBadge, 4)
	SuperheroTheme.triGradient(clashBadge, COLORS.GoldLight, COLORS.Amber, COLORS.Crimson)
	SuperheroTheme.stroke(clashBadge, COLORS.Ink, 2.2)

	SuperheroTheme.text(
		"Split",
		"50/50",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.54),
		clashBadge,
		{ strokeThickness = 2.0, zIndex = 11 }
	)
	SuperheroTheme.text(
		"Sub",
		"MYTHIC",
		COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.58),
		UDim2.fromScale(0.84, 0.34),
		clashBadge,
		{ strokeThickness = 1.4, zIndex = 11 }
	)

	-- Each rival's name and stars under their feet; a tap on them opens their details.
	local function buildRival(index: number, sprite: AnimatedSprite, accent: Color3)
		local heroId: string? = eventHeroes[index]
		local def = if heroId then HeroDefinitions[heroId] else nil
		local x = RIVAL_X[index]
		local color = accent:Lerp(COLORS.White, 0.55)

		local nameLabel = SuperheroTheme.text(
			`Name{index}`,
			if def then string.upper(def.name) else "MYTHIC",
			color,
			UDim2.fromScale(x - 0.17, 0.580),
			UDim2.fromScale(0.34, 0.066),
			body,
			{ strokeThickness = 2.4, zIndex = 10 }
		)

		local starsRow = Instance.new("Frame")
		starsRow.Name = `Stars{index}`
		starsRow.Position = UDim2.fromScale(x - 0.10, 0.652)
		starsRow.Size = UDim2.fromScale(0.20, 0.050)
		starsRow.BackgroundTransparency = 1
		starsRow.ZIndex = 10
		starsRow.Parent = body
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 1)
		layout.Parent = starsRow
		local stars: { ImageLabel } = {}
		for idx = 1, HeroStats.MAX_STARS do
			local star = SuperheroTheme.icon(
				`Star{idx}`,
				UiIcons.Star,
				UDim2.new(),
				UDim2.fromScale(STAR_WIDTH, 0.92),
				starsRow,
				true
			)
			star.ZIndex = 11
			table.insert(stars, star)
		end
		MenuKit.showStars(stars, if def then def.rarity else "Mythic", STAR_WIDTH)

		local hit = hitBox(
			`RivalHit{index}`,
			body,
			UDim2.fromScale(x - 0.16, 0.19),
			UDim2.fromScale(if index == 1 then 0.34 else 0.32, 0.515),
			hits
		)
		hit.MouseEnter:Connect(function()
			tweenScale(sprite.scale, 1.07)
			sprite.rim.ImageTransparency = 0.22
			nameLabel.TextColor3 = COLORS.White
			SoundPlayer.play("ui_hover")
		end)
		hit.MouseLeave:Connect(function()
			tweenScale(sprite.scale, 1)
			sprite.rim.ImageTransparency = 0.44
			nameLabel.TextColor3 = color
		end)
		hit.Activated:Connect(function()
			if heroId then
				onInspect(heroId)
			end
		end)
	end
	buildRival(1, leftHero, Color3.fromRGB(96, 206, 255))
	buildRival(2, rightHero, Color3.fromRGB(92, 238, 152))

	heading(body, SummonConfig.EVENT_BANNER.title, "LIMITED MYTHIC BANNER", COLORS.CrimsonLight)
	local timerLabel = timerBox(body, "ENDS IN")

	-- Overlay shown automatically once the 2-week event ends
	local endedOverlay = Instance.new("Frame")
	endedOverlay.Name = "EndedOverlay"
	endedOverlay.Size = UDim2.fromScale(1, 1)
	endedOverlay.BackgroundColor3 = COLORS.Ink
	endedOverlay.BackgroundTransparency = 0.28
	endedOverlay.BorderSizePixel = 0
	endedOverlay.Visible = false
	endedOverlay.ZIndex = 15
	endedOverlay.Parent = body

	SuperheroTheme.text(
		"EndedTitle",
		"LIMITED BANNER ENDED",
		COLORS.GoldLight,
		UDim2.fromScale(0.10, 0.33),
		UDim2.fromScale(0.80, 0.12),
		endedOverlay,
		{ strokeThickness = 2.6, zIndex = 16 }
	)
	local names = {}
	for _, heroId in eventHeroes do
		local def = HeroDefinitions[heroId]
		if def then
			table.insert(names, string.upper(def.name))
		end
	end
	SuperheroTheme.text(
		"EndedSub",
		`{table.concat(names, " & ")} JOINED THE STANDARD BANNER`,
		COLORS.OffWhite,
		UDim2.fromScale(0.10, 0.47),
		UDim2.fromScale(0.80, 0.07),
		endedOverlay,
		{ strokeThickness = 1.6, zIndex = 16 }
	)

	return {
		root = panel.root,
		timerLabel = timerLabel,
		endedOverlay = endedOverlay,
		leftHero = leftHero,
		rightHero = rightHero,
		clashCore = clashCore,
		clashBadge = clashBadge,
		lightningFx = lightningFx,
		bladeFx = bladeFx,
		embers = embers,
		active = true,
	}
end

-- ============================================================================
-- 2. STANDARD BANNER (its featured Mythic, a new one every 20 minutes)
-- ============================================================================
local function buildStandardShowcase(
	parent: Frame,
	hits: { TextButton },
	onInspect: (heroId: string) -> ()
): StandardShowcase
	local panel = SuperheroTheme.panel({
		name = "StandardShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(22, 16, 36),
		bodyBottom = Color3.fromRGB(10, 10, 22),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	local scenery = Instance.new("Frame")
	scenery.Name = "FeaturedScenery"
	scenery.Size = UDim2.fromScale(1, 1)
	scenery.BackgroundTransparency = 1
	scenery.ZIndex = 1
	scenery.Parent = body

	local leftCurtain = Instance.new("Frame")
	leftCurtain.Name = "LeftCurtain"
	leftCurtain.Size = UDim2.fromScale(1, 1)
	leftCurtain.BackgroundColor3 = COLORS.Ink
	leftCurtain.BorderSizePixel = 0
	leftCurtain.ZIndex = 3
	leftCurtain.Parent = body
	local cGrad = Instance.new("UIGradient")
	cGrad.Rotation = 0
	cGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.14),
		NumberSequenceKeypoint.new(0.30, 0.34),
		NumberSequenceKeypoint.new(0.54, 0.82),
		NumberSequenceKeypoint.new(1, 0.88),
	})
	cGrad.Parent = leftCurtain

	local scene = sceneFrame(body)

	-- Rising radiant embers around the spotlight stage
	local embers = spawnEmbers(scene, 14, 0.36, 0.84, 0.06, 0.90, {
		COLORS.GoldLight,
		COLORS.White,
		COLORS.AmberLight,
	}, 6)

	-- Massive unobstructed clickable Featured Mythic
	local heroSprite = makeAnimatedSprite(
		"FeaturedHero",
		scene,
		UDim2.fromScale(FEATURED_X, 0.50),
		UDim2.fromScale(0.48, 0.88),
		7,
		false,
		0.010,
		2.3,
		0,
		COLORS.GoldLight
	)

	-- Flash overlay played cleanly on 20-min hero rotation
	local flashOverlay = Instance.new("Frame")
	flashOverlay.Name = "RotationFlash"
	flashOverlay.Size = UDim2.fromScale(1, 1)
	flashOverlay.BackgroundColor3 = COLORS.White
	flashOverlay.BackgroundTransparency = 1
	flashOverlay.BorderSizePixel = 0
	flashOverlay.ZIndex = 14
	flashOverlay.Parent = body

	heading(body, "FEATURED MYTHIC", "HALF OF ALL MYTHICS YOU RECRUIT", COLORS.OffWhite)
	local timerLabel = timerBox(body, "NEW PICK IN")

	local heroName = SuperheroTheme.text(
		"HeroName",
		"MYTHIC HERO",
		COLORS.White,
		UDim2.fromScale(0.022, 0.205),
		UDim2.fromScale(0.42, 0.090),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.6, zIndex = 10 }
	)

	local ascends = SuperheroTheme.text(
		"Ascends",
		"",
		COLORS.PurpleLight,
		UDim2.fromScale(0.022, 0.302),
		UDim2.fromScale(0.42, 0.046),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 10 }
	)

	-- Pixel stars + Role + Origin strip
	local badgeRow = Instance.new("Frame")
	badgeRow.Name = "Badges"
	badgeRow.Position = UDim2.fromScale(0.022, 0.366)
	badgeRow.Size = UDim2.fromScale(0.44, 0.072)
	badgeRow.BackgroundTransparency = 1
	badgeRow.ZIndex = 10
	badgeRow.Parent = body

	local starsBox = Instance.new("Frame")
	starsBox.Name = "Stars"
	starsBox.Position = UDim2.fromScale(0, 0.10)
	starsBox.Size = UDim2.fromScale(0.32, 0.80)
	starsBox.BackgroundTransparency = 1
	starsBox.ZIndex = 10
	starsBox.Parent = badgeRow

	local starsLayout = Instance.new("UIListLayout")
	starsLayout.FillDirection = Enum.FillDirection.Horizontal
	starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starsLayout.Padding = UDim.new(0, 1)
	starsLayout.Parent = starsBox

	local stars: { ImageLabel } = {}
	for idx = 1, HeroStats.MAX_STARS do
		local star = SuperheroTheme.icon(
			`Star{idx}`,
			UiIcons.Star,
			UDim2.new(),
			UDim2.fromScale(STAR_WIDTH, 0.90),
			starsBox,
			true
		)
		star.ZIndex = 11
		table.insert(stars, star)
	end
	MenuKit.showStars(stars, "Mythic", STAR_WIDTH)

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Fighter,
		UDim2.fromScale(0.35, 0.5),
		UDim2.fromScale(0.080, 0.86),
		badgeRow,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 11

	local roleLabel = SuperheroTheme.text(
		"RoleLabel",
		"FIGHTER",
		COLORS.OffWhite,
		UDim2.fromScale(0.44, 0.14),
		UDim2.fromScale(0.18, 0.72),
		badgeRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 11 }
	)

	local originIcon = SuperheroTheme.icon(
		"OriginIcon",
		UiIcons.Origins.Cosmic,
		UDim2.fromScale(0.64, 0.5),
		UDim2.fromScale(0.080, 0.86),
		badgeRow,
		true
	)
	originIcon.AnchorPoint = Vector2.new(0, 0.5)
	originIcon.ZIndex = 11

	local originLabel = SuperheroTheme.text(
		"OriginLabel",
		"COSMIC",
		COLORS.CyanLight,
		UDim2.fromScale(0.73, 0.14),
		UDim2.fromScale(0.24, 0.72),
		badgeRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 11 }
	)

	local heroHit =
		hitBox("FeaturedHeroHit", body, UDim2.fromScale(FEATURED_X - 0.15, 0.04), UDim2.fromScale(0.31, 0.66), hits)

	-- Clickable NEXT UP card (borderless pixel portrait), under the featured hero's name
	local nextCard = hitBox("NextUpCard", body, UDim2.fromScale(0.022, 0.500), UDim2.fromScale(0.335, 0.165), hits)
	nextCard.BackgroundColor3 = Color3.fromRGB(20, 14, 36)
	nextCard.BackgroundTransparency = 0.14
	nextCard.BorderSizePixel = 0
	SuperheroTheme.corner(nextCard, 4)
	local nextStroke = SuperheroTheme.stroke(nextCard, COLORS.PurpleLight, 1.6)

	local nextPortrait =
		MenuKit.portrait("NextIcon", UDim2.fromScale(0.025, 0.08), UDim2.fromScale(0.24, 0.84), nextCard, false)
	nextPortrait.ZIndex = 13

	SuperheroTheme.text(
		"NextTitle",
		"NEXT UP",
		COLORS.PurpleLight,
		UDim2.fromScale(0.29, 0.10),
		UDim2.fromScale(0.68, 0.34),
		nextCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 13 }
	)

	local nextName = SuperheroTheme.text(
		"NextName",
		"...",
		COLORS.White,
		UDim2.fromScale(0.29, 0.44),
		UDim2.fromScale(0.68, 0.46),
		nextCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 13 }
	)

	local showcase: StandardShowcase = {
		root = panel.root,
		scenery = scenery,
		heroSprite = heroSprite,
		flashOverlay = flashOverlay,
		heroName = heroName,
		ascends = ascends,
		stars = stars,
		roleIcon = roleIcon,
		roleLabel = roleLabel,
		originIcon = originIcon,
		originLabel = originLabel,
		nextPortrait = nextPortrait,
		nextName = nextName,
		timerLabel = timerLabel,
		embers = embers,
		shownHeroId = nil,
		shownNextId = nil,
		lastSlot = -1,
	}

	heroHit.MouseEnter:Connect(function()
		tweenScale(heroSprite.scale, 1.07)
		heroSprite.rim.ImageTransparency = 0.22
		SoundPlayer.play("ui_hover")
	end)
	heroHit.MouseLeave:Connect(function()
		tweenScale(heroSprite.scale, 1)
		heroSprite.rim.ImageTransparency = 0.44
	end)
	heroHit.Activated:Connect(function()
		if showcase.shownHeroId then
			onInspect(showcase.shownHeroId)
		end
	end)

	nextCard.MouseEnter:Connect(function()
		nextStroke.Color = COLORS.GoldLight
		nextCard.BackgroundTransparency = 0.04
		SoundPlayer.play("ui_hover")
	end)
	nextCard.MouseLeave:Connect(function()
		nextStroke.Color = COLORS.PurpleLight
		nextCard.BackgroundTransparency = 0.14
	end)
	nextCard.Activated:Connect(function()
		if showcase.shownNextId then
			onInspect(showcase.shownNextId)
		end
	end)

	return showcase
end

-- Swap the artwork only when the featured hero changes.
local function syncFeaturedHero(showcase: StandardShowcase, now: number, animateSwap: boolean)
	local state = SummonOdds.featuredState(now)
	local currentId = state.current
	local nextId = state.nextUp
	local rotated = showcase.lastSlot ~= -1 and showcase.lastSlot ~= state.slot
	showcase.lastSlot = state.slot

	if currentId ~= showcase.shownHeroId then
		showcase.shownHeroId = currentId
		local def = if currentId then HeroDefinitions[currentId] else nil
		local heroColor = if def and def.color then def.color else COLORS.Gold
		local bright = heroColor:Lerp(COLORS.GoldLight, 0.28)
		setSpriteHero(showcase.heroSprite, currentId, bright)

		if def and currentId then
			Scenery.featured(showcase.scenery, currentId)
			for idx, ember in showcase.embers do
				ember.frame.BackgroundColor3 = if idx % 3 == 0
					then COLORS.White
					elseif idx % 2 == 0 then bright
					else COLORS.GoldLight
			end

			showcase.heroName.Text = string.upper(def.name)
			local ascended = def.ascendedName
			showcase.ascends.Text = if ascended then `ASCENDS INTO: {string.upper(ascended)}` else ""
			MenuKit.showStars(showcase.stars, def.rarity, STAR_WIDTH)
			showcase.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Fighter
			showcase.roleLabel.Text = string.upper(def.role)
			showcase.originIcon.Image = UiIcons.Origins[def.origin] or UiIcons.Origins.Cosmic
			showcase.originLabel.Text = string.upper(def.origin)
		end

		if animateSwap and rotated then
			showcase.heroSprite.scale.Scale = 0.72
			TweenService:Create(
				showcase.heroSprite.scale,
				TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			showcase.flashOverlay.BackgroundTransparency = 0.32
			TweenService:Create(
				showcase.flashOverlay,
				TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ BackgroundTransparency = 1 }
			):Play()
		end
	end

	if nextId ~= showcase.shownNextId then
		showcase.shownNextId = nextId
		MenuKit.showArt(showcase.nextPortrait, nextId, true, false)
		local nextDef = if nextId then HeroDefinitions[nextId] else nil
		showcase.nextName.Text = if nextDef then string.upper(nextDef.name) else "NONE"
	end

	showcase.timerLabel.Text = SummonBanners.formatTimer(state.remaining, true)
	return rotated
end

-- Shows the banner of `pool` and brings its timer and featured hero up to date.
function SummonBanners.refresh(deck: BannerDeck, pool: string, now: number?)
	local t = now or SummonOdds.now()
	deck.activePool = pool
	deck.event.root.Visible = pool == "Event"
	deck.standard.root.Visible = pool == "Standard"

	local ev = SummonOdds.eventState(t)
	deck.event.active = ev.active
	deck.event.endedOverlay.Visible = not ev.active
	deck.event.timerLabel.Text = if ev.active then SummonBanners.formatTimer(ev.remaining, false) else "ENDED"

	syncFeaturedHero(deck.standard, t, false)
end

-- A panel lies over the banner (or no longer does): the heroes under it can't be tapped.
function SummonBanners.setCovered(deck: BannerDeck, covered: boolean)
	for _, hit in deck.hits do
		hit.Visible = not covered
	end
end

-- Advances live animations for whichever banner is currently visible, plus countdown timers.
function SummonBanners.tick(deck: BannerDeck, elapsed: number, now: number)
	local pool = deck.activePool
	if pool == "Event" then
		local ev = deck.event
		local state = SummonOdds.eventState(now)
		if state.active ~= ev.active then
			ev.active = state.active
			ev.endedOverlay.Visible = not state.active
			if deck.onRotationChanged then
				deck.onRotationChanged()
			end
		end
		ev.timerLabel.Text = if state.active then SummonBanners.formatTimer(state.remaining, false) else "ENDED"

		tickSprite(ev.leftHero, elapsed)
		tickSprite(ev.rightHero, elapsed)
		tickEmbers(ev.embers, elapsed)

		ev.clashCore.BackgroundTransparency = 0.05 + 0.35 * (0.5 + 0.5 * math.sin(elapsed * 8.0))
		ev.clashBadge.Rotation = -4 + math.sin(elapsed * 2.4) * 2.2

		for idx, fx in ev.lightningFx do
			local flicker = 0.5 + 0.5 * math.sin(elapsed * (6.2 + idx * 2.1) + idx * 1.9)
			fx.ImageTransparency = 0.08 + 0.55 * (1 - flicker)
		end
		for idx, fx in ev.bladeFx do
			fx.Rotation = (if idx == 1 then 10 else 0) + math.sin(elapsed * 2.1 + idx) * 8
			fx.ImageTransparency = 0.10 + 0.28 * (0.5 + 0.5 * math.sin(elapsed * 3.8 + idx))
		end
	else
		local std = deck.standard
		local rotated = syncFeaturedHero(std, now, true)
		if rotated and deck.onRotationChanged then
			deck.onRotationChanged()
		end

		tickSprite(std.heroSprite, elapsed)
		tickEmbers(std.embers, elapsed)
	end
end

function SummonBanners.create(
	parent: Frame,
	onRotationChanged: (() -> ())?,
	onInspectHero: ((heroId: string) -> ())?
): BannerDeck
	local function inspect(heroId: string)
		if onInspectHero then
			onInspectHero(heroId)
		end
	end

	local hits: { TextButton } = {}
	local deck: BannerDeck = {
		event = buildEventShowcase(parent, hits, inspect),
		standard = buildStandardShowcase(parent, hits, inspect),
		activePool = "Event",
		hits = hits,
		onRotationChanged = onRotationChanged,
		onInspectHero = onInspectHero,
	}
	SummonBanners.refresh(deck, "Event")
	return deck
end

return SummonBanners
