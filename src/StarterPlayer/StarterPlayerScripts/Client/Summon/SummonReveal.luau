--!strict
-- High-Dopamine Comic-Portal Summon Reveal (NO rectangular card boxes — pure standing pixel heroes!):
-- 1. Dimensional Rift Charge-Up: cosmic pixel portal swells & sucks 14 energy shards inward while
--    escalating rarity tiers (Blue -> Violet -> Shaking Gold/Crimson with hero silhouette teaser!).
-- 2. Portal Detonation: screen shake, blinding rarity flash, dual jagged pixel ShockwaveRings,
--    24-shard pixel explosion, tilted CutIn-style comic impact banner slamming behind the hero,
--    and the full-body pixel character bursting straight out of the rift!
-- 3. Staggered Dopamine Stamps: pixel stars popping in one-by-one, massive superhero name + ult
--    callout, and explosive NEW HERO! / GRADE +N / +1 MYTHIC TOKEN / MAXED comic action badges.
-- 4. x10 Summary: 5x2 lineup of full-body standing pixel heroes floating over
--    luminous rarity cosmic galaxy halos (with animated spotlight rings on Legendary/Mythic drops!)
--    and a chunky golden 9-slice COLLECT! button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local SecretReveal = require(script.Parent.SecretReveal)
local DivineReveal = require(script.Parent.DivineReveal)

type SummonResult = SummonTypes.SummonResult

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
-- A mythic token's outcome badge, in Mythic's color, with the token's coin (UiIcons.MythicToken).
local MYTHIC = COLORS.Rarity.Mythic
local MYTHIC_LIGHT = MYTHIC:Lerp(COLORS.White, 0.4)
local MYTHIC_DEEP = MYTHIC:Lerp(COLORS.Ink, 0.45)
local BIG_RARITIES: { [string]: boolean } =
	{ Legendary = true, Mythic = true, Secret = true, Limited = true, Divine = true }
local RARITY_TIER: { [string]: number } =
	{ Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5, Limited = 5, Divine = 6 }
-- The alert over the rift before a big hero shows, and the stamp over the hero once it does.
local INCOMING_ALERTS: { [string]: string } = {
	Legendary = "LEGENDARY INCOMING!!",
	Mythic = "MYTHIC RIFT DETECTED!!",
	Secret = "SECRET FILE UNSEALED!!",
	Limited = "LIMITED HERO INCOMING!!",
	Divine = "DIVINE LIGHT DESCENDS!!",
}
local RARITY_STAMPS: { [string]: string } = {
	Rare = "RARE",
	Epic = "EPIC!",
	Legendary = "LEGENDARY!!",
	Mythic = "MYTHIC!!!",
	Secret = "SECRET!!!",
	Limited = "LIMITED!!!",
	Divine = "DIVINE!!!!",
}

local PORTAL_CENTER = Vector2.new(0.5, 0.455)
local HERO_SIZE = Vector2.new(0.46, 0.46)
local RESULT_COLUMNS = 5
local ORBIT_SPARKS = 10
local CONVERGE_SHARDS = 14
local BURST_SHARDS = 24
local HERO_EMBERS = 8
-- AUTO RECRUIT: seconds each hero stays once it has fully opened (owner, 2026-12-23), and the
-- summary before the next recruit.
local AUTO_HOLD = 0.5
local AUTO_SUMMARY = 3
-- The most a whole reveal waits, all told, for its pictures to load (a guess, docs/CODEX_TALK.md
-- Problem 2). Only the time added by waiting counts. Once it's used up the reveal goes on, and a
-- picture still loading shows the moment it arrives.
local LOAD_BUDGET = 6
-- The pictures every reveal shows: the portal, its effects and its buttons.
local REVEAL_ICONS = {
	UiIcons.PortalBg,
	UiIcons.SummonGalaxy,
	UiIcons.ShockwaveRing,
	UiIcons.Summon,
	UiIcons.Star,
	UiIcons.MythicToken,
	UiIcons.Gem,
	SLICES.Buttons.Gold,
	SLICES.Buttons.Emerald,
	SLICES.Buttons.Cyan,
	SLICES.Buttons.Slate,
	SLICES.Buttons.Crimson,
	SLICES.Buttons.Purple,
	UiIcons.Lock,
}

export type Options = {
	-- Straight to the lineup summary, without the hero-by-hero rift reveals.
	skip: boolean,
	-- SKIP ROLL works, top-right: the player has the Skip Recruit Animation pass.
	canSkip: boolean?,
	-- Without the pass SKIP ROLL still shows, with a lock (owner, 2026-12-22): a tap calls `buy`, which
	-- opens Roblox's purchase over the reveal. `owned` says whether the player has the pass by now;
	-- bought from here, it skips this roll too.
	skipPass: { owned: () -> boolean, buy: () -> () }?,
	-- AUTO RECRUIT is running: each hero and the summary move on by themselves (a tap still moves
	-- on sooner), and CANCEL AUTO shows top-right. `onCancelAuto` is called when it's pressed; the
	-- rest of this recruit still opens by itself (owner, 2026-12-28), up to its lineup, which then waits
	-- for COLLECT!.
	auto: boolean?,
	onCancelAuto: (() -> ())?,
	-- With `auto`, HIDE AUTO shows bottom right: the reveal closes and AUTO RECRUIT goes on behind the game
	-- (owner, 2026-12-27). It's part of the same pass as SKIP ROLL, with the same lock without it. Called
	-- once it's pressed; a Secret or Divine still to come plays before `onDone`.
	onHide: (() -> ())?,
	title: string,
	-- The team picker replaces the regular summary after all ten reveals.
	starter: boolean?,
	-- A Secret or Divine cinematic has shown its hero (called once for each, in order).
	onCinematicShown: (() -> ())?,
}

local SummonReveal = {}

local function popScale(object: GuiObject, duration: number, delay: number?, fromScale: number?, toScale: number?)
	local existing = object:FindFirstChildOfClass("UIScale")
	local scale: UIScale
	if existing then
		scale = existing
	else
		local created = Instance.new("UIScale")
		created.Parent = object
		scale = created
	end
	scale.Scale = fromScale or 0
	TweenService
		:Create(scale, TweenInfo.new(duration, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay or 0), {
			Scale = toScale or 1,
		})
		:Play()
end

-- Spawns an expanding 16-bit jagged pixel shockwave ring that blasts outward & dissolves.
local function spawnShockwave(
	parent: Instance,
	center: Vector2,
	color: Color3,
	startSize: number,
	endSize: number,
	duration: number,
	rotation: number,
	zIndex: number
)
	local ring = Instance.new("ImageLabel")
	ring.Name = "Shockwave"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(center.X, center.Y)
	ring.Size = UDim2.fromScale(startSize, startSize)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.Rotation = rotation
	ring.BackgroundTransparency = 1
	ring.Image = UiIcons.ShockwaveRing
	ring.ImageColor3 = color
	ring.ImageTransparency = 0.05
	ring.ResampleMode = Enum.ResamplerMode.Pixelated
	ring.ScaleType = Enum.ScaleType.Fit
	ring.ZIndex = zIndex
	ring.Parent = parent

	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(endSize, endSize),
		Rotation = rotation + 26,
		ImageTransparency = 1,
	}):Play()
	task.delay(duration + 0.05, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)
end

-- Sucks bright pixel energy shards from the outer screen straight into the dimensional portal core.
local function spawnConvergence(parent: Instance, center: Vector2, color: Color3, duration: number, zIndex: number)
	for idx = 1, CONVERGE_SHARDS do
		local angle = (idx - 1) * (math.pi * 2 / CONVERGE_SHARDS) + math.random() * 0.35
		local dist = 0.38 + math.random() * 0.16
		local startX = center.X + math.cos(angle) * dist
		local startY = center.Y + math.sin(angle) * dist * 1.15
		local delay = (idx % 5) * 0.035

		local shard = Instance.new("Frame")
		shard.Name = "ConvergeShard"
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Position = UDim2.fromScale(startX, startY)
		local sz = if idx % 3 == 0 then 7 else 5
		shard.Size = UDim2.fromOffset(sz, sz)
		shard.Rotation = math.deg(angle)
		shard.BackgroundColor3 = if idx % 3 == 0 then COLORS.White else color
		shard.BackgroundTransparency = 0.15
		shard.BorderSizePixel = 0
		shard.ZIndex = zIndex
		shard.Parent = parent

		TweenService:Create(
			shard,
			TweenInfo.new(duration, Enum.EasingStyle.Exponential, Enum.EasingDirection.In, 0, false, delay),
			{
				Position = UDim2.fromScale(center.X, center.Y),
				Size = UDim2.fromOffset(2, 2),
				BackgroundTransparency = 0,
			}
		):Play()
		task.delay(duration + delay + 0.04, function()
			if shard.Parent then
				shard:Destroy()
			end
		end)
	end
end

-- Blasts 24 crisp pixel energy sparks radially outward on portal detonation!
local function spawnExplosion(
	parent: Instance,
	center: Vector2,
	heroColor: Color3,
	rarityColor: Color3,
	big: boolean,
	zIndex: number
)
	local count = if big then BURST_SHARDS else math.floor(BURST_SHARDS * 0.7)
	local palette = { rarityColor, heroColor, COLORS.GoldLight, COLORS.White }
	for idx = 1, count do
		local angle = (idx - 1) * (math.pi * 2 / count) + (math.random() - 0.5) * 0.25
		local reach = (if big then 0.32 else 0.22) + math.random() * (if big then 0.26 else 0.16)
		local endX = center.X + math.cos(angle) * reach
		local endY = center.Y + math.sin(angle) * reach * 1.15 + 0.04
		local duration = 0.42 + math.random() * 0.32

		local spark = Instance.new("Frame")
		spark.Name = "BurstSpark"
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(center.X, center.Y)
		local sz = if idx % 4 == 0 then 9 elseif idx % 2 == 0 then 6 else 4
		spark.Size = UDim2.fromOffset(sz, sz)
		spark.Rotation = math.random(-35, 35)
		spark.BackgroundColor3 = palette[(idx % #palette) + 1]
		spark.BorderSizePixel = 0
		spark.ZIndex = zIndex
		spark.Parent = parent

		TweenService:Create(spark, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(endX, endY),
			Size = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
		}):Play()
		task.delay(duration + 0.05, function()
			if spark.Parent then
				spark:Destroy()
			end
		end)
	end
end

-- Builds a tilted comic Ult-style impact banner that slams horizontally behind the revealed hero!
local function buildImpactBanner(parent: Instance, heroColor: Color3, rarityColor: Color3, big: boolean): Frame
	local band = Instance.new("Frame")
	band.Name = "ImpactBanner"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, PORTAL_CENTER.Y + 0.01)
	band.Size = UDim2.fromScale(1.38, 0)
	band.Rotation = -5
	band.BackgroundColor3 = COLORS.White
	band.ClipsDescendants = true
	band.BorderSizePixel = 0
	band.ZIndex = 3
	band.Parent = parent

	local mixColor = heroColor:Lerp(rarityColor, if big then 0.45 else 0.22)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, mixColor:Lerp(COLORS.Ink, 0.62)),
		ColorSequenceKeypoint.new(0.5, mixColor:Lerp(COLORS.Ink, 0.14)),
		ColorSequenceKeypoint.new(1, mixColor:Lerp(COLORS.Ink, 0.62)),
	})
	grad.Parent = band
	SuperheroTheme.stroke(band, COLORS.Ink, 4)

	-- Subtle comic halftone dot edges along top & bottom of the band
	for col = 0, 22 do
		local xFrac = (col + 0.5) / 23
		for _, isTop in { true, false } do
			local dot = Instance.new("Frame")
			dot.Name = "Dot"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(xFrac, if isTop then 0.09 else 0.91)
			dot.Size = UDim2.fromOffset(5, 5)
			dot.BackgroundColor3 = COLORS.Ink
			dot.BackgroundTransparency = 0.58
			dot.BorderSizePixel = 0
			dot.ZIndex = 1
			dot.Parent = band
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = dot
		end
	end

	-- Kinetic horizontal speed streaks shooting across behind the hero
	for idx = 1, 8 do
		local y = (idx - 0.5) / 8
		local line = Instance.new("Frame")
		line.Name = `Streak{idx}`
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(-0.15 - (idx % 3) * 0.15, y)
		line.Size = UDim2.fromScale(0.22 + (idx % 3) * 0.08, if idx % 2 == 0 then 0.022 else 0.012)
		line.BackgroundColor3 = if idx % 3 == 0 then COLORS.GoldLight else COLORS.White
		line.BackgroundTransparency = 0.42
		line.BorderSizePixel = 0
		line.ZIndex = 2
		line.Parent = band

		TweenService:Create(
			line,
			TweenInfo.new(0.45 + (idx % 4) * 0.14, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
			{ Position = UDim2.fromScale(1.25, y) }
		):Play()
	end

	-- Slam open cleanly with comic snap!
	local targetH = if big then 0.30 else 0.24
	TweenService:Create(
		band,
		TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(1.38, targetH) }
	):Play()
	return band
end

-- What a maxed Mythic gives, on its strip or stamp: the mythic token with its words, then the gems. `tokenAt`
-- and `gemsAt`: where each one's picture starts, its words right behind it.
local function tokenAndGems(
	parent: Frame,
	tokens: string,
	gems: number,
	tokenAt: number,
	gemsAt: number,
	strokeThickness: number,
	zIndex: number
)
	local function part(name: string, picture: string, words: string, at: number, to: number)
		local image =
			SuperheroTheme.icon(name, picture, UDim2.fromScale(at, 0.5), UDim2.fromScale(0.12, 0.74), parent, true)
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.ZIndex = zIndex
		SuperheroTheme.text(
			`{name}Text`,
			words,
			COLORS.White,
			UDim2.fromScale(at + 0.13, 0.1),
			UDim2.fromScale(to - at - 0.13, 0.8),
			parent,
			{ align = Enum.TextXAlignment.Left, strokeThickness = strokeThickness, zIndex = zIndex }
		)
	end
	part("Token", UiIcons.MythicToken, tokens, tokenAt, gemsAt - 0.02)
	part("Gems", UiIcons.Gem, `+{gems}`, gemsAt, gemsAt + 0.32)
end

-- Builds a standalone character slot (NO rectangular card!) for the x10 summary lineup. `outcome`: other
-- words for its strip than the result's own.
local function buildLineupSlot(
	parent: Instance,
	pos: UDim2,
	size: UDim2,
	result: SummonResult,
	spotlightRings: { ImageLabel },
	outcome: string?
): Frame
	local definition = HeroDefinitions[result.heroId]
	local rarityColor = COLORS.Rarity[definition.look] or COLORS.White
	local big = BIG_RARITIES[definition.look] == true

	local slot = Instance.new("Frame")
	slot.Name = `HeroSlot_{result.heroId}`
	slot.AnchorPoint = Vector2.new(0.5, 0.5)
	slot.Position = pos
	slot.Size = size
	slot.BackgroundTransparency = 1
	slot.ZIndex = 5
	slot.Parent = parent

	-- Glowing 16-bit Cosmic Galaxy Halo directly behind the standing character (NO card box!)
	local galaxyHalo = Instance.new("ImageLabel")
	galaxyHalo.Name = "GalaxyHalo"
	galaxyHalo.AnchorPoint = Vector2.new(0.5, 0.5)
	galaxyHalo.Position = UDim2.fromScale(0.5, 0.39)
	galaxyHalo.Size = UDim2.fromScale(if big then 1.06 else 0.94, if big then 0.68 else 0.60)
	galaxyHalo.BackgroundTransparency = 1
	galaxyHalo.Image = UiIcons.SummonGalaxy
	galaxyHalo.ImageColor3 = rarityColor:Lerp(COLORS.White, 0.25)
	galaxyHalo.ImageTransparency = if big then 0.04 else 0.22
	galaxyHalo.ResampleMode = Enum.ResamplerMode.Pixelated
	galaxyHalo.ScaleType = Enum.ScaleType.Fit
	galaxyHalo.ZIndex = 1
	galaxyHalo.Parent = slot

	-- Rotating pixel shockwave spotlight behind Legendary & Mythic heroes so big pulls gleam!
	if big then
		local ring = Instance.new("ImageLabel")
		ring.Name = "SpotlightRing"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.38)
		ring.Size = UDim2.fromScale(0.86, 0.72)
		ring.BackgroundTransparency = 1
		ring.Image = UiIcons.ShockwaveRing
		ring.ImageColor3 = rarityColor
		ring.ImageTransparency = 0.28
		ring.ResampleMode = Enum.ResamplerMode.Pixelated
		ring.ScaleType = Enum.ScaleType.Fit
		ring.ZIndex = 2
		ring.Parent = slot
		table.insert(spotlightRings, ring)
	end

	-- Full-body crisp pixel hero sprite standing freely in front of the cosmic halo
	local picture = MenuKit.portrait("Hero", UDim2.fromScale(0.5, 0.38), UDim2.fromScale(0.86, 0.66), slot, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 4
	MenuKit.showArt(picture, result.heroId, true, true)

	if result.pity then
		local pityTag = Instance.new("Frame")
		pityTag.Name = "Pity"
		pityTag.AnchorPoint = Vector2.new(0.5, 0.5)
		pityTag.Position = UDim2.fromScale(0.5, 0.03)
		pityTag.Size = UDim2.fromScale(0.68, 0.115)
		pityTag.BackgroundColor3 = COLORS.White
		pityTag.BorderSizePixel = 0
		pityTag.ZIndex = 8
		pityTag.Parent = slot
		SuperheroTheme.corner(pityTag, 3)
		SuperheroTheme.gradient(pityTag, COLORS.GoldLight, COLORS.Amber, 90)
		SuperheroTheme.stroke(pityTag, COLORS.Ink, 1.8)
		SuperheroTheme.text(
			"Label",
			"GUARANTEED",
			COLORS.White,
			UDim2.fromScale(0.06, 0.08),
			UDim2.fromScale(0.88, 0.84),
			pityTag,
			{ strokeThickness = 1.4, zIndex = 9 }
		)
	end

	-- Floating Name + Pixel Stars + Outcome Strip cleanly tucked below the character's feet
	SuperheroTheme.text(
		"HeroName",
		string.upper(definition.name),
		if big then COLORS.GoldLight else COLORS.White,
		UDim2.fromScale(0.02, 0.675),
		UDim2.fromScale(0.96, 0.115),
		slot,
		{ strokeThickness = 2.0, zIndex = 6 }
	)

	local starCount = HeroStats.STARS[definition.look] or 3
	local starsRow = Instance.new("Frame")
	starsRow.Name = "Stars"
	starsRow.BackgroundTransparency = 1
	starsRow.Position = UDim2.fromScale(0.10, 0.785)
	starsRow.Size = UDim2.fromScale(0.80, 0.085)
	starsRow.ZIndex = 6
	starsRow.Parent = slot

	local starsLayout = Instance.new("UIListLayout")
	starsLayout.FillDirection = Enum.FillDirection.Horizontal
	starsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starsLayout.Padding = UDim.new(0, 1)
	starsLayout.Parent = starsRow
	for sIdx = 1, starCount do
		local star =
			SuperheroTheme.icon(`Star{sIdx}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(0.16, 0.95), starsRow, true)
		MenuKit.configureStar(star, definition.look, 0.16)
		star.ZIndex = 7
	end

	local outText: string
	local topC: Color3
	local botC: Color3
	local icon: string? = nil
	if result.outcome == "Item" then
		outText = "IN BAG"
		topC, botC = COLORS.CyanLight, COLORS.Cobalt
	elseif result.outcome == "New" then
		outText = "NEW HERO!"
		topC, botC = COLORS.GoldLight, COLORS.Amber
	elseif result.outcome == "Grade" then
		outText = `GRADE +{result.grade}`
		topC, botC = COLORS.EmeraldLight, COLORS.Emerald
	elseif result.outcome == "Token" then
		outText = "+1 TOKEN"
		topC, botC = MYTHIC_LIGHT, MYTHIC
		icon = UiIcons.MythicToken
	elseif result.gems then
		outText = `+{result.gems} GEMS`
		topC, botC = COLORS.SlateLight, COLORS.Slate
		icon = UiIcons.Gem
	else
		outText = "MAXED"
		topC, botC = COLORS.SlateLight, COLORS.Slate
	end

	outText = outcome or outText

	local strip = Instance.new("Frame")
	strip.Name = "OutcomeStrip"
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.Position = UDim2.fromScale(0.5, 0.88)
	strip.Size = UDim2.fromScale(0.76, 0.12)
	strip.BackgroundColor3 = COLORS.White
	strip.BorderSizePixel = 0
	strip.ZIndex = 6
	strip.Parent = slot
	SuperheroTheme.corner(strip, 3)
	if result.outcome == "Grade" and result.grade >= SummonConfig.MAX_GRADE then
		SuperheroTheme.styleHeroGrade(strip, result.grade)
	else
		SuperheroTheme.gradient(strip, topC, botC, 90)
	end
	SuperheroTheme.stroke(strip, COLORS.Ink, 1.6)

	if result.outcome == "Token" and result.gems and outcome == nil then
		tokenAndGems(strip, "+1", result.gems, 0.13, 0.53, 1.4, 7)
	elseif icon then
		-- Closer to its short words than to the token's longer ones.
		local at = if result.gems then 0.12 else 0.06
		local sign =
			SuperheroTheme.icon("Icon", icon, UDim2.fromScale(at, 0.5), UDim2.fromScale(0.22, 0.78), strip, true)
		sign.AnchorPoint = Vector2.new(0, 0.5)
		sign.ZIndex = 7
		SuperheroTheme.text(
			"Outcome",
			outText,
			COLORS.White,
			UDim2.fromScale(0.26, 0.08),
			UDim2.fromScale(0.70, 0.84),
			strip,
			{ strokeThickness = 1.4, zIndex = 7 }
		)
	else
		SuperheroTheme.text(
			"Outcome",
			outText,
			COLORS.White,
			UDim2.fromScale(0.06, 0.08),
			UDim2.fromScale(0.88, 0.84),
			strip,
			{ strokeThickness = 1.4, zIndex = 7 }
		)
	end

	return slot
end

SummonReveal.lineupSlot = buildLineupSlot

-- The card picture a result shows ("" without one).
local function cardOf(result: SummonResult): string
	local art = SpriteSheets.heroes[result.heroId]
	return if art then art.card.image else ""
end

-- Plays the full high-dopamine summon experience (x1, x10, or new-player free recruits).
function SummonReveal.play(layer: Frame, results: { SummonResult }, options: Options, onDone: () -> ())
	-- Every picture this reveal shows is asked for now, ahead of the background loading. The
	-- reveal waits for them only where they're about to show, out of one LOAD_BUDGET.
	local cards = table.create(#results)
	for _, result in results do
		table.insert(cards, cardOf(result))
	end
	AssetLoader.rush(REVEAL_ICONS)
	AssetLoader.rush(cards)
	local budget = LOAD_BUDGET
	-- A one-pixel, all but see-through copy of each card behind the backdrop. A loaded picture
	-- still has to be read into memory once it's on screen (0.3 s or so), and a label that's hidden,
	-- see-through or scaled to nothing never is (measured in Studio, 2026-12-21). With a copy on
	-- screen, the hero, its silhouette and the lineup show their pictures from their first frame.
	local warm: { [string]: ImageLabel } = {}

	local root = Instance.new("TextButton")
	root.Name = "Reveal"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ClipsDescendants = false
	root.ZIndex = 1
	root.Parent = layer

	for _, card in cards do
		if card ~= "" and warm[card] == nil then
			local copy = Instance.new("ImageLabel")
			copy.Name = "Warm"
			copy.BackgroundTransparency = 1
			copy.Size = UDim2.fromOffset(1, 1)
			copy.ImageTransparency = 0.99
			copy.Image = card
			copy.ZIndex = 0
			copy.Parent = root
			warm[card] = copy
		end
	end
	-- Waits, out of what's left of the budget, until these cards have loaded and their copies are on
	-- screen. Only the time added by waiting counts against the budget.
	local function waitFor(images: { string })
		local started = os.clock()
		local missing = AssetLoader.need(images, budget)
		budget = math.max(0, budget - (os.clock() - started))
		for _, image in images do
			local copy = warm[image]
			if copy and budget > 0 and not table.find(missing, image) then
				started = os.clock()
				AssetLoader.shown(copy, budget)
				budget = math.max(0, budget - (os.clock() - started))
			end
		end
	end

	local backdropFill = Instance.new("TextButton")
	backdropFill.Name = "BackdropFill"
	backdropFill.Text = ""
	backdropFill.AutoButtonColor = false
	backdropFill.BackgroundColor3 = COLORS.Ink
	backdropFill.BackgroundTransparency = 0.06
	backdropFill.BorderSizePixel = 0
	backdropFill.AnchorPoint = Vector2.new(0.5, 0.5)
	backdropFill.Position = UDim2.fromScale(0.5, 0.5)
	backdropFill.Size = UDim2.fromScale(3, 3)
	backdropFill.ZIndex = 0
	backdropFill.Parent = root

	-- Shakeable stage holds the portal, hero, VFX & comic impact banners
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundTransparency = 1
	stage.ZIndex = 2
	stage.Parent = root

	-- Supercharged 16-bit Cosmic Portal Vortex + Swirling Galaxy Nebula (kept & enhanced!)
	local vortexHolder = Instance.new("Frame")
	vortexHolder.Name = "CosmicBackdrop"
	vortexHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	vortexHolder.Position = UDim2.fromScale(PORTAL_CENTER.X, PORTAL_CENTER.Y)
	vortexHolder.Size = UDim2.fromScale(0.92, 0.92)
	vortexHolder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	vortexHolder.BackgroundTransparency = 1
	vortexHolder.ZIndex = 1
	vortexHolder.Parent = stage

	local vortexScale = Instance.new("UIScale")
	vortexScale.Parent = vortexHolder

	local vortexImg = Instance.new("ImageLabel")
	vortexImg.Name = "PortalBg"
	vortexImg.BackgroundTransparency = 1
	vortexImg.Image = UiIcons.PortalBg
	vortexImg.ImageTransparency = 0.20
	vortexImg.ResampleMode = Enum.ResamplerMode.Pixelated
	vortexImg.ScaleType = Enum.ScaleType.Crop
	vortexImg.Size = UDim2.fromScale(1, 1)
	vortexImg.ZIndex = 1
	vortexImg.Parent = vortexHolder
	local vortexCorner = Instance.new("UICorner")
	vortexCorner.CornerRadius = UDim.new(0.5, 0)
	vortexCorner.Parent = vortexImg

	local galaxyImg = Instance.new("ImageLabel")
	galaxyImg.Name = "GalaxyOverlay"
	galaxyImg.AnchorPoint = Vector2.new(0.5, 0.5)
	galaxyImg.Position = UDim2.fromScale(0.5, 0.5)
	galaxyImg.Size = UDim2.fromScale(1.22, 1.02)
	galaxyImg.BackgroundTransparency = 1
	galaxyImg.Image = UiIcons.SummonGalaxy
	galaxyImg.ImageTransparency = 0.34
	galaxyImg.ResampleMode = Enum.ResamplerMode.Pixelated
	galaxyImg.ScaleType = Enum.ScaleType.Fit
	galaxyImg.ZIndex = 2
	galaxyImg.Parent = vortexHolder

	-- Orbiting pixel stardust circling the cosmic portal
	local sparks: { Frame } = {}
	for idx = 1, ORBIT_SPARKS do
		local spark = Instance.new("Frame")
		spark.Name = `Spark{idx}`
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if idx % 3 == 0 then 7 elseif idx % 2 == 0 then 5 else 4
		spark.Size = UDim2.fromOffset(sz, sz)
		spark.BackgroundColor3 = if idx % 2 == 0 then COLORS.GoldLight else COLORS.CyanLight
		spark.BorderSizePixel = 0
		spark.ZIndex = 3
		spark.Parent = vortexHolder
		table.insert(sparks, spark)
	end

	-- Active hero ember particles & hover target driven cleanly by the single RenderStepped loop
	local activeHero: ImageLabel? = nil
	local activeEmbers: { { frame: Frame, baseX: number, speed: number, phase: number } } = {}
	local spotlightRings: { ImageLabel } = {}
	local shakeAmp = 0
	local shakeEnd = 0
	local sparkSpeed = 0.85
	local pulseAmp = 0.035
	local portalBaseScale = 1.0
	local startTime = os.clock()

	local function triggerShake(amplitude: number, duration: number)
		shakeAmp = math.max(shakeAmp, amplitude)
		shakeEnd = math.max(shakeEnd, os.clock() + duration)
	end

	local cinematic: (() -> ())? = nil
	local animating = RunService.RenderStepped:Connect(function()
		if cinematic then
			cinematic()
			return
		end
		local now = os.clock()
		local elapsed = now - startTime

		-- Portal breathing + swirling galaxy tilt + orbiting pixel stardust
		vortexScale.Scale = portalBaseScale + pulseAmp * math.sin(elapsed * 3.0)
		galaxyImg.Rotation = math.sin(elapsed * 0.9) * 9
		for idx, spark in sparks do
			local angle = elapsed * sparkSpeed + (idx - 1) * (math.pi * 2 / ORBIT_SPARKS)
			local radius = 0.36 + 0.09 * math.sin(elapsed * 2.1 + idx)
			spark.Position = UDim2.fromScale(0.5 + math.cos(angle) * radius, 0.5 + math.sin(angle) * radius)
			spark.BackgroundTransparency = 0.14 + 0.55 * (0.5 + 0.5 * math.sin(elapsed * 5.0 + idx))
		end

		-- Gentle heroic hover on the revealed character + rising pixel energy embers behind them
		if activeHero and activeHero.Parent then
			activeHero.Position =
				UDim2.fromScale(PORTAL_CENTER.X, PORTAL_CENTER.Y - 0.015 + math.sin(elapsed * 2.8) * 0.011)
		end
		for idx, ember in activeEmbers do
			if ember.frame.Parent then
				local p = (elapsed * ember.speed + ember.phase) % 1
				local sx = ember.baseX + math.sin(elapsed * 3.2 + idx) * 0.025
				ember.frame.Position = UDim2.fromScale(sx, 0.68 - p * 0.46)
				ember.frame.BackgroundTransparency = if p < 0.15
					then 1 - p / 0.15
					elseif p > 0.72 then (p - 0.72) / 0.28
					else 0.10
			end
		end

		-- Slowly rotate Legendary/Mythic spotlight rings in the x10 summary lineup
		for idx, ring in spotlightRings do
			if ring.Parent then
				ring.Rotation = (elapsed * 36 + idx * 45) % 360
			end
		end

		-- Punchy decaying camera shake on charge-up & portal detonation
		if now < shakeEnd then
			local remain = math.clamp((shakeEnd - now) / 0.35, 0, 1)
			local mag = shakeAmp * remain
			stage.Position = UDim2.new(0.5, (math.random() * 2 - 1) * mag, 0.5, (math.random() * 2 - 1) * mag)
		else
			shakeAmp = 0
			stage.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)

	local function setPortalMood(tint: Color3, intense: boolean, scaleTarget: number?)
		vortexImg.ImageColor3 = tint
		galaxyImg.ImageColor3 = tint:Lerp(COLORS.White, 0.25)
		vortexImg.ImageTransparency = if intense then 0.05 else 0.24
		galaxyImg.ImageTransparency = if intense then 0.12 else 0.34
		sparkSpeed = if intense then 2.4 else 0.9
		pulseAmp = if intense then 0.085 else 0.035
		portalBaseScale = scaleTarget or (if intense then 1.12 else 1.0)
		for idx, spark in sparks do
			spark.BackgroundColor3 = if intense
				then (if idx % 2 == 0 then tint else COLORS.White)
				else (if idx % 2 == 0 then COLORS.GoldLight else COLORS.CyanLight)
		end
	end

	-- Top title + bottom tap prompt + chunky 9-slice SKIP ROLL button
	local title = SuperheroTheme.text(
		"Title",
		options.title,
		COLORS.GoldLight,
		UDim2.fromScale(0.5, 0.022),
		UDim2.fromScale(0.56, 0.068),
		root,
		{ strokeThickness = 2.6, zIndex = 12 }
	)
	title.AnchorPoint = Vector2.new(0.5, 0)

	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.5, 0.935),
		UDim2.fromScale(0.54, 0.044),
		root,
		{ strokeThickness = 1.6, zIndex = 12 }
	)
	hint.AnchorPoint = Vector2.new(0.5, 0)

	local tapped = Instance.new("BindableEvent")
	local skipped = options.skip or #results == 0
	local waitingForTap = false

	local canSkip = options.canSkip == true
	local skipPass = options.skipPass
	local skipPalette = SuperheroTheme.BUTTONS.Cyan
	local lockedPalette: SuperheroTheme.ButtonPalette = {
		top = COLORS.PurpleLight,
		mid = COLORS.Purple,
		deep = COLORS.PurpleDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Purple,
	}
	local skipButton = SuperheroTheme.arcadeButton({
		name = "Skip",
		text = "SKIP ROLL",
		position = UDim2.fromScale(0.975, 0.026),
		size = UDim2.fromScale(0.17, 0.068),
		anchor = Vector2.new(1, 0),
		parent = root,
		palette = if canSkip then skipPalette else lockedPalette,
		icon = if canSkip then nil else UiIcons.Lock,
		zIndex = 14,
	})
	local offersSkip = canSkip or skipPass ~= nil
	skipButton.root.Visible = offersSkip and not skipped
	-- The button of this reveal the purchase was opened from.
	local buying: ("Skip" | "Hide")? = nil
	skipButton.root.Activated:Connect(function()
		if not canSkip then
			SoundPlayer.play("ui_click")
			if skipPass then
				buying = "Skip"
				skipPass.buy()
			end
			return
		end
		SoundPlayer.play("ui_tab")
		skipped = true
		tapped:Fire()
	end)
	local function onTap()
		if waitingForTap then
			SoundPlayer.play("ui_click")
			tapped:Fire()
		end
	end
	root.Activated:Connect(onTap)
	backdropFill.Activated:Connect(onTap)

	-- AUTO RECRUIT: CANCEL AUTO takes the top-right corner and SKIP ROLL moves under it.
	local auto = options.auto == true
	local cancelAuto = SuperheroTheme.arcadeButton({
		name = "CancelAuto",
		text = "CANCEL AUTO",
		position = UDim2.fromScale(0.975, 0.026),
		size = UDim2.fromScale(0.17, 0.068),
		anchor = Vector2.new(1, 0),
		parent = root,
		palette = {
			top = Color3.fromRGB(255, 110, 116),
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Crimson,
		},
		zIndex = 14,
	})
	cancelAuto.root.Visible = auto
	-- HIDE AUTO: the reveal closes, and AUTO RECRUIT goes on without one.
	local onHide = options.onHide
	local hiding = false
	-- The lineup is up, so hiding ends the reveal at once.
	local lineup = false
	local hideButton = SuperheroTheme.arcadeButton({
		name = "HideAuto",
		text = "HIDE AUTO",
		position = UDim2.fromScale(0.975, 0.892),
		size = UDim2.fromScale(0.17, 0.084),
		anchor = Vector2.new(1, 0),
		parent = root,
		palette = if canSkip then skipPalette else lockedPalette,
		icon = if canSkip then nil else UiIcons.Lock,
		zIndex = 14,
	})
	-- `free`: nothing plays that can't be skipped.
	local function offerHide(free: boolean)
		hideButton.root.Visible = free and auto and not hiding and onHide ~= nil
	end
	offerHide(true)
	if auto then
		skipButton.root.Position = UDim2.fromScale(0.975, 0.106)
	end
	cancelAuto.root.Activated:Connect(function()
		if not auto then
			return
		end
		SoundPlayer.play("ui_toggle_off")
		auto = false
		if lineup or #results == 1 then
			cancelAuto.root.Visible = false
			skipButton.root.Position = UDim2.fromScale(0.975, 0.026)
		else
			-- The heroes go on opening, so it says the tap worked.
			cancelAuto.setText("STOPPING...")
			cancelAuto.setPalette(SuperheroTheme.BUTTONS.Disabled)
		end
		offerHide(false)
		local cancelled = options.onCancelAuto
		if cancelled then
			cancelled()
		end
	end)

	local finished = false
	-- In an AUTO RECRUIT a wait for a tap also ends by itself after `seconds`, even once it's cancelled: then
	-- only a recruit of one waits, as it has nothing left to open.
	local waits = 0
	local function autoAdvance(seconds: number)
		waits += 1
		local this = waits
		task.delay(seconds, function()
			local goesOn = auto or (options.auto == true and #results > 1)
			if goesOn and not finished and waitingForTap and waits == this then
				tapped:Fire()
			end
		end)
	end
	local function finish()
		if finished then
			return
		end
		finished = true
		animating:Disconnect()
		tapped:Destroy()
		root:Destroy()
		onDone()
	end

	local function hide()
		if hiding or finished or not auto or onHide == nil then
			return
		end
		hiding = true
		skipped = true
		offerHide(false)
		skipButton.root.Visible = false
		onHide()
		if lineup then
			finish()
		elseif waitingForTap and cinematic == nil then
			tapped:Fire()
		end
	end
	hideButton.root.Activated:Connect(function()
		if canSkip then
			SoundPlayer.play("ui_toggle_on")
			hide()
		elseif skipPass then
			SoundPlayer.play("ui_click")
			buying = "Hide"
			skipPass.buy()
		end
	end)

	-- Watches for the pass while SKIP ROLL and HIDE AUTO are locked: they unlock, and the one it was bought
	-- from does its thing at once (never over a Secret or Divine cinematic).
	if skipPass and not canSkip and not skipped then
		task.spawn(function()
			while not finished and not skipPass.owned() do
				task.wait(0.2)
			end
			if finished then
				return
			end
			canSkip = true
			skipButton.setPalette(skipPalette)
			skipButton.setIcon("")
			hideButton.setPalette(skipPalette)
			hideButton.setIcon("")
			if buying == "Hide" then
				hide()
			elseif buying then
				skipped = true
				skipButton.root.Visible = false
				if waitingForTap and cinematic == nil then
					tapped:Fire()
				end
			end
		end)
	end

	-- x10 summary screen: NO rectangular cards — 10 standing pixel heroes over cosmic halos!
	local function showResults()
		if options.starter or hiding then
			finish()
			return
		end
		skipButton.root.Visible = false
		-- The lineup pops in all at once, so it waits for every picture first (the hero-by-hero
		-- reveal is skipped on SKIP, so its waits may not have run).
		waitFor(cards)
		if finished then
			return
		elseif hiding then
			finish()
			return
		end
		lineup = true
		-- Cancelled while the heroes opened: it has stopped now.
		cancelAuto.root.Visible = auto
		title.Visible = true
		hint.Text = ""
		activeHero = nil
		table.clear(activeEmbers)
		table.clear(spotlightRings)
		setPortalMood(Color3.fromRGB(205, 180, 255), false, 0.95)

		local count = #results
		-- An x50 gets a grid of 10 a row with smaller slots, to fit the screen.
		local perRow = if count > 10 then 10 else RESULT_COLUMNS
		local columns = math.min(count, perRow)
		local rows = math.ceil(count / perRow)
		local small = count > 10
		local slotW = if small then 0.088 else 0.175
		local slotH = if small then 0.142 else 0.365
		local colGap = if small then 0.006 else 0.014
		local rowGap = if small then 0.012 else 0.032
		local top = 0.485 - (rows * slotH + (rows - 1) * rowGap) / 2

		for index, result in results do
			local column = (index - 1) % perRow
			local row = (index - 1) // perRow
			local inRow = math.min(columns, count - row * perRow)
			local rowWidth = inRow * slotW + (inRow - 1) * colGap
			local x = 0.5 - rowWidth / 2 + column * (slotW + colGap) + slotW / 2
			local y = top + row * (slotH + rowGap) + slotH / 2
			local slot =
				buildLineupSlot(stage, UDim2.fromScale(x, y), UDim2.fromScale(slotW, slotH), result, spotlightRings)
			local delay = (index - 1) * (if small then 0.02 else 0.055)
			popScale(slot, 0.24, delay, 0, 1)
			local rarity = HeroDefinitions[result.heroId].look
			task.delay(delay, function()
				if stage.Parent then
					SoundPlayer.play("reveal_summary_pop", {
						pitch = 0.94 + (index - 1) * 0.03,
						volume = if BIG_RARITIES[rarity] then 1.15 else 0.9,
					})
				end
			end)
			if BIG_RARITIES[rarity] then
				local rarityColor = COLORS.Rarity[rarity] or COLORS.Gold
				task.delay(delay + 0.05, function()
					if stage.Parent then
						spawnShockwave(stage, Vector2.new(x, y - 0.03), rarityColor, 0.05, 0.32, 0.42, 0, 7)
						SoundPlayer.play("reveal_star_pop", { pitch = 1.15 })
					end
				end)
			end
		end

		local ok = SuperheroTheme.arcadeButton({
			name = "Ok",
			text = "COLLECT!",
			position = UDim2.fromScale(0.5, 0.892),
			size = UDim2.fromScale(0.21, 0.084),
			anchor = Vector2.new(0.5, 0),
			parent = root,
			palette = SuperheroTheme.BUTTONS.Green,
			zIndex = 14,
		})
		popScale(ok.root, 0.22, math.min(count * 0.05, 0.45), 0.7, 1)
		local collecting = false
		local function collect()
			if collecting or finished then
				return
			end
			collecting = true
			SoundPlayer.play("reveal_collect")
			finish()
		end
		ok.root.Activated:Connect(collect)
		-- AUTO RECRUIT collects by itself after a countdown (CANCEL AUTO stops it).
		task.spawn(function()
			for left = AUTO_SUMMARY, 1, -1 do
				if not auto or finished or collecting then
					break
				end
				ok.setText(`COLLECT! ({left})`)
				task.wait(1)
			end
			if finished or collecting then
				return
			elseif auto then
				collect()
			else
				ok.setText("COLLECT!")
			end
		end)
	end

	-- `opening`: seconds until the hero has fully opened, which AUTO RECRUIT waits for first.
	local function waitForNext(index: number, opening: number)
		local tap = if index == #results then "TAP TO CONTINUE" else "TAP FOR NEXT HERO"
		hint.Text = if #results == 1 then tap else `{index} / {#results}   •   {tap}`
		-- A single recruit that has landed has nothing left to skip.
		if canSkip and #results == 1 then
			skipButton.root.Visible = false
		end
		waitingForTap = true
		autoAdvance(opening + AUTO_HOLD)
		tapped.Event:Wait()
		waitingForTap = false
	end

	-- Full-screen character-by-character cosmic portal detonation reveal!
	task.spawn(function()
		for index, result in results do
			-- SKIP (the pass or the button) passes over the other heroes, but Secret and Divine
			-- pulls (sealed items) always play their cinematic.
			if skipped and result.outcome ~= "Item" then
				continue
			end
			local def = HeroDefinitions[result.heroId]
			local rarity = def.look
			local tier = RARITY_TIER[rarity] or 1
			local big = BIG_RARITIES[rarity] == true
			local rarityColor = COLORS.Rarity[rarity] or COLORS.White

			title.Visible = false
			hint.Text = if #results > 1 then `{index} / {#results}` else ""

			-- Container for everything spawned during this single hero reveal
			local beat = Instance.new("Frame")
			beat.Name = "RevealBeat"
			beat.BackgroundTransparency = 1
			beat.Size = UDim2.fromScale(1, 1)
			beat.ZIndex = 4
			beat.Parent = stage

			-- Secret+ rolls arrive as sealed hero items. Redeeming one from the bag
			-- has its own New / Grade result and shouldn't replay the cinematic.
			if result.outcome == "Item" then
				-- Unskippable: no SKIP ROLL or HIDE AUTO while it plays, and a tap only moves on once it's done.
				skipButton.root.Visible = false
				offerHide(false)
				hint.Text = ""
				stage.Position = UDim2.fromScale(0.5, 0.5)
				local reveal = if rarity == "Divine" then DivineReveal else SecretReveal
				local draw = reveal.create(beat, result.heroId)
				local releaseAudio = SoundPlayer.focusReveal(beat)
				local started = os.clock()
				local ready = draw(0)
				cinematic = function()
					ready = draw(os.clock() - started)
				end
				repeat
					RunService.RenderStepped:Wait()
				until ready
				local shown = options.onCinematicShown
				if shown then
					shown()
				end
				waitForNext(index, 0)
				cinematic = nil
				releaseAudio()
				beat:Destroy()
				if #results == 1 and not skipped then
					finish()
					return
				end
				skipButton.root.Visible = offersSkip and not skipped and index < #results
				offerHide(true)
				continue
			end

			-- === PHASE 1: DIMENSIONAL RIFT CHARGE-UP & RARITY ESCALATION ===
			local orb = SuperheroTheme.icon(
				"PortalCore",
				UiIcons.Summon,
				UDim2.fromScale(PORTAL_CENTER.X, PORTAL_CENTER.Y),
				UDim2.fromScale(0.18, 0.18),
				beat,
				true
			)
			orb.AnchorPoint = Vector2.new(0.5, 0.5)
			orb.SizeConstraint = Enum.SizeConstraint.RelativeYY
			orb.ZIndex = 6
			popScale(orb, 0.18, 0, 0.2, 1)

			-- Tier 1: Rare Cyan Rift pull-in
			SoundPlayer.play("summon_charge_rare", { force = true })
			setPortalMood(COLORS.Rarity.Rare, false, 0.92)
			spawnConvergence(beat, PORTAL_CENTER, COLORS.Rarity.Rare, 0.30, 5)
			TweenService:Create(orb, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromScale(0.24, 0.24),
			}):Play()
			task.wait(0.32)
			-- This hero's picture shows next (as a silhouette for the big ones): the charge holds
			-- here until it has loaded, out of the reveal's budget.
			waitFor({ cards[index] })

			-- Tier 2+: Escalate to Electric Violet (Epic) with shockwave snap!
			if tier >= 2 and not skipped then
				SoundPlayer.play("summon_charge_epic", { force = true })
				setPortalMood(COLORS.Rarity.Epic, true, 1.06)
				triggerShake(6, 0.24)
				spawnShockwave(beat, PORTAL_CENTER, COLORS.Rarity.Epic, 0.10, 0.72, 0.32, 12, 7)
				spawnConvergence(beat, PORTAL_CENTER, COLORS.Rarity.Epic, 0.26, 5)
				TweenService:Create(orb, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.fromScale(0.30, 0.30),
				}):Play()
				task.wait(0.30)
			end

			-- Tier 3+: LEGENDARY / MYTHIC FAKE-OUT SURGE + DARK SILHOUETTE TEASER!!
			if big and not skipped then
				SoundPlayer.play("summon_charge_big", { force = true })
				SoundPlayer.play("summon_incoming_alert", { force = true })
				setPortalMood(rarityColor, true, 1.24)
				triggerShake(15, 0.58)
				spawnShockwave(beat, PORTAL_CENTER, rarityColor, 0.12, 1.05, 0.36, -15, 7)
				spawnConvergence(beat, PORTAL_CENTER, rarityColor, 0.36, 5)
				TweenService:Create(orb, TweenInfo.new(0.40, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Size = UDim2.fromScale(0.38, 0.38),
					ImageColor3 = rarityColor:Lerp(COLORS.White, 0.4),
				}):Play()

				-- Dramatic hero silhouette flickering inside the blazing golden/crimson rift!
				local silhouette = MenuKit.portrait(
					"Silhouette",
					UDim2.fromScale(PORTAL_CENTER.X, PORTAL_CENTER.Y - 0.01),
					UDim2.fromScale(HERO_SIZE.X * 0.88, HERO_SIZE.Y * 0.88),
					beat,
					false
				)
				silhouette.AnchorPoint = Vector2.new(0.5, 0.5)
				silhouette.SizeConstraint = Enum.SizeConstraint.RelativeYY
				silhouette.ImageColor3 = COLORS.Ink
				silhouette.ImageTransparency = 0.20
				silhouette.ZIndex = 7
				MenuKit.showArt(silhouette, result.heroId, true, true)
				popScale(silhouette, 0.24, 0, 0.6, 1)

				-- Comic incoming alert banner!
				local alert = SuperheroTheme.text(
					"IncomingAlert",
					INCOMING_ALERTS[rarity] or INCOMING_ALERTS.Legendary,
					rarityColor:Lerp(COLORS.White, 0.2),
					UDim2.fromScale(0.5, 0.14),
					UDim2.fromScale(0.68, 0.085),
					beat,
					{ strokeThickness = 3, zIndex = 9 }
				)
				alert.AnchorPoint = Vector2.new(0.5, 0.5)
				popScale(alert, 0.18, 0, 0.4, 1.05)

				task.wait(0.46)
				silhouette:Destroy()
				alert:Destroy()
			end

			if skipped then
				beat:Destroy()
				continue
			end

			-- === PHASE 2: PORTAL DETONATION & FULL-BODY HERO LANDING (NO CARD!) ===
			orb:Destroy()
			SoundPlayer.playSummonBurst(rarity)
			setPortalMood(rarityColor, big, if big then 1.16 else 1.02)
			triggerShake(if big then 20 else 9, if big then 0.42 else 0.24)

			-- Full-screen rarity detonation flash
			local flash = Instance.new("Frame")
			flash.Name = "DetonateFlash"
			flash.BackgroundColor3 = if big then COLORS.White else rarityColor:Lerp(COLORS.White, 0.55)
			flash.BackgroundTransparency = if big then 0.04 else 0.25
			flash.BorderSizePixel = 0
			flash.AnchorPoint = Vector2.new(0.5, 0.5)
			flash.Position = UDim2.fromScale(0.5, 0.5)
			flash.Size = UDim2.fromScale(3, 3)
			flash.ZIndex = 15
			flash.Parent = root
			TweenService:Create(flash, TweenInfo.new(if big then 0.52 else 0.34, Enum.EasingStyle.Quad), {
				BackgroundColor3 = rarityColor,
				BackgroundTransparency = 1,
			}):Play()
			task.delay(0.56, function()
				if flash.Parent then
					flash:Destroy()
				end
			end)

			-- Dual jagged pixel shockwave blasts + 24-shard radial pixel explosion!
			spawnShockwave(beat, PORTAL_CENTER, COLORS.White, 0.14, if big then 1.85 else 1.35, 0.44, 0, 8)
			task.delay(0.06, function()
				if beat.Parent then
					spawnShockwave(beat, PORTAL_CENTER, rarityColor, 0.12, if big then 2.05 else 1.50, 0.52, 24, 7)
				end
			end)
			spawnExplosion(beat, PORTAL_CENTER, def.color, rarityColor, big, 8)

			-- Tilted Comic Ult Impact Banner slamming behind the character!
			buildImpactBanner(beat, def.color, rarityColor, big)

			-- Continuous rising pixel energy embers behind the hero
			table.clear(activeEmbers)
			for eIdx = 1, HERO_EMBERS do
				local ember = Instance.new("Frame")
				ember.Name = `Ember{eIdx}`
				ember.AnchorPoint = Vector2.new(0.5, 0.5)
				local sz = if eIdx % 3 == 0 then 6 else 4
				ember.Size = UDim2.fromOffset(sz, sz)
				ember.BackgroundColor3 = if eIdx % 2 == 0
					then COLORS.GoldLight
					else rarityColor:Lerp(COLORS.White, 0.35)
				ember.BorderSizePixel = 0
				ember.ZIndex = 5
				ember.Parent = beat
				table.insert(activeEmbers, {
					frame = ember,
					baseX = 0.37 + ((eIdx - 0.5) / HERO_EMBERS) * 0.26,
					speed = 0.36 + (eIdx % 4) * 0.11,
					phase = (eIdx * 0.17) % 1,
				})
			end

			-- Luminous soft hero-color aura glow directly behind the character silhouette
			local heroAura = Instance.new("ImageLabel")
			heroAura.Name = "HeroAura"
			heroAura.AnchorPoint = Vector2.new(0.5, 0.5)
			heroAura.Position = UDim2.fromScale(PORTAL_CENTER.X, PORTAL_CENTER.Y - 0.01)
			heroAura.Size = UDim2.fromScale(0.60, 0.60)
			heroAura.SizeConstraint = Enum.SizeConstraint.RelativeYY
			heroAura.BackgroundTransparency = 1
			heroAura.Image = UiIcons.SummonGalaxy
			heroAura.ImageColor3 = rarityColor:Lerp(COLORS.White, 0.25)
			heroAura.ImageTransparency = if big then 0.08 else 0.24
			heroAura.ResampleMode = Enum.ResamplerMode.Pixelated
			heroAura.ScaleType = Enum.ScaleType.Fit
			heroAura.ZIndex = 5
			heroAura.Parent = beat
			popScale(heroAura, 0.28, 0, 0.25, 1)

			-- THE FULL-BODY PIXEL HERO BURSTING FREE (ZERO CARD BOX!)
			local heroImg = MenuKit.portrait(
				"HeroArt",
				UDim2.fromScale(PORTAL_CENTER.X, PORTAL_CENTER.Y - 0.015),
				UDim2.fromScale(HERO_SIZE.X, HERO_SIZE.Y),
				beat,
				false
			)
			heroImg.AnchorPoint = Vector2.new(0.5, 0.5)
			heroImg.SizeConstraint = Enum.SizeConstraint.RelativeYY
			heroImg.ZIndex = 7
			MenuKit.showArt(heroImg, result.heroId, true, true)
			popScale(heroImg, 0.30, 0, 0.14, 1)
			activeHero = heroImg

			-- === PHASE 3: STAGGERED DOPAMINE CALLOUTS & PIXEL STAR CASCADE ===
			-- Top Rarity Stamp (tilted comic punch!)
			local rarityText = RARITY_STAMPS[rarity] or RARITY_STAMPS.Rare
			local rarityCallout = SuperheroTheme.text(
				"RarityCallout",
				rarityText,
				rarityColor:Lerp(COLORS.White, 0.18),
				UDim2.fromScale(0.5, 0.075),
				UDim2.fromScale(0.46, if big then 0.095 else 0.075),
				beat,
				{ strokeThickness = 3.2, zIndex = 10 }
			)
			rarityCallout.AnchorPoint = Vector2.new(0.5, 0.5)
			rarityCallout.Rotation = -3
			popScale(rarityCallout, 0.24, 0.04, 0.2, 1)

			-- Crisp Pixel Stars cascading in ONE BY ONE right beneath the rarity callout!
			local starCount = HeroStats.STARS[rarity] or 3
			local starsRow = Instance.new("Frame")
			starsRow.Name = "StarsRow"
			starsRow.AnchorPoint = Vector2.new(0.5, 0.5)
			starsRow.Position = UDim2.fromScale(0.5, 0.155)
			starsRow.Size = UDim2.fromScale(0.32, 0.062)
			starsRow.BackgroundTransparency = 1
			starsRow.ZIndex = 10
			starsRow.Parent = beat

			local starsLayout = Instance.new("UIListLayout")
			starsLayout.FillDirection = Enum.FillDirection.Horizontal
			starsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			starsLayout.Padding = UDim.new(0, 6)
			starsLayout.Parent = starsRow

			for sIdx = 1, starCount do
				local star = SuperheroTheme.icon(
					`Star{sIdx}`,
					UiIcons.Star,
					UDim2.new(),
					UDim2.fromScale(0.14, 0.95),
					starsRow,
					true
				)
				MenuKit.configureStar(star, rarity, 0.14)
				star.ZIndex = 11
				local starDelay = 0.08 + (sIdx - 1) * 0.065
				popScale(star, 0.22, starDelay, 0, 1)
				task.delay(starDelay, function()
					if beat.Parent then
						SoundPlayer.playStar(sIdx, false)
					end
				end)
			end

			-- Massive Superhero Name below the hero's feet
			local nameLabel = SuperheroTheme.text(
				"HeroName",
				string.upper(def.name),
				COLORS.White,
				UDim2.fromScale(0.5, 0.705),
				UDim2.fromScale(0.64, 0.088),
				beat,
				{ strokeThickness = 3.2, zIndex = 10 }
			)
			nameLabel.AnchorPoint = Vector2.new(0.5, 0.5)
			popScale(nameLabel, 0.22, 0.08, 0.5, 1)

			-- Compact Role + Ultimate Subtitle pill
			local subRow = Instance.new("Frame")
			subRow.Name = "SubInfo"
			subRow.AnchorPoint = Vector2.new(0.5, 0.5)
			subRow.Position = UDim2.fromScale(0.5, 0.768)
			subRow.Size = UDim2.fromScale(0.46, 0.044)
			subRow.BackgroundTransparency = 1
			subRow.ZIndex = 10
			subRow.Parent = beat

			local subText = SuperheroTheme.text(
				"RoleUlt",
				`{string.upper(def.role)}  •  ULT: {string.upper(def.ultimate.name)}`,
				COLORS.OffWhite,
				UDim2.fromScale(0, 0),
				UDim2.fromScale(1, 1),
				subRow,
				{ strokeThickness = 1.6, zIndex = 10 }
			)
			subText.TextColor3 = rarityColor:Lerp(COLORS.White, 0.55)
			popScale(subRow, 0.20, 0.14, 0.6, 1)

			-- Explosive Comic Outcome Stamp (NEW HERO! / GRADE +N / +1 TOKEN +N gems / MAXED! +N GEMS)
			local badgeText: string
			local topCol: Color3
			local midCol: Color3
			local botCol: Color3
			local badgeIcon: string? = nil
			if result.outcome == "Item" then
				badgeText = "BAG > HEROES"
				topCol, midCol, botCol = COLORS.CyanLight, COLORS.Cobalt, COLORS.CobaltDeep
			elseif result.outcome == "New" then
				badgeText = "NEW HERO!"
				topCol, midCol, botCol = COLORS.GoldLight, COLORS.Gold, COLORS.AmberDeep
			elseif result.outcome == "Grade" then
				badgeText = `GRADE +{result.grade}!`
				topCol, midCol, botCol = COLORS.EmeraldLight, COLORS.Emerald, COLORS.EmeraldDeep
			elseif result.outcome == "Token" then
				badgeText = "+1 MYTHIC TOKEN"
				topCol, midCol, botCol = MYTHIC_LIGHT, MYTHIC, MYTHIC_DEEP
				badgeIcon = UiIcons.MythicToken
			elseif result.gems then
				badgeText = `MAXED! +{result.gems} GEMS`
				topCol, midCol, botCol = COLORS.SlateLight, COLORS.Slate, COLORS.SlateDeep
				badgeIcon = UiIcons.Gem
			else
				badgeText = "MAXED"
				topCol, midCol, botCol = COLORS.SlateLight, COLORS.Slate, COLORS.SlateDeep
			end

			local outcomeBadge = Instance.new("Frame")
			outcomeBadge.Name = "OutcomeBadge"
			outcomeBadge.AnchorPoint = Vector2.new(0.5, 0.5)
			outcomeBadge.Position = UDim2.fromScale(0.5, 0.848)
			outcomeBadge.Size = UDim2.fromScale(0.26, 0.078)
			outcomeBadge.Rotation = -2
			outcomeBadge.BackgroundColor3 = COLORS.White
			outcomeBadge.BorderSizePixel = 0
			outcomeBadge.ZIndex = 11
			outcomeBadge.Parent = beat
			SuperheroTheme.corner(outcomeBadge, 4)
			if result.outcome == "Grade" and result.grade >= SummonConfig.MAX_GRADE then
				SuperheroTheme.styleHeroGrade(outcomeBadge, result.grade)
			else
				SuperheroTheme.triGradient(outcomeBadge, topCol, midCol, botCol)
			end
			SuperheroTheme.stroke(outcomeBadge, COLORS.Ink, 2.6)

			if result.outcome == "Token" and result.gems then
				tokenAndGems(outcomeBadge, "+1 TOKEN", result.gems, 0.03, 0.66, 2.0, 12)
			elseif badgeIcon then
				local stamp = SuperheroTheme.icon(
					"Icon",
					badgeIcon,
					UDim2.fromScale(0.08, 0.5),
					UDim2.fromScale(0.20, 0.72),
					outcomeBadge,
					true
				)
				stamp.AnchorPoint = Vector2.new(0, 0.5)
				stamp.ZIndex = 12
				SuperheroTheme.text(
					"Text",
					badgeText,
					COLORS.White,
					UDim2.fromScale(0.27, 0.10),
					UDim2.fromScale(0.67, 0.80),
					outcomeBadge,
					{ strokeThickness = 2.0, zIndex = 12 }
				)
			else
				SuperheroTheme.text(
					"Text",
					badgeText,
					COLORS.White,
					UDim2.fromScale(0.06, 0.10),
					UDim2.fromScale(0.88, 0.80),
					outcomeBadge,
					{ strokeThickness = 2.2, zIndex = 12 }
				)
			end
			popScale(outcomeBadge, 0.24, 0.18, 0.2, 1)
			task.delay(0.18, function()
				if beat.Parent then
					if result.outcome == "New" or result.outcome == "Item" then
						SoundPlayer.play("reveal_outcome_new")
					elseif result.outcome == "Grade" or result.outcome == "Token" then
						SoundPlayer.play("reveal_outcome_grade")
					elseif result.gems then
						SoundPlayer.play("prog_gems_clink")
					end
				end
			end)

			-- Optional Pity Guaranteed Stamp beside the hero!
			if result.pity then
				local pityBadge = Instance.new("Frame")
				pityBadge.Name = "PityBadge"
				pityBadge.AnchorPoint = Vector2.new(0.5, 0.5)
				pityBadge.Position = UDim2.fromScale(0.74, 0.24)
				pityBadge.Size = UDim2.fromScale(0.20, 0.058)
				pityBadge.Rotation = 6
				pityBadge.BackgroundColor3 = COLORS.White
				pityBadge.BorderSizePixel = 0
				pityBadge.ZIndex = 11
				pityBadge.Parent = beat
				SuperheroTheme.corner(pityBadge, 4)
				SuperheroTheme.triGradient(pityBadge, COLORS.GoldLight, COLORS.Gold, COLORS.AmberDeep)
				SuperheroTheme.stroke(pityBadge, COLORS.Ink, 2)
				SuperheroTheme.text(
					"Label",
					"GUARANTEED!",
					COLORS.White,
					UDim2.fromScale(0.06, 0.10),
					UDim2.fromScale(0.88, 0.80),
					pityBadge,
					{ strokeThickness = 1.6, zIndex = 12 }
				)
				popScale(pityBadge, 0.22, 0.20, 0.2, 1)
				task.delay(0.20, function()
					if beat.Parent then
						SoundPlayer.play("reveal_pity_stamp")
					end
				end)
			end

			task.wait(0.28)
			if skipped then
				-- On to the rest: a Secret or Divine pull further on still plays.
				activeHero = nil
				table.clear(activeEmbers)
				beat:Destroy()
				continue
			end

			-- The outcome badge or the last star is the last to pop in.
			local opened = math.max(0.18 + 0.24, 0.08 + (starCount - 1) * 0.065 + 0.22)
			waitForNext(index, opened - 0.28)

			activeHero = nil
			table.clear(activeEmbers)
			beat:Destroy()
			if #results == 1 and not skipped then
				finish()
				return
			end
		end

		if not finished then
			showResults()
		end
	end)
end

return SummonReveal
