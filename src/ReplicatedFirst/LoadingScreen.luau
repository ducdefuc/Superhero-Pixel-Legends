--!strict
-- The loading screen, "The Living Cover" (docs/CODEX_TALK.md, Problem 3; the design is Codex's,
-- Turn 2). The owner's cover comes alive: a purple sky over a ruined city, a portal opening, four
-- heroes rising out of it, the MARVEL PIXEL HEROES title landing across them, and a gold power bar
-- charging underneath. When the game is ready the sky splits open through the middle.
--
-- LoadingBoot shows it the moment the client starts. The main client (init.client) says when the
-- first screen is up and how far its pictures have got, then lifts it. Picture waits end 5 s after
-- it appears at the latest (the owner's limit), exit included.
--
-- It runs before the rest of the game has arrived, so it uses nothing from ReplicatedStorage: the
-- few picture ids are copied from UiIcons and SpriteSheets (named beside each), the font is the
-- built-in Arcade, and everything else is drawn with frames. Pause it at any moment, even before a
-- single picture has arrived, and it should still look like a finished title screen.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LoadingScreen = {}

-- Seconds after it appears by which the client stops waiting for pictures, so that the 0.4 s exit,
-- started within a frame of it, ends by LIMIT.
local EXIT_BY = 4.55
-- The owner's limit: nothing decorative and no picture download keeps it up past this.
local LIMIT = 5
-- A client that never reports (one that errored) still gets the screen lifted.
local SAFETY = 30
-- The status line changes at most this often.
local STATUS_HOLD = 0.7
-- The composition is drawn on a 960×540 stage, scaled to fit the safe area.
local STAGE = Vector2.new(960, 540)
local CENTER = Vector2.new(0.5, 0.5)

-- Pictures, copied from their sources (keep them in step).
local GALAXY = "rbxassetid://72068487769055" -- UiIcons.SummonGalaxy
local RING = "rbxassetid://78710552113462" -- UiIcons.ShockwaveRing
local SPARK = "rbxassetid://94185998439682" -- UiIcons.Spark

type HeroSpot = { image: string, x: number, y: number, w: number, h: number, z: number, inner: boolean }

-- SpriteSheets.heroes[id].card, left to right as on the cover. The middle two stand taller and in
-- front.
local HEROES: { HeroSpot } = {
	-- MetalHero
	{ image = "rbxassetid://77067239169314", x = 251, y = 233, w = 164, h = 226, z = 8, inner = false },
	-- ThunderHero
	{ image = "rbxassetid://112039675533832", x = 365, y = 199, w = 268, h = 291, z = 10, inner = true },
	-- ShieldHero
	{ image = "rbxassetid://104405150133502", x = 550, y = 208, w = 248, h = 276, z = 11, inner = true },
	-- SpiderHero
	{ image = "rbxassetid://77350568866405", x = 706, y = 231, w = 184, h = 229, z = 9, inner = false },
}

-- The six glints behind the heroes: x, y, size. Lit in pairs from the outside in.
local GLINTS = {
	{ 162, 159, 18 },
	{ 787, 185, 18 },
	{ 315, 73, 24 },
	{ 741, 269, 12 },
	{ 464, 104, 14 },
	{ 646, 80, 20 },
}

-- The ruined city: two rows of 12 buildings, heights as a share of the screen's height.
local FAR_CITY = { 0.42, 0.34, 0.38, 0.28, 0.22, 0.20, 0.19, 0.23, 0.27, 0.37, 0.32, 0.44 }
local NEAR_CITY = { 0.31, 0.23, 0.26, 0.18, 0.16, 0.15, 0.15, 0.17, 0.20, 0.28, 0.24, 0.33 }

local INK = "#08091B"

local function hex(code: string): Color3
	return Color3.fromHex(code)
end

local function new(className: string, props: { [string]: any }, parent: Instance?): any
	local made = Instance.new(className)
	for key, value in props do
		(made :: any)[key] = value
	end
	if parent then
		made.Parent = parent
	end
	return made
end

-- A centred block at x, y (its centre) in its parent's units.
local function block(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: string,
	z: number
): Frame
	return new("Frame", {
		Name = name,
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = hex(color),
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent)
end

local function stroke(parent: Instance, color: string, thickness: number, miter: boolean?): UIStroke
	return new("UIStroke", {
		Color = hex(color),
		Thickness = thickness,
		LineJoinMode = if miter then Enum.LineJoinMode.Miter else Enum.LineJoinMode.Round,
	}, parent)
end

-- Stops are { position, colour }, the colour a hex code or a Color3.
local function gradient(parent: Instance, stops: { { any } }, rotation: number): UIGradient
	local keys = {}
	for _, stop in stops do
		local color = if typeof(stop[2]) == "Color3" then stop[2] else hex(stop[2])
		table.insert(keys, ColorSequenceKeypoint.new(stop[1], color))
	end
	return new("UIGradient", { Color = ColorSequence.new(keys), Rotation = rotation }, parent)
end

local function words(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: string,
	z: number
): TextLabel
	return new("TextLabel", {
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		Font = Enum.Font.Arcade,
		Text = text,
		TextColor3 = hex(color),
		TextScaled = true,
		TextWrapped = false,
		ZIndex = z,
	}, parent)
end

-- The opening, the heroes' entrance and the exit run on their own clock, which moves at most one
-- 20 fps step a frame. When the game freezes for a moment (the place still arriving, the client
-- building its screens), the motion waits and then carries on, rather than jumping to its end. The
-- time limits above are real time, and so is the exit, so that it always ends inside them.
local MAX_STEP = 1 / 20
-- How long the heroes' entrance runs on the clock, from the title moving to its landing settling.
local ENTRANCE = 0.5
-- The last moment a hero entrance may start: it can still land, and the exit start, by EXIT_BY.
local LAST_ENTRANCE = EXIT_BY - ENTRANCE

local IN = Enum.EasingDirection.In
local OUT = Enum.EasingDirection.Out
local IN_OUT = Enum.EasingDirection.InOut

type Track = {
	at: number,
	length: number,
	target: Instance,
	property: string,
	from: any,
	to: any,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
}

local shown = false
local exiting = false
local released = false
local admitting = true
local overBudget = false
local shownAt = 0
local clock = 0
-- When the exit began, in real time and on the clock: from then the clock follows real time.
local exitStartedAt = 0
local exitClock = 0
local tracks: { Track } = {}
local cues: { { at: number, run: () -> () } } = {}
-- The resting loops and the bar's fill, which are plain tweens, stopped when the exit starts.
local tweens: { Tween } = {}
local sky: ScreenGui? = nil
local cover: ScreenGui? = nil
local frames: RBXScriptConnection? = nil
-- Parts the opening, the progress and the exit move.
local parts: { [string]: any } = {}
local heroLabels: { ImageLabel } = {}
local heroScales: { UIScale } = {}
local warmCopies: { ImageLabel } = {}
local glints: { ImageLabel } = {}
local heroesIn = false
-- When the heroes' entrance has settled, on the clock, and whether it started after the opening.
local entranceEnds = 0
local entranceLate = false
-- A finish waiting for the entrance to settle: whether every picture was in.
local heldFinish: boolean? = nil
local metering = false
local shownProgress = 0
local fill: Tween? = nil
local statusText = ""
local statusSince = 0
local pendingStatus: string? = nil

-- Timings for testing: seconds from when it appeared, and the longest gap between frames.
LoadingScreen.stats = {
	firstScreen = -1,
	exit = -1,
	released = -1,
	exitKind = "",
	longestFrame = 0,
}

-- Moves `target`'s properties to `goal` over `length` seconds, starting `delay` seconds from now on
-- the clock. Each starts from wherever the property is when its time comes, as a tween would.
local function animate(
	target: Instance,
	delay: number,
	length: number,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
	goal: { [string]: any }
)
	for property, value in goal do
		table.insert(tracks, {
			at = clock + delay,
			length = length,
			target = target,
			property = property,
			from = nil,
			to = value,
			style = style,
			direction = direction,
		})
	end
end

-- Runs `run` `delay` seconds from now on the clock.
local function cue(delay: number, run: () -> ())
	table.insert(cues, { at = clock + delay, run = run })
end

local function lerp(from: any, to: any, alpha: number): any
	if typeof(from) == "number" then
		return from + (to - from) * alpha
	end
	return from:Lerp(to, alpha)
end

-- Moves the clock on by one frame and applies everything that's due.
local function advance(dt: number)
	if exiting then
		clock = exitClock + (os.clock() - exitStartedAt)
	else
		clock += math.min(dt, MAX_STEP)
	end
	while true do
		local first = 0
		for i, item in cues do
			if item.at <= clock and (first == 0 or item.at < cues[first].at) then
				first = i
			end
		end
		if first == 0 then
			break
		end
		table.remove(cues, first).run()
	end
	local i = 1
	while i <= #tracks do
		local track = tracks[i]
		if clock >= track.at then
			local target = track.target :: any
			if track.from == nil then
				track.from = target[track.property]
			end
			local alpha = if track.length > 0 then math.min((clock - track.at) / track.length, 1) else 1
			target[track.property] =
				lerp(track.from, track.to, TweenService:GetValue(alpha, track.style, track.direction))
			if alpha >= 1 then
				table.remove(tracks, i)
				continue
			end
		end
		i += 1
	end
end

-- A plain tween, for the loops that just keep going.
local function play(target: Instance, info: TweenInfo, goal: { [string]: any }): Tween
	local made = TweenService:Create(target, info, goal)
	table.insert(tweens, made)
	made:Play()
	return made
end

local function loop(length: number): TweenInfo
	return TweenInfo.new(length, Enum.EasingStyle.Sine, IN_OUT, -1, true)
end

local function applyStatus(text: string)
	statusText = text
	statusSince = os.clock()
	pendingStatus = nil
	parts.status.Text = text
end

local function setStatus(text: string, now: boolean?)
	if text == statusText then
		pendingStatus = nil
	elseif now or os.clock() - statusSince >= STATUS_HOLD then
		applyStatus(text)
	else
		pendingStatus = text
	end
end

-- Fades everything under `root` out, on the clock.
local function fadeAll(
	root: Instance,
	delay: number,
	length: number,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection
)
	for _, item in root:GetDescendants() do
		if item:IsA("GuiObject") then
			local goal: { [string]: any } = {}
			if item.BackgroundTransparency < 1 then
				goal.BackgroundTransparency = 1
			end
			if item:IsA("ImageLabel") or item:IsA("ImageButton") then
				goal.ImageTransparency = 1
			elseif item:IsA("TextLabel") or item:IsA("TextButton") then
				goal.TextTransparency = 1
			end
			if next(goal) then
				animate(item, delay, length, style, direction, goal)
			end
		elseif item:IsA("UIStroke") then
			animate(item, delay, length, style, direction, { Transparency = 1 })
		end
	end
end

local function buildSky(): ScreenGui
	local gui = new("ScreenGui", {
		Name = "LoadingSky",
		DisplayOrder = 100,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ClipToDeviceSafeArea = false,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})

	-- The sky is two halves that meet at the middle, so it can split open at the end. The halves
	-- share one gradient: #090D22, #25164B, #492064, #0B1020 at 0, .34, .68 and 1 of the screen.
	local seam = hex("#25164B"):Lerp(hex("#492064"), (0.5 - 0.34) / 0.34)
	local top = new("Frame", {
		Name = "TopHalf",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, 0, 0.5, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, gui)
	gradient(top, { { 0, "#090D22" }, { 0.68, "#25164B" }, { 1, seam } }, 90)
	local bottom = new("Frame", {
		Name = "BottomHalf",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 0, 0.5, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, gui)
	gradient(bottom, { { 0, seam }, { 0.36, "#492064" }, { 1, "#0B1020" } }, 90)

	-- A low magenta glow on the horizon: the burning city on the cover.
	local horizon = new("Frame", {
		Name = "Horizon",
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(1, 0.68),
		BackgroundColor3 = hex("#B53575"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, bottom)
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.66),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, horizon)
	parts.horizon = horizon

	-- The ruined city, tallest at the edges and quiet in the middle behind the title.
	local function row(heights: { number }, color: string, z: number, name: string): { Frame }
		local made = {}
		for i, height in heights do
			table.insert(
				made,
				new("Frame", {
					Name = name .. i,
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale((i - 1) / 12, 1),
					-- Heights are shares of the screen; this half is half of it. One extra pixel
					-- covers the seams.
					Size = UDim2.new(1 / 12, 1, height * 2, 0),
					BackgroundColor3 = hex(color),
					BorderSizePixel = 0,
					ZIndex = z,
				}, bottom)
			)
		end
		return made
	end
	local far = row(FAR_CITY, "#211B40", 2, "Far")
	local near = row(NEAR_CITY, "#10152C", 4, "Near")
	-- Rooftop stubs and a few lit windows, on the outermost buildings only.
	local function stub(building: Frame, x: number, w: number, h: number, color: string)
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(x, 0),
			Size = UDim2.fromScale(w, h),
			BackgroundColor3 = hex(color),
			BorderSizePixel = 0,
			ZIndex = building.ZIndex,
		}, building)
	end
	local function window(building: Frame, x: number, y: number)
		local lit = new("Frame", {
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(0.055, 0),
			BackgroundColor3 = hex("#FC9857"),
			BackgroundTransparency = 0.32,
			BorderSizePixel = 0,
			ZIndex = building.ZIndex + 1,
		}, building)
		new("UIAspectRatioConstraint", { AspectRatio = 4 / 6, DominantAxis = Enum.DominantAxis.Width }, lit)
	end
	stub(far[1], 0.3, 0.12, 0.08, "#211B40")
	stub(far[12], 0.7, 0.16, 0.06, "#211B40")
	stub(far[2], 0.62, 0.08, 0.05, "#211B40")
	stub(near[1], 0.75, 0.1, 0.07, "#10152C")
	stub(near[12], 0.22, 0.14, 0.05, "#10152C")
	for _, spot in
		{
			{ far[1], 0.62, 0.22 },
			{ far[1], 0.78, 0.36 },
			{ far[2], 0.3, 0.3 },
			{ far[12], 0.3, 0.2 },
			{ far[12], 0.48, 0.42 },
		}
	do
		window(spot[1] :: Frame, spot[2] :: number, spot[3] :: number)
	end
	for _, spot in { { near[1], 0.42, 0.3 }, { near[12], 0.6, 0.26 }, { near[11], 0.36, 0.4 } } do
		window(spot[1] :: Frame, spot[2] :: number, spot[3] :: number)
	end

	-- Thin gold edges where the halves part.
	local function rule(half: Frame, atTop: boolean): Frame
		return new("Frame", {
			Name = "Rule",
			AnchorPoint = Vector2.new(0.5, if atTop then 0 else 1),
			Position = UDim2.fromScale(0.5, if atTop then 0 else 1),
			Size = UDim2.new(1, 0, 0, 3),
			BackgroundColor3 = hex("#FFEE92"),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 9,
		}, half)
	end
	parts.topRule = rule(top, false)
	parts.bottomRule = rule(bottom, true)
	parts.top = top
	parts.bottom = bottom

	-- One-pixel, all but see-through copies of the heroes: a picture that's hidden or fully
	-- see-through never reads in (CODEX_TALK Problem 2), and the heroes fade in from nothing.
	for i, hero in HEROES do
		warmCopies[i] = new("ImageLabel", {
			Name = "Warm",
			Size = UDim2.fromOffset(1, 1),
			BackgroundTransparency = 1,
			Image = hero.image,
			ImageTransparency = 0.99,
			ZIndex = 1,
		}, gui)
	end

	-- Catches every tap until the screen is gone, so none lands on the game underneath.
	new("TextButton", {
		Name = "InputShield",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Active = true,
		ZIndex = 20,
	}, gui)
	return gui
end

-- One line of the title: an ink silhouette, a coloured edge under it, and the face with its hard
-- light break halfway down.
local function titleLine(
	logo: Frame,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	edge: string,
	face: { { any } }
)
	stroke(words(logo, text, x, y + 7, w, h, INK, 1), INK, 7)
	stroke(words(logo, text, x, y + 5, w, h, edge, 2), INK, 3)
	local front = words(logo, text, x, y, w, h, "#FFFFFF", 3)
	stroke(front, INK, 4, true)
	gradient(front, face, 90)
end

local function buildTitle(stage: Frame)
	local logo = new("Frame", {
		Name = "Logo",
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(480, 251),
		Size = UDim2.fromOffset(740, 174),
		BackgroundTransparency = 1,
		Rotation = -4,
		ZIndex = 13,
	}, stage)
	parts.logo = logo
	parts.logoScale = new("UIScale", { Scale = 0.94 }, logo)

	titleLine(logo, "MARVEL", 370, 45, 444, 88, "#DF3043", {
		{ 0, "#FFFFFF" },
		{ 0.18, "#FFF7BB" },
		{ 0.49, "#FFDB43" },
		{ 0.5, "#FFAC0C" },
		{ 0.86, "#FF701C" },
		{ 1, "#FF571A" },
	})
	titleLine(logo, "PIXEL HEROES", 370, 121, 708, 76, "#3158C5", {
		{ 0, "#FFFFFF" },
		{ 0.18, "#FFFFFF" },
		{ 0.49, "#D9F5FF" },
		{ 0.5, "#85D6FF" },
		{ 0.86, "#4B9DFF" },
		{ 1, "#387BE9" },
	})

	-- The blue underline behind the bottom word, in three pieces with small gaps.
	for _, piece in { { 139, 198 }, { 369, 244 }, { 601, 198 } } do
		local bar = block(logo, "Underline", piece[1], 165, piece[2], 7, "#3158C5", 0)
		stroke(bar, INK, 3)
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = hex("#5994FF"),
			BorderSizePixel = 0,
			ZIndex = 0,
		}, bar)
	end
	-- Red speed marks either side of MARVEL, a shorter one under each.
	for _, mark in { { 115, 54, 40, 9 }, { 625, 54, 40, 9 }, { 124, 69, 22, 6 }, { 616, 69, 22, 6 } } do
		stroke(block(logo, "Speed", mark[1], mark[2], mark[3], mark[4], "#E02E40", 0), INK, 3)
	end
end

local function buildMeter(stage: Frame)
	-- In the meter's own units: the stage's x - 220 and y - 433.
	local meter = new("Frame", {
		Name = "Meter",
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(480, 448),
		Size = UDim2.fromOffset(520, 30),
		BackgroundTransparency = 1,
		ZIndex = 14,
	}, stage)
	block(meter, "Shadow", 260, 19, 512, 26, INK, 1)
	stroke(block(meter, "Casing", 260, 15, 508, 24, "#FAC634", 2), "#0A0D16", 3)
	block(meter, "Lip", 260, 5, 500, 3, "#FFEE92", 3)
	block(meter, "Bevel", 260, 25, 500, 3, "#B67212", 3)
	local track = block(meter, "Track", 260, 15, 496, 14, "#080C18", 4)
	track.ClipsDescendants = true
	for _, x in { 3, 517 } do
		stroke(block(meter, "Rivet", x, 15, 6, 6, "#FFEE92", 5), "#0A0D16", 2)
	end

	local chargeColors = { { 0, "#FFF4AF" }, { 0.5, "#FAC634" }, { 1, "#F08016" } }
	local charge = new("Frame", {
		Name = "Charge",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 1,
	}, track)
	gradient(charge, chargeColors, 90)
	new("Frame", {
		Name = "Highlight",
		Size = UDim2.fromScale(1, 0.25),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.48,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, charge)
	local gleam = new("Frame", {
		Name = "Gleam",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(-0.1, 0.5),
		Size = UDim2.new(0, 8, 1, 0),
		BackgroundColor3 = hex("#FFFCE1"),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, charge)
	new("Frame", {
		Name = "Tip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0, 4, 1, 0),
		BackgroundColor3 = hex("#FFFCE1"),
		BorderSizePixel = 0,
		ZIndex = 4,
	}, charge)
	for i = 1, 9 do
		local notch = block(track, "Division", 49.6 * i, 7, 2, 14, "#0A0D16", 5)
		notch.BackgroundTransparency = 0.35
	end
	-- While the game is still being built there's nothing honest to count: a charge travels
	-- along the empty track instead.
	local strip = new("Frame", {
		Name = "Building",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -74, 0.5, 0),
		Size = UDim2.fromOffset(74, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 1,
	}, track)
	gradient(strip, chargeColors, 90)

	parts.meter = meter
	parts.charge = charge
	parts.gleam = gleam
	parts.strip = strip
end

local function buildCover(): ScreenGui
	local gui = new("ScreenGui", {
		Name = "LoadingCover",
		DisplayOrder = 101,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local safeRoot = new("Frame", { Name = "SafeRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	local stage = new("Frame", {
		Name = "Stage",
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(STAGE.X, STAGE.Y),
		BackgroundTransparency = 1,
	}, safeRoot)
	local stageScale = new("UIScale", {}, stage)
	local function fit()
		local size = safeRoot.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			local scale = math.min(size.X / STAGE.X, size.Y / STAGE.Y)
			stageScale.Scale = scale
			-- The sky's gold edges, in step with the stage's 3 units.
			local thickness = math.max(2, math.floor(3 * scale + 0.5))
			parts.topRule.Size = UDim2.new(1, 0, 0, thickness)
			parts.bottomRule.Size = UDim2.new(1, 0, 0, thickness)
		end
	end
	safeRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	parts.fit = fit
	parts.stage = stage

	-- The portal: the summon galaxy, and a ring that bursts once.
	local galaxyHolder = new("Frame", {
		Name = "Galaxy",
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(480, 167),
		Size = UDim2.fromOffset(648, 504),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, stage)
	parts.galaxyScale = new("UIScale", { Scale = 0.78 }, galaxyHolder)
	parts.galaxy = new("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = GALAXY,
		ImageTransparency = 0.75,
		Rotation = -12,
		ScaleType = Enum.ScaleType.Fit,
		ResampleMode = Enum.ResamplerMode.Pixelated,
		ZIndex = 5,
	}, galaxyHolder)
	local ringHolder = new("Frame", {
		Name = "Ring",
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(480, 156),
		Size = UDim2.fromOffset(358, 358),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, stage)
	parts.ringScale = new("UIScale", { Scale = 0.62 }, ringHolder)
	parts.ring = new("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = RING,
		ImageColor3 = hex("#B980FF"),
		ImageTransparency = 0.42,
		ResampleMode = Enum.ResamplerMode.Pixelated,
		ZIndex = 6,
	}, ringHolder)

	for i, spot in GLINTS do
		glints[i] = new("ImageLabel", {
			Name = "Glint",
			AnchorPoint = CENTER,
			Position = UDim2.fromOffset(spot[1], spot[2]),
			Size = UDim2.fromOffset(spot[3], spot[3]),
			BackgroundTransparency = 1,
			Image = SPARK,
			ImageColor3 = hex(if i % 2 == 1 then "#FFEE92" else "#9EF6FF"),
			-- Not fully see-through, so the picture reads in before it lights.
			ImageTransparency = 0.99,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			ZIndex = 7,
		}, stage)
	end

	for i, hero in HEROES do
		local label = new("ImageLabel", {
			Name = "Hero",
			AnchorPoint = CENTER,
			Position = UDim2.fromOffset(hero.x, hero.y + (if hero.inner then 36 else 28)),
			Size = UDim2.fromOffset(hero.w, hero.h),
			BackgroundTransparency = 1,
			Image = hero.image,
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			ZIndex = hero.z,
		}, stage)
		heroLabels[i] = label
		heroScales[i] = new("UIScale", { Scale = if hero.inner then 0.92 else 0.94 }, label)
	end

	-- Dark wash over the heroes' legs, under the title and the meter.
	local wash = block(stage, "Wash", 480, 399, 2400, 166, "#0A0D16", 12)
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.24),
			NumberSequenceKeypoint.new(1, 0.08),
		}),
	}, wash)
	-- Its darkest tone carries on to the bottom of the screen, whatever its shape, as the ground.
	new("Frame", {
		Name = "Ground",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(480, 481),
		Size = UDim2.fromOffset(2400, 1200),
		BackgroundColor3 = hex("#0A0D16"),
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, stage)

	buildTitle(stage)
	buildMeter(stage)

	local status = words(stage, "POWERING UP...", 480, 485, 680, 30, "#E4EEFF", 15)
	stroke(status, "#0A0D16", 2)
	parts.status = status
	statusText = status.Text
	return gui
end

-- The heroes rise out of the portal and the title makes room and lands across them, starting
-- `delay` seconds from now on the clock.
local function heroesEnter(delay: number)
	heroesIn = true
	entranceEnds = clock + delay + ENTRANCE
	local quart = Enum.EasingStyle.Quart
	animate(parts.logo, delay, 0.22, Enum.EasingStyle.Cubic, IN_OUT, { Position = UDim2.fromOffset(480, 310) })
	for i, hero in HEROES do
		local start = delay + (if hero.inner then 0.11 else 0.04)
		local length = if hero.inner then 0.23 else 0.2
		animate(heroLabels[i], start, length, quart, OUT, { Position = UDim2.fromOffset(hero.x, hero.y) })
		animate(heroScales[i], start, length, quart, OUT, { Scale = 1 })
		if hero.inner then
			animate(heroLabels[i], start, 0.12, Enum.EasingStyle.Quad, OUT, { ImageTransparency = 0 })
		else
			animate(heroLabels[i], start, length, quart, OUT, { ImageTransparency = 0 })
		end
	end
	-- The title lands with a little weight once they're up.
	animate(parts.logoScale, delay + 0.26, 0.1, Enum.EasingStyle.Quad, OUT, { Scale = 1.035 })
	animate(parts.logoScale, delay + 0.36, 0.14, Enum.EasingStyle.Quad, IN_OUT, { Scale = 1 })
end

-- The six glints light in pairs from the outside in, then twinkle in two groups, out of step.
local function lightGlints()
	for pair = 0, 2 do
		for side = 1, 2 do
			local glint = glints[pair * 2 + side]
			animate(glint, pair * 0.08, 0.1, Enum.EasingStyle.Sine, OUT, { ImageTransparency = 0 })
			animate(glint, pair * 0.08 + 0.1, 0.14, Enum.EasingStyle.Sine, OUT, { ImageTransparency = 0.3 })
		end
	end
	cue(0.5, function()
		for i, glint in glints do
			local up = i % 2 == 1
			glint.ImageTransparency = if up then 0.25 else 0.74
			play(glint, loop(1.6), { ImageTransparency = if up then 0.74 else 0.25 })
		end
	end)
end

-- Once the portal has opened it breathes: the galaxy swells and sways, the ring pulses, and a cream
-- gleam crosses the gold bar every 2.4 s.
local function startResting()
	play(parts.galaxyScale, loop(2.8), { Scale = 1.035 })
	play(parts.galaxy, TweenInfo.new(1.4, Enum.EasingStyle.Sine, OUT), { Rotation = -4 })
	cue(1.4, function()
		play(parts.galaxy, loop(5.6), { Rotation = 4 })
	end)
	parts.ringScale.Scale = 1
	play(parts.ring, TweenInfo.new(0.4, Enum.EasingStyle.Sine, OUT), { ImageTransparency = 0.84 })
	cue(0.4, function()
		play(parts.ring, loop(2.8), { ImageTransparency = 0.71 })
	end)
	play(parts.gleam, TweenInfo.new(0.42, Enum.EasingStyle.Sine, IN_OUT, -1, false, 1.98), {
		Position = UDim2.fromScale(1.1, 0.5),
	})
end

local function opening()
	-- The title takes shape at once and the horizon glows up behind the city.
	animate(parts.logoScale, 0, 0.22, Enum.EasingStyle.Cubic, OUT, { Scale = 1 })
	animate(parts.horizon, 0, 0.22, Enum.EasingStyle.Sine, OUT, { BackgroundTransparency = 0 })
	-- Energy gathers in the portal and a ring bursts out of it.
	animate(parts.galaxyScale, 0.12, 0.3, Enum.EasingStyle.Quart, OUT, { Scale = 1 })
	animate(parts.galaxy, 0.12, 0.3, Enum.EasingStyle.Quart, OUT, { Rotation = 0, ImageTransparency = 0.13 })
	animate(parts.ringScale, 0.12, 0.3, Enum.EasingStyle.Quad, OUT, { Scale = 1.12 })
	animate(parts.ring, 0.12, 0.3, Enum.EasingStyle.Quad, OUT, { ImageTransparency = 1 })
	cue(0.45, startResting)
	cue(0.55, lightGlints)
	-- The bar and the status are there from the first frame and firm up over .16 s.
	for _, item in parts.meter:GetDescendants() do
		if item:IsA("Frame") and item.BackgroundTransparency < 1 then
			local final = item.BackgroundTransparency
			item.BackgroundTransparency = 1 - (1 - final) * 0.65
			animate(item, 0, 0.16, Enum.EasingStyle.Quad, OUT, { BackgroundTransparency = final })
		end
	end
	parts.status.TextTransparency = 0.35
	animate(parts.status, 0, 0.16, Enum.EasingStyle.Quad, OUT, { TextTransparency = 0 })
	-- Until the game knows its first screen, a charge travels along the empty track.
	play(parts.strip, TweenInfo.new(0.95, Enum.EasingStyle.Linear, IN_OUT, -1), {
		Position = UDim2.new(0, 496, 0.5, 0),
	})
end

local function release()
	if released then
		return
	end
	released = true
	local connection = frames
	if connection then
		connection:Disconnect()
		frames = nil
	end
	table.clear(tracks)
	table.clear(cues)
	for _, gui in { sky, cover } do
		if gui then
			gui:Destroy()
		end
	end
	sky = nil
	cover = nil
	LoadingScreen.stats.released = os.clock() - shownAt
end

local function exit(complete: boolean)
	exiting = true
	admitting = false
	heldFinish = nil
	local stats = LoadingScreen.stats
	local elapsed = os.clock() - shownAt
	stats.exit = elapsed
	for _, made in tweens do
		made:Cancel()
	end
	table.clear(tweens)
	table.clear(tracks)
	table.clear(cues)
	exitStartedAt = os.clock()
	exitClock = clock
	-- The bar ends on what loaded: full on a complete join, else its last reading (its own tween
	-- was just stopped with the rest).
	local final = if complete then 1 else shownProgress
	if metering then
		parts.charge.Size = UDim2.fromScale(shownProgress, 1)
	end

	local remaining = LIMIT - elapsed
	if remaining <= 0 then
		-- Already past the limit (a game that couldn't draw in time): the game shows at once.
		stats.exitKind = "cut"
		release()
		return
	end
	-- A join that's ready almost at once, or one without time for the full exit, just fades, in no
	-- more time than is left.
	if elapsed < 1 or remaining < 0.4 then
		local length = math.min(0.16, remaining)
		stats.exitKind = "fade"
		fadeAll(cover :: ScreenGui, 0, length, Enum.EasingStyle.Quad, OUT)
		fadeAll(sky :: ScreenGui, 0, length, Enum.EasingStyle.Quad, OUT)
		cue(length, release)
		return
	end

	-- The full exit: the bar fills, the cover's pieces fade, and the sky opens through the middle.
	stats.exitKind = "open"
	if metering then
		animate(parts.charge, 0, 0.09, Enum.EasingStyle.Quad, OUT, { Size = UDim2.fromScale(final, 1) })
	end
	animate(parts.logoScale, 0, 0.09, Enum.EasingStyle.Quad, OUT, { Scale = 1.025 })
	fadeAll(parts.stage, 0.06, 0.11, Enum.EasingStyle.Quad, IN)
	local logo = parts.logo
	animate(logo, 0.06, 0.11, Enum.EasingStyle.Quad, IN, { Position = logo.Position + UDim2.fromOffset(0, -5) })
	for _, label in heroLabels do
		animate(label, 0.06, 0.11, Enum.EasingStyle.Quad, IN, { Position = label.Position + UDim2.fromOffset(0, 6) })
	end
	for _, rule in { parts.topRule, parts.bottomRule } do
		animate(rule, 0.14, 0.04, Enum.EasingStyle.Linear, OUT, { BackgroundTransparency = 0 })
		animate(rule, 0.32, 0.08, Enum.EasingStyle.Linear, OUT, { BackgroundTransparency = 1 })
	end
	animate(parts.top, 0.17, 0.23, Enum.EasingStyle.Quart, OUT, { Position = UDim2.fromScale(0.5, -0.51) })
	animate(parts.bottom, 0.17, 0.23, Enum.EasingStyle.Quart, OUT, { Position = UDim2.fromScale(0.5, 1.51) })
	cue(0.4, release)
end

local function onFrame(dt: number)
	local stats = LoadingScreen.stats
	if dt > stats.longestFrame then
		stats.longestFrame = dt
	end
	local elapsed = os.clock() - shownAt
	if exiting then
		-- Whatever a stall did to the exit, the screen is gone by the limit.
		if elapsed >= LIMIT then
			release()
			return
		end
	elseif elapsed >= SAFETY then
		-- A client that never reported.
		exiting = true
		stats.exit = elapsed
		stats.exitKind = "safety"
		release()
		return
	else
		if elapsed >= LIMIT and not overBudget then
			-- The pictures have had their time; only the game itself isn't ready to show yet.
			overBudget = true
			admitting = false
			setStatus("STARTING GAME...", true)
		end
		local pending = pendingStatus
		if pending and os.clock() - statusSince >= STATUS_HOLD then
			applyStatus(pending)
		end
		if not heroesIn and admitting and heldFinish == nil and elapsed <= LAST_ENTRANCE then
			local ready = true
			for _, copy in warmCopies do
				if not copy.IsLoaded then
					ready = false
					break
				end
			end
			if ready then
				-- On time they come in on the opening's beat; later, the same moves start now.
				local delay = 0.22 - clock
				entranceLate = delay < 0
				heroesEnter(math.max(0, delay))
			end
		end
		local held = heldFinish
		if held ~= nil and (clock >= entranceEnds or elapsed >= EXIT_BY) then
			exit(held)
		end
	end
	advance(dt)
end

-- Shows the screen. Called once, by LoadingBoot, as the client starts.
function LoadingScreen.show()
	if shown then
		return
	end
	shown = true
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	sky = buildSky()
	cover = buildCover()
	local skyGui = sky :: ScreenGui
	local coverGui = cover :: ScreenGui
	skyGui.Parent = playerGui
	coverGui.Parent = playerGui
	parts.fit()
	shownAt = os.clock()
	statusSince = shownAt
	opening()
	frames = RunService.RenderStepped:Connect(onFrame)
end

-- The screen's own ScreenGuis (the first screen's pictures are counted without them).
function LoadingScreen.guis(): { Instance }
	local list: { Instance } = {}
	if sky then
		table.insert(list, sky)
	end
	if cover then
		table.insert(list, cover)
	end
	return list
end

-- When the client must stop waiting for pictures, on os.clock(): so the exit ends by the limit.
function LoadingScreen.exitBy(): number
	return shownAt + EXIT_BY
end

-- The first screen is up: the bar starts counting its pictures for real.
function LoadingScreen.firstScreen(fresh: boolean)
	if not shown or exiting then
		return
	end
	LoadingScreen.stats.firstScreen = os.clock() - shownAt
	if not overBudget then
		setStatus(if fresh then "ASSEMBLING HEROES..." else "OPENING THE PORTAL...")
	end
	metering = true
	parts.strip.Visible = false
	parts.charge.Visible = true
end

-- How far the first screen's pictures have got, 0 to 1. The bar never goes backwards.
function LoadingScreen.setProgress(progress: number)
	if not metering or exiting then
		return
	end
	progress = math.clamp(progress, 0, 1)
	if progress <= shownProgress then
		return
	end
	shownProgress = progress
	local previous = fill
	if previous then
		previous:Cancel()
	end
	fill = play(parts.charge, TweenInfo.new(0.14, Enum.EasingStyle.Quad, OUT), {
		Size = UDim2.fromScale(progress, 1),
	})
end

-- Lifts the screen. `complete` when every picture it waited for is in (the bar fills first).
-- Heroes still landing on the opening's beat may settle first, on an ordinary join and while the
-- exit can still end in time. A join ready inside a second, or a late entrance, never holds a game
-- that's ready.
function LoadingScreen.finish(complete: boolean)
	if not shown or exiting or heldFinish ~= nil then
		return
	end
	local elapsed = os.clock() - shownAt
	if heroesIn and not entranceLate and clock < entranceEnds and elapsed >= 1 and elapsed < EXIT_BY then
		heldFinish = complete
		return
	end
	exit(complete)
end

return LoadingScreen
