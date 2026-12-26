--!strict
-- Dr Demise's entrance before the first mission's fight: the storm over his castle, him rising out
-- of his seal, the player's four heroes landing in front of him, and FIGHT! Drawn from the raid
-- arena and his own ultimate's pieces.
-- Everything is placed from the middle of the screen on a 960 x 540 stage. A wider or taller screen
-- shows more of the arena.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LoadingScreen = require(ReplicatedFirst:WaitForChild("LoadingScreen"))
local Config = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)

local arena = Sheets.backgrounds[Config.BOSS_MAP]
local boss = Sheets.heroes[Config.BOSS_HERO]
local fx = boss.ultimateEffects :: { [string]: Sheets.Image }
local center = Vector2.new(0.5, 0.5)
local rgb = Color3.fromRGB
local white, black = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local ink, glow = rgb(5, 8, 12), rgb(120, 255, 165)

local Film = {}
-- Seconds. The sounds follow the same cuts.
local beat = table.freeze({
	storm = 0.3,
	rise = 1.35,
	reveal = 2.2,
	name = 2.45,
	land = 3.65,
	landEvery = 0.2,
	face = 4.95,
	fight = 5.2,
	out = 5.95,
})
Film.beat = beat
Film.duration = Config.INTRO

type Cue = { time: number, id: string, pitch: number, volume: number }
local cues: { Cue } = {
	{ time = 0, id = "ult_portal_rip", pitch = 0.6, volume = 0.6 },
	{ time = beat.storm, id = "ult_thunder_bolt", pitch = 0.7, volume = 0.7 },
	{ time = 0.95, id = "ult_thunder_bolt", pitch = 0.55, volume = 0.8 },
	{ time = beat.rise, id = "summon_charge_big", pitch = 0.7, volume = 0.75 },
	{ time = beat.reveal, id = "ult_explosion_big", pitch = 0.65, volume = 0.85 },
	{ time = beat.name, id = "ult_seismic_slam", pitch = 0.6, volume = 0.85 },
	{ time = beat.face, id = "ult_metal_charge", pitch = 0.6, volume = 0.6 },
	{ time = beat.fight, id = "ult_seismic_slam", pitch = 0.75, volume = 0.9 },
}
for index = 0, 3 do
	table.insert(cues, {
		time = beat.land + index * beat.landEvery + 0.16,
		id = "ult_arm_lock",
		pitch = 0.7 + index * 0.08,
		volume = 0.7,
	})
end
table.sort(cues, function(a: Cue, b: Cue)
	return a.time < b.time
end)

-- Every picture the film shows with this team.
function Film.images(team: { string }): { string }
	local images = { arena.image, boss.images[1] }
	for _, name in { "pillarA", "pillarB", "pillarC", "boltA", "boltB", "skyRune", "quake", "nova", "crown", "chunk" } do
		table.insert(images, fx[name].image)
	end
	for _, id in team do
		local sheet = Sheets.heroes[id]
		if sheet and sheet.images[1] ~= "" then
			table.insert(images, sheet.images[1])
		end
	end
	return images
end

local function ramp(t: number, start: number, length: number): number
	return math.clamp((t - start) / length, 0, 1)
end

local function out(p: number): number
	return 1 - (1 - p) ^ 3
end

-- Bright at once, then gone: a lightning flash's strength.
local function flashAt(t: number, start: number, length: number): number
	return if t < start then 0 else (1 - ramp(t, start, length)) ^ 2
end

local function picture(parent: Instance, name: string, image: string, z: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.Image = image
	label.BackgroundTransparency = 1
	label.AnchorPoint = center
	label.ZIndex = z
	label.Visible = false
	label.Parent = parent
	return label
end

local function plain(parent: Instance, name: string, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.AnchorPoint = center
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

-- Places a piece on the stage: its middle from the stage's middle, and its size.
local function put(object: GuiObject, x: number, y: number, w: number, h: number)
	object.Position = UDim2.new(0.5, x, 0.5, y)
	object.Size = UDim2.fromOffset(w, h)
end

type Actor = { label: ImageLabel, pose: (frame: number) -> (), stand: (x: number, feet: number, height: number) -> () }

-- A fighter from its sheet: `stand` puts its feet at a spot with its body that tall.
local function actor(parent: Instance, name: string, sheet: Sheets.FighterSprite, flipped: boolean, z: number): Actor
	local label = picture(parent, name, sheet.images[1], z)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	local cell = sheet.cellSize
	label.ImageRectSize = if flipped then Vector2.new(-cell.X, cell.Y) else cell
	return {
		label = label,
		pose = function(frame: number)
			local index = (frame - 1) % sheet.perImage
			local x = index % sheet.columns * cell.X
			label.Image = sheet.images[(frame - 1) // sheet.perImage + 1]
			label.ImageRectOffset = Vector2.new(if flipped then x + cell.X else x, index // sheet.columns * cell.Y)
		end,
		stand = function(x: number, feet: number, height: number)
			local scale = height / sheet.bodySize.Y
			put(label, x, feet, cell.X * scale, cell.Y * scale)
		end,
	}
end

-- What the scenes after it (StageArt) are drawn with too.
Film.kit = table.freeze({
	ramp = ramp,
	out = out,
	flashAt = flashAt,
	picture = picture,
	plain = plain,
	put = put,
	actor = actor,
})

-- Builds the film in `root` and returns what draws it at a time.
function Film.build(root: Frame, team: { string }, shake: boolean, flashes: boolean): (t: number) -> ()
	root.BackgroundColor3 = black
	local screen = plain(root, "Screen", black, 1)
	screen.Position = UDim2.fromScale(0.5, 0.5)
	screen.BackgroundTransparency = 1
	screen.ClipsDescendants = true
	local fit = Instance.new("UIScale")
	fit.Parent = screen
	-- The picture itself, apart from the flash and the bars over it.
	local stage = plain(screen, "Stage", black, 1)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)

	local map = picture(stage, "Arena", arena.image, 1)
	map.Visible = true
	local shade = plain(stage, "Shade", ink, 2)
	local bolts = {}
	for index, spec in
		{
			{ at = beat.storm, x = -250, y = -120, w = 520, turn = 62 },
			{ at = 0.95, x = 230, y = -110, w = 600, turn = 112 },
			{ at = beat.reveal, x = -330, y = -130, w = 560, turn = 70 },
			{ at = beat.face + 0.1, x = 20, y = -170, w = 460, turn = 95 },
		}
	do
		local art = if index % 2 == 1 then fx.boltA else fx.boltB
		local label = picture(stage, "Bolt" .. index, art.image, 3)
		label.Rotation = spec.turn
		bolts[index] = { label = label, spec = spec, tall = spec.w * art.size.Y / art.size.X }
	end
	local halo = picture(stage, "Halo", fx.skyRune.image, 4)
	local seal = picture(stage, "Seal", fx.quake.image, 5)
	local pillars = {}
	for index, name in { "pillarA", "pillarB", "pillarC", "pillarA" } do
		pillars[index] = { label = picture(stage, "Pillar" .. index, fx[name].image, 6), art = fx[name] }
	end
	local shadow = plain(stage, "Shadow", black, 7)
	Theme.corner(shadow, 60)
	shadow.BackgroundTransparency = 0.5
	-- He faces left like every enemy, so his sheet is flipped.
	local demise = actor(stage, "Demise", boss, true, 8)
	local charge = picture(stage, "Charge", fx.nova.image, 9)
	local chunks = {}
	for index = 1, 10 do
		chunks[index] = picture(stage, "Chunk" .. index, fx.chunk.image, 9)
	end

	local heroes = {}
	for slot = 1, 4 do
		local id = team[slot]
		local sheet = if id then Sheets.heroes[id] else nil
		if sheet and sheet.images[1] ~= "" then
			-- Slot 1 stands nearest him, on the row behind, and they take turns: as in battle.
			local back = slot % 2 == 1
			local ground = plain(stage, "HeroShadow" .. slot, black, if back then 10 else 12)
			Theme.corner(ground, 40)
			ground.BackgroundTransparency = 0.55
			local ring = plain(stage, "Ring" .. slot, white, if back then 10 else 12)
			ring.BackgroundTransparency = 1
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = ring
			local edge = Instance.new("UIStroke")
			edge.Color = rgb(255, 232, 150)
			edge.Parent = ring
			table.insert(heroes, {
				actor = actor(stage, "Hero" .. slot, sheet, false, if back then 11 else 13),
				sheet = sheet,
				ground = ground,
				ring = ring,
				edge = edge,
				x = -62 - (slot - 1) * 108,
				feet = if back then 158 else 208,
				tall = if back then 142 else 158,
				at = beat.land + (slot - 1) * beat.landEvery,
			})
		end
	end

	local bang = plain(screen, "Flash", white, 20)
	local top, bottom = plain(screen, "BarTop", black, 21), plain(screen, "BarBottom", black, 21)
	local function words(name: string, value: string, color: Color3, thickness: number): (TextLabel, UIScale, UIStroke)
		local label = Theme.text(name, value, color, UDim2.new(), UDim2.new(), stage, {
			strokeThickness = thickness,
			zIndex = 22,
		})
		label.AnchorPoint = center
		local zoom = Instance.new("UIScale")
		zoom.Parent = label
		return label, zoom, label:FindFirstChildOfClass("UIStroke") :: UIStroke
	end
	local mission, _, missionEdge = words("Mission", "YOUR FIRST MISSION", white, 2)
	put(mission, 0, -14, 520, 44)
	local title, titleZoom, titleEdge = words("Title", "DR DEMISE", white, 5)
	put(title, -228, -58, 440, 92)
	Theme.gradient(title, rgb(235, 255, 238), rgb(52, 222, 104))
	local under, _, underEdge = words("Subtitle", "RULER OF THE CASTLE", rgb(255, 232, 150), 2)
	put(under, -228, 4, 380, 28)
	local fight, fightZoom, fightEdge = words("Fight", "FIGHT!", white, 6)
	put(fight, -110, -92, 520, 120)
	Theme.gradient(fight, rgb(255, 250, 200), rgb(255, 176, 28))

	local function fade(label: TextLabel, edge: UIStroke, shown: number)
		label.Visible = shown > 0
		label.TextTransparency = 1 - shown
		edge.Transparency = 1 - shown
	end

	return function(t: number)
		local size = root.AbsoluteSize
		local scale = math.max(0.01, math.min(size.X / 960, size.Y / 540))
		local w, h = size.X / scale, size.Y / scale
		fit.Scale = scale
		screen.Size = UDim2.fromOffset(w + 2, h + 2)
		local wide = math.max(w, h * 16 / 9)
		local rising = t >= beat.rise and t < beat.land - 0.08
		local together = t >= beat.land - 0.08

		-- The hits shake the whole stage.
		local jolt = 0
		if shake then
			jolt = 11 * flashAt(t, beat.reveal, 0.5)
				+ 9 * flashAt(t, beat.name, 0.35)
				+ 10 * flashAt(t, beat.fight, 0.4)
			for _, hero in heroes do
				jolt += 5 * flashAt(t, hero.at + 0.18, 0.22)
			end
			if rising and t < beat.reveal then
				jolt += 2.5 * ramp(t, beat.rise, 0.8)
			end
		end
		local jx, jy = math.sin(t * 91) * jolt, math.cos(t * 77) * jolt

		-- The camera: over the towers, close on him, then the whole court.
		local zoom, mx, my
		if not rising and not together then
			zoom = 1.42 + 0.16 * t
			mx, my = 0, 150 + 26 * t
		elseif rising then
			zoom = 1.75 - 0.12 * out(ramp(t, beat.reveal, 1.3))
			mx, my = -150, -30
		else
			local push = out(ramp(t, beat.face, 0.8))
			zoom = 1.08 + 0.08 * push
			mx, my = 0, 8
		end
		put(map, mx + jx, my + jy, wide * zoom, wide * zoom * 9 / 16)

		local light = 0
		for index, bolt in bolts do
			local on = flashAt(t, bolt.spec.at, 0.5)
			light = math.max(light, on)
			bolt.label.Visible = on > 0.02
			bolt.label.ImageTransparency = 1 - math.min(1, on * 1.6)
			put(bolt.label, bolt.spec.x + jx, bolt.spec.y + jy, bolt.spec.w, bolt.tall)
			bolt.label.ImageColor3 = if index == 3 then white else glow:Lerp(white, on)
		end
		put(shade, 0, 0, w + 80, h + 80)
		shade.BackgroundTransparency = if together
			then 0.72
			elseif rising then (if t < beat.reveal then 0.3 else 0.5)
			else 0.42 + 0.4 * light

		-- He rises as a shadow out of the seal, and the strike lights him up.
		local lit = t >= beat.reveal
		local up = out(ramp(t, beat.rise, 0.85))
		demise.label.Visible = rising or together
		seal.Visible = rising or together
		halo.Visible = rising
		if rising then
			local breathe = 1 + 0.045 * ramp(t, beat.reveal, 1.4)
			demise.pose(if lit then boss.ultimate or boss.attack else boss.idle[1])
			demise.stand(220 + jx, 236 + (1 - up) * 330 + jy, 372 * breathe)
			demise.label.ImageColor3 = if lit then white else rgb(4, 14, 9)
			put(seal, 220 + jx, 218 + jy, 560 * up + 40, (560 * up + 40) * 0.42)
			seal.ImageTransparency = 0.1
			local turn = 380 * up + 90 + 60 * out(ramp(t, beat.reveal, 0.4))
			put(halo, 220 + jx, 10 + jy, turn, turn * 684 / 865)
			-- Behind the shadow it's his backlight.
			halo.ImageTransparency = if lit then 0.42 else 1 - 0.85 * up
		elseif together then
			local push = out(ramp(t, beat.face, 0.8))
			local tall = 292 + 34 * push
			demise.pose(if t >= beat.face then boss.attack else boss.idle[(t * 5 // 1) % #boss.idle + 1])
			demise.label.ImageColor3 = white
			demise.stand(262 - 14 * push + jx, 206 + jy, tall)
			put(seal, 262 - 14 * push + jx, 200 + jy, 330, 128)
			seal.ImageTransparency = 0.45
		end
		shadow.Visible = together or (rising and lit)
		put(shadow, (if together then 262 else 220) + jx, (if together then 204 else 234) + jy, 230, 26)
		for index, pillar in pillars do
			local start = beat.rise + 0.12 + index * 0.13
			local grow = out(ramp(t, start, 0.16)) * (1 - ramp(t, beat.reveal + 0.25, 0.3))
			pillar.label.Visible = rising and grow > 0.02
			local side = if index % 2 == 0 then 1 else -1
			local far = 128 + (index - 1) // 2 * 92
			local high = 330 * grow
			pillar.label.ImageTransparency = 0.05
			put(
				pillar.label,
				220 + side * far + jx,
				230 - high / 2 + jy,
				330 * pillar.art.size.X / pillar.art.size.Y,
				high
			)
		end
		for index, chunk in chunks do
			local age = t - beat.reveal
			chunk.Visible = rising and age >= 0 and age < 1.1
			local angle = -math.pi * (index - 0.5) / #chunks
			local speed = 330 + index * 47 % 160
			put(
				chunk,
				220 + math.cos(angle) * (150 + speed * age) + jx,
				190 + math.sin(angle) * speed * age + 620 * age * age + jy,
				30 + index * 7 % 22,
				28 + index * 7 % 20
			)
			chunk.Rotation = age * 300 + index * 40
		end
		-- The spell in his raised hand at the face-off.
		local hold = ramp(t, beat.face + 0.05, 0.5)
		charge.Visible = together and hold > 0
		local orb = 60 + 80 * hold + 8 * math.sin(t * 40)
		put(charge, 160 + jx, 206 - 232 + jy, orb, orb * 324 / 356)
		charge.Rotation = t * 160

		for index, hero in heroes do
			local fall = ramp(t, hero.at, 0.18)
			local here = together and t >= hero.at
			hero.actor.label.Visible = here
			hero.ground.Visible = here and fall >= 1
			local step = 10 * out(ramp(t, beat.face, 0.5))
			local x = hero.x + step
			local drop = (1 - fall * fall) * 430
			-- A landing squash, then the idle.
			local squash = 1 - 0.13 * flashAt(t, hero.at + 0.18, 0.2)
			local idle = hero.sheet.idle
			hero.actor.pose(
				if t >= beat.fight or fall < 1 then hero.sheet.attack else idle[(t * 5 + index) // 1 % #idle + 1]
			)
			hero.actor.stand(x - drop * 0.55 + jx, hero.feet - drop + jy, hero.tall * squash)
			put(hero.ground, x + jx, hero.feet - 2 + jy, 92, 14)
			local ripple = ramp(t, hero.at + 0.18, 0.34)
			hero.ring.Visible = here and ripple > 0 and ripple < 1
			put(hero.ring, x + jx, hero.feet - 2 + jy, 96 + 140 * out(ripple), 22 + 32 * out(ripple))
			hero.edge.Thickness = 3 * (1 - ripple) + 1
			hero.edge.Transparency = ripple
		end

		-- Words, black bars and flashes.
		fade(mission, missionEdge, ramp(t, 0.15, 0.2) * (1 - ramp(t, 1.15, 0.18)))
		local slam = ramp(t, beat.name, 0.14)
		fade(title, titleEdge, if rising and t >= beat.name then slam else 0)
		titleZoom.Scale = 1 + 1.1 * (1 - out(slam))
		title.Rotation = -4
		under.Rotation = -4
		fade(under, underEdge, if rising then ramp(t, beat.name + 0.2, 0.15) else 0)
		local go = ramp(t, beat.fight, 0.13)
		fade(fight, fightEdge, if t >= beat.fight then go else 0)
		fightZoom.Scale = 1 + 1.3 * (1 - out(go)) + 0.06 * ramp(t, beat.fight, 0.7)
		local bar = 44 * (1 - out(ramp(t, beat.out, 0.3)))
		put(top, 0, -h / 2 + bar / 2 - 1, w + 8, bar + 2)
		put(bottom, 0, h / 2 - bar / 2 + 1, w + 8, bar + 2)
		put(bang, 0, 0, w + 8, h + 8)
		local burst = 0.85 * flashAt(t, beat.reveal, 0.4)
			+ 0.3 * flashAt(t, beat.storm, 0.1)
			+ 0.3 * flashAt(t, 0.95, 0.1)
		-- The two cuts dip through black without FLASHES.
		local cut = math.max(flashAt(t, beat.rise, 0.22), flashAt(t, beat.land - 0.08, 0.2))
		if flashes and burst > cut then
			bang.BackgroundColor3 = rgb(214, 255, 226)
			bang.BackgroundTransparency = 1 - math.min(1, burst)
		else
			bang.BackgroundColor3 = black
			bang.BackgroundTransparency = 1 - cut
		end
		-- The battle stands behind, set up the same way: the last cut dips through black onto it.
		local cover = ramp(t, beat.out, 0.16)
		if cover > 0 then
			bang.BackgroundColor3 = black
			bang.BackgroundTransparency = if cover < 1 then 1 - cover else ramp(t, beat.out + 0.16, 0.29)
		end
		stage.Visible = cover < 1
		root.BackgroundTransparency = if cover < 1 then 0 else 1
	end
end

-- Plays the whole film over everything in `gui`, taking every tap, then calls `onDone` once. Destroying `gui` stops it without the call.
function Film.play(gui: ScreenGui, team: { string }, shake: boolean, flashes: boolean, onDone: () -> ())
	local root = Instance.new("TextButton")
	root.Name = "Film"
	root.Text = ""
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 50
	root.Parent = gui
	local draw = Film.build(root :: any, team, shake, flashes)
	local start = os.clock()
	local nextCue = 1
	task.spawn(function()
		draw(0)
		-- A player who left before this fight comes back to it: the loading screen and the event's own
		-- film go first.
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		while gui.Parent and (#LoadingScreen.guis() > 0 or playerGui:FindFirstChild("EmperorIntro")) do
			task.wait()
		end
		start = os.clock()
		while gui.Parent do
			local t = os.clock() - start
			if t >= Film.duration then
				break
			end
			draw(t)
			while nextCue <= #cues and cues[nextCue].time <= t do
				local cue = cues[nextCue]
				if t - cue.time < 0.18 then
					Sound.play(cue.id, { pitch = cue.pitch, volume = cue.volume })
				end
				nextCue += 1
			end
			RunService.PreRender:Wait()
		end
		root:Destroy()
		if gui.Parent then
			onDone()
		end
	end)
end

return Film
