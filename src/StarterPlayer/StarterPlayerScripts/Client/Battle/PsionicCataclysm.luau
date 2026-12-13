--!strict
-- Onslay's Psionic Cataclysm (a Big Divine set piece): he holds his ultimate pose and the screen
-- washes red and violet. A spiked ring closes in on the gem in his chest while shards of psionic
-- force stream into it and the gem swells. A huge psionic eye opens in the sky over the
-- battlefield. Then three psionic waves, each almost as tall as the screen, leave his chest one
-- after another and sweep across the whole battlefield: the screen pulses as each goes out, and as
-- a wave reaches an enemy a crushing crescent and a burst break over it (that wave's hit). The
-- third wave is the hardest moment. Afterwards a nova flares over every enemy, the eye closes and
-- the wash lifts. He stays in his place. Pieces: wave, eye, core, ring, crush, burst, nova, shard.

local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)

type Scene = FX.Scene

local ASPECT = BattleLayout.ASPECT
-- The gem in his chest in his ultimate pose, in his heights from his feet.
local CHEST = Vector2.new(0.05, 0.72)
local LIFETIME = 2.95
local POSE_TIME = 2.6
-- The red and violet wash, how dark it gets, and how much darker on each wave's pulse.
local WASH = Color3.fromRGB(80, 8, 60)
local WASH_TRANSPARENCY = 0.35
local PULSE_TRANSPARENCY = 0.15
-- The charge: the ring closing in, and the shards streaming in from this far (his heights).
local CHARGE_TIME = 0.45
local SHARDS = 8
local SHARD_REACH = 1.3
-- The eye in the sky opens at this time, centered between him and the enemies, this high.
local EYE_OPEN = 0.3
local EYE_Y = 0.26
-- When each wave leaves his chest, and how long it takes to cross to the right edge.
local WAVE_STARTS = { 0.6, 1.1, 1.6 }
local WAVE_TIME = 0.7
local WAVE_END_X = 1.15
-- How far (canvas heights) the wave's bottom reaches below his feet.
local WAVE_DROP = 0.08
-- The aftermath.
local NOVA_AT = 2.3
local CLOSE_AT = 2.35

local PsionicCataclysm = {}

function PsionicCataclysm.play(scene: Scene)
	local pieces = scene.pieces
	local sky = FX.holder(scene.groundLayer, "PsionicCataclysmSky", LIFETIME)
	local front = FX.holder(scene.effectLayer, "PsionicCataclysm", LIFETIME)
	local height = scene.hero.height
	local random = Random.new()
	scene.holdPose(POSE_TIME)

	local chest = FX.fromFeet(scene.hero.feet, height, CHEST)

	-- The wash over the battlefield, pulsing darker as each wave goes out.
	local wash = FX.shade(sky, WASH)
	FX.tween(wash, 0.45, { BackgroundTransparency = WASH_TRANSPARENCY })
	for _, start in WAVE_STARTS do
		FX.tweenLater(start, wash, 0.08, { BackgroundTransparency = PULSE_TRANSPARENCY })
		FX.tweenLater(start + 0.1, wash, 0.3, { BackgroundTransparency = WASH_TRANSPARENCY })
	end
	FX.tweenLater(CLOSE_AT, wash, 0.55, { BackgroundTransparency = 1 })

	-- The charge: the ring closes in on his chest, shards stream into it, the gem swells.
	local ring = pieces.ring
	if ring then
		local closing = FX.image("Ring", ring, 3, front)
		closing.Position = chest
		FX.grow(closing, 1.6, 0.5, CHARGE_TIME, Enum.EasingStyle.Quad)
		FX.tween(closing, CHARGE_TIME, { Rotation = 180 }, Enum.EasingStyle.Linear)
		FX.fade(closing, 0.12, CHARGE_TIME)
	end
	local shard = pieces.shard
	if shard then
		for index = 1, SHARDS do
			local angle = index * 2 * math.pi / SHARDS + random:NextNumber(-0.2, 0.2)
			local out =
				UDim2.fromScale(math.cos(angle) * height * SHARD_REACH / ASPECT, math.sin(angle) * height * SHARD_REACH)
			local delay = 0.03 * index
			FX.after(front, delay, function()
				local piece = FX.image("Shard", shard, 4, front)
				piece.Position = chest + out
				piece.Rotation = math.deg(angle) + 90
				FX.tween(piece, 0.28, { Position = chest }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FX.fade(piece, 0.06, 0.24)
			end)
		end
	end
	local core = pieces.core
	if core then
		FX.after(front, 0.1, function()
			local gem = FX.image("Core", core, 5, front)
			gem.Position = chest
			FX.grow(gem, 0.2, 1.1, CHARGE_TIME - 0.1, Enum.EasingStyle.Back)
			FX.tween(gem, 2, { Rotation = 360 }, Enum.EasingStyle.Linear)
			FX.fade(gem, 0.3, CLOSE_AT - 0.1)
		end)
	end

	-- The eye in the sky opens (it widens from a slit), and stays watching until the close.
	local middle = FX.middle(scene.targets)
	local eyeAt = UDim2.fromScale((chest.X.Scale + middle.X.Scale) / 2, EYE_Y)
	local eye = pieces.eye
	if eye then
		FX.after(sky, EYE_OPEN, function()
			local opened = FX.image("Eye", eye, 2, sky)
			opened.Position = eyeAt
			opened.Size = UDim2.fromScale(eye.size.X.Scale, eye.size.Y.Scale * 0.05)
			opened.ImageTransparency = 0.15
			FX.tween(opened, 0.35, { Size = eye.size }, Enum.EasingStyle.Back)
			FX.tweenLater(
				CLOSE_AT - EYE_OPEN,
				opened,
				0.4,
				{ Size = UDim2.fromScale(eye.size.X.Scale * 1.1, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end)
	end
	FX.pop(sky, "EyeFlash", pieces.nova, eyeAt, EYE_OPEN + 0.1, { from = 0.4, to = 1.3, time = 0.4, zIndex = 3 })

	-- The three waves.
	local wave = pieces.wave
	local startX = chest.X.Scale
	local speed = (WAVE_END_X - startX) / WAVE_TIME
	local waveY = scene.hero.feet.Y.Scale + WAVE_DROP - (if wave then wave.size.Y.Scale / 2 else 0)
	for number, start in WAVE_STARTS do
		FX.pop(front, "Release", pieces.nova, chest, start, { from = 0.3, to = 0.75, time = 0.3, zIndex = 5 })
		if wave then
			-- The wave, and a fainter echo just behind it.
			for _, echo in { { lag = 0, transparency = 0.1 }, { lag = 0.07, transparency = 0.55 } } do
				FX.after(front, start + echo.lag, function()
					local sweep = FX.image("Wave", wave, if echo.lag == 0 then 3 else 2, front)
					sweep.Position = UDim2.fromScale(startX, waveY)
					sweep.ImageTransparency = echo.transparency
					FX.grow(sweep, 0.4, 1, 0.15, Enum.EasingStyle.Quad)
					FX.tween(
						sweep,
						WAVE_TIME,
						{ Position = UDim2.fromScale(WAVE_END_X, waveY) },
						Enum.EasingStyle.Linear
					)
					FX.fade(sweep, 0.15, WAVE_TIME - 0.15)
				end)
			end
		end
		-- The wave reaches each enemy: its hit from this wave, if it was still standing.
		for index, spot in scene.targets do
			local hit = FX.hitsOn(scene, index)[number]
			if not hit then
				continue
			end
			local at = start + math.clamp((spot.center.X.Scale - startX) / speed, 0, WAVE_TIME)
			FX.pop(front, "Crush", pieces.crush, spot.center, at, { from = 0.6, to = 1.15, time = 0.35, zIndex = 4 })
			FX.pop(front, "Burst", pieces.burst, spot.center, at + 0.04, { from = 0.4, to = 1, time = 0.3, zIndex = 5 })
			FX.after(front, at, hit.land)
		end
	end
	local last = WAVE_STARTS[#WAVE_STARTS]
	FX.after(front, last + math.clamp((middle.X.Scale - startX) / speed, 0, WAVE_TIME), function()
		scene.impact(middle)
	end)

	-- The aftermath: a nova over every enemy still standing.
	for _, spot in scene.targets do
		FX.pop(front, "Dread", pieces.nova, spot.center, NOVA_AT, { from = 0.3, to = 0.8, time = 0.5, zIndex = 4 })
	end
end

return PsionicCataclysm
