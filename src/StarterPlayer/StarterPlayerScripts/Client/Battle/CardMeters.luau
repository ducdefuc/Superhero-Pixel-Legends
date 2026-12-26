--!strict
-- The battle HUD and the duel roster use the same meter treatment and HP thresholds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local COLORS = SuperheroTheme.COLORS
local CardMeters = {}
-- Bars smaller than this, in pixels (phones), get bigger text; narrower ones show the HP left without the
-- most it can be, which the bar shows anyway.
local SMALL_HEIGHT, SMALL_WIDTH = 12, 84
-- Recessed gauges. The markings stay fixed on the glass as the fill moves.
function CardMeters.finish(meter: SuperheroTheme.Meter, energy: boolean)
	local track = meter.track
	local label = meter.label
	if label then
		-- On a phone the bar is under 10 pixels tall, so there the text gets all of it.
		local function fit()
			local small = track.AbsoluteSize.Y < SMALL_HEIGHT
			label.Position = if small then UDim2.fromScale(0.02, 0) else UDim2.fromScale(0.06, 0.065)
			label.Size = if small then UDim2.fromScale(0.96, 1) else UDim2.fromScale(0.88, 0.76)
		end
		track:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
	end
	track.BackgroundColor3 = COLORS.White
	SuperheroTheme.triGradient(track, COLORS.Ink, COLORS.SteelDeep, COLORS.Inset)
	meter.gleam.Size = UDim2.fromScale(1, 0.22)
	meter.gleam.BackgroundTransparency = 0.64

	local function band(parent: Frame, name: string, color: Color3, transparency: number): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = transparency
		frame.BorderSizePixel = 0
		frame.ZIndex = 3
		frame.Parent = parent
		return frame
	end

	local shadow = band(meter.fill, "LowerEdge", COLORS.Ink, 0.69)
	shadow.Position = UDim2.fromScale(0, 0.74)
	shadow.Size = UDim2.fromScale(1, 0.26)
	local edge = band(meter.fill, "ChargeEdge", COLORS.White, 0.34)
	edge.AnchorPoint = Vector2.new(1, 0)
	edge.Position = UDim2.fromScale(1, 0)
	edge.Size = UDim2.new(0, 2, 1, 0)

	local divisions = if energy then 10 else 4
	for i = 1, divisions - 1 do
		local mark = band(track, "Tick", COLORS.Ink, if energy then 0.73 else 0.45)
		mark.AnchorPoint = Vector2.new(0.5, 0)
		mark.Position = UDim2.fromScale(i / divisions, if energy then -0.2 else 0)
		mark.Size = if energy then UDim2.fromScale(0.022, 1.4) else UDim2.new(0, 2, 0.26, 0)
		mark.Rotation = if energy then 22 else 0
	end
	local rail = SuperheroTheme.cardBevel(track, UiIcons.Slices.Raid.Steel, 4, 0.2)
	rail.Position = UDim2.new()
	rail.Size = UDim2.fromScale(1, 1)
	rail.ImageColor3 = if energy then COLORS.CyanLight else COLORS.SteelLight
end

function CardMeters.health(meter: SuperheroTheme.Meter, hp: number, maxHp: number, duration: number?)
	-- HP bar with dynamic thresholds + live numbers
	local hpShare = math.clamp(hp / math.max(maxHp, 1), 0, 1)
	if hpShare <= 0.25 then
		meter.setFillColor(COLORS.CrimsonLight, COLORS.Crimson)
	elseif hpShare <= 0.5 then
		meter.setFillColor(COLORS.AmberLight, COLORS.Amber)
	else
		meter.setFillColor(COLORS.EmeraldLight, COLORS.Emerald)
	end
	meter.setValue(hpShare, duration)
	if meter.label then
		local left = SuperheroTheme.withCommas(math.max(hp, 0))
		local width = meter.track.AbsoluteSize.X
		meter.label.Text = if width > 0 and width < SMALL_WIDTH
			then left
			else `{left} / {SuperheroTheme.withCommas(maxHp)}`
	end
end

function CardMeters.ultimate(
	meter: SuperheroTheme.Meter,
	energy: number,
	mode: "Duel" | "Idle" | "Ready" | "Requested",
	instant: boolean?
)
	-- AUTO duels show the live charge. The regular HUD also accounts for
	-- whether a hero is controllable and whether a cast has been requested.
	local energyShare = math.clamp(energy / BattleConfig.ENERGY_MAX, 0, 1)
	if mode == "Ready" or mode == "Requested" or (mode == "Duel" and energy >= BattleConfig.ENERGY_MAX) then
		meter.setFillColor(COLORS.GoldLight, Color3.fromRGB(242, 126, 22))
		meter.setValue(1, if instant then nil else 0.12)
		if meter.label then
			local reserve = energy - BattleConfig.ENERGY_MAX
			meter.label.Text = if mode == "Requested" then "GO!" elseif reserve > 0 then `READY +{reserve}` else "READY!"
			meter.label.TextColor3 = COLORS.White
		end
	else
		meter.setFillColor(COLORS.CyanLight, COLORS.Cyan)
		meter.setValue(energyShare, if instant then nil else 0.15)
		if meter.label then
			meter.label.Text = if mode == "Duel" then `ULT {energy} / {BattleConfig.ENERGY_MAX}` else ""
		end
	end
end
return CardMeters
