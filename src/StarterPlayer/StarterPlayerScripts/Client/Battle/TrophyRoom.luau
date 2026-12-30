--!strict
-- Masteros's passive, Trophy Room: the first enemy of each origin to fall ("Trophy") goes up on his wall, in a gold
-- frame, and hangs there for the rest of the battle.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local TrophyRoom = {}

local GOLD, DARK_GOLD = Color3.fromRGB(240, 186, 58), Color3.fromRGB(134, 84, 20)
local BLACK, BACK = Color3.fromRGB(16, 12, 10), Color3.fromRGB(44, 26, 58)
local PALE = Color3.fromRGB(255, 232, 160)
-- A frame's height in canvas heights, how wide it is by its height, and its border.
local TALL, WIDE, BORDER = 0.125, 0.88, 0.09
-- Where they hang, behind the heroes: two rows of three.
local WALL = {
	Vector2.new(0.2, 0.3),
	Vector2.new(0.28, 0.285),
	Vector2.new(0.36, 0.305),
	Vector2.new(0.165, 0.44),
	Vector2.new(0.245, 0.43),
	Vector2.new(0.325, 0.445),
}
local TILT = { -4, 3, -2, 4, -3, 2 }
local FLY = 0.4

type Wall = { holder: Frame, count: number }
local walls: SceneKeeper.Keeper<Wall> = SceneKeeper.new()

local function box(name: string, color: Color3, inset: number, parent: Instance, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1 - inset * 2 / WIDE, 1 - inset * 2)
	frame.ZIndex = zIndex
	frame.Parent = parent
	return frame
end

-- The enemy's picture in a gold frame, from the chest up.
local function framed(look: FX.Look, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Trophy"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(TALL * WIDE * 9 / 16, TALL)
	frame.Parent = parent
	box("Edge", BLACK, 0, frame, 1)
	box("Gold", GOLD, BORDER * 0.35, frame, 2)
	box("Shadow", DARK_GOLD, BORDER * 0.85, frame, 3)
	local inside = box("Inside", BACK, BORDER * 1.2, frame, 4)
	inside.ClipsDescendants = true
	local pose = look.idle[1]
	local share = 1 - BORDER * 2.4
	local width, height = TALL * WIDE * 9 / 16 * share, TALL * share
	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.ResampleMode = Enum.ResamplerMode.Pixelated
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.fromScale(0.5, 0.05)
	-- (As big as the frame is wide, and a little more: a bust, not a doll.)
	local scale = math.max(width * 1.25 / pose.size.X.Scale, height * 1.25 / pose.size.Y.Scale)
	art.Size = UDim2.fromScale(pose.size.X.Scale * scale / width, pose.size.Y.Scale * scale / height)
	art.Image = pose.image
	art.ImageRectOffset = pose.rectOffset
	art.ImageRectSize = pose.rectSize
	art.ZIndex = 5
	art.Parent = inside
	return frame
end

local function wallOf(layer: Frame, ground: Frame, source: number): Wall
	local wall = walls.get(layer, source)
	if wall and wall.holder.Parent then
		return wall
	end
	local holder = Instance.new("Frame")
	holder.Name = "TrophyRoom"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 0
	holder.Parent = ground
	local new: Wall = { holder = holder, count = 0 }
	walls.keep(layer, source, new)
	return new
end

function TrophyRoom.update(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	local look = if context.look then context.look() else nil
	if spot == nil or look == nil then
		return
	end
	local p = context.pieces
	local wall = wallOf(layer, ground, context.source)
	wall.count = wall.count % #WALL + 1
	local place = wall.count
	local at = UDim2.fromScale(WALL[place].X, WALL[place].Y)
	local h = FX.holder(layer, "NewTrophy", 1.8)
	local flying = framed(look, h)
	flying.ZIndex = 9
	flying.Position = spot.center
	local size = FX.grow(flying, 0.2, 1.9, 0.18, Enum.EasingStyle.Back)
	FX.pop(h, "Won", p.boom, spot.center, 0, { from = 0.2, to = 0.55, time = 0.35, zIndex = 8 })
	FX.after(h, 0.42, function()
		FX.tween(flying, FLY, { Position = at }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		FX.tween(size, FLY, { Scale = 1 })
		FX.tween(flying, FLY, { Rotation = 360 + TILT[place] })
	end)
	-- One blow with his fist, and it hangs.
	FX.after(h, 0.42 + FLY, function()
		flying:Destroy()
		if wall.holder.Parent then
			local hung = framed(look, wall.holder)
			hung.Position = at
			hung.Rotation = TILT[place]
			FX.grow(hung, 1.25, 1, 0.14)
		end
	end)
	FX.pop(
		h,
		"Nail",
		p.spark,
		at - UDim2.fromScale(0, TALL * 0.5),
		0.4 + FLY,
		{ from = 0.3, to = 1.4, time = 0.3, zIndex = 9 }
	)
	local head = context.home() - UDim2.fromScale(0, context.hero.height * 1.3 + 0.04)
	FX.say(h, "FOR THE WALL!", head, 0.075, PALE, 0.34 + FLY, 0.9)
end

-- The battle is over.
function TrophyRoom.release(layer: Frame, source: number?)
	for _, wall in walls.take(layer, source) do
		wall.holder:Destroy()
	end
end

TrophyRoom.clear = TrophyRoom.release

return TrophyRoom
