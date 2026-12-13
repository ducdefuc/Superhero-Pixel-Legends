--!strict
-- MORE > SETTINGS: GAME (the battle's switches) and AUDIO (the volumes, each with - and + and a bar
-- of steps). A change applies at once and is saved (ClientSettings).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local ClientSettings = require(script.Parent.ClientSettings)
local MoreKit = require(script.Parent.MoreKit)

local COLORS = SuperheroTheme.COLORS

local TOGGLE_ICONS: { [string]: string } = {
	damageNumbers = UiIcons.Atk,
	screenShake = UiIcons.Boss,
	flashes = UiIcons.Spark,
	comicWords = UiIcons.Star,
}

local VOLUME_ICONS: { [string]: string } = {
	master = UiIcons.Speed,
	battle = UiIcons.Atk,
	menu = UiIcons.Play,
}

export type SettingsPage = {
	root: Frame,
	tabs: MoreKit.TabBar,
	refresh: () -> (),
}

local SettingsPage = {}

-- A settings row: its picture, name and what it does, with the right part left for its control.
local function row(list: MoreKit.List, order: number, icon: string, name: string, text: string): Frame
	local root = MoreKit.plate(`Row{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6)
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
		end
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
	for order, toggle in SettingsConfig.TOGGLES do
		local rowFrame = row(gameList, order, TOGGLE_ICONS[toggle.id] or UiIcons.Spark, toggle.name, toggle.text)
		local button = MoreKit.button(
			"Switch",
			"ON",
			UDim2.fromScale(0.8, 0.16),
			UDim2.fromScale(0.18, 0.68),
			rowFrame,
			"Green",
			9
		)
		local function refresh()
			local on = ClientSettings.on(toggle.id)
			button.setText(if on then "ON" else "OFF")
			button.setPalette(MoreKit.PALETTES[if on then "Green" else "Slate"])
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
		"BATTLE SPEED AND AUTO ARE SET ON THE BATTLE SCREEN, AND SAVED TOO.",
		COLORS.Muted,
		UDim2.fromScale(0.01, 0.91),
		UDim2.fromScale(0.98, 0.07),
		pages[1],
		{ strokeThickness = 1.2, zIndex = 7 }
	)

	-- AUDIO.
	local audioList = MoreKit.list(pages[2], UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.88), scale, 0.085, 40, 74)
	local steps = SettingsConfig.VOLUME_STEPS
	for order, volume in SettingsConfig.VOLUMES do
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
		"MUSIC GETS ITS OWN VOLUME WHEN THE SOUNDTRACK ARRIVES.",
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
