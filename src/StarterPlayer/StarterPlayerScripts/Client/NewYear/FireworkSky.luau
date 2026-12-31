--!strict
-- The city at midnight the New Year event's fireworks go up over (docs/NEW_YEAR_EVENT.md, "The look"): rockets climb from
-- the barge on the river to where they're sent, burst behind the skyline, light the city up and shine in the water. Far
-- off, small ones go up by themselves. FireworksPage sends the rockets and says what each one bursts into; the caller
-- steps it. The art: tools/ui/make_new_year_art.py. Places are shares of the page, 0 to 1.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local ART = Icons.NewYear
local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)
local rgb = Color3.fromRGB

-- The scene's own pixels (make_new_year_art.py), and where in them the river, the railing and the barge are.
local WIDE, HIGH = 340, 186
local SHORE, RAILING = 118 / HIGH, 143 / HIGH
local BARGE_LEFT, BARGE_TOP, BARGE_WIDE, BARGE_HIGH = 121, 126, 98, 21
-- Where rockets start: anywhere along the barge.
local DECK, DECK_REACH = 129 / HIGH, 36 / WIDE
-- A burst's picture has 4 x 4 frames.
local CELL, GRID = 200, 4
local FRAMES = GRID * GRID
-- The city's color with nothing in the sky, and how quickly a burst's light on it goes (a second).
local NIGHT, FADE = rgb(196, 190, 220), 3.6
-- Sparks a rocket drops, and how many there are at most.
local SPARK_EVERY, SPARKS_MOST = 0.035, 90
-- Seconds a rocket waits at the top for what it bursts into.
local HOVER = 2.5

-- One picture of a burst: how big (a share of the page's height) and how long after the first it opens.
export type Part = { kind: string, color: Color3, size: number, after: number? }
export type Show = {
	parts: { Part },
	seconds: number,
	-- How much it lights the city up, and whether it shakes it.
	light: number,
	shake: number?,
	-- How it sounds.
	volume: number,
	pitch: number,
}

export type Rocket = {
	body: ImageLabel,
	trail: Frame,
	from: Vector2,
	to: Vector2,
	bend: number,
	seconds: number,
	-- Below 0 it still waits on the barge.
	age: number,
	dropped: number,
	launched: boolean,
	special: boolean,
	-- What it bursts into, or nil while nobody knows yet.
	show: () -> Show?,
	onBurst: (place: Vector2) -> (),
}

type Burst = {
	color: ImageLabel,
	hot: ImageLabel,
	glow: ImageLabel,
	smoke: ImageLabel,
	mirror: ImageLabel,
	age: number,
	seconds: number,
	frame: number,
	part: Part,
	place: Vector2,
	quiet: boolean,
	-- What to do as it opens: the first part's light, sound and news.
	opens: (() -> ())?,
}

type Spark = { frame: Frame, at: Vector2, speed: Vector2, age: number, seconds: number }

export type Sky = {
	-- The part of the page that takes taps on the sky.
	tap: TextButton,
	-- Sends a rocket up to `to`, `after` seconds from now.
	launch: (to: Vector2, after: number, show: () -> Show?, onBurst: (place: Vector2) -> ()) -> Rocket,
	-- Turns a rocket on its way into the special one: slow and golden, to the middle of a darkened sky.
	makeSpecial: (rocket: Rocket) -> (),
	-- Words that rise from a burst.
	say: (place: Vector2, text: string, icon: string?, color: Color3, size: number) -> (),
	-- How many rockets haven't burst yet.
	flying: () -> number,
	step: (dt: number) -> (),
	-- Everything in the sky is gone at once.
	clear: () -> (),
	preload: () -> (),
}

local FireworkSky = {}

FireworkSky.COLORS = {
	rgb(255, 88, 116),
	rgb(255, 206, 84),
	rgb(84, 214, 255),
	rgb(186, 122, 255),
	rgb(112, 244, 150),
	rgb(255, 140, 70),
	rgb(255, 128, 214),
	rgb(236, 240, 255),
}

local rng = Random.new()

local function picture(parent: Instance, name: string, image: string, z: number): ImageLabel
	local made = Theme.icon(name, image, at(0.5, 0.5), at(1, 1), parent, false)
	made.AnchorPoint = CENTER
	made.ZIndex = z
	return made
end

function FireworkSky.create(page: Frame): Sky
	-- A little bigger than the page, so that a shake never shows its edge.
	local world = MoreKit.frame("Sky", at(0.5, 0.5), at(1.012, 1.012), page, 1)
	world.AnchorPoint = CENTER
	local sky = picture(world, "Night", ART.Sky, 1)
	sky.ScaleType = Enum.ScaleType.Stretch
	local city = picture(world, "City", ART.City, 5)
	city.ScaleType = Enum.ScaleType.Stretch
	local water = MoreKit.frame("Water", at(0, SHORE), at(1, RAILING - SHORE), world, 6)
	water.ClipsDescendants = true
	-- The barge again, over what shines in the water.
	local barge = picture(world, "Barge", ART.City, 7)
	barge.AnchorPoint = Vector2.zero
	barge.ScaleType = Enum.ScaleType.Stretch
	barge.ImageRectOffset = Vector2.new(BARGE_LEFT, BARGE_TOP) * 3
	barge.ImageRectSize = Vector2.new(BARGE_WIDE, BARGE_HIGH) * 3
	barge.Position = at(BARGE_LEFT / WIDE, BARGE_TOP / HIGH)
	barge.Size = at(BARGE_WIDE / WIDE, BARGE_HIGH / HIGH)

	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.Size = at(1, 1)
	tap.ZIndex = 9
	tap.Parent = page

	local rockets: { Rocket } = {}
	local idleRockets: { { body: ImageLabel, trail: Frame } } = {}
	local bursts: { Burst } = {}
	local idleBursts: { Burst } = {}
	local sparks: { Spark } = {}
	local idleSparks: { Frame } = {}
	local light, lightColor, shake = 0, C.White, 0
	-- How dark the sky is for the special rocket, 0 to 1, and where it's going.
	local dark, darkTo = 0, 0
	local elapsed, farAt = 0, 0.6

	local function newBurst(): Burst
		local idle = table.remove(idleBursts)
		if idle then
			return idle
		end
		local glow = picture(world, "Glow", "rbxasset://textures/glow.png", 2)
		glow.ResampleMode = Enum.ResamplerMode.Default
		glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local color = picture(world, "Burst", "", 3)
		color.SizeConstraint = Enum.SizeConstraint.RelativeYY
		color.ImageRectSize = Vector2.new(CELL, CELL)
		local hot = picture(world, "Hot", "", 4)
		hot.SizeConstraint = Enum.SizeConstraint.RelativeYY
		hot.ImageRectSize = Vector2.new(CELL, CELL)
		-- What's left of it: a cloud in its light that drifts off.
		local smoke = picture(world, "Smoke", ART.Smoke, 2)
		smoke.SizeConstraint = Enum.SizeConstraint.RelativeYY
		-- Upside down in the water.
		local mirror = picture(water, "Mirror", "", 6)
		mirror.ScaleType = Enum.ScaleType.Stretch
		mirror.ImageRectSize = Vector2.new(CELL, -CELL)
		return {
			color = color,
			hot = hot,
			glow = glow,
			smoke = smoke,
			mirror = mirror,
			age = 0,
			seconds = 1,
			frame = -1,
			part = { kind = "peony", color = C.White, size = 0.4 },
			place = Vector2.zero,
			quiet = false,
			opens = nil,
		}
	end

	local function hide(burst: Burst)
		burst.color.Visible = false
		burst.hot.Visible = false
		burst.glow.Visible = false
		burst.smoke.Visible = false
		burst.mirror.Visible = false
	end

	local function open(place: Vector2, part: Part, seconds: number, quiet: boolean, opens: (() -> ())?)
		local burst = newBurst()
		burst.age, burst.seconds, burst.frame = -(part.after or 0), seconds, -1
		burst.part, burst.place, burst.quiet, burst.opens = part, place, quiet, opens
		hide(burst)
		burst.color.Image, burst.hot.Image = ART.Bursts[part.kind], ART.Sparks[part.kind]
		burst.color.ImageColor3 = part.color
		burst.color.ImageTransparency = if quiet then 0.35 else 0
		burst.hot.ImageTransparency = if quiet then 0.5 else 0
		for _, label in { burst.color, burst.hot } do
			label.Position = at(place.X, place.Y)
			label.Size = at(part.size, part.size)
		end
		burst.glow.ImageColor3 = part.color
		burst.glow.Position = at(place.X, place.Y)
		burst.glow.Size = at(part.size * 2.6, part.size * 2.6)
		burst.smoke.ImageColor3 = part.color:Lerp(rgb(150, 140, 190), 0.55)
		-- In the water a thing is as far under the shore as it's over it, pressed together.
		local press = 0.42
		local deep = RAILING - SHORE
		burst.mirror.Image = ART.Bursts[part.kind]
		burst.mirror.ImageColor3 = part.color
		burst.mirror.Position = at(place.X, (SHORE - place.Y) * press / deep)
		burst.mirror.Size = at(part.size * HIGH / WIDE, part.size * press / deep)
		table.insert(bursts, burst)
	end

	local function stepBursts(dt: number)
		for index = #bursts, 1, -1 do
			local burst = bursts[index]
			burst.age += dt
			local t = burst.age / burst.seconds
			if t >= 1 then
				hide(burst)
				table.remove(bursts, index)
				table.insert(idleBursts, burst)
			elseif t >= 0 then
				local frame = math.floor(t * FRAMES)
				if frame ~= burst.frame then
					if burst.frame < 0 then
						burst.color.Visible, burst.hot.Visible = true, true
						burst.glow.Visible = not burst.quiet
						burst.mirror.Visible = not burst.quiet
						local opens = burst.opens
						if opens then
							opens()
						end
					end
					burst.frame = frame
					local corner = Vector2.new(frame % GRID * CELL, frame // GRID * CELL)
					burst.color.ImageRectOffset = corner
					burst.hot.ImageRectOffset = corner
					burst.mirror.ImageRectOffset = corner + Vector2.new(0, CELL)
				end
				burst.glow.ImageTransparency = 0.35 + 0.65 * math.min(1, t * 1.5)
				burst.mirror.ImageTransparency = 0.25 + 0.75 * t
				local smoking = t > 0.3 and not burst.quiet
				burst.smoke.Visible = smoking
				if smoking then
					local gone = (t - 0.3) / 0.7
					local wide = burst.part.size * (0.55 + 0.35 * gone)
					burst.smoke.Size = at(wide, wide)
					burst.smoke.Position = at(burst.place.X + 0.02 * gone, burst.place.Y + 0.01 * gone)
					burst.smoke.ImageTransparency = 0.62 + 0.38 * math.abs(2 * gone - 0.6) / 1.4
				end
			end
		end
	end

	local function drop(place: Vector2, speed: Vector2, color: Color3, seconds: number, size: number)
		if #sparks >= SPARKS_MOST then
			return
		end
		local frame = table.remove(idleSparks)
		if frame == nil then
			local made = Instance.new("Frame")
			made.Name = "Spark"
			made.AnchorPoint = CENTER
			made.BorderSizePixel = 0
			made.SizeConstraint = Enum.SizeConstraint.RelativeYY
			made.ZIndex = 7
			made.Parent = world
			frame = made
		end
		local shown = frame :: Frame
		shown.BackgroundColor3 = color
		shown.Size = at(size, size)
		shown.Visible = true
		table.insert(sparks, { frame = shown, at = place, speed = speed, age = 0, seconds = seconds })
	end

	local function stepSparks(dt: number)
		for index = #sparks, 1, -1 do
			local spark = sparks[index]
			spark.age += dt
			local t = spark.age / spark.seconds
			if t >= 1 then
				spark.frame.Visible = false
				table.insert(idleSparks, spark.frame)
				table.remove(sparks, index)
			else
				spark.speed += Vector2.new(0, 0.35 * dt)
				spark.at += spark.speed * dt
				spark.frame.Position = at(spark.at.X, spark.at.Y)
				spark.frame.BackgroundTransparency = t * t
			end
		end
	end

	-- Where a rocket is at `t` (0 to 1): fast off the barge, slower towards the top, in a slight bend.
	local function pathOf(rocket: Rocket, t: number): Vector2
		local out = if rocket.special then t * t * (3 - 2 * t) else 1 - (1 - t) ^ 2.1
		local place = rocket.from:Lerp(rocket.to, out)
		return place + Vector2.new(math.sin(out * math.pi) * rocket.bend, 0)
	end

	local function dress(rocket: Rocket)
		local size = if rocket.special then 1.7 else 1
		rocket.body.Size = at(0.078 * size, 0.078 * size)
		rocket.trail.BackgroundColor3 = if rocket.special then C.GoldLight else rgb(255, 196, 110)
	end

	local function launch(to: Vector2, after: number, show: () -> Show?, onBurst: (place: Vector2) -> ()): Rocket
		local idle = table.remove(idleRockets)
		if idle == nil then
			local trail = Instance.new("Frame")
			trail.Name = "Trail"
			trail.AnchorPoint = Vector2.new(0.5, 0.5)
			trail.BorderSizePixel = 0
			trail.SizeConstraint = Enum.SizeConstraint.RelativeYY
			trail.ZIndex = 7
			trail.Parent = world
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.05),
				NumberSequenceKeypoint.new(0.4, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			})
			fade.Parent = trail
			local body = picture(world, "Rocket", ART.Rocket, 8)
			body.SizeConstraint = Enum.SizeConstraint.RelativeYY
			idle = { body = body, trail = trail }
		end
		local parts = idle :: { body: ImageLabel, trail: Frame }
		parts.body.Visible, parts.trail.Visible = false, false
		local rocket: Rocket = {
			body = parts.body,
			trail = parts.trail,
			from = Vector2.new(0.5 + rng:NextNumber(-DECK_REACH, DECK_REACH), DECK),
			to = to,
			bend = rng:NextNumber(-0.03, 0.03),
			seconds = 0.62 + (DECK - to.Y) * 0.45 + rng:NextNumber(0, 0.1),
			age = -after,
			dropped = 0,
			launched = false,
			special = false,
			show = show,
			onBurst = onBurst,
		}
		dress(rocket)
		table.insert(rockets, rocket)
		return rocket
	end

	local function makeSpecial(rocket: Rocket)
		if rocket.special then
			return
		end
		local t = math.clamp(rocket.age / rocket.seconds, 0, 1)
		rocket.from = if rocket.launched then pathOf(rocket, t) else rocket.from
		rocket.to = Vector2.new(0.5, 0.3)
		rocket.special, rocket.age, rocket.seconds, rocket.bend = true, 0, 2.3, rng:NextNumber(-0.05, 0.05)
		dress(rocket)
		darkTo = 1
	end

	local function retire(index: number)
		local rocket = rockets[index]
		rocket.body.Visible, rocket.trail.Visible = false, false
		table.remove(rockets, index)
		table.insert(idleRockets, { body = rocket.body, trail = rocket.trail })
	end

	local function stepRockets(dt: number)
		local page2 = world.AbsoluteSize
		local wide = if page2.Y > 0 then page2.X / page2.Y else WIDE / HIGH
		for index = #rockets, 1, -1 do
			local rocket = rockets[index]
			rocket.age += dt
			if rocket.age < 0 then
				continue
			end
			if not rocket.launched then
				rocket.launched = true
				rocket.body.Visible, rocket.trail.Visible = true, true
				SoundPlayer.play("ult_mach_blitz", { volume = 0.28, pitch = rng:NextNumber(1.5, 1.8) })
			end
			local t = math.min(1, rocket.age / rocket.seconds)
			local place, before = pathOf(rocket, t), pathOf(rocket, math.max(0, t - 0.03))
			local way = Vector2.new((place.X - before.X) * wide, place.Y - before.Y)
			local turn = if way.Magnitude > 1e-4 then math.deg(math.atan2(way.X, -way.Y)) else 0
			local shiver = if rocket.special then math.sin(elapsed * 60) * 1.6 else 0
			rocket.body.Position = at(place.X, place.Y)
			rocket.body.Rotation = turn + shiver
			-- Behind it, as long as it's fast.
			local long = math.clamp(way.Magnitude * 4.5, 0.02, if rocket.special then 0.2 else 0.26)
			local back = Vector2.new(math.sin(math.rad(turn)), -math.cos(math.rad(turn)))
			local middle = place - Vector2.new(back.X / wide, back.Y) * (long / 2 + 0.024)
			rocket.trail.Position = at(middle.X, middle.Y)
			rocket.trail.Size = at(if rocket.special then 0.016 else 0.009, long)
			rocket.trail.Rotation = turn
			if rocket.special then
				rocket.trail.BackgroundColor3 = Rainbow.color(elapsed * 1.5, 0.35)
			end
			rocket.dropped += dt
			if rocket.dropped >= SPARK_EVERY and (t < 1 or rocket.special) then
				rocket.dropped = 0
				local tail = place - Vector2.new(back.X / wide, back.Y) * 0.035
				for _ = 1, if rocket.special then 3 else 1 do
					local color = if rocket.special
						then Rainbow.color(rng:NextNumber(), 0.45)
						elseif rng:NextNumber() < 0.4 then C.White
						else rgb(255, 190, 90)
					local speed = Vector2.new(rng:NextNumber(-0.05, 0.05), rng:NextNumber(0.02, 0.12))
					drop(tail, speed, color, rng:NextNumber(0.3, 0.7), if rocket.special then 0.0108 else 0.0054)
				end
			end
			if t >= 1 then
				local show = rocket.show()
				if show or rocket.age > rocket.seconds + HOVER then
					retire(index)
					if rocket.special then
						darkTo = 0
					end
					if show then
						local onBurst = rocket.onBurst
						for number, part in show.parts do
							open(
								place,
								part,
								show.seconds,
								false,
								if number > 1
									then nil
									else function()
										light = math.min(1.2, light + show.light)
										lightColor = lightColor:Lerp(part.color, 0.7)
										shake = math.max(shake, show.shake or 0)
										SoundPlayer.play(
											"ult_explosion_big",
											{ volume = show.volume, pitch = show.pitch * rng:NextNumber(0.94, 1.06) }
										)
										onBurst(place)
									end
							)
						end
					end
				end
			end
		end
	end

	local function say(place: Vector2, text: string, icon: string?, color: Color3, size: number)
		local holder = MoreKit.frame("Won", at(place.X, place.Y), at(size * 4, size), world, 9)
		holder.AnchorPoint = CENTER
		holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local words =
			Theme.text("Text", text, color, at(if icon then 0.36 else 0, 0), at(if icon then 0.64 else 1, 1), holder, {
				align = if icon then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
				strokeThickness = 2.4,
				zIndex = 9,
			})
		local image: ImageLabel? = nil
		if icon then
			local made = Theme.icon("Icon", icon, at(0.33, 0.5), at(0.95, 0.95), holder, false)
			made.AnchorPoint = Vector2.new(1, 0.5)
			made.SizeConstraint = Enum.SizeConstraint.RelativeYY
			made.ZIndex = 9
			image = made
		end
		local zoom = Instance.new("UIScale")
		zoom.Scale = 0.3
		zoom.Parent = holder
		TweenService:Create(zoom, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local rise = TweenInfo.new(1.25, Enum.EasingStyle.Quad)
		TweenService:Create(holder, rise, { Position = at(place.X, place.Y - 0.075) }):Play()
		local fade = TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.9)
		TweenService:Create(words, fade, { TextTransparency = 1 }):Play()
		local stroke = words:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		end
		if image then
			TweenService:Create(image, fade, { ImageTransparency = 1 }):Play()
		end
		task.delay(1.4, holder.Destroy, holder)
	end

	local function step(dt: number)
		elapsed += dt
		stepRockets(dt)
		stepBursts(dt)
		stepSparks(dt)
		light *= math.exp(-dt * FADE)
		shake *= math.exp(-dt * 5)
		dark += (darkTo - dark) * math.min(1, dt * 4)
		local night = NIGHT:Lerp(rgb(70, 66, 108), dark)
		city.ImageColor3 = night:Lerp(C.White:Lerp(lightColor, 0.35), math.min(1, light))
		barge.ImageColor3 = city.ImageColor3
		sky.ImageColor3 = C.White:Lerp(rgb(96, 92, 140), dark)
		world.Position = at(0.5 + math.sin(elapsed * 71) * shake * 0.004, 0.5 + math.cos(elapsed * 57) * shake * 0.006)
		-- Far off, over the roofs, without a sound.
		if elapsed >= farAt then
			farAt = elapsed + rng:NextNumber(0.9, 2.4)
			local side = if rng:NextNumber() < 0.5 then rng:NextNumber(0.02, 0.36) else rng:NextNumber(0.64, 0.98)
			local kinds = { "peony", "crown", "ring" }
			open(Vector2.new(side, rng:NextNumber(0.36, 0.5)), {
				kind = kinds[rng:NextInteger(1, #kinds)],
				color = FireworkSky.COLORS[rng:NextInteger(1, #FireworkSky.COLORS)],
				size = rng:NextNumber(0.14, 0.22),
			}, 1.5, true, nil)
		end
	end

	local function clear()
		for index = #rockets, 1, -1 do
			retire(index)
		end
		for index = #bursts, 1, -1 do
			hide(bursts[index])
			table.insert(idleBursts, table.remove(bursts, index) :: Burst)
		end
		light, shake, dark, darkTo = 0, 0, 0, 0
	end

	local loaded = false
	local function preload()
		if loaded then
			return
		end
		loaded = true
		local images = { ART.Sky, ART.City, ART.Rocket, ART.Smoke }
		for kind, image in ART.Bursts do
			table.insert(images, image)
			table.insert(images, ART.Sparks[kind])
		end
		AssetLoader.rush(images)
		-- A loaded picture still takes a third of a second to appear the first time, which is half of a burst: an all but
		-- see-through copy gets that over with (as in Battle/WarmPictures).
		for _, image in images do
			local copy = picture(world, "Warm", image, 1)
			copy.Size = UDim2.fromOffset(1, 1)
			copy.ImageTransparency = 0.99
			copy.Visible = true
			task.delay(8, copy.Destroy, copy)
		end
	end

	return {
		tap = tap,
		launch = launch,
		makeSpecial = makeSpecial,
		say = say,
		flying = function()
			return #rockets
		end,
		step = step,
		clear = clear,
		preload = preload,
	}
end

return FireworkSky
