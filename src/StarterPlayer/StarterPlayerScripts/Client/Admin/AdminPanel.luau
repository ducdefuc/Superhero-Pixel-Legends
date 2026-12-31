--!strict
-- The ADMIN panel, opened from the HUD's ADMIN button (only shown to players admin mode allows; see
-- Server/Admin/AdminService). Three tabs (docs/ADMIN_PANEL.md): GIVE (GivePage) and LOG (LogPage) are about players' real
-- saves and have a remote of their own; TEST TOOLS is what's below.
-- Everything the tools do is the server's: they send commands on the Admin remote (callbacks.onCommand) and show what the
-- server answers.
-- - Top: the ADMIN MODE switch (a throwaway save with everything maxed; the player's own save waits)
--   and MAX ALL (max everything again, refill the gems, eggs and scrolls).
-- - BATTLE: jump to a wave or the boss, charge every ultimate, clear the wave, UNKILLABLE heroes,
--   and TEST LAB (Client/Admin/TestLab: every hero and pet in turn against dummies).
-- - STATUS EFFECTS: pick who (all heroes, all enemies, the front enemy or one hero), then an effect
--   to give them at its usual length and strength; CLEAR ALL takes every effect off everyone.
-- The battle and status tools are covered while admin mode is off.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local GivePage = require(script.Parent.GivePage)
local LogPage = require(script.Parent.LogPage)

type FighterInfo = BattleTypes.FighterInfo
type ArcadeButton = SuperheroTheme.ArcadeButton

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

-- The footer's line when there's nothing to say.
local DEFAULT_FOOTER = "ADMIN TOOLS: ONLY YOU SEE THIS"
-- How long an answer from the server stays in the footer.
local MESSAGE_SECONDS = 3
-- The effect grid's columns.
local EFFECT_COLUMNS = 8
-- The gap between buttons in a row, as a share of the panel's width.
local GAP = 0.008

-- Buttons that aren't picked or switched on.
local IDLE: SuperheroTheme.ButtonPalette = PALETTES.AutoOff
-- BOSS and CLEAR ALL.
local CRIMSON: SuperheroTheme.ButtonPalette = {
	top = COLORS.CrimsonLight,
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Crimson,
}

export type Callbacks = {
	-- A command for the server's admin mode (AdminService): action, then its value and target.
	onCommand: (action: string, value: any?, target: any?) -> (),
	onClose: () -> (),
	-- TEST LAB: the panel closes and the lab's bar opens.
	onTestLab: () -> (),
}

-- Who the status tester gives effects to: everyone on a side, the front enemy, or a team slot.
type Target = "Heroes" | "Enemies" | "FrontEnemy" | number

export type AdminPanel = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	on: boolean,
	unkillable: boolean,
	target: Target,
	-- The team's fighter ids by slot, as the battle last said.
	heroIds: { [number]: number },
	modeButton: ArcadeButton,
	unkillableButton: ArcadeButton,
	targetButtons: { [string]: ArcadeButton },
	heroButtons: { ArcadeButton },
	locked: Frame,
	footer: TextLabel,
	messageVersion: number,
	-- The panel came up, or goes: its tabs' pages.
	shown: () -> (),
	hidden: () -> (),
}

local AdminPanel = {}

local function wrapText(label: TextLabel)
	label.TextWrapped = true
end

local function sectionTitle(text: string, y: number, parent: Instance)
	local label = SuperheroTheme.text(
		"Section",
		text,
		COLORS.GoldLight,
		UDim2.fromScale(0, y),
		UDim2.fromScale(1, 0.05),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	)
	return label
end

-- A row of buttons at height `y`, `height` tall, with these widths (shares of the panel's width).
local function buttonRow(
	parent: Instance,
	y: number,
	height: number,
	specs: { { name: string, text: string, width: number, palette: SuperheroTheme.ButtonPalette? } }
): { ArcadeButton }
	local buttons = {}
	local x = 0
	for _, spec in specs do
		local button = SuperheroTheme.arcadeButton({
			name = spec.name,
			text = spec.text,
			position = UDim2.fromScale(x, y),
			size = UDim2.fromScale(spec.width, height),
			parent = parent,
			palette = spec.palette or IDLE,
			zIndex = 6,
		})
		table.insert(buttons, button)
		x += spec.width + GAP
	end
	return buttons
end

local function showMessage(panel: AdminPanel, text: string, ok: boolean)
	panel.messageVersion += 1
	local version = panel.messageVersion
	panel.footer.Text = text
	panel.footer.TextColor3 = if ok then COLORS.GoldLight else COLORS.CrimsonLight
	task.delay(MESSAGE_SECONDS, function()
		if panel.messageVersion == version then
			panel.footer.Text = DEFAULT_FOOTER
			panel.footer.TextColor3 = COLORS.Muted
		end
	end)
end

-- Lights the picked target's button.
local function showTarget(panel: AdminPanel)
	for key, button in panel.targetButtons do
		button.setPalette(if key == panel.target then PALETTES.Summon else IDLE)
	end
	for slot, button in panel.heroButtons do
		button.setPalette(if panel.target == slot then PALETTES.Summon else IDLE)
	end
end

local function buildWaveBox(parent: Instance, position: UDim2, size: UDim2): TextBox
	local wrap = Instance.new("Frame")
	wrap.Name = "WaveWrap"
	wrap.BackgroundColor3 = COLORS.Track
	wrap.BorderSizePixel = 0
	wrap.Position = position
	wrap.Size = size
	wrap.ZIndex = 6
	wrap.Parent = parent
	SuperheroTheme.corner(wrap, 3)
	SuperheroTheme.stroke(wrap, COLORS.Steel, 1.8)

	local box = Instance.new("TextBox")
	box.Name = "WaveInput"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromScale(0.08, 0.14)
	box.Size = UDim2.fromScale(0.84, 0.72)
	box.Font = Enum.Font.Arcade
	box.Text = ""
	box.PlaceholderText = "WAVE"
	box.PlaceholderColor3 = COLORS.Muted
	box.TextColor3 = COLORS.White
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.ZIndex = 7
	box.Parent = wrap
	-- Digits only, at most four.
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local digits = string.sub(string.gsub(box.Text, "%D", ""), 1, 4)
		if digits ~= box.Text then
			box.Text = digits
		end
	end)
	return box
end

-- One effect's button in the grid: its icon, its name, and its color along the bottom.
local function buildEffectButton(
	effect: StatusEffects.Effect,
	position: UDim2,
	size: UDim2,
	parent: Instance
): TextButton
	local definition = StatusEffects.DEFINITIONS[effect]
	local button = Instance.new("TextButton")
	button.Name = effect
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.Inset
	button.BorderSizePixel = 0
	button.Position = position
	button.Size = size
	button.ZIndex = 6
	button.Parent = parent
	SuperheroTheme.corner(button, 4)
	local stroke = SuperheroTheme.stroke(button, definition.color, 1.6)

	local icon = SuperheroTheme.icon(
		"Icon",
		UiIcons.Status[effect] or "",
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.3, 0.76),
		button,
		true
	)
	icon.ZIndex = 7

	local name = SuperheroTheme.text(
		"Name",
		string.upper(definition.name),
		if definition.buff then COLORS.EmeraldLight else COLORS.OffWhite,
		UDim2.fromScale(0.38, 0.1),
		UDim2.fromScale(0.58, 0.8),
		button,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	wrapText(name)

	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = COLORS.SlateDeep
		stroke.Thickness = 2.4
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = COLORS.Inset
		stroke.Thickness = 1.6
	end)
	return button
end

function AdminPanel.create(menuLayer: Frame, callbacks: Callbacks): AdminPanel
	local modal = SuperheroTheme.modal({
		name = "AdminPanel",
		title = "ADMIN",
		parent = menuLayer,
		size = UDim2.fromScale(0.92, 0.87),
	})
	local panel: AdminPanel

	local pagePosition, pageSize = UDim2.fromScale(0, 0.135), UDim2.fromScale(1, 0.865)
	local givePage = MoreKit.frame("Give", pagePosition, pageSize, modal.content, 5)
	local logPage = MoreKit.frame("Log", pagePosition, pageSize, modal.content, 5)
	-- The test tools' page.
	local content = MoreKit.frame("TestTools", pagePosition, pageSize, modal.content, 5)
	local give = GivePage.create(givePage)
	local showLog = LogPage.create(logPage, modal.panelScale)
	local tab = 1
	local function showTab()
		givePage.Visible = tab == 1
		logPage.Visible = tab == 2
		content.Visible = tab == 3
		if tab == 1 then
			give.shown()
		elseif tab == 2 then
			showLog()
		end
	end
	MoreKit.tabBar(
		modal.content,
		{ "GIVE", "LOG", "TEST TOOLS" },
		UDim2.fromScale(0.14, 0),
		UDim2.fromScale(0.72, 0.11),
		function(index)
			SoundPlayer.play("ui_tab")
			tab = index
			showTab()
		end
	).select(tab)

	-- Top row: the switch, what it does, MAX ALL.
	local modeButton = SuperheroTheme.arcadeButton({
		name = "ModeButton",
		text = "ADMIN MODE: OFF",
		position = UDim2.fromScale(0, 0.01),
		size = UDim2.fromScale(0.3, 0.11),
		parent = content,
		palette = IDLE,
		zIndex = 6,
	})
	local note = SuperheroTheme.text(
		"ModeNote",
		"TEST SAVE WITH MAX HEROES, PETS AND GEAR. TURN OFF TO RESTORE YOUR SAVE.",
		COLORS.OffWhite,
		UDim2.fromScale(0.31, 0.01),
		UDim2.fromScale(0.26, 0.11),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 6 }
	)
	wrapText(note)
	local maxButton = SuperheroTheme.arcadeButton({
		name = "MaxAll",
		text = "MAX ALL",
		position = UDim2.fromScale(0.79, 0.01),
		size = UDim2.fromScale(0.21, 0.11),
		parent = content,
		palette = PALETTES.Summon,
		zIndex = 6,
	})

	-- Everything below works only while admin mode is on.
	local tools = Instance.new("Frame")
	tools.Name = "Tools"
	tools.BackgroundTransparency = 1
	tools.Position = UDim2.fromScale(0, 0.15)
	tools.Size = UDim2.fromScale(1, 0.78)
	tools.ZIndex = 5
	tools.Parent = content

	sectionTitle("BATTLE", 0, tools)
	local waveBox = buildWaveBox(tools, UDim2.fromScale(0, 0.065), UDim2.fromScale(0.11, 0.13))
	local battleRow = {
		{ name = "Go", text = "GO", width = 0.08, palette = PALETTES.SpeedNormal },
		{ name = "Boss", text = "BOSS", width = 0.08, palette = CRIMSON },
		{ name = "Energy", text = "FULL ENERGY", width = 0.13, palette = PALETTES.AutoOn },
		{ name = "ClearWave", text = "CLEAR WAVE", width = 0.13, palette = PALETTES.PauseIdle },
		{ name = "Unkillable", text = "UNKILLABLE: OFF", width = 0.16 },
		{ name = "TestLab", text = "TEST LAB", width = 0.11, palette = PALETTES.Summon },
		{ name = "SecretBoss", text = "SECRET BOSS", width = 0.13, palette = CRIMSON },
	}
	local battleHolder = Instance.new("Frame")
	battleHolder.Name = "BattleRow"
	battleHolder.BackgroundTransparency = 1
	battleHolder.Position = UDim2.fromScale(0.11 + GAP, 0.065)
	battleHolder.Size = UDim2.fromScale(1 - 0.11 - GAP, 0.13)
	battleHolder.ZIndex = 5
	battleHolder.Parent = tools
	-- The row's widths are shares of the panel; the holder is a bit narrower.
	local holderShare = 1 - 0.11 - GAP
	for _, spec in battleRow do
		spec.width /= holderShare
	end
	local battleButtons = buttonRow(battleHolder, 0, 1, battleRow)
	local goButton, bossButton, energyButton, clearButton, unkillableButton, labButton =
		battleButtons[1], battleButtons[2], battleButtons[3], battleButtons[4], battleButtons[5], battleButtons[6]

	sectionTitle("STATUS EFFECTS: PICK WHO, THEN AN EFFECT", 0.24, tools)
	local targetWidth = (1 - 7 * GAP) / 8
	local targetButtons = buttonRow(tools, 0.305, 0.12, {
		{ name = "Heroes", text = "ALL HEROES", width = targetWidth },
		{ name = "Enemies", text = "ALL ENEMIES", width = targetWidth },
		{ name = "FrontEnemy", text = "FRONT ENEMY", width = targetWidth },
		{ name = "Hero1", text = "HERO 1", width = targetWidth },
		{ name = "Hero2", text = "HERO 2", width = targetWidth },
		{ name = "Hero3", text = "HERO 3", width = targetWidth },
		{ name = "Hero4", text = "HERO 4", width = targetWidth },
		{ name = "ClearAll", text = "CLEAR ALL", width = targetWidth, palette = CRIMSON },
	})

	-- The effects, in the order their icons show (debuffs first).
	local cellWidth = (1 - (EFFECT_COLUMNS - 1) * GAP) / EFFECT_COLUMNS
	local cellHeight = 0.15
	local rowGap = 0.02
	for index, effect in StatusEffects.ORDER do
		local column = (index - 1) % EFFECT_COLUMNS
		local row = (index - 1) // EFFECT_COLUMNS
		local button = buildEffectButton(
			effect,
			UDim2.fromScale(column * (cellWidth + GAP), 0.455 + row * (cellHeight + rowGap)),
			UDim2.fromScale(cellWidth, cellHeight),
			tools
		)
		button.Activated:Connect(function()
			local target = panel.target
			if typeof(target) == "number" then
				local id = panel.heroIds[target]
				if id == nil then
					SoundPlayer.play("ui_error")
					showMessage(panel, "THAT HERO ISN'T IN THE BATTLE", false)
					return
				end
				SoundPlayer.play("ui_click")
				callbacks.onCommand("Status", effect, id)
			else
				SoundPlayer.play("ui_click")
				callbacks.onCommand("Status", effect, target)
			end
		end)
	end

	-- Pages of their own over the battle shortcuts, one after the other on this button: the shared World Boss, then
	-- the arena.
	local switch = SuperheroTheme.arcadeButton({
		name = "WorldTools",
		text = "WORLD BOSS",
		position = UDim2.fromScale(0.58, 0.01),
		size = UDim2.fromScale(0.2, 0.11),
		parent = content,
		palette = PALETTES.SpeedNormal,
		zIndex = 6,
	})
	local studio = RunService:IsStudio()
	-- `live`: it changes something for everyone playing, so outside Studio it asks to be tapped twice.
	type Tool = { name: string, text: string, command: string, value: any, live: boolean?, studio: boolean? }
	local armed: ArcadeButton? = nil
	local armedText = ""
	local function disarm()
		if armed then
			armed.setText(armedText)
		end
		armed = nil
	end
	local function toolPage(name: string, title: string, actions: { Tool }): Frame
		local page = Instance.new("Frame")
		page.Name = name
		page.Active = true
		page.Visible = false
		page.BackgroundColor3 = COLORS.Inset
		page.Size = UDim2.fromScale(1, 1)
		page.ZIndex = 15
		page.Parent = tools
		sectionTitle(title, 0.08, page)
		for i, spec in actions do
			if spec.studio and not studio then
				continue
			end
			local button = SuperheroTheme.arcadeButton({
				name = spec.name,
				text = spec.text,
				position = UDim2.fromScale(0.035 + (i - 1) % 3 * 0.32, 0.225 + ((i - 1) // 3) * 0.32),
				size = UDim2.fromScale(0.29, 0.22),
				parent = page,
				palette = if spec.live then CRIMSON else PALETTES.Summon,
				zIndex = 6,
			})
			button.root.Activated:Connect(function()
				if not panel.on then
					return
				end
				if not studio and spec.live and armed ~= button then
					disarm()
					armed, armedText = button, spec.text
					button.setText("CONFIRM LIVE")
					task.delay(4, function()
						if armed == button then
							disarm()
						end
					end)
					return
				end
				disarm()
				callbacks.onCommand(spec.command, spec.value)
			end)
		end
		return page
	end
	local pages = {
		toolPage(
			"WorldBoss",
			if studio then "WORLD BOSS   /   STUDIO TEST" else "WORLD BOSS   /   AFFECTS ALL LIVE SERVERS",
			{
				{ name = "Bags", text = "+10 EACH BAG", command = "WorldBossBags", value = 10 },
				{ name = "Damage", text = "+1B DAMAGE", command = "WorldBossDamage", value = 1000000000, live = true },
				{ name = "Fell", text = "DEFEAT BOSS", command = "WorldBossEnd", value = "Fell", live = true },
				{ name = "Escape", text = "ESCAPE", command = "WorldBossEnd", value = "Escaped", live = true },
				{
					name = "Next",
					text = "NEXT BOSS",
					command = "WorldBossNext",
					value = nil,
					live = true,
					studio = true,
				},
			}
		),
		toolPage("Arena", "ARENA   /   YOUR SAVE", {
			{ name = "Tickets", text = "FILL TICKETS", command = "ArenaTickets", value = nil },
			{ name = "Points", text = "+300 POINTS", command = "ArenaPoints", value = 300 },
			{ name = "Tokens", text = "+5,000 TOKENS", command = "ArenaTokens", value = nil },
			{ name = "Held", text = "ATTACK ME: HOLD", command = "ArenaAttack", value = true },
			{ name = "Lost", text = "ATTACK ME: LOSE", command = "ArenaAttack", value = false },
			{ name = "Skip", text = "NEXT WEEK", command = "ArenaSkip", value = 7, live = true, studio = true },
		}),
	}
	local names = { "WORLD BOSS", "ARENA", "BATTLE" }
	-- 0: the battle shortcuts.
	local shownPage = 0
	switch.root.Activated:Connect(function()
		disarm()
		shownPage = (shownPage + 1) % (#pages + 1)
		for index, page in pages do
			page.Visible = index == shownPage
		end
		switch.setText(names[shownPage + 1])
	end)
	modal.shade:GetPropertyChangedSignal("Visible"):Connect(disarm)

	-- Covers the tools while admin mode is off, and catches their clicks.
	local locked = Instance.new("TextButton")
	locked.Name = "Locked"
	locked.Text = ""
	locked.AutoButtonColor = false
	locked.BackgroundColor3 = COLORS.Ink
	locked.BackgroundTransparency = 0.3
	locked.BorderSizePixel = 0
	locked.Position = UDim2.fromScale(-0.01, -0.01)
	locked.Size = UDim2.fromScale(1.02, 1.02)
	locked.ZIndex = 20
	locked.Parent = tools
	SuperheroTheme.corner(locked, 6)
	-- The notice on a plate of its own, so it reads over the buttons.
	local plate = Instance.new("Frame")
	plate.Name = "WhyPlate"
	plate.BackgroundColor3 = COLORS.Ink
	plate.BackgroundTransparency = 0.08
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromScale(0.15, 0.2)
	plate.Size = UDim2.fromScale(0.7, 0.11)
	plate.ZIndex = 21
	plate.Parent = locked
	SuperheroTheme.corner(plate, 4)
	SuperheroTheme.stroke(plate, COLORS.Gold, 2)
	SuperheroTheme.text(
		"Why",
		"TURN ADMIN MODE ON TO USE THESE TOOLS",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.16),
		UDim2.fromScale(0.94, 0.68),
		plate,
		{ strokeThickness = 2, zIndex = 22 }
	)

	local footer = SuperheroTheme.text(
		"Footer",
		DEFAULT_FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0.02, 0.945),
		UDim2.fromScale(0.96, 0.05),
		content,
		{ strokeThickness = 1.4, zIndex = 6 }
	)

	panel = {
		callbacks = callbacks,
		modal = modal,
		on = false,
		unkillable = false,
		target = "Enemies",
		heroIds = {},
		modeButton = modeButton,
		unkillableButton = unkillableButton,
		targetButtons = {
			Heroes = targetButtons[1],
			Enemies = targetButtons[2],
			FrontEnemy = targetButtons[3],
		},
		heroButtons = { targetButtons[4], targetButtons[5], targetButtons[6], targetButtons[7] },
		locked = locked,
		footer = footer,
		messageVersion = 0,
		shown = showTab,
		hidden = give.hidden,
	}
	showTarget(panel)

	modeButton.root.Activated:Connect(function()
		SoundPlayer.play(if panel.on then "ui_toggle_off" else "ui_toggle_on")
		callbacks.onCommand("SetMode", not panel.on)
	end)
	maxButton.root.Activated:Connect(function()
		SoundPlayer.play("prog_level_up")
		callbacks.onCommand("MaxAll")
	end)
	local function goToWave()
		local wave = tonumber(waveBox.Text)
		if wave == nil or wave < 1 then
			SoundPlayer.play("ui_error")
			showMessage(panel, "TYPE A WAVE NUMBER FIRST", false)
			return
		end
		SoundPlayer.play("ui_click")
		callbacks.onCommand("Wave", wave)
	end
	goButton.root.Activated:Connect(goToWave)
	waveBox.FocusLost:Connect(function(enterPressed: boolean)
		if enterPressed then
			goToWave()
		end
	end)
	bossButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		callbacks.onCommand("Boss")
	end)
	battleButtons[7].root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		callbacks.onCommand("SecretBoss")
	end)
	energyButton.root.Activated:Connect(function()
		SoundPlayer.play("battle_ult_ready")
		callbacks.onCommand("Energy")
	end)
	clearButton.root.Activated:Connect(function()
		SoundPlayer.play("battle_wave_clear")
		callbacks.onCommand("ClearWave")
	end)
	unkillableButton.root.Activated:Connect(function()
		SoundPlayer.play(if panel.unkillable then "ui_toggle_off" else "ui_toggle_on")
		callbacks.onCommand("Unkillable", not panel.unkillable)
	end)
	labButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		AdminPanel.close(panel)
		callbacks.onTestLab()
	end)
	for key, button in panel.targetButtons do
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_filter")
			panel.target = key :: Target
			showTarget(panel)
		end)
	end
	for slot, button in panel.heroButtons do
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_filter")
			panel.target = slot
			showTarget(panel)
		end)
	end
	targetButtons[8].root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		callbacks.onCommand("ClearStatuses")
	end)

	local function closePanel()
		AdminPanel.close(panel)
	end
	modal.closeButton.root.Activated:Connect(closePanel)
	modal.shade.Activated:Connect(closePanel)

	return panel
end

function AdminPanel.open(panel: AdminPanel)
	panel.modal.shade.Visible = true
	panel.shown()
	panel.modal.panelScale.Scale = 0.92
	TweenService:Create(panel.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function AdminPanel.close(panel: AdminPanel)
	if not panel.modal.shade.Visible then
		return
	end
	panel.modal.shade.Visible = false
	panel.hidden()
	SoundPlayer.play("ui_modal_close")
	panel.callbacks.onClose()
end

function AdminPanel.isOpen(panel: AdminPanel): boolean
	return panel.modal.shade.Visible
end

-- What the server says admin mode is: on or off, and whether the heroes are unkillable.
function AdminPanel.setState(panel: AdminPanel, state: { on: boolean, unkillable: boolean })
	panel.on = state.on == true
	panel.unkillable = state.unkillable == true
	panel.modeButton.setText(if panel.on then "ADMIN MODE: ON" else "ADMIN MODE: OFF")
	panel.modeButton.setPalette(if panel.on then PALETTES.AutoOn else IDLE)
	panel.unkillableButton.setText(if panel.unkillable then "UNKILLABLE: ON" else "UNKILLABLE: OFF")
	panel.unkillableButton.setPalette(if panel.unkillable then PALETTES.AutoOn else IDLE)
	panel.locked.Visible = not panel.on
end

-- The team in the battle (a snapshot's heroes): the hero buttons show their names.
function AdminPanel.setTeam(panel: AdminPanel, heroes: { FighterInfo })
	table.clear(panel.heroIds)
	for _, info in heroes do
		panel.heroIds[info.slot] = info.id
	end
	for slot, button in panel.heroButtons do
		local id = panel.heroIds[slot]
		local hero = nil
		for _, info in heroes do
			if info.id == id then
				hero = HeroDefinitions[info.defId]
			end
		end
		button.root.Visible = hero ~= nil
		button.setText(if hero then string.upper(hero.name) else `HERO {slot}`)
	end
	if typeof(panel.target) == "number" and panel.heroIds[panel.target] == nil then
		panel.target = "Enemies"
		showTarget(panel)
	end
end

-- The server's answer to a command.
function AdminPanel.message(panel: AdminPanel, text: string, ok: boolean)
	if not ok then
		SoundPlayer.play("ui_error")
	end
	showMessage(panel, text, ok)
end

return AdminPanel
