--!strict
-- Infinity draws the stars out of his palms and folds the spiral into a single
-- point. Keep the detonation and any fourth-star hits inside the ultimate gap.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)
local View = require(script.Parent.Parent.FighterView)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT
local Sheets = require(game:GetService("ReplicatedStorage").Features.Sprites.SpriteSheets)
local SceneClock = require(script.Parent.Parent.SceneClock)

local Galaxy = {}
local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear
local colors =
	{ Color3.fromRGB(102, 131, 255), Color3.fromRGB(103, 229, 255), Color3.fromRGB(205, 137, 255), Color3.new(1, 1, 1) }
local LIFE = 2.28
local NOVA = 1.12
local BURST = 0.235

-- An inclined orbit, in canvas heights. Project its depth onto a tilted disc.
local function orbit(angle: number, radius: number): UDim2
	local x, y = math.cos(angle) * radius, math.sin(angle) * radius * 0.52
	return xy((x * 0.97 + y * 0.24) / ASPECT, y * 0.97 - x * 0.24)
end

-- Two arms rotate faster as the disc contracts. The field behind the fight
-- stays still until the black hole pulls those stars inward too.
local function vortex(sky: Frame, front: Frame, at: UDim2, twin: boolean)
	local motes: { Frame } = {}
	for i = 1, 64 do
		local bright = i % 7 == 0
		local dot = Kit.pixel(
			if i <= 44 then front else sky,
			at,
			if bright then 0.008 else 0.004,
			colors[i % 4 + 1],
			if bright then 5 else 2
		)
		motes[i] = dot
	end
	FX.travel(front, NOVA, function(u)
		local pull = math.clamp((u - 0.42) / 0.55, 0, 1)
		local radius = (1 - pull * pull) * (if twin then 0.48 else 0.41)
		local spin = u * (3.5 + u * u * 5)
		for i, dot in motes do
			local f = (i * 0.618) % 1
			if i <= 44 then
				local angle = spin + f * 3.8 + (i % 2) * math.pi
				dot.Position = at + orbit(angle, radius * (0.1 + f * 0.9))
				dot.Rotation = math.deg(angle)
			else
				local a = i * 2.4 + spin * pull * 0.17
				dot.Position = at
					+ xy(
						math.cos(a) * 0.63 * (1 - pull ^ 3) * (0.55 + f),
						math.sin(a) * 0.5 * (1 - pull ^ 3) * (0.55 + f)
					)
			end
			dot.BackgroundTransparency =
				math.max(1 - math.min(1, u * 5), if pull == 1 then 1 else 0.12 + 0.12 * math.sin(13 * u + i))
		end
	end)
end

-- A comet leaving Infinity's hands curls into the same orbit as the disc.
local function seed(front: Frame, p: { [string]: FX.Piece }, from: UDim2, at: UDim2, side: number)
	local star = FX.image("Comet", Kit.sized(p.supernova, 0.088), 6, front)
	local tail = {}
	for i = 1, 10 do
		tail[i] = Kit.pixel(front, from, 0.012 - i * 0.0008, colors[1 + i % 4], 4)
	end
	local function path(t: number)
		return FX.lerp(from, at, t) + xy(0, side * 0.072 * math.sin(t * math.pi))
	end
	FX.travel(front, 0.41, function(u)
		star.Position = path(math.min(u * 1.35, 1))
		star.Rotation = side * 180 * u
		for i, dot in tail do
			dot.Position = path(math.clamp(u * 1.35 - i * 0.032, 0, 1))
			dot.BackgroundTransparency = u * u
		end
	end)
	FX.fade(star, 0.1, 0.28)
end

local function collapse(front: Frame, p: { [string]: FX.Piece }, at: UDim2, twin: boolean)
	local size = if twin then 1.075 else 1
	local disc = FX.image("Spiral", Kit.sized(p.galaxy, 0.326 * size), 3, front)
	disc.Position = at
	disc.Rotation = -32
	local grow = FX.grow(disc, 0.015, 1, 0.42, Enum.EasingStyle.Quad)
	FX.tween(disc, 0.83, { Rotation = 226 }, linear)
	FX.tweenLater(0.52, grow, 0.31, { Scale = 0.01 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.fade(disc, 0.13, 0.69)
	-- Satellite galaxies accelerate toward opposite edges of the core.
	for _, side in { -1, 1 } do
		local arm = FX.image("Satellite", Kit.sized(p.galaxySmall, 0.115 * size), 4, front)
		FX.travel(front, 0.82, function(u)
			local angle = u * (2.5 + 3.4 * u) + (if side == 1 then 0 else math.pi)
			arm.Position = at + orbit(angle, 0.289 * size * (1 - u ^ 4))
			arm.Rotation = math.deg(angle)
			arm.ImageTransparency = math.max(1 - u * 4, u ^ 8)
		end)
	end
	FX.after(front, 0.48, function()
		local disk = FX.image("Accretion", Kit.sized(p.galaxyFlat, 0.177 * size), 5, front)
		disk.Position = at
		local ring = FX.grow(disk, 0.08, 1.3, 0.24)
		FX.tweenLater(0.24, ring, 0.31, { Scale = 0 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		Sound.play("ult_portal_rip", { volume = 0.67, pitch = 1.22 })
	end)
	for i, part in { p.blackHole, p.blackHoleMid, p.blackHoleSmall } do
		local start = ({ 0.52, 0.83, 0.965 })[i]
		local lifetime = ({ 0.31, 0.135, 0.102 })[i]
		FX.after(front, start, function()
			local hole = FX.image("Horizon" .. i, Kit.sized(part, ({ 0.263, 0.158, 0.082 })[i] * size), 6, front)
			hole.Position = at
			FX.tween(hole, lifetime, { Rotation = -98 }, linear)
			if i == 1 then
				local pulse = FX.grow(hole, 0.035, 1, 0.11)
				FX.tweenLater(0.18, pulse, 0.13, { Scale = 0.65 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			else
				FX.grow(hole, 1, if i == 2 then 0.55 else 0.025, lifetime, linear)
			end
			SceneClock.delay(lifetime, hole.Destroy, hole)
		end)
	end
end

local function explode(scene: FX.Scene, front: Frame, sky: Frame, at: UDim2)
	local p = scene.pieces
	FX.pop(front, "WhiteStar", Kit.sized(p.starBurst, 0.49), at, 0, { from = 0.025, time = 0.54, zIndex = 7 })
	Kit.burst(front, at, 0.55, colors, 32)
	for i, ring in { p.ripplesSmall, p.ripples } do
		FX.pop(
			front,
			"Wave" .. i,
			Kit.sized(ring, 0.22 + 0.13 * i),
			at,
			(i - 1) * 0.095,
			{ from = 0.04, time = 0.62, zIndex = 3 }
		)
	end
	for i, spot in scene.targets do
		local center = Kit.center(spot)
		local feet = center + xy(0, spot.height * 0.5)
		local ray = FX.stretch(front, "Starlight", Kit.sized(p.starBurst, 0.068), at, center, 1, 4)
		FX.fade(ray, 0.14, 0.075)
		FX.pop(sky, "ShockRing", Kit.sized(p.ripples, 0.123), feet, 0.03, { time = 0.58, from = 0.1 })
		FX.pop(front, "CometHit", Kit.sized(p.supernova, 0.171), center, 0.035, { time = 0.36 })
		Kit.burst(front, center, 0.158, colors, 9)
		for _, hit in FX.hitsOn(scene, i) do
			hit.land()
		end
		scene.knockBack(i, 0.32)
	end
	scene.heal()
	-- Give the painted star a few frames before the shared flash and comic word.
	FX.after(front, 0.125, function()
		scene.impact(FX.middle(scene.targets))
	end)
end

function Galaxy.play(scene: FX.Scene, cast: Kit.Cast)
	local sky = FX.holder(scene.groundLayer, "DeepSpace", LIFE)
	local front = FX.holder(scene.effectLayer, "GalaxyCollapse", LIFE)
	local p = scene.pieces
	local center = FX.middle(scene.targets)
	local at = xy(math.clamp(center.X.Scale - 0.126, 0.173, 0.202), 0.337)
	scene.holdPose(1.38)
	Kit.wash(sky, Color3.fromRGB(2, 4, 27), 0.91, 1.47)
	for _, side in { -1, 1 } do
		local hand = scene.onHero(Vector2.new(0.45 * side, 0.87))
		Kit.hold(front, "Palm", Kit.sized(p.star, 0.081), hand, 0, 0.57, { spin = side * 120 })
		seed(front, p, hand, at, side)
	end
	vortex(sky, front, at, cast.awakened)
	FX.after(front, 0.03, function()
		collapse(front, p, at, cast.awakened)
	end)
	FX.after(front, NOVA, function()
		explode(scene, front, sky, at)
	end)
end

-- Infinity's marks and Infinity Edge use the same art. Only a mark on a
-- hero closes into the fourth-star circle. A fast Twin bolt must not rewind
-- the count while a Galaxy Collapse mark is still travelling.
local due: { [Frame]: number } = setmetatable({}, { __mode = "k" }) :: any
function Galaxy.mark(view: View.FighterView, count: number, fromCast: boolean, flight: number)
	local root = view.root
	-- `due` holds real times (os.clock); the scene's own seconds go at its SceneClock rate.
	local now = os.clock()
	local rate = SceneClock.rate()
	local time = math.max(now + (if fromCast then NOVA else flight) / rate, due[root] or 0)
	due[root] = time + (if count == 0 then BURST else 0.012) / rate
	FX.after(root, (time - now) * rate, function()
		if not view.alive then
			return
		end
		if count > 0 then
			View.setStars(view, count)
			return
		end
		View.setStars(view, 4)
		local diamond = view.statusRow:FindFirstChild("Stars")
		if not diamond then
			return
		end
		local pieces = Sheets.enemies.Infinity.ultimateEffects
		FX.after(diamond, 0.115, function()
			local glyph = diamond:FindFirstChild("Mark") :: ImageLabel
			glyph.Image = pieces.starCircle.image
			glyph.ImageColor3 = Color3.fromRGB(204, 244, 255)
		end)
		-- A Twin bolt may replace the glyph on this very frame. The nova
		-- belongs to the target, so that replacement cannot cancel it.
		FX.after(root, math.max(0, time + BURST / rate - os.clock()) * rate, function()
			if diamond.Parent then
				diamond:Destroy()
			end
			local flash = FX.image("Constellation", {
				image = pieces.supernova.image,
				size = xy(0.16 / ASPECT / view.root.Size.X.Scale, 0.16 / view.height),
			}, 10, root)
			flash.Position = xy(0.5, -0.05 / view.height)
			FX.grow(flash, 0.09, 1, 0.085)
			FX.fade(flash, 0.21, 0.08)
			SceneClock.delay(0.31, flash.Destroy, flash)
		end)
	end)
end

function Galaxy.burstDelay(view: View.FighterView): number
	return math.max(0, (due[view.root] or 0) - os.clock())
end

-- The Twin is a live fighter from the instant it spawns. Its sprite
-- emerges through the portal while its real root moves to the front.
function Galaxy.form(layer: Frame, boss: View.FighterView, twin: View.FighterView)
	local gate = FX.holder(layer, "TwinPortal", 1.58)
	local p = View.ultimatePieces(boss)
	local source = View.center(boss)
	local sprite = twin.sprite
	if sprite then
		sprite.ImageTransparency = 1
		FX.tweenLater(0.1, sprite, 0.38, { ImageTransparency = 0.35 })
	end
	Kit.hold(gate, "Portal", Kit.sized(p.portal, 0.36), source, 0, 1.08, { spin = -132, out = 0.32 })
	Kit.hold(gate, "Spiral", Kit.sized(p.swirlDark, 0.251), source, 0, 0.88, { spin = 220 })
	local wisp = FX.image("Swirl", Kit.sized(p.swirl, 0.29), 3, gate)
	local stars = {}
	for i = 1, 14 do
		stars[i] = FX.image("Spark", Kit.sized(p.star, if i % 3 == 0 then 0.036 else 0.019), 5, gate)
	end
	FX.travel(gate, 0.83, function(u)
		if not twin.root.Parent then
			return
		end
		local dest = View.center(twin)
		wisp.Position = dest
		wisp.Rotation = -280 * u
		wisp.ImageTransparency = u * u
		for i, star in stars do
			local t = math.clamp(1.42 * u - 0.03 * i, 0, 1)
			star.Position = FX.lerp(source, dest, t) + orbit(2.4 * i - t * 5, 0.15 * math.sin(math.pi * t))
			star.ImageTransparency = t * t
		end
	end)
end

function Galaxy.release(layer: Frame, twin: View.FighterView, fighters: { [number]: View.FighterView })
	local front = FX.holder(layer, "TwinRelease", 1.22)
	local source = View.center(twin)
	local p = View.ultimatePieces(twin)
	FX.pop(front, "Nova", Kit.sized(p.starBurst, 0.26), source, 0, { time = 0.42 })
	Kit.burst(front, source, 0.27, colors, 16)
	for _, hero in fighters do
		if hero.info.side ~= "Hero" or not hero.alive then
			continue
		end
		local star = FX.image("Might", Kit.sized(p.star, 0.065), 5, front)
		FX.travel(front, 0.42, function(u)
			if not hero.root.Parent then
				return
			end
			local pos = FX.lerp(source, View.center(hero), u) - xy(0, 0.145 * math.sin(math.pi * u))
			star.Position = pos
			star.Rotation = 180 * u
			if u >= 1 then
				star.Visible = false
				FX.pop(front, "Gift", Kit.sized(p.starBurst, 0.107), pos, 0, { time = 0.44 })
				Kit.burst(front, pos, 0.115, colors, 8)
			end
		end)
	end
end

return Galaxy
