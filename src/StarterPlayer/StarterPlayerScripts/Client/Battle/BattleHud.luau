--!strict
-- Everything on the battle screen that isn't the fight itself: the wave panel with the boss
-- countdown (top middle), the boss's HP bar under it, and the bar along the bottom with the four
-- hero cards (level, HP, energy, READY: tap to fire the ultimate), the AUTO button and the speed
-- button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local BattleLayout = require(script.Parent.BattleLayout)

type FighterInfo = BattleTypes.FighterInfo

local PANEL_COLOR = Color3.fromRGB(52, 30, 90)
local BAR_COLOR = Color3.fromRGB(28, 18, 50)
local CARD_COLOR = Color3.fromRGB(40, 28, 70)
local CARD_DOWN_COLOR = Color3.fromRGB(45, 42, 52)
local TRACK_COLOR = Color3.fromRGB(16, 10, 28)
local GOLD = Color3.fromRGB(240, 196, 70)
local HP_COLOR = Color3.fromRGB(80, 220, 100)
local BOSS_HP_COLOR = Color3.fromRGB(230, 70, 70)
local ENERGY_COLOR = Color3.fromRGB(80, 180, 255)
local BOSS_WARNING_COLOR = Color3.fromRGB(255, 120, 90)
local DOWN_ICON_COLOR = Color3.fromRGB(90, 90, 100)
local OFF_COLOR = Color3.fromRGB(150, 140, 170)

-- Card bar layout, in canvas fractions.
local CARD_WIDTH = 0.17
local CARD_GAP = 0.012
local CARD_LEFT = 0.015
local CARD_HEIGHT_SHARE = 0.84
-- READY pulses this many times a second.
local READY_PULSE = 2.5

export type Callbacks = {
	-- The player tapped a charged hero's card.
	onUltimate: (fighterId: number) -> (),
	onAuto: () -> (),
	onSpeed: () -> (),
}

type Card = {
	fighterId: number,
	button: TextButton,
	stroke: UIStroke,
	icon: ImageLabel,
	hpFill: Frame,
	energyFill: Frame,
	ready: TextLabel,
	color: Color3,
	hp: number,
	maxHp: number,
	energy: number,
	alive: boolean,
	-- Tapped while charged: shows GO! until the ultimate fires.
	requested: boolean,
}

export type Hud = {
	callbacks: Callbacks,
	waveLabel: TextLabel,
	bossLine: TextLabel,
	bossPanel: Frame,
	bossIcon: ImageLabel,
	bossName: TextLabel,
	bossFill: Frame,
	bossId: number?,
	bar: Frame,
	cards: { Card },
	autoButton: TextButton,
	speedButton: TextButton,
}

local BattleHud = {}

local function frame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.Parent = parent
	return made
end

local function label(name: string, text: string, color: Color3, parent: Instance): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Font = Enum.Font.Arcade
	made.Text = text
	made.TextScaled = true
	made.TextColor3 = color
	made.TextStrokeColor3 = Color3.new(0, 0, 0)
	made.TextStrokeTransparency = 0
	made.Parent = parent
	return made
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local made = Instance.new("UIStroke")
	made.Color = color
	made.Thickness = thickness
	made.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	made.Parent = parent
	return made
end

local function corner(parent: Instance, radius: number)
	local made = Instance.new("UICorner")
	made.CornerRadius = UDim.new(radius, 0)
	made.Parent = parent
end

-- A bar (track plus fill) inside parent; returns the fill.
local function meter(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	local track = frame(name, TRACK_COLOR, position, size, parent)
	stroke(track, Color3.new(0, 0, 0), 1)
	return frame("Fill", color, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), track)
end

local function button(name: string, text: string, position: UDim2, size: UDim2, parent: Instance): TextButton
	local made = Instance.new("TextButton")
	made.Name = name
	made.AutoButtonColor = true
	made.BackgroundColor3 = CARD_COLOR
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.Font = Enum.Font.Arcade
	made.Text = text
	made.TextScaled = true
	made.TextColor3 = OFF_COLOR
	made.Parent = parent
	corner(made, 0.15)
	stroke(made, GOLD, 3)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.2, 0)
	padding.PaddingBottom = UDim.new(0.2, 0)
	padding.PaddingLeft = UDim.new(0.1, 0)
	padding.PaddingRight = UDim.new(0.1, 0)
	padding.Parent = made
	return made
end

local function buildWavePanel(hud: Frame): (TextLabel, TextLabel)
	local panel = frame("WavePanel", PANEL_COLOR, UDim2.fromScale(0.5, 0.03), UDim2.fromScale(0.2, 0.075), hud)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	stroke(panel, GOLD, 3)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.15, 0)
	padding.PaddingBottom = UDim.new(0.15, 0)
	padding.Parent = panel
	local waveLabel = label("WaveLabel", "WAVE", GOLD, panel)
	waveLabel.Size = UDim2.fromScale(1, 1)
	waveLabel.TextStrokeTransparency = 1

	local bossLine = label("BossLine", "", BOSS_WARNING_COLOR, hud)
	bossLine.AnchorPoint = Vector2.new(0.5, 0)
	bossLine.Position = UDim2.fromScale(0.5, 0.115)
	bossLine.Size = UDim2.fromScale(0.2, 0.032)
	return waveLabel, bossLine
end

local function buildBossBar(hud: Frame): (Frame, ImageLabel, TextLabel, Frame)
	local panel = frame("BossBar", PANEL_COLOR, UDim2.fromScale(0.5, 0.16), UDim2.fromScale(0.44, 0.07), hud)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Visible = false
	stroke(panel, GOLD, 3)

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0.01, 0.5)
	icon.Size = UDim2.fromScale(0.12, 1.4)
	icon.ZIndex = 2
	icon.Parent = panel
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = icon

	local name = label("BossName", "", Color3.new(1, 1, 1), panel)
	name.Position = UDim2.fromScale(0.15, 0.06)
	name.Size = UDim2.fromScale(0.5, 0.4)
	name.TextXAlignment = Enum.TextXAlignment.Left

	local fill = meter("Hp", BOSS_HP_COLOR, UDim2.fromScale(0.15, 0.52), UDim2.fromScale(0.82, 0.34), panel)
	return panel, icon, name, fill
end

local function buildCard(slot: number, bar: Frame): Card
	local x = CARD_LEFT + (slot - 1) * (CARD_WIDTH + CARD_GAP)
	local cardButton = Instance.new("TextButton")
	cardButton.Name = `Card{slot}`
	cardButton.Text = ""
	cardButton.AutoButtonColor = false
	cardButton.AnchorPoint = Vector2.new(0, 0.5)
	cardButton.Position = UDim2.fromScale(x, 0.5)
	cardButton.Size = UDim2.fromScale(CARD_WIDTH, CARD_HEIGHT_SHARE)
	cardButton.BackgroundColor3 = CARD_COLOR
	cardButton.BorderSizePixel = 0
	cardButton.Visible = false
	cardButton.Parent = bar
	corner(cardButton, 0.1)
	local edge = stroke(cardButton, OFF_COLOR, 3)

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0.03, 0.5)
	icon.Size = UDim2.fromScale(0.42, 0.86)
	icon.Parent = cardButton
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = icon

	local level = label("Level", "", GOLD, cardButton)
	level.Position = UDim2.fromScale(0.03, 0.7)
	level.Size = UDim2.fromScale(0.42, 0.24)
	level.ZIndex = 2

	local name = label("Name", "", Color3.new(1, 1, 1), cardButton)
	name.Position = UDim2.fromScale(0.47, 0.08)
	name.Size = UDim2.fromScale(0.5, 0.24)
	name.TextXAlignment = Enum.TextXAlignment.Left

	local hpFill = meter("Hp", HP_COLOR, UDim2.fromScale(0.47, 0.42), UDim2.fromScale(0.49, 0.15), cardButton)
	local energyFill =
		meter("Energy", ENERGY_COLOR, UDim2.fromScale(0.47, 0.67), UDim2.fromScale(0.49, 0.15), cardButton)

	local ready = label("Ready", "READY!", GOLD, cardButton)
	ready.AnchorPoint = Vector2.new(0.5, 0.5)
	ready.Position = UDim2.fromScale(0.715, 0.72)
	ready.Size = UDim2.fromScale(0.54, 0.36)
	ready.ZIndex = 3
	ready.Visible = false
	local pulse = Instance.new("UIScale")
	pulse.Name = "Pulse"
	pulse.Parent = ready

	return {
		fighterId = 0,
		button = cardButton,
		stroke = edge,
		icon = icon,
		hpFill = hpFill,
		energyFill = energyFill,
		ready = ready,
		color = OFF_COLOR,
		hp = 0,
		maxHp = 1,
		energy = 0,
		alive = false,
		requested = false,
	}
end

function BattleHud.create(layer: Frame, callbacks: Callbacks): Hud
	local waveLabel, bossLine = buildWavePanel(layer)
	local bossPanel, bossIcon, bossName, bossFill = buildBossBar(layer)

	local bar = frame(
		"CardBar",
		BAR_COLOR,
		UDim2.fromScale(0, 1 - BattleLayout.CARD_BAR_HEIGHT),
		UDim2.fromScale(1, BattleLayout.CARD_BAR_HEIGHT),
		layer
	)
	frame("Edge", GOLD, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.03), bar)

	local hud: Hud = {
		callbacks = callbacks,
		waveLabel = waveLabel,
		bossLine = bossLine,
		bossPanel = bossPanel,
		bossIcon = bossIcon,
		bossName = bossName,
		bossFill = bossFill,
		bossId = nil,
		bar = bar,
		cards = {},
		autoButton = button("Auto", "AUTO", UDim2.fromScale(0.76, 0.2), UDim2.fromScale(0.1, 0.6), bar),
		speedButton = button("Speed", "1x", UDim2.fromScale(0.875, 0.2), UDim2.fromScale(0.105, 0.6), bar),
	}
	for slot = 1, #BattleConfig.HERO_HOME_X do
		local card = buildCard(slot, bar)
		card.button.Activated:Connect(function()
			if card.alive and card.energy >= BattleConfig.ENERGY_MAX and not card.requested then
				card.requested = true
				card.ready.Text = "GO!"
				callbacks.onUltimate(card.fighterId)
			end
		end)
		table.insert(hud.cards, card)
	end
	hud.autoButton.Activated:Connect(callbacks.onAuto)
	hud.speedButton.Activated:Connect(callbacks.onSpeed)
	return hud
end

function BattleHud.setWave(hud: Hud, wave: number)
	hud.waveLabel.Text = `WAVE {wave}`
	local toBoss = Waves.wavesToBoss(wave)
	hud.bossLine.Text = if toBoss == 0 then "BOSS WAVE!" else `BOSS IN {toBoss}`
end

local function cardFor(hud: Hud, fighterId: number): Card?
	for _, card in hud.cards do
		if card.fighterId == fighterId and card.button.Visible then
			return card
		end
	end
	return nil
end

local function refreshCard(card: Card)
	local charged = card.alive and card.energy >= BattleConfig.ENERGY_MAX
	if not charged then
		card.requested = false
	end
	card.button.BackgroundColor3 = if card.alive then CARD_COLOR else CARD_DOWN_COLOR
	card.icon.ImageColor3 = if card.alive then Color3.new(1, 1, 1) else DOWN_ICON_COLOR
	card.stroke.Color = if charged then GOLD elseif card.alive then card.color else OFF_COLOR
	card.stroke.Thickness = if charged then 5 else 3
	card.ready.Visible = charged
	card.ready.Text = if card.requested then "GO!" else "READY!"
	local energyShare = math.clamp(card.energy / BattleConfig.ENERGY_MAX, 0, 1)
	card.energyFill.BackgroundColor3 = if charged then GOLD else ENERGY_COLOR
	TweenService:Create(card.energyFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(energyShare, 1) }):Play()
	local hpShare = math.clamp(card.hp / card.maxHp, 0, 1)
	TweenService:Create(card.hpFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(hpShare, 1) }):Play()
end

-- Shows the team's cards (heroes from a snapshot, any order).
function BattleHud.loadTeam(hud: Hud, heroes: { FighterInfo })
	for _, card in hud.cards do
		card.button.Visible = false
	end
	for _, info in heroes do
		local card = hud.cards[info.slot]
		if card then
			local definition = HeroDefinitions[info.defId]
			local art = SpriteSheets.heroes[info.defId]
			card.fighterId = info.id
			card.color = definition.color
			card.hp = info.hp
			card.maxHp = info.maxHp
			card.energy = info.energy
			card.alive = info.hp > 0
			card.requested = false
			card.icon.Image = if art then art.icon.image else ""
			card.icon.BackgroundTransparency = if art and art.icon.image ~= "" then 1 else 0
			card.icon.BackgroundColor3 = definition.color
			local name = card.button:FindFirstChild("Name") :: TextLabel
			name.Text = string.upper(definition.name)
			local level = card.button:FindFirstChild("Level") :: TextLabel
			level.Text = if info.level then `LV {info.level}` else ""
			card.button.Visible = true
			refreshCard(card)
		end
	end
end

function BattleHud.setHeroHp(hud: Hud, fighterId: number, hp: number)
	local card = cardFor(hud, fighterId)
	if card then
		card.hp = hp
		refreshCard(card)
	end
end

function BattleHud.setHeroEnergy(hud: Hud, fighterId: number, energy: number)
	local card = cardFor(hud, fighterId)
	if card then
		card.energy = energy
		refreshCard(card)
	end
end

function BattleHud.setHeroAlive(hud: Hud, fighterId: number, alive: boolean)
	local card = cardFor(hud, fighterId)
	if card then
		card.alive = alive
		if not alive then
			card.hp = 0
		end
		refreshCard(card)
	end
end

-- Shows the boss bar for this boss, or hides it (nil).
function BattleHud.showBoss(hud: Hud, info: FighterInfo?)
	if info == nil then
		hud.bossId = nil
		hud.bossPanel.Visible = false
		return
	end
	local art = SpriteSheets.enemies[info.defId]
	hud.bossId = info.id
	hud.bossName.Text = string.upper(EnemyDefinitions[info.defId].name)
	hud.bossIcon.Image = if art then art.icon.image else ""
	hud.bossFill.Size = UDim2.fromScale(math.clamp(info.hp / info.maxHp, 0, 1), 1)
	hud.bossPanel.Visible = true
end

function BattleHud.setBossHp(hud: Hud, fighterId: number, hp: number, maxHp: number)
	if hud.bossId ~= fighterId then
		return
	end
	local goal = { Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1) }
	TweenService:Create(hud.bossFill, TweenInfo.new(0.15), goal):Play()
end

function BattleHud.setAuto(hud: Hud, on: boolean)
	hud.autoButton.BackgroundColor3 = if on then GOLD else CARD_COLOR
	hud.autoButton.TextColor3 = if on then PANEL_COLOR else OFF_COLOR
end

function BattleHud.setSpeed(hud: Hud, speed: number)
	hud.speedButton.Text = `{speed}x`
	hud.speedButton.BackgroundColor3 = if speed > 1 then GOLD else CARD_COLOR
	hud.speedButton.TextColor3 = if speed > 1 then PANEL_COLOR else OFF_COLOR
end

-- Pulses the READY labels. The battle screen calls this every frame.
function BattleHud.animate(hud: Hud, now: number)
	local scale = 1 + 0.12 * math.sin(now * READY_PULSE * math.pi * 2)
	for _, card in hud.cards do
		if card.ready.Visible then
			(card.ready:FindFirstChild("Pulse") :: UIScale).Scale = scale
		end
	end
end

return BattleHud
