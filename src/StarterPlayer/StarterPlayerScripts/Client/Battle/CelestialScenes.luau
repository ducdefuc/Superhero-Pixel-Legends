--!strict
-- Celestial Rush. All targets and second hits come from the server. One scene
-- owns two short-lived layers, behind the line and in front of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Definitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local Theme = require(script.Parent.Parent.BossRush.CelestialTheme)
local FX = require(script.Parent.FighterScene)
local ASPECT = require(script.Parent.BattleLayout).ASPECT

local CelestialScenes = {}
export type Cast = { awakened: boolean, count: number }
type Stage = {
	s: FX.Scene,
	sky: Frame,
	front: Frame,
	boss: Definitions.Boss,
	cast: Cast,
	fan: FX.Piece,
	seal: FX.Piece,
	shot: FX.Piece,
	color: Color3,
	light: Color3,
	core: UDim2,
	mid: UDim2,
}

local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear
local quad = Enum.EasingStyle.Quad
local inward = Enum.EasingDirection.In
local white = Color3.new(1, 1, 1)

local function sized(piece: FX.Piece, height: number): FX.Piece
	return { image = piece.image, size = xy(height * piece.size.X.Scale / piece.size.Y.Scale, height) }
end

-- Preserve the atlas crop: the four relics share a texture with other items.
local function relic(t: Stage, slot: number, at: UDim2, height: number, layer: Frame): ImageLabel
	local item = Sheets.gear[t.boss.items[slot]]
	local label = FX.image("Relic", {
		image = item.image,
		size = xy(height * item.size.X / item.size.Y / ASPECT, height),
	}, 3, layer)
	label.ImageRectOffset = item.offset
	label.ImageRectSize = item.size
	label.Position = at
	return label
end

local function wheel(layer: Frame, art: FX.Piece, at: UDim2, height: number, spin: number, life: number): ImageLabel
	local image = FX.image("Orrery", sized(art, height), 2, layer)
	image.Position = at
	local scale = FX.grow(image, 0.04, 1, math.min(0.34, life * 0.4), Enum.EasingStyle.Back)
	if spin ~= 0 then
		FX.tween(image, life, { Rotation = spin }, linear)
	end
	FX.tweenLater(life * 0.76, scale, life * 0.24, { Scale = 0.01 }, quad, inward)
	FX.fade(image, life * 0.18, life * 0.82)
	return image
end

local function pixel(layer: Frame, at: UDim2, size: UDim2, color: Color3, z: number): Frame
	local part = Instance.new("Frame")
	part.Name = "Starlight"
	part.BorderSizePixel = 0
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.BackgroundColor3 = color
	part.Position = at
	part.Size = size
	part.ZIndex = z
	part.Parent = layer
	return part
end

-- A hot core and a broad colored penumbra. The beam grows from its emitter.
local function beam(t: Stage, a: UDim2, b: UDim2, width: number, travel: number, life: number)
	local length = FX.length(t.front, a, b)
	for j, factor in { 1.8, 1, 0.35 } do
		local ray = pixel(t.front, a, xy(0, width * factor), if j == 3 then white else t.color, j)
		ray.Rotation = FX.angle(t.front, a, b)
		ray.BackgroundTransparency = if j == 1 then 0.7 else 0
		FX.tween(ray, travel, { Position = FX.lerp(a, b, 0.5), Size = xy(length, width * factor) }, linear)
		FX.tweenLater(travel + life, ray, 0.17, { Size = xy(length, 0), BackgroundTransparency = 1 })
	end
end

local function burst(t: Stage, at: UDim2, radius: number)
	for j = 1, 10 do
		local angle = math.rad(j * 36 + 14)
		local offset = xy(math.cos(angle) / ASPECT, math.sin(angle))
		local shard = pixel(t.front, at, xy(radius * 0.13, 0.008), if j % 2 == 0 then white else t.light, 6)
		shard.Rotation = j * 36 + 14
		FX.tween(shard, 0.19 + j % 3 * 0.065, {
			Position = at + xy(offset.X.Scale * radius, offset.Y.Scale * radius),
			BackgroundTransparency = 1,
			Size = xy(0, 0.003),
		})
	end
end

local function contact(t: Stage, hit: FX.Hit, hardest: boolean)
	hit.land()
	burst(t, hit.spot.center, if hardest then 0.23 else 0.13)
	if hardest then
		t.s.impact(hit.spot.center)
	end
end

-- The four melee Celestials take their overhead with them, then hand it
-- back at the live feet, even when the formation moved during the cast.
local function lift(t: Stage): FX.Flyer
	local actor = FX.flyer(t.front, t.s.poses.ultimate, t.s.home())
	t.s.setHidden(true, actor)
	return actor
end

local function retreat(t: Stage, actor: FX.Flyer, at: number)
	FX.after(t.front, at, function()
		FX.showPose(actor, t.s.poses.idle)
		FX.hop(actor, t.s.home(), 0.24, 0.08)
		FX.after(t.front, 0.24, function()
			t.s.setHidden(false)
			actor.frame:Destroy()
		end)
	end)
end

-- Teflan unfolds a galactic survey over the arena. Lines join the actual
-- formation into a constellation. Each node splits down its own meridian.
local function survey(t: Stage)
	local galaxy = wheel(t.sky, t.fan, t.core, 0.45, 86, 1.77)
	FX.tween(galaxy, 0.47, { Position = t.mid - xy(0, 0.22) })
	local previous = t.core
	for i, hit in t.s.hits do
		local to = hit.spot.center
		local from = previous
		previous = to
		FX.after(t.front, 0.18 + i * 0.10, function()
			beam(t, from, to, 0.009, 0.1, 0.62)
			wheel(t.front, t.seal, to, 0.18, 90, 0.83)
		end)
		FX.after(t.front, 0.77 + 0.12 * i, function()
			local high = to - xy(0.04, 0.42)
			beam(t, high, to, 0.036, 0.11, 0.11)
			FX.after(t.front, 0.11, function()
				contact(t, hit, i == #t.s.hits)
				beam(t, to, to + xy(0.024, 0.25), 0.035, 0.045, 0.06)
				FX.pop(t.front, "Orbit", t.shot, hit.spot.feet, 0, { to = 1.6, time = 0.32 })
			end)
		end)
	end
end

-- Hargender walks a luminous ruler across the line. The scale tips toward
-- the most charged hero and a giant plumb weight drops with the Measurer.
local function measure(t: Stage)
	local hits = t.s.hits
	local focus = hits[#hits].spot
	local fulcrum = focus.center - xy(0, 0.27)
	local weight = wheel(t.sky, t.fan, fulcrum, 0.38, 70, 1.62)
	local actor = lift(t)
	FX.hop(actor, fulcrum + xy(0.085, 0.06), 0.57, 0.14)
	local rule = FX.stretch(t.front, "Scale", t.shot, t.core, t.mid - xy(0.23, 0), 1.25, 2)
	rule.Position = t.mid - xy(0, 0.24)
	rule.Rotation = 12
	FX.tween(rule, 0.7, { Position = t.mid, Rotation = -5 })
	FX.fade(rule, 0.18, 0.87)
	for i, hit in hits do
		local last = i == #hits
		FX.after(t.front, if last then 0.48 else 0.35 + 0.09 * i, function()
			wheel(t.front, t.seal, hit.spot.center, if last then 0.27 else 0.14, -95, if last then 0.94 else 0.41)
			if not last then
				contact(t, hit, false)
			end
		end)
	end
	FX.after(t.front, 0.91, function()
		FX.showPose(actor, t.s.poses.attack)
		FX.tween(actor.frame, 0.23, { Position = focus.feet + xy(0.06, 0) }, quad, inward)
		FX.tween(weight, 0.23, { Position = focus.center }, quad, inward)
	end)
	FX.after(t.front, 1.14, function()
		contact(t, hits[#hits], true)
		FX.pop(t.front, "Lock", t.seal, focus.center, 0, { to = 1.48, time = 0.5 })
	end)
	retreat(t, actor, 1.24)
end

-- Gameon harvests light from the line. Only damage feeds the returning
-- stars. A perfect block leaves the vortex empty.
local function harvest(t: Stage)
	local mouth = t.core - xy(0.085, 0.05)
	local vortex = wheel(t.sky, t.fan, t.core, 0.59, -490, 1.86)
	FX.tween(vortex, 0.43, { Position = mouth })
	for i, hit in t.s.hits do
		local delay = 0.43 + i * 0.085
		local to = hit.spot.center
		FX.throw(t.front, "Flare", sized(t.shot, 0.077), mouth, to, 0.23, delay, function()
			if not t.front.Parent then
				return
			end
			contact(t, hit, i == #t.s.hits)
			FX.pop(t.front, "Nova", t.seal, to, 0, { to = 0.82 })
		end)
	end
	for i = 1, t.cast.count do
		local start = t.mid + xy((i - 2.5) * 0.043, 0)
		FX.arc(t.front, "StolenSun", sized(t.seal, 0.10), start, mouth, 0.16 + i * 0.035, 0.43, 0.94 + i * 0.035, 240)
	end
	if t.cast.count > 0 then
		FX.after(t.front, 1.44, function()
			local armor = relic(t, 2, t.s.hero.center, 0.22, t.front)
			FX.grow(armor, 0.15, 1, 0.18)
			FX.fade(armor, 0.28, 0.18)
			wheel(t.front, t.seal, t.s.hero.center, 0.25 + 0.034 * t.cast.count, 70, 0.55)
			t.s.heal()
		end)
	end
end

-- Ezzon opens a mechanical eye. Its pupil tracks the two strongest
-- signatures in order, then its eyelids snap shut.
local function search(t: Stage)
	local eye = FX.lerp(t.core, t.mid, 0.42) - xy(0, 0.16)
	local globe = wheel(t.sky, t.fan, t.core, 0.46, 90, 1.75)
	FX.tween(globe, 0.39, { Position = eye })
	local iris = wheel(t.sky, t.seal, eye, 0.34, -170, 1.71)
	local pupil = relic(t, 4, eye, 0.16, t.front)
	FX.grow(pupil, 0.01, 1, 0.42)
	for i, hit in t.s.hits do
		local to = hit.spot.center
		FX.after(t.front, 0.38 + (i - 1) * 0.46, function()
			local aim = FX.lerp(eye, to, 0.14)
			FX.tween(pupil, 0.15, { Position = aim })
			FX.tween(iris, 0.15, { Position = aim })
			wheel(t.front, t.seal, to, 0.21, 160, 0.58)
			FX.after(t.front, 0.21, function()
				local laser = FX.stretch(t.front, "Sight", t.shot, aim, to, 1.5, 3)
				FX.fade(laser, 0.2, 0.07)
				beam(t, aim, to, 0.024, 0.035, 0.09)
				contact(t, hit, i == #t.s.hits)
				t.s.glitch(hit.target, 0.25)
			end)
		end)
	end
	FX.tweenLater(1.37, pupil, 0.18, { Size = xy(0.09, 0), ImageTransparency = 1 })
end

-- Nezzran runs the planets backward. Each stolen orbit winds a clock
-- hand around his own core, with one tick per successful Slow.
local function borrow(t: Stage)
	local pivot = t.mid - xy(0, 0.12)
	local clock = wheel(t.sky, t.seal, t.core, 0.56, -210, 1.58)
	FX.tween(clock, 0.42, { Position = pivot })
	for i = 1, 12 do
		local rad = math.rad(i * 30)
		local at = pivot + xy(math.sin(rad) * 0.154, -math.cos(rad) * 0.274)
		local tick = pixel(t.sky, at, xy(0.006, if i % 3 == 0 then 0.051 else 0.024), t.light, 3)
		tick.Rotation = i * 30
		FX.grow(tick, 0, 1, 0.12 + i * 0.026)
		FX.tweenLater(0.77 + (12 - i) * 0.043, tick, 0.28, { Position = t.core, BackgroundTransparency = 1 })
	end
	for i, hit in t.s.hits do
		local to = hit.spot.center
		local orbit = wheel(t.front, t.shot, to, 0.053, -180, 1.44)
		FX.after(t.front, 0.62 + i * 0.11, function()
			contact(t, hit, i == #t.s.hits)
			FX.tween(orbit, 0.41, { Position = t.core })
			FX.arc(t.front, "Hour", sized(t.fan, 0.12), to, t.core, 0.22, 0.44, 0, -290)
		end)
	end
	FX.after(t.front, 1.12, function()
		for i = 1, t.cast.count do
			local hand = relic(t, 1, t.core, 0.17, t.front)
			hand.AnchorPoint = Vector2.new(0.18, 0.83)
			hand.Rotation = i * 360 / t.cast.count
			FX.tween(hand, 0.65, { Rotation = hand.Rotation + 310 }, linear)
			FX.fade(hand, 0.26, 0.39)
		end
		t.s.heal()
	end)
end

-- Onege unzips a rotating double helix. The Prober blinks to each
-- occupied slot and the crossing cuts lengthen toward the rear.
local function dissect(t: Stage)
	local actor = lift(t)
	local left = t.mid - xy(0.22, 0)
	local right = t.mid + xy(0.22, 0)
	local helix = {}
	for i = 1, 24 do
		local center = FX.lerp(left, right, i / 24)
		local strand = pixel(t.sky, center, xy(0.005, 0), t.light, 2)
		local top = pixel(t.sky, center, xy(0.012, 0.021), white, 3)
		local bottom = pixel(t.sky, center, top.Size, t.color, 3)
		table.insert(helix, { strand, top, bottom })
	end
	FX.travel(t.sky, 1.46, function(u)
		for i, rung in helix do
			local phase = i * 0.42 - u * 7
			local half = 0.18 * math.sin(phase) * math.min(1, u * 5, (1 - u) * 5)
			rung[1].Size = xy(0.005, 2 * math.abs(half))
			rung[1].BackgroundTransparency = 0.38 + 0.23 * math.cos(phase)
			rung[2].Position = rung[1].Position + xy(0, half)
			rung[3].Position = rung[1].Position - xy(0, half)
			rung[2].Visible = u < 1
			rung[3].Visible = u < 1
		end
	end)
	wheel(t.front, t.fan, t.core, 0.21, 0, 0.46)
	for i, hit in t.s.hits do
		local pos = hit.spot.center
		local at = 0.33 + 0.84 * i / #t.s.hits
		FX.after(t.front, at - 0.18, function()
			local feet = hit.spot.feet + xy(0.056, 0)
			local old = actor.frame.Position - xy(0, t.s.hero.height * 0.5)
			FX.showPose(actor, t.s.poses.attack)
			FX.tween(actor.frame, 0.12, { Position = feet }, quad, inward)
			beam(t, old, pos, 0.012, 0.12, 0.025)
			wheel(t.front, t.seal, pos, 0.16, 135, 0.39)
		end)
		FX.after(t.front, at, function()
			for _, sign in { -1, 1 } do
				local delta = xy(0.06 + i * 0.009, sign * (0.1 + i * 0.017))
				local cut = FX.stretch(t.front, "Incision", t.shot, pos - delta, pos + delta, 1.8, 5)
				FX.fade(cut, 0.18, 0.05)
			end
			contact(t, hit, i == #t.s.hits)
		end)
	end
	retreat(t, actor, 1.28)
end

-- Zyraan turns the sky into a pressure plate. The columns shut from
-- top to bottom and the surviving segments form his Guard.
local function gravity(t: Stage)
	local actor = lift(t)
	local high = t.mid - xy(0, 0.24)
	FX.hop(actor, high + xy(0, 0.12), 0.5, 0.16)
	local field = wheel(t.sky, t.fan, high, 0.19, 0, 1.54)
	field.Rotation = 180
	local seals = {}
	for i, hit in t.s.hits do
		local ring = wheel(t.front, t.seal, hit.spot.center - xy(0, 0.28), 0.165, 240, 1.52)
		seals[i] = ring
		FX.pop(t.sky, "Trial", t.fan, hit.spot.feet, 0.46, { to = 0.37, time = 1, anchor = Vector2.new(0.5, 1) })
	end
	FX.after(t.front, 0.76, function()
		FX.showPose(actor, t.s.poses.attack)
		FX.tween(actor.frame, 0.29, { Position = t.mid + xy(0, 0.09) }, quad, inward)
		FX.tween(field, 0.29, { Position = t.mid + xy(0, 0.06) }, quad, inward)
		for i, hit in t.s.hits do
			local ring = seals[i]
			FX.tween(ring, 0.29, { Position = hit.spot.feet, Size = xy(0.13, 0.045) }, quad, inward)
			local bolt = FX.stretch(t.front, "Gravity", t.shot, ring.Position, hit.spot.feet, 1.25, 2)
			FX.fade(bolt, 0.2, 0.16)
		end
	end)
	FX.after(t.front, 1.05, function()
		for i, hit in t.s.hits do
			contact(t, hit, i == #t.s.hits)
			t.s.knockBack(hit.target, 0.24)
		end
	end)
	retreat(t, actor, 1.19)
	FX.after(t.front, 1.43, function()
		if t.cast.count > 0 then
			wheel(t.front, t.seal, t.s.hero.center, 0.24 + t.cast.count * 0.033, -120, 0.55)
		end
		t.s.heal()
	end)
end

-- Tiamout's first call travels out through the formation. Only charged
-- heroes get a second, inward pulse. The returned sound powers her up.
local function broadcast(t: Stage)
	local voice = t.core - xy(0, 0.05)
	wheel(t.sky, t.fan, voice, 0.37, 180, 1.83)
	for i = 1, 3 do
		FX.after(t.front, 0.17 * i, function()
			local wave = FX.image("Voice", sized(t.shot, 0.15), 2, t.front)
			wave.Position = voice
			wave.Rotation = 90
			FX.tween(wave, 0.59, { Position = t.mid - xy(0.18, 0), Size = xy(0.36, 0.23) }, linear)
			FX.fade(wave, 0.21, 0.38)
		end)
	end
	for i, hit in t.s.hits do
		local echo = i > t.s.openingHits
		local to = hit.spot.center
		local at = if echo then 1.05 + (i - t.s.openingHits) * 0.082 else 0.48 + i * 0.086
		FX.after(t.front, at - 0.25, function()
			local ring = wheel(t.front, t.seal, to, if echo then 0.23 else 0.16, if echo then -165 else 100, 0.47)
			if echo then
				FX.tween(ring, 0.25, { Size = xy(0.016, 0.029) }, quad, inward)
			end
		end)
		FX.after(t.front, at, function()
			contact(t, hit, i == #t.s.hits)
			if echo then
				FX.arc(t.front, "Echo", sized(t.shot, 0.052), to, voice, 0.15, 0.34, 0, 180)
			end
		end)
	end
	FX.after(t.front, 1.48, function()
		t.s.heal()
		FX.pop(t.front, "Resonance", t.seal, voice, 0, { to = 1.47 })
	end)
end

-- Scataan opens a gilded sanctuary. Each hero's path closes under a
-- seal. If his verdict earned regeneration, the light flows back to him.
local function sanctuary(t: Stage)
	local gate = t.mid - xy(0, 0.1)
	local door = FX.image("Sanctuary", sized(t.fan, 0.52), 2, t.sky)
	door.Position = gate
	door.Size = xy(0, 0.52)
	FX.tween(door, 0.43, { Size = sized(t.fan, 0.52).size }, Enum.EasingStyle.Back)
	local key = relic(t, 1, t.core, 0.22, t.front)
	FX.tween(key, 0.59, { Position = gate, Rotation = 315 })
	FX.tweenLater(0.64, key, 0.24, { Rotation = 405 })
	FX.fade(key, 0.19, 0.85)
	for i, hit in t.s.hits do
		local pos = hit.spot.center
		local at = 0.75 + i * 0.105
		local path = FX.stretch(t.sky, "Causeway", t.shot, gate, hit.spot.feet, 0.67, 3)
		FX.fade(path, 0.14, at)
		FX.after(t.front, at - 0.22, function()
			local lock = wheel(t.front, t.seal, gate, 0.21, 180, 0.62)
			FX.tween(lock, 0.22, { Position = pos }, quad, inward)
		end)
		FX.after(t.front, at, function()
			contact(t, hit, i == #t.s.hits)
		end)
	end
	FX.tweenLater(1.11, door, 0.22, { Size = xy(0, 0.52) }, quad, inward)
	if t.cast.count > 0 then
		for i = 1, 4 do
			FX.arc(t.front, "Grace", sized(t.seal, 0.07), gate, t.core, i * 0.048, 0.4, 1.08 + i * 0.05, 240)
		end
		FX.after(t.front, 1.56, function()
			t.s.heal()
			wheel(t.front, t.shot, t.s.hero.center, 0.19, -32, 0.52)
		end)
	end
end

-- Arish suspends a fractured sun over the team and calls the nine
-- previous Celestials as witnesses. The shell falls first, then the core.
local function sentence(t: Stage)
	local sun = xy(math.max(0.24, t.mid.X.Scale - 0.037), 0.428)
	local actor = lift(t)
	FX.hop(actor, sun + xy(0.204, 0.19), 0.47, 0.09)
	local sphere = wheel(t.sky, t.fan, t.core, if t.cast.awakened then 0.56 else 0.43, 115, 1.58)
	FX.tween(sphere, 0.47, { Position = sun })
	for i = 1, 9 do
		local witness = Sheets.enemies[Definitions.BOSSES[i].id].icon
		local face = FX.image("Witness", { image = witness.image, size = xy(0.068 / ASPECT, 0.068) }, 3, t.sky)
		-- Arc around the left limb of the sun, clear of the boss meter.
		local r = math.rad(120 + i * 17)
		face.Position = sun + xy(0.198 * math.cos(r), 0.349 * math.sin(r))
		FX.grow(face, 0.01, 1, 0.09 + i * 0.037)
		FX.tweenLater(0.68, face, 0.33, { Position = sun, ImageTransparency = 1 }, quad, inward)
	end
	for i = 1, t.s.openingHits do
		local hit = t.s.hits[i]
		FX.after(t.front, 0.44, function()
			beam(t, sun, hit.spot.center, 0.015, 0.2, 0.085)
		end)
		FX.after(t.front, 0.64, function()
			contact(t, hit, i == #t.s.hits)
			FX.pop(t.front, "Fault", t.shot, hit.spot.feet, 0, { to = 1.65, time = 0.74 })
		end)
	end
	FX.after(t.front, 0.95, function()
		FX.showPose(actor, t.s.poses.attack)
		FX.tween(actor.frame, 0.29, { Position = t.mid + xy(0.07, 0.12) }, quad, inward)
		FX.tween(sphere, 0.29, { Position = t.mid }, quad, inward)
	end)
	FX.after(t.front, 1.24, function()
		for i = t.s.openingHits + 1, #t.s.hits do
			local hit = t.s.hits[i]
			FX.pop(
				t.front,
				"Judgment",
				t.seal,
				hit.spot.feet,
				0,
				{ to = 1.8, time = 0.53, anchor = Vector2.new(0.5, 1) }
			)
			contact(t, hit, i == #t.s.hits)
			t.s.knockBack(hit.target, 0.43)
		end
		for j = 1, 10 do
			local r = math.rad(j * 36)
			local to = t.mid + xy(math.cos(r) * 0.29, math.sin(r) * 0.48)
			FX.arc(t.front, "Crust", sized(t.fan, 0.062), t.mid, to, 0.1, 0.46, 0, j * 45)
		end
	end)
	retreat(t, actor, 1.35)
end

local moves: { [string]: (Stage) -> () } = {
	Teflan = survey,
	Hargender = measure,
	Gameon = harvest,
	Ezzon = search,
	Nezzran = borrow,
	Onege = dissect,
	Zyraan = gravity,
	Tiamout = broadcast,
	Scataan = sanctuary,
	Arish = sentence,
}

function CelestialScenes.play(scene: FX.Scene, boss: Definitions.Boss, cast: Cast)
	local style = Theme.styleFor(boss.id)
	local sky = FX.holder(scene.groundLayer, boss.id .. "Sky", 2.22)
	local front = FX.holder(scene.effectLayer, boss.id .. "Special", 2.22)
	local shot = assert(Sheets.enemies[boss.id].effect, "Missing Celestial projectile")
	local center = FX.middle(scene.targets)
	local t: Stage = {
		s = scene,
		sky = sky,
		front = front,
		boss = boss,
		cast = cast,
		fan = scene.pieces.fan,
		seal = scene.pieces.slam,
		shot = {
			image = shot.image,
			size = xy(shot.size.X / ASPECT / Sheets.canvasPixels, shot.size.Y / Sheets.canvasPixels),
		},
		color = style.accent,
		light = style.accent2,
		core = scene.onHero(Vector2.new(0, 0.64)),
		mid = center,
	}
	local shade = FX.shade(sky, style.bgBottom)
	shade.Size = xy(4, 1)
	shade.Position = xy(-1.5, 0)
	-- A drifting field keeps the edges alive on wide displays.
	for i = 1, 40 do
		local point = xy((i * 0.618 % 1) * 2 - 0.5, (i * 0.347) % 1)
		local height = if i % 4 == 0 then 0.009 else 0.004
		local mote = pixel(sky, point, xy(height / ASPECT, height), if i % 3 == 0 then t.light else white, 1)
		mote.BackgroundTransparency = 0.28 + i % 5 * 0.1
		FX.tween(mote, 1.8, { Position = point - xy(0.034, 0.06 + height * 8), BackgroundTransparency = 1 })
	end
	FX.tween(shade, 0.26, { BackgroundTransparency = if cast.awakened then 0.075 else 0.21 })
	FX.tweenLater(1.38, shade, 0.56, { BackgroundTransparency = 1 })
	scene.holdPose(1.47)
	for i = 1, 14 do
		local r = math.rad(i * 137.5)
		local pos = t.core + xy(math.cos(r) * 0.18, math.sin(r) * 0.32)
		local star = pixel(front, pos, xy(0.005, 0.009), if i % 2 == 0 then white else t.light, 3)
		FX.tween(
			star,
			0.18 + i * 0.018,
			{ Position = t.core, Rotation = 180, BackgroundTransparency = 1 },
			quad,
			inward
		)
	end
	-- At half HP the Divine drop wakes up behind its owner.
	if cast.awakened then
		local anchor = t.core + xy(0.105, -0.084)
		local crest = relic(t, 4, t.core, 0.26, sky)
		FX.grow(crest, 0.04, 1, 0.37, Enum.EasingStyle.Back)
		FX.tween(crest, 0.52, { Position = anchor, Rotation = -12 })
		FX.tweenLater(0.91, crest, 0.37, { Position = t.core, Rotation = 26, ImageTransparency = 1 }, quad, inward)
		burst(t, t.core, 0.29)
	end
	moves[boss.id](t)
	-- Also releases heals triggered by hero passives during the attack.
	FX.after(front, 1.66, scene.heal)
end

return CelestialScenes
