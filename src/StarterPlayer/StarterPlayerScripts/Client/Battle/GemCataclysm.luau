--!strict
-- Gauntlet Titan's Gem Cataclysm, the Snap: he raises his gauntlet (his ultimate pose) and its six
-- gems light up one after another and circle his fist, faster and faster, glowing brighter, then
-- pull into it. He snaps: a rainbow nova bursts from his fist, gold and purple rings tear out
-- across the whole screen, the screen flickers through the six gem colors and glitch bars rip
-- across it. Then every enemy glitches as if being erased (FighterView.glitch), purple dust
-- drifting off it, and its hit lands as it pulls back together (or it falls). He stays in his
-- place. Pieces: gemPurple, gemBlue, gemRed, gemGreen, gemOrange, gemYellow, glow, flare, nova,
-- ring, purpleRing, spark, dust.

local RunService = game:GetService("RunService")

local FighterScene = require(script.Parent.FighterScene)
local BattleLayout = require(script.Parent.BattleLayout)

type Scene = FighterScene.Scene

local ASPECT = BattleLayout.ASPECT
local GEM_NAMES = { "gemPurple", "gemBlue", "gemRed", "gemGreen", "gemOrange", "gemYellow" }
local GEM_COLORS = {
	Color3.fromRGB(170, 60, 255),
	Color3.fromRGB(40, 110, 255),
	Color3.fromRGB(255, 40, 60),
	Color3.fromRGB(40, 220, 80),
	Color3.fromRGB(255, 140, 20),
	Color3.fromRGB(255, 230, 40),
}
-- His raised fist in his ultimate pose, from his feet, in his widths across and his heights up.
local FIST = Vector2.new(0.3, 1.0)
-- Seconds between one gem lighting up and the next.
local GEM_STEP = 0.07
-- The gems circle the fist this far out (his heights), turning this many times a second at first
-- and twice as fast at the end, until they pull in.
local ORBIT_RADIUS = 0.5
local ORBIT_TURNS = 1.2
local PULL_START = 0.45
local PULL_TIME = 0.12
-- The snap.
local SNAP_TIME = PULL_START + PULL_TIME
local NOVA_TIME = 0.45
local RING_TIME = 0.65
-- The screen flickers through the gem colors, one each this many seconds, and the glitch bars rip
-- across it for BARS_TIME, jumping every BARS_STEP.
local FLICKER_STEP = 0.045
local FLICKER_TRANSPARENCY = 0.72
local BARS = 14
local BARS_TIME = 0.6
local BARS_STEP = 0.04
-- Each enemy glitches for this long, the next one this much after the one before.
local GLITCH_START = SNAP_TIME + 0.3
local GLITCH_TIME = 1
local GLITCH_GAP = 0.06
-- Purple dust drifting off each glitching enemy.
local DUST_PIECES = 4
local DUST_TIME = 0.75
local POSE_TIME = 2

local GemCataclysm = {}

-- The screen's glitch on the snap: a flicker through the gem colors and bars ripping across it.
local function glitchScreen(holder: Frame)
	for index, color in GEM_COLORS do
		FighterScene.after(holder, (index - 1) * FLICKER_STEP, function()
			local tint = Instance.new("Frame")
			tint.Name = "Flicker"
			tint.BackgroundColor3 = color
			tint.BackgroundTransparency = FLICKER_TRANSPARENCY
			tint.BorderSizePixel = 0
			tint.Size = UDim2.fromScale(1, 1)
			tint.ZIndex = 6
			tint.Parent = holder
			task.delay(FLICKER_STEP * 1.5, tint.Destroy, tint)
		end)
	end
	local random = Random.new()
	local bars: { Frame } = {}
	for _ = 1, BARS do
		local bar = Instance.new("Frame")
		bar.Name = "GlitchBar"
		bar.BorderSizePixel = 0
		bar.ZIndex = 7
		bar.Parent = holder
		table.insert(bars, bar)
	end
	local started = os.clock()
	task.spawn(function()
		while holder.Parent and os.clock() - started < BARS_TIME do
			local left = 1 - (os.clock() - started) / BARS_TIME
			for _, bar in bars do
				local shown = random:NextNumber() < 0.35 + 0.5 * left
				bar.Visible = shown
				if shown then
					local width = random:NextNumber(0.08, 0.6)
					bar.Position = UDim2.fromScale(random:NextNumber(-0.1, 1), random:NextNumber(0, 1))
					bar.Size = UDim2.fromScale(width, random:NextNumber(0.004, 0.03))
					bar.BackgroundColor3 = if random:NextNumber() < 0.3
						then Color3.new(1, 1, 1)
						else GEM_COLORS[random:NextInteger(1, #GEM_COLORS)]
					bar.BackgroundTransparency = random:NextNumber(0.1, 0.5)
				end
			end
			task.wait(BARS_STEP)
		end
		for _, bar in bars do
			bar:Destroy()
		end
	end)
end

function GemCataclysm.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GemCataclysm", 3)
	scene.holdPose(POSE_TIME)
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
	local started = os.clock()
	local orbit: RBXScriptConnection? = nil
	orbit = RunService.Heartbeat:Connect(function()
		local time = os.clock() - started
		if holder.Parent == nil or time >= SNAP_TIME then
			if orbit then
				orbit:Disconnect()
			end
			for _, gem in gems do
				gem:Destroy()
			end
			return
		end
		-- Faster as it goes; the circle shrinks to nothing as they pull in.
		local turn = time * ORBIT_TURNS * (1 + time / SNAP_TIME)
		local pull = math.clamp((time - PULL_START) / PULL_TIME, 0, 1)
		local reach = radius * (1 - pull * pull)
		for index, gem in gems do
			local angle = (turn + (index - 1) / #GEM_NAMES) * math.pi * 2
			gem.Position = fist + UDim2.fromScale(math.cos(angle) * reach / ASPECT, math.sin(angle) * reach * 0.8)
		end
	end)
	FighterScene.pop(holder, "Flare", pieces.flare, fist, SNAP_TIME - 0.06, { from = 0.3, to = 1.3, time = 0.35 })

	-- The snap.
	FighterScene.after(holder, SNAP_TIME, function()
		scene.impact(fist)
		glitchScreen(holder)
		local nova = pieces.nova
		if nova then
			local bloom = FighterScene.image("Nova", nova, 4, holder)
			bloom.Position = fist
			FighterScene.grow(bloom, 0.2, 0.95, 0.2, Enum.EasingStyle.Back)
			FighterScene.tween(bloom, NOVA_TIME, { Rotation = 90 })
			FighterScene.fade(bloom, NOVA_TIME * 0.5, NOVA_TIME * 0.5)
		end
		local ring = pieces.ring
		if ring then
			local wave = FighterScene.image("Ring", ring, 2, holder)
			wave.Position = fist
			FighterScene.grow(wave, 0.15, 2.4, RING_TIME, Enum.EasingStyle.Quad)
			FighterScene.fade(wave, RING_TIME * 0.6, RING_TIME * 0.4)
		end
		FighterScene.after(holder, 0.08, function()
			local purple = pieces.purpleRing
			if purple then
				local wave = FighterScene.image("PurpleRing", purple, 2, holder)
				wave.Position = fist
				FighterScene.grow(wave, 0.15, 2.8, RING_TIME, Enum.EasingStyle.Quad)
				FighterScene.fade(wave, RING_TIME * 0.6, RING_TIME * 0.4)
			end
		end)
	end)

	-- Every enemy glitches out, dust drifting off it, and takes its hit as it pulls back together.
	local random = Random.new()
	for index, spot in scene.targets do
		local start = GLITCH_START + (index - 1) * GLITCH_GAP
		FighterScene.pop(holder, "Spark", pieces.spark, spot.center, start, { from = 0.3, to = 1.4, time = 0.3 })
		FighterScene.after(holder, start, function()
			scene.glitch(index, GLITCH_TIME)
		end)
		local dust = pieces.dust
		if dust then
			for piece = 1, DUST_PIECES do
				local delay = start + (piece - 1) * GLITCH_TIME / (DUST_PIECES + 1)
				FighterScene.after(holder, delay, function()
					local from =
						FighterScene.on(spot, Vector2.new(random:NextNumber(-0.4, 0.4), random:NextNumber(0.2, 0.9)))
					local drift = UDim2.fromScale(random:NextNumber(0.04, 0.09), -random:NextNumber(0.06, 0.12))
					local mote = FighterScene.image("Dust", dust, 5, holder)
					mote.Position = from
					mote.Rotation = random:NextNumber(0, 360)
					FighterScene.tween(mote, DUST_TIME, { Position = from + drift, Rotation = mote.Rotation + 90 })
					FighterScene.grow(mote, 1, 0.4, DUST_TIME)
					FighterScene.fade(mote, DUST_TIME * 0.6, DUST_TIME * 0.4)
				end)
			end
		end
		FighterScene.after(holder, start + GLITCH_TIME, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
end

return GemCataclysm
