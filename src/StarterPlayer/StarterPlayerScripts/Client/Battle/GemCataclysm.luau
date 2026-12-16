--!strict
-- Snap. The stones collapse into the raised gauntlet and hang for a beat.
-- Only the targets selected by the server flake apart as the wave reaches them.
local RunService = game:GetService("RunService")

local FighterScene = require(script.Parent.FighterScene)
local BattleLayout = require(script.Parent.BattleLayout)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local ASPECT = BattleLayout.ASPECT
local GEM_NAMES = { "gemPurple", "gemBlue", "gemRed", "gemGreen", "gemOrange", "gemYellow" }
local FIST = Vector2.new(0.39, 0.68)
local GEM_STEP = 0.105
local ORBIT_RADIUS = 0.66
local ORBIT_TURNS = 0.64
local PULL_START = 0.78
local PULL_TIME = 0.22
local FREEZE = PULL_START + PULL_TIME
local SNAP_TIME = FREEZE + 0.24
local CROSSING = 0.66
local DUST_TIME = 0.65
local GemCataclysm = {}

local function wash(holder: Frame, origin: UDim2, right: boolean)
	local light = Instance.new("Frame")
	light.Name = "GemLight"
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.Size = UDim2.fromScale(0.38, 1)
	light.Position = UDim2.fromScale(origin.X.Scale, 0.5)
	light.BorderSizePixel = 0
	light.BackgroundColor3 = Color3.new(1, 1, 1)
	light.BackgroundTransparency = 0.33
	light.ZIndex = 3
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(120, 39, 211), Color3.fromRGB(255, 215, 95))
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.55, 0.52),
		NumberSequenceKeypoint.new(0.83, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Rotation = if right then 0 else 180
	gradient.Parent = light
	light.Parent = holder
	local edge = if right then 1.21 else -0.21
	FighterScene.tween(
		light,
		math.abs(edge - origin.X.Scale) * CROSSING,
		{ Position = UDim2.fromScale(edge, 0.5) },
		Enum.EasingStyle.Linear
	)
end

function GemCataclysm.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GemCataclysm", 3)
	scene.holdPose(2.16)
	local sky = FighterScene.holder(scene.groundLayer, "Dusk", 2.95)
	local shade = FighterScene.shade(sky, Color3.fromRGB(31, 9, 64))
	FighterScene.tween(shade, FREEZE, { BackgroundTransparency = 0.2 })
	FighterScene.tweenLater(SNAP_TIME, shade, 1.35, { BackgroundTransparency = 1 })
	local fist = scene.onHero(FIST)

	-- The gauntlet charges: a glow swelling at the fist.
	local glow = pieces.glow
	if glow then
		local light = FighterScene.image("Glow", glow, 1, holder)
		light.Position = fist
		FighterScene.grow(light, 0.2, 1, SNAP_TIME, Enum.EasingStyle.Quad)
		FighterScene.fade(light, 0.15, SNAP_TIME)
	end

	-- The gems light up one by one and circle the fist, then pull into it.
	local gems: { ImageLabel } = {}
	for index, name in GEM_NAMES do
		local piece = pieces[name]
		if piece then
			local gem = FighterScene.image(name, piece, 3, holder)
			gem.Position = fist
			gem.Visible = false
			gems[index] = gem
			FighterScene.after(holder, (index - 1) * GEM_STEP, function()
				gem.Visible = true
				FighterScene.grow(gem, 0.2, 1.2, 0.15, Enum.EasingStyle.Back)
			end)
		end
	end
	local radius = scene.hero.height * ORBIT_RADIUS
	local started = SceneClock.clock()
	local orbit: RBXScriptConnection? = nil
	orbit = SceneClock.connect(RunService.Heartbeat, function()
		local time = SceneClock.clock() - started
		if holder.Parent == nil or time >= FREEZE then
			if orbit then
				orbit:Disconnect()
			end
			for _, gem in gems do
				gem:Destroy()
			end
			return
		end
		-- Faster as it goes; the circle shrinks to nothing as they pull in.
		local turn = time * ORBIT_TURNS * (1 + time / FREEZE)
		local pull = math.clamp((time - PULL_START) / PULL_TIME, 0, 1)
		local reach = radius * (1 - pull * pull)
		for index, gem in gems do
			local angle = (turn + (index - 1) / #GEM_NAMES) * math.pi * 2
			gem.Position = fist + UDim2.fromScale(math.cos(angle) * reach / ASPECT, math.sin(angle) * reach * 0.8)
		end
	end)
	FighterScene.after(holder, FREEZE, function()
		local flare = FighterScene.image("Flare", pieces.flare, 4, holder)
		flare.Position = fist
		FighterScene.fade(flare, 0.12, SNAP_TIME - FREEZE)
	end)

	-- The snap.
	FighterScene.after(holder, SNAP_TIME, function()
		scene.impact(fist)
		wash(holder, fist, true)
		wash(holder, fist, false)
		scene.heal()
		local nova = pieces.nova
		if nova then
			local bloom = FighterScene.image("Nova", nova, 4, sky)
			bloom.Position = fist
			FighterScene.grow(bloom, 0.2, 0.87, 0.2, Enum.EasingStyle.Back)
			FighterScene.tween(bloom, 0.56, { Rotation = 90 })
			FighterScene.fade(bloom, 0.28, 0.28)
		end
		local ring = pieces.ring
		if ring then
			local wave = FighterScene.image("Ring", ring, 2, sky)
			wave.Position = fist
			FighterScene.grow(wave, 0.15, 2.4, CROSSING, Enum.EasingStyle.Quad)
			FighterScene.fade(wave, CROSSING * 0.6, CROSSING * 0.4)
		end
		FighterScene.after(sky, 0.08, function()
			local purple = pieces.purpleRing
			if purple then
				local wave = FighterScene.image("PurpleRing", purple, 2, sky)
				wave.Position = fist
				FighterScene.grow(wave, 0.15, 2.8, CROSSING, Enum.EasingStyle.Quad)
				FighterScene.fade(wave, CROSSING * 0.6, CROSSING * 0.4)
			end
		end)
	end)

	-- Hit order is by HP, while the light travels in screen order.
	local random = Random.new()
	for index, spot in scene.targets do
		local at = SNAP_TIME + math.abs(spot.center.X.Scale - fist.X.Scale) * CROSSING
		FighterScene.pop(holder, "Spark", pieces.spark, spot.center, at, { from = 0.3, to = 1.6, time = 0.35 })
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			scene.glitch(index, 0.84)
		end)
		for i = 1, 7 do
			local from = FighterScene.on(spot, Vector2.new(random:NextNumber(0, 0.39), i / 8))
			local drift = UDim2.fromScale(random:NextNumber(0.03, 0.09), -random:NextNumber(0.05, 0.17))
			FighterScene.after(holder, at + i * 0.036, function()
				local mote = FighterScene.image("Dust", pieces.dust, 5, holder)
				mote.Position = from
				mote.Rotation = random:NextNumber(-30, 30)
				FighterScene.tween(mote, DUST_TIME, { Position = from + drift, Rotation = mote.Rotation + 65 })
				FighterScene.grow(mote, 1, 0.34, DUST_TIME)
				FighterScene.fade(mote, 0.35, 0.3)
			end)
		end
	end
end

return GemCataclysm
