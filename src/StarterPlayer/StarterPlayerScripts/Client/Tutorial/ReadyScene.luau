--!strict
-- YOU'RE READY TO EXPLORE!, once the first goal is won: where to go next, STORY first. Infinite goes
-- on behind it.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Features = ReplicatedStorage.Features
local Icons = require(Features.UI.UiIcons)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Sheets = require(Features.Sprites.SpriteSheets)
local SummonConfig = require(Features.Summon.SummonConfig)
local Client = script.Parent.Parent
local Sound = require(Client.Audio.SoundPlayer)
local Theme = require(Client.UI.SuperheroTheme)
local Art = require(script.Parent.StageArt)

local C = Theme.COLORS
local put, plain, picture, words = Art.put, Art.plain, Art.picture, Art.words
local ramp, out = Art.ramp, Art.out
local center = Vector2.new(0.5, 0.5)
-- The title's height on the stage: low enough that its left end clears Roblox's own buttons on phones
-- with a notch.
local TITLE_Y = -152

export type Choice = "Story" | "Recruit" | "Infinite"

local ReadyScene = {}

-- `choose` runs once, with what was tapped.
function ReadyScene.play(gui: ScreenGui, view: PlayerDataTypes.PlayerView, choose: (Choice) -> ())
	local stage = Art.stage(gui, "ReadyScene", 40)
	local root, screen = stage.root, stage.screen
	screen.BackgroundTransparency = 1
	local strip = Art.band(screen, "Band", C.Gold, 2)
	local title, titleZoom = words(screen, "Title", "YOU'RE READY TO EXPLORE!", C.White, 5, 5)
	Theme.gradient(title, C.White, C.GoldLight)
	title.Rotation = -3
	put(title, 0, TITLE_Y, 760, 60)
	local ask = words(screen, "Ask", "WHERE TO NEXT?", C.White, 3, 5)
	put(ask, 0, -90, 420, 26)

	local chosen = false
	local cards = {}
	local function card(
		id: Choice,
		image: string,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		name: string,
		line: string
	): (TextButton, number)
		local button = Instance.new("TextButton")
		button.Name = id
		button.Text = ""
		button.AutoButtonColor = false
		button.BorderSizePixel = 0
		button.BackgroundColor3 = C.NavyBottom
		button.AnchorPoint = center
		button.ZIndex = 4
		button.Parent = screen
		put(button, x, y, w, h)
		local edge = Theme.stroke(button, color, 4)
		local art = picture(button, "Art", image, 5)
		art.Visible = true
		art.ScaleType = Enum.ScaleType.Crop
		art.ResampleMode = Enum.ResamplerMode.Pixelated
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(1, 1)
		-- Dark at the bottom, where the words are.
		local foot = plain(button, "Foot", C.Ink, 6)
		foot.Position = UDim2.fromScale(0.5, 0.5)
		foot.Size = UDim2.fromScale(1, 1)
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.8),
			NumberSequenceKeypoint.new(0.75, 0.1),
			NumberSequenceKeypoint.new(1, 0),
		})
		fade.Parent = foot
		local zoom = Instance.new("UIScale")
		zoom.Parent = button
		table.insert(cards, { zoom = zoom, edge = edge, at = 0.25 + #cards * 0.1 })
		button.Activated:Connect(function()
			if not chosen then
				chosen = true
				Sound.play("ui_click")
				choose(id)
			end
		end)
		local head = words(button, "Name", name, C.White, 3, 8)
		local sub = words(button, "Line", line, color:Lerp(C.White, 0.4), 2, 8)
		local big = id == "Story"
		put(head, 0, if big then 28 else h / 2 - 42, w - 24, if big then 42 else 27)
		put(sub, 0, if big then 62 else h / 2 - 17, w - 24, if big then 21 else 16)
		return button, w
	end

	local story, storyW = card(
		"Story",
		Icons.Banners.Story,
		-142,
		80,
		500,
		296,
		C.GoldLight,
		"STORY MODE",
		"BEAT VILLAINS AND WIN NEW GEAR"
	)
	local tag = plain(story, "Tag", C.Crimson, 8)
	put(tag, -storyW / 2 + 92, -124, 168, 30)
	Theme.stroke(tag, C.Ink, 3)
	local tagText = words(tag, "Text", "RECOMMENDED", C.White, 2, 9)
	tagText.Position = UDim2.fromScale(0.5, 0.5)
	tagText.Size = UDim2.fromScale(0.9, 0.66)
	local play = Theme.arcadeButton({
		name = "Play",
		text = "PLAY STORY",
		position = UDim2.new(0.5, 0, 0.5, 110),
		size = UDim2.fromOffset(300, 56),
		anchor = center,
		palette = Theme.BUTTONS.Green,
		parent = story,
		zIndex = 9,
	})
	local playZoom = Instance.new("UIScale")
	playZoom.Parent = play.root
	play.root.Activated:Connect(function()
		if not chosen then
			chosen = true
			Sound.play("ui_click")
			choose("Story")
		end
	end)

	local pulls = view.gems // SummonConfig.COST_ONE
	card(
		"Recruit",
		Icons.SummonBannerBg,
		260,
		2,
		264,
		140,
		C.PurpleLight,
		"RECRUIT",
		`YOUR GEMS CALL {pulls} HERO{if pulls == 1 then "" else "ES"}`
	)
	card(
		"Infinite",
		Sheets.backgrounds.Infinite.image,
		260,
		158,
		264,
		140,
		C.CyanLight,
		"KEEP FIGHTING",
		"HOW MANY WAVES CAN YOU BEAT?"
	)

	Sound.play("prog_banner_slam")
	local start = os.clock()
	task.spawn(function()
		while gui.Parent and root.Parent do
			local t = os.clock() - start
			local w = stage.fit()
			root.BackgroundTransparency = 1 - 0.72 * ramp(t, 0, 0.25)
			put(strip, 0, TITLE_Y, w + 160, 86 * out(ramp(t, 0, 0.16)))
			titleZoom.Scale = 1 + 0.9 * (1 - out(ramp(t, 0.08, 0.16)))
			for index, each in cards do
				local p = ramp(t, each.at, 0.2)
				each.zoom.Scale = math.max(0.01, out(p) + 0.08 * math.sin(p * math.pi))
				if index == 1 then
					each.edge.Thickness = 5 + 2 * math.sin(t * 5)
				end
			end
			playZoom.Scale = 1 + 0.035 * math.sin(t * 5)
			RunService.PreRender:Wait()
		end
	end)
end

return ReadyScene
