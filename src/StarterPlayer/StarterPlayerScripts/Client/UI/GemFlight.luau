--!strict
-- Gems burst out of a reward and fly to the gems counter, clinking as they land: "WELCOME BACK!"
-- (Battle/OfflineReward) and the tutorial's reward (Tutorial/Tutorial).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.SuperheroTheme)

local at = UDim2.fromScale

local GEMS = 9
local BURST_TIME = 0.22
local GAP = 0.045
local FLY_TIME = 0.42

local GemFlight = {
	-- Seconds until the last gem has landed.
	DURATION = BURST_TIME + GEMS * GAP + FLY_TIME,
}

-- `from` is a point on the screen (as AbsolutePosition), `target` the counter's icon. The gems are
-- drawn on `layer`, at `zIndex`.
function GemFlight.play(layer: Frame, from: Vector2, target: GuiObject, zIndex: number)
	local origin, size = layer.AbsolutePosition, layer.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local goal = target.AbsolutePosition + target.AbsoluteSize / 2
	local function place(point: Vector2): UDim2
		return at((point.X - origin.X) / size.X, (point.Y - origin.Y) / size.Y)
	end
	for index = 1, GEMS do
		local gem = Theme.icon("FlyingGem", Icons.Gem, place(from), at(0.05, 0.07), layer)
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.ZIndex = zIndex
		local angle = index / GEMS * math.pi * 2
		local spread = Vector2.new(math.cos(angle), math.sin(angle)) * size.Y * 0.11
		TweenService:Create(gem, TweenInfo.new(BURST_TIME, Enum.EasingStyle.Quad), { Position = place(from + spread) })
			:Play()
		task.delay(BURST_TIME + index * GAP, function()
			local flight = TweenService:Create(
				gem,
				TweenInfo.new(FLY_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = place(goal), Size = at(0.022, 0.032) }
			)
			flight.Completed:Once(function()
				gem:Destroy()
				if index % 3 == 1 then
					Sound.play("prog_gems_clink", { volume = 0.6, pitch = 1 + index * 0.04 })
				end
			end)
			flight:Play()
		end)
	end
end

return GemFlight
