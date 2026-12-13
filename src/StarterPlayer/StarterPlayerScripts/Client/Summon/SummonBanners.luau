--!strict
-- Dynamic animated banner showcases for the Recruit Vault's three summon tabs:
-- - Event ("ASGARDIAN RIVALS"): 2-week limited dual-Mythic face-off (Thunder Hero vs Hellene)
--   with split storm/shadow backdrops, flickering lightning & shadow blades, live countdown, and
--   animated idle sprites facing each other.
-- - Featured ("FEATURED MYTHIC"): 20-minute rotating Mythic showcase tinted to the featured hero's
--   signature color, with a live countdown, NEXT UP preview card, animated hero idle sprite over a
--   radiant halo, and pop transitions when the pick rotates.
-- - Standard ("COSMIC RECRUIT"): animated 16-bit Cosmic Rift showcase with pulsing galaxy nebula,
--   rotating shockwave ring, animated V-formation trio of top eligible heroes, and live drop-rate
--   chips that update when switching between Normal, Gold, and Diamond tiers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type FighterSprite = SpriteSheets.FighterSprite

local COLORS = SuperheroTheme.COLORS

local CHIP_TOP = 0.43
local CHIP_STEP = 0.13
local CHIP_AREA = 0.53
local CHIP_FILL = 0.83
local STANDARD_FEATURED_COUNT = 3
local IDLE_FRAME_SECONDS = 0.42
local STAR_WIDTH = 0.15

export type AnimatedSprite = {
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
	leftName: TextLabel,
	rightName: TextLabel,
	leftAura: ImageLabel,
	rightAura: ImageLabel,
	clashBeam: Frame,
	clashBadge: Frame,
	lightningFx: { ImageLabel },
	bladeFx: { ImageLabel },
	embers: { DriftingEmber },
	tierRateLabel: TextLabel,
	active: boolean,
}

type FeaturedShowcase = {
	root: Frame,
	bgGradient: UIGradient,
	pedestal: Frame,
	galaxyHalo: ImageLabel,
	shockwaveRing: ImageLabel,
	glowOrb: Frame,
	heroSprite: AnimatedSprite,
	heroScale: UIScale,
	flashOverlay: Frame,
	tagline: TextLabel,
	heroName: TextLabel,
	stars: { ImageLabel },
	roleIcon: ImageLabel,
	roleLabel: TextLabel,
	originIcon: ImageLabel,
	originLabel: TextLabel,
	nextPortrait: ImageLabel,
	nextName: TextLabel,
	timerLabel: TextLabel,
	tierRateLabel: TextLabel,
	embers: { DriftingEmber },
	shownHeroId: string?,
	shownNextId: string?,
	lastSlot: number,
}

type StandardShowcase = {
	root: Frame,
	galaxy: ImageLabel,
	ring: ImageLabel,
	trio: { AnimatedSprite },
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
		return
	end
	local art = SpriteSheets.heroes[heroId]
	if art == nil or #art.idle == 0 then
		if sprite.lastFrame ~= -1 then
			sprite.lastFrame = -1
			sprite.image.ImageRectOffset = Vector2.zero
			sprite.image.ImageRectSize = Vector2.zero
			MenuKit.showArt(sprite.image, heroId, true, true)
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
	sprite.image.Image = img
	sprite.image.BackgroundTransparency = 1
	sprite.image.ImageColor3 = COLORS.White
	sprite.image.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.image.ScaleType = Enum.ScaleType.Fit
	if sprite.flipX then
		sprite.image.ImageRectOffset = Vector2.new(offset.X + cell.X, offset.Y)
		sprite.image.ImageRectSize = Vector2.new(-cell.X, cell.Y)
	else
		sprite.image.ImageRectOffset = offset
		sprite.image.ImageRectSize = cell
	end
end

local function setSpriteHero(sprite: AnimatedSprite, heroId: string?)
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
	bobPhase: number
): AnimatedSprite
	local image = MenuKit.portrait(name, pos, size, parent, false)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.ZIndex = zIndex
	return {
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
	sprite.image.Position =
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
		local sz = if idx % 3 == 0 then 6 elseif idx % 2 == 0 then 5 else 3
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
			sway = 0.012 + (idx % 3) * 0.005,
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
			else 0.12
	end
end

-- ============================================================================
-- 1. EVENT BANNER ("ASGARDIAN RIVALS" — Thunder Hero vs Hellene)
-- ============================================================================
local function buildEventShowcase(parent: Frame): EventShowcase
	local panel = SuperheroTheme.panel({
		name = "EventShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.CrimsonLight,
		rimMid = COLORS.Crimson,
		rimDeep = COLORS.CrimsonDeep,
		bodyTop = Color3.fromRGB(16, 18, 42),
		bodyBottom = Color3.fromRGB(8, 10, 22),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	-- Split storm-blue (left) vs death-emerald (right) dramatic sky backdrop
	local leftHalf = Instance.new("Frame")
	leftHalf.Name = "LeftRealm"
	leftHalf.Size = UDim2.fromScale(0.52, 1)
	leftHalf.BackgroundColor3 = COLORS.White
	leftHalf.BorderSizePixel = 0
	leftHalf.ZIndex = 1
	leftHalf.Parent = body
	SuperheroTheme.gradient(leftHalf, Color3.fromRGB(24, 54, 128), Color3.fromRGB(10, 18, 52), 115)

	local rightHalf = Instance.new("Frame")
	rightHalf.Name = "RightRealm"
	rightHalf.Position = UDim2.fromScale(0.48, 0)
	rightHalf.Size = UDim2.fromScale(0.52, 1)
	rightHalf.BackgroundColor3 = COLORS.White
	rightHalf.BorderSizePixel = 0
	rightHalf.ZIndex = 1
	rightHalf.Parent = body
	SuperheroTheme.gradient(rightHalf, Color3.fromRGB(16, 98, 66), Color3.fromRGB(8, 28, 24), 65)

	-- Subtle cosmic texture blend over the split backdrop
	local riftOverlay = Instance.new("ImageLabel")
	riftOverlay.Name = "RiftTint"
	riftOverlay.BackgroundTransparency = 1
	riftOverlay.Image = UiIcons.SummonBannerBg
	riftOverlay.ImageTransparency = 0.72
	riftOverlay.ResampleMode = Enum.ResamplerMode.Pixelated
	riftOverlay.ScaleType = Enum.ScaleType.Crop
	riftOverlay.Size = UDim2.fromScale(1, 1)
	riftOverlay.ZIndex = 2
	riftOverlay.Parent = body

	-- Ground dais strip under the two rivals
	local ground = Instance.new("Frame")
	ground.Name = "Ground"
	ground.Position = UDim2.fromScale(0, 0.72)
	ground.Size = UDim2.fromScale(1, 0.28)
	ground.BackgroundColor3 = COLORS.White
	ground.BorderSizePixel = 0
	ground.ZIndex = 3
	ground.Parent = body
	SuperheroTheme.gradient(ground, Color3.fromRGB(24, 18, 38), Color3.fromRGB(10, 10, 20), 90)

	local horizonLine = Instance.new("Frame")
	horizonLine.Name = "Horizon"
	horizonLine.Position = UDim2.fromScale(0, 0.72)
	horizonLine.Size = UDim2.new(1, 0, 0, 2)
	horizonLine.BackgroundColor3 = COLORS.Gold
	horizonLine.BackgroundTransparency = 0.35
	horizonLine.BorderSizePixel = 0
	horizonLine.ZIndex = 4
	horizonLine.Parent = body

	-- Pulsing cosmic galaxy auras behind each rival
	local leftAura = Instance.new("ImageLabel")
	leftAura.Name = "LeftAura"
	leftAura.AnchorPoint = Vector2.new(0.5, 0.5)
	leftAura.Position = UDim2.fromScale(0.27, 0.50)
	leftAura.Size = UDim2.fromScale(0.42, 0.86)
	leftAura.BackgroundTransparency = 1
	leftAura.Image = UiIcons.SummonGalaxy
	leftAura.ImageColor3 = Color3.fromRGB(78, 188, 255)
	leftAura.ImageTransparency = 0.18
	leftAura.ResampleMode = Enum.ResamplerMode.Pixelated
	leftAura.ScaleType = Enum.ScaleType.Fit
	leftAura.ZIndex = 3
	leftAura.Parent = body

	local rightAura = Instance.new("ImageLabel")
	rightAura.Name = "RightAura"
	rightAura.AnchorPoint = Vector2.new(0.5, 0.5)
	rightAura.Position = UDim2.fromScale(0.73, 0.50)
	rightAura.Size = UDim2.fromScale(0.42, 0.86)
	rightAura.BackgroundTransparency = 1
	rightAura.Image = UiIcons.SummonGalaxy
	rightAura.ImageColor3 = Color3.fromRGB(64, 232, 134)
	rightAura.ImageTransparency = 0.18
	rightAura.ResampleMode = Enum.ResamplerMode.Pixelated
	rightAura.ScaleType = Enum.ScaleType.Fit
	rightAura.ZIndex = 3
	rightAura.Parent = body

	-- Hero signature ultimate VFX accents (Thunder Hero lightning bolts + Hellene shadow blades)
	local lightningFx: { ImageLabel } = {}
	local thunderArt = SpriteSheets.heroes.ThunderHero
	if thunderArt and thunderArt.ultimateEffects then
		local boltImg = (thunderArt.ultimateEffects.skyBolt or thunderArt.ultimateEffects.bolt)
		local boltImg2 = (thunderArt.ultimateEffects.bolt2 or thunderArt.ultimateEffects.bolt)
		local specs = {
			{ img = boltImg, pos = UDim2.fromScale(0.14, 0.42), size = UDim2.fromScale(0.16, 0.62), rot = -12 },
			{ img = boltImg2, pos = UDim2.fromScale(0.39, 0.44), size = UDim2.fromScale(0.14, 0.54), rot = 14 },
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
				fx.ImageTransparency = 0.25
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
			fan.Position = UDim2.fromScale(0.84, 0.48)
			fan.Size = UDim2.fromScale(0.24, 0.60)
			fan.Rotation = 12
			fan.BackgroundTransparency = 1
			fan.Image = fanImg.image
			fan.ImageTransparency = 0.26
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
			glint.Position = UDim2.fromScale(0.62, 0.36)
			glint.Size = UDim2.fromScale(0.09, 0.24)
			glint.BackgroundTransparency = 1
			glint.Image = glintImg.image
			glint.ImageTransparency = 0.20
			glint.ResampleMode = Enum.ResamplerMode.Pixelated
			glint.ScaleType = Enum.ScaleType.Fit
			glint.ZIndex = 4
			glint.Parent = body
			table.insert(bladeFx, glint)
		end
	end

	-- Central clash energy seam + bold "50 / 50" emblem between the two heroes
	local clashBeam = Instance.new("Frame")
	clashBeam.Name = "ClashBeam"
	clashBeam.AnchorPoint = Vector2.new(0.5, 0.5)
	clashBeam.Position = UDim2.fromScale(0.50, 0.44)
	clashBeam.Size = UDim2.new(0, 4, 0.72, 0)
	clashBeam.Rotation = 8
	clashBeam.BackgroundColor3 = COLORS.GoldLight
	clashBeam.BackgroundTransparency = 0.22
	clashBeam.BorderSizePixel = 0
	clashBeam.ZIndex = 5
	clashBeam.Parent = body

	local clashBadge = Instance.new("Frame")
	clashBadge.Name = "ClashBadge"
	clashBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	clashBadge.Position = UDim2.fromScale(0.50, 0.47)
	clashBadge.Size = UDim2.fromScale(0.135, 0.175)
	clashBadge.Rotation = -5
	clashBadge.BackgroundColor3 = COLORS.White
	clashBadge.BorderSizePixel = 0
	clashBadge.ZIndex = 8
	clashBadge.Parent = body
	SuperheroTheme.corner(clashBadge, 4)
	SuperheroTheme.triGradient(clashBadge, COLORS.GoldLight, COLORS.Amber, COLORS.Crimson)
	SuperheroTheme.stroke(clashBadge, COLORS.Ink, 2.2)

	SuperheroTheme.text(
		"Split",
		"50 / 50",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.54),
		clashBadge,
		{ strokeThickness = 2.0, zIndex = 9 }
	)
	SuperheroTheme.text(
		"Sub",
		"MYTHIC",
		COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.58),
		UDim2.fromScale(0.84, 0.34),
		clashBadge,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	-- Dual-realm rising pixel embers
	local embers = spawnEmbers(body, 8, 0.04, 0.46, 0.10, 0.78, {
		Color3.fromRGB(118, 224, 255),
		COLORS.GoldLight,
		COLORS.White,
	}, 5)
	for _, e in
		spawnEmbers(body, 8, 0.54, 0.96, 0.10, 0.78, {
			Color3.fromRGB(92, 255, 160),
			Color3.fromRGB(186, 112, 255),
			COLORS.White,
		}, 5)
	do
		table.insert(embers, e)
	end

	-- Animated rival sprites facing off (cleanly framed below title/timer cards, feet on dais)
	local leftHero = makeAnimatedSprite(
		"LeftHero",
		body,
		UDim2.fromScale(0.28, 0.525),
		UDim2.fromScale(0.26, 0.50),
		6,
		false,
		0.011,
		2.8,
		0
	)
	local rightHero = makeAnimatedSprite(
		"RightHero",
		body,
		UDim2.fromScale(0.71, 0.535),
		UDim2.fromScale(0.26, 0.48),
		6,
		true,
		0.011,
		2.8,
		math.pi * 0.85
	)

	local eventHeroes = SummonConfig.EVENT_BANNER.heroes
	setSpriteHero(leftHero, eventHeroes[1])
	setSpriteHero(rightHero, eventHeroes[2])

	-- Hero nameplates tucked neatly beneath each hero
	local function makeHeroTag(name: string, heroId: string?, pos: UDim2, accent: Color3): TextLabel
		local pill = Instance.new("Frame")
		pill.Name = name
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.Position = pos
		pill.Size = UDim2.fromScale(0.24, 0.105)
		pill.BackgroundColor3 = COLORS.Ink
		pill.BackgroundTransparency = 0.22
		pill.BorderSizePixel = 0
		pill.ZIndex = 8
		pill.Parent = body
		SuperheroTheme.corner(pill, 3)
		SuperheroTheme.stroke(pill, accent, 1.6)

		local def = if heroId then HeroDefinitions[heroId] else nil
		local title = if def then string.upper(def.name) else "MYTHIC"
		return SuperheroTheme.text(
			"Name",
			title,
			accent:Lerp(COLORS.White, 0.35),
			UDim2.fromScale(0.06, 0.10),
			UDim2.fromScale(0.88, 0.80),
			pill,
			{ strokeThickness = 1.6, zIndex = 9 }
		)
	end

	local leftName = makeHeroTag("LeftTag", eventHeroes[1], UDim2.fromScale(0.26, 0.765), Color3.fromRGB(96, 206, 255))
	local rightName =
		makeHeroTag("RightTag", eventHeroes[2], UDim2.fromScale(0.74, 0.765), Color3.fromRGB(92, 238, 152))

	-- Top-left event title badge + title
	local eventBadge = Instance.new("Frame")
	eventBadge.Name = "EventBadge"
	eventBadge.Position = UDim2.fromScale(0.022, 0.045)
	eventBadge.Size = UDim2.fromScale(0.185, 0.095)
	eventBadge.BackgroundColor3 = COLORS.White
	eventBadge.BorderSizePixel = 0
	eventBadge.ZIndex = 9
	eventBadge.Parent = body
	SuperheroTheme.corner(eventBadge, 3)
	SuperheroTheme.gradient(eventBadge, COLORS.CrimsonLight, COLORS.CrimsonDeep, 90)
	SuperheroTheme.stroke(eventBadge, COLORS.Ink, 1.6)

	SuperheroTheme.text(
		"Label",
		"LIMITED EVENT",
		COLORS.White,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		eventBadge,
		{ strokeThickness = 1.4, zIndex = 10 }
	)

	SuperheroTheme.text(
		"EventTitle",
		SummonConfig.EVENT_BANNER.title,
		COLORS.GoldLight,
		UDim2.fromScale(0.022, 0.145),
		UDim2.fromScale(0.42, 0.125),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.4, zIndex = 9 }
	)

	-- Top-right countdown timer card + live Mythic odds readout
	local timerCard = Instance.new("Frame")
	timerCard.Name = "EventTimerCard"
	timerCard.AnchorPoint = Vector2.new(1, 0)
	timerCard.Position = UDim2.fromScale(0.978, 0.045)
	timerCard.Size = UDim2.fromScale(0.245, 0.195)
	timerCard.BackgroundColor3 = Color3.fromRGB(28, 14, 42)
	timerCard.BackgroundTransparency = 0.12
	timerCard.BorderSizePixel = 0
	timerCard.ZIndex = 9
	timerCard.Parent = body
	SuperheroTheme.corner(timerCard, 4)
	SuperheroTheme.stroke(timerCard, COLORS.Gold, 1.8)

	SuperheroTheme.text(
		"Heading",
		"ENDS IN",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.34),
		timerCard,
		{ strokeThickness = 1.4, zIndex = 10 }
	)

	local timerLabel = SuperheroTheme.text(
		"Clock",
		"14D 00H 00M",
		COLORS.White,
		UDim2.fromScale(0.06, 0.42),
		UDim2.fromScale(0.88, 0.50),
		timerCard,
		{ strokeThickness = 1.8, zIndex = 10 }
	)

	local tierRateLabel = SuperheroTheme.text(
		"TierRate",
		"MYTHIC 0.02%",
		COLORS.CyanLight,
		UDim2.fromScale(0.733, 0.252),
		UDim2.fromScale(0.245, 0.072),
		body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 9 }
	)

	-- Bottom dark rule bar (like the reference event banner's description strip)
	local infoStrip = Instance.new("Frame")
	infoStrip.Name = "InfoStrip"
	infoStrip.Position = UDim2.fromScale(0.02, 0.845)
	infoStrip.Size = UDim2.fromScale(0.96, 0.125)
	infoStrip.BackgroundColor3 = COLORS.Ink
	infoStrip.BackgroundTransparency = 0.22
	infoStrip.BorderSizePixel = 0
	infoStrip.ZIndex = 9
	infoStrip.Parent = body
	SuperheroTheme.corner(infoStrip, 3)
	SuperheroTheme.stroke(infoStrip, COLORS.GoldDeep, 1.4)

	SuperheroTheme.text(
		"Desc",
		"MYTHIC PULLS ARE 50/50 BETWEEN THUNDER HERO & HELLENE — EXCLUSIVE TO THIS BANNER FOR 2 WEEKS!",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.14),
		UDim2.fromScale(0.96, 0.72),
		infoStrip,
		{ strokeThickness = 1.3, zIndex = 10 }
	)

	-- Overlay shown automatically once the 2-week event ends
	local endedOverlay = Instance.new("Frame")
	endedOverlay.Name = "EndedOverlay"
	endedOverlay.Size = UDim2.fromScale(1, 1)
	endedOverlay.BackgroundColor3 = COLORS.Ink
	endedOverlay.BackgroundTransparency = 0.28
	endedOverlay.BorderSizePixel = 0
	endedOverlay.Visible = false
	endedOverlay.ZIndex = 14
	endedOverlay.Parent = body

	SuperheroTheme.text(
		"EndedTitle",
		"EVENT ENDED",
		COLORS.GoldLight,
		UDim2.fromScale(0.10, 0.34),
		UDim2.fromScale(0.80, 0.18),
		endedOverlay,
		{ strokeThickness = 2.6, zIndex = 15 }
	)
	SuperheroTheme.text(
		"EndedSub",
		"THUNDER HERO & HELLENE HAVE JOINED THE STANDARD & FEATURED BANNERS!",
		COLORS.OffWhite,
		UDim2.fromScale(0.10, 0.54),
		UDim2.fromScale(0.80, 0.12),
		endedOverlay,
		{ strokeThickness = 1.6, zIndex = 15 }
	)

	return {
		root = panel.root,
		timerLabel = timerLabel,
		endedOverlay = endedOverlay,
		leftHero = leftHero,
		rightHero = rightHero,
		leftName = leftName,
		rightName = rightName,
		leftAura = leftAura,
		rightAura = rightAura,
		clashBeam = clashBeam,
		clashBadge = clashBadge,
		lightningFx = lightningFx,
		bladeFx = bladeFx,
		embers = embers,
		tierRateLabel = tierRateLabel,
		active = true,
	}
end

-- ============================================================================
-- 2. FEATURED MYTHIC BANNER (20-min rotating hero, Image 1 inspired)
-- ============================================================================
local function buildFeaturedShowcase(parent: Frame): FeaturedShowcase
	local panel = SuperheroTheme.panel({
		name = "FeaturedShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(48, 26, 18),
		bodyBottom = Color3.fromRGB(22, 12, 24),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	-- Hero-colored dynamic gradient backdrop (re-tinted whenever the featured hero changes!)
	local bgLayer = Instance.new("Frame")
	bgLayer.Name = "DynamicBg"
	bgLayer.Size = UDim2.fromScale(1, 1)
	bgLayer.BackgroundColor3 = COLORS.White
	bgLayer.BorderSizePixel = 0
	bgLayer.ZIndex = 1
	bgLayer.Parent = body
	local bgGradient = SuperheroTheme.gradient(bgLayer, Color3.fromRGB(168, 86, 20), Color3.fromRGB(22, 14, 42), 25)

	local riftTint = Instance.new("ImageLabel")
	riftTint.Name = "RiftTint"
	riftTint.BackgroundTransparency = 1
	riftTint.Image = UiIcons.SummonBannerBg
	riftTint.ImageTransparency = 0.66
	riftTint.ResampleMode = Enum.ResamplerMode.Pixelated
	riftTint.ScaleType = Enum.ScaleType.Crop
	riftTint.Size = UDim2.fromScale(1, 1)
	riftTint.ZIndex = 2
	riftTint.Parent = body

	-- Ground dais strip across bottom of showcase (matching Image 1's warm horizon floor)
	local pedestal = Instance.new("Frame")
	pedestal.Name = "Pedestal"
	pedestal.Position = UDim2.fromScale(0, 0.77)
	pedestal.Size = UDim2.fromScale(1, 0.23)
	pedestal.BackgroundColor3 = Color3.fromRGB(58, 28, 16)
	pedestal.BackgroundTransparency = 0.14
	pedestal.BorderSizePixel = 0
	pedestal.ZIndex = 3
	pedestal.Parent = body

	local pedestalEdge = Instance.new("Frame")
	pedestalEdge.Name = "Edge"
	pedestalEdge.Size = UDim2.new(1, 0, 0, 2)
	pedestalEdge.BackgroundColor3 = COLORS.GoldLight
	pedestalEdge.BackgroundTransparency = 0.40
	pedestalEdge.BorderSizePixel = 0
	pedestalEdge.ZIndex = 4
	pedestalEdge.Parent = pedestal

	-- Radiant sun/energy orb + galaxy + rotating shockwave ring behind the featured hero (right side)
	local glowOrb = Instance.new("Frame")
	glowOrb.Name = "GlowOrb"
	glowOrb.AnchorPoint = Vector2.new(0.5, 0.5)
	glowOrb.Position = UDim2.fromScale(0.68, 0.48)
	glowOrb.Size = UDim2.fromScale(0.56, 0.56)
	glowOrb.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glowOrb.BackgroundColor3 = COLORS.GoldLight
	glowOrb.BackgroundTransparency = 0.62
	glowOrb.BorderSizePixel = 0
	glowOrb.ZIndex = 3
	glowOrb.Parent = body
	local orbCorner = Instance.new("UICorner")
	orbCorner.CornerRadius = UDim.new(0.5, 0)
	orbCorner.Parent = glowOrb

	local galaxyHalo = Instance.new("ImageLabel")
	galaxyHalo.Name = "GalaxyHalo"
	galaxyHalo.AnchorPoint = Vector2.new(0.5, 0.5)
	galaxyHalo.Position = UDim2.fromScale(0.68, 0.52)
	galaxyHalo.Size = UDim2.fromScale(0.52, 0.96)
	galaxyHalo.BackgroundTransparency = 1
	galaxyHalo.Image = UiIcons.SummonGalaxy
	galaxyHalo.ImageColor3 = COLORS.GoldLight
	galaxyHalo.ImageTransparency = 0.14
	galaxyHalo.ResampleMode = Enum.ResamplerMode.Pixelated
	galaxyHalo.ScaleType = Enum.ScaleType.Fit
	galaxyHalo.ZIndex = 4
	galaxyHalo.Parent = body

	local shockwaveRing = Instance.new("ImageLabel")
	shockwaveRing.Name = "ShockwaveRing"
	shockwaveRing.AnchorPoint = Vector2.new(0.5, 0.5)
	shockwaveRing.Position = UDim2.fromScale(0.68, 0.52)
	shockwaveRing.Size = UDim2.fromScale(0.76, 0.76)
	shockwaveRing.SizeConstraint = Enum.SizeConstraint.RelativeYY
	shockwaveRing.BackgroundTransparency = 1
	shockwaveRing.Image = UiIcons.ShockwaveRing
	shockwaveRing.ImageColor3 = COLORS.Gold
	shockwaveRing.ImageTransparency = 0.30
	shockwaveRing.ResampleMode = Enum.ResamplerMode.Pixelated
	shockwaveRing.ScaleType = Enum.ScaleType.Fit
	shockwaveRing.ZIndex = 4
	shockwaveRing.Parent = body

	-- Rising radiant embers around the stage
	local embers = spawnEmbers(body, 14, 0.44, 0.92, 0.08, 0.84, {
		COLORS.GoldLight,
		COLORS.White,
		COLORS.AmberLight,
	}, 5)

	-- Featured animated Mythic hero (cleanly below NEXT UP / timer cards, standing on pedestal)
	local heroSprite = makeAnimatedSprite(
		"FeaturedHero",
		body,
		UDim2.fromScale(0.68, 0.565),
		UDim2.fromScale(0.35, 0.62),
		7,
		false,
		0.014,
		2.5,
		0
	)
	local heroScale = Instance.new("UIScale")
	heroScale.Parent = heroSprite.image

	-- Flash overlay played cleanly on 20-min hero rotation
	local flashOverlay = Instance.new("Frame")
	flashOverlay.Name = "RotationFlash"
	flashOverlay.Size = UDim2.fromScale(1, 1)
	flashOverlay.BackgroundColor3 = COLORS.White
	flashOverlay.BackgroundTransparency = 1
	flashOverlay.BorderSizePixel = 0
	flashOverlay.ZIndex = 13
	flashOverlay.Parent = body

	-- LEFT COLUMN (matching Image 1's clean information hierarchy!)
	SuperheroTheme.text(
		"FeaturedHeader",
		"FEATURED MYTHIC",
		COLORS.GoldLight,
		UDim2.fromScale(0.025, 0.045),
		UDim2.fromScale(0.42, 0.115),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.4, zIndex = 9 }
	)

	local tagline = SuperheroTheme.text(
		"Tagline",
		"* ULTIMATE *",
		COLORS.AmberLight,
		UDim2.fromScale(0.025, 0.162),
		UDim2.fromScale(0.40, 0.072),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)

	local heroName = SuperheroTheme.text(
		"HeroName",
		"MYTHIC HERO",
		COLORS.White,
		UDim2.fromScale(0.025, 0.245),
		UDim2.fromScale(0.44, 0.135),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.6, zIndex = 9 }
	)

	-- Pixel stars + MYTHIC + Role + Origin strip
	local badgeRow = Instance.new("Frame")
	badgeRow.Name = "Badges"
	badgeRow.Position = UDim2.fromScale(0.025, 0.395)
	badgeRow.Size = UDim2.fromScale(0.45, 0.105)
	badgeRow.BackgroundTransparency = 1
	badgeRow.ZIndex = 9
	badgeRow.Parent = body

	local starsBox = Instance.new("Frame")
	starsBox.Name = "Stars"
	starsBox.Position = UDim2.fromScale(0, 0.10)
	starsBox.Size = UDim2.fromScale(0.30, 0.80)
	starsBox.BackgroundTransparency = 1
	starsBox.ZIndex = 9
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
		star.ZIndex = 10
		table.insert(stars, star)
	end
	MenuKit.showStars(stars, "Mythic", STAR_WIDTH)

	SuperheroTheme.text(
		"RarityTag",
		"MYTHIC",
		COLORS.Rarity.Mythic,
		UDim2.fromScale(0.31, 0.10),
		UDim2.fromScale(0.17, 0.80),
		badgeRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 10 }
	)

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Fighter,
		UDim2.fromScale(0.49, 0.5),
		UDim2.fromScale(0.075, 0.82),
		badgeRow,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 10

	local roleLabel = SuperheroTheme.text(
		"RoleLabel",
		"FIGHTER",
		COLORS.OffWhite,
		UDim2.fromScale(0.57, 0.14),
		UDim2.fromScale(0.16, 0.72),
		badgeRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 10 }
	)

	local originIcon = SuperheroTheme.icon(
		"OriginIcon",
		UiIcons.Origins.Cosmic,
		UDim2.fromScale(0.74, 0.5),
		UDim2.fromScale(0.075, 0.82),
		badgeRow,
		true
	)
	originIcon.AnchorPoint = Vector2.new(0, 0.5)
	originIcon.ZIndex = 10

	local originLabel = SuperheroTheme.text(
		"OriginLabel",
		"COSMIC",
		COLORS.CyanLight,
		UDim2.fromScale(0.82, 0.14),
		UDim2.fromScale(0.18, 0.72),
		badgeRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 10 }
	)

	-- Rotation & 50/50 rule description
	local ruleCopy = SuperheroTheme.text(
		"RuleCopy",
		"EVERY 20 MINUTES A NEW MYTHIC IS FEATURED — NEVER THE SAME ONE TWICE IN A ROW.\n50/50 CHANCE TO GET THE FEATURED MYTHIC WHEN YOU HIT MYTHIC!",
		COLORS.OffWhite,
		UDim2.fromScale(0.025, 0.525),
		UDim2.fromScale(0.45, 0.215),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	ruleCopy.TextWrapped = true
	ruleCopy.TextYAlignment = Enum.TextYAlignment.Top
	local ruleLimit = Instance.new("UITextSizeConstraint")
	ruleLimit.MaxTextSize = 15
	ruleLimit.Parent = ruleCopy

	-- Bottom-left 50/50 rate pill
	local ratePill = Instance.new("Frame")
	ratePill.Name = "FeaturedRatePill"
	ratePill.Position = UDim2.fromScale(0.025, 0.81)
	ratePill.Size = UDim2.fromScale(0.43, 0.135)
	ratePill.BackgroundColor3 = COLORS.Ink
	ratePill.BackgroundTransparency = 0.22
	ratePill.BorderSizePixel = 0
	ratePill.ZIndex = 9
	ratePill.Parent = body
	SuperheroTheme.corner(ratePill, 3)
	SuperheroTheme.stroke(ratePill, COLORS.Gold, 1.6)

	local tierRateLabel = SuperheroTheme.text(
		"Rate",
		"50% ON MYTHIC • MYTHIC 0.02%",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.14),
		UDim2.fromScale(0.92, 0.72),
		ratePill,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 10 }
	)

	-- TOP-CENTER/RIGHT: "NEXT UP" preview card (matching Image 1!)
	local nextCard = Instance.new("Frame")
	nextCard.Name = "NextUpCard"
	nextCard.Position = UDim2.fromScale(0.495, 0.045)
	nextCard.Size = UDim2.fromScale(0.255, 0.195)
	nextCard.BackgroundColor3 = Color3.fromRGB(30, 16, 46)
	nextCard.BackgroundTransparency = 0.10
	nextCard.BorderSizePixel = 0
	nextCard.ZIndex = 9
	nextCard.Parent = body
	SuperheroTheme.corner(nextCard, 4)
	SuperheroTheme.stroke(nextCard, COLORS.PurpleLight, 1.6)

	local nextPortraitBox = Instance.new("Frame")
	nextPortraitBox.Name = "PortraitBox"
	nextPortraitBox.Position = UDim2.fromScale(0.04, 0.12)
	nextPortraitBox.Size = UDim2.fromScale(0.25, 0.76)
	nextPortraitBox.BackgroundColor3 = COLORS.Inset
	nextPortraitBox.BorderSizePixel = 0
	nextPortraitBox.ZIndex = 10
	nextPortraitBox.Parent = nextCard
	SuperheroTheme.corner(nextPortraitBox, 3)
	SuperheroTheme.stroke(nextPortraitBox, COLORS.Gold, 1.2)

	local nextPortrait =
		MenuKit.portrait("NextIcon", UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.88, 0.88), nextPortraitBox, false)
	nextPortrait.ZIndex = 11

	SuperheroTheme.text(
		"NextTitle",
		"NEXT UP",
		COLORS.PurpleLight,
		UDim2.fromScale(0.33, 0.10),
		UDim2.fromScale(0.63, 0.34),
		nextCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 10 }
	)

	local nextName = SuperheroTheme.text(
		"NextName",
		"...",
		COLORS.White,
		UDim2.fromScale(0.33, 0.44),
		UDim2.fromScale(0.63, 0.46),
		nextCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 10 }
	)

	-- TOP-RIGHT: "NEW PICK IN 19:39" live countdown card (matching Image 1!)
	local timerCard = Instance.new("Frame")
	timerCard.Name = "RotationTimerCard"
	timerCard.AnchorPoint = Vector2.new(1, 0)
	timerCard.Position = UDim2.fromScale(0.978, 0.045)
	timerCard.Size = UDim2.fromScale(0.215, 0.195)
	timerCard.BackgroundColor3 = Color3.fromRGB(30, 16, 46)
	timerCard.BackgroundTransparency = 0.10
	timerCard.BorderSizePixel = 0
	timerCard.ZIndex = 9
	timerCard.Parent = body
	SuperheroTheme.corner(timerCard, 4)
	SuperheroTheme.stroke(timerCard, COLORS.Gold, 1.8)

	SuperheroTheme.text(
		"Heading",
		"NEW PICK IN",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.34),
		timerCard,
		{ strokeThickness = 1.4, zIndex = 10 }
	)

	local timerLabel = SuperheroTheme.text(
		"Clock",
		"20:00",
		COLORS.White,
		UDim2.fromScale(0.06, 0.42),
		UDim2.fromScale(0.88, 0.50),
		timerCard,
		{ strokeThickness = 1.8, zIndex = 10 }
	)

	-- Subtle "50/50 MYTHIC" pill on the far right (keeps the right side balanced)
	local fiftyBadge = Instance.new("Frame")
	fiftyBadge.Name = "FiftyBadge"
	fiftyBadge.AnchorPoint = Vector2.new(1, 0)
	fiftyBadge.Position = UDim2.fromScale(0.978, 0.268)
	fiftyBadge.Size = UDim2.fromScale(0.215, 0.11)
	fiftyBadge.BackgroundColor3 = COLORS.White
	fiftyBadge.BorderSizePixel = 0
	fiftyBadge.ZIndex = 9
	fiftyBadge.Parent = body
	SuperheroTheme.corner(fiftyBadge, 3)
	SuperheroTheme.gradient(fiftyBadge, COLORS.GoldLight, COLORS.AmberDeep, 90)
	SuperheroTheme.stroke(fiftyBadge, COLORS.Ink, 1.6)

	SuperheroTheme.text(
		"Label",
		"50/50 RATE UP!",
		COLORS.White,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		fiftyBadge,
		{ strokeThickness = 1.5, zIndex = 10 }
	)

	return {
		root = panel.root,
		bgGradient = bgGradient,
		pedestal = pedestal,
		galaxyHalo = galaxyHalo,
		shockwaveRing = shockwaveRing,
		glowOrb = glowOrb,
		heroSprite = heroSprite,
		heroScale = heroScale,
		flashOverlay = flashOverlay,
		tagline = tagline,
		heroName = heroName,
		stars = stars,
		roleIcon = roleIcon,
		roleLabel = roleLabel,
		originIcon = originIcon,
		originLabel = originLabel,
		nextPortrait = nextPortrait,
		nextName = nextName,
		timerLabel = timerLabel,
		tierRateLabel = tierRateLabel,
		embers = embers,
		shownHeroId = nil,
		shownNextId = nil,
		lastSlot = -1,
	}
end

-- ============================================================================
-- 3. STANDARD BANNER ("COSMIC RECRUIT" — upgraded dynamic!)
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

local function buildStandardShowcase(parent: Frame): StandardShowcase
	local panel = SuperheroTheme.panel({
		name = "StandardShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(20, 18, 52),
		bodyBottom = Color3.fromRGB(10, 12, 30),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	local bg = Instance.new("ImageLabel")
	bg.Name = "RiftBg"
	bg.BackgroundTransparency = 1
	bg.Image = UiIcons.SummonBannerBg
	bg.ResampleMode = Enum.ResamplerMode.Pixelated
	bg.ScaleType = Enum.ScaleType.Crop
	bg.Size = UDim2.fromScale(1, 1)
	bg.ZIndex = 2
	bg.Parent = body

	-- Swirling galaxy nebula + rotating shockwave spotlight behind the trio
	local galaxy = Instance.new("ImageLabel")
	galaxy.Name = "CosmicNebula"
	galaxy.AnchorPoint = Vector2.new(0.5, 0.5)
	galaxy.Position = UDim2.fromScale(0.70, 0.50)
	galaxy.Size = UDim2.fromScale(0.58, 0.96)
	galaxy.BackgroundTransparency = 1
	galaxy.Image = UiIcons.SummonGalaxy
	galaxy.ImageColor3 = Color3.fromRGB(168, 126, 255)
	galaxy.ImageTransparency = 0.24
	galaxy.ResampleMode = Enum.ResamplerMode.Pixelated
	galaxy.ScaleType = Enum.ScaleType.Fit
	galaxy.ZIndex = 3
	galaxy.Parent = body

	local ring = Instance.new("ImageLabel")
	ring.Name = "CosmicRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.70, 0.52)
	ring.Size = UDim2.fromScale(0.72, 0.72)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.BackgroundTransparency = 1
	ring.Image = UiIcons.ShockwaveRing
	ring.ImageColor3 = COLORS.CyanLight
	ring.ImageTransparency = 0.42
	ring.ResampleMode = Enum.ResamplerMode.Pixelated
	ring.ScaleType = Enum.ScaleType.Fit
	ring.ZIndex = 3
	ring.Parent = body

	local embers = spawnEmbers(body, 12, 0.42, 0.96, 0.08, 0.88, {
		COLORS.CyanLight,
		COLORS.GoldLight,
		COLORS.PurpleLight,
	}, 4)

	-- Animated V-formation trio of top eligible heroes
	local poses = {
		{ pos = UDim2.fromScale(0.70, 0.52), size = UDim2.fromScale(0.28, 0.82), z = 6, phase = 0 },
		{ pos = UDim2.fromScale(0.515, 0.55), size = UDim2.fromScale(0.22, 0.68), z = 5, phase = 1.4 },
		{ pos = UDim2.fromScale(0.885, 0.55), size = UDim2.fromScale(0.22, 0.68), z = 5, phase = 2.8 },
	}
	local trio: { AnimatedSprite } = {}
	for idx, pose in poses do
		table.insert(
			trio,
			makeAnimatedSprite(`Hero{idx}`, body, pose.pos, pose.size, pose.z, false, 0.012, 2.3, pose.phase)
		)
	end

	local featTag = Instance.new("Frame")
	featTag.Name = "FeaturedTag"
	featTag.AnchorPoint = Vector2.new(1, 0)
	featTag.Position = UDim2.fromScale(0.98, 0.045)
	featTag.Size = UDim2.fromScale(0.24, 0.095)
	featTag.BackgroundColor3 = COLORS.Ink
	featTag.BackgroundTransparency = 0.30
	featTag.BorderSizePixel = 0
	featTag.ZIndex = 8
	featTag.Parent = body
	SuperheroTheme.corner(featTag, 3)
	SuperheroTheme.stroke(featTag, COLORS.Gold, 1.4)

	SuperheroTheme.text(
		"Text",
		"TOP HEROES",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		featTag,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	-- Left info column: Tag + Title + Subtitle + Live Drop-Rate chips (updated per tier!)
	local tag = Instance.new("Frame")
	tag.Name = "VaultTag"
	tag.Position = UDim2.fromScale(0.025, 0.055)
	tag.Size = UDim2.fromScale(0.21, 0.105)
	tag.BackgroundColor3 = COLORS.White
	tag.BorderSizePixel = 0
	tag.ZIndex = 7
	tag.Parent = body
	SuperheroTheme.corner(tag, 3)
	SuperheroTheme.gradient(tag, COLORS.CobaltLight, COLORS.CobaltDeep, 90)
	SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)

	SuperheroTheme.text(
		"Label",
		"STANDARD VAULT",
		COLORS.White,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		tag,
		{ strokeThickness = 1.4, zIndex = 8 }
	)

	SuperheroTheme.text(
		"Title",
		"COSMIC RECRUIT",
		COLORS.GoldLight,
		UDim2.fromScale(0.025, 0.175),
		UDim2.fromScale(0.39, 0.145),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.4, zIndex = 7 }
	)

	SuperheroTheme.text(
		"Subtitle",
		"EQUAL ODDS PER RARITY",
		COLORS.OffWhite,
		UDim2.fromScale(0.025, 0.325),
		UDim2.fromScale(0.36, 0.078),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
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
			chip.Position = UDim2.fromScale(0.025, CHIP_TOP + rowIdx * chipStep)
			chip.Size = UDim2.fromScale(0.34, chipStep * CHIP_FILL)
			chip.BackgroundColor3 = if rarity == "Secret" or rarity == "Divine" then COLORS.White else COLORS.Inset
			chip.BackgroundTransparency = if rarity == "Secret" or rarity == "Divine" then 0.04 else 0.22
			chip.BorderSizePixel = 0
			chip.ZIndex = 7
			chip.Parent = body
			SuperheroTheme.corner(chip, 3)
			SuperheroTheme.stroke(chip, chipStroke, if rarity == "Secret" or rarity == "Divine" then 1.8 else 1.4)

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
			bar.ZIndex = 8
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
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
			)

			rateLabels[rarity] = SuperheroTheme.text(
				"Rate",
				MenuKit.percent(odds[rarity]),
				COLORS.White,
				UDim2.fromScale(0.60, 0.12),
				UDim2.fromScale(0.36, 0.76),
				chip,
				{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
			)
			rowIdx += 1
		end
	end

	return {
		root = panel.root,
		galaxy = galaxy,
		ring = ring,
		trio = trio,
		embers = embers,
		rateLabels = rateLabels,
		trioKey = "",
	}
end

-- Applies a featured hero's color palette, text, badges, and sprite to the Featured showcase.
local function syncFeaturedHero(showcase: FeaturedShowcase, now: number, animateSwap: boolean)
	local state = SummonOdds.featuredState(now)
	local currentId = state.current
	local nextId = state.nextUp
	local rotated = showcase.lastSlot ~= -1 and showcase.lastSlot ~= state.slot
	showcase.lastSlot = state.slot

	if currentId ~= showcase.shownHeroId then
		showcase.shownHeroId = currentId
		setSpriteHero(showcase.heroSprite, currentId)
		local def = if currentId then HeroDefinitions[currentId] else nil
		if def then
			local heroColor = def.color or COLORS.Gold
			local bright = heroColor:Lerp(COLORS.GoldLight, 0.25)
			local dark = heroColor:Lerp(COLORS.Ink, 0.72)
			local deep = heroColor:Lerp(Color3.fromRGB(16, 12, 34), 0.78)
			showcase.bgGradient.Color = ColorSequence.new(bright:Lerp(COLORS.Ink, 0.22), deep)
			showcase.pedestal.BackgroundColor3 = dark
			showcase.galaxyHalo.ImageColor3 = bright
			showcase.shockwaveRing.ImageColor3 = heroColor:Lerp(COLORS.White, 0.25)
			showcase.glowOrb.BackgroundColor3 = heroColor:Lerp(COLORS.White, 0.45)
			for idx, ember in showcase.embers do
				ember.frame.BackgroundColor3 = if idx % 3 == 0
					then COLORS.White
					elseif idx % 2 == 0 then bright
					else COLORS.GoldLight
			end

			showcase.tagline.Text = `* {string.upper(def.ultimate.name)} *`
			showcase.heroName.Text = string.upper(def.name)
			MenuKit.showStars(showcase.stars, def.rarity, STAR_WIDTH)
			showcase.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Fighter
			showcase.roleLabel.Text = string.upper(def.role)
			showcase.originIcon.Image = UiIcons.Origins[def.origin] or UiIcons.Origins.Cosmic
			showcase.originLabel.Text = string.upper(def.origin)
		end

		if animateSwap and rotated then
			showcase.heroScale.Scale = 0.72
			TweenService
				:Create(showcase.heroScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Scale = 1,
				})
				:Play()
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
function SummonBanners.refresh(deck: BannerDeck, pool: string, tier: string, now: number?)
	local t = now or SummonOdds.now()
	deck.activePool = pool
	deck.activeTier = tier

	deck.event.root.Visible = pool == "Event"
	deck.featured.root.Visible = pool == "Featured"
	deck.standard.root.Visible = pool == "Standard"

	-- Event banner state + Mythic rate
	local ev = SummonOdds.eventState(t)
	deck.event.active = ev.active
	deck.event.endedOverlay.Visible = not ev.active
	deck.event.timerLabel.Text = if ev.active then SummonBanners.formatTimer(ev.remaining, false) else "ENDED"
	local evOdds = SummonOdds.rarityOdds(tier, "Event", t)
	local evMythic = evOdds[SummonConfig.PITY_RARITY] or 0
	deck.event.tierRateLabel.Text = `MYTHIC {MenuKit.percent(evMythic)} (50/50)`

	-- Featured banner state + Mythic rate
	syncFeaturedHero(deck.featured, t, false)
	local featOdds = SummonOdds.rarityOdds(tier, "Featured", t)
	local featMythic = featOdds[SummonConfig.PITY_RARITY] or 0
	deck.featured.tierRateLabel.Text = `50% ON MYTHIC • MYTHIC {MenuKit.percent(featMythic)}`

	-- Standard banner trio + live tier odds chips
	local trioIds = standardTrioIds(t)
	local trioKey = table.concat(trioIds, ",")
	if trioKey ~= deck.standard.trioKey then
		deck.standard.trioKey = trioKey
		for idx, sprite in deck.standard.trio do
			setSpriteHero(sprite, trioIds[idx])
		end
	end
	local stdOdds = SummonOdds.rarityOdds(tier, "Standard", t)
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

		ev.leftAura.Rotation = math.sin(elapsed * 0.9) * 10
		ev.rightAura.Rotation = -math.sin(elapsed * 0.9 + 0.6) * 10
		ev.clashBeam.BackgroundTransparency = 0.14 + 0.32 * (0.5 + 0.5 * math.sin(elapsed * 7.5))
		ev.clashBadge.Rotation = -5 + math.sin(elapsed * 2.4) * 2.5

		for idx, fx in ev.lightningFx do
			local flicker = 0.5 + 0.5 * math.sin(elapsed * (6.2 + idx * 2.1) + idx * 1.9)
			fx.ImageTransparency = 0.10 + 0.55 * (1 - flicker)
		end
		for idx, fx in ev.bladeFx do
			fx.Rotation = (if idx == 1 then 12 else 0) + math.sin(elapsed * 2.1 + idx) * 9
			fx.ImageTransparency = 0.14 + 0.30 * (0.5 + 0.5 * math.sin(elapsed * 3.8 + idx))
		end
	elseif pool == "Featured" then
		local feat = deck.featured
		local rotated = syncFeaturedHero(feat, now, true)
		if rotated and deck.onRotationChanged then
			deck.onRotationChanged()
		end

		tickSprite(feat.heroSprite, elapsed)
		tickEmbers(feat.embers, elapsed)

		feat.galaxyHalo.Rotation = math.sin(elapsed * 0.85) * 12
		feat.shockwaveRing.Rotation = (elapsed * 26) % 360
		local pulse = 0.5 + 0.5 * math.sin(elapsed * 3.2)
		feat.glowOrb.BackgroundTransparency = 0.54 + 0.18 * (1 - pulse)
		feat.shockwaveRing.ImageTransparency = 0.24 + 0.18 * (1 - pulse)
	elseif pool == "Standard" then
		local std = deck.standard
		for _, sprite in std.trio do
			tickSprite(sprite, elapsed)
		end
		tickEmbers(std.embers, elapsed)

		std.galaxy.Rotation = math.sin(elapsed * 0.7) * 9
		std.ring.Rotation = (elapsed * 18) % 360
		std.ring.ImageTransparency = 0.34 + 0.16 * (0.5 + 0.5 * math.sin(elapsed * 2.6))
	end
end

function SummonBanners.create(parent: Frame, onRotationChanged: (() -> ())?): BannerDeck
	local deck: BannerDeck = {
		event = buildEventShowcase(parent),
		featured = buildFeaturedShowcase(parent),
		standard = buildStandardShowcase(parent),
		activePool = "Event",
		activeTier = "Standard",
		onRotationChanged = onRotationChanged,
	}
	SummonBanners.refresh(deck, "Event", "Standard")
	return deck
end

return SummonBanners
