--!strict
-- Cinematic painted-arena animated banner showcases for the Recruit Vault's three summon tabs,
-- with clickable heroes across every banner that open the Hero Details Inspector:
-- - Event ("ASGARDIAN RIVALS"): Dual real painted pixel worlds (Storm Celestial Temple vs Helheim
--   Underworld Castle) split by a comic-book ink-bordered lightning slash, towering clickable rivals
--   with glowing pixel silhouette rim-auras, zero-box gradient nameplates, and slim countdown pill.
-- - Featured ("FEATURED MYTHIC"): Dynamic origin-matched painted pixel arena + hero-colored comic
--   spotlight slab, unobstructed towering clickable Featured Mythic, poster-grade left stack, and
--   clickable NEXT UP preview card.
-- - Standard ("COSMIC RECRUIT"): Painted Cosmic Titan arena with live rarity drop-rate chips and
--   a commanding clickable V-formation trio with hover pop + live inspect nameplate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type FighterSprite = SpriteSheets.FighterSprite

local COLORS = SuperheroTheme.COLORS

local CHIP_TOP = 0.225
local CHIP_STEP = 0.135
local CHIP_AREA = 0.725
local CHIP_FILL = 0.84
local STANDARD_FEATURED_COUNT = 3
local IDLE_FRAME_SECONDS = 0.42
local STAR_WIDTH = 0.15

local ORIGIN_BACKGROUNDS: { [string]: string } = {
	Cosmic = "BossRush",
	Mystic = "RaidDrDemiseMap",
	Tech = "RaidMadRobotMap",
	Science = "OscorpLab",
	Mutant = "HydraLab",
	Skill = "Chinatown",
}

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

type FeaturedShowcase = {
	root: Frame,
	arenaBg: ImageLabel,
	tintOverlay: Frame,
	spotlightSlab: Frame,
	shockwaveRing: ImageLabel,
	heroSprite: AnimatedSprite,
	flashOverlay: Frame,
	tagline: TextLabel,
	ultAccent: Frame,
	heroName: TextLabel,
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

type StandardShowcase = {
	root: Frame,
	ring: ImageLabel,
	trio: { AnimatedSprite },
	trioBaseZ: { number },
	trioHoverLabel: TextLabel,
	trioHoverPill: Frame,
	embers: { DriftingEmber },
	rateLabels: { [string]: TextLabel },
	trioKey: string,
}

export type BannerDeck = {
	event: EventShowcase,
	featured: FeaturedShowcase,
	standard: StandardShowcase,
	activePool: string,
	activeTier: string,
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

local function addSpeedLines(parent: Instance, minX: number, maxX: number, rot: number, color: Color3, zIndex: number)
	for idx = 1, 5 do
		local line = Instance.new("Frame")
		line.Name = `SpeedLine{idx}`
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(minX + (maxX - minX) * ((idx - 0.5) / 5), 0.45)
		line.Size = UDim2.new(0, if idx % 2 == 0 then 3 else 2, 1.35, 0)
		line.Rotation = rot
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0.80 + (idx % 3) * 0.04
		line.BorderSizePixel = 0
		line.ZIndex = zIndex
		line.Parent = parent
	end
end

local function tweenScale(uiScale: UIScale, target: number)
	TweenService:Create(uiScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Scale = target,
	}):Play()
end

-- ============================================================================
-- 1. EVENT BANNER ("ASGARDIAN RIVALS" — Painted Dual-World Comic Versus Cover)
-- ============================================================================
local function buildEventShowcase(parent: Frame, onInspect: (heroId: string) -> ()): EventShowcase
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

	-- LEFT PAINTED WORLD: Storm-tinted Celestial Asgardian Temple (axis-aligned for reliable Roblox clipping)
	local leftWorld = Instance.new("Frame")
	leftWorld.Name = "LeftWorld"
	leftWorld.Position = UDim2.fromScale(0, 0)
	leftWorld.Size = UDim2.fromScale(0.50, 1)
	leftWorld.BackgroundColor3 = Color3.fromRGB(14, 24, 62)
	leftWorld.BorderSizePixel = 0
	leftWorld.ClipsDescendants = true
	leftWorld.ZIndex = 1
	leftWorld.Parent = body

	local leftBg = Instance.new("ImageLabel")
	leftBg.Name = "PaintedArena"
	leftBg.Size = UDim2.fromScale(1.45, 1.08)
	leftBg.Position = UDim2.fromScale(-0.18, -0.04)
	leftBg.BackgroundTransparency = 1
	leftBg.Image = SpriteSheets.backgrounds.BossRush.image
	leftBg.ImageColor3 = Color3.fromRGB(112, 178, 255)
	leftBg.ResampleMode = Enum.ResamplerMode.Pixelated
	leftBg.ScaleType = Enum.ScaleType.Crop
	leftBg.ZIndex = 1
	leftBg.Parent = leftWorld

	local leftTint = Instance.new("Frame")
	leftTint.Name = "Atmosphere"
	leftTint.Size = UDim2.fromScale(1, 1)
	leftTint.BackgroundColor3 = Color3.fromRGB(10, 32, 88)
	leftTint.BackgroundTransparency = 0.56
	leftTint.BorderSizePixel = 0
	leftTint.ZIndex = 2
	leftTint.Parent = leftWorld

	-- RIGHT PAINTED WORLD: Emerald-lit Underworld Helheim Citadel
	local rightWorld = Instance.new("Frame")
	rightWorld.Name = "RightWorld"
	rightWorld.Position = UDim2.fromScale(0.50, 0)
	rightWorld.Size = UDim2.fromScale(0.50, 1)
	rightWorld.BackgroundColor3 = Color3.fromRGB(10, 30, 24)
	rightWorld.BorderSizePixel = 0
	rightWorld.ClipsDescendants = true
	rightWorld.ZIndex = 1
	rightWorld.Parent = body

	local rightBg = Instance.new("ImageLabel")
	rightBg.Name = "PaintedArena"
	rightBg.Size = UDim2.fromScale(1.45, 1.08)
	rightBg.Position = UDim2.fromScale(-0.22, -0.04)
	rightBg.BackgroundTransparency = 1
	rightBg.Image = SpriteSheets.backgrounds.RaidDrDemiseMap.image
	rightBg.ImageColor3 = Color3.fromRGB(145, 255, 198)
	rightBg.ResampleMode = Enum.ResamplerMode.Pixelated
	rightBg.ScaleType = Enum.ScaleType.Crop
	rightBg.ZIndex = 1
	rightBg.Parent = rightWorld

	local rightTint = Instance.new("Frame")
	rightTint.Name = "Atmosphere"
	rightTint.Size = UDim2.fromScale(1, 1)
	rightTint.BackgroundColor3 = Color3.fromRGB(8, 38, 28)
	rightTint.BackgroundTransparency = 0.52
	rightTint.BorderSizePixel = 0
	rightTint.ZIndex = 2
	rightTint.Parent = rightWorld

	-- Seamless center shadow veil dissolving the vertical world join right behind the angled lightning slash
	local centerVeil = Instance.new("Frame")
	centerVeil.Name = "CenterVeil"
	centerVeil.AnchorPoint = Vector2.new(0.5, 0)
	centerVeil.Position = UDim2.fromScale(0.50, 0)
	centerVeil.Size = UDim2.fromScale(0.26, 1)
	centerVeil.BackgroundColor3 = COLORS.Ink
	centerVeil.BorderSizePixel = 0
	centerVeil.ZIndex = 3
	centerVeil.Parent = body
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

	-- Subtle diagonal comic speed-lines on each world
	addSpeedLines(body, 0.04, 0.44, 11, Color3.fromRGB(110, 212, 255), 3)
	addSpeedLines(body, 0.56, 0.96, 11, Color3.fromRGB(92, 255, 168), 3)

	-- Hero signature ultimate VFX framing (lightning bolts + shadow blades)
	local lightningFx: { ImageLabel } = {}
	local thunderArt = SpriteSheets.heroes.ThunderHero
	if thunderArt and thunderArt.ultimateEffects then
		local boltImg = (thunderArt.ultimateEffects.skyBolt or thunderArt.ultimateEffects.bolt)
		local boltImg2 = (thunderArt.ultimateEffects.bolt2 or thunderArt.ultimateEffects.bolt)
		local specs = {
			{ img = boltImg, pos = UDim2.fromScale(0.08, 0.44), size = UDim2.fromScale(0.18, 0.72), rot = -10 },
			{ img = boltImg2, pos = UDim2.fromScale(0.41, 0.40), size = UDim2.fromScale(0.14, 0.60), rot = 12 },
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
				fx.Parent = body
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
			fan.Position = UDim2.fromScale(0.89, 0.46)
			fan.Size = UDim2.fromScale(0.26, 0.72)
			fan.Rotation = 10
			fan.BackgroundTransparency = 1
			fan.Image = fanImg.image
			fan.ImageTransparency = 0.18
			fan.ResampleMode = Enum.ResamplerMode.Pixelated
			fan.ScaleType = Enum.ScaleType.Fit
			fan.ZIndex = 4
			fan.Parent = body
			table.insert(bladeFx, fan)
		end
		if glintImg then
			local glint = Instance.new("ImageLabel")
			glint.Name = "BladeGlint"
			glint.AnchorPoint = Vector2.new(0.5, 0.5)
			glint.Position = UDim2.fromScale(0.59, 0.30)
			glint.Size = UDim2.fromScale(0.09, 0.26)
			glint.BackgroundTransparency = 1
			glint.Image = glintImg.image
			glint.ImageTransparency = 0.16
			glint.ResampleMode = Enum.ResamplerMode.Pixelated
			glint.ScaleType = Enum.ScaleType.Fit
			glint.ZIndex = 4
			glint.Parent = body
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
	clashInk.Parent = body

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
	local embers = spawnEmbers(body, 7, 0.04, 0.45, 0.08, 0.86, {
		Color3.fromRGB(118, 224, 255),
		COLORS.GoldLight,
		COLORS.White,
	}, 6)
	for _, e in
		spawnEmbers(body, 7, 0.55, 0.96, 0.08, 0.86, {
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
		body,
		UDim2.fromScale(0.255, 0.49),
		UDim2.fromScale(0.42, 0.82),
		7,
		false,
		0.008,
		2.4,
		0,
		Color3.fromRGB(92, 214, 255)
	)
	local rightHero = makeAnimatedSprite(
		"RightHero",
		body,
		UDim2.fromScale(0.745, 0.495),
		UDim2.fromScale(0.42, 0.81),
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
	bottomScrim.Position = UDim2.fromScale(0, 0.60)
	bottomScrim.Size = UDim2.fromScale(1, 0.40)
	bottomScrim.BackgroundColor3 = COLORS.Ink
	bottomScrim.BorderSizePixel = 0
	bottomScrim.ZIndex = 9
	bottomScrim.Parent = body
	local bGrad = Instance.new("UIGradient")
	bGrad.Rotation = 90
	bGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.48),
		NumberSequenceKeypoint.new(1, 0.08),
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
	clashBadge.Position = UDim2.fromScale(0.50, 0.45)
	clashBadge.Size = UDim2.fromScale(0.105, 0.195)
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

	-- Zero-box comic hero titles + stars/icons + clickable INSPECT badge along bottom
	local function buildRivalFooter(
		heroId: string?,
		sprite: AnimatedSprite,
		accent: Color3,
		alignRight: boolean,
		hitName: string,
		hitPos: UDim2,
		hitSize: UDim2
	)
		local def = if heroId then HeroDefinitions[heroId] else nil
		local title = if def then string.upper(def.name) else "MYTHIC"

		local nameLabel = SuperheroTheme.text(
			`{hitName}Title`,
			title,
			accent:Lerp(COLORS.White, 0.55),
			UDim2.fromScale(if alignRight then 0.56 else 0.025, 0.715),
			UDim2.fromScale(0.415, 0.145),
			body,
			{
				align = if alignRight then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
				strokeThickness = 2.6,
				zIndex = 10,
			}
		)

		local metaRow = Instance.new("Frame")
		metaRow.Name = `{hitName}Meta`
		metaRow.Position = UDim2.fromScale(if alignRight then 0.56 else 0.025, 0.865)
		metaRow.Size = UDim2.fromScale(0.415, 0.105)
		metaRow.BackgroundTransparency = 1
		metaRow.ZIndex = 10
		metaRow.Parent = body

		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = if alignRight then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0.018, 0)
		list.Parent = metaRow

		local inspectChip = Instance.new("Frame")
		inspectChip.Name = "InspectChip"
		inspectChip.Size = UDim2.fromScale(0.27, 0.92)
		inspectChip.BackgroundColor3 = COLORS.Ink
		inspectChip.BackgroundTransparency = 0.25
		inspectChip.BorderSizePixel = 0
		inspectChip.LayoutOrder = if alignRight then 1 else 4
		inspectChip.ZIndex = 10
		inspectChip.Parent = metaRow
		SuperheroTheme.corner(inspectChip, 3)
		local inspectStroke = SuperheroTheme.stroke(inspectChip, accent, 1.4)

		local inspectText = SuperheroTheme.text(
			"Label",
			if alignRight then "DETAILS" else "DETAILS",
			accent:Lerp(COLORS.White, 0.4),
			UDim2.fromScale(0.08, 0.10),
			UDim2.fromScale(0.84, 0.80),
			inspectChip,
			{ strokeThickness = 1.3, zIndex = 11 }
		)

		if def then
			local roleIc = SuperheroTheme.icon(
				"RoleIcon",
				UiIcons.Roles[def.role] or UiIcons.Roles.Fighter,
				UDim2.new(),
				UDim2.fromScale(0.082, 0.94),
				metaRow,
				true
			)
			roleIc.LayoutOrder = if alignRight then 3 else 2
			roleIc.ZIndex = 10

			local origIc = SuperheroTheme.icon(
				"OriginIcon",
				UiIcons.Origins[def.origin] or UiIcons.Origins.Cosmic,
				UDim2.new(),
				UDim2.fromScale(0.082, 0.94),
				metaRow,
				true
			)
			origIc.LayoutOrder = if alignRight then 2 else 3
			origIc.ZIndex = 10
		end

		local starsWrap = Instance.new("Frame")
		starsWrap.Name = "Stars"
		starsWrap.Size = UDim2.fromScale(0.32, 0.86)
		starsWrap.BackgroundTransparency = 1
		starsWrap.LayoutOrder = if alignRight then 4 else 1
		starsWrap.ZIndex = 10
		starsWrap.Parent = metaRow
		local sLayout = Instance.new("UIListLayout")
		sLayout.FillDirection = Enum.FillDirection.Horizontal
		sLayout.HorizontalAlignment = if alignRight
			then Enum.HorizontalAlignment.Right
			else Enum.HorizontalAlignment.Left
		sLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		sLayout.Padding = UDim.new(0, 1)
		sLayout.Parent = starsWrap
		local stars: { ImageLabel } = {}
		for idx = 1, HeroStats.MAX_STARS do
			local st = SuperheroTheme.icon(
				`Star{idx}`,
				UiIcons.Star,
				UDim2.new(),
				UDim2.fromScale(STAR_WIDTH, 0.92),
				starsWrap,
				true
			)
			st.ZIndex = 11
			table.insert(stars, st)
		end
		MenuKit.showStars(stars, if def then def.rarity else "Mythic", STAR_WIDTH)

		-- Full-half interactive hitbox for clicking the rival to inspect!
		local hit = Instance.new("TextButton")
		hit.Name = hitName
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.BackgroundTransparency = 1
		hit.Position = hitPos
		hit.Size = hitSize
		hit.ZIndex = 12
		hit.Parent = body

		hit.MouseEnter:Connect(function()
			tweenScale(sprite.scale, 1.07)
			sprite.rim.ImageTransparency = 0.22
			inspectStroke.Color = COLORS.GoldLight
			inspectText.TextColor3 = COLORS.GoldLight
			nameLabel.TextColor3 = COLORS.White
			SoundPlayer.play("ui_hover")
		end)
		hit.MouseLeave:Connect(function()
			tweenScale(sprite.scale, 1)
			sprite.rim.ImageTransparency = 0.44
			inspectStroke.Color = accent
			inspectText.TextColor3 = accent:Lerp(COLORS.White, 0.4)
			nameLabel.TextColor3 = accent:Lerp(COLORS.White, 0.55)
		end)
		hit.Activated:Connect(function()
			if heroId then
				onInspect(heroId)
			end
		end)
	end

	buildRivalFooter(
		eventHeroes[1],
		leftHero,
		Color3.fromRGB(96, 206, 255),
		false,
		"LeftHeroHit",
		UDim2.fromScale(0, 0.14),
		UDim2.fromScale(0.47, 0.86)
	)
	buildRivalFooter(
		eventHeroes[2],
		rightHero,
		Color3.fromRGB(92, 238, 152),
		true,
		"RightHeroHit",
		UDim2.fromScale(0.53, 0.14),
		UDim2.fromScale(0.47, 0.86)
	)

	-- Top-left bold comic title
	SuperheroTheme.text(
		"EventTitle",
		SummonConfig.EVENT_BANNER.title,
		COLORS.GoldLight,
		UDim2.fromScale(0.022, 0.036),
		UDim2.fromScale(0.44, 0.140),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.8, zIndex = 11 }
	)

	-- Slim top-right single-line LIMITED + countdown pill (never blocks Hellene's crown!)
	local timerPill = Instance.new("Frame")
	timerPill.Name = "EventTimerPill"
	timerPill.AnchorPoint = Vector2.new(1, 0)
	timerPill.Position = UDim2.fromScale(0.978, 0.045)
	timerPill.Size = UDim2.fromScale(0.32, 0.105)
	timerPill.BackgroundColor3 = COLORS.Ink
	timerPill.BackgroundTransparency = 0.16
	timerPill.BorderSizePixel = 0
	timerPill.ZIndex = 11
	timerPill.Parent = body
	SuperheroTheme.corner(timerPill, 4)
	SuperheroTheme.stroke(timerPill, COLORS.Gold, 1.6)

	local limTag = Instance.new("Frame")
	limTag.Name = "LimitedTag"
	limTag.Position = UDim2.fromScale(0.025, 0.12)
	limTag.Size = UDim2.fromScale(0.34, 0.76)
	limTag.BackgroundColor3 = COLORS.White
	limTag.BorderSizePixel = 0
	limTag.ZIndex = 12
	limTag.Parent = timerPill
	SuperheroTheme.corner(limTag, 3)
	SuperheroTheme.gradient(limTag, COLORS.CrimsonLight, COLORS.CrimsonDeep, 90)

	SuperheroTheme.text(
		"Label",
		"LIMITED",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		limTag,
		{ strokeThickness = 1.3, zIndex = 13 }
	)

	local timerLabel = SuperheroTheme.text(
		"Clock",
		"14D 00H 00M",
		COLORS.GoldLight,
		UDim2.fromScale(0.39, 0.10),
		UDim2.fromScale(0.58, 0.80),
		timerPill,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 12 }
	)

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
		"EVENT ENDED",
		COLORS.GoldLight,
		UDim2.fromScale(0.10, 0.34),
		UDim2.fromScale(0.80, 0.18),
		endedOverlay,
		{ strokeThickness = 2.6, zIndex = 16 }
	)
	SuperheroTheme.text(
		"EndedSub",
		"THUNDER HERO & HELLENE JOINED STANDARD & FEATURED",
		COLORS.OffWhite,
		UDim2.fromScale(0.10, 0.54),
		UDim2.fromScale(0.80, 0.12),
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
-- 2. FEATURED MYTHIC BANNER (Origin-Matched Painted Arena + Comic Cover Stage)
-- ============================================================================
local function buildFeaturedShowcase(parent: Frame, onInspect: (heroId: string) -> ()): FeaturedShowcase
	local panel = SuperheroTheme.panel({
		name = "FeaturedShowcase",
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

	-- Origin-matched painted pixel arena background
	local arenaBg = Instance.new("ImageLabel")
	arenaBg.Name = "ArenaBg"
	arenaBg.Size = UDim2.fromScale(1, 1)
	arenaBg.BackgroundTransparency = 1
	arenaBg.Image = SpriteSheets.backgrounds.BossRush.image
	arenaBg.ImageColor3 = Color3.fromRGB(215, 220, 235)
	arenaBg.ResampleMode = Enum.ResamplerMode.Pixelated
	arenaBg.ScaleType = Enum.ScaleType.Crop
	arenaBg.ZIndex = 1
	arenaBg.Parent = body

	-- Hero-colored atmospheric tint + left-to-right comic shadow curtain for crisp poster legibility
	local tintOverlay = Instance.new("Frame")
	tintOverlay.Name = "HeroTint"
	tintOverlay.Size = UDim2.fromScale(1, 1)
	tintOverlay.BackgroundColor3 = Color3.fromRGB(48, 28, 16)
	tintOverlay.BackgroundTransparency = 0.62
	tintOverlay.BorderSizePixel = 0
	tintOverlay.ZIndex = 2
	tintOverlay.Parent = body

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
		NumberSequenceKeypoint.new(0.42, 0.34),
		NumberSequenceKeypoint.new(0.68, 0.82),
		NumberSequenceKeypoint.new(1, 0.88),
	})
	cGrad.Parent = leftCurtain

	-- Angled hero-colored comic spotlight slab slashing behind the featured Mythic
	local spotlightSlab = Instance.new("Frame")
	spotlightSlab.Name = "SpotlightSlab"
	spotlightSlab.AnchorPoint = Vector2.new(0.5, 0.5)
	spotlightSlab.Position = UDim2.fromScale(0.74, 0.50)
	spotlightSlab.Size = UDim2.fromScale(0.28, 1.35)
	spotlightSlab.Rotation = 12
	spotlightSlab.BackgroundColor3 = COLORS.Gold
	spotlightSlab.BackgroundTransparency = 0.68
	spotlightSlab.BorderSizePixel = 0
	spotlightSlab.ZIndex = 4
	spotlightSlab.Parent = body

	addSpeedLines(body, 0.52, 0.96, 12, COLORS.White, 4)

	local shockwaveRing = Instance.new("ImageLabel")
	shockwaveRing.Name = "ShockwaveRing"
	shockwaveRing.AnchorPoint = Vector2.new(0.5, 0.5)
	shockwaveRing.Position = UDim2.fromScale(0.74, 0.50)
	shockwaveRing.Size = UDim2.fromScale(0.88, 0.88)
	shockwaveRing.SizeConstraint = Enum.SizeConstraint.RelativeYY
	shockwaveRing.BackgroundTransparency = 1
	shockwaveRing.Image = UiIcons.ShockwaveRing
	shockwaveRing.ImageColor3 = COLORS.Gold
	shockwaveRing.ImageTransparency = 0.32
	shockwaveRing.ResampleMode = Enum.ResamplerMode.Pixelated
	shockwaveRing.ScaleType = Enum.ScaleType.Fit
	shockwaveRing.ZIndex = 5
	shockwaveRing.Parent = body

	-- Rising radiant embers around the spotlight stage
	local embers = spawnEmbers(body, 14, 0.48, 0.96, 0.06, 0.90, {
		COLORS.GoldLight,
		COLORS.White,
		COLORS.AmberLight,
	}, 6)

	-- Massive unobstructed clickable Featured Mythic towering over the right stage
	local heroSprite = makeAnimatedSprite(
		"FeaturedHero",
		body,
		UDim2.fromScale(0.74, 0.50),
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

	-- LEFT COMIC POSTER STACK: 50/50 badge + inline timer | Hero Name | Stars+Role+Origin | Ultimate + Details | NEXT UP
	local rateBadge = Instance.new("Frame")
	rateBadge.Name = "RateUpBadge"
	rateBadge.Position = UDim2.fromScale(0.025, 0.055)
	rateBadge.Size = UDim2.fromScale(0.195, 0.098)
	rateBadge.BackgroundColor3 = COLORS.White
	rateBadge.BorderSizePixel = 0
	rateBadge.ZIndex = 10
	rateBadge.Parent = body
	SuperheroTheme.corner(rateBadge, 3)
	SuperheroTheme.gradient(rateBadge, COLORS.GoldLight, COLORS.AmberDeep, 90)
	SuperheroTheme.stroke(rateBadge, COLORS.Ink, 1.6)

	SuperheroTheme.text(
		"Label",
		"50/50 FEATURED",
		COLORS.White,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		rateBadge,
		{ strokeThickness = 1.5, zIndex = 11 }
	)

	local timerPill = Instance.new("Frame")
	timerPill.Name = "RotationTimerPill"
	timerPill.Position = UDim2.fromScale(0.230, 0.055)
	timerPill.Size = UDim2.fromScale(0.140, 0.098)
	timerPill.BackgroundColor3 = COLORS.Ink
	timerPill.BackgroundTransparency = 0.22
	timerPill.BorderSizePixel = 0
	timerPill.ZIndex = 10
	timerPill.Parent = body
	SuperheroTheme.corner(timerPill, 3)
	SuperheroTheme.stroke(timerPill, COLORS.Gold, 1.5)

	local timerLabel = SuperheroTheme.text(
		"Clock",
		"20:00",
		COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.10),
		UDim2.fromScale(0.84, 0.80),
		timerPill,
		{ strokeThickness = 1.6, zIndex = 11 }
	)

	local heroName = SuperheroTheme.text(
		"HeroName",
		"MYTHIC HERO",
		COLORS.White,
		UDim2.fromScale(0.025, 0.175),
		UDim2.fromScale(0.49, 0.195),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.8, zIndex = 10 }
	)

	-- Pixel stars + Role + Origin strip
	local badgeRow = Instance.new("Frame")
	badgeRow.Name = "Badges"
	badgeRow.Position = UDim2.fromScale(0.025, 0.382)
	badgeRow.Size = UDim2.fromScale(0.46, 0.115)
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

	-- Ultimate signature bar + clickable DETAILS pill
	local ultRow = Instance.new("Frame")
	ultRow.Name = "UltRow"
	ultRow.Position = UDim2.fromScale(0.025, 0.520)
	ultRow.Size = UDim2.fromScale(0.45, 0.115)
	ultRow.BackgroundTransparency = 1
	ultRow.ZIndex = 10
	ultRow.Parent = body

	local ultAccent = Instance.new("Frame")
	ultAccent.Name = "Accent"
	ultAccent.Position = UDim2.fromScale(0, 0.12)
	ultAccent.Size = UDim2.new(0, 4, 0.76, 0)
	ultAccent.BackgroundColor3 = COLORS.GoldLight
	ultAccent.BorderSizePixel = 0
	ultAccent.ZIndex = 10
	ultAccent.Parent = ultRow

	local tagline = SuperheroTheme.text(
		"Tagline",
		"ULTIMATE",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.12),
		UDim2.fromScale(0.65, 0.76),
		ultRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 10 }
	)

	local detailsBtn = Instance.new("TextButton")
	detailsBtn.Name = "FeaturedDetailsBtn"
	detailsBtn.Text = ""
	detailsBtn.AutoButtonColor = false
	detailsBtn.Position = UDim2.fromScale(0.70, 0.08)
	detailsBtn.Size = UDim2.fromScale(0.29, 0.84)
	detailsBtn.BackgroundColor3 = COLORS.Ink
	detailsBtn.BackgroundTransparency = 0.18
	detailsBtn.BorderSizePixel = 0
	detailsBtn.ZIndex = 12
	detailsBtn.Parent = ultRow
	SuperheroTheme.corner(detailsBtn, 3)
	local detailsStroke = SuperheroTheme.stroke(detailsBtn, COLORS.Gold, 1.5)

	local detailsText = SuperheroTheme.text(
		"Label",
		"DETAILS",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		detailsBtn,
		{ strokeThickness = 1.4, zIndex = 13 }
	)

	-- Clickable right-side stage hitbox over the Featured Hero
	local heroHit = Instance.new("TextButton")
	heroHit.Name = "FeaturedHeroHit"
	heroHit.Text = ""
	heroHit.AutoButtonColor = false
	heroHit.BackgroundTransparency = 1
	heroHit.Position = UDim2.fromScale(0.50, 0.04)
	heroHit.Size = UDim2.fromScale(0.49, 0.92)
	heroHit.ZIndex = 12
	heroHit.Parent = body

	-- Clickable BOTTOM-LEFT NEXT UP card (borderless pixel portrait)
	local nextCard = Instance.new("TextButton")
	nextCard.Name = "NextUpCard"
	nextCard.Text = ""
	nextCard.AutoButtonColor = false
	nextCard.Position = UDim2.fromScale(0.025, 0.710)
	nextCard.Size = UDim2.fromScale(0.355, 0.235)
	nextCard.BackgroundColor3 = Color3.fromRGB(20, 14, 36)
	nextCard.BackgroundTransparency = 0.14
	nextCard.BorderSizePixel = 0
	nextCard.ZIndex = 12
	nextCard.Parent = body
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

	local showcase: FeaturedShowcase = {
		root = panel.root,
		arenaBg = arenaBg,
		tintOverlay = tintOverlay,
		spotlightSlab = spotlightSlab,
		shockwaveRing = shockwaveRing,
		heroSprite = heroSprite,
		flashOverlay = flashOverlay,
		tagline = tagline,
		ultAccent = ultAccent,
		heroName = heroName,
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

	local function hoverFeatured(on: boolean)
		tweenScale(heroSprite.scale, if on then 1.07 else 1)
		heroSprite.rim.ImageTransparency = if on then 0.22 else 0.44
		detailsStroke.Color = if on then COLORS.White else COLORS.Gold
		detailsText.TextColor3 = if on then COLORS.White else COLORS.GoldLight
	end

	heroHit.MouseEnter:Connect(function()
		hoverFeatured(true)
		SoundPlayer.play("ui_hover")
	end)
	heroHit.MouseLeave:Connect(function()
		hoverFeatured(false)
	end)
	heroHit.Activated:Connect(function()
		if showcase.shownHeroId then
			onInspect(showcase.shownHeroId)
		end
	end)

	detailsBtn.MouseEnter:Connect(function()
		hoverFeatured(true)
		SoundPlayer.play("ui_hover")
	end)
	detailsBtn.MouseLeave:Connect(function()
		hoverFeatured(false)
	end)
	detailsBtn.Activated:Connect(function()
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

-- ============================================================================
-- 3. STANDARD BANNER ("COSMIC RECRUIT" — Painted Cosmic Arena + Clickable Trio)
-- ============================================================================
local function standardTrioIds(now: number): { string }
	local excluded = SummonOdds.eventExcluded(now)
	local picked = {}
	for _, heroId in MenuKit.heroOrder() do
		if not excluded[heroId] then
			table.insert(picked, heroId)
			if #picked >= STANDARD_FEATURED_COUNT then
				break
			end
		end
	end
	return picked
end

local function buildStandardShowcase(parent: Frame, onInspect: (heroId: string) -> ()): StandardShowcase
	local panel = SuperheroTheme.panel({
		name = "StandardShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(16, 14, 42),
		bodyBottom = Color3.fromRGB(8, 10, 26),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	-- Painted Cosmic Titan Arena background
	local bg = Instance.new("ImageLabel")
	bg.Name = "PaintedCosmicArena"
	bg.BackgroundTransparency = 1
	bg.Image = SpriteSheets.backgrounds.RaidGauntletTitanMap.image
	bg.ImageColor3 = Color3.fromRGB(198, 186, 255)
	bg.ResampleMode = Enum.ResamplerMode.Pixelated
	bg.ScaleType = Enum.ScaleType.Crop
	bg.Size = UDim2.fromScale(1, 1)
	bg.ZIndex = 1
	bg.Parent = body

	-- Left-side dark curtain so rarity chips stay crisp while right arena shines
	local curtain = Instance.new("Frame")
	curtain.Name = "LeftCurtain"
	curtain.Size = UDim2.fromScale(1, 1)
	curtain.BackgroundColor3 = COLORS.Ink
	curtain.BorderSizePixel = 0
	curtain.ZIndex = 2
	curtain.Parent = body
	local cGrad = Instance.new("UIGradient")
	cGrad.Rotation = 0
	cGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(0.38, 0.42),
		NumberSequenceKeypoint.new(0.60, 0.84),
		NumberSequenceKeypoint.new(1, 0.78),
	})
	cGrad.Parent = curtain

	addSpeedLines(body, 0.42, 0.96, 10, COLORS.CyanLight, 3)

	local ring = Instance.new("ImageLabel")
	ring.Name = "CosmicRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.70, 0.48)
	ring.Size = UDim2.fromScale(0.88, 0.88)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.BackgroundTransparency = 1
	ring.Image = UiIcons.ShockwaveRing
	ring.ImageColor3 = COLORS.CyanLight
	ring.ImageTransparency = 0.36
	ring.ResampleMode = Enum.ResamplerMode.Pixelated
	ring.ScaleType = Enum.ScaleType.Fit
	ring.ZIndex = 3
	ring.Parent = body

	local embers = spawnEmbers(body, 14, 0.40, 0.96, 0.06, 0.90, {
		COLORS.CyanLight,
		COLORS.GoldLight,
		COLORS.PurpleLight,
	}, 4)

	-- Hover/selection nameplate floating cleanly below the Cosmic trio's boots
	local trioHoverPill = Instance.new("Frame")
	trioHoverPill.Name = "TrioInspectPill"
	trioHoverPill.AnchorPoint = Vector2.new(0.5, 0.5)
	trioHoverPill.Position = UDim2.fromScale(0.70, 0.922)
	trioHoverPill.Size = UDim2.fromScale(0.32, 0.095)
	trioHoverPill.BackgroundColor3 = COLORS.Ink
	trioHoverPill.BackgroundTransparency = 0.16
	trioHoverPill.BorderSizePixel = 0
	trioHoverPill.ZIndex = 12
	trioHoverPill.Parent = body
	SuperheroTheme.corner(trioHoverPill, 4)
	SuperheroTheme.stroke(trioHoverPill, COLORS.Gold, 1.5)

	local trioHoverLabel = SuperheroTheme.text(
		"Text",
		"TAP A HERO FOR DETAILS",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		trioHoverPill,
		{ strokeThickness = 1.5, zIndex = 13 }
	)

	-- Commanding clickable V-formation trio of top eligible heroes
	local poses = {
		{
			pos = UDim2.fromScale(0.70, 0.43),
			size = UDim2.fromScale(0.39, 0.82),
			hitPos = UDim2.fromScale(0.59, 0.04),
			hitSize = UDim2.fromScale(0.22, 0.82),
			z = 7,
			phase = 0,
		},
		{
			pos = UDim2.fromScale(0.49, 0.49),
			size = UDim2.fromScale(0.30, 0.70),
			hitPos = UDim2.fromScale(0.39, 0.12),
			hitSize = UDim2.fromScale(0.20, 0.76),
			z = 5,
			phase = 1.4,
		},
		{
			pos = UDim2.fromScale(0.90, 0.49),
			size = UDim2.fromScale(0.30, 0.70),
			hitPos = UDim2.fromScale(0.81, 0.12),
			hitSize = UDim2.fromScale(0.19, 0.76),
			z = 5,
			phase = 2.8,
		},
	}

	local trio: { AnimatedSprite } = {}
	local trioBaseZ: { number } = {}
	for idx, pose in poses do
		local sprite = makeAnimatedSprite(
			`Hero{idx}`,
			body,
			pose.pos,
			pose.size,
			pose.z,
			false,
			0.009,
			2.2,
			pose.phase,
			COLORS.GoldLight
		)
		table.insert(trio, sprite)
		table.insert(trioBaseZ, pose.z)

		local hit = Instance.new("TextButton")
		hit.Name = `TrioHit{idx}`
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.BackgroundTransparency = 1
		hit.Position = pose.hitPos
		hit.Size = pose.hitSize
		hit.ZIndex = 11
		hit.Parent = body

		hit.MouseEnter:Connect(function()
			tweenScale(sprite.scale, 1.09)
			sprite.rim.ImageTransparency = 0.18
			sprite.holder.ZIndex = 10
			sprite.rim.ZIndex = 10
			sprite.image.ZIndex = 11
			local def = if sprite.heroId then HeroDefinitions[sprite.heroId] else nil
			trioHoverLabel.Text = if def then `{string.upper(def.name)} • DETAILS` else "DETAILS"
			SoundPlayer.play("ui_hover")
		end)
		hit.MouseLeave:Connect(function()
			tweenScale(sprite.scale, 1)
			sprite.rim.ImageTransparency = 0.44
			sprite.holder.ZIndex = pose.z
			sprite.rim.ZIndex = pose.z
			sprite.image.ZIndex = pose.z + 1
			trioHoverLabel.Text = "TAP A HERO FOR DETAILS"
		end)
		hit.Activated:Connect(function()
			if sprite.heroId then
				onInspect(sprite.heroId)
			end
		end)
	end

	-- Left column: Bold title + tall clean rarity odds chips
	SuperheroTheme.text(
		"Title",
		"COSMIC RECRUIT",
		COLORS.GoldLight,
		UDim2.fromScale(0.024, 0.052),
		UDim2.fromScale(0.38, 0.145),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.6, zIndex = 8 }
	)

	local odds = SummonOdds.rarityOdds("Standard", "Standard")
	local shown = 0
	for _, rarity in SummonConfig.RARITY_ORDER do
		if odds[rarity] > 0 then
			shown += 1
		end
	end
	local chipStep = math.min(CHIP_STEP, CHIP_AREA / math.max(shown, 1))
	local rowIdx = 0
	local rateLabels: { [string]: TextLabel } = {}

	for index = #SummonConfig.RARITY_ORDER, 1, -1 do
		local rarity = SummonConfig.RARITY_ORDER[index]
		if odds[rarity] > 0 then
			local rarityColor = COLORS.Rarity[rarity] or COLORS.White
			local chipStroke = if rarity == "Divine"
				then Color3.fromRGB(255, 224, 88)
				elseif rarity == "Secret" then Color3.fromRGB(212, 84, 255)
				else rarityColor
			local chipLabelColor = if rarity == "Secret"
				then Color3.fromRGB(238, 176, 255)
				elseif rarity == "Divine" then Color3.fromRGB(255, 244, 176)
				else rarityColor

			local chip = Instance.new("Frame")
			chip.Name = `Odds{rarity}`
			chip.Position = UDim2.fromScale(0.024, CHIP_TOP + rowIdx * chipStep)
			chip.Size = UDim2.fromScale(0.34, chipStep * CHIP_FILL)
			chip.BackgroundColor3 = if rarity == "Secret" or rarity == "Divine" then COLORS.White else COLORS.Inset
			chip.BackgroundTransparency = if rarity == "Secret" or rarity == "Divine" then 0.04 else 0.16
			chip.BorderSizePixel = 0
			chip.ZIndex = 8
			chip.Parent = body
			SuperheroTheme.corner(chip, 3)
			SuperheroTheme.stroke(chip, chipStroke, if rarity == "Secret" or rarity == "Divine" then 1.8 else 1.5)

			if rarity == "Secret" then
				local chipGrad = Instance.new("UIGradient")
				chipGrad.Rotation = 15
				chipGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 4, 14)),
					ColorSequenceKeypoint.new(0.45, Color3.fromRGB(22, 8, 42)),
					ColorSequenceKeypoint.new(0.78, Color3.fromRGB(142, 26, 224)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 56, 255)),
				})
				chipGrad.Parent = chip
			elseif rarity == "Divine" then
				local chipGrad = Instance.new("UIGradient")
				chipGrad.Rotation = 15
				chipGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 162, 22)),
					ColorSequenceKeypoint.new(0.36, Color3.fromRGB(168, 118, 22)),
					ColorSequenceKeypoint.new(0.56, Color3.fromRGB(26, 116, 232)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 206, 255)),
				})
				chipGrad.Parent = chip
			end

			local bar = Instance.new("Frame")
			bar.Name = "Accent"
			bar.BackgroundColor3 = if rarity == "Secret" or rarity == "Divine" then COLORS.White else chipStroke
			bar.BorderSizePixel = 0
			bar.Size = UDim2.new(0, 4, 1, 0)
			bar.ZIndex = 9
			bar.Parent = chip
			if rarity == "Secret" then
				SuperheroTheme.gradient(bar, Color3.fromRGB(224, 72, 255), Color3.fromRGB(8, 4, 14), 90)
			elseif rarity == "Divine" then
				SuperheroTheme.gradient(bar, Color3.fromRGB(255, 228, 86), Color3.fromRGB(48, 208, 255), 90)
			end

			SuperheroTheme.text(
				"Rarity",
				string.upper(rarity),
				chipLabelColor,
				UDim2.fromScale(0.06, 0.12),
				UDim2.fromScale(0.54, 0.76),
				chip,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 9 }
			)

			rateLabels[rarity] = SuperheroTheme.text(
				"Rate",
				MenuKit.percent(odds[rarity]),
				COLORS.White,
				UDim2.fromScale(0.60, 0.12),
				UDim2.fromScale(0.36, 0.76),
				chip,
				{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 9 }
			)
			rowIdx += 1
		end
	end

	return {
		root = panel.root,
		ring = ring,
		trio = trio,
		trioBaseZ = trioBaseZ,
		trioHoverLabel = trioHoverLabel,
		trioHoverPill = trioHoverPill,
		embers = embers,
		rateLabels = rateLabels,
		trioKey = "",
	}
end

-- Applies a featured hero's painted origin arena, signature color, badges, and sprite.
local function syncFeaturedHero(showcase: FeaturedShowcase, now: number, animateSwap: boolean)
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

		if def then
			local bgName = ORIGIN_BACKGROUNDS[def.origin] or "BossRush"
			local bgArt = SpriteSheets.backgrounds[bgName]
			showcase.arenaBg.Image = if bgArt then bgArt.image else UiIcons.SummonBannerBg
			showcase.tintOverlay.BackgroundColor3 = heroColor:Lerp(COLORS.Ink, 0.58)
			showcase.spotlightSlab.BackgroundColor3 = bright
			showcase.shockwaveRing.ImageColor3 = heroColor:Lerp(COLORS.White, 0.25)
			showcase.ultAccent.BackgroundColor3 = bright
			for idx, ember in showcase.embers do
				ember.frame.BackgroundColor3 = if idx % 3 == 0
					then COLORS.White
					elseif idx % 2 == 0 then bright
					else COLORS.GoldLight
			end

			showcase.tagline.Text = string.upper(def.ultimate.name)
			showcase.heroName.Text = string.upper(def.name)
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

-- Updates tier-dependent drop rate labels and active showcase visibility.
-- `lucky`: the player has 2x RECRUIT LUCK, so the rates shown are its (SummonOdds).
function SummonBanners.refresh(deck: BannerDeck, pool: string, tier: string, now: number?, lucky: boolean?)
	local t = now or SummonOdds.now()
	deck.activePool = pool
	deck.activeTier = tier

	deck.event.root.Visible = pool == "Event"
	deck.featured.root.Visible = pool == "Featured"
	deck.standard.root.Visible = pool == "Standard"

	local ev = SummonOdds.eventState(t)
	deck.event.active = ev.active
	deck.event.endedOverlay.Visible = not ev.active
	deck.event.timerLabel.Text = if ev.active then SummonBanners.formatTimer(ev.remaining, false) else "ENDED"

	syncFeaturedHero(deck.featured, t, false)

	local trioIds = standardTrioIds(t)
	local trioKey = table.concat(trioIds, ",")
	if trioKey ~= deck.standard.trioKey then
		deck.standard.trioKey = trioKey
		for idx, sprite in deck.standard.trio do
			local heroId = trioIds[idx]
			local def = if heroId then HeroDefinitions[heroId] else nil
			local rimColor = if def and def.rarity == "Divine"
				then Color3.fromRGB(255, 224, 92)
				elseif def and def.rarity == "Secret" then Color3.fromRGB(210, 96, 255)
				else COLORS.GoldLight
			setSpriteHero(sprite, heroId, rimColor)
		end
	end
	local stdOdds = SummonOdds.rarityOdds(tier, "Standard", t, lucky)
	for rarity, label in deck.standard.rateLabels do
		label.Text = MenuKit.percent(stdOdds[rarity] or 0)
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
	elseif pool == "Featured" then
		local feat = deck.featured
		local rotated = syncFeaturedHero(feat, now, true)
		if rotated and deck.onRotationChanged then
			deck.onRotationChanged()
		end

		tickSprite(feat.heroSprite, elapsed)
		tickEmbers(feat.embers, elapsed)

		feat.shockwaveRing.Rotation = (elapsed * 24) % 360
		local pulse = 0.5 + 0.5 * math.sin(elapsed * 3.0)
		feat.shockwaveRing.ImageTransparency = 0.24 + 0.18 * (1 - pulse)
	elseif pool == "Standard" then
		local std = deck.standard
		for _, sprite in std.trio do
			tickSprite(sprite, elapsed)
		end
		tickEmbers(std.embers, elapsed)

		std.ring.Rotation = (elapsed * 18) % 360
		std.ring.ImageTransparency = 0.30 + 0.16 * (0.5 + 0.5 * math.sin(elapsed * 2.6))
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

	local deck: BannerDeck = {
		event = buildEventShowcase(parent, inspect),
		featured = buildFeaturedShowcase(parent, inspect),
		standard = buildStandardShowcase(parent, inspect),
		activePool = "Event",
		activeTier = "Standard",
		onRotationChanged = onRotationChanged,
		onInspectHero = onInspectHero,
	}
	SummonBanners.refresh(deck, "Event", "Standard")
	return deck
end

return SummonBanners
