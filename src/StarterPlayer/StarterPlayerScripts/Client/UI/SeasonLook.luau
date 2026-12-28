--!strict
-- A VIP season's border or crown, or a champion's crown (VipSeason, tools/ui/make_season_looks.py), in an ImageLabel.
-- The animated ones all move in step.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)

local SHEETS, CHAMPIONS = UiIcons.Seasons, UiIcons.ChampionCrowns
-- The animated ones' frames in the order they show: the light crosses once, then only the sparks go on for a while.
local ORDER = { 1, 2, 3, 4, 5, 6, 7, 8, 1, 8, 7, 8, 1, 8, 7, 8, 1, 8 }
local FRAMES_PER_SECOND = 8

local SeasonLook = {}

-- The labels that move, with each one's frames in its sheet.
local moving: { [ImageLabel]: { Vector2 } } = {}
local shownStep = -1
local connection: RBXScriptConnection? = nil

local function step()
	local now = math.floor(os.clock() * FRAMES_PER_SECOND)
	if now == shownStep then
		return
	end
	shownStep = now
	local frame = ORDER[now % #ORDER + 1]
	for label, offsets in moving do
		if label.Parent then
			label.ImageRectOffset = offsets[frame]
		else
			moving[label] = nil
		end
	end
	if next(moving) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- Stops moving a label that shows something else now.
function SeasonLook.clear(label: ImageLabel)
	moving[label] = nil
end

-- Shows look `id` in `label`. Returns false, and changes nothing, if it isn't one with a picture.
function SeasonLook.show(label: ImageLabel, id: number): boolean
	local kind, season = VipSeason.lookOf(id)
	if kind == nil or kind.slot == "title" then
		return false
	end
	SeasonLook.clear(label)
	if kind.place then
		label.Image = CHAMPIONS.image
		label.ImageRectSize = CHAMPIONS.cell
		label.ImageRectOffset = Vector2.new((kind.place - 1) * CHAMPIONS.cell.X, 0)
		return true
	end
	local cell = if kind.slot == "border" then SHEETS.border else SHEETS.crown
	local down = if kind.slot == "border" then SHEETS.bordersAt else 0
	local function offset(index: number): Vector2
		return Vector2.new(index % SHEETS.columns * cell.X, down + index // SHEETS.columns * cell.Y)
	end
	label.Image = SHEETS.images[VipSeason.themeIndex(season)]
	label.ImageRectSize = cell
	label.ImageRectOffset = offset(if kind.animated then 1 else 0)
	if kind.animated then
		local offsets: { Vector2 } = {}
		for frame = 1, SHEETS.frames do
			offsets[frame] = offset(frame)
		end
		moving[label] = offsets
		connection = connection or RunService.Heartbeat:Connect(step)
	end
	return true
end

return SeasonLook
