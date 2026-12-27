--!strict
-- "SECRET CODE!": a window shown once, on a player's next visit after the Emperor film, that tells them about
-- the community server and the code only it reveals (docs/COMMUNITY.md). The server says who still gets it and
-- what the code pays (RewardsView), and remembers it was shown.
--
-- Mind the words: Roblox lets a game say "join us in our community server, links on our game's page", but not
-- show an invite or a handle. So no other platform is named or linked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView

local C = Theme.COLORS
local at = UDim2.fromScale

-- Seconds the screen has to be clear first: the loading screen, the film and the offline gems come before it.
local CLEAR_FOR = 1.2
-- Over the menus' own windows, as the offline gems are.
local Z_INDEX = 80
local STEPS = {
	"OPEN OUR GAME'S PAGE ON ROBLOX",
	"JOIN FROM THE SOCIAL LINKS",
	"ENTER THE CODE IN MORE > CODES",
}

local CommunityInvite = {}

-- Whether this visit shows it, from the first view of the visit: later ones count the film just played, and the
-- window is for the visit after. `preview` shows it whoever they are (PlayerDataConfig.STUDIO_PREVIEW_COMMUNITY).
function CommunityInvite.wanted(view: PlayerView, teleport: any, preview: boolean): boolean
	local rewards = view.rewards
	if rewards == nil or rewards.communityGems == nil then
		return false
	elseif preview then
		return true
	end
	return rewards.communityInvite
		and not view.freeRecruits
		and not view.tutorial
		and view.firstMission == nil
		-- Nobody is there to read it after an idle rejoin.
		and not (typeof(teleport) == "table" and teleport.idleRejoin ~= nil)
end

local function middle(image: ImageLabel, zIndex: number): ImageLabel
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.ZIndex = zIndex
	return image
end

-- The left card: the bubble with the secret on its sunburst. Returns the bubble and the card's looping tweens.
local function buildCard(body: Frame): (ImageLabel, { Tween })
	local loops: { Tween } = {}
	local card = Kit.frame("Secret", C.White, at(0.005, 0.035), at(0.36, 0.72), body)
	card.ZIndex = 6
	card.ClipsDescendants = true
	Theme.gradient(card, C.PurpleDeep, C.Inset, 90)
	Theme.stroke(card, C.PurpleLight, 2)

	local stage = Kit.frame("Stage", C.White, at(0.5, 0.5), at(0.8, 0.8), card)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.SizeConstraint = Enum.SizeConstraint.RelativeXX
	stage.BackgroundTransparency = 1
	stage.ZIndex = 7

	local rays = middle(Theme.icon("Rays", Icons.Pets.Sunburst, at(0.5, 0.5), at(1.7, 1.7), stage), 1)
	rays.ImageColor3 = C.PurpleLight
	rays.ImageTransparency = 0.6
	local turn = TweenInfo.new(26, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
	table.insert(loops, TweenService:Create(rays, turn, { Rotation = 360 }))

	local bubble = middle(Theme.icon("Bubble", Icons.Community, at(0.5, 0.53), at(1, 1), stage), 4)
	local float = TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	table.insert(loops, TweenService:Create(bubble, float, { Position = at(0.5, 0.47) }))

	for index, spot in
		{ Vector2.new(0.02, 0.1), Vector2.new(0.94, 0.12), Vector2.new(1.0, 0.45), Vector2.new(0.1, 0.92) }
	do
		local width = if index % 2 == 0 then 0.15 else 0.1
		local spark = middle(Theme.icon("Spark", Icons.Spark, at(spot.X, spot.Y), at(width, width), stage), 5)
		local blink = TweenInfo.new(0.6 + index * 0.13, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		table.insert(loops, TweenService:Create(spark, blink, { ImageTransparency = 0.85 }))
	end
	return bubble, loops
end

-- Opens the window. `onCodes` opens MORE > CODES.
local function show(layer: Frame, gems: number, onCodes: () -> ())
	local modal =
		Theme.modal({ name = "CommunityInvite", title = "SECRET CODE!", parent = layer, size = at(0.78, 0.76) })
	modal.shade.ZIndex = Z_INDEX
	Theme.cardBevel(modal.panel.root, Icons.Slices.Raid.Gold, 8, 0.7)
	local body = modal.content
	local bubble, loops = buildCard(body)

	local left = { align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	Theme.text("Lead", "JOIN US IN OUR COMMUNITY SERVER!", C.GoldLight, at(0.39, 0.03), at(0.605, 0.085), body, left)
	Theme.text(
		"Why",
		"IT HAS A UNIQUE CODE THAT'S ONLY REVEALED THERE",
		C.OffWhite,
		at(0.39, 0.125),
		at(0.605, 0.06),
		body,
		left
	)

	-- The code, still hidden, and what it pays.
	local plate = Kit.frame("Code", C.White, at(0.39, 0.215), at(0.605, 0.21), body)
	plate.ZIndex = 6
	Theme.gradient(plate, C.Inset:Lerp(C.Purple, 0.35), C.Track, 90)
	Theme.stroke(plate, C.PurpleLight, 2)
	Theme.text("Hidden", "? ? ? ? ?", C.PurpleLight, at(0.03, 0.18), at(0.4, 0.64), plate, {
		strokeThickness = 2.4,
		zIndex = 7,
	})
	local split = Kit.frame("Split", C.PurpleLight, at(0.455, 0.16), at(0.004, 0.68), plate)
	split.BackgroundTransparency = 0.5
	split.ZIndex = 7
	local gem = middle(Theme.icon("Gem", Icons.Gem, at(0.545, 0.5), at(0.66, 0.66), plate), 7)
	gem.SizeConstraint = Enum.SizeConstraint.RelativeYY
	Theme.text("Gems", `+{Theme.withCommas(gems)}`, C.GoldLight, at(0.62, 0.18), at(0.35, 0.64), plate, {
		strokeThickness = 2.4,
		zIndex = 7,
	})

	for index, text in STEPS do
		local y = 0.465 + (index - 1) * 0.1
		local number = Kit.frame("Step" .. index, C.White, at(0.39, y), at(0.05, 0.082), body)
		number.ZIndex = 6
		Theme.corner(number, 4)
		Theme.gradient(number, C.Purple, C.PurpleDeep, 90)
		Theme.stroke(number, C.PurpleLight, 1.5)
		Theme.text("Number", tostring(index), C.White, at(0.1, 0.14), at(0.8, 0.72), number, {
			strokeThickness = 1.6,
			zIndex = 7,
		})
		Theme.text("Text", text, C.OffWhite, at(0.455, y + 0.011), at(0.54, 0.06), body, left)
	end

	local open = true
	local function close()
		if not open then
			return
		end
		open = false
		for _, loop in loops do
			loop:Cancel()
		end
		modal.shade:Destroy()
		Sound.play("ui_modal_close")
	end
	ResultKit.button(body, "Codes", "ENTER CODE", 0.005, 0.8, 0.36, 0.18, Theme.BUTTONS.Cyan, function()
		close()
		onCodes()
	end)
	ResultKit.button(body, "GotIt", "GOT IT!", 0.39, 0.8, 0.605, 0.18, Theme.BUTTONS.Green, close)
	-- It never comes back, so a stray tap beside the window doesn't close it.
	modal.closeButton.root.Activated:Connect(close)

	modal.shade.Visible = true
	Sound.play("ui_modal_open")
	for _, loop in loops do
		loop:Play()
	end
	modal.panelScale.Scale = 0.88
	TweenService:Create(modal.panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = bubble
	TweenService
		:Create(
			pop,
			TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12),
			{ Scale = 1 }
		)
		:Play()
	task.delay(0.15, Sound.play, "reveal_star_pop")
end

-- Whether a window, a menu or a scene fills one of the layers.
local function covered(layers: { Frame }): boolean
	for _, layer in layers do
		for _, child in layer:GetChildren() do
			if child:IsA("GuiObject") and child.Visible and child.Size.X.Scale >= 1 and child.Size.Y.Scale >= 1 then
				return true
			end
		end
	end
	return false
end

-- Call with the visit's first view: shows the window once the screen has been clear for a moment, if this
-- visit is the one. `layers` are the ones whose windows it waits for; it opens in the first.
function CommunityInvite.start(view: PlayerView, layers: { Frame }, onCodes: () -> ())
	local preview = RunService:IsStudio() and PlayerDataConfig.STUDIO_PREVIEW_COMMUNITY
	if not CommunityInvite.wanted(view, TeleportService:GetLocalPlayerTeleportData(), preview) then
		return
	end
	local gems = view.rewards.communityGems :: number
	task.spawn(function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local clear = 0
		while clear < CLEAR_FOR do
			local waited = task.wait(0.1)
			local busy = playerGui:FindFirstChild("LoadingCover")
				or playerGui:FindFirstChild("LoadingSky")
				or playerGui:FindFirstChild("EmperorIntro")
				or covered(layers)
			clear = if busy then 0 else clear + waited
		end
		-- A picture that's late doesn't hold it up for long.
		AssetLoader.need({ Icons.Community }, 3)
		show(layers[1], gems, onCodes)
		if not preview then
			local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Rewards") :: RemoteEvent
			remote:FireServer("CommunityShown")
		end
	end)
end

return CommunityInvite
