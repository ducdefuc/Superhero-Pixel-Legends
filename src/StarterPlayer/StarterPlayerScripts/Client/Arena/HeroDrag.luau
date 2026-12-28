--!strict
-- Dragging a hero with the mouse or a finger, for the arena's team editor (TeamEditor). A press on a hero becomes a
-- drag once the mouse has moved a little; a finger on the list has to hold still for a moment first, since one that
-- moves sooner is scrolling. A picture of the hero follows the pointer until it's let go.

local UserInputService = game:GetService("UserInputService")

local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaTheme = require(script.Parent.ArenaTheme)

local LOOK = ArenaTheme.COLORS
-- Pixels the pointer moves before it's a drag, and seconds a finger holds a hero in the list.
local DISTANCE = 8
local HOLD_TIME = 0.25
-- A tap this soon after a drop is the drop's own release.
local GRACE = 0.2
-- The picture's height, as a share of the window's.
local SIZE = 0.24

-- `from`: the place on the team it was picked up from, nil for the list.
export type Held = { heroId: string, from: number? }

export type HeroDrag = {
	-- A press on a hero began (InputBegan).
	press: (heroId: string, from: number?, input: InputObject) -> (),
	-- Whether a tap now is only the end of a drag.
	busy: () -> boolean,
	cancel: () -> (),
}

type Press = {
	held: Held,
	input: InputObject,
	start: Vector2,
	-- Whether moving lifts it: at once, or for a finger on the list once it has held still.
	ready: boolean,
	ghost: Frame?,
}

local HeroDrag = {}

-- `list` stops scrolling during a drag. `picture` is a hero's head, `moved` gets every point the hero passes and
-- `dropped` the last one.
function HeroDrag.create(options: {
	window: Frame,
	list: ScrollingFrame,
	picture: (heroId: string) -> string,
	moved: (held: Held, point: Vector2) -> (),
	dropped: (held: Held, point: Vector2) -> (),
}): HeroDrag
	local window, list = options.window, options.list
	local current: Press? = nil
	local droppedAt = -math.huge

	local function stop()
		local press = current
		current = nil
		list.ScrollingEnabled = true
		if press and press.ghost then
			press.ghost:Destroy()
		end
	end

	local function follow(press: Press, point: Vector2)
		local ghost = press.ghost
		if ghost then
			local spot = (point - window.AbsolutePosition) / window.AbsoluteSize
			ghost.Position = UDim2.fromScale(spot.X, spot.Y)
		end
		options.moved(press.held, point)
	end

	local function lift(press: Press)
		SoundPlayer.play("ui_drag_lift")
		list.ScrollingEnabled = false
		local ghost = MenuKit.frame("Dragged", LOOK.Pit, UDim2.new(), UDim2.fromScale(SIZE, SIZE), window)
		ghost.AnchorPoint = Vector2.new(0.5, 0.5)
		ghost.SizeConstraint = Enum.SizeConstraint.RelativeYY
		ghost.BackgroundTransparency = 0.25
		ghost.ZIndex = 60
		SuperheroTheme.corner(ghost, 4)
		SuperheroTheme.stroke(ghost, LOOK.Gold, 3)
		local art = MenuKit.portrait("Art", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), ghost, false)
		art.Image = options.picture(press.held.heroId)
		art.ZIndex = 61
		press.ghost = ghost
	end

	-- Whether this input is the pointer that pressed.
	local function follows(press: Press, input: InputObject, mouse: Enum.UserInputType): boolean
		return if press.input.UserInputType == Enum.UserInputType.MouseButton1
			then input.UserInputType == mouse
			else input == press.input
	end
	local function pointOf(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end

	local connections = {
		UserInputService.InputChanged:Connect(function(input: InputObject)
			local press = current
			if press == nil or not follows(press, input, Enum.UserInputType.MouseMovement) then
				return
			end
			local point = pointOf(input)
			if press.ghost == nil then
				if (point - press.start).Magnitude < DISTANCE then
					return
				elseif not press.ready then
					-- The finger is scrolling the list.
					current = nil
					return
				end
				lift(press)
			end
			follow(press, point)
		end),
		UserInputService.InputEnded:Connect(function(input: InputObject)
			local press = current
			if press == nil or not follows(press, input, Enum.UserInputType.MouseButton1) then
				return
			end
			local dragged = press.ghost ~= nil
			stop()
			if dragged then
				droppedAt = os.clock()
				options.dropped(press.held, pointOf(input))
			end
		end),
	}
	window.Destroying:Connect(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)

	return {
		press = function(heroId: string, from: number?, input: InputObject)
			local touch = input.UserInputType == Enum.UserInputType.Touch
			if current or not (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
				return
			end
			local press: Press = {
				held = { heroId = heroId, from = from },
				input = input,
				start = pointOf(input),
				ready = not touch or from ~= nil,
				ghost = nil,
			}
			current = press
			if not press.ready then
				task.delay(HOLD_TIME, function()
					if current == press then
						press.ready = true
						lift(press)
						follow(press, press.start)
					end
				end)
			end
		end,
		busy = function(): boolean
			return (current ~= nil and current.ghost ~= nil) or os.clock() - droppedAt < GRACE
		end,
		cancel = stop,
	}
end

return HeroDrag
