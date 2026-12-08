--!strict
-- The player's own numbers on the battle screen, from their save: level and XP bar (top left), team
-- power (under the HEROES button, which HeroesMenu puts under the level panel), gems (top right)
-- and best wave (next to the wave panel). When a cleared wave pays out, the gems
-- it gave pop up over the counter, and a level up flashes LEVEL UP!. The server sends the numbers
-- (PlayerData remote); this only shows them. Hidden until the save has loaded.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)

type PlayerView = PlayerDataTypes.PlayerView
type WaveRewards = PlayerDataTypes.WaveRewards

local PANEL_COLOR = Color3.fromRGB(52, 30, 90)
local TRACK_COLOR = Color3.fromRGB(16, 10, 28)
local GOLD = Color3.fromRGB(240, 196, 70)
local XP_COLOR = Color3.fromRGB(90, 230, 170)
local GEM_COLOR = Color3.fromRGB(90, 220, 255)
local GEM_EDGE_COLOR = Color3.fromRGB(20, 70, 120)
local BEST_COLOR = Color3.fromRGB(235, 225, 255)

-- Seconds the "+gems" pop-up rises and fades, and how far it rises (canvas heights).
local POPUP_TIME = 1.1
local POPUP_RISE = 0.05
local LEVEL_UP_TIME = 1.6

export type PlayerHud = {
	layer: Frame,
	levelPanel: Frame,
	levelLabel: TextLabel,
	xpFill: Frame,
	gemsPanel: Frame,
	gemsLabel: TextLabel,
	bestLabel: TextLabel,
	powerLabel: TextLabel,
}

local PlayerHud = {}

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

local function stroke(parent: Instance, color: Color3, thickness: number)
	local made = Instance.new("UIStroke")
	made.Color = color
	made.Thickness = thickness
	made.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	made.Parent = parent
end

-- Top left: LV n, and the XP bar toward the next level under it.
local function buildLevelPanel(layer: Frame): (Frame, TextLabel, Frame)
	local panel = frame("LevelPanel", PANEL_COLOR, UDim2.fromScale(0.015, 0.03), UDim2.fromScale(0.19, 0.075), layer)
	panel.Visible = false
	stroke(panel, GOLD, 3)
	local level = label("Level", "LV 1", GOLD, panel)
	level.Position = UDim2.fromScale(0.05, 0.1)
	level.Size = UDim2.fromScale(0.9, 0.45)
	level.TextXAlignment = Enum.TextXAlignment.Left
	local track = frame("Xp", TRACK_COLOR, UDim2.fromScale(0.05, 0.62), UDim2.fromScale(0.9, 0.22), panel)
	stroke(track, Color3.new(0, 0, 0), 1)
	local fill = frame("Fill", XP_COLOR, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), track)
	return panel, level, fill
end

-- Top right: a gem and the count.
local function buildGemsPanel(layer: Frame): (Frame, TextLabel)
	local panel = frame("GemsPanel", PANEL_COLOR, UDim2.fromScale(0.985, 0.03), UDim2.fromScale(0.15, 0.075), layer)
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Visible = false
	stroke(panel, GOLD, 3)
	-- The gem: a square turned on its corner.
	local gem = frame("Gem", GEM_COLOR, UDim2.fromScale(0.14, 0.5), UDim2.fromScale(0.45, 0.45), panel)
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.Rotation = 45
	gem.SizeConstraint = Enum.SizeConstraint.RelativeYY
	stroke(gem, GEM_EDGE_COLOR, 2)
	local count = label("Count", "0", Color3.new(1, 1, 1), panel)
	count.Position = UDim2.fromScale(0.3, 0.15)
	count.Size = UDim2.fromScale(0.64, 0.7)
	count.TextXAlignment = Enum.TextXAlignment.Right
	return panel, count
end

function PlayerHud.create(layer: Frame): PlayerHud
	local levelPanel, levelLabel, xpFill = buildLevelPanel(layer)
	local gemsPanel, gemsLabel = buildGemsPanel(layer)
	-- Right of the wave panel (BattleHud), which spans 0.4 to 0.6 of the width.
	local best = label("BestWave", "", BEST_COLOR, layer)
	best.AnchorPoint = Vector2.new(0, 0.5)
	best.Position = UDim2.fromScale(0.61, 0.0675)
	best.Size = UDim2.fromScale(0.12, 0.034)
	best.TextXAlignment = Enum.TextXAlignment.Left
	best.Visible = false
	local power = label("TeamPower", "", GOLD, layer)
	power.Position = UDim2.fromScale(0.015, 0.195)
	power.Size = UDim2.fromScale(0.19, 0.032)
	power.TextXAlignment = Enum.TextXAlignment.Left
	power.Visible = false
	return {
		layer = layer,
		levelPanel = levelPanel,
		levelLabel = levelLabel,
		xpFill = xpFill,
		gemsPanel = gemsPanel,
		gemsLabel = gemsLabel,
		bestLabel = best,
		powerLabel = power,
	}
end

-- Text that pops up at `position`, rises and fades.
local function popUp(hud: PlayerHud, text: string, color: Color3, position: UDim2, size: UDim2, duration: number)
	local pop = label("PopUp", text, color, hud.layer)
	pop.AnchorPoint = Vector2.new(0.5, 0)
	pop.Position = position
	pop.Size = size
	pop.ZIndex = 5
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(duration, Enum.EasingStyle.Quad), {
		Position = position - UDim2.fromScale(0, POPUP_RISE),
	}):Play()
	local fade =
		TweenInfo.new(duration * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration * 0.6)
	TweenService:Create(pop, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(duration, pop.Destroy, pop)
end

-- Shows the player's numbers. `rewards` is what a wave just gave, for the pop-ups.
function PlayerHud.show(hud: PlayerHud, view: PlayerView, rewards: WaveRewards?)
	hud.levelPanel.Visible = true
	hud.gemsPanel.Visible = true
	hud.bestLabel.Visible = view.bestWave > 0
	hud.levelLabel.Text = `LV {view.level}`
	hud.gemsLabel.Text = tostring(view.gems)
	hud.bestLabel.Text = `BEST {view.bestWave}`
	hud.powerLabel.Visible = true
	hud.powerLabel.Text = `POWER {HeroStats.teamPower(view.team, view.heroes)}`
	local share = math.clamp(view.xp / math.max(view.xpToNext, 1), 0, 1)
	TweenService:Create(hud.xpFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(share, 1) }):Play()

	if rewards == nil then
		return
	end
	if rewards.gems > 0 then
		-- Under the counter, rising over it.
		popUp(hud, `+{rewards.gems}`, GEM_COLOR, UDim2.fromScale(0.93, 0.11), UDim2.fromScale(0.1, 0.04), POPUP_TIME)
	end
	if rewards.levelsGained > 0 then
		popUp(hud, "LEVEL UP!", GOLD, UDim2.fromScale(0.105, 0.11), UDim2.fromScale(0.18, 0.05), LEVEL_UP_TIME)
	end
end

return PlayerHud
