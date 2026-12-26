--!strict
-- Two tips while the player fights for the goal: 2X SPEED, then AUTO. Each lights up its button on
-- the battle's own HUD with an arrow and a line under it, and goes once the button is on. The fight
-- goes on and every other tap still works. Something already on isn't shown.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Client = script.Parent.Parent
local BattleHud = require(Client.Battle.BattleHud)
local Effects = require(Client.Battle.Effects)
local Sound = require(Client.Audio.SoundPlayer)
local Theme = require(Client.UI.SuperheroTheme)
local Tutorial = require(script.Parent.Tutorial)

local C = Theme.COLORS
local at = UDim2.fromScale

-- Seconds the check shows on a button that was just turned on.
local DONE_SHOWN = 0.9
-- Where the battle's banners go meanwhile (WAVE CLEARED), clear of the tip.
local BANNER_Y = 0.5

type Tip = {
	button: (BattleHud.Hud) -> GuiObject,
	on: (BattleHud.Hud) -> boolean,
	title: string,
	line: string,
	done: string,
}

local TIPS: { Tip } = {
	{
		button = function(hud)
			return hud.speedButton.root
		end,
		on = function(hud)
			return hud.speed >= 2
		end,
		title = "TAP FOR 2X SPEED!",
		line = "FIGHTS GO TWICE AS FAST",
		done = "2X SPEED ON!",
	},
	{
		button = function(hud)
			return hud.autoButton.root
		end,
		on = function(hud)
			return hud.auto
		end,
		title = "TAP AUTO!",
		line = "HEROES USE ULTIMATES BY THEMSELVES",
		done = "AUTO ON!",
	},
}

local ButtonTips = {}

-- Shows them over `layer`, the HUD the buttons are on. Returns what takes them down early.
function ButtonTips.play(hud: BattleHud.Hud, layer: Frame): () -> ()
	local root = Instance.new("Frame")
	root.Name = "ButtonTips"
	root.BackgroundTransparency = 1
	root.Size = at(1, 1)
	root.ZIndex = 30
	-- Nothing on it takes taps: they go to the buttons under it.
	root.Active = false
	root.Parent = layer

	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.Parent = root
	local glow = Theme.stroke(ring, C.GoldLight, 4)
	local arrow = Tutorial.buildArrow(root)
	arrow.Rotation = 180
	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.BorderSizePixel = 0
	box.BackgroundColor3 = C.White
	box.Parent = root
	Theme.gradient(box, C.NavyTop, C.NavyBottom)
	local edge = Theme.stroke(box, C.GoldLight, 3)
	local zoom = Instance.new("UIScale")
	zoom.Parent = box
	local title = Theme.text("Title", "", C.GoldLight, at(0.04, 0.12), at(0.92, 0.42), box, {
		strokeThickness = 2,
		zIndex = 2,
	})
	local line = Theme.text("Line", "", C.White, at(0.04, 0.62), at(0.92, 0.24), box, {
		strokeThickness = 1.5,
		zIndex = 2,
	})
	local check = Theme.icon("Check", Icons.Check, at(1, 0), at(0.5, 0.5), box, true)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	check.SizeConstraint = Enum.SizeConstraint.RelativeYY
	check.ZIndex = 3

	local index = 0
	local shownAt, doneAt = 0, nil :: number?
	local follow: RBXScriptConnection
	local function stop()
		follow:Disconnect()
		Effects.setBannerY(nil)
		root:Destroy()
	end
	-- The next tip whose button isn't on yet; the end without one.
	local function nextTip(): boolean
		repeat
			index += 1
		until TIPS[index] == nil or not TIPS[index].on(hud)
		local tip = TIPS[index]
		if tip == nil then
			return false
		end
		shownAt, doneAt = os.clock(), nil
		title.Text, line.Text = tip.title, tip.line
		title.TextColor3 = C.GoldLight
		glow.Color, edge.Color = C.GoldLight, C.GoldLight
		check.Visible = false
		line.Visible = true
		title.Position, title.Size = at(0.04, 0.12), at(0.92, 0.42)
		Sound.play("ult_time_tick")
		return true
	end

	follow = RunService.RenderStepped:Connect(function()
		if root.Parent == nil then
			follow:Disconnect()
			Effects.setBannerY(nil)
			return
		end
		-- The PAUSED panel is in the same place.
		root.Visible = not hud.paused
		local now = os.clock()
		local finished = doneAt
		if finished and now - finished >= DONE_SHOWN and not nextTip() then
			stop()
			return
		end
		local tip = TIPS[index]
		if doneAt == nil and tip.on(hud) then
			doneAt = now
			title.Text = tip.done
			title.TextColor3 = C.EmeraldLight
			title.Position, title.Size = at(0.04, 0.24), at(0.92, 0.52)
			line.Visible = false
			check.Visible = true
			glow.Color, edge.Color = C.EmeraldLight, C.EmeraldLight
			Sound.play("ui_toggle_on")
		end

		local button = tip.button(hud)
		local origin, view = root.AbsolutePosition, root.AbsoluteSize
		local from, size = button.AbsolutePosition - origin, button.AbsoluteSize
		local beat = 0.5 + 0.5 * math.sin(now * 7)
		local pad = 3 + (if doneAt then 0 else 3 * beat)
		ring.Position = UDim2.fromOffset(from.X - pad, from.Y - pad)
		ring.Size = UDim2.fromOffset(size.X + pad * 2, size.Y + pad * 2)
		-- A whole number of pixels per grid pixel, so the arrow's rows meet.
		local side = math.max(math.round(view.Y * 0.06 / 11), 2) * 11
		local middle = from.X + size.X / 2
		local under = from.Y + size.Y + view.Y * 0.015
		arrow.Visible = doneAt == nil
		arrow.Size = UDim2.fromOffset(side, side)
		arrow.Position = UDim2.fromOffset(middle, under + side / 2 + side * 0.25 * beat)
		box.Position = UDim2.fromOffset(middle, under + side * 1.35)
		box.Size = UDim2.fromOffset(view.Y * 0.56, view.Y * 0.125)
		local age = math.clamp((now - (doneAt or shownAt)) / 0.16, 0, 1)
		zoom.Scale = 1 + (if doneAt then 0.14 else -0.3) * (1 - age) ^ 2
	end)

	if nextTip() then
		Effects.setBannerY(BANNER_Y)
	else
		stop()
	end
	return function()
		if root.Parent then
			stop()
		end
	end
end

return ButtonTips
