--!strict
-- The callout on the TEAM-UP tab (owner, 2026-12-22): now and then, tapping a hero who has a team-up
-- in HEROES pops a comic bubble beside the tab that says so, so players find out team-ups exist.
--
-- The bubble springs out of the tab, the hero and its partner run in from both sides and bump, the
-- words land, and it nudges the tab a few times before it shrinks back into it. Rings go out from the
-- tab meanwhile. A tap on it opens the TEAM-UP screen.
--
-- It stays occasional: once for each hero a session, never twice within QUIET seconds, and not while
-- the TEAM-UP tab is already open.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type TeamUp = TeamUpDefinitions.TeamUp

local COLORS = SuperheroTheme.COLORS

local TeamUpCallout = {}

-- At least this long between two callouts, and how long one stays.
local QUIET = 20
local STAY = 4.5
-- The longest it waits for the two heroes' pictures before it comes out.
local PICTURE_WAIT = 1.5
-- The bubble, in shares of the window: its width where the screen is no wider than 16:9 and its
-- widest where there's room beside the window, its height over its width, and the gap to the tab.
local LEAST_WIDTH = 0.075
local MOST_WIDTH = 0.15
local SHAPE = 0.92
local TAIL = 0.014
local EDGE = 0.004
-- The bump.
local RUN_TIME = 0.24
local RINGS = 3
local RING_EVERY = 0.55
local NUDGES = 4
local NUDGE_TIME = 0.32

export type TeamUpCallout = {
	-- The window it hangs beside, and the TEAM-UP tab it points at.
	window: GuiObject,
	tab: GuiObject,
	root: Frame,
	bubble: TextButton,
	scale: UIScale,
	words: TextLabel,
	wordsScale: UIScale,
	heroes: { MenuKit.HeroBadge },
	-- One-pixel copies of the two pictures, on screen while the bubble is hidden, so they're loaded
	-- when it comes out.
	warm: { ImageLabel },
	spark: ImageLabel,
	heroId: string?,
	teamUp: TeamUp?,
	-- The heroes it has been shown for this session, and when it last was.
	said: { [string]: boolean },
	lastAt: number,
	-- Bumped by each show and hide, so an older one's steps stop.
	version: number,
}

local function run(callout: TeamUpCallout, version: number, partner: string)
	local function live(): boolean
		return callout.version == version
	end
	local heroId = callout.heroId :: string
	for index, badge in callout.heroes do
		MenuKit.showHeroBadge(badge, if index == 1 then heroId else partner, false, COLORS.CyanLight)
		badge.root.Position = UDim2.fromScale(if index == 1 then -0.2 else 1.2, 0.27)
		badge.root.Rotation = 0
	end
	callout.spark.ImageTransparency = 1
	callout.words.Visible = false

	-- The pictures first: heroes that run in black spoil the bump.
	local deadline = os.clock() + PICTURE_WAIT
	local images: { string } = {}
	for index, badge in callout.heroes do
		callout.warm[index].Image = badge.icon.Image
		table.insert(images, badge.icon.Image)
	end
	AssetLoader.rush(images)
	for _, copy in callout.warm do
		if copy.Image ~= "" then
			AssetLoader.shown(copy, math.max(0, deadline - os.clock()))
		end
	end
	if not live() then
		return
	end

	callout.root.Visible = true
	callout.bubble.Position = UDim2.fromScale(0, 0.5)
	callout.scale.Scale = 0
	SoundPlayer.play("reveal_star_pop")
	TweenService:Create(callout.scale, TweenInfo.new(0.24, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	-- Rings go out from the tab.
	task.spawn(function()
		for _ = 1, RINGS do
			if not live() then
				return
			end
			local ring = Instance.new("Frame")
			ring.Name = "TeamUpRing"
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.BackgroundTransparency = 1
			ring.Position = UDim2.fromScale(0.5, 0.5)
			ring.Size = UDim2.fromScale(1, 1)
			ring.ZIndex = 20
			ring.Parent = callout.tab
			local stroke = SuperheroTheme.stroke(ring, COLORS.CyanLight, 3)
			local out = TweenInfo.new(RING_EVERY, Enum.EasingStyle.Quad)
			TweenService:Create(ring, out, { Size = UDim2.fromScale(1.22, 1.9) }):Play()
			TweenService:Create(stroke, out, { Transparency = 1, Thickness = 1 }):Play()
			task.delay(RING_EVERY, ring.Destroy, ring)
			task.wait(RING_EVERY)
		end
	end)

	task.wait(0.16)
	if not live() then
		return
	end
	-- The two run in and bump.
	for index, badge in callout.heroes do
		TweenService:Create(badge.root, TweenInfo.new(RUN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(if index == 1 then 0.31 else 0.69, 0.27),
			Rotation = if index == 1 then 10 else -10,
		}):Play()
	end
	task.wait(RUN_TIME)
	if not live() then
		return
	end
	SoundPlayer.play("prog_equip")
	callout.spark.ImageTransparency = 0
	callout.spark.Size = UDim2.fromScale(0.2, 0.2)
	TweenService:Create(callout.spark, TweenInfo.new(0.32, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(0.72, 0.72),
		ImageTransparency = 1,
	}):Play()
	for index, badge in callout.heroes do
		TweenService:Create(badge.root, TweenInfo.new(0.26, Enum.EasingStyle.Back), {
			Position = UDim2.fromScale(if index == 1 then 0.28 else 0.72, 0.27),
			Rotation = 0,
		}):Play()
	end
	callout.words.Visible = true
	callout.wordsScale.Scale = 1.5
	TweenService:Create(callout.wordsScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	-- It nudges the tab.
	task.wait(0.35)
	if not live() then
		return
	end
	TweenService:Create(
		callout.bubble,
		TweenInfo.new(NUDGE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, NUDGES - 1, true),
		{ Position = UDim2.fromScale(0.07, 0.5) }
	):Play()

	task.wait(STAY - 1)
	if live() then
		TeamUpCallout.hide(callout)
	end
end

-- Builds the callout (hidden) beside `window`, pointing at `tab`. `onPick`: it was tapped.
function TeamUpCallout.create(window: GuiObject, tab: GuiObject, onPick: (teamUp: TeamUp) -> ()): TeamUpCallout
	local root = Instance.new("Frame")
	root.Name = "TeamUpCallout"
	root.AnchorPoint = Vector2.new(0, 0.5)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.ZIndex = 30
	root.Parent = window

	local bubble = Instance.new("TextButton")
	bubble.Name = "Bubble"
	bubble.Text = ""
	bubble.AutoButtonColor = false
	bubble.AnchorPoint = Vector2.new(0, 0.5)
	bubble.BackgroundTransparency = 1
	bubble.Position = UDim2.fromScale(0, 0.5)
	bubble.Size = UDim2.fromScale(1, 1)
	bubble.ZIndex = 1
	bubble.Parent = root
	local scale = Instance.new("UIScale")
	scale.Parent = bubble

	-- The tail: a square on its corner, half under the bubble's left edge.
	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.BackgroundColor3 = COLORS.Cyan
	tail.BorderSizePixel = 0
	tail.Position = UDim2.fromScale(0.02, 0.5)
	tail.Rotation = 45
	tail.Size = UDim2.fromScale(0.16, 0.16)
	tail.SizeConstraint = Enum.SizeConstraint.RelativeXX
	tail.ZIndex = 1
	tail.Parent = bubble
	SuperheroTheme.stroke(tail, COLORS.Ink, 2)

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundColor3 = COLORS.White
	body.BorderSizePixel = 0
	body.ClipsDescendants = true
	body.Size = UDim2.fromScale(1, 1)
	body.ZIndex = 2
	body.Parent = bubble
	SuperheroTheme.corner(body, 4)
	SuperheroTheme.gradient(body, COLORS.Cyan, COLORS.CyanDeep, 90)
	SuperheroTheme.stroke(body, COLORS.Ink, 2)

	local heroes: { MenuKit.HeroBadge } = {}
	for index = 1, 2 do
		local badge = MenuKit.heroBadge(body, UDim2.fromScale(0.5, 0.27), UDim2.fromScale(0.38, 0.38), 4)
		badge.root.Name = `Hero{index}`
		badge.root.AnchorPoint = Vector2.new(0.5, 0.5)
		table.insert(heroes, badge)
	end
	local warm: { ImageLabel } = {}
	for index = 1, 2 do
		local copy = Instance.new("ImageLabel")
		copy.Name = `TeamUpWarm{index}`
		copy.BackgroundTransparency = 1
		copy.ImageTransparency = 0.99
		copy.Position = UDim2.new(0.5, index * 2, 0.5, 0)
		copy.Size = UDim2.fromOffset(1, 1)
		copy.ZIndex = 0
		copy.Parent = window
		table.insert(warm, copy)
	end
	local spark =
		SuperheroTheme.icon("Bump", UiIcons.Spark, UDim2.fromScale(0.5, 0.27), UDim2.fromScale(0.2, 0.2), body, true)
	spark.AnchorPoint = Vector2.new(0.5, 0.5)
	spark.ImageTransparency = 1
	spark.ZIndex = 6

	local words = SuperheroTheme.text(
		"Words",
		"THIS HERO\nHAS A\nTEAM-UP!",
		COLORS.White,
		UDim2.fromScale(0.5, 0.75),
		UDim2.fromScale(0.92, 0.42),
		body,
		{ strokeThickness = 1.6, zIndex = 5 }
	)
	words.AnchorPoint = Vector2.new(0.5, 0.5)
	local wordsScale = Instance.new("UIScale")
	wordsScale.Parent = words

	local callout: TeamUpCallout = {
		window = window,
		tab = tab,
		root = root,
		bubble = bubble,
		scale = scale,
		words = words,
		wordsScale = wordsScale,
		heroes = heroes,
		warm = warm,
		spark = spark,
		heroId = nil,
		teamUp = nil,
		said = {},
		lastAt = -QUIET,
		version = 0,
	}
	bubble.Activated:Connect(function()
		local teamUp = callout.teamUp
		if teamUp then
			TeamUpCallout.hide(callout)
			onPick(teamUp)
		end
	end)
	return callout
end

-- `heroId` was tapped: says it has a team-up, if it's time to.
function TeamUpCallout.offer(callout: TeamUpCallout, heroId: string)
	local teamUp = TeamUps.of(heroId)
	local partner = TeamUps.partner(heroId)
	if teamUp == nil or partner == nil or callout.said[heroId] or os.clock() - callout.lastAt < QUIET then
		return
	end
	local window, tab = callout.window, callout.tab
	local size = window.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	callout.said[heroId] = true
	callout.lastAt = os.clock()
	callout.heroId = heroId
	callout.teamUp = teamUp
	callout.version += 1

	-- Beside the tab, as wide as the room to the screen's edge lets it be.
	local right = (tab.AbsolutePosition.X + tab.AbsoluteSize.X - window.AbsolutePosition.X) / size.X
	local middle = (tab.AbsolutePosition.Y + tab.AbsoluteSize.Y / 2 - window.AbsolutePosition.Y) / size.Y
	local gui = window:FindFirstAncestorOfClass("ScreenGui")
	local edge = if gui then gui.AbsolutePosition.X + gui.AbsoluteSize.X else window.AbsolutePosition.X + size.X
	local room = (edge - window.AbsolutePosition.X) / size.X - right - TAIL - EDGE
	-- The nudge moves it a little further right, so that room is kept too.
	local width = math.clamp(room / 1.07, LEAST_WIDTH, MOST_WIDTH)
	callout.root.Position = UDim2.fromScale(right + TAIL, middle)
	callout.root.Size = UDim2.fromScale(width, width * SHAPE * size.X / size.Y)
	task.spawn(run, callout, callout.version, partner)
end

-- Takes it away: it shrinks back into the tab.
function TeamUpCallout.hide(callout: TeamUpCallout)
	if callout.heroId == nil then
		return
	end
	callout.heroId = nil
	callout.teamUp = nil
	callout.version += 1
	local version = callout.version
	TweenService
		:Create(callout.scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
		:Play()
	task.delay(0.16, function()
		if callout.version == version then
			callout.root.Visible = false
		end
	end)
end

return TeamUpCallout
