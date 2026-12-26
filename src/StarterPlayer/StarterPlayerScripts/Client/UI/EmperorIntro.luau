--!strict
-- First ordinary join during an Emperor God run, once the player has recruited: a brand-new player
-- gets the welcome first and the film on their next join.
-- Idle reconnects skip the film. Studio previews never acknowledge it.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local LoadingScreen = require(ReplicatedFirst:WaitForChild("LoadingScreen"))
local Tokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local Types = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Film = require(script.Parent.EmperorFilm)
local AssetLoader = require(script.Parent.AssetLoader)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)

local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Intro = {}
Intro.score = "rbxassetid://128572146307770"

-- Seconds, existing audio atlas cue, pitch, gain.
local cues: { { time: number, id: string, pitch: number, volume: number } } = {}
local function cue(time: number, id: string, pitch: number, volume: number)
	table.insert(cues, { time = time, id = id, pitch = pitch, volume = volume })
end
local beat = Film.beat
cue(0, "ult_portal_rip", 0.65, 0.67)
cue(beat.court - 0.08, "ult_arm_lock", 0.52, 0.71)
cue(beat.eye, "ult_cosmic_snap", 0.86, 0.76)
cue(beat.pull, "ult_mach_blitz", 0.62, 0.42)
cue(beat.charge - 0.48, "ult_time_rewind", 0.56, 0.32)
cue(beat.charge, "ult_metal_charge", 0.51, 0.66)
cue(beat.focus, "ult_time_tick", 0.68, 0.44)
cue(beat.surge, "summon_charge_big", 0.76, 0.74)
cue(beat.release - 0.26, "ult_arm_lock", 0.88, 0.65)
cue(beat.release, "ult_explosion_big", 0.73, 0.78)
cue(beat.flight, "ult_mach_blitz", 0.53, 0.82)
cue(beat.pierce - 0.54, "ult_energy_beam", 0.76, 0.64)
cue(beat.pierce, "ult_thunder_bolt", 0.56, 0.87)
cue(beat.landing - 0.09, "ult_portal_rip", 1.15, 0.56)
cue(beat.slam, "ult_seismic_slam", 0.57, 0.85)
cue(beat.slam + 0.13, "ult_explosion_big", 0.74, 0.68)
cue(beat.logo, "summon_burst_divine", 0.65, 0.28)
cue(beat.glint, "reveal_star_pop", 0.68, 0.23)

function Intro.eligible(view: Types.PlayerView, teleport: any, now: number?): boolean
	return view.doom ~= nil
		and not view.doom.introSeen
		and not view.freeRecruits
		and not (type(teleport) == "table" and teleport.idleRejoin ~= nil)
		and Tokens.on(now)
end

function Intro.wanted(view: Types.PlayerView): boolean
	return Intro.eligible(view, TeleportService:GetLocalPlayerTeleportData(), nil)
end

-- The team is now the very first shot. Rush its actual skins and ascensions
-- alongside the set even if a different screen is underneath the film.
function Intro.imagesFor(team: { string }): { string }
	local images = table.clone(Film.images)
	for _, id in team do
		local sheet = Sheets.heroes[id]
		if sheet and sheet.images[1] ~= "" then
			table.insert(images, sheet.images[1])
		end
	end
	return images
end

-- Keep this below both loading GUIs (100/101). Start the clock only after their exit.
local function play(shake: boolean, flashes: boolean, preview: boolean, team: { string })
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	if gui:FindFirstChild("EmperorIntro") then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "EmperorIntro"
	screen.DisplayOrder = 98
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root = Instance.new("Frame")
	root.Name = "Screen"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Active = true
	root.Parent = screen

	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.fromScale(0.935, 0.985)
	skip.Size = UDim2.fromScale(0.115, 0.08)
	skip.BackgroundTransparency = 1
	skip.Font = Enum.Font.Arcade
	skip.TextColor3 = Color3.fromRGB(255, 239, 188)
	skip.TextStrokeTransparency = 0.1
	skip.Text = "SKIP  >>"
	skip.TextScaled = true
	skip.ZIndex = 5
	skip.Parent = root
	local limits = Instance.new("UITextSizeConstraint")
	limits.MaxTextSize = 19
	limits.Parent = skip
	local hit = Instance.new("UISizeConstraint")
	hit.MinSize = Vector2.new(84, 44)
	hit.Parent = skip

	-- The whole card is the hit target. Keep the prompt in the lower letterbox.
	local proceed = Instance.new("TextButton")
	proceed.Name = "Continue"
	proceed.Size = UDim2.fromScale(1, 1)
	proceed.BackgroundTransparency = 1
	proceed.Text = ""
	proceed.AutoButtonColor = false
	proceed.ZIndex = 6
	proceed.Visible = false
	proceed.Parent = root
	local hint = Instance.new("TextLabel")
	hint.Name = "Prompt"
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.Position = UDim2.fromScale(0.5, 0.957)
	hint.Size = UDim2.fromScale(0.74, 0.055)
	hint.BackgroundTransparency = 1
	hint.Font = skip.Font
	hint.TextColor3 = skip.TextColor3
	hint.TextScaled = true
	hint.Parent = proceed
	local hintLimit = Instance.new("UITextSizeConstraint")
	hintLimit.MaxTextSize = 26
	hintLimit.Parent = hint

	local input: RBXScriptConnection? = nil
	local function run()
		local images = Intro.imagesFor(team)
		AssetLoader.rush(images)
		local score = Sound.prepareScore(screen, Intro.score)
		local draw = Film.build(root, shake, flashes, team)
		local done = false
		local confirmed = false
		skip.Activated:Connect(function()
			if skip.Visible then
				done = true
			end
		end)
		proceed.Activated:Connect(function()
			confirmed = true
		end)
		screen.Parent = gui
		draw(0)
		input = UserInputService.InputBegan:Connect(function(key, processed)
			if processed then
				return
			end
			if proceed.Visible then
				if key.KeyCode == Enum.KeyCode.ButtonA or key.KeyCode == Enum.KeyCode.Return then
					confirmed = true
				end
			elseif skip.Visible and (key.KeyCode == Enum.KeyCode.Space or key.KeyCode == Enum.KeyCode.ButtonB) then
				done = true
			end
		end)
		-- Slow joins may reach the loading deadline just as the first view arrives.
		-- Keep the screen black for the final texture request, with Skip still active.
		local deadline = os.clock() + 2.5
		while not done do
			local settled, ready = AssetLoader.progress(images)
			if ready == 1 and #LoadingScreen.guis() == 0 then
				break
			end
			if (settled == 1 and ready < 1) or os.clock() > deadline or not screen.Parent then
				return
			end
			RunService.PreRender:Wait()
		end
		if not preview and not Tokens.on() then
			return
		end
		Sound.focusReveal(screen, score)
		-- Once playback starts, a skip or disconnect (including on the held
		-- title) must not replay the intro. Failed loads can still retry.
		if not preview then
			ReplicatedStorage.Remotes.Doom:FireServer("IntroSeen")
		end
		local scoreStarted = false
		local start = os.clock()
		local nextCue = 1
		while screen.Parent and not done do
			local t = os.clock() - start
			if t >= beat.fade then
				break
			end
			-- A cold audio request can finish after the art. Join on the film clock
			-- so the title chord stays in sync and never delay a join for music.
			if not scoreStarted and score.IsReady and t < beat.logo then
				score.TimePosition = t
				score:Play()
				scoreStarted = true
			end
			draw(t)
			while nextCue <= #cues and cues[nextCue].time <= t do
				local c = cues[nextCue]
				if t - c.time < 0.18 then
					Sound.play(c.id, { pitch = c.pitch, volume = c.volume * 0.32, reveal = screen })
				end
				nextCue += 1
			end
			RunService.PreRender:Wait()
		end
		if screen.Parent and not done then
			-- Pause only the picture. The one-shot score finishes naturally.
			skip.Visible = false
			draw(beat.fade)
			local size = root.AbsoluteSize
			local heldAt = os.clock()
			proceed.Visible = true
			while screen.Parent and not confirmed do
				if root.AbsoluteSize ~= size then
					size = root.AbsoluteSize
					draw(beat.fade)
				end
				local device = UserInputService.PreferredInput
				hint.Text = if device == Enum.PreferredInput.Touch
					then "TAP TO CONTINUE"
					elseif device == Enum.PreferredInput.Gamepad then "PRESS A TO CONTINUE"
					else "CLICK TO CONTINUE"
				local age = os.clock() - heldAt
				hint.TextTransparency = 1 - math.min(1, age / 0.25) * (0.86 + 0.14 * math.cos(age * 3))
				RunService.PreRender:Wait()
			end
			proceed.Visible = false
			local exit = os.clock()
			while screen.Parent do
				local t = beat.fade + (os.clock() - exit)
				if t >= Film.duration then
					break
				end
				draw(t)
				RunService.PreRender:Wait()
			end
		end
	end

	local ok, err = pcall(run)
	if input then
		input:Disconnect()
	end
	screen:Destroy() -- also releases the audio focus
	if not ok then
		warn("Emperor intro: ", err)
	end
end

-- Resolve once so the opening and landing show the same equipped team.
-- Empty slots stay empty, including a gap before a skinned or ascended hero.
function Intro.teamArt(view: Types.PlayerView): { string }
	if view.freeRecruits then
		-- Film cast only. Never grant, equip or replace any saved heroes.
		return { "ThunderHero", "StretchyHero", "ShieldHero", "WingedHero" }
	end
	local team: { string } = {}
	for slot, id in view.team do
		local saved = view.heroes[id]
		if saved and slot <= 4 then
			team[slot] = HeroArt.id(id, saved.ascended, saved.skin)
		end
	end
	return team
end

function Intro.start(view: Types.PlayerView, studioPreview: boolean)
	if #LoadingScreen.guis() > 0 then
		task.spawn(play, view.settings.screenShake, view.settings.flashes, studioPreview, Intro.teamArt(view))
	end
end

-- Client command bar in Play mode. Read the current preset even when it
-- changed since joining. The preview never acknowledges the intro.
function Intro.preview()
	assert(RunService:IsStudio() and RunService:IsClient(), "Use the Studio playtest client")
	local preview = script:WaitForChild("PlayPreview", 5)
	assert(preview and preview:IsA("BindableFunction"), "Wait for the game client to start")
	preview:Invoke()
end

function Intro.previewOnClient()
	assert(RunService:IsStudio() and RunService:IsClient(), "Studio only")
	local remote = ReplicatedStorage.Remotes.PlayerData
	local team: { string }? = nil
	local connection = remote.OnClientEvent:Connect(function(kind: string, view: Types.PlayerView)
		if kind == "Data" then
			team = Intro.teamArt(view)
		end
	end)
	remote:FireServer("Get")
	local deadline = os.clock() + 5
	while not team and os.clock() < deadline do
		task.wait()
	end
	connection:Disconnect()
	local current = assert(team, "Player data has not loaded yet")
	assert(next(current), "Equip a team before previewing the Emperor intro")
	assert(#AssetLoader.need(Intro.imagesFor(current), 10) == 0, "Intro art did not load")
	play(true, true, true, current)
end

return Intro
