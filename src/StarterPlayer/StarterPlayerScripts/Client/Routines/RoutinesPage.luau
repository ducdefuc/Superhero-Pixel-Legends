--!strict
-- ROUTINES (docs/ROUTINES.md), the first tab of its window (RoutinesMenu): a street through a whole day, from dawn on the
-- left to night on the right, with a stop for each step. The player's lead hero walks it as far as they got. The big
-- billboard has the step in front of them, with GO to its mode, and the gold one the day's gems. A tap on a stop puts that
-- step on the billboard instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local HeroPassConfig = require(ReplicatedStorage.Features.HeroPass.HeroPassConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RoutinesConfig = require(ReplicatedStorage.Features.Routines.RoutinesConfig)
local RoutinesRules = require(ReplicatedStorage.Features.Routines.RoutinesRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local WorldBossRules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local GuildKit = require(script.Parent.Parent.Guild.GuildKit)
local GuildTheme = require(script.Parent.Parent.Guild.GuildTheme)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type Step = RoutinesConfig.Step
type Save = PlayerDataTypes.RoutineSave
type PlayerView = PlayerDataTypes.PlayerView

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local commas = SuperheroTheme.withCommas
local ART = UiIcons.Routines
local STEPS, EXTRAS = RoutinesConfig.STEPS, RoutinesConfig.EXTRAS

-- The street is measured in its art's own pixels (tools/ui/make_routines_art.py).
local SCENE = Vector2.new(340, 186)
local STREET_TOP, STREET = 156, Vector2.new(64, 30)
local ROUTE_TOP, ROUTE = 173, Vector2.new(16, 9)
local STOPS_LEFT, STOPS_APART, STOP_TOP, STOP = 4, 33.2, 112, Vector2.new(34, 48)
-- A stop's ring: its middle, and its icon's size.
local RING, STOP_ICON = 17, 19
local BOARD_LEFT, BOARDS_TOP, BOARD = 8, 12, Vector2.new(208, 105)
local PRIZE_LEFT, PRIZE = 224, Vector2.new(108, 105)
local GEMS = Vector2.new(92, 46)
-- The hero on the street: where their feet are, how tall they are, how fast they walk (pixels a second) and how high and
-- how often they bounce on their way.
local WALK_FEET, WALKER, WALK_SPEED, BOUNCE, BOUNCES = 171, 27, 95, 2.4, 3.4
-- The arrows on the street run on under the way already walked, this fast.
local ARROW_SPEED = 9
local DONE, NOW = Color3.fromRGB(80, 240, 140), Color3.fromRGB(255, 214, 84)
local WAY_AHEAD, UNLIT = Color3.fromRGB(96, 100, 138), Color3.fromRGB(120, 122, 148)
-- The figures change their pose this often.
local POSE_TIME = 0.1

local ICONS: { [RoutinesConfig.Place]: string } = {
	Story = ART.Story,
	Raids = ART.Raids,
	Origin = UiIcons.Origins.Science,
	Rush = UiIcons.DivineStar,
	Arena = UiIcons.Arena.Token,
	Recruit = UiIcons.Summon,
	Hatch = UiIcons.PetsNav,
	Infinite = UiIcons.Boards.Wave,
	Guild = UiIcons.MoreMenu.Guild,
	World = ART.World,
}

-- Who stands on the billboard for a step: an enemy, a hero or a picture.
type Face = { enemy: string?, hero: PlayerDataTypes.CardIcon?, image: string? }
local FACES: { [RoutinesConfig.Place]: Face } = {
	Story = { enemy = "Arish" },
	Raids = { enemy = "RaidDrDemise" },
	Origin = { enemy = "Odin" },
	Rush = { enemy = "Ezzon" },
	Arena = { hero = { heroId = "GodKiller", skin = "GodKillerSecret" } },
	Recruit = { image = UiIcons.Summon },
	Hatch = { image = UiIcons.Pets.EggIcon },
	Infinite = { enemy = "WarMech" },
}

export type Callbacks = {
	-- GO: the step's mode opens.
	onGo: (place: RoutinesConfig.Place) -> (),
	onClaim: () -> (),
}

-- `show` and `hide` as its tab is picked and left.
export type Page = {
	show: () -> (),
	hide: () -> (),
	setData: (view: PlayerView) -> (),
	-- The gems came (RoutinesProgress.claim).
	claimed: (reward: RewardsConfig.Reward) -> (),
}

local RoutinesPage = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function faceOf(step: Step): Face
	if step.place == "Guild" then
		return { enemy = (GuildBoss.at(now())).id }
	elseif step.place == "World" then
		return { enemy = WorldBossRules.bossOf(WorldBossRules.windowOf(now())).id }
	end
	return FACES[step.place]
end

local function amount(step: Step, count: number): string
	return if step.seconds
		then `{count // 60}/{step.goal // 60} MIN`
		else `{commas(math.floor(count))}/{commas(step.goal)}`
end

-- A picture of the scene in the box (x, y, size) of `parent`, which is `room` art pixels big.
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
	return GuildTheme.picture(
		name,
		image,
		at(x / room.X, y / room.Y),
		at(size.X / room.X, size.Y / room.Y),
		parent,
		z,
		Enum.ScaleType.Stretch
	)
end

-- The same for words, a frame and anything else that takes a position and a size.
local function box(room: Vector2, x: number, y: number, w: number, h: number): (UDim2, UDim2)
	return at(x / room.X, y / room.Y), at(w / room.X, h / room.Y)
end

local function words(
	parent: Instance,
	name: string,
	room: Vector2,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	align: Enum.TextXAlignment?,
	z: number?
): TextLabel
	return text(parent, name, "", color, x / room.X, y / room.Y, w / room.X, h / room.Y, align, z or 6)
end

local function pulse(target: Instance, seconds: number, goal: { [string]: any }): Tween
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	return TweenService:Create(target, info, goal)
end

-- Tiles `size` art pixels big from the scene's left edge over (from, wide).
local function tiled(name: string, image: string, parent: Instance, wide: number, size: Vector2, z: number): ImageLabel
	local made = GuildTheme.picture(name, image, at(0, 0), at(1, 1), parent, z, Enum.ScaleType.Tile)
	made.TileSize = at(size.X / wide, 1)
	return made
end

type Stop = {
	light: ImageLabel,
	icon: ImageLabel,
	check: ImageLabel,
	scale: UIScale,
	-- The middle of its ring on the street.
	x: number,
}

local function createStop(stage: Frame, index: number, step: Step, extra: boolean, onTap: () -> ()): Stop
	local left = STOPS_LEFT + (index - 1) * STOPS_APART
	local position, size = box(SCENE, left, STOP_TOP, STOP.X, STOP.Y)
	local holder = MoreKit.frame(`Stop{index}`, position, size, stage, 5)
	piece("Post", if extra then ART.StopExtra else ART.Stop, holder, STOP, 0, 0, STOP, 1)
	local light = piece("Light", if extra then ART.StopExtraLight else ART.StopLight, holder, STOP, 0, 0, STOP, 2)
	-- The Rush's star has a wide margin of its own.
	local across = if step.place == "Rush" then STOP_ICON * 1.6 else STOP_ICON
	local picture = piece("Icon", ICONS[step.place], holder, STOP, RING, RING, Vector2.new(across, across), 3)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ScaleType = Enum.ScaleType.Fit
	local scale = Instance.new("UIScale")
	scale.Parent = picture
	local check = piece("Check", UiIcons.Check, holder, STOP, 27, 27, Vector2.new(13, 13), 4)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	if extra then
		local gems = `+{RoutinesConfig.EXTRA_GEMS // 1000}K`
		words(holder, "Gems", STOP, -2, -7.5, 38, 7.5, LOOK.Gold, nil, 4).Text = gems
	end
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = at(1, 1)
	tap.ZIndex = 6
	tap.Parent = holder
	local function grow(to: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = to }):Play()
	end
	tap.MouseEnter:Connect(function()
		grow(1.15)
		SoundPlayer.play("ui_hover")
	end)
	tap.MouseLeave:Connect(function()
		grow(1)
	end)
	tap.Activated:Connect(onTap)
	return { light = light, icon = picture, check = check, scale = scale, x = left + RING }
end

-- `parent` is the whole window.
function RoutinesPage.create(parent: Frame, callbacks: Callbacks): Page
	local scene = MoreKit.frame("Routines", at(0, 0), at(1, 1), parent, 1)
	scene.ClipsDescendants = true
	scene.Visible = false
	local day = piece("Day", ART.Day, scene, SCENE, 0, 0, SCENE, 1)
	day.AnchorPoint = Vector2.new(0.5, 1)
	day.Position = at(0.5, 1)
	-- As big as fits, standing on the window's bottom; the sky fills what's left over it.
	local stage = MoreKit.frame("Stage", at(0.5, 1), at(1, 1), scene, 2)
	stage.AnchorPoint = Vector2.new(0.5, 1)
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = SCENE.X / SCENE.Y
	shape.Parent = stage
	local function fit()
		local room = scene.AbsoluteSize
		if room.X > 0 and room.Y > 0 then
			local grow = math.max(room.X / SCENE.X, room.Y / SCENE.Y)
			day.Size = at(SCENE.X * grow / room.X, SCENE.Y * grow / room.Y)
		end
	end
	scene:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	-- The street goes on past the stage on both sides, by whole tiles.
	local beyond = STREET.X * 3
	local long = SCENE.X + beyond * 2
	local function strip(name: string, top: number, high: number, z: number): Frame
		local position, size = box(SCENE, -beyond, top, long, high)
		return MoreKit.frame(name, position, size, stage, z)
	end
	local pavement = strip("Pavement", STREET_TOP, STREET.Y, 1)
	tiled("Street", ART.Street, pavement, long, STREET, 1)
	local ahead = strip("Ahead", ROUTE_TOP, ROUTE.Y, 2)
	ahead.ClipsDescendants = true
	local resting = tiled("Arrows", ART.Route, ahead, long, ROUTE, 1)
	resting.ImageColor3 = WAY_AHEAD
	-- The way walked: its arrows run on inside what's cut to the hero, and those ahead start there.
	local walked = strip("Walked", ROUTE_TOP, ROUTE.Y, 3)
	walked.ClipsDescendants = true
	local running = tiled("Arrows", ART.Route, walked, long, ROUTE, 1)
	running.ImageColor3 = DONE

	-- The step in front.
	local boardAt, boardSize = box(SCENE, BOARD_LEFT, BOARDS_TOP, BOARD.X, BOARD.Y)
	local board = MoreKit.frame("Board", boardAt, boardSize, stage, 3)
	piece("Frame", ART.Board, board, BOARD, 0, 0, BOARD, 1)
	local windowAt, windowSize = box(BOARD, 128, 14, 75, 75)
	local window = MoreKit.frame("Window", windowAt, windowSize, board, 2)
	window.ClipsDescendants = true
	local figure = GuildKit.figure(window, 0.5, 1, 0.76, 2, true, 0)
	local still = GuildTheme.picture("Picture", "", at(0.5, 0.54), at(0.66, 0.66), window, 3)
	still.AnchorPoint = Vector2.new(0.5, 0.5)
	local head = words(board, "Head", BOARD, 11, 18, 118, 8, LOOK.Gold, GuildKit.LEFT)
	local title = words(board, "Title", BOARD, 11, 28, 118, 22, C.White, GuildKit.LEFT)
	title.TextWrapped = true
	local meterAt, meterSize = box(BOARD, 11, 53, 116, 11)
	local meter = SuperheroTheme.meter({
		name = "Progress",
		position = meterAt,
		size = meterSize,
		parent = board,
		fillLight = C.EmeraldLight,
		fillMain = C.Emerald,
		text = "",
		zIndex = 6,
	})
	local goAt, goSize = box(BOARD, 11, 68, 62, 16.5)
	local goHolder = MoreKit.frame("Go", goAt, goSize, board, 7)
	local goScale = Instance.new("UIScale")
	goScale.Parent = goHolder
	local go = MoreKit.button("GoButton", "GO", at(0, 0), at(1, 1), goHolder, "Red", 7)
	local gives = words(board, "Gives", BOARD, 77, 69.5, 50, 13, LOOK.Words, GuildKit.LEFT)
	gives.TextWrapped = true

	-- The day's gems.
	local prizeAt, prizeSize = box(SCENE, PRIZE_LEFT, BOARDS_TOP, PRIZE.X, PRIZE.Y)
	local prize = MoreKit.frame("Prize", prizeAt, prizeSize, stage, 3)
	piece("Frame", ART.Prize, prize, PRIZE, 0, 0, PRIZE, 1)
	local heap = piece("Gems", ART.Gems, prize, PRIZE, PRIZE.X / 2, 37, GEMS, 2)
	heap.AnchorPoint = Vector2.new(0.5, 0.5)
	local heapScale = Instance.new("UIScale")
	heapScale.Parent = heap
	local gems = words(prize, "Amount", PRIZE, 8, 58, 92, 11, LOOK.Gold)
	local line = words(prize, "Line", PRIZE, 8, 70.5, 92, 7, C.White)
	local timer = words(prize, "Timer", PRIZE, 8, 79.5, 92, 6.5, LOOK.Soft)
	local claimAt, claimSize = box(PRIZE, 15, 71, 78, 16)
	local claimHolder = MoreKit.frame("Claim", claimAt, claimSize, prize, 7)
	local claimScale = Instance.new("UIScale")
	claimScale.Parent = claimHolder
	local claim = MoreKit.button("ClaimButton", "CLAIM", at(0, 0), at(1, 1), claimHolder, "Green", 7)

	-- The lead hero on the street.
	local spot = MoreKit.frame("Walker", at(0, 0), at(WALKER / SCENE.X, WALKER / SCENE.Y), stage, 8)
	spot.AnchorPoint = Vector2.new(0.5, 1)
	local shadow = MoreKit.frame("Shadow", at(0, 0), at(WALKER * 0.62 / SCENE.X, 3.4 / SCENE.Y), stage, 7)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundColor3 = C.Ink
	shadow.BackgroundTransparency = 0.55
	SuperheroTheme.corner(shadow, 99)
	local walker = GuildKit.figure(spot, 0.5, 1, 1, 8, false, 0.3)

	local view: PlayerView? = nil
	local save = RoutinesRules.newSave()
	-- The stop that was tapped, nil for the step in front.
	local picked: Step? = nil
	local stops: { [string]: Stop } = {}
	-- Where the hero is on the street and where they're going; nil until the page is first seen.
	local place: number? = nil
	local target = 0
	local shownFace, shownWalker = "", ""
	local paint: () -> ()

	local function inGuild(): boolean
		return view ~= nil and view.guild.id ~= ""
	end

	local function stateOf(step: Step): "Done" | "Now" | "Locked"
		local index = table.find(STEPS, step)
		if index then
			return if index <= save.done then "Done" elseif index == save.done + 1 then "Now" else "Locked"
		elseif save.extras[step.id] then
			return "Done"
		end
		return if RoutinesRules.isDone(save) then "Now" else "Locked"
	end

	local function add(step: Step, index: number, extra: boolean)
		stops[step.id] = createStop(stage, index, step, extra, function()
			SoundPlayer.play("ui_tab")
			picked = if picked == step or step == RoutinesRules.next(save, inGuild()) then nil else step
			paint()
		end)
	end
	for index, step in STEPS do
		add(step, index, false)
	end
	for index, step in EXTRAS do
		add(step, #STEPS + index, true)
	end

	local function leader(): PlayerDataTypes.CardIcon?
		local heroId = if view then view.team[1] else nil
		for _, id in if view then view.team else {} do
			if id ~= "" then
				heroId = id
				break
			end
		end
		local hero = if view and heroId then view.heroes[heroId] else nil
		return if hero and heroId then { heroId = heroId, ascended = hero.ascended, skin = hero.skin } else nil
	end

	local function showFace(step: Step?)
		local face: Face = if step then faceOf(step) else { hero = leader() }
		local hero = face.hero
		local key = face.enemy or face.image or if hero then `{hero.heroId} {hero.ascended} {hero.skin}` else ""
		if key == shownFace then
			return
		end
		shownFace = key
		still.Image = face.image or ""
		if face.enemy then
			figure.showEnemy(face.enemy)
		else
			figure.showHero(hero)
		end
	end

	local function paintBoard()
		local step = picked or RoutinesRules.next(save, inGuild())
		showFace(step)
		if step == nil then
			head.Text, title.Text, gives.Text = "TODAY'S ROUTINE", "ALL DONE! SEE YOU TOMORROW", ""
			meter.setValue(1)
			if meter.label then
				meter.label.Text = `{#STEPS + #EXTRAS}/{#STEPS + #EXTRAS} STEPS`
			end
			goHolder.Visible = false
			return
		end
		local index = table.find(STEPS, step)
		local state = stateOf(step)
		local count = RoutinesRules.progress(save, step)
		head.Text = if index then `STEP {index} OF {#STEPS}` else "EXTRA STEP"
		title.Text = step.text
		meter.setValue(count / step.goal, 0.25)
		if meter.label then
			meter.label.Text = if state == "Done" then "DONE" else amount(step, count)
		end
		goHolder.Visible = state ~= "Done"
		if state == "Locked" then
			go.setText(`AFTER STEP {if index then index - 1 else #STEPS}`)
			go.setPalette(MoreKit.PALETTES.Slate)
		elseif step.guild and not inGuild() then
			go.setText("FIND A GUILD")
			go.setPalette(MoreKit.PALETTES.Green)
		else
			go.setText("GO")
			go.setPalette(MoreKit.PALETTES[if step.place == "Recruit" or step.place == "Hatch" then "Green" else "Red"])
		end
		gives.Text = if state == "Done"
			then ""
			elseif step.gift then `COMES WITH {step.gift.eggs} FREE EGGS`
			elseif index then `+{HeroPassConfig.ROUTINE} HERO PASS POINTS`
			else `+{commas(RoutinesConfig.EXTRA_GEMS)} GEMS`
	end

	local function paintPrize()
		local waiting, step = save.waiting > 0, RoutinesRules.next(save, inGuild())
		claimHolder.Visible = waiting
		line.Visible, timer.Visible = not waiting, not waiting
		local worth = RoutinesConfig.GEMS
		if waiting then
			worth = save.waiting
		elseif not RoutinesRules.isDone(save) then
			line.Text = `FINISH ALL {#STEPS} STEPS`
		elseif step then
			worth = RoutinesConfig.EXTRA_GEMS
			line.Text = "FOR EACH EXTRA STEP"
		else
			worth = RoutinesRules.most()
			line.Text = "ALL YOURS TODAY"
		end
		gems.Text = `{commas(worth)} GEMS`
	end

	local function paintStops()
		local front = RoutinesRules.next(save, inGuild())
		local shown = picked or front
		for _, list in { STEPS, EXTRAS } do
			for _, step in list do
				local stop, state = stops[step.id], stateOf(step)
				stop.light.Visible = state ~= "Locked" or step == shown
				stop.light.ImageColor3 = if state == "Done" then DONE elseif state == "Now" then NOW else C.White
				stop.icon.ImageColor3 = if state == "Locked" then UNLIT else C.White
				stop.check.Visible = state == "Done"
			end
		end
		target = if front then stops[front.id].x else stops[EXTRAS[#EXTRAS].id].x
		-- The first time, and on a new day, they come walking from the stop before it.
		if place == nil or place > target then
			place = target - STOPS_APART
		end
	end

	paint = function()
		save = RoutinesRules.on(if view then view.routine else save, RewardsConfig.dayOf(now()))
		paintStops()
		paintBoard()
		paintPrize()
		local hero = leader()
		local key = if hero then `{hero.heroId} {hero.ascended} {hero.skin}` else ""
		if key ~= shownWalker then
			shownWalker = key
			walker.showHero(hero)
		end
	end

	go.root.Activated:Connect(function()
		local step = picked or RoutinesRules.next(save, inGuild())
		if step and stateOf(step) == "Now" then
			SoundPlayer.play("ui_click")
			callbacks.onGo(step.place)
		else
			SoundPlayer.play("ui_tab")
		end
	end)
	claim.root.Activated:Connect(function()
		if save.waiting > 0 then
			SoundPlayer.play("ui_click")
			callbacks.onClaim()
		end
	end)

	local function stand(x: number, high: number)
		spot.Position = at(x / SCENE.X, (WALK_FEET - high) / SCENE.Y)
		shadow.Position = at(x / SCENE.X, WALK_FEET / SCENE.Y)
		local far = math.max(x + beyond, 1)
		walked.Size = at(far / SCENE.X, ROUTE.Y / SCENE.Y)
		local rest = long - far
		ahead.Position = at((far - beyond) / SCENE.X, ROUTE_TOP / SCENE.Y)
		ahead.Size = at(rest / SCENE.X, ROUTE.Y / SCENE.Y)
		-- They stay where they are on the road.
		resting.Position = at(-far / rest, 0)
		resting.Size = at(long / rest, 1)
	end

	local loops = {
		pulse(goScale, 0.55, { Scale = 1.05 }),
		pulse(claimScale, 0.45, { Scale = 1.07 }),
	}
	local open, posedAt, second = false, 0, 0
	local frames = RunService.RenderStepped:Connect(function(dt: number)
		if not open then
			return
		end
		local clock = os.clock()
		if clock - posedAt >= POSE_TIME then
			posedAt = clock
			figure.animate(clock)
			walker.animate(clock)
		end
		-- As many arrows as there's way, each a little further on every frame.
		local shift = clock * ARROW_SPEED % ROUTE.X
		local wide = walked.Size.X.Scale * SCENE.X
		running.Position = at((shift - ROUTE.X) / wide, 0)
		running.Size = at((wide + ROUTE.X) / wide, 1)
		running.TileSize = at(ROUTE.X / (wide + ROUTE.X), 1)
		local from = place or target
		if from ~= target then
			local reach = WALK_SPEED * dt
			local x = from + math.clamp(target - from, -reach, reach)
			place = x
			local high = if x == target then 0 else math.abs(math.sin(clock * BOUNCES * math.pi)) * BOUNCE
			stand(x, high)
			if x == target then
				SoundPlayer.play("prog_equip")
			end
		end
		local front = RoutinesRules.next(save, inGuild())
		for id, stop in stops do
			local lit = front ~= nil and id == front.id
			stop.light.ImageTransparency = if lit then 0.25 + math.sin(clock * 4) * 0.25 else 0
		end
		if save.waiting > 0 then
			heapScale.Scale = 1 + math.sin(clock * 3.4) * 0.03
		end
		if clock - second >= 0.5 then
			second = clock
			local left = RewardsConfig.secondsToNextDay(now())
			timer.Text = `NEW ROUTINE IN {MoreKit.duration(left)}`
			if RewardsConfig.dayOf(now()) ~= save.day then
				picked = nil
				paint()
			end
		end
	end)
	scene.Destroying:Connect(function()
		frames:Disconnect()
	end)

	return {
		show = function()
			if open then
				return
			end
			open = true
			picked = nil
			scene.Visible = true
			paint()
			stand(place or target, 0)
			for _, tween in loops do
				tween:Play()
			end
		end,
		hide = function()
			open = false
			scene.Visible = false
			for _, tween in loops do
				tween:Pause()
			end
		end,
		setData = function(new: PlayerView)
			local before = RoutinesRules.next(save, inGuild())
			view = new
			if not open then
				return
			end
			-- A step got done while the window is open (a fight goes on behind it).
			if
				before
				and new.routine.day == save.day
				and RoutinesRules.progress(new.routine, before) >= before.goal
			then
				picked = nil
				SoundPlayer.play("reveal_star_pop")
			end
			paint()
		end,
		claimed = function(reward: RewardsConfig.Reward)
			if not open then
				return
			end
			SoundPlayer.play("prog_gems_clink")
			SoundPlayer.play("battle_drop_special")
			local flying = words(prize, "Claimed", PRIZE, 2, 34, 104, 14, C.EmeraldLight, nil, 9)
			flying.Text = `+{commas(reward.gems or 0)}`
			local rise = TweenService:Create(
				flying,
				TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = at(2 / PRIZE.X, 8 / PRIZE.Y), TextTransparency = 1 }
			)
			rise.Completed:Connect(function()
				flying:Destroy()
			end)
			rise:Play()
			heapScale.Scale = 1.25
			TweenService:Create(heapScale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end,
	}
end

return RoutinesPage
