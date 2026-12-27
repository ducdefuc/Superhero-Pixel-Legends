--!strict
-- A new rank (docs/ARENA.md, "The look"): over the fight that earned it the old crest shakes and shatters, the new one
-- slams down in its place, and its name and reward come up. The higher the rank, the more there is to it (SHOWS).
-- The fight's result follows on a tap, or by itself.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local ART = UiIcons.Arena
local at = UDim2.fromScale

-- What a rank's scene has. `shards` fly off at the slam, `shake` is how hard it hits (a share of the screen's
-- height), `torches` rise on their pillars on each side, `rain` falls for as long as it's up.
type Show = {
	shards: number,
	shake: number,
	rings: number,
	laurel: boolean,
	torches: number,
	rain: { Color3 }?,
	sound: string,
}

local GOLD = { LOOK.Gold, C.White, LOOK.Bronze }
local SHOWS: { Show } = {
	{ shards = 18, shake = 0.008, rings = 1, laurel = false, torches = 0, sound = "Rare" },
	{ shards = 22, shake = 0.01, rings = 1, laurel = false, torches = 0, sound = "Rare" },
	-- GOLD's crest has a wreath of its own.
	{ shards = 30, shake = 0.014, rings = 1, laurel = false, torches = 1, sound = "Legendary" },
	{
		shards = 44,
		shake = 0.018,
		rings = 2,
		laurel = true,
		torches = 1,
		rain = { Color3.fromRGB(160, 236, 255), C.White, Color3.fromRGB(70, 170, 255) },
		sound = "Mythic",
	},
	{
		shards = 54,
		shake = 0.022,
		rings = 2,
		laurel = true,
		torches = 2,
		rain = { Color3.fromRGB(226, 130, 255), Color3.fromRGB(150, 60, 255), C.White },
		sound = "Secret",
	},
	{ shards = 72, shake = 0.03, rings = 3, laurel = true, torches = 3, rain = GOLD, sound = "Divine" },
}

-- When things happen, in seconds: the old crest cracks, bursts, the new one lands, its name and its reward come up,
-- a tap counts from there, and it's over by itself.
local SHAKE_AT, BURST_AT, DROP_AT, LAND_AT = 0.45, 1.15, 1.3, 1.56
local NAME_AT, REWARD_AT, OVER_AT = 1.85, 2.3, 9
-- Where the crest is and how tall.
local CREST = Vector2.new(0.5, 0.375)
local CREST_HEIGHT = 0.46
-- The wreath's picture is 552 by 450; a crest in the middle of its branches is 330 in it, a little above its middle.
local WREATH = Vector2.new(552, 450) / 330 * CREST_HEIGHT
-- The pillars: from the middle out, and where their tops are.
local PILLARS = { { x = 0.305, top = 0.62 }, { x = 0.385, top = 0.55 }, { x = 0.463, top = 0.47 } }

local ArenaRankUp = {}

-- Plays it over `parent` for the step from `before` to `place`. `onDone` runs once it's over. Returns what ends it
-- at once, without onDone.
function ArenaRankUp.play(parent: Frame, before: number, place: number, onDone: () -> ()): () -> ()
	local rank, old = ArenaRules.rankAt(place), ArenaRules.rankAt(before)
	local show = SHOWS[math.clamp(place, 1, #SHOWS)]
	local light = rank.color:Lerp(C.White, 0.35)

	local layer = MenuKit.blankButton("ArenaRankUp", C.Ink, at(-1, -1), at(3, 3), parent)
	layer.ZIndex = 90
	layer.BackgroundTransparency = 1
	local stage = MenuKit.frame("Stage", C.Ink, at(1 / 3, 1 / 3), at(1 / 3, 1 / 3), layer)
	stage.BackgroundTransparency = 1
	stage.ZIndex = 91
	stage.ClipsDescendants = false

	local function tween(thing: Instance, seconds: number, style: string, goal: { [string]: any }, into: boolean?)
		TweenService:Create(
			thing,
			TweenInfo.new(
				seconds,
				(Enum.EasingStyle :: any)[style],
				if into then Enum.EasingDirection.In else Enum.EasingDirection.Out
			),
			goal
		):Play()
	end
	-- A picture `height` of the stage's height around a point.
	local function square(name: string, image: string, x: number, y: number, height: number, z: number): ImageLabel
		local made = ArenaTheme.picture(name, image, at(x, y), at(height, height), stage, z)
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.SizeConstraint = Enum.SizeConstraint.RelativeYY
		return made
	end

	-- The arena goes dark, with light from above in the new rank's color.
	tween(layer, 0.35, "Quad", { BackgroundTransparency = 0 })
	local view = ArenaTheme.picture(
		"Colosseum",
		SpriteSheets.backgrounds.ArenaColosseum.image,
		at(-0.5, -0.5),
		at(2, 2),
		stage,
		91,
		Enum.ScaleType.Crop
	)
	view.ImageTransparency = 1
	view.ImageColor3 = rank.color:Lerp(C.White, 0.45)
	tween(view, 0.6, "Quad", { ImageTransparency = 0.5 })

	local rays = square("Rays", UiIcons.Pets.Sunburst, CREST.X, CREST.Y, 1.7, 92)
	rays.ImageColor3 = light
	rays.ImageTransparency = 1
	local wreath = square("Wreath", ART.LaurelLarge, CREST.X, CREST.Y + WREATH.Y * 0.084, 0.1, 94)
	wreath.Visible = false
	local crest = square("Old", ART.RanksLarge[before], CREST.X, CREST.Y, CREST_HEIGHT * 0.6, 95)
	tween(crest, 0.3, "Back", { Size = at(CREST_HEIGHT, CREST_HEIGHT) })
	local flash = MenuKit.frame("Flash", C.White, at(-1, -1), at(3, 3), stage)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 99

	-- Square bits thrown out from the crest, falling as they fade.
	local function burst(count: number, colors: { Color3 }, reach: number)
		for index = 1, count do
			local bit = Instance.new("Frame")
			bit.Name = "Shard"
			bit.BorderSizePixel = 0
			bit.BackgroundColor3 = colors[index % #colors + 1]
			local size = 0.008 + math.random() * 0.016
			bit.SizeConstraint = Enum.SizeConstraint.RelativeYY
			bit.Size = at(size, size)
			bit.AnchorPoint = Vector2.new(0.5, 0.5)
			bit.Position = at(CREST.X, CREST.Y)
			bit.Rotation = math.random(0, 89)
			bit.ZIndex = 96
			bit.Parent = stage
			local angle = (index + math.random()) / count * math.pi * 2
			local far = reach * (0.45 + math.random() * 0.55)
			local life = 0.7 + math.random() * 0.6
			-- The stage is about 16 by 9.
			local x, y = CREST.X + math.cos(angle) * far * 0.5625, CREST.Y + math.sin(angle) * far
			tween(bit, life, "Quart", { Position = at(x, y + 0.1), Rotation = bit.Rotation + math.random(-240, 240) })
			tween(bit, life, "Quad", { BackgroundTransparency = 1 }, true)
			task.delay(life, bit.Destroy, bit)
		end
	end
	local function ring(delay: number)
		task.delay(delay, function()
			if stage.Parent == nil then
				return
			end
			local made = MenuKit.frame("Ring", C.White, at(CREST.X, CREST.Y), at(0.3, 0.3), stage)
			made.BackgroundTransparency = 1
			made.AnchorPoint = Vector2.new(0.5, 0.5)
			made.SizeConstraint = Enum.SizeConstraint.RelativeYY
			made.ZIndex = 93
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = made
			local line = Instance.new("UIStroke")
			line.Thickness = 7
			line.Color = light
			line.Parent = made
			tween(made, 0.75, "Quart", { Size = at(1.8, 1.8) })
			tween(line, 0.75, "Quad", { Transparency = 1, Thickness = 1 })
			task.delay(0.8, made.Destroy, made)
		end)
	end

	-- A pillar comes up out of the floor with its torch on top.
	local function pillar(place: number, side: number)
		if stage.Parent == nil then
			return
		end
		local spot = PILLARS[place]
		local height = 1.12 - spot.top
		local made =
			ArenaTheme.picture("Pillar", ART.Pillar, at(0.5 + side * spot.x, 1.3), at(0.068, height), stage, 94)
		made.AnchorPoint = Vector2.new(0.5, 0)
		made.ScaleType = Enum.ScaleType.Slice
		made.ResampleMode = Enum.ResamplerMode.Pixelated
		made.SliceCenter = Rect.new(39, 54, 105, 144)
		made.SliceScale = 0.34
		ArenaTheme.torch(made, 0.5, 0.03, 0.24 / height, 95, layer)
		tween(made, 0.45, "Back", { Position = at(0.5 + side * spot.x, spot.top) })
	end

	-- What each moment does, in order.
	local jolt = 0
	local steps: { { at: number, run: () -> () } } = {
		{
			at = SHAKE_AT,
			run = function()
				SoundPlayer.play("summon_charge_big")
			end,
		},
		{
			at = BURST_AT,
			run = function()
				crest:Destroy()
				burst(26, { old.color, old.color:Lerp(C.White, 0.5), old.color:Lerp(C.Ink, 0.4) }, 0.5)
				flash.BackgroundTransparency = 0.45
				tween(flash, 0.25, "Quad", { BackgroundTransparency = 1 })
			end,
		},
		{
			at = DROP_AT,
			run = function()
				crest = square("New", ART.RanksLarge[place], CREST.X, CREST.Y, CREST_HEIGHT * 3.4, 95)
				crest.ImageTransparency = 0.7
				tween(crest, LAND_AT - DROP_AT, "Quad", {
					Size = at(CREST_HEIGHT, CREST_HEIGHT),
					ImageTransparency = 0,
				}, true)
			end,
		},
		{
			at = LAND_AT,
			run = function()
				jolt = show.shake
				SoundPlayer.playSummonBurst(show.sound)
				flash.BackgroundColor3 = light
				flash.BackgroundTransparency = 0.15
				tween(flash, 0.45, "Quad", { BackgroundTransparency = 1 })
				burst(show.shards, { rank.color, light, C.White }, 0.55 + show.shake * 14)
				for index = 1, show.rings do
					ring((index - 1) * 0.16)
				end
				tween(rays, 0.5, "Quad", { ImageTransparency = 0.45 })
				if show.laurel then
					wreath.Visible = true
					tween(wreath, 0.5, "Back", { Size = at(WREATH.X, WREATH.Y) })
				end
				for index = 1, show.torches do
					for _, side in { -1, 1 } do
						task.delay(index * 0.14, pillar, index, side)
					end
				end
			end,
		},
		{
			at = NAME_AT,
			run = function()
				SoundPlayer.play("prog_level_up")
				local sign = ArenaTheme.picture("Sign", ART.Title, at(0.5, 0.7), at(0.06, 0.125), stage, 96)
				sign.AnchorPoint = Vector2.new(0.5, 0.5)
				sign.ResampleMode = Enum.ResamplerMode.Pixelated
				sign.ScaleType = Enum.ScaleType.Slice
				sign.SliceCenter = Rect.new(42, 24, 102, 48)
				sign.SliceScale = 0.6
				local name = ArenaKit.text(sign, "Name", rank.name, light, 0.08, 0.16, 0.84, 0.62, nil, 97)
				name.TextTransparency = 1
				tween(sign, 0.35, "Back", { Size = at(0.42, 0.125) })
				tween(name, 0.3, "Quad", { TextTransparency = 0 })
				local head = ArenaKit.text(stage, "RankUp", "RANK UP!", LOOK.Gold, 0.3, 0.02, 0.4, 0.09, nil, 97)
				head.Position = at(0.3, -0.16)
				tween(head, 0.4, "Back", { Position = at(0.3, 0.02) })
			end,
		},
		{
			at = REWARD_AT,
			run = function()
				local plate = ArenaTheme.plate("Reward", at(0.5, 0.79), at(0.36, 0.142), stage, 96)
				plate.AnchorPoint = Vector2.new(0.5, 0)
				plate.BackgroundTransparency = 0.12
				ArenaKit.text(plate, "Where", "CLAIM IT IN RANKS", LOOK.Sand, 0.05, 0.1, 0.9, 0.24, nil, 97)
				ArenaKit.prizeStrip(plate, ArenaKit.rankReward(place), at(0.03, 0.38), at(0.94, 0.54), 97, true)
				local tap = ArenaKit.text(stage, "Tap", "TAP TO CONTINUE", C.White, 0.3, 0.949, 0.4, 0.034, nil, 97)
				TweenService:Create(
					tap,
					TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ TextTransparency = 0.6 }
				):Play()
			end,
		},
	}

	local elapsed, nextStep, nextDrop, over = 0, 1, 0, false
	local frames: RBXScriptConnection
	local function finish()
		if not over then
			over = true
			frames:Disconnect()
			layer:Destroy()
		end
	end
	local function done()
		if not over then
			finish()
			onDone()
		end
	end
	frames = RunService.RenderStepped:Connect(function(dt: number)
		if layer.Parent == nil then
			finish()
			return
		end
		elapsed += dt
		while steps[nextStep] and elapsed >= steps[nextStep].at do
			steps[nextStep].run()
			nextStep += 1
		end
		if elapsed >= SHAKE_AT and elapsed < BURST_AT then
			-- Harder and harder until it breaks.
			local share = (elapsed - SHAKE_AT) / (BURST_AT - SHAKE_AT)
			crest.Rotation = (math.random() - 0.5) * 16 * share
			crest.Position = at(CREST.X + (math.random() - 0.5) * 0.016 * share, CREST.Y)
			local swell = CREST_HEIGHT * (1 + share * share * 0.18)
			crest.Size = at(swell, swell)
		elseif elapsed >= LAND_AT then
			rays.Rotation = (rays.Rotation + dt * 14) % 360
			jolt = math.max(0, jolt - dt * show.shake * 2.4)
			stage.Position = at(1 / 3 + (math.random() - 0.5) * jolt / 3, 1 / 3 + (math.random() - 0.5) * jolt)
			-- It breathes a little.
			local breath = CREST_HEIGHT * (1 + math.sin((elapsed - LAND_AT) * 2.6) * 0.012)
			crest.Size = at(breath, breath)
			if show.rain and elapsed >= nextDrop then
				nextDrop = elapsed + 0.035
				local bit = Instance.new("Frame")
				bit.Name = "Rain"
				bit.BorderSizePixel = 0
				bit.BackgroundColor3 = show.rain[math.random(#show.rain)]
				bit.SizeConstraint = Enum.SizeConstraint.RelativeYY
				bit.Size = at(0.007 + math.random() * 0.01, 0.007 + math.random() * 0.01)
				bit.Rotation = math.random(0, 89)
				local x = math.random() * 1.2 - 0.1
				bit.Position = at(x, -0.15)
				bit.ZIndex = 93
				bit.Parent = stage
				local life = 1.8 + math.random() * 1.4
				tween(bit, life, "Sine", { Position = at(x, 1.15), Rotation = math.random(-300, 300) }, true)
				task.delay(life, bit.Destroy, bit)
			end
		end
		if elapsed >= OVER_AT then
			done()
		end
	end)
	layer.Activated:Connect(function()
		if elapsed >= REWARD_AT then
			SoundPlayer.play("ui_click")
			done()
		end
	end)
	return finish
end

return ArenaRankUp
