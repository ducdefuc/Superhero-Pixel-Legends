--!strict
-- The battle picture's shake and zoom (BattleView): it zooms in around a point on the canvas, which stays put, and
-- shakes around it. Both run on the scene clock, so they slow down and stop with the scenes.
local TweenService = game:GetService("TweenService")

local ClientSettings = require(script.Parent.Parent.More.ClientSettings)
local SceneClock = require(script.Parent.SceneClock)

local SHAKE_TIME = 0.6
local SHAKE_SIZE = 0.024
local SHAKE_STEPS = 14
local ZOOM = 1.12
local ZOOM_IN_TIME = 0.07
local ZOOM_HOLD_TIME = 0.25
local ZOOM_OUT_TIME = 0.45

local WorldCamera = {}

-- For `world`, the frame everything in the battle is drawn in: how to shake it (`strength` 1 without one) and how
-- to punch in on a point.
function WorldCamera.create(world: Frame): ((strength: number?) -> (), (focus: UDim2) -> ())
	local zoom = Instance.new("UIScale")
	zoom.Parent = world
	local center = Vector2.zero
	local offset = Vector2.zero
	local function place()
		world.AnchorPoint = center
		world.Position = UDim2.fromScale(center.X + offset.X, center.Y + offset.Y)
	end

	local shakes = 0
	local function shake(strength: number?)
		-- SETTINGS > SCREEN SHAKE.
		if not ClientSettings.on("screenShake") then
			return
		end
		shakes += 1
		local mine = shakes
		SceneClock.spawn(function()
			for step = 1, SHAKE_STEPS do
				if mine ~= shakes then
					return
				end
				local size = SHAKE_SIZE * (strength or 1) * (1 - (step - 1) / SHAKE_STEPS)
				offset = Vector2.new((math.random() * 2 - 1) * size, (math.random() * 2 - 1) * size)
				place()
				SceneClock.wait(SHAKE_TIME / SHAKE_STEPS)
			end
			offset = Vector2.zero
			place()
		end)
	end

	-- A quick punch in on focus, then back out. A zoom landing while another is still out keeps
	-- that one's focus, so the picture doesn't jump.
	local zooms = 0
	local function zoomPunch(focus: UDim2)
		zooms += 1
		local mine = zooms
		if zoom.Scale == 1 then
			center = Vector2.new(focus.X.Scale, focus.Y.Scale)
			place()
		end
		TweenService:Create(zoom, SceneClock.tweenInfo(ZOOM_IN_TIME, Enum.EasingStyle.Quad), { Scale = ZOOM }):Play()
		SceneClock.delay(ZOOM_IN_TIME + ZOOM_HOLD_TIME, function()
			if mine ~= zooms then
				return
			end
			local info = SceneClock.tweenInfo(ZOOM_OUT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			TweenService:Create(zoom, info, { Scale = 1 }):Play()
		end)
	end

	return shake, zoomPunch
end

return WorldCamera
