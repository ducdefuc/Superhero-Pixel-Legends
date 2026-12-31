--!strict
-- The HERO PASS (docs/HERO_PASS.md), the second tab of the ROUTINES window (RoutinesMenu), where its card in SHOP >
-- GAMEPASSES leads too: the pass's hero and his skin in his own trophy hall, each with his preview behind a tap. The dial between them is the
-- pass: a stud for each tier and a stone for every fifth, lit as the player climbs, with its button under it: buy it, and
-- then CLAIM beside SKIP TIER, which sells the next tier. The rewards stand along the road below, which his fist has cleared as far as they got. Anyone can
-- see that: what buying it would give at once is lit. The "?" says where the points come from.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassConfig = require(ReplicatedStorage.Features.HeroPass.HeroPassConfig)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local GuildKit = require(script.Parent.Parent.Guild.GuildKit)
local GuildTheme = require(script.Parent.Parent.Guild.GuildTheme)
local HeroPreviewModal = require(script.Parent.Parent.Summon.HeroPreviewModal)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local commas = SuperheroTheme.withCommas
local PASS = HeroPassRules.current()
local TIERS = #PASS.tiers
local STEP_POINTS = HeroPassConfig.TIER_POINTS
-- The scene is measured in its art's own pixels (tools/ui/make_hero_pass_art.py): HIGH of them from top to bottom on every
-- screen, and as many across as fit, at least LEAST_WIDE.
local ART = UiIcons.HeroPass
local HIGH, LEAST_WIDE = 186, 318
local HALL = Vector2.new(340, 186)
-- Where the fire burns in the hall's two bowls, and its picture's frames.
local FLAMES = { 81, 236 }
local FLAME_TOP, FLAME, FLAME_FRAMES, FLAME_TIME = 40, Vector2.new(24, 34), 4, 0.11
-- What stands in the middle: the dial, the button and the lines under it.
local MIDDLE = 148
local DIAL_TOP, DIAL = 10, 71
local BUTTON_TOP, BUTTON_WIDE, BUTTON_HIGH = 82, 124, 16.5
-- With the pass, the button that claims is this wide, and SKIP TIER has the rest after a gap.
local CLAIM_WIDE, BUTTON_GAP = 40, 3
-- The dial's picture: its size, how far out the stones are, how big one is and how far apart two studs are.
local FACE, SOCKETS, SOCKET, STUD_STEP = 84, 33, 15, 4.6
-- The two on their daises: how far in, how tall, and the dais's top, its size and where feet are on it.
local SIDE, FIGURE = 0.15, 76
local DAIS_TOP, DAIS, DAIS_FEET = 86, Vector2.new(90, 33), 5.5
-- How far down a tap is still on one of them.
local TAP_FOOT = 115
-- The track with the rewards: its top and height. The road runs along its bottom, and each stand's foot is just behind it.
local TRACK_TOP, TRACK = 105, 78
local ROAD_TOP, ROAD, ROAD_TILE = 62, 14, 64
local FOOT = 66
-- A tier's room; every fifth one and the last have more. The road before the first, and after the last: at its end the
-- last one stands clear of the dais on the right.
local ROOM, MILESTONE_ROOM, LAST_ROOM, EDGE, LAST_EDGE = 44, 52, 104, 8, 60
-- The stones in the order the dial lights them, clockwise from the one after the top, each with its chapter's light.
local CHAPTERS = {
	{ stone = "gem2", light = Color3.fromRGB(255, 92, 92) },
	{ stone = "gem5", light = Color3.fromRGB(255, 164, 66) },
	{ stone = "gem4", light = Color3.fromRGB(214, 112, 255) },
	{ stone = "gem3", light = Color3.fromRGB(96, 176, 255) },
	{ stone = "gem1", light = Color3.fromRGB(255, 224, 92) },
	{ stone = "gem6", light = Color3.fromRGB(112, 255, 122) },
}
local CHAPTER = 5
-- A stone, a stud and a reward that isn't reached yet or already taken.
local UNLIT, SPENT = Color3.fromRGB(134, 130, 156), Color3.fromRGB(118, 116, 140)
-- How long a message stays where the lines are.
local SAY_TIME = 2.6
-- The fist's way from the start when the page opens: this long, and this much more for each tier.
local RUN_TIME, RUN_TIER = 0.5, 0.03
local SPARKS = 10
-- The two on the daises change their pose this often.
local POSE_TIME = 0.1

export type Callbacks = {
	-- The quests and the day's routine, where the points come from.
	onQuests: () -> (),
	onRoutine: () -> (),
}

-- What a claim gave (HeroPassProgress.Given): the currencies, and the sealed skins in the BAG by their ids.
export type Given = { reward: RewardsConfig.Reward, skins: { string } }

-- `show` and `hide` as its tab is picked and left.
export type HeroPassMenu = {
	show: () -> (),
	hide: () -> (),
	setData: (view: PlayerDataTypes.PlayerView) -> (),
}

-- What Roblox really asks for the pass and for SKIP TIER, read once.
local SKIP = HeroPassConfig.SKIP_PRODUCT
local price, skipPrice = PASS.price, HeroPassConfig.SKIP_PRICE
local pricesRead = false
local function readPrices(onRead: () -> ())
	if pricesRead then
		return
	end
	pricesRead = true
	local function read(product: number, set: (robux: number) -> ())
		if product == 0 then
			return
		end
		task.spawn(function()
			local ok, info = pcall(function(): any
				return MarketplaceService:GetProductInfoAsync(product, Enum.InfoType.Product)
			end)
			if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
				set(info.PriceInRobux)
				onRead()
			end
		end)
	end
	read(PASS.product, function(robux: number)
		price = robux
	end)
	read(SKIP, function(robux: number)
		skipPrice = robux
	end)
end

-- Where each tier's middle is on the track (0: the road's start), how wide its room is, and the whole track.
local MIDDLES: { [number]: number } = { [0] = 0 }
local ROOMS: { number } = {}
local LONG = EDGE
for tier = 1, TIERS do
	local room = if tier == TIERS then LAST_ROOM elseif tier % CHAPTER == 0 then MILESTONE_ROOM else ROOM
	ROOMS[tier] = room
	MIDDLES[tier] = LONG + room / 2
	LONG += room
end
LONG += LAST_EDGE

-- The same for somewhere between two tiers.
local function along(progress: number): number
	local tier = math.clamp(math.floor(progress), 0, TIERS)
	local from, to = MIDDLES[tier], MIDDLES[tier + 1] or LONG
	return from + (to - from) * math.clamp(progress - tier, 0, 1)
end

local function chapterOf(tier: number): number
	return math.clamp((tier - 1) // CHAPTER + 1, 1, #CHAPTERS)
end

local HERO_NAME = string.upper(HeroDefinitions[PASS.hero].name)
local SKIN_NAME = string.upper(SkinDefinitions[PASS.skin].name)

-- A tier's picture, amount and name.
local function partOf(prize: HeroPassConfig.Prize): MoreKit.RewardPart
	if prize.skin then
		local art = SpriteSheets.heroes[SkinDefinitions[PASS.skin].art]
		return { icon = art.icon.image, amount = "SKIN", name = SKIN_NAME }
	end
	return MoreKit.rewardParts(prize :: any)[1]
end

local HeroPassMenu = {}

-- Whether the page is on the screen, and so says itself what SKIP TIER gave.
local onScreen = false
function HeroPassMenu.isOpen(): boolean
	return onScreen
end

-- A window over the page. Returns what it holds, and the ways to show and hide it.
local function createWindow(layer: Frame, name: string, title: string, size: UDim2): (Frame, () -> (), () -> ())
	local modal = SuperheroTheme.modal({ name = name, title = title, parent = layer, size = size })
	modal.shade.ZIndex = 45
	local function hide()
		modal.shade.Visible = false
	end
	local function close()
		SoundPlayer.play("ui_modal_close")
		hide()
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	return modal.content, function()
		modal.shade.Visible = true
	end, hide
end

-- What CLAIM ALL gave, or the tier with his skin.
local function createGift(layer: Frame): ((given: Given) -> (), () -> ())
	local content, show, hide = createWindow(layer, "HeroPassGift", "YOUR REWARDS", at(0.56, 0.56))
	local strip: Frame? = nil
	local where = text(content, "Where", "", LOOK.Words, 0.05, 0.6, 0.9, 0.08)
	local nice = MoreKit.button("Nice", "NICE!", at(0.3, 0.73), at(0.4, 0.2), content, "Green", 9)
	nice.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		hide()
	end)
	return function(given: Given)
		if strip then
			strip:Destroy()
		end
		local parts: { MoreKit.RewardPart } = {}
		local sealed = {}
		for _, id in given.skins do
			local skin = SkinDefinitions[id]
			table.insert(sealed, string.upper(skin.name))
			table.insert(parts, { icon = SpriteSheets.heroes[skin.art].icon.image, amount = "SKIN", name = skin.name })
		end
		for _, part in MoreKit.rewardParts(given.reward) do
			table.insert(parts, part)
		end
		strip = GuildKit.prizeStrip(content, parts, at(0.05, 0.1), at(0.9, 0.46), 9, true)
		where.Text = if #sealed > 0
			then `{table.concat(sealed, " AND ")} {if #sealed > 1 then "WAIT" else "WAITS"} IN BAG > HEROES`
			else ""
		show()
	end,
		hide
end

-- Where the points come from.
local function createHelp(layer: Frame, callbacks: Callbacks): (() -> (), () -> ())
	local content, show, hide = createWindow(layer, "HeroPassHelp", "HOW IT WORKS", at(0.56, 0.76))
	local rows = {
		{ "A STEP OF YOUR ROUTINE", `+{HeroPassConfig.ROUTINE}` },
		{ "A DAILY QUEST", `+{HeroPassConfig.DAILY}` },
		{ `ALL {RewardsConfig.QUESTS_PER_DAY} OF THE DAY`, `+{HeroPassConfig.DAILY_ALL} MORE` },
		{ "A WEEKLY QUEST", `+{HeroPassConfig.WEEKLY}` },
		{ `ALL {RewardsConfig.WEEKLY_PER_WEEK} OF THE WEEK`, `+{HeroPassConfig.WEEKLY_ALL} MORE` },
	}
	text(content, "Tier", `EVERY {STEP_POINTS} POINTS IS A TIER`, LOOK.Gold, 0.04, 0.035, 0.92, 0.09)
	for index, row in rows do
		local plate = GuildTheme.plate(`Row{index}`, at(0.03, 0.14 + (index - 1) * 0.1), at(0.94, 0.087), content, 7)
		SuperheroTheme.stroke(plate, C.Ink, 2)
		text(plate, "Name", row[1], C.White, 0.04, 0.22, 0.6, 0.56, GuildKit.LEFT)
		text(plate, "Points", row[2], C.EmeraldLight, 0.66, 0.2, 0.3, 0.6, GuildKit.RIGHT)
	end
	text(content, "Before", "POINTS YOU EARN BEFORE BUYING COUNT TOO", LOOK.Words, 0.04, 0.66, 0.92, 0.058)
	local recruits = `WITH THE PASS, {HERO_NAME} JOINS YOUR RECRUITS`
	text(content, "Recruits", recruits, LOOK.Words, 0.04, 0.73, 0.92, 0.058)
	local function way(name: string, words: string, x: number, go: () -> ())
		local button = MoreKit.button(name, words, at(x, 0.825), at(0.4, 0.14), content, "Blue", 9)
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			hide()
			go()
		end)
	end
	way("Routine", "SEE ROUTINE", 0.08, callbacks.onRoutine)
	way("Quests", "SEE QUESTS", 0.52, callbacks.onQuests)
	return function()
		show()
		SoundPlayer.play("ui_modal_open")
	end, hide
end

-- A picture of the scene in the box (x, y, wide, high) of `parent`, which is `room` art pixels big.
local function piece(
	name: string,
	image: string,
	parent: Instance,
	room: Vector2,
	x: number,
	y: number,
	size: Vector2,
	z: number
): ImageLabel
	local made =
		GuildTheme.picture(name, image, at(x / room.X, y / room.Y), at(size.X / room.X, size.Y / room.Y), parent, z)
	made.ScaleType = Enum.ScaleType.Stretch
	return made
end

-- A box of the scene `size` art pixels big on every screen, its middle at `x` of the scene's width.
local function box(name: string, parent: Instance, x: number, top: number, size: Vector2, z: number): Frame
	local made = MoreKit.frame(name, at(x, top / HIGH), at(size.X / HIGH, size.Y / HIGH), parent, z)
	made.AnchorPoint = Vector2.new(0.5, 0)
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	return made
end

-- The hall behind everything, with its two fires. `fit` keeps it over the whole window.
local function createHall(stage: Frame): (() -> (), (now: number) -> ())
	local hall = piece("Hall", ART.Hall, stage, HALL, 0, 0, HALL, 1)
	hall.AnchorPoint = Vector2.new(0.5, 0)
	local fires: { ImageLabel } = {}
	for index, x in FLAMES do
		local fire = piece(`Fire{index}`, ART.Flame, hall, HALL, x, FLAME_TOP, FLAME, 1)
		fire.ImageRectSize = FLAME * 3
		fires[index] = fire
	end
	local function fit()
		local room = stage.AbsoluteSize
		if room.X <= 0 or room.Y <= 0 then
			return
		end
		local grow = math.max(room.X / HALL.X, room.Y / HALL.Y)
		local size = Vector2.new(HALL.X * grow / room.X, HALL.Y * grow / room.Y)
		hall.Size = at(size.X, size.Y)
		-- Where the window is wider than the hall, most of what's cut off is its floor.
		hall.Position = at(0.5, -(size.Y - 1) * 0.2)
	end
	return fit,
		function(now: number)
			for index, fire in fires do
				local frame = (now // FLAME_TIME + index * 2) % FLAME_FRAMES
				fire.ImageRectOffset = Vector2.new(frame * FLAME.X * 3, 0)
			end
		end
end

-- Sparks on their way up through the hall.
local function createSparks(stage: Frame): (now: number) -> ()
	local art = SpriteSheets.heroes[PASS.hero].ultimateEffects.spark
	local sparks: { { label: ImageLabel, x: number, speed: number, late: number } } = {}
	for index = 1, SPARKS do
		local label =
			GuildTheme.picture(`Spark{index}`, if art then art.image else "", at(0, 0), at(0.03, 0.03), stage, 2)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.SizeConstraint = Enum.SizeConstraint.RelativeYY
		sparks[index] = {
			label = label,
			-- Spread evenly without looking it.
			x = (index * 0.618) % 1,
			speed = 0.05 + (index * 0.37) % 1 * 0.05,
			late = (index * 0.271) % 1,
		}
	end
	return function(now: number)
		for index, spark in sparks do
			local way = (now * spark.speed + spark.late) % 1
			spark.label.Position = at(spark.x + math.sin(now * 0.8 + index) * 0.012, 0.8 - way * 0.8)
			spark.label.ImageTransparency = 1 - math.sin(way * math.pi) * 0.75
		end
	end
end

type Dial = {
	-- Lights it up to a tier, and what's in its middle.
	light: (tier: number) -> (),
	show: (tier: number, points: string) -> (),
	pop: (stone: number) -> (),
}

-- The pass's tiers around where the player is: clockwise from the top, which is the last.
local function createDial(middle: Frame): Dial
	local room = Vector2.new(FACE, FACE)
	local ring = piece(
		"Dial",
		ART.Dial,
		middle,
		Vector2.new(MIDDLE, HIGH),
		(MIDDLE - DIAL) / 2,
		DIAL_TOP,
		Vector2.new(DIAL, DIAL),
		4
	)
	local lamps: { ImageLabel } = {}
	local stones: { { label: ImageLabel, scale: UIScale } } = {}
	local art = SpriteSheets.heroes[SkinDefinitions[PASS.skin].art].ultimateEffects
	for index, chapter in CHAPTERS do
		local a, b = math.pi / 3 * (index - 1), math.pi / 3 * index
		local from, to = Vector2.new(math.sin(a), -math.cos(a)), Vector2.new(math.sin(b), -math.cos(b))
		for step = 1, CHAPTER - 1 do
			local share = 0.5 + (step - CHAPTER / 2) * STUD_STEP / SOCKETS
			local spot = room / 2 + from:Lerp(to, share) * SOCKETS
			local lamp = piece("Stud", ART.Stud, ring, room, spot.X - 4.5, spot.Y - 4.5, Vector2.new(9, 9), 5)
			lamp.ImageColor3 = chapter.light
			lamps[(index - 1) * CHAPTER + step] = lamp
		end
		local picture = art[chapter.stone]
		local size = Vector2.new(picture.size.X / picture.size.Y, 1) * SOCKET
		local spot = room / 2 + to * SOCKETS
		local label = piece(`Stone{index}`, picture.image, ring, room, spot.X, spot.Y, size, 6)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		local scale = Instance.new("UIScale")
		scale.Parent = label
		stones[index] = { label = label, scale = scale }
	end
	text(ring, "Word", "TIER", LOOK.Gold, 0.3, 0.245, 0.4, 0.09, nil, 7)
	local number = text(ring, "Number", "", C.White, 0.25, 0.335, 0.5, 0.22, nil, 7)
	local points = text(ring, "Points", "", C.EmeraldLight, 0.24, 0.565, 0.52, 0.09, nil, 7)
	local unit = text(ring, "Unit", "POINTS", C.EmeraldLight, 0.32, 0.66, 0.36, 0.075, nil, 7)
	return {
		light = function(tier: number)
			for index, lamp in lamps do
				lamp.Visible = index <= tier
			end
			for index, stone in stones do
				stone.label.ImageColor3 = if index * CHAPTER <= tier then C.White else UNLIT
			end
		end,
		show = function(tier: number, into: string)
			number.Text = tostring(tier)
			points.Text = into
			unit.Visible = tier < TIERS
		end,
		pop = function(index: number)
			local stone = stones[index]
			if stone then
				stone.scale.Scale = 1.7
				TweenService:Create(stone.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end,
	}
end

-- One of the two on their daises: the figure, and what the dais says under the name. He grows a little under the mouse, and
-- a tap on him shows his preview.
local function createStatue(
	stage: Frame,
	name: string,
	x: number,
	title: string,
	light: Color3,
	icon: any,
	mirrored: boolean,
	onTap: () -> ()
): (any, TextLabel)
	local dais = box(`{name}Dais`, stage, x, DAIS_TOP, DAIS, 4)
	piece("Stone", ART.Dais, dais, DAIS, 0, 0, DAIS, 4)
	local glow = piece("Glow", ART.DaisGlow, dais, DAIS, 0, 0, DAIS, 5)
	glow.ImageColor3 = light
	text(dais, "Name", title, C.White, 0.1, 0.345, 0.8, 0.225, nil, 6)
	local label = text(dais, "When", "", light, 0.1, 0.585, 0.8, 0.195, nil, 6)
	local shadow = MoreKit.frame("Shadow", at(0.5, 0.17), at(0.56, 0.11), dais, 5)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundTransparency = 0.55
	shadow.BackgroundColor3 = C.Ink
	SuperheroTheme.corner(shadow, 99)
	local top = DAIS_TOP + DAIS_FEET - FIGURE
	local place = box(name, stage, x, top + FIGURE, Vector2.new(FIGURE, FIGURE), 5)
	place.AnchorPoint = Vector2.new(0.5, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = place
	local figure = GuildKit.figure(place, 0.5, 1, 1, 5, mirrored, if mirrored then 0.21 else 0)
	figure.showHero(icon)
	-- Down to the track's rewards, which have taps of their own.
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = at(1, 1)
	tap.ZIndex = 1
	tap.Parent = box(`{name}Preview`, stage, x, top, Vector2.new(FIGURE, TAP_FOOT - top), 7)
	local function grow(to: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = to }):Play()
	end
	tap.MouseEnter:Connect(function()
		grow(1.05)
		SoundPlayer.play("ui_hover")
	end)
	tap.MouseLeave:Connect(function()
		grow(1)
	end)
	tap.Activated:Connect(onTap)
	return figure, label
end

type Cell = {
	tier: number,
	-- The reward over its stand, and how high it floats.
	float: Frame,
	rest: number,
	scale: UIScale,
	icon: ImageLabel,
	check: ImageLabel,
	lock: ImageLabel,
	ready: ImageLabel,
	beam: ImageLabel,
	glow: ImageLabel,
	stone: ImageLabel?,
	number: TextLabel,
	waiting: boolean,
}

-- A tier on the track: its reward on its stand, and its number on the road (`signs`: what lies over the road).
local function createCell(
	track: Instance,
	signs: Instance,
	tier: number,
	prize: HeroPassConfig.Prize,
	onTap: () -> ()
): Cell
	local last, milestone = tier == TIERS, tier % CHAPTER == 0
	local chapter = CHAPTERS[chapterOf(tier)]
	local room = Vector2.new(ROOMS[tier], TRACK)
	local position, whole = at((MIDDLES[tier] - room.X / 2) / LONG, 0), at(room.X / LONG, 1)
	local cell = MoreKit.frame(`Tier{tier}`, position, whole, track, if milestone then 5 else 4)
	local sign = MoreKit.frame(`Sign{tier}`, position, whole, signs, 1)
	local art = if last
		then { ART.Dais, ART.DaisGlow }
		elseif milestone then { ART.Milestone, ART.MilestoneGlow }
		else { ART.Stand, ART.StandGlow }
	-- The stand's picture, its foot's and its top's row in it, and the rows of its face.
	local size = if last then Vector2.new(98, 36) elseif milestone then Vector2.new(48, 34) else Vector2.new(42, 30)
	local foot = if last then 36 elseif milestone then 33 else 29
	local stood = 8
	local face = if last then { 12.5, 29 } elseif milestone then { 14.5, 26.5 } else { 12.5, 23.5 }
	local top = FOOT - foot
	local left = (room.X - size.X) / 2
	local reward = if last then 22 elseif milestone then 25 else 23

	local beam = piece("Beam", ART.Beam, cell, room, room.X / 2 - 15, top + stood - 44, Vector2.new(30, 44), 1)
	beam.ImageColor3 = chapter.light:Lerp(C.White, 0.3)
	piece("Stand", art[1], cell, room, left, top, size, 2)
	local glow = piece("Glow", art[2], cell, room, left, top, size, 3)
	glow.ImageColor3 = chapter.light

	local rest = (top + stood - reward / 2) / TRACK
	local float = MoreKit.frame("Reward", at(0.5, rest), at(reward / room.X, reward / TRACK), cell, 4)
	float.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = float
	local part = partOf(prize)
	local function badge(name: string, image: string, x: number, y: number, h: number, z: number): ImageLabel
		return GuildKit.icon(float, name, image, x, y, h, z)
	end
	local icon = badge("Icon", part.icon, 0.5, 0.5, 1, 1)
	local check = badge("Check", UiIcons.Check, 0.82, 0.78, 0.52, 3)
	local lock = badge("Lock", UiIcons.Lock, 0.92, 0.2, 0.42, 3)
	local ready = badge("Ready", UiIcons.NotifyBadge, 0.96, 0.12, 0.36, 3)

	local tall = face[2] - face[1]
	local function words(name: string, content: string, color: Color3, from: number, share: number)
		local wide = size.X - (if last then 20 else 14)
		text(
			cell,
			name,
			content,
			color,
			(room.X - wide) / 2 / room.X,
			(top + face[1] + tall * from) / TRACK,
			wide / room.X,
			tall * share / TRACK,
			nil,
			5
		)
	end
	if last then
		words("Name", part.name, C.White, 0.06, 0.46)
		words("Amount", "SKIN", LOOK.Gold, 0.54, 0.4)
	else
		words("Amount", part.amount, C.White, 0.06, 0.88)
	end

	-- Its number, on the chapter's stone at the end of one.
	local stone: ImageLabel? = nil
	local line = ROAD_TOP + ROAD / 2
	if milestone then
		local picture = SpriteSheets.heroes[SkinDefinitions[PASS.skin].art].ultimateEffects[chapter.stone]
		local label = piece(
			"Stone",
			picture.image,
			sign,
			room,
			room.X / 2,
			line,
			Vector2.new(picture.size.X / picture.size.Y, 1) * 17,
			6
		)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		stone = label
	end
	local number = text(sign, "Number", tostring(tier), C.White, 0.2, (line - 4.5) / TRACK, 0.6, 9 / TRACK, nil, 7)

	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Position = at(0, 0.14)
	tap.Size = at(1, 0.86)
	tap.ZIndex = 8
	tap.Parent = cell
	local function grow(to: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = to }):Play()
	end
	tap.MouseEnter:Connect(function()
		grow(1.12)
	end)
	tap.MouseLeave:Connect(function()
		grow(1)
	end)
	tap.Activated:Connect(onTap)
	return {
		tier = tier,
		float = float,
		rest = rest,
		scale = scale,
		icon = icon,
		check = check,
		lock = lock,
		ready = ready,
		beam = beam,
		glow = glow,
		stone = stone,
		number = number,
		waiting = false,
	}
end

-- The page fills `parent`; its windows go over everything on `menuLayer`.
function HeroPassMenu.create(menuLayer: Frame, parent: Frame, callbacks: Callbacks): HeroPassMenu
	-- Claims go up on "Rewards" (Server/Rewards/RewardsService), and buying it on "Shop".
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rewardsRemote = remotes:WaitForChild("Rewards") :: RemoteEvent
	local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
	local function claim(tier: number?)
		rewardsRemote:FireServer("ClaimHeroPass", tier)
	end

	local view: PlayerDataTypes.PlayerView? = nil
	local showHelp, hideHelp = createHelp(menuLayer, callbacks)
	local showGift, hideGift = createGift(menuLayer)

	-- The hero as the recruits show him, or with `skin` in it. Built the first time.
	local preview: HeroPreviewModal.HeroPreviewModal? = nil
	local function showPreview(skin: string?)
		local shown = preview or HeroPreviewModal.create(menuLayer)
		preview = shown
		local from = if skin then `HERO PASS  •  TIER {TIERS}` else "COMES WITH THE HERO PASS"
		HeroPreviewModal.open(shown, PASS.hero, from, skin)
	end

	local body = MoreKit.frame("HeroPass", at(0, 0), at(1, 1), parent, 1)
	body.Visible = false
	local fitHall, burn = createHall(body)
	local fly = createSparks(body)
	local stage = MoreKit.frame("Stage", at(0.5, 0.5), at(1, 1), body, 3)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	local function fit()
		fitHall()
		local room = body.AbsoluteSize
		if room.Y > 0 then
			-- On a narrow screen it's less tall, so that the two still stand beside the dial.
			stage.Size = at(1, math.min(room.X / room.Y * HIGH / LEAST_WIDE, 1))
		end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local hero, heroWhen = createStatue(
		stage,
		"Hero",
		SIDE,
		HERO_NAME,
		C.EmeraldLight,
		{ heroId = PASS.hero, ascended = false, skin = nil },
		false,
		function()
			SoundPlayer.play("ui_click")
			showPreview(nil)
		end
	)
	local skin, skinWhen = createStatue(
		stage,
		"Skin",
		1 - SIDE,
		SKIN_NAME,
		LOOK.Gold,
		{ heroId = PASS.hero, ascended = false, skin = PASS.skin },
		true,
		function()
			SoundPlayer.play("ui_click")
			showPreview(PASS.skin)
		end
	)
	skinWhen.Text = `SKIN  •  TIER {TIERS}`

	local middle = box("Middle", stage, 0.5, 0, Vector2.new(MIDDLE, HIGH), 6)
	local dial = createDial(middle)
	local group = BUTTON_WIDE + BUTTON_GAP + BUTTON_HIGH
	local start = (MIDDLE - group) / 2
	local main = MoreKit.button(
		"Main",
		"",
		at(start / MIDDLE, BUTTON_TOP / HIGH),
		at(BUTTON_WIDE / MIDDLE, BUTTON_HIGH / HIGH),
		middle,
		"Green",
		8
	)
	local skipLeft = CLAIM_WIDE + BUTTON_GAP
	local skip = MoreKit.button(
		"Skip",
		"",
		at((start + skipLeft) / MIDDLE, BUTTON_TOP / HIGH),
		at((BUTTON_WIDE - skipLeft) / MIDDLE, BUTTON_HIGH / HIGH),
		middle,
		"Gold",
		8
	)
	skip.root.Visible = false
	GuildKit.help(
		middle,
		at((start + BUTTON_WIDE + BUTTON_GAP) / MIDDLE, BUTTON_TOP / HIGH),
		at(BUTTON_HIGH / MIDDLE, BUTTON_HIGH / HIGH),
		8,
		showHelp
	)
	local line = text(middle, "Line", "", C.EmeraldLight, 0, 100 / HIGH, 1, 8 / HIGH)
	local under = text(middle, "Under", "", LOOK.Words, 0, 108.5 / HIGH, 1, 7.5 / HIGH)
	main.root.Activated:Connect(function()
		local save = if view then view.heroPass else nil
		if save == nil then
			return
		elseif not save.owned then
			SoundPlayer.play("ui_click")
			shopRemote:FireServer("BuyHeroPass")
		elseif HeroPassRules.waiting(save) > 0 then
			SoundPlayer.play("ui_click")
			claim(nil)
		else
			SoundPlayer.play("ui_tab")
		end
	end)
	skip.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		shopRemote:FireServer("BuyHeroPassSkip")
	end)

	local track = Instance.new("ScrollingFrame")
	track.Name = "Track"
	track.BackgroundTransparency = 1
	track.BorderSizePixel = 0
	track.Position = at(0.008, TRACK_TOP / HIGH)
	track.Size = at(0.984, TRACK / HIGH)
	track.CanvasSize = at(3, 0)
	track.ScrollingDirection = Enum.ScrollingDirection.X
	track.ScrollBarThickness = 4
	track.ScrollBarImageColor3 = LOOK.Gold
	track.ZIndex = 3
	track.Parent = stage

	-- The road, and as much of it as is cleared. Its light goes on without a seam, so the clip holds the whole road.
	local road = MoreKit.frame("Road", at(0, ROAD_TOP / TRACK), at(1, ROAD / TRACK), track, 6)
	local function paving(name: string, image: string, parent: Instance): ImageLabel
		local made = GuildTheme.picture(name, image, at(0, 0), at(1, 1), parent, 1, Enum.ScaleType.Tile)
		made.TileSize = at(ROAD_TILE / LONG, 1)
		return made
	end
	paving("Stone", ART.Road, road)
	local walked = MoreKit.frame("Walked", at(0, 0), at(0, 1), road, 2)
	walked.ClipsDescendants = true
	local light = paving("Light", ART.RoadLit, walked)
	local fistArt = SpriteSheets.heroes[PASS.hero].ultimateEffects.fist
	local fist = GuildTheme.picture("Fist", if fistArt then fistArt.image else "", at(0, 0.5), at(0, 1.25), road, 3)
	fist.AnchorPoint = Vector2.new(0.82, 0.5)
	fist.Size = at(17.5 * 1.8 / LONG, 1.25)

	local signs = MoreKit.frame("Signs", at(0, 0), at(1, 1), track, 7)
	local cells: { Cell } = {}
	-- What the page shows, which runs after the player's own progress; where it started from, and when.
	local shown, target, from, startedAt, long = 0, 0, 0, 0, 0
	local lit = -1

	-- `progress` in the middle of the track. The canvas is as long as its art is at the track's height.
	local function look(progress: number)
		local seen = track.AbsoluteSize
		if seen.X > 0 then
			local whole = LONG / TRACK * seen.Y
			track.CanvasPosition =
				Vector2.new(math.clamp(along(progress) / LONG * whole - seen.X / 2, 0, math.max(whole - seen.X, 0)), 0)
		end
	end
	local function measure()
		local seen = track.AbsoluteSize
		if seen.X > 0 then
			-- Its share is of what the track is in.
			track.CanvasSize = at(LONG / TRACK * seen.Y / stage.AbsoluteSize.X, 0)
			look(shown)
		end
	end
	track:GetPropertyChangedSignal("AbsoluteSize"):Connect(measure)
	measure()

	-- Each tier as it is once the fist has come past it.
	local function dress()
		local save = if view then view.heroPass else nil
		if save == nil then
			return
		end
		for tier, cell in cells do
			local reached = tier <= lit
			local claimed = save.claimed[tostring(tier)] == true
			cell.waiting = reached and save.owned and not claimed
			cell.beam.Visible = reached and not claimed
			cell.beam.ImageTransparency = if save.owned then 0 else 0.35
			cell.glow.Visible = reached
			cell.glow.ImageTransparency = if claimed then 0.55 else 0
			cell.icon.ImageColor3 = if claimed then SPENT else C.White
			cell.icon.ImageTransparency = if claimed then 0.3 else 0
			cell.check.Visible = claimed
			cell.lock.Visible = reached and not save.owned
			cell.ready.Visible = cell.waiting
			cell.number.TextColor3 = if reached then C.White else LOOK.Soft
			if cell.stone then
				cell.stone.ImageColor3 = if reached then C.White else UNLIT
			end
			if not cell.waiting then
				cell.float.Position = at(0.5, cell.rest)
			end
		end
	end

	local function paint(progress: number)
		shown = progress
		local x = if progress >= TIERS then LONG else along(progress)
		walked.Size = at(math.max(x, 0.01) / LONG, 1)
		light.Size = at(LONG / math.max(x, 0.01), 1)
		light.TileSize = at(ROAD_TILE / LONG, 1)
		-- It starts on the road and stops at the last stand.
		fist.Position = at(math.clamp(x, 28, MIDDLES[TIERS] - 14) / LONG, 0.5)
		local tier = math.floor(progress)
		if tier ~= lit then
			local before = lit
			lit = tier
			dial.light(tier)
			dress()
			if before >= 0 and tier // CHAPTER > before // CHAPTER then
				dial.pop(tier // CHAPTER)
				SoundPlayer.play("reveal_star_pop")
			end
		end
		local into = math.floor((progress - tier) * STEP_POINTS + 0.5)
		dial.show(tier, if tier >= TIERS then "DONE" else `{into}/{STEP_POINTS}`)
	end

	-- The fist runs from where it is to where the player is.
	local function run()
		from, startedAt = shown, os.clock()
		long = RUN_TIME + math.abs(target - from) * RUN_TIER
	end

	local sayVersion = 0
	local function lines()
		local save = if view then view.heroPass else nil
		if save == nil then
			return
		end
		local tier = (HeroPassRules.tier(save))
		line.TextColor3 = C.EmeraldLight
		if save.owned then
			line.Text = if tier >= TIERS then "EVERY TIER REACHED" else `PLAY ROUTINES OR SKIP TO TIER {tier + 1}`
			under.Text = "NOW IN YOUR RECRUITS, UP TO +5"
		else
			line.Text = if tier == 0
				then `THEN {TIERS} REWARDS UP TO THE SKIN`
				else `YOUR {tier} REWARD{if tier == 1 then "" else "S"} RIGHT AWAY TOO`
			under.Text = "AND RECRUIT HIM UP TO +5"
		end
	end
	local function say(words: string, good: boolean)
		sayVersion += 1
		local version = sayVersion
		line.Text, under.Text = words, ""
		line.TextColor3 = if good then C.EmeraldLight else C.CrimsonLight
		task.delay(SAY_TIME, function()
			if sayVersion == version then
				lines()
			end
		end)
	end

	for tier, prize in PASS.tiers do
		local part = partOf(prize)
		cells[tier] = createCell(track, signs, tier, prize, function()
			if view and HeroPassRules.isReady(view.heroPass, tier) then
				SoundPlayer.play("ui_click")
				claim(tier)
			elseif prize.skin then
				SoundPlayer.play("ui_click")
				showPreview(PASS.skin)
			else
				SoundPlayer.play("ui_tab")
				say(`TIER {tier}: {part.amount} {part.name}`, true)
			end
		end)
	end

	-- A claimed reward goes off on its stand.
	local boom = SpriteSheets.heroes[PASS.hero].ultimateEffects.boom
	local function burst(cell: Cell)
		local made =
			GuildTheme.picture("Burst", if boom then boom.image else "", at(0.5, 0.5), at(0.6, 0.6), cell.float, 5)
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		local tween = TweenService:Create(
			made,
			TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = at(2, 2), ImageTransparency = 1 }
		)
		tween.Completed:Connect(function()
			made:Destroy()
		end)
		tween:Play()
	end

	local function update()
		if view == nil then
			return
		end
		local save = view.heroPass
		heroWhen.Text = if save.owned then "YOURS" else "YOURS RIGHT AWAY"
		local waiting, skipTo = HeroPassRules.waiting(save), HeroPassRules.skipTo(save)
		if not save.owned then
			main.setText(if PASS.product == 0 then "COMING SOON" else `GET THE PASS  •  R$ {commas(price)}`)
			main.setPalette(MoreKit.PALETTES[if PASS.product == 0 then "Slate" else "Green"])
		else
			main.setText(
				if skipTo and waiting > 0
					then `CLAIM {waiting}`
					elseif skipTo then "CLAIM"
					elseif waiting > 0 then `CLAIM ALL  •  {waiting}`
					else "NOTHING TO CLAIM"
			)
			main.setPalette(MoreKit.PALETTES[if waiting > 0 then "Green" else "Slate"])
		end
		skip.root.Visible = skipTo ~= nil
		skip.setText(if SKIP == 0 then "COMING SOON" else `SKIP TIER  R$ {commas(skipPrice)}`)
		skip.setPalette(MoreKit.PALETTES[if SKIP == 0 then "Slate" else "Gold"])
		main.root.Size = at((if skipTo then CLAIM_WIDE else BUTTON_WIDE) / MIDDLE, BUTTON_HIGH / HIGH)
		if line.Text == "" or under.Text ~= "" then
			lines()
		end
		local tier, into = HeroPassRules.tier(save)
		local reached = tier + into / STEP_POINTS
		if reached ~= target then
			target = reached
			run()
		end
		dress()
	end

	local open, posedAt = false, 0
	local frames = RunService.RenderStepped:Connect(function()
		if not open then
			return
		end
		local now = os.clock()
		if now - posedAt >= POSE_TIME then
			posedAt = now
			hero.animate(now)
			skin.animate(now)
			burn(now)
		end
		fly(now)
		if shown ~= target then
			local share = math.clamp((now - startedAt) / long, 0, 1)
			paint(
				if share >= 1
					then target
					else from + (target - from) * TweenService:GetValue(
						share,
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.Out
					)
			)
			-- The next tier in the middle.
			look(shown + 1)
		end
		-- What waits floats, as far as it's in view.
		local pixel = track.AbsoluteSize.Y / TRACK
		local left = track.CanvasPosition.X / pixel - ROOM
		local right = left + track.AbsoluteSize.X / pixel + ROOM * 2
		for tier, cell in cells do
			if cell.waiting and MIDDLES[tier] > left and MIDDLES[tier] < right then
				cell.float.Position = at(0.5, cell.rest + math.sin(now * 3.2 + cell.tier) * 0.014 - 0.014)
			end
		end
	end)
	body.Destroying:Connect(function()
		frames:Disconnect()
	end)

	local function hide()
		open, onScreen = false, false
		body.Visible = false
		hideHelp()
		hideGift()
		if preview then
			HeroPreviewModal.close(preview)
		end
	end

	local function claimed(given: Given)
		SoundPlayer.play("prog_gems_clink")
		if #given.skins > 0 then
			SoundPlayer.play("battle_drop_special")
			showGift(given)
		elseif #MoreKit.rewardParts(given.reward) > 1 then
			showGift(given)
		else
			say(MoreKit.rewardText(given.reward), true)
		end
	end
	rewardsRemote.OnClientEvent:Connect(function(kind: string, given: any)
		if kind == "HeroPassClaimed" and open then
			claimed(given)
		end
	end)
	-- Why the shop didn't sell something, and the tier SKIP TIER reached (ShopMenu tells the rest).
	shopRemote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "Refused" and open and typeof(value) == "string" then
			SoundPlayer.play("ui_error")
			say(value, false)
		elseif kind == "HeroPassSkipped" and open and typeof(value) == "number" then
			say(`TIER {value} REACHED: CLAIM ITS REWARD`, true)
		end
	end)

	return {
		show = function()
			if open then
				return
			end
			open, onScreen = true, true
			body.Visible = true
			readPrices(update)
			lit = -1
			line.Text = ""
			paint(0)
			look(1)
			update()
			run()
		end,
		hide = hide,
		setData = function(new: PlayerDataTypes.PlayerView)
			local before = if view then view.heroPass else nil
			view = new
			if open then
				update()
				if before and before.id == new.heroPass.id then
					for tier, cell in cells do
						if new.heroPass.claimed[tostring(tier)] and not before.claimed[tostring(tier)] then
							burst(cell)
						end
					end
				end
			end
		end,
	}
end

return HeroPassMenu
