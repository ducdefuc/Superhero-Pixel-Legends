--!strict
-- Animated Comic-Tech Energy Altar & tiered hit VFX for the EMBLEMS roll stage.
-- Replaces the flat circle behind the emblem with a layered rotating galaxy vortex, comic sunburst,
-- counter-rotating pixel diamond runes, and orbiting motes (SecretStars for Secret emblems).
-- Escalates landing effects from crisp Rare/Epic pops -> Legendary beam -> 100x Mythic Supernova
-- comic cut-in -> full-modal Reality-Shattering Black & Neon-Purple Secret Void Event.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

local COLORS = SuperheroTheme.COLORS

type RarityTheme = {
	vortex: Color3,
	vortexAlpha: number,
	sunburst: Color3,
	sunburstAlpha: number,
	outerRune: Color3,
	innerRune: Color3,
	mote: Color3,
	moteAlpha: number,
	sparkPalette: { Color3 },
	useSecretStars: boolean,
	voidCore: boolean,
}

local EMPTY_THEME: RarityTheme = {
	vortex = Color3.fromRGB(72, 118, 190),
	vortexAlpha = 0.72,
	sunburst = Color3.fromRGB(96, 152, 232),
	sunburstAlpha = 0.84,
	outerRune = Color3.fromRGB(82, 128, 198),
	innerRune = Color3.fromRGB(58, 92, 154),
	mote = COLORS.CyanLight,
	moteAlpha = 1,
	sparkPalette = { COLORS.CyanLight, COLORS.White },
	useSecretStars = false,
	voidCore = false,
}

local THEMES: { [string]: RarityTheme } = {
	Rare = {
		vortex = Color3.fromRGB(56, 174, 255),
		vortexAlpha = 0.34,
		sunburst = Color3.fromRGB(132, 224, 255),
		sunburstAlpha = 0.54,
		outerRune = Color3.fromRGB(86, 194, 255),
		innerRune = Color3.fromRGB(172, 236, 255),
		mote = COLORS.CyanLight,
		moteAlpha = 0.28,
		sparkPalette = { Color3.fromRGB(78, 192, 255), COLORS.CyanLight, COLORS.White },
		useSecretStars = false,
		voidCore = false,
	},
	Epic = {
		vortex = Color3.fromRGB(186, 82, 255),
		vortexAlpha = 0.28,
		sunburst = Color3.fromRGB(224, 154, 255),
		sunburstAlpha = 0.48,
		outerRune = Color3.fromRGB(198, 102, 255),
		innerRune = Color3.fromRGB(238, 180, 255),
		mote = Color3.fromRGB(224, 154, 255),
		moteAlpha = 0.20,
		sparkPalette = { Color3.fromRGB(196, 92, 255), Color3.fromRGB(236, 168, 255), COLORS.White },
		useSecretStars = false,
		voidCore = false,
	},
	Legendary = {
		vortex = Color3.fromRGB(255, 184, 38),
		vortexAlpha = 0.22,
		sunburst = Color3.fromRGB(255, 234, 128),
		sunburstAlpha = 0.38,
		outerRune = COLORS.GoldLight,
		innerRune = COLORS.Amber,
		mote = COLORS.GoldLight,
		moteAlpha = 0.14,
		sparkPalette = { COLORS.GoldLight, COLORS.Amber, Color3.fromRGB(255, 246, 196), COLORS.White },
		useSecretStars = false,
		voidCore = false,
	},
	Mythic = {
		vortex = Color3.fromRGB(255, 52, 106),
		vortexAlpha = 0.14,
		sunburst = Color3.fromRGB(255, 198, 96),
		sunburstAlpha = 0.28,
		outerRune = Color3.fromRGB(255, 68, 122),
		innerRune = COLORS.GoldLight,
		mote = Color3.fromRGB(255, 118, 158),
		moteAlpha = 0.08,
		sparkPalette = { Color3.fromRGB(255, 58, 112), Color3.fromRGB(255, 142, 178), COLORS.GoldLight, COLORS.White },
		useSecretStars = false,
		voidCore = false,
	},
	Secret = {
		vortex = Color3.fromRGB(192, 46, 255),
		vortexAlpha = 0.10,
		sunburst = Color3.fromRGB(228, 128, 255),
		sunburstAlpha = 0.26,
		outerRune = Color3.fromRGB(212, 68, 255),
		innerRune = Color3.fromRGB(14, 4, 24),
		mote = COLORS.White,
		moteAlpha = 0.04,
		sparkPalette = {
			Color3.fromRGB(204, 52, 255),
			Color3.fromRGB(238, 138, 255),
			Color3.fromRGB(12, 4, 22),
			COLORS.White,
		},
		useSecretStars = true,
		voidCore = true,
	},
}

type OrbitMote = {
	label: ImageLabel,
	radius: number,
	speed: number,
	phase: number,
	baseSize: number,
}

export type EmblemEffects = {
	stage: Frame,
	stageOrigin: UDim2,
	fxOverlay: Frame,
	shakeTarget: Frame,
	shakeOrigin: UDim2,
	voidCore: Frame,
	sunburst: ImageLabel,
	vortex: ImageLabel,
	outerRune: Frame,
	outerStroke: UIStroke,
	innerRune: Frame,
	innerStroke: UIStroke,
	motes: { OrbitMote },
	cinematicLayer: Frame,
	-- State
	rarity: string?,
	rolling: boolean,
	rollConvergeAt: number,
	cinematicVersion: number,
	elapsed: number,
}

local EmblemEffects = {}

local function destroyLater(inst: Instance, delaySec: number)
	task.delay(delaySec, function()
		if inst.Parent then
			inst:Destroy()
		end
	end)
end

local function spawnRing(
	parent: Instance,
	center: Vector2,
	color: Color3,
	startScale: number,
	endScale: number,
	duration: number,
	delaySec: number,
	zIndex: number
)
	local ring = Instance.new("ImageLabel")
	ring.Name = "ShockRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(center.X, center.Y)
	ring.Size = UDim2.fromScale(startScale, startScale)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.BackgroundTransparency = 1
	ring.Image = UiIcons.ShockwaveRing
	ring.ImageColor3 = color
	ring.ImageTransparency = 0.08
	ring.ResampleMode = Enum.ResamplerMode.Pixelated
	ring.ScaleType = Enum.ScaleType.Fit
	ring.Rotation = math.random(0, 359)
	ring.ZIndex = zIndex
	ring.Parent = parent

	TweenService
		:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, delaySec), {
			Size = UDim2.fromScale(endScale, endScale),
			ImageTransparency = 1,
			Rotation = ring.Rotation + 75,
		})
		:Play()
	destroyLater(ring, duration + delaySec + 0.06)
end

local function spawnLightPillar(
	parent: Instance,
	centerX: number,
	color: Color3,
	widthScale: number,
	duration: number,
	zIndex: number
)
	local pillar = Instance.new("ImageLabel")
	pillar.Name = "LightPillar"
	pillar.AnchorPoint = Vector2.new(0.5, 0.5)
	pillar.Position = UDim2.fromScale(centerX, 0.5)
	pillar.Size = UDim2.fromScale(widthScale * 0.25, 1.35)
	pillar.BackgroundTransparency = 1
	pillar.Image = UiIcons.Pets.LightPillar
	pillar.ImageColor3 = color
	pillar.ImageTransparency = 0.05
	pillar.ResampleMode = Enum.ResamplerMode.Pixelated
	pillar.ScaleType = Enum.ScaleType.Stretch
	pillar.ZIndex = zIndex
	pillar.Parent = parent

	TweenService:Create(pillar, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(widthScale, 1.35),
	}):Play()
	TweenService:Create(
		pillar,
		TweenInfo.new(duration * 0.72, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, duration * 0.28),
		{
			Size = UDim2.fromScale(widthScale * 0.08, 1.35),
			ImageTransparency = 1,
		}
	):Play()
	destroyLater(pillar, duration + 0.08)
end

local function spawnCrackBurst(
	parent: Instance,
	center: Vector2,
	color: Color3,
	targetScale: number,
	duration: number,
	zIndex: number
)
	local crack = Instance.new("ImageLabel")
	crack.Name = "CrackBurst"
	crack.AnchorPoint = Vector2.new(0.5, 0.5)
	crack.Position = UDim2.fromScale(center.X, center.Y)
	crack.Size = UDim2.fromScale(targetScale * 0.35, targetScale * 0.35)
	crack.SizeConstraint = Enum.SizeConstraint.RelativeYY
	crack.BackgroundTransparency = 1
	crack.Image = UiIcons.Pets.CrackBurst
	crack.ImageColor3 = color
	crack.ImageTransparency = 0.05
	crack.ResampleMode = Enum.ResamplerMode.Pixelated
	crack.ScaleType = Enum.ScaleType.Fit
	crack.Rotation = math.random(-25, 25)
	crack.ZIndex = zIndex
	crack.Parent = parent

	TweenService:Create(crack, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(targetScale, targetScale),
	}):Play()
	TweenService:Create(
		crack,
		TweenInfo.new(duration * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, duration * 0.35),
		{
			ImageTransparency = 1,
			Rotation = crack.Rotation + 18,
		}
	):Play()
	destroyLater(crack, duration + 0.08)
end

local function spawnSparks(
	parent: Instance,
	center: Vector2,
	palette: { Color3 },
	count: number,
	minReach: number,
	maxReach: number,
	zIndex: number,
	secretStars: number?
)
	for idx = 1, count do
		local angle = (idx - 1) * (math.pi * 2 / count) + (math.random() - 0.5) * 0.32
		local reach = minReach + math.random() * (maxReach - minReach)
		local endX = center.X + math.cos(angle) * reach
		local endY = center.Y + math.sin(angle) * reach * 1.15
		local duration = 0.40 + math.random() * 0.38
		local useVoidStar = secretStars ~= nil and idx <= secretStars
		local useSparkImg = not useVoidStar and idx % 3 == 0

		if useVoidStar or useSparkImg then
			local img = Instance.new("ImageLabel")
			img.Name = if useVoidStar then "VoidStar" else "SparkStar"
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.Position = UDim2.fromScale(center.X, center.Y)
			local sz = if useVoidStar then math.random(16, 24) else math.random(10, 16)
			img.Size = UDim2.fromOffset(sz, sz)
			img.BackgroundTransparency = 1
			img.Image = if useVoidStar then UiIcons.SecretStar else UiIcons.Spark
			img.ImageColor3 = if useVoidStar then COLORS.White else palette[(idx % #palette) + 1]
			img.ResampleMode = Enum.ResamplerMode.Pixelated
			img.ScaleType = Enum.ScaleType.Fit
			img.Rotation = math.random(0, 359)
			img.ZIndex = zIndex
			img.Parent = parent

			TweenService:Create(img, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(endX, endY),
				Rotation = img.Rotation + (if idx % 2 == 0 then 220 else -220),
				ImageTransparency = 1,
			}):Play()
			destroyLater(img, duration + 0.06)
		else
			local shard = Instance.new("Frame")
			shard.Name = "BurstShard"
			shard.AnchorPoint = Vector2.new(0.5, 0.5)
			shard.Position = UDim2.fromScale(center.X, center.Y)
			local sz = if idx % 4 == 0 then 9 elseif idx % 2 == 0 then 6 else 4
			shard.Size = UDim2.fromOffset(sz, sz)
			shard.Rotation = math.random(-40, 40)
			local c = palette[(idx % #palette) + 1]
			shard.BackgroundColor3 = c
			shard.BorderSizePixel = 0
			shard.ZIndex = zIndex
			shard.Parent = parent
			if c.R < 0.15 and c.G < 0.15 and c.B < 0.2 then
				SuperheroTheme.stroke(shard, Color3.fromRGB(208, 62, 255), 1.4)
			end

			TweenService:Create(shard, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(endX, endY),
				Size = UDim2.fromOffset(2, 2),
				BackgroundTransparency = 1,
			}):Play()
			destroyLater(shard, duration + 0.06)
		end
	end
end

local function spawnConvergeShard(stage: Frame, color: Color3)
	local angle = math.random() * math.pi * 2
	local radius = 0.52 + math.random() * 0.16
	local startX = 0.5 + math.cos(angle) * radius
	local startY = 0.5 + math.sin(angle) * radius

	local shard = Instance.new("Frame")
	shard.Name = "RollShard"
	shard.AnchorPoint = Vector2.new(0.5, 0.5)
	shard.Position = UDim2.fromScale(startX, startY)
	shard.Size = UDim2.fromOffset(math.random(4, 7), math.random(4, 7))
	shard.Rotation = math.deg(angle) + 45
	shard.BackgroundColor3 = color
	shard.BackgroundTransparency = 0.1
	shard.BorderSizePixel = 0
	shard.ZIndex = 4
	shard.Parent = stage

	local dur = 0.22
	TweenService:Create(shard, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), {
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 0.9,
	}):Play()
	destroyLater(shard, dur + 0.04)
end

local function shakeFrame(target: Frame, origin: UDim2, amplitude: number, duration: number)
	task.spawn(function()
		local start = os.clock()
		while target.Parent do
			local elapsed = os.clock() - start
			if elapsed >= duration then
				break
			end
			local decay = 1 - elapsed / duration
			local mag = amplitude * decay * decay
			local ox = math.round((math.random() * 2 - 1) * mag)
			local oy = math.round((math.random() * 2 - 1) * mag)
			target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + ox, origin.Y.Scale, origin.Y.Offset + oy)
			task.wait(0.025)
		end
		if target.Parent then
			target.Position = origin
		end
	end)
end

local function buildSlashBanner(
	parent: Instance,
	centerY: number,
	targetH: number,
	colorA: Color3,
	colorB: Color3,
	edgeColor: Color3,
	streakCount: number,
	streakColor: Color3,
	zIndex: number
): Frame
	local band = Instance.new("Frame")
	band.Name = "SlashBanner"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, centerY)
	band.Size = UDim2.fromScale(1.36, 0)
	band.Rotation = -6
	band.BackgroundColor3 = COLORS.White
	band.ClipsDescendants = true
	band.BorderSizePixel = 0
	band.ZIndex = zIndex
	band.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, colorA),
		ColorSequenceKeypoint.new(0.5, colorB),
		ColorSequenceKeypoint.new(1, colorA),
	})
	grad.Parent = band
	SuperheroTheme.stroke(band, COLORS.Ink, 3.5)

	-- Top and bottom blazing accent trim bars
	for _, y in { 0, 1 } do
		local trim = Instance.new("Frame")
		trim.Name = "Trim"
		trim.AnchorPoint = Vector2.new(0, y)
		trim.Position = UDim2.fromScale(0, y)
		trim.Size = UDim2.new(1, 0, 0, 4)
		trim.BackgroundColor3 = edgeColor
		trim.BorderSizePixel = 0
		trim.ZIndex = zIndex + 1
		trim.Parent = band
	end

	-- High-speed kinetic comic streaks shooting horizontally
	for idx = 1, streakCount do
		local y = (idx - 0.5) / streakCount
		local line = Instance.new("Frame")
		line.Name = `Streak{idx}`
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(-0.18 - (idx % 3) * 0.16, y)
		line.Size = UDim2.fromScale(0.24 + (idx % 3) * 0.10, if idx % 2 == 0 then 0.026 else 0.014)
		line.BackgroundColor3 = if idx % 3 == 0 then COLORS.White else streakColor
		line.BackgroundTransparency = 0.25
		line.BorderSizePixel = 0
		line.ZIndex = zIndex + 1
		line.Parent = band

		TweenService:Create(
			line,
			TweenInfo.new(0.32 + (idx % 4) * 0.10, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
			{ Position = UDim2.fromScale(1.25, y) }
		):Play()
	end

	TweenService:Create(
		band,
		TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(1.36, targetH) }
	):Play()
	return band
end

function EmblemEffects.create(stage: Frame, fxOverlay: Frame, shakeTarget: Frame): EmblemEffects
	-- Dark void singularity core (shown ONLY for Secret emblems — rotated pitch-black diamond behind neon-purple aura!)
	local voidCore = Instance.new("Frame")
	voidCore.Name = "VoidCore"
	voidCore.AnchorPoint = Vector2.new(0.5, 0.5)
	voidCore.Position = UDim2.fromScale(0.5, 0.5)
	voidCore.Size = UDim2.fromScale(0.56, 0.56)
	voidCore.SizeConstraint = Enum.SizeConstraint.RelativeYY
	voidCore.Rotation = 45
	voidCore.BackgroundColor3 = Color3.fromRGB(6, 2, 14)
	voidCore.BackgroundTransparency = 0.22
	voidCore.BorderSizePixel = 0
	voidCore.Visible = false
	voidCore.ZIndex = 1
	voidCore.Parent = stage
	SuperheroTheme.corner(voidCore, 6)
	SuperheroTheme.stroke(voidCore, Color3.fromRGB(196, 52, 255), 2.5)

	-- Spinning comic sunburst rays
	local sunburst = Instance.new("ImageLabel")
	sunburst.Name = "Sunburst"
	sunburst.AnchorPoint = Vector2.new(0.5, 0.5)
	sunburst.Position = UDim2.fromScale(0.5, 0.5)
	sunburst.Size = UDim2.fromScale(1.18, 1.18)
	sunburst.SizeConstraint = Enum.SizeConstraint.RelativeYY
	sunburst.BackgroundTransparency = 1
	sunburst.Image = UiIcons.Pets.Sunburst
	sunburst.ImageColor3 = EMPTY_THEME.sunburst
	sunburst.ImageTransparency = EMPTY_THEME.sunburstAlpha
	sunburst.ResampleMode = Enum.ResamplerMode.Pixelated
	sunburst.ScaleType = Enum.ScaleType.Fit
	sunburst.ZIndex = 1
	sunburst.Parent = stage

	-- Counter-rotating cosmic galaxy vortex
	local vortex = Instance.new("ImageLabel")
	vortex.Name = "Vortex"
	vortex.AnchorPoint = Vector2.new(0.5, 0.5)
	vortex.Position = UDim2.fromScale(0.5, 0.5)
	vortex.Size = UDim2.fromScale(0.92, 0.92)
	vortex.SizeConstraint = Enum.SizeConstraint.RelativeYY
	vortex.BackgroundTransparency = 1
	vortex.Image = UiIcons.SummonGalaxy
	vortex.ImageColor3 = EMPTY_THEME.vortex
	vortex.ImageTransparency = EMPTY_THEME.vortexAlpha
	vortex.ResampleMode = Enum.ResamplerMode.Pixelated
	vortex.ScaleType = Enum.ScaleType.Fit
	vortex.ZIndex = 2
	vortex.Parent = stage

	-- Twin hollow pixel-crisp geometric diamond runes (NO filled flat circle!)
	local outerRune = Instance.new("Frame")
	outerRune.Name = "OuterRune"
	outerRune.AnchorPoint = Vector2.new(0.5, 0.5)
	outerRune.Position = UDim2.fromScale(0.5, 0.5)
	outerRune.Size = UDim2.fromScale(0.64, 0.64)
	outerRune.SizeConstraint = Enum.SizeConstraint.RelativeYY
	outerRune.BackgroundTransparency = 1
	outerRune.Rotation = 45
	outerRune.ZIndex = 2
	outerRune.Parent = stage
	local outerStroke = SuperheroTheme.stroke(outerRune, EMPTY_THEME.outerRune, 2)
	outerStroke.Transparency = 0.45

	local innerRune = Instance.new("Frame")
	innerRune.Name = "InnerRune"
	innerRune.AnchorPoint = Vector2.new(0.5, 0.5)
	innerRune.Position = UDim2.fromScale(0.5, 0.5)
	innerRune.Size = UDim2.fromScale(0.52, 0.52)
	innerRune.SizeConstraint = Enum.SizeConstraint.RelativeYY
	innerRune.BackgroundTransparency = 1
	innerRune.Rotation = 0
	innerRune.ZIndex = 2
	innerRune.Parent = stage
	local innerStroke = SuperheroTheme.stroke(innerRune, EMPTY_THEME.innerRune, 1.5)
	innerStroke.Transparency = 0.55

	-- 6 Ambient Orbiting Energy Motes (become SecretStars for Secret emblems!)
	local motes: { OrbitMote } = {}
	for idx = 1, 6 do
		local m = Instance.new("ImageLabel")
		m.Name = `Mote{idx}`
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if idx % 2 == 0 then 14 else 10
		m.Size = UDim2.fromOffset(sz, sz)
		m.BackgroundTransparency = 1
		m.Image = UiIcons.Spark
		m.ImageColor3 = EMPTY_THEME.mote
		m.ImageTransparency = 1
		m.ResampleMode = Enum.ResamplerMode.Pixelated
		m.ScaleType = Enum.ScaleType.Fit
		m.ZIndex = 4
		m.Parent = stage
		table.insert(motes, {
			label = m,
			radius = 0.36 + (idx % 3) * 0.06,
			speed = (if idx % 2 == 0 then 1 else -1) * (0.75 + (idx % 3) * 0.35),
			phase = (idx - 1) * (math.pi * 2 / 6),
			baseSize = sz,
		})
	end

	-- Dedicated full-modal cinematic container for Mythic & Secret spectacles
	local cinematicLayer = Instance.new("Frame")
	cinematicLayer.Name = "CinematicLayer"
	cinematicLayer.BackgroundTransparency = 1
	cinematicLayer.ClipsDescendants = true
	cinematicLayer.Size = UDim2.fromScale(1, 1)
	cinematicLayer.ZIndex = 25
	cinematicLayer.Parent = fxOverlay

	local fx: EmblemEffects = {
		stage = stage,
		stageOrigin = stage.Position,
		fxOverlay = fxOverlay,
		shakeTarget = shakeTarget,
		shakeOrigin = shakeTarget.Position,
		voidCore = voidCore,
		sunburst = sunburst,
		vortex = vortex,
		outerRune = outerRune,
		outerStroke = outerStroke,
		innerRune = innerRune,
		innerStroke = innerStroke,
		motes = motes,
		cinematicLayer = cinematicLayer,
		rarity = nil,
		rolling = false,
		rollConvergeAt = 0,
		cinematicVersion = 0,
		elapsed = 0,
	}

	-- Single lightweight animation heartbeat (skips completely whenever Emblems isn't visible!)
	RunService.RenderStepped:Connect(function(dt: number)
		if not stage:IsDescendantOf(game) or not stage.Visible then
			return
		end
		local ancestor = stage.Parent
		while ancestor and ancestor:IsA("GuiObject") do
			if not ancestor.Visible then
				return
			end
			ancestor = ancestor.Parent
		end
		fx.elapsed += dt
		local t = fx.elapsed
		local speedMult = if fx.rolling
			then 4.2
			elseif fx.rarity == "Secret" then 1.9
			elseif fx.rarity == "Mythic" then 1.5
			else 1.0

		sunburst.Rotation = (sunburst.Rotation + 26 * speedMult * dt) % 360
		vortex.Rotation = (vortex.Rotation - 38 * speedMult * dt) % 360
		outerRune.Rotation = (outerRune.Rotation + 16 * speedMult * dt) % 360
		innerRune.Rotation = (innerRune.Rotation - 22 * speedMult * dt) % 360

		local pulse = 1 + math.sin(t * (if fx.rolling then 14 else 3.2)) * (if fx.rolling then 0.08 else 0.035)
		local runeScale = if fx.rolling then 0.88 else pulse
		outerRune.Size = UDim2.fromScale(0.64 * runeScale, 0.64 * runeScale)
		innerRune.Size = UDim2.fromScale(0.52 * (2 - runeScale), 0.52 * (2 - runeScale))

		-- Animate orbiting motes
		local theme = if fx.rarity then THEMES[fx.rarity] or EMPTY_THEME else EMPTY_THEME
		if theme.moteAlpha < 1 then
			for idx, mote in motes do
				local a = mote.phase + t * mote.speed * (if fx.rolling then 2.8 else 1)
				local rx = math.cos(a) * mote.radius
				local ry = math.sin(a) * mote.radius * 0.92
				mote.label.Position = UDim2.fromScale(0.5 + rx, 0.5 + ry)
				local twinkle = 0.5 + 0.5 * math.sin(t * 5.2 + idx * 1.4)
				mote.label.ImageTransparency = theme.moteAlpha + (1 - theme.moteAlpha) * 0.45 * (1 - twinkle)
				mote.label.Rotation = (mote.label.Rotation + 90 * mote.speed * dt) % 360
			end
		end

		-- Spawn crisp converging energy shards while actively rolling
		if fx.rolling and t - fx.rollConvergeAt >= 0.055 then
			fx.rollConvergeAt = t
			local shardColor = if math.random() < 0.5 then COLORS.GoldLight else COLORS.CyanLight
			spawnConvergeShard(stage, shardColor)
		end
	end)

	return fx
end

function EmblemEffects.clearCinematic(fx: EmblemEffects)
	fx.cinematicVersion += 1
	for _, child in fx.cinematicLayer:GetChildren() do
		child:Destroy()
	end
end

function EmblemEffects.setRarity(fx: EmblemEffects, rarity: string?)
	fx.rarity = rarity
	local theme = if rarity then THEMES[rarity] or EMPTY_THEME else EMPTY_THEME

	fx.voidCore.Visible = theme.voidCore
	fx.vortex.ImageColor3 = theme.vortex
	fx.vortex.ImageTransparency = theme.vortexAlpha
	fx.sunburst.ImageColor3 = theme.sunburst
	fx.sunburst.ImageTransparency = theme.sunburstAlpha

	fx.outerStroke.Color = theme.outerRune
	fx.outerStroke.Thickness = if rarity == "Secret" or rarity == "Mythic" then 2.6 elseif rarity then 2.0 else 1.6
	fx.outerStroke.Transparency = if rarity then 0.16 else 0.58

	fx.innerStroke.Color = theme.innerRune
	fx.innerStroke.Thickness = if rarity == "Secret" or rarity == "Mythic" then 2.2 elseif rarity then 1.6 else 1.3
	fx.innerStroke.Transparency = if rarity then 0.24 else 0.68

	for _, mote in fx.motes do
		mote.label.Image = if theme.useSecretStars then UiIcons.SecretStar else UiIcons.Spark
		mote.label.ImageColor3 = theme.mote
		local sz = if theme.useSecretStars then mote.baseSize + 5 else mote.baseSize
		mote.label.Size = UDim2.fromOffset(sz, sz)
		mote.label.ImageTransparency = theme.moteAlpha
	end
end

function EmblemEffects.setRolling(fx: EmblemEffects, rolling: boolean)
	fx.rolling = rolling
	if rolling then
		EmblemEffects.clearCinematic(fx)
		fx.vortex.ImageColor3 = COLORS.GoldLight
		fx.vortex.ImageTransparency = 0.22
		fx.sunburst.ImageColor3 = COLORS.CyanLight
		fx.sunburst.ImageTransparency = 0.35
		fx.outerStroke.Color = COLORS.GoldLight
		fx.outerStroke.Transparency = 0.12
		fx.innerStroke.Color = COLORS.CyanLight
		fx.innerStroke.Transparency = 0.18
	else
		EmblemEffects.setRarity(fx, fx.rarity)
	end
end

-- Plays the Mythic 100x Supernova crimson-gold comic Ult burst!
local function playMythicBurst(fx: EmblemEffects, emblemId: string, myVersion: number)
	local layer = fx.cinematicLayer
	local def = EmblemDefinitions[emblemId]
	local center = Vector2.new(0.5, 0.48)

	-- 1. Brief dramatic crimson-white impact flash over the entire Emblems panel
	local flash = Instance.new("Frame")
	flash.Name = "MythicFlash"
	flash.BackgroundColor3 = Color3.fromRGB(255, 224, 232)
	flash.BackgroundTransparency = 0.15
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 30
	flash.Parent = layer
	TweenService:Create(flash, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = Color3.fromRGB(255, 42, 92),
		BackgroundTransparency = 1,
	}):Play()
	destroyLater(flash, 0.42)

	-- 2. Stage & modal punch shake!
	shakeFrame(fx.shakeTarget, fx.shakeOrigin, 8, 0.42)

	-- 3. Soft crimson ambient veil so the Ult cut-in pops off the UI
	local veil = Instance.new("Frame")
	veil.Name = "MythicVeil"
	veil.BackgroundColor3 = Color3.fromRGB(36, 4, 18)
	veil.BackgroundTransparency = 1
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(1, 1)
	veil.ZIndex = 20
	veil.Parent = layer
	TweenService:Create(veil, TweenInfo.new(0.14), { BackgroundTransparency = 0.42 }):Play()

	-- 4. Full-width tilted crimson-gold Comic Ult Slash Banner with kinetic speed lines!
	local banner = buildSlashBanner(
		layer,
		center.Y,
		0.36,
		Color3.fromRGB(110, 12, 42),
		Color3.fromRGB(232, 34, 86),
		COLORS.GoldLight,
		10,
		COLORS.GoldLight,
		22
	)

	-- 5. Towering Light Pillar + CrackBurst + Triple staggered Shockwave Rings!
	spawnLightPillar(layer, center.X, Color3.fromRGB(255, 198, 92), 0.34, 0.85, 23)
	spawnCrackBurst(layer, center, COLORS.GoldLight, 0.92, 0.55, 24)
	spawnRing(layer, center, COLORS.White, 0.18, 1.55, 0.52, 0, 24)
	spawnRing(layer, center, Color3.fromRGB(255, 58, 112), 0.14, 1.75, 0.62, 0.08, 24)
	spawnRing(layer, center, COLORS.GoldLight, 0.12, 1.90, 0.72, 0.16, 24)

	-- 6. 36-Shard Supernova Pixel Explosion!
	spawnSparks(layer, center, THEMES.Mythic.sparkPalette, 36, 0.24, 0.56, 28, nil)

	-- 7. Heroic Mythic Emblem Spotlight + Blazing "MYTHIC!!!" Comic Slam Title!
	local spotlight =
		MenuKit.portrait("HeroEmblem", UDim2.fromScale(center.X, center.Y), UDim2.fromScale(0.36, 0.36), layer, true)
	spotlight.AnchorPoint = Vector2.new(0.5, 0.5)
	spotlight.SizeConstraint = Enum.SizeConstraint.RelativeYY
	spotlight.ZIndex = 26
	MenuKit.showEmblem(spotlight, emblemId)
	local spotScale = Instance.new("UIScale")
	spotScale.Scale = 1.75
	spotScale.Parent = spotlight
	TweenService
		:Create(spotScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.05 })
		:Play()

	local title = SuperheroTheme.text(
		"MythicBanner",
		"MYTHIC!!!",
		COLORS.GoldLight,
		UDim2.fromScale(0.5, 0.22),
		UDim2.fromScale(0.68, 0.14),
		layer,
		{ strokeThickness = 3.2, zIndex = 29 }
	)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Rotation = -4
	local titleScale = Instance.new("UIScale")
	titleScale.Scale = 2.4
	titleScale.Parent = title
	TweenService:Create(titleScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()

	local subName = SuperheroTheme.text(
		"MythicName",
		if def then def.name else "",
		Color3.fromRGB(255, 168, 198),
		UDim2.fromScale(0.5, 0.74),
		UDim2.fromScale(0.74, 0.085),
		layer,
		{ strokeThickness = 2.4, zIndex = 29 }
	)
	subName.AnchorPoint = Vector2.new(0.5, 0.5)

	-- Clean fade-out back to normal Emblems view after 1.45s
	task.delay(1.45, function()
		if fx.cinematicVersion ~= myVersion then
			return
		end
		local out = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(veil, out, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(banner, out, { Size = UDim2.fromScale(1.36, 0) }):Play()
		TweenService:Create(spotlight, out, { ImageTransparency = 1 }):Play()
		TweenService:Create(title, out, { TextTransparency = 1 }):Play()
		TweenService:Create(subName, out, { TextTransparency = 1 }):Play()
		task.delay(0.32, function()
			if fx.cinematicVersion == myVersion then
				EmblemEffects.clearCinematic(fx)
			end
		end)
	end)
end

-- Plays the SECRET Reality-Shattering Black & Neon-Purple Void Singularity Event!
local function playSecretVoidEvent(fx: EmblemEffects, emblemId: string, myVersion: number)
	local layer = fx.cinematicLayer
	local def = EmblemDefinitions[emblemId]
	local center = Vector2.new(0.5, 0.48)

	-- PHASE 1 (0.00s - 0.34s): Reality blacks out into pitch-black void singularity + imploding neon-purple shards!
	local voidVeil = Instance.new("Frame")
	voidVeil.Name = "VoidVeil"
	voidVeil.BackgroundColor3 = Color3.fromRGB(5, 1, 12)
	voidVeil.BackgroundTransparency = 1
	voidVeil.BorderSizePixel = 0
	voidVeil.Size = UDim2.fromScale(1, 1)
	voidVeil.ZIndex = 20
	voidVeil.Parent = layer
	TweenService:Create(voidVeil, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.12 }):Play()

	-- Imploding neon-purple & pitch-black void shards sucking into the center
	for idx = 1, 28 do
		local angle = (idx - 1) * (math.pi * 2 / 28) + (math.random() - 0.5) * 0.2
		local r = 0.56 + math.random() * 0.16
		local shard = Instance.new("Frame")
		shard.Name = "ImplodeShard"
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Position = UDim2.fromScale(center.X + math.cos(angle) * r, center.Y + math.sin(angle) * r)
		local sz = if idx % 3 == 0 then 10 else 6
		shard.Size = UDim2.fromOffset(sz, sz)
		shard.Rotation = math.deg(angle) + 45
		shard.BackgroundColor3 = if idx % 3 == 0
			then Color3.fromRGB(12, 4, 24)
			elseif idx % 2 == 0 then Color3.fromRGB(204, 52, 255)
			else Color3.fromRGB(238, 148, 255)
		shard.BorderSizePixel = 0
		shard.ZIndex = 24
		shard.Parent = layer
		if idx % 3 == 0 then
			SuperheroTheme.stroke(shard, Color3.fromRGB(214, 72, 255), 1.6)
		end

		local d = 0.24 + (idx % 4) * 0.025
		TweenService:Create(shard, TweenInfo.new(d, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(center.X, center.Y),
			Size = UDim2.fromOffset(2, 2),
		}):Play()
		destroyLater(shard, d + 0.05)
	end

	-- Pre-detonation singularity fracture + building quake
	spawnCrackBurst(layer, center, Color3.fromRGB(204, 56, 255), 0.72, 0.36, 25)
	shakeFrame(fx.shakeTarget, fx.shakeOrigin, 5, 0.32)

	-- PHASE 2 (0.34s): VOID SHATTER DETONATION!
	task.delay(0.34, function()
		if fx.cinematicVersion ~= myVersion then
			return
		end
		SoundPlayer.play("emblem_secret_detonate", { force = true })

		-- Blinding white -> blazing neon-purple detonation flash!
		local flash = Instance.new("Frame")
		flash.Name = "SecretFlash"
		flash.BackgroundColor3 = COLORS.White
		flash.BackgroundTransparency = 0.0
		flash.BorderSizePixel = 0
		flash.Size = UDim2.fromScale(1, 1)
		flash.ZIndex = 34
		flash.Parent = layer
		TweenService:Create(flash, TweenInfo.new(0.52, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = Color3.fromRGB(186, 38, 255),
			BackgroundTransparency = 1,
		}):Play()
		destroyLater(flash, 0.56)

		-- Heavy screen quake!
		shakeFrame(fx.shakeTarget, fx.shakeOrigin, 13, 0.55)

		-- Full-width Pitch-Black & Blazing Neon-Purple Comic Void Rift Banner!
		local rift = buildSlashBanner(
			layer,
			center.Y,
			0.44,
			Color3.fromRGB(12, 2, 24),
			Color3.fromRGB(84, 14, 142),
			Color3.fromRGB(224, 96, 255),
			14,
			Color3.fromRGB(214, 78, 255),
			22
		)

		-- Twin counter-spinning cosmic galaxies + towering neon-purple light pillar + sunburst!
		spawnLightPillar(layer, center.X, Color3.fromRGB(214, 72, 255), 0.44, 1.25, 23)
		spawnCrackBurst(layer, center, Color3.fromRGB(238, 152, 255), 1.25, 0.72, 24)

		local voidGalaxy = Instance.new("ImageLabel")
		voidGalaxy.Name = "VoidGalaxy"
		voidGalaxy.AnchorPoint = Vector2.new(0.5, 0.5)
		voidGalaxy.Position = UDim2.fromScale(center.X, center.Y)
		voidGalaxy.Size = UDim2.fromScale(0.76, 0.76)
		voidGalaxy.SizeConstraint = Enum.SizeConstraint.RelativeYY
		voidGalaxy.BackgroundTransparency = 1
		voidGalaxy.Image = UiIcons.SummonGalaxy
		voidGalaxy.ImageColor3 = Color3.fromRGB(198, 52, 255)
		voidGalaxy.ImageTransparency = 0.12
		voidGalaxy.ResampleMode = Enum.ResamplerMode.Pixelated
		voidGalaxy.ZIndex = 24
		voidGalaxy.Parent = layer
		TweenService:Create(voidGalaxy, TweenInfo.new(1.8, Enum.EasingStyle.Linear), { Rotation = 210 }):Play()

		local voidBurst = Instance.new("ImageLabel")
		voidBurst.Name = "VoidSunburst"
		voidBurst.AnchorPoint = Vector2.new(0.5, 0.5)
		voidBurst.Position = UDim2.fromScale(center.X, center.Y)
		voidBurst.Size = UDim2.fromScale(0.95, 0.95)
		voidBurst.SizeConstraint = Enum.SizeConstraint.RelativeYY
		voidBurst.BackgroundTransparency = 1
		voidBurst.Image = UiIcons.Pets.Sunburst
		voidBurst.ImageColor3 = Color3.fromRGB(236, 142, 255)
		voidBurst.ImageTransparency = 0.28
		voidBurst.ResampleMode = Enum.ResamplerMode.Pixelated
		voidBurst.ZIndex = 23
		voidBurst.Parent = layer
		TweenService:Create(voidBurst, TweenInfo.new(1.8, Enum.EasingStyle.Linear), { Rotation = -160 }):Play()

		-- 4 Staggered Void Shockwave Rings ripping across the entire modal!
		spawnRing(layer, center, COLORS.White, 0.16, 1.75, 0.52, 0, 26)
		spawnRing(layer, center, Color3.fromRGB(214, 62, 255), 0.14, 1.95, 0.65, 0.08, 26)
		spawnRing(layer, center, Color3.fromRGB(16, 4, 28), 0.12, 2.10, 0.74, 0.16, 26)
		spawnRing(layer, center, Color3.fromRGB(242, 162, 255), 0.10, 2.25, 0.85, 0.24, 26)

		-- 52-Particle Cosmic Void Explosion (38 black/purple shards + 14 spinning SecretStars!)
		spawnSparks(layer, center, THEMES.Secret.sparkPalette, 52, 0.26, 0.62, 29, 14)

		-- Heroic Secret Emblem Slam-In!
		local spotlight = MenuKit.portrait(
			"SecretEmblem",
			UDim2.fromScale(center.X, center.Y),
			UDim2.fromScale(0.42, 0.42),
			layer,
			true
		)
		spotlight.AnchorPoint = Vector2.new(0.5, 0.5)
		spotlight.SizeConstraint = Enum.SizeConstraint.RelativeYY
		spotlight.ZIndex = 28
		MenuKit.showEmblem(spotlight, emblemId)
		local spotScale = Instance.new("UIScale")
		spotScale.Scale = 2.0
		spotScale.Parent = spotlight
		TweenService:Create(spotScale, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.08,
		}):Play()

		-- Massive "SECRET!!!" Pitch-Black & Neon-Purple Comic Title flanked by pixel SecretStars!
		local titleHolder = Instance.new("Frame")
		titleHolder.Name = "SecretBanner"
		titleHolder.AnchorPoint = Vector2.new(0.5, 0.5)
		titleHolder.Position = UDim2.fromScale(0.5, 0.19)
		titleHolder.Size = UDim2.fromScale(0.74, 0.16)
		titleHolder.Rotation = -4
		titleHolder.BackgroundTransparency = 1
		titleHolder.ZIndex = 31
		titleHolder.Parent = layer
		local titleScale = Instance.new("UIScale")
		titleScale.Scale = 2.6
		titleScale.Parent = titleHolder
		TweenService:Create(titleScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()

		local leftStar = SuperheroTheme.icon(
			"LeftStar",
			UiIcons.SecretStar,
			UDim2.fromScale(0.08, 0.5),
			UDim2.fromScale(0.14, 0.85),
			titleHolder,
			true
		)
		leftStar.AnchorPoint = Vector2.new(0.5, 0.5)
		leftStar.ZIndex = 32
		local rightStar = SuperheroTheme.icon(
			"RightStar",
			UiIcons.SecretStar,
			UDim2.fromScale(0.92, 0.5),
			UDim2.fromScale(0.14, 0.85),
			titleHolder,
			true
		)
		rightStar.AnchorPoint = Vector2.new(0.5, 0.5)
		rightStar.ZIndex = 32

		local title = SuperheroTheme.text(
			"Text",
			"SECRET!!!",
			Color3.fromRGB(234, 146, 255),
			UDim2.fromScale(0.16, 0),
			UDim2.fromScale(0.68, 1),
			titleHolder,
			{ strokeThickness = 3.6, zIndex = 32 }
		)

		local subName = SuperheroTheme.text(
			"SecretName",
			if def then def.name else "",
			COLORS.White,
			UDim2.fromScale(0.5, 0.77),
			UDim2.fromScale(0.76, 0.10),
			layer,
			{ strokeThickness = 2.8, zIndex = 31 }
		)
		subName.AnchorPoint = Vector2.new(0.5, 0.5)

		-- PHASE 3: Smoothly dissolve back to normal Emblems screen (with persistent Secret void altar behind emblem!)
		task.delay(2.35, function()
			if fx.cinematicVersion ~= myVersion then
				return
			end
			local out = TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(voidVeil, out, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(rift, out, { Size = UDim2.fromScale(1.36, 0) }):Play()
			TweenService:Create(voidGalaxy, out, { ImageTransparency = 1 }):Play()
			TweenService:Create(voidBurst, out, { ImageTransparency = 1 }):Play()
			TweenService:Create(spotlight, out, { ImageTransparency = 1 }):Play()
			TweenService:Create(leftStar, out, { ImageTransparency = 1 }):Play()
			TweenService:Create(rightStar, out, { ImageTransparency = 1 }):Play()
			TweenService:Create(title, out, { TextTransparency = 1 }):Play()
			TweenService:Create(subName, out, { TextTransparency = 1 }):Play()
			task.delay(0.38, function()
				if fx.cinematicVersion == myVersion then
					EmblemEffects.clearCinematic(fx)
				end
			end)
		end)
	end)
end

-- Plays the tiered landing effect when a rolled emblem lands on the stage.
function EmblemEffects.playHit(fx: EmblemEffects, rarity: string, emblemId: string)
	EmblemEffects.clearCinematic(fx)
	EmblemEffects.setRarity(fx, rarity)
	local theme = THEMES[rarity] or EMPTY_THEME
	local stageCenter = Vector2.new(0.5, 0.5)

	if rarity == "Secret" then
		playSecretVoidEvent(fx, emblemId, fx.cinematicVersion)
	elseif rarity == "Mythic" then
		playMythicBurst(fx, emblemId, fx.cinematicVersion)
	elseif rarity == "Legendary" then
		spawnLightPillar(fx.stage, 0.5, COLORS.GoldLight, 0.42, 0.48, 3)
		spawnRing(fx.stage, stageCenter, COLORS.White, 0.22, 1.15, 0.36, 0, 5)
		spawnRing(fx.stage, stageCenter, COLORS.GoldLight, 0.18, 1.28, 0.46, 0.07, 5)
		spawnSparks(fx.stage, stageCenter, theme.sparkPalette, 20, 0.24, 0.50, 6, nil)
		shakeFrame(fx.stage, fx.stageOrigin, 4, 0.22)
	else
		-- Crisp Rare / Epic energy pop!
		spawnRing(fx.stage, stageCenter, theme.vortex, 0.24, 1.06, 0.34, 0, 5)
		spawnSparks(fx.stage, stageCenter, theme.sparkPalette, 10, 0.22, 0.44, 6, nil)
	end
end

return EmblemEffects
