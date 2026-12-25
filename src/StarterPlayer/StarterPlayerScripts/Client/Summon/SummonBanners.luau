--!strict
-- The two recruit banners (LIMITED and STANDARD) and their interactive hero previews. SummonScenery
-- composes the backdrops. Each fills the recruit page: its title is top left and its timer top right,
-- its heroes stand in the scene above the recruit buttons, and SummonMenu lays the pity box, the
-- buttons and the LUCK and odds panels over it.
-- LIMITED has one showcase a banner of SummonConfig.EVENT_BANNERS (SHOWCASES). It's built when its
-- banner comes up, so an open menu changes over by itself the second the next one starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local Scenery = require(script.Parent.SummonScenery)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type AnimatedSprite = IdleSprite.AnimatedSprite
type EventBanner = SummonConfig.EventBanner

local COLORS = SuperheroTheme.COLORS

local STAR_WIDTH = 0.15
-- Where the LIMITED heroes stand across the banner, clear of the boxes in the top right corner.
local RIVAL_X = { 0.31, 0.69 }
-- Where the featured hero stands across the banner.
local FEATURED_X = 0.74 + Scenery.FEATURED_SHIFT
-- The skin DR DEMISE's banner shows beside him.
local SKIN_ON_SALE = "EmperorGod"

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
	-- The banner it was built for (SummonConfig.EVENT_BANNERS).
	id: string,
	root: Frame,
	timerLabel: TextLabel,
	endedOverlay: Frame,
	-- Its tappable heroes and cards.
	hits: { TextButton },
	active: boolean,
	animate: (elapsed: number) -> (),
	-- Quotes the chance on the picked gem tier.
	quote: ((tier: string, lucky: boolean, now: number) -> ())?,
}

-- A hero's stars, role and origin in one row.
type Badges = {
	row: Frame,
	stars: { ImageLabel },
	roleIcon: ImageLabel,
	roleLabel: TextLabel,
	originIcon: ImageLabel,
	originLabel: TextLabel,
}

type StandardShowcase = {
	root: Frame,
	scenery: Frame,
	heroSprite: AnimatedSprite,
	flashOverlay: Frame,
	heroName: TextLabel,
	ascends: TextLabel,
	badges: Badges,
	nextPortrait: ImageLabel,
	nextName: TextLabel,
	timerLabel: TextLabel,
	embers: { DriftingEmber },
	shownHeroId: string?,
	shownNextId: string?,
	lastSlot: number,
}

export type BannerDeck = {
	parent: Frame,
	event: EventShowcase,
	standard: StandardShowcase,
	activePool: string,
	-- STANDARD's tappable heroes and cards: off while a panel covers them (setCovered), like LIMITED's.
	hits: { TextButton },
	-- LIMITED went to its next banner or ended, or STANDARD features another hero.
	onRotationChanged: (() -> ())?,
	inspect: (heroId: string) -> (),
	-- LIMITED's skin card was tapped: to where the skin is sold.
	openSkin: (skinId: string) -> (),
}

local SummonBanners = {}

local makeAnimatedSprite, setSpriteHero, tickSprite = IdleSprite.make, IdleSprite.setHero, IdleSprite.tick

-- Formats a remaining duration for countdown pills: "13D 06H 24M" for multi-day events,
-- "05H 12M 08S" for under a day, or "19:39" for short rotation timers.
function SummonBanners.formatTimer(seconds: number, shortMinutes: boolean?): string
	local s = math.max(0, math.floor(seconds))
	if shortMinutes then
		local mins = s // 60
		local secs = s % 60
		return string.format("%02d:%02d", mins, secs)
	end
	return EventClock.text(s)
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

-- A banner's title (which it returns) and the line under it, top left.
local function heading(parent: Frame, title: string, line: string, lineColor: Color3): TextLabel
	local titleLabel = SuperheroTheme.text(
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
	return titleLabel
end

-- Puts a rarity's own moving colors on something white.
local function rarityShine(target: Instance, rarity: string)
	local shine = Instance.new("UIGradient")
	shine.Name = "RarityShine"
	shine.Parent = target
	SuperheroTheme.styleRarityRim(shine, rarity)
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

-- The row of badges under a hero's name, on the banner's left. `starsWidth`: how much of it the stars
-- get (a Divine has one emblem instead of six stars).
local function badgeRow(parent: Frame, starsWidth: number): Badges
	local row = Instance.new("Frame")
	row.Name = "Badges"
	row.Position = UDim2.fromScale(0.022, 0.366)
	row.Size = UDim2.fromScale(0.44, 0.072)
	row.BackgroundTransparency = 1
	row.ZIndex = 10
	row.Parent = parent

	local starsBox = Instance.new("Frame")
	starsBox.Name = "Stars"
	starsBox.Position = UDim2.fromScale(0, 0.10)
	starsBox.Size = UDim2.fromScale(starsWidth, 0.80)
	starsBox.BackgroundTransparency = 1
	starsBox.ZIndex = 10
	starsBox.Parent = row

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
		UDim2.fromScale(starsWidth + 0.03, 0.5),
		UDim2.fromScale(0.080, 0.86),
		row,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 11

	local roleLabel = SuperheroTheme.text(
		"RoleLabel",
		"FIGHTER",
		COLORS.OffWhite,
		UDim2.fromScale(starsWidth + 0.12, 0.14),
		UDim2.fromScale(0.18, 0.72),
		row,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 11 }
	)

	local originIcon = SuperheroTheme.icon(
		"OriginIcon",
		UiIcons.Origins.Cosmic,
		UDim2.fromScale(starsWidth + 0.32, 0.5),
		UDim2.fromScale(0.080, 0.86),
		row,
		true
	)
	originIcon.AnchorPoint = Vector2.new(0, 0.5)
	originIcon.ZIndex = 11

	local originLabel = SuperheroTheme.text(
		"OriginLabel",
		"COSMIC",
		COLORS.CyanLight,
		UDim2.fromScale(starsWidth + 0.41, 0.14),
		UDim2.fromScale(0.24, 0.72),
		row,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 11 }
	)
	return {
		row = row,
		stars = stars,
		roleIcon = roleIcon,
		roleLabel = roleLabel,
		originIcon = originIcon,
		originLabel = originLabel,
	}
end

local function showBadges(badges: Badges, heroId: string)
	local def = HeroDefinitions[heroId]
	MenuKit.showStars(badges.stars, def.rarity, STAR_WIDTH)
	badges.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Fighter
	badges.roleLabel.Text = string.upper(def.role)
	badges.originIcon.Image = UiIcons.Origins[def.origin] or UiIcons.Origins.Cosmic
	badges.originLabel.Text = string.upper(def.origin)
end

-- Makes `hit`, over `sprite`, light it up under the mouse.
local function glowOnHover(hit: TextButton, sprite: AnimatedSprite)
	hit.MouseEnter:Connect(function()
		tweenScale(sprite.scale, 1.07)
		sprite.rim.ImageTransparency = 0.22
		SoundPlayer.play("ui_hover")
	end)
	hit.MouseLeave:Connect(function()
		tweenScale(sprite.scale, 1)
		sprite.rim.ImageTransparency = 0.44
	end)
end

-- A tappable card with a hero's portrait on its left (borderless pixel art).
local function portraitCard(
	name: string,
	parent: Frame,
	position: UDim2,
	size: UDim2,
	accent: Color3,
	hits: { TextButton }
): (TextButton, ImageLabel)
	local card = hitBox(name, parent, position, size, hits)
	card.BackgroundColor3 = Color3.fromRGB(20, 14, 36)
	card.BackgroundTransparency = 0.14
	card.BorderSizePixel = 0
	SuperheroTheme.corner(card, 4)
	local stroke = SuperheroTheme.stroke(card, accent, 1.6)

	local portrait =
		MenuKit.portrait("NextIcon", UDim2.fromScale(0.025, 0.08), UDim2.fromScale(0.24, 0.84), card, false)
	portrait.ZIndex = 13

	card.MouseEnter:Connect(function()
		stroke.Color = COLORS.GoldLight
		card.BackgroundTransparency = 0.04
		SoundPlayer.play("ui_hover")
	end)
	card.MouseLeave:Connect(function()
		stroke.Color = accent
		card.BackgroundTransparency = 0.14
	end)
	return card, portrait
end

-- Lies over a LIMITED banner once it ends, until the next one starts. `line`: where its heroes are now.
local function endedCover(body: Frame, line: string): Frame
	local cover = Instance.new("Frame")
	cover.Name = "EndedOverlay"
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = COLORS.Ink
	cover.BackgroundTransparency = 0.28
	cover.BorderSizePixel = 0
	cover.Visible = false
	cover.ZIndex = 15
	cover.Parent = body

	SuperheroTheme.text(
		"EndedTitle",
		"LIMITED BANNER ENDED",
		COLORS.GoldLight,
		UDim2.fromScale(0.10, 0.33),
		UDim2.fromScale(0.80, 0.12),
		cover,
		{ strokeThickness = 2.6, zIndex = 16 }
	)
	SuperheroTheme.text(
		"EndedSub",
		line,
		COLORS.OffWhite,
		UDim2.fromScale(0.10, 0.47),
		UDim2.fromScale(0.80, 0.07),
		cover,
		{ strokeThickness = 1.6, zIndex = 16 }
	)
	return cover
end

-- ============================================================================
-- 1. LIMITED: ASGARDIAN RIVALS (Painted Dual-World Comic Versus Cover)
-- ============================================================================
local function buildRivals(parent: Frame, banner: EventBanner, onInspect: (heroId: string) -> ()): EventShowcase
	local hits: { TextButton } = {}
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

	local eventHeroes = banner.only.Mythic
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

	heading(body, banner.title, banner.line, COLORS.CrimsonLight)
	local timerLabel = timerBox(body, "ENDS IN")

	local names = {}
	for _, heroId in eventHeroes do
		local def = HeroDefinitions[heroId]
		if def then
			table.insert(names, string.upper(def.name))
		end
	end
	local endedOverlay = endedCover(body, `{table.concat(names, " & ")} JOINED THE STANDARD BANNER`)

	local function animate(elapsed: number)
		tickSprite(leftHero, elapsed)
		tickSprite(rightHero, elapsed)
		tickEmbers(embers, elapsed)

		clashCore.BackgroundTransparency = 0.05 + 0.35 * (0.5 + 0.5 * math.sin(elapsed * 8.0))
		clashBadge.Rotation = -4 + math.sin(elapsed * 2.4) * 2.2

		for idx, fx in lightningFx do
			local flicker = 0.5 + 0.5 * math.sin(elapsed * (6.2 + idx * 2.1) + idx * 1.9)
			fx.ImageTransparency = 0.08 + 0.55 * (1 - flicker)
		end
		for idx, fx in bladeFx do
			fx.Rotation = (if idx == 1 then 10 else 0) + math.sin(elapsed * 2.1 + idx) * 8
			fx.ImageTransparency = 0.10 + 0.28 * (0.5 + 0.5 * math.sin(elapsed * 3.8 + idx))
		end
	end

	return {
		id = banner.id,
		root = panel.root,
		timerLabel = timerLabel,
		endedOverlay = endedOverlay,
		hits = hits,
		active = true,
		animate = animate,
	}
end

-- ============================================================================
-- 2. LIMITED: DR DEMISE (one hero before his rune circle; docs/EMPEROR_GOD.md)
-- ============================================================================
-- The hero you recruit, as he comes: without the event's skin. A card under his name shows that skin and
-- opens the shop on it.
local function buildDrDemise(
	parent: Frame,
	banner: EventBanner,
	onInspect: (heroId: string) -> (),
	onSkin: (skinId: string) -> ()
): EventShowcase
	local hits: { TextButton } = {}
	local heroId = banner.only.Divine[1]
	local skin = SkinDefinitions[SKIN_ON_SALE]

	local panel = SuperheroTheme.panel({
		name = "EventShowcase",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = parent,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(10, 30, 26),
		bodyBottom = Color3.fromRGB(5, 12, 14),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local body = panel.body
	body.ClipsDescendants = true

	local art = Scenery.drDemise(body, FEATURED_X)
	local scene = sceneFrame(body)
	-- That he's Divine shows in that rarity's gold and blue: a soft light behind him, dust among his green
	-- embers, the word beside the emblem and his name.
	local rarity = HeroDefinitions[heroId].rarity
	local halo = SuperheroTheme.icon(
		"DivineLight",
		"rbxasset://textures/particles/sparkles_main.dds",
		UDim2.fromScale(FEATURED_X, 0.46),
		UDim2.fromScale(2.5, 2.5),
		scene,
		false
	)
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.SizeConstraint = Enum.SizeConstraint.RelativeYY
	halo.ResampleMode = Enum.ResamplerMode.Default
	halo.ZIndex = 5
	rarityShine(halo, rarity)
	local embers = spawnEmbers(scene, 18, 0.36, 0.84, 0.06, 0.90, {
		COLORS.EmeraldLight,
		COLORS.GoldLight,
		COLORS.CyanLight,
	}, 6)
	local heroSprite = makeAnimatedSprite(
		"DrDemise",
		scene,
		UDim2.fromScale(FEATURED_X, 0.52),
		UDim2.fromScale(0.48, 0.84),
		7,
		false,
		0.010,
		2.0,
		0,
		COLORS.EmeraldLight
	)
	setSpriteHero(heroSprite, heroId)

	-- What this banner changes, on a crest under the pity box.
	local crest = Instance.new("Frame")
	crest.Name = "ChanceCrest"
	crest.AnchorPoint = Vector2.new(0.5, 0.5)
	crest.Position = UDim2.fromScale(0.882, 0.42)
	crest.Size = UDim2.fromScale(0.135, 0.175)
	crest.Rotation = -4
	crest.BackgroundColor3 = COLORS.White
	crest.BorderSizePixel = 0
	crest.ZIndex = 10
	crest.Parent = body
	SuperheroTheme.corner(crest, 4)
	SuperheroTheme.triGradient(crest, COLORS.EmeraldLight, COLORS.Emerald, COLORS.EmeraldDeep)
	SuperheroTheme.stroke(crest, COLORS.Ink, 2.2)
	SuperheroTheme.text(
		"Times",
		`{banner.boost.Divine}X`,
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.52),
		crest,
		{ strokeThickness = 2.2, zIndex = 11 }
	)
	SuperheroTheme.text(
		"Sub",
		"DIVINE CHANCE",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.60),
		UDim2.fromScale(0.90, 0.30),
		crest,
		{ strokeThickness = 1.6, zIndex = 11 }
	)

	local title = heading(body, banner.title, banner.line, COLORS.OffWhite)
	title.TextColor3 = COLORS.White
	rarityShine(title, rarity)
	local timerLabel = timerBox(body, "ENDS IN")
	local chanceLabel = SuperheroTheme.text(
		"Chance",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.022, 0.272),
		UDim2.fromScale(0.42, 0.060),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 10 }
	)
	local badges = badgeRow(body, 0.35)
	showBadges(badges, heroId)
	badges.row.Position = UDim2.fromScale(0.022, 0.190)
	local rarityLabel = SuperheroTheme.text(
		"Rarity",
		string.upper(rarity),
		COLORS.White,
		UDim2.fromScale(0.15, 0.08),
		UDim2.fromScale(0.215, 0.84),
		badges.row,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 11 }
	)
	rarityShine(rarityLabel, rarity)

	-- The event's skin, in gold with the LIMITED rainbow around it.
	local card, portrait =
		portraitCard("SkinCard", body, UDim2.fromScale(0.022, 0.385), UDim2.fromScale(0.365, 0.285), COLORS.White, hits)
	card.BackgroundColor3 = Color3.fromRGB(52, 37, 12)
	MenuKit.showArt(portrait, skin.hero, true, false, SKIN_ON_SALE)
	local rim = Rainbow.paint(card:FindFirstChildOfClass("UIStroke") :: UIStroke)
	local function cardLine(key: string, text: string, color: Color3, y: number, height: number): TextLabel
		return SuperheroTheme.text(
			key,
			text,
			color,
			UDim2.fromScale(0.29, y),
			UDim2.fromScale(0.69, height),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 13 }
		)
	end
	local cardTitle = Rainbow.paint(cardLine("CardTitle", "LIMITED SKIN", COLORS.White, 0.07, 0.18))
	cardLine("CardName", string.upper(skin.name), COLORS.GoldLight, 0.27, 0.27)
	cardLine("CardBonus", `+{math.round(skin.bonus * 100)}% HP AND ATTACK`, COLORS.White, 0.57, 0.15)
	cardLine("CardNote", "SOLD IN THE SHOP: TAP TO SEE", COLORS.OffWhite, 0.77, 0.15)

	local heroHit =
		hitBox("DrDemiseHit", body, UDim2.fromScale(FEATURED_X - 0.15, 0.04), UDim2.fromScale(0.31, 0.66), hits)
	glowOnHover(heroHit, heroSprite)
	heroHit.Activated:Connect(function()
		onInspect(heroId)
	end)
	card.Activated:Connect(function()
		onSkin(SKIN_ON_SALE)
	end)

	return {
		id = banner.id,
		root = panel.root,
		timerLabel = timerLabel,
		endedOverlay = endedCover(body, `{banner.title} IS STILL ON THE STANDARD BANNER`),
		hits = hits,
		active = true,
		animate = function(elapsed: number)
			tickSprite(heroSprite, elapsed)
			tickEmbers(embers, elapsed)
			-- The circle turns behind him, its light swelling and sinking, under flickering bolts.
			art.rune.Rotation = elapsed * 8 % 360
			art.rune.ImageTransparency = 0.20 + 0.16 * math.sin(elapsed * 1.5)
			for index, bolt in art.bolts do
				local since = (elapsed + index * 1.3) % 2.6
				bolt.ImageTransparency = if since < 0.4 then 0.05 + 0.55 * (since * 10 // 1 % 2) else 1
			end
			for index, spark in art.sparks do
				local shine = math.max(0, math.sin(elapsed * 1.7 + index * 2.4))
				spark.ImageTransparency = 1 - 0.95 * shine
			end
			halo.ImageTransparency = 0.10 + 0.10 * math.sin(elapsed * 1.5)
			crest.Rotation = -4 + math.sin(elapsed * 2.4) * 2.2
			local flow = Rainbow.flow(elapsed * 0.28)
			rim.Color = flow
			cardTitle.Color = flow
		end,
		quote = function(tier: string, lucky: boolean, now: number)
			local chance = SummonOdds.heroOdds(tier, "Event", now, lucky)[heroId]
			local luck = SummonConfig.BANNERS[tier].label .. (if lucky then " + 2X LUCK" else " LUCK")
			chanceLabel.Text = `{luck}: 1 IN {SuperheroTheme.withCommas(math.round(1 / chance))}`
		end,
	}
end

-- ============================================================================
-- 3. STANDARD BANNER (its featured Mythic, a new one every 20 minutes)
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

	local badges = badgeRow(body, 0.32)

	local heroHit =
		hitBox("FeaturedHeroHit", body, UDim2.fromScale(FEATURED_X - 0.15, 0.04), UDim2.fromScale(0.31, 0.66), hits)

	-- Clickable NEXT UP card, under the featured hero's name
	local nextCard, nextPortrait = portraitCard(
		"NextUpCard",
		body,
		UDim2.fromScale(0.022, 0.500),
		UDim2.fromScale(0.335, 0.165),
		COLORS.PurpleLight,
		hits
	)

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
		badges = badges,
		nextPortrait = nextPortrait,
		nextName = nextName,
		timerLabel = timerLabel,
		embers = embers,
		shownHeroId = nil,
		shownNextId = nil,
		lastSlot = -1,
	}

	glowOnHover(heroHit, heroSprite)
	heroHit.Activated:Connect(function()
		if showcase.shownHeroId then
			onInspect(showcase.shownHeroId)
		end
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
			showBadges(showcase.badges, currentId)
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

local SHOWCASES: {
	[string]: (
		parent: Frame,
		banner: EventBanner,
		onInspect: (heroId: string) -> (),
		onSkin: (skinId: string) -> ()
	) -> EventShowcase,
} =
	{
		AsgardianRivals = buildRivals,
		EmperorGod = buildDrDemise,
	}

-- Shows the banner of `pool` and brings its timer and heroes up to date. `tier` and `lucky`: the gem
-- tier the player has picked, and whether they have 2x RECRUIT LUCK, for the chance LIMITED quotes.
function SummonBanners.refresh(deck: BannerDeck, pool: string, now: number?, tier: string?, lucky: boolean?)
	local t = now or SummonOdds.now()
	local state = SummonOdds.eventState(t)
	if deck.event.id ~= state.banner.id then
		deck.event.root:Destroy()
		deck.event = SHOWCASES[state.banner.id](deck.parent, state.banner, deck.inspect, deck.openSkin)
	end
	deck.activePool = pool
	deck.event.root.Visible = pool == "Event"
	deck.standard.root.Visible = pool == "Standard"

	local ev = deck.event
	ev.active = state.active
	ev.endedOverlay.Visible = not state.active
	ev.timerLabel.Text = if state.active then SummonBanners.formatTimer(state.remaining, false) else "ENDED"
	if ev.quote then
		ev.quote(tier or "Standard", lucky == true, t)
	end

	syncFeaturedHero(deck.standard, t, false)
end

-- A panel lies over the banner (or no longer does): the heroes under it can't be tapped.
function SummonBanners.setCovered(deck: BannerDeck, covered: boolean)
	for _, hits in { deck.hits, deck.event.hits } do
		for _, hit in hits do
			hit.Visible = not covered
		end
	end
end

-- Advances live animations for whichever banner is currently visible, plus countdown timers.
function SummonBanners.tick(deck: BannerDeck, elapsed: number, now: number)
	local state = SummonOdds.eventState(now)
	-- On STANDARD too: LIMITED's tab carries the banner's name. The refresh this asks for builds the
	-- new banner's showcase.
	if (state.active ~= deck.event.active or state.banner.id ~= deck.event.id) and deck.onRotationChanged then
		deck.onRotationChanged()
	end
	if deck.activePool == "Event" then
		local ev = deck.event
		ev.timerLabel.Text = if state.active then SummonBanners.formatTimer(state.remaining, false) else "ENDED"
		ev.animate(elapsed)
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
	onInspectHero: ((heroId: string) -> ())?,
	onSkin: (skinId: string) -> ()
): BannerDeck
	local function inspect(heroId: string)
		if onInspectHero then
			onInspectHero(heroId)
		end
	end

	local banner = SummonOdds.eventBanner()
	local hits: { TextButton } = {}
	local deck: BannerDeck = {
		parent = parent,
		event = SHOWCASES[banner.id](parent, banner, inspect, onSkin),
		standard = buildStandardShowcase(parent, hits, inspect),
		activePool = "Event",
		hits = hits,
		onRotationChanged = onRotationChanged,
		inspect = inspect,
		openSkin = onSkin,
	}
	SummonBanners.refresh(deck, "Event")
	return deck
end

return SummonBanners
