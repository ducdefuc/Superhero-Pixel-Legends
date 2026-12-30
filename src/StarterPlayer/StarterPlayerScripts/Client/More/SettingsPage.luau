--!strict
-- SETTINGS: GAME (the battle speed, AUTO, INFINITE: RESTART AT WAVE and the battle's
-- switches) and AUDIO (the volumes, each with - and + and a bar of steps). A change applies at once
-- and is saved (ClientSettings); the speed and AUTO are the battle's, asked for like its buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MusicCatalog = require(ReplicatedStorage.Features.Audio.MusicCatalog)
local SecretBoss = require(ReplicatedStorage.Features.SecretBoss.SecretBoss)
local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local ClientSettings = require(script.Parent.ClientSettings)
local MoreKit = require(script.Parent.MoreKit)

local COLORS = SuperheroTheme.COLORS

local TOGGLE_ICONS: { [string]: string } = {
	damageNumbers = UiIcons.Settings.Damage,
	screenShake = UiIcons.Settings.Shake,
	flashes = UiIcons.Settings.Flash,
	comicWords = UiIcons.Settings.Comic,
	banners = UiIcons.Heroes,
	hideVip = UiIcons.ShopArt.Passes.VIP,
	secretFight = SpriteSheets.enemies[SecretBoss.ID].icon.image,
	secretIgnore = SpriteSheets.enemies[SecretBoss.ID].icon.image,
}

local VOLUME_ICONS: { [string]: string } = {
	music = UiIcons.Spark,
	master = UiIcons.Settings.Audio,
	battle = UiIcons.Settings.BattleAudio,
	menu = UiIcons.Settings.MenuAudio,
}

export type SettingsPage = {
	root: Frame,
	tabs: MoreKit.TabBar,
	refresh: () -> (),
}

local SettingsPage = {}

-- A settings row: its picture, name and what it does, with the right part left for its control.
local function row(list: MoreKit.List, order: number, icon: string, name: string, text: string): Frame
	local root = MoreKit.card(`Row{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6)
	root.LayoutOrder = order
	local picture = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.012, 0.5), UDim2.fromScale(0.09, 0.66), root)
	picture.AnchorPoint = Vector2.new(0, 0.5)
	picture.ZIndex = 8
	SuperheroTheme.text(
		"Name",
		name,
		COLORS.White,
		UDim2.fromScale(0.085, 0.1),
		UDim2.fromScale(0.45, 0.4),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Text",
		text,
		COLORS.Muted,
		UDim2.fromScale(0.085, 0.56),
		UDim2.fromScale(0.5, 0.3),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 8 }
	)
	return root
end

function SettingsPage.create(parent: Frame, scale: UIScale): SettingsPage
	local root = MoreKit.frame("Settings", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), parent, 6)
	local pages: { Frame } = {}
	local tabs = MoreKit.tabBar(
		root,
		{ "GAME", "AUDIO" },
		UDim2.fromScale(0, 0.005),
		UDim2.fromScale(0.5, 0.1),
		function(index)
			SoundPlayer.play("ui_tab")
			for other, frame in pages do
				frame.Visible = other == index
			end
		end,
		"Slate"
	)
	for index = 1, 2 do
		local frame = MoreKit.frame(`Page{index}`, UDim2.fromScale(0, 0.13), UDim2.fromScale(1, 0.87), root, 6)
		frame.Visible = index == 1
		pages[index] = frame
	end
	tabs.select(1)

	local refreshers: { () -> () } = {}

	-- GAME.
	local gameList = MoreKit.list(pages[1], UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.88), scale, 0.085, 40, 74)
	local function switch(rowFrame: Frame): SuperheroTheme.ArcadeButton
		return MoreKit.button(
			"Switch",
			"ON",
			UDim2.fromScale(0.8, 0.16),
			UDim2.fromScale(0.18, 0.68),
			rowFrame,
			"Green",
			9
		)
	end
	local function showSwitch(button: SuperheroTheme.ArcadeButton, on: boolean)
		button.setText(if on then "ON" else "OFF")
		button.setPalette(MoreKit.PALETTES[if on then "Green" else "Slate"])
	end

	-- BATTLE SPEED: 1x, 2x, 3x, as the battle's speed button.
	local speedButton = switch(
		row(gameList, 1, UiIcons.Speed, "BATTLE SPEED", "1X, 2X OR 3X - THE SPEED BUTTON ON THE BATTLE SCREEN TOO")
	)
	speedButton.setPalette(MoreKit.PALETTES.Blue)
	speedButton.root.Activated:Connect(function()
		ClientSettings.requestNextSpeed()
		SoundPlayer.play("ui_click")
	end)
	table.insert(refreshers, function()
		speedButton.setText(`{ClientSettings.battleSpeed()}X`)
	end)

	-- AUTO.
	local autoButton =
		switch(row(gameList, 2, UiIcons.Power, "AUTO", "HEROES FIRE THEIR ULTIMATES AS SOON AS THEY'RE CHARGED"))
	autoButton.root.Activated:Connect(function()
		ClientSettings.requestAuto(not ClientSettings.battleAuto())
		SoundPlayer.play("ui_click")
	end)
	table.insert(refreshers, function()
		showSwitch(autoButton, ClientSettings.battleAuto())
	end)

	-- INFINITE: RESTART AT WAVE: a wave to type, and ON or OFF.
	local restartRow = row(
		gameList,
		3,
		UiIcons.Play,
		"INFINITE: RESTART AT WAVE",
		"ON: CLEAR THIS WAVE AND INFINITE STARTS AGAIN AT WAVE 1. YOUR BEST WAVE STAYS"
	)
	local boxFrame = Instance.new("Frame")
	boxFrame.Name = "WaveBox"
	boxFrame.BackgroundColor3 = COLORS.Inset
	boxFrame.BorderSizePixel = 0
	boxFrame.Position = UDim2.fromScale(0.62, 0.2)
	boxFrame.Size = UDim2.fromScale(0.15, 0.6)
	boxFrame.ZIndex = 8
	boxFrame.Parent = restartRow
	SuperheroTheme.corner(boxFrame, 3)
	SuperheroTheme.stroke(boxFrame, COLORS.Steel, 2)
	local waveBox = Instance.new("TextBox")
	waveBox.Name = "Wave"
	waveBox.BackgroundTransparency = 1
	waveBox.ClearTextOnFocus = false
	waveBox.Font = Enum.Font.Arcade
	waveBox.PlaceholderText = "WAVE"
	waveBox.PlaceholderColor3 = COLORS.SlateLight
	waveBox.TextColor3 = COLORS.GoldLight
	waveBox.TextScaled = true
	waveBox.Position = UDim2.fromScale(0.06, 0.15)
	waveBox.Size = UDim2.fromScale(0.88, 0.7)
	waveBox.ZIndex = 9
	waveBox.Parent = boxFrame
	waveBox:GetPropertyChangedSignal("Text"):Connect(function()
		local digits = waveBox.Text:gsub("%D", ""):sub(1, #tostring(SettingsConfig.RESTART_MAX))
		if digits ~= waveBox.Text then
			waveBox.Text = digits
		end
	end)
	local restartButton = switch(restartRow)
	local function showRestart()
		local on, wave = ClientSettings.restart()
		if not waveBox:IsFocused() then
			waveBox.Text = tostring(wave)
		end
		showSwitch(restartButton, on)
	end
	waveBox.FocusLost:Connect(function()
		local wave = tonumber(waveBox.Text)
		if wave == nil or not ClientSettings.set("restartWave", wave) then
			showRestart()
		end
	end)
	restartButton.root.Activated:Connect(function()
		local on = ClientSettings.restart()
		ClientSettings.set("restartOn", not on)
		SoundPlayer.play("ui_click")
	end)
	table.insert(refreshers, showRestart)

	for index, toggle in SettingsConfig.TOGGLES do
		local order = 3 + index
		local rowFrame = row(gameList, order, TOGGLE_ICONS[toggle.id] or UiIcons.Spark, toggle.name, toggle.text)
		local button = switch(rowFrame)
		local function refresh()
			showSwitch(button, ClientSettings.on(toggle.id))
		end
		button.root.Activated:Connect(function()
			ClientSettings.set(toggle.id, not ClientSettings.on(toggle.id))
			SoundPlayer.play("ui_click")
		end)
		table.insert(refreshers, refresh)
	end
	gameList.layout()
	SuperheroTheme.text(
		"Note",
		"EVERY CHANGE IS SAVED AT ONCE.",
		COLORS.Muted,
		UDim2.fromScale(0.01, 0.91),
		UDim2.fromScale(0.98, 0.07),
		pages[1],
		{ strokeThickness = 1.2, zIndex = 7 }
	)

	-- AUDIO.
	local audioList = MoreKit.list(pages[2], UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.88), scale, 0.085, 40, 74)

	-- NOW PLAYING: the track playing, with < and > to step through every track (MusicCatalog).
	local playingRow = row(audioList, 1, UiIcons.Play, "NOW PLAYING", "")
	local playingText = playingRow:FindFirstChild("Text") :: TextLabel
	local previous = MoreKit.button(
		"Previous",
		"<",
		UDim2.fromScale(0.555, 0.18),
		UDim2.fromScale(0.06, 0.64),
		playingRow,
		"Blue",
		9
	)
	local nextButton =
		MoreKit.button("Next", ">", UDim2.fromScale(0.88, 0.18), UDim2.fromScale(0.06, 0.64), playingRow, "Blue", 9)
	local titleBox = MoreKit.frame("Title", UDim2.fromScale(0.625, 0.2), UDim2.fromScale(0.245, 0.6), playingRow, 8)
	titleBox.BackgroundTransparency = 0
	titleBox.BackgroundColor3 = COLORS.Inset
	SuperheroTheme.corner(titleBox, 3)
	SuperheroTheme.stroke(titleBox, COLORS.Steel, 2)
	local trackTitle = SuperheroTheme.text(
		"Track",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.12),
		UDim2.fromScale(0.92, 0.76),
		titleBox,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	local trackCount = SuperheroTheme.text(
		"Count",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.945, 0.22),
		UDim2.fromScale(0.05, 0.56),
		playingRow,
		{ strokeThickness = 1.4, zIndex = 9 }
	)
	local function showPlaying()
		local id, forBoss = SoundPlayer.nowPlaying()
		local track = MusicCatalog.get(id)
		if track == nil then
			return
		end
		trackTitle.Text = track.title
		playingText.Text = if forBoss
			then "BOSS FIGHT THEME - < OR > PICKS ANOTHER"
			elseif track.asset == "" then `{track.subtitle} (NOT UPLOADED)`
			else track.subtitle
		trackCount.Text = `{table.find(MusicCatalog.TRACKS, track) or 1}/{#MusicCatalog.TRACKS}`
	end
	previous.root.Activated:Connect(function()
		ClientSettings.stepTrack(-1)
		SoundPlayer.play("ui_click")
	end)
	nextButton.root.Activated:Connect(function()
		ClientSettings.stepTrack(1)
		SoundPlayer.play("ui_click")
	end)
	SoundPlayer.onMusicChanged(showPlaying)
	table.insert(refreshers, showPlaying)

	local steps = SettingsConfig.VOLUME_STEPS
	for index, volume in SettingsConfig.VOLUMES do
		local order = index + 1
		local rowFrame = row(audioList, order, VOLUME_ICONS[volume.id] or UiIcons.Speed, volume.name, volume.text)
		local minus = MoreKit.button(
			"Minus",
			"-",
			UDim2.fromScale(0.555, 0.18),
			UDim2.fromScale(0.06, 0.64),
			rowFrame,
			"Slate",
			9
		)
		local plus =
			MoreKit.button("Plus", "+", UDim2.fromScale(0.88, 0.18), UDim2.fromScale(0.06, 0.64), rowFrame, "Green", 9)
		local bar = MoreKit.frame("Bar", UDim2.fromScale(0.625, 0.24), UDim2.fromScale(0.245, 0.52), rowFrame, 8)
		local segments: { Frame } = {}
		local gap = 0.02
		local width = (1 - gap * (steps - 1)) / steps
		for step = 1, steps do
			local segment = Instance.new("Frame")
			segment.Name = `Step{step}`
			segment.BorderSizePixel = 0
			segment.Position = UDim2.fromScale((step - 1) * (width + gap), 0)
			segment.Size = UDim2.fromScale(width, 1)
			segment.ZIndex = 9
			segment.Parent = bar
			SuperheroTheme.stroke(segment, COLORS.Ink, 1)
			table.insert(segments, segment)
		end
		local value = SuperheroTheme.text(
			"Value",
			"",
			COLORS.GoldLight,
			UDim2.fromScale(0.945, 0.22),
			UDim2.fromScale(0.05, 0.56),
			rowFrame,
			{ strokeThickness = 1.4, zIndex = 9 }
		)
		local function refresh()
			local level = ClientSettings.volume(volume.id)
			for step, segment in segments do
				segment.BackgroundColor3 = if step <= level then COLORS.Gold else COLORS.Track
			end
			value.Text = tostring(level)
		end
		minus.root.Activated:Connect(function()
			ClientSettings.set(volume.id, ClientSettings.volume(volume.id) - 1)
			SoundPlayer.play("ui_click")
		end)
		plus.root.Activated:Connect(function()
			ClientSettings.set(volume.id, ClientSettings.volume(volume.id) + 1)
			SoundPlayer.play("ui_click")
		end)
		table.insert(refreshers, refresh)
	end
	audioList.layout()
	SuperheroTheme.text(
		"Note",
		"BOSS FIGHTS PLAY COSMIC SHOWDOWN. YOUR PICK PLAYS THE REST OF THE TIME AND IS SAVED.",
		COLORS.Muted,
		UDim2.fromScale(0.01, 0.91),
		UDim2.fromScale(0.98, 0.07),
		pages[2],
		{ strokeThickness = 1.2, zIndex = 7 }
	)

	local function refreshAll()
		for _, refresh in refreshers do
			refresh()
		end
	end
	ClientSettings.onChanged(refreshAll)
	refreshAll()

	return { root = root, tabs = tabs, refresh = refreshAll }
end

return SettingsPage
